extends Node3D
## One mix for the local swimmer. World-space calls come from the same fan and
## pursuer coordinates as gameplay. Nothing is inserted on the shared bus.
const Rules := preload("res://airwell/floodworks_more_rules.gd")
const SOUNDS := {
	&"Exhaust":preload("res://airwell/audio/duct_vent.tres"),
	&"Plunge":preload("res://airwell/audio/plunge.tres"),
	&"Stroke":preload("res://airwell/audio/stroke.tres"),
	&"Intake":preload("res://airwell/audio/surface_breath.tres"),
	&"Depth":preload("res://airwell/audio/undertow.tres"),
	&"Latch":preload("res://airwell/audio/rotor_latch.tres"),
	&"Answer":preload("res://airwell/audio/pipe_answer.tres"),
	&"Grip":preload("res://airwell/audio/water_grab.tres"),
}
var voices:Dictionary={}
var music:AudioStreamPlayer
var gasp:AudioStreamPlayer
var impact_age:=-1.
var muted:=false
var cotton:=false
var soft:=false
var mode:=Rules.Mode.LAND
var threat:=Rules.Threat.CLEAR
var head_wet:=false
var submerged:=0.0
var stroke_distance:=0.0
var stroke_hold:=0.0
var stroke_index:=0
var last_body:=Vector3.ZERO
var last_wind:=-1.0
var click_hold:=0.0
var passed_vent:=false
var depth_gain:=0.0

func _ready() -> void:
	var prefs:Variant=get_tree().get_meta(&"office_prefs",[])
	soft=prefs is Array and prefs.size()>2 and prefs[2]==true
	if DisplayServer.get_name()=="headless" and not "--sound-probe" in OS.get_cmdline_user_args():
		return
	if not cotton:
		music=AudioStreamPlayer.new()
		gasp=AudioStreamPlayer.new()
		add_child(music)
		add_child(gasp)
		music.stream=preload("res://audio/threshold.gd").clip("airwell/deep",true)
		gasp.stream=preload("res://audio/threshold.gd").clip("airwell/rip",false)
		music.volume_db=-65.
	for id in SOUNDS:
		var voice
		if id in [&"Latch",&"Answer",&"Exhaust"]:
			voice=AudioStreamPlayer3D.new()
			voice.unit_size=5.5
			voice.max_distance=20.0
		else:
			voice=AudioStreamPlayer.new()
		voice.name=id
		voice.stream=SOUNDS[id]
		add_child(voice)
		voices[id]=voice

func pause_audio(on:bool) -> void:
	muted=on
	if music:
		music.stream_paused=on
		gasp.stream_paused=on
	for voice in voices.values():
		voice.stream_paused=on
	if on:last_wind=-1.0

func _play(id:StringName, volume:float, pitch:float, at:=Vector3.ZERO) -> void:
	if muted or not voices.has(id):return
	var voice=voices[id]
	if voice is AudioStreamPlayer3D:voice.global_position=at
	voice.pitch_scale=pitch
	voice.volume_db=volume-(3.0 if soft else 0.0)
	voice.play()

func _fan(dt:float, state, at:Vector3) -> void:
	var clock:float=state.time
	var before:=last_wind
	last_wind=clock
	click_hold=maxf(0.0,click_hold-dt)
	if before<0.0 or state.mode!=Rules.Mode.LAND:return
	var extended:bool=state is Rules
	if extended and state.gate:return
	if extended and not passed_vent and at.y>8.0 and at.z< -188.5 and at.z> -190.0:
		passed_vent=true
		_play(&"Exhaust",-11.9,.83,Vector3(5.0,13.36,-188.51))
	if click_hold>0.0:return
	var section:int=state.where(at) if extended else (0 if state.bridge(at) else -1)
	if section<0:return
	var zones:Array=state.winds_for(section) if extended else Rules.ZONES
	var closest:=9.75
	var pos:=Vector3.ZERO
	for i in zones.size():
		var zone:Vector2=zones[i]
		var delta:=absf(at.z-zone.x)
		if delta>=closest:continue
		# A dry double latch precedes pressure at phase .64. Crossings work
		# with either a continuous local clock or quantized guest snapshots.
		var phase:=fposmod(clock+zone.y,Rules.PERIOD)
		if phase>.27 or fposmod(before+zone.y,Rules.PERIOD)<Rules.PERIOD-.42:continue
		closest=delta
		var direction:float=state.zone_direction(section,i) if extended else Rules.direction(i)
		pos=Vector3(at.x-5.5*direction,at.y+1.42,zone.x)
	if closest<9.75:
		click_hold=.54
		_play(&"Latch",-9.5,1.05-.06*section,pos)

