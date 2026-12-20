extends Node3D
## One local-listener sound; game and wire own all threat/position state.
const LOOP_PATH := "res://airwell/audio/pursuit_water_loop.tres"
const AUDIBLE_RADIUS := 8.8
const CLOSE_RANGE := 1.05
const TOP_GAIN := .145
const RELEASE_SECONDS := .18
const FRESH_MS := 270
const CONFIRM_SPACING_MS := 22
const REORDER_MARGIN_MS := 155.0
const U32 := 0xffffffff
# Match the layer-1 world-solid rays in shared player interaction and rescue.
# Player capsules and trigger Areas are not acoustic walls.
const WORLD_SOLID_MASK := 1
const OCCLUSION_INTERVAL := .10
const OCCLUDED_GAIN := .32
var voice:AudioStreamPlayer3D
var voice_started:=false
var play_calls:=0
var rendered_gain:=0.0
var watched_threat:=false
var rendered_source:=Vector3.ZERO
var has_rendered_source:=false
var release_origin:=0.0
var release_remaining:=0.0
var guest_tick:=-1
var guest_arrived_ms:=-1
var guest_elapsed_host_ms:=0.0
var best_clock_offset:=INF
var guest_in_band:=false
var guest_permitted:=false
var guest_chased:=false
var guest_pursuer:=Vector3.ZERO
var guest_has_pursuer:=false
var _occlusion_left:=0.0
var _occlusion_mix:=1.0
var _occlusion_aim:=1.0
var _occlusion_live:=false
var guest_confirmations:=0
var confirm_at:=-1

func _notification(what:int)->void:
	if what==NOTIFICATION_DISABLED or what==NOTIFICATION_PAUSED or what==NOTIFICATION_EXIT_TREE:
		suspend()

func _ensure_voice()->void:
	if is_instance_valid(voice) or DisplayServer.get_name()=="headless":return
	var baked:=load(LOOP_PATH) as AudioStreamWAV
	if baked==null:return
	voice=AudioStreamPlayer3D.new()
	voice.name="LocalWaterPursuer"
	voice.stream=baked
	voice.volume_db=-90.0
	voice.max_polyphony=1
	# Distance curve below; the Godot listener still contributes true spatial panning.
	voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(voice)

static func gain_at_distance(meters:float)->float:
	return TOP_GAIN*pow(1.0-smoothstep(CLOSE_RANGE,AUDIBLE_RADIUS,maxf(0.0,meters)),1.08)

func _reset_occlusion()->void:
	_occlusion_left=0.0
	_occlusion_mix=1.0
	_occlusion_aim=1.0
	_occlusion_live=false

func _obstruction_gain(dt:float,ear:Vector3,source:Vector3,distance:float)->float:
	if distance>=AUDIBLE_RADIUS or distance<=.08 or not is_inside_tree():
		_reset_occlusion()
		return 1.0
	_occlusion_left-=dt
	if _occlusion_left<=0.0:
		_occlusion_left=OCCLUSION_INTERVAL
		var space:=get_world_3d().direct_space_state
		var query:=PhysicsRayQueryParameters3D.create(ear,source,WORLD_SOLID_MASK)
		query.collide_with_areas=false
		_occlusion_aim=1.0 if space.intersect_ray(query).is_empty() else OCCLUDED_GAIN
		# A new chase/first audible frame must not leak a full-gain pulse.
		if not _occlusion_live:
			_occlusion_mix=_occlusion_aim
			_occlusion_live=true
	_occlusion_mix=lerpf(_occlusion_mix,_occlusion_aim,1.0-exp(-minf(dt,.12)*12.0))
	return _occlusion_mix

func hard_stop()->void:
	if voice_started and is_instance_valid(voice):voice.stop()
	voice_started=false
	watched_threat=false
	rendered_gain=0.0
	has_rendered_source=false
	_reset_occlusion()
	release_origin=0.0
	release_remaining=0.0

func suspend()->void:
	guest_confirmations=0
	confirm_at=-1
	hard_stop()

