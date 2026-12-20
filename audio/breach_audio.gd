extends Node3D
# Main owns events and positions; cues never control gameplay.
const BASE="res://audio/assets/"
var amb=[]
var front:AudioStreamPlayer3D
var behind:AudioStreamPlayer3D
var self_heel:AudioStreamPlayer3D
var gate:AudioStreamPlayer3D
var bus=0
var section=-1
var chase_id=0
var heel_id=0
var next_chase=0.
var next_heel=0.
var elapsed=0.
var hush=0.
var armed=false
var cotton=false
var disabled=false
var bank={}
var tracks=[]
var foot_clips=[]
var rear_clips=[]
var listener_last=Vector3.ZERO
var wall_occlusion=0.
var occluded=false
var fold_origin:=Vector3.INF
var fold_stride:=0.
var next_ray=0.
var chase_intervals=[]
var trace=false

func _ready():
	disabled=DisplayServer.get_name()=="headless" and not "--sound-probe" in OS.get_cmdline_user_args()
	if disabled: return
	trace="--sound-probe" in OS.get_cmdline_user_args()
	for i in 6:
		var bed=get_clip("room_%d"%i).duplicate()
		bed.loop_mode=AudioStreamWAV.LOOP_FORWARD
		bed.loop_begin=0
		bed.loop_end=int(bed.get_length()*bed.mix_rate)
		tracks.append(bed)
		foot_clips.append(get_clip("heel_%d"%i))
	for i in 4: rear_clips.append(get_clip("pursuer_%d"%i))
	for id in ["case_break","impact","gate_slam"]: get_clip(id)
	for i in 2:
		var p=AudioStreamPlayer.new()
		p.name="RoomA" if i==0 else "RoomB"
		p.volume_db=-80.
		add_child(p)
		amb.append(p)
	front=point("BreachAtCase",6.5,34.,-7.)
	behind=point("PursuerPosition",7.8,45.,-6.5)
	self_heel=point("CharacterFoot",5.5,13.,-14.)
	gate=point("GateImpact",6.3,24.,-9.)
	enter_section(0)

func point(n,units,dist,cap):
	var p=AudioStreamPlayer3D.new()
	p.name=n
	p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size=units
	p.max_distance=dist
	p.max_db=cap
	p.panning_strength=1.07
	add_child(p)
	return p

func get_clip(id):
	if not bank.has(id):
		var res=load(BASE+id+".wav")
		assert(res is AudioStreamWAV,id+" audio asset")
		bank[id]=res
	return bank[id]

func arm(pane_at):
	if disabled: return
	armed=true
	chase_id=0
	heel_id=0
	next_chase=elapsed+.76
	next_heel=elapsed+.16
	hush=.82
	one(front,get_clip("case_break"),pane_at,-6.9,1.)

func enter_section(new_band):
	if disabled or new_band==section: return
	section=clampi(new_band,0,5)
	bus=1-bus
	amb[bus].stop()
	amb[bus].stream=tracks[section]
	amb[bus].volume_db=-80.
	amb[bus].play()

func door_slam(at,variation=0):
	if disabled: return
	one(gate,get_clip("gate_slam"),at,-11.8,[.92,1.04,1.12][variation%3])

func reset_fold_foley() -> void:
	fold_origin=Vector3.INF
	fold_stride=0.

func update_mix(dt,zone,player_at,hunter_at,gap,speed,pursuing,terrain_speed=-1.,routed_gap=-1.):
	if disabled: return
	elapsed+=dt
	var checked=clampi(zone,0,5)
	if section!=checked: enter_section(checked)
	var route_mode:bool=routed_gap>=0.
	var pressure=clampf((18.-(routed_gap if route_mode else gap))/15.,0.,1.) if pursuing else 0.
	if not route_mode: reset_fold_foley()
	if pursuing:
		var actual_heel:Vector3=hunter_at+Vector3.UP*1.27
		if not route_mode: behind.global_position=actual_heel
		else:
			var step:float=actual_heel.distance_to(fold_origin) if fold_origin.is_finite() else 0.
			if step>2.25: fold_stride=0.
			elif step>0.001: fold_stride=minf(fold_stride+step,3.11)
			fold_origin=actual_heel
		if elapsed>=next_ray:
			next_ray=elapsed+.108
			var q=PhysicsRayQueryParameters3D.create(player_at+Vector3.UP*1.55,actual_heel)
			occluded=not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		wall_occlusion=move_toward(wall_occlusion,1. if occluded else 0.,dt*6.4)
		behind.attenuation_filter_cutoff_hz=lerpf(11000.,1450.,wall_occlusion)
		behind.attenuation_filter_db=lerpf(-4.,-20.,wall_occlusion)
		var stride:=lerpf(2.93,2.18,pressure)
		if elapsed>=next_chase and (not route_mode or fold_stride>=stride):
			var period=lerpf(.63,.245,pressure)
			if route_mode:
				fold_stride=maxf(0.,fold_stride-stride)
				period=minf(period,.22)
			var sample=chase_id%rear_clips.size()
			one(behind,rear_clips[sample],actual_heel,lerpf(-12.6,-7.8,pressure)-4.1*wall_occlusion,[.91,1.02,.96,1.07][sample])
			if trace: chase_intervals.append(period)
			chase_id+=1
			next_chase=elapsed+period
	else:
		if behind.playing: behind.stop()
		reset_fold_foley()
		occluded=false
		wall_occlusion=0.
	var ground_speed=terrain_speed if terrain_speed>=0. else speed
	if speed>1.3 and ground_speed>1.1 and elapsed>=next_heel:
		var rate=lerpf(.57,.31,clampf(ground_speed/8.,0.,1.))
		var side=.19 if heel_id%2 else -.19
		var place=player_at+Vector3(side,.16,0.)
		one(self_heel,foot_clips[section],place,-17.9,[.94,1.01,1.07][heel_id%3])
		heel_id+=1
		next_heel=elapsed+rate
	listener_last=player_at

func _process(dt):
	if disabled or section<0: return
	hush=maxf(0.,hush-dt)
	var floor_db=[-28.5,-27.,-34.5,-28.6,-24.,-23.8][section]
	var fade=minf(1.,dt*(6.5 if hush>.1 else 3.2))
	for i in 2:
		var gain=floor_db-11.3*clampf(hush/.58,0.,1.) if i==bus else -80.
		amb[i].volume_db=lerpf(amb[i].volume_db,gain,fade)
		if amb[i].volume_db< -72. and i!=bus and amb[i].playing: amb[i].stop()

func end_mix(p,escaped):
	if disabled: return
	armed=false
	behind.stop()
	if not escaped:
		hush=1.15
		one(front,get_clip("impact"),p,-9.2,1.)
	else:
		enter_section(5)
		hush=.12

func one(p,clip,at,gain,scale):
	if cotton and p!=self_heel:
		clip=foot_clips[2]
		gain-=6.
		scale*=1.27
	p.stream=clip
	p.global_position=at
	p.volume_db=gain
	p.pitch_scale=scale
	p.play()


func stop_all():
	if disabled: return
	for node in get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
			node.stop()
			node.stream=null
	bank.clear()
	tracks.clear()
	foot_clips.clear()
	rear_clips.clear()

func _exit_tree():
	stop_all()

