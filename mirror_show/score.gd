extends Node
# Detuned barrel-organ waltz. Synthesize one loop once per visit.
var retired:=false
var tune=AudioStreamPlayer.new()
var rumble=AudioStreamPlayer.new()
var footsteps=AudioStreamPlayer3D.new()
var fx=AudioStreamPlayer.new()
const Patrol=preload("res://mirror_show/patrol.gd")
const BOOTS=[preload("res://audio/assets/pursuer_0.wav"),preload("res://audio/assets/pursuer_1.wav"),
	preload("res://audio/assets/pursuer_2.wav"),preload("res://audio/assets/pursuer_3.wav")]
var stride=0.
var last_pos=Vector3.INF
var heel=0
var prior_state=Patrol.ROAM
var drums=AudioStreamPlayer.new()
var lookout=AudioStreamPlayer3D.new()
var failing=false
var tension=0.
var cut_steps=0
var pursuit=AudioStreamPlayer.new()
var breath=AudioStreamPlayer.new()
var cotton=false
var room_tone=AudioStreamPlayer.new()
var impact=AudioStreamPlayer.new()

func soft(on):
	if on==cotton:return
	cotton=on
	lookout.stop()
	footsteps.stop()
	if on:
		for p in [pursuit,drums,rumble,breath,impact,fx]:p.stop()
		tune.pitch_scale=1.

func reset_stage(stage):
	if retired:return
	for p in get_children():p.stop()
	heel=0
	stride=0.
	last_pos=Vector3.INF
	cut_steps=0
	tension=0.
	failing=false
	prior_state=Patrol.ROAM
	if stage==4:
		room_tone.stream=preload("res://sound/ballast.wav")
		room_tone.volume_db=-16.
		room_tone.play()
	else:
		tune.pitch_scale=1. if cotton else [.96,.92,.82,.74][stage]
		tune.volume_db=-16.
		tune.play()
		cue("end")

func whisper():
	if retired:return
	if cotton:
		cue("end")
		return
	breath.stream=preload("res://sound/window_breath.wav")
	breath.volume_db=-11.
	breath.play()

func power_failing():
	if retired:return
	failing=true
	impact.stream=preload("res://sound/relay.wav")
	impact.volume_db=-15.
	impact.play()

func cut_power():
	if retired:return
	failing=false
	tune.stop()
	impact.stream=preload("res://sound/relay.wav") if cotton else preload("res://audio/assets/gate_slam.wav")
	impact.volume_db=-11.
	impact.play()
	whisper()

func chase_start():
	if retired:return
	if cotton:
		cue("end")
		return
	pursuit.volume_db=-23.
	pursuit.play()
	impact.stream=preload("res://audio/assets/strike_mirror.ogg")
	impact.volume_db=-13.
	impact.play()

# Four bars of the clockwork waltz. Reuse each struck drum and leave
# rests between the off-beats until the last bar fills in.
func chase_waltz():
	const RATE=16000
	const SAMPLES=3040
	var tones=[]
	for n in [0.,51.,113.,211.,574.]:
		var strike=PackedByteArray()
		strike.resize(SAMPLES*2)
		if n>0.:
			for i in SAMPLES:
				var t=i/float(RATE)
				var phase=TAU*(n*t+1.85*(1.-exp(-t*49.)))
				var rind=.19*sin(2.04*phase)+.13*sin(3.716*phase)+.11*sin(7.41*phase)
				var envelope=clampf(t*820.,0.,1.)*minf(1.,(.19-t)*52.)
				var sample=(sin(phase)+rind)*envelope*exp(-t*(11.+n*.041))
				strike.encode_s16(i*2,int(sample*20900.))
		tones.append(strike)
	var pcm=PackedByteArray()
	for hit in [1,0,3,2,0,4, 1,2,3,0,2,4, 1,0,3,2,0,4, 1,2,3,3,2,2]:
		pcm.append_array(tones[hit])
	return loop(pcm,RATE)

func music_box():
	const RATE=22050
	const PERIOD=.38
	var pcm=PackedByteArray()
	var notes=[69,76,75,76,72,69,65,69,72,71,68,64,69,76,81,80,77,74,72,71,68,69,0,0]
	var count=roundi(PERIOD*RATE)
	pcm.resize(count*notes.size()*2)
	for j in notes.size():
		var pitch=440.*pow(2.,(notes[j]-69)/12.)
		var root=220.*pow(2.,([45,45,41,40,45,38,40,45][j/3]-57)/12.)*(1. if j%3==0 else 2.)
		for i in count:
			var t=i/float(RATE)
			var x=TAU*pitch*t
			var bell=(sin(x)+.45*sin(x*2.006)+.27*sin(3.984*x))*exp(-7.*t) if notes[j] else 0.
			var bass=sin(TAU*root*t)*exp(-5.*t)
			var amp=minf(1.,minf(t*250.,(PERIOD-t)*36.))
			pcm.encode_s16((count*j+i)*2,int((bell*.33+bass*.46)*amp*29000.))
	return loop(pcm,RATE)

func loop(pcm,rate):
	var audio=AudioStreamWAV.new()
	audio.data=pcm
	audio.mix_rate=rate
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.loop_end=pcm.size()/2
	return audio