func _pressure(dt:float, swim:bool, depth:float) -> void:
	var target:=lerpf(.039,.23,smoothstep(-.09,1.1,depth)) if swim else 0.0
	depth_gain=lerpf(depth_gain,target,1.0-exp(-dt*8.3))
	if not voices.has(&"Depth"):return
	var loop:AudioStreamPlayer=voices[&"Depth"]
	if depth_gain<.001:
		if loop.playing:loop.stop()
		return
	loop.volume_db=linear_to_db(depth_gain)-(2.0 if soft else 0.0)
	loop.pitch_scale=1.05-.18*smoothstep(0.0,1.56,depth)
	if not loop.playing:loop.play()

func observe(dt:float,state,who:Vector3,eye:Vector3) -> void:
	if muted or dt<=0.0 or not who.is_finite() or not eye.is_finite():return
	_fan(dt,state,who)
	var swim:bool=state.mode==Rules.Mode.SWIM
	var depth:=Rules.WATER_Y-eye.y
	_pressure(dt,swim,depth)
	if music and not cotton:
		var chase:bool=swim and state.threat==Rules.Threat.CHASE
		var gain:float=-11.5 if chase else (-17.5 if swim else (-31.0 if who.z< -32.0 and state.mode==Rules.Mode.LAND else -65.))
		if extended_release(state):gain=-65.
		if soft:gain-=5.
		if gain> -60. and not music.playing:music.play()
		music.volume_db=move_toward(music.volume_db,gain,dt*(98. if state.mode==Rules.Mode.DOWN else 36.))
		if music.volume_db< -60. and gain< -60.:music.stop()
		if state.mode==Rules.Mode.DOWN and not cotton:
			if impact_age<0.:impact_age=0.
			if impact_age<.19 and impact_age+dt>=.19:
				gasp.volume_db=-12. if soft else -6.6
				gasp.play()
			impact_age+=dt
		else:impact_age=-1.
	if swim and mode==Rules.Mode.LAND:
		_play(&"Plunge",-9.2,.97)
		stroke_hold=.43
		stroke_distance=0.0
	if swim and mode==Rules.Mode.SWIM:
		stroke_hold=maxf(0.0,stroke_hold-dt)
		stroke_distance+=minf(last_body.distance_to(who),.31)
		if stroke_distance>1.47 and stroke_hold<=0.0:
			stroke_hold=.385
			stroke_distance=0.0
			stroke_index=(stroke_index+1)%5
			var rate:float=[.98,1.06,.93,1.02,.95][stroke_index]
			_play(&"Stroke",-17.5 if head_wet else -14.4,rate*(.67 if head_wet else 1.0))
	if swim and depth>.076:head_wet=true
	if head_wet:
		submerged+=dt
		if depth<-.045 or not swim:
			if submerged>.44 and state.mode!=Rules.Mode.DOWN and (swim or state.mode==Rules.Mode.CLIMB):
				_play(&"Intake",-13.3,1.0)
			head_wet=false
			submerged=0.0
	if swim and state.threat==Rules.Threat.WARNING and threat==Rules.Threat.CLEAR:
		_play(&"Answer",-16.0 if cotton else -9.8,1.7 if cotton else .95,state.monster)
	if (not swim or state.threat==Rules.Threat.CLEAR) and threat!=Rules.Threat.CLEAR:
		if voices.has(&"Answer"):voices[&"Answer"].stop()
	if state.mode==Rules.Mode.DOWN and mode!=Rules.Mode.DOWN:
		if cotton:_play(&"Plunge",-14.5,1.39)
		else:_play(&"Grip",-8.7,.96)
	mode=state.mode
	threat=state.threat
	last_body=who

func extended_release(state)->bool:
	return state is Rules and state.gate