func drive(dt:float, local_can_listen:bool, own_chase:bool, pursuer:Variant, ear:Vector3)->void:
	if not local_can_listen or not ear.is_finite():
		hard_stop()
		return
	if not is_finite(dt) or dt<=0.0:return
	if own_chase:
		if not pursuer is Vector3 or not pursuer.is_finite():
			hard_stop()
			return
		if not watched_threat:_reset_occlusion()
		watched_threat=true
		release_remaining=0.0
		rendered_source=pursuer
		has_rendered_source=true
		var distance:=ear.distance_to(rendered_source)
		var aim:=gain_at_distance(distance)*_obstruction_gain(dt,ear,rendered_source,distance)
		rendered_gain=lerpf(rendered_gain,aim,1.0-exp(-minf(dt,.12)*(11.0 if aim>rendered_gain else 19.0)))
	elif watched_threat:
		# Legitimate cover/ladder loss only; stay at last valid position during the tail.
		watched_threat=false
		release_origin=rendered_gain
		release_remaining=RELEASE_SECONDS
	if not own_chase and release_remaining>0.0:
		release_remaining=maxf(0.0,release_remaining-dt)
		rendered_gain=release_origin*smoothstep(0.0,RELEASE_SECONDS,release_remaining)
	if not has_rendered_source or rendered_gain<.001:
		if voice_started and is_instance_valid(voice):voice.stop()
		voice_started=false
		return
	_ensure_voice()
	if is_instance_valid(voice):
		voice.global_position=rendered_source
		voice.volume_db=linear_to_db(maxf(rendered_gain,.00001))
	if not voice_started:
		voice_started=true
		play_calls+=1
		if is_instance_valid(voice):voice.play()

func note_guest_frame(tick:int, wall_ms:int, may_listen:bool, chase:bool, pos:Variant, menu_open:bool)->void:
	# Decoder is already sequence/epoch checked; keep an additional audio-only watchdog.
	if tick<0 or tick>U32 or wall_ms<0:return
	if guest_tick>=0:
		var ahead:=(tick-guest_tick)&U32
		if ahead<=0 or ahead>=0x80000000 or wall_ms<guest_arrived_ms:return
		guest_elapsed_host_ms+=float(ahead)*1000.0/maxf(1.0,float(Engine.physics_ticks_per_second))
	var interval:=0 if guest_arrived_ms<0 else wall_ms-guest_arrived_ms
	var local_offset:=float(wall_ms)-guest_elapsed_host_ms
	best_clock_offset=minf(local_offset,best_clock_offset+minf(6.0,interval*.003))
	guest_in_band=local_offset-best_clock_offset<=REORDER_MARGIN_MS
	guest_arrived_ms=wall_ms
	guest_tick=tick
	guest_permitted=may_listen and not menu_open
	guest_chased=chase and guest_permitted
	guest_has_pursuer=guest_chased and pos is Vector3 and pos.is_finite()
	if guest_has_pursuer:guest_pursuer=pos
	if not guest_in_band or not guest_permitted or (guest_chased and not guest_has_pursuer):
		suspend()
		return
	if not guest_chased:
		guest_confirmations=0
		confirm_at=-1
		return
	if interval>FRESH_MS:
		suspend()
	if confirm_at<0 or wall_ms-confirm_at>=CONFIRM_SPACING_MS:
		guest_confirmations=mini(2,guest_confirmations+1)
		confirm_at=wall_ms

func tick_guest(dt:float, wall_ms:int, locally_ok:bool, ear:Vector3)->void:
	if not locally_ok or not guest_permitted or not guest_in_band or guest_arrived_ms<0 or wall_ms<guest_arrived_ms or wall_ms-guest_arrived_ms>FRESH_MS:
		suspend()
		return
	if guest_chased and (guest_confirmations<2 or not guest_has_pursuer):
		hard_stop()
		return
	drive(dt,true,guest_chased,guest_pursuer,ear)