func _ready():
	for node in [tune,rumble,fx,footsteps,pursuit,breath,impact,room_tone,drums,lookout]:add_child(node)
	tune.stream=music_box()
	tune.volume_db=-15.
	tune.play()
	rumble.stream=preload("res://sound/pulse.wav")
	rumble.volume_db=-55.
	drums.stream=chase_waltz()
	pursuit.stream=preload("res://audio/assets/anxiety.ogg").duplicate()
	pursuit.stream.loop=true
	for p in [footsteps,lookout]:
		p.max_distance=16.
		p.unit_size=3.2
		p.max_db=-7.

func cue(key):
	if retired:return
	fx.stream={"tap":preload("res://sound/window_tap.wav"),"crack":preload("res://sound/rail_glass.wav"),
		"end":preload("res://sound/chime.wav"),"grab":preload("res://sound/window_catch.wav")}[key]
	if cotton:fx.stream=preload("res://sound/cotton_tap.wav")
	fx.pitch_scale=1.
	fx.volume_db=-9.
	fx.play()

func layer(player,db,dt):
	if not player.playing:
		if db<=-55.:return
		player.volume_db=-47.
		player.play()
	player.volume_db=move_toward(player.volume_db,db,dt*(94. if db>player.volume_db else 39.))
	if player.volume_db<=-55.:player.stop()

func step_sound(g,pos,running):
	if retired:return
	footsteps.global_position=pos+Vector3.UP*.19
	footsteps.stream=preload("res://sound/cotton_step.wav") if cotton else BOOTS[heel%4]
	footsteps.pitch_scale=[.94,1.02,.98,1.04][heel%4]*(1. if running else .87)
	footsteps.volume_db=-16. if cotton else (-6. if running else -11.)
	if not g.can_touch(g.actor):footsteps.volume_db-=11.
	footsteps.play()
	heel+=1

func field(g,state,pos,distance):
	var chapter=g.acts.stage
	if g.phase==g.CAUGHT:
		footsteps.stop()
		lookout.stop()
		return
	if chapter==1 and state!=prior_state:
		prior_state=state
		if state==Patrol.NOTICE or state==Patrol.CHASE:
			lookout.global_position=pos+Vector3.UP*1.45
			lookout.stream=preload("res://sound/relay.wav") if state==Patrol.NOTICE else preload("res://sound/window_breath.wav")
			if cotton:lookout.stream=preload("res://sound/cotton_call.wav")
			lookout.volume_db=-15. if cotton else -6.
			if not g.can_touch(g.actor):lookout.volume_db-=11.
			lookout.play()
		else:lookout.stop()
	if lookout.playing:lookout.global_position=pos+Vector3.UP*1.45
	# Two audible steps from behind during the short interval before the
	# double turns. They use its actual position, even with no torch on.
	if chapter==3 and g.acts.corridor.dark and g.phase==g.SEARCH:
		if cut_steps<2 and g.acts.corridor.blackout_time>=.81+cut_steps*.52:
			step_sound(g,pos,false)
			cut_steps+=1
	if chapter==1 or g.phase==g.PURSUIT:
		var running=state==Patrol.CHASE or g.phase==g.PURSUIT
		var moved=pos.distance_to(last_pos)
		if moved<1.:stride+=moved
		last_pos=pos
		if stride>=(1.04 if running else .81):
			stride=0.
			if distance<16.:step_sound(g,pos,running)

func mix(dt,chase,pos,distance,patrol_state=0):
	if retired:return
	var g=get_parent()
	var act=g.acts.stage
	field(g,patrol_state,pos,distance)
	var records=g.acts.seats.size() if act==1 else 0
	var running=chase and g.phase!=g.CAUGHT
	var alarm=patrol_state==Patrol.NOTICE and distance<10.
	var final_run=act==3 and running
	var heat=1. if running else (.49 if alarm else 0.)
	tension=move_toward(tension,heat,dt*(3. if heat>tension else .84))
	var wobble=.012*sin(g.clock*1.9)+.009*sin(g.clock*6.1)
	var pitch=[.96,.92,.82,.74,.74][act]+records*(wobble-.049)
	var volume=-16.-17.*tension
	if failing:
		var cut=g.acts.corridor.surge
		var slip=smoothstep(.53,.81,sin(36.*g.clock))
		pitch*=1.-.53*cut-.15*slip
		volume-=slip*18.+cut*6.
	pitch-=.29*tension
	if cotton:
		pitch=1.
		volume=-16.
	tune.pitch_scale=move_toward(tune.pitch_scale,maxf(.22,pitch),dt*(3.8 if failing else .61))
	if records==4:volume=-65.
	tune.volume_db=move_toward(tune.volume_db,volume,dt*(155. if failing else 32.))
	if tune.volume_db<=-61.:tune.stop()
	if cotton:return
	var near=1.-smoothstep(1.6,12.,distance)
	var build=smoothstep(0.,17.,g.since) if final_run else 0.
	var stress=near*.52+build*.48
	drums.pitch_scale=.92+stress*.22
	layer(drums,-21.+stress*9. if running else -65.,dt)
	layer(rumble,-23.+near*11. if running or alarm else -65.,dt)
	layer(pursuit,-20.+stress*9. if final_run else -65.,dt)

func hold(on):
	for node in get_children():node.stream_paused=on
