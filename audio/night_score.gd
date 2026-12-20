extends Node
# A listener's local mix. No new packets or gameplay clocks.
const ROOT="res://audio/assets/"
const School=preload("res://school/service.gd")
const Final=preload("res://runout/service.gd")
const ROOMS=["breath","current","breath","current","breath","current","register","current"]
const CHASE=["strings","strings","current","strings","strings","breath","current","strings"]
const VOICE=["keeper","glass","mirror","ticket","yard","","doll","case"]
const START=[0.,42.,34.,15.,65.,28.,0.,43.]
var room=AudioStreamPlayer.new()
var chase=AudioStreamPlayer.new()
var strike=AudioStreamPlayer.new()
const PressureAudio:=preload("res://audio/threshold.gd")
var pulse:=AudioStreamPlayer.new()
var intake:=AudioStreamPlayer.new()
var respite:=0.
var previous_heat:=0.
var witnesses=[]
var chapter=-1
var fallen=0
var failed=false
var risk=0.
var quiet=false
var suspended=false
var danger=0.
var enabled=false

func _ready():
	enabled=DisplayServer.get_name()!="headless" or "--sound-probe" in OS.get_cmdline_user_args()
	for p in [room,chase,strike,pulse,intake]:
		add_child(p)
		p.volume_db=-70.
	if not enabled: return
	pulse.stream=PressureAudio.clip("audio/threshold",true)
	intake.stream=PressureAudio.clip("audio/breathless",false)
	for i in 4:
		var p=AudioStreamPlayer3D.new()
		p.unit_size=4.
		p.max_distance=20.
		p.max_db=-12.
		p.volume_db=-14.
		add_child(p)
		witnesses.append(p)
	# A group catch can coincide with an alarm, glass and a door impact.
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i) is AudioEffectHardLimiter: return
	var ceiling=AudioEffectHardLimiter.new()
	ceiling.ceiling_db=-1.4
	AudioServer.add_bus_effect(0,ceiling)

func reset():
	chapter=-1
	previous_heat=0.
	respite=0.
	fallen=0
	failed=false
	danger=0.
	risk=0.
	if enabled:
		for p in get_children():
			p.stop()
			p.stream_paused=false
			p.stream=null
		suspended=false

func _exit_tree():
	reset()

func loop_clip(id):
	var track=load(ROOT+id+".ogg").duplicate()
	track.loop=true
	return track

func select_room(index):
	reset()
	chapter=index
	room.stream=loop_clip(ROOMS[index])
	chase.stream=loop_clip(CHASE[index]) if index!=7 else null
	if VOICE[index]!="":
		strike.stream=load(ROOT+"strike_"+VOICE[index]+".ogg")
		for p in witnesses: p.stream=strike.stream

func fade(p,db,dt,attack,release,offset=0.):
	if db>-59. and not p.playing:
		p.volume_db=-48.
		p.play(offset)
	if not p.playing: return
	p.volume_db=move_toward(p.volume_db,db,dt*(attack if db>p.volume_db else release))
	if p.volume_db<=-59.: p.stop()

func update(g,dt):
	if not enabled: return
	var r=g.game
	var a=r.peers.get(r.me)
	if not a: return
	var index=7 if g.in_runout else 6 if g.in_school else 5 if g.in_early else 4 if g.in_yard else 3 if g.in_rail else 2 if g.in_bath else 1 if g.in_garage else 0
	if index!=chapter: select_room(index)
	var wait=g.paused and not r.online and r.outcome==r.PLAY
	if suspended!=wait:
		suspended=wait
		for p in get_children(): p.stream_paused=wait
	var defeat=g.in_runout and r.outcome==r.LOST
	var mask=0
	var soft=g.level.lighting.reduced
	var trim=5. if soft else 0.
	for member in r.peers.values():
		if not member.down or g.in_runout: continue
		var bit=1<<member.slot
		mask|=bit
		if g.cotton or fallen&bit or not strike.stream or r.time_passed-member.get("fell_at",r.time_passed)>.72: continue
		if a.slot==member.slot:
			strike.volume_db=-4.5-trim
			strike.play()
		else:
			var p=witnesses[member.slot]
			p.global_position=member.p+Vector3.UP*(member.alt+1.2)
			p.volume_db=-14.-trim
			p.play()
	fallen=mask
	if defeat and not failed and not g.cotton:
		strike.volume_db=-3.4-trim
		strike.play()
	failed=defeat
	if g.cotton:
		if not quiet:
			for p in get_children(): p.stop()
		quiet=true
		previous_heat=0.
		danger=0.
		return
	quiet=false
	if suspended: return
	var base=-19.
	var heat=clampf(risk,0.,1.)
	var playing=r.outcome==r.PLAY and not a.down
	var start=0.
	match chapter:
		0:
			base=-17. if r.noise_count else -24.
			if r.noise_count: heat=1.-smoothstep(1.,12.,a.p.distance_to(r.keeper_pos))
		1: base=-20.
		2:
			base=-18.
			heat=smoothstep(.24,.96,r.ritual.pressure/r.ritual.LIMIT)
		3: base=-22.
		4: base=-16.
		5:
			base=-24.
			heat=minf(heat,.34)
		6:
			var alarm=r.school.fault_bits!=0
			var watched=r.school.signal_at(r.time_passed)==School.STOP
			base=-34. if alarm else -14. if watched else -20.
			heat=(1. if r.school.fault(a,r.time_passed) else .52) if alarm else 0.
		7:
			var b=r.runout
			var running=b.phase==Final.FLEE and b.in_party(a) and not b.finished(a)
			playing=playing and (b.phase==Final.WAIT or running)
			base=-17. if not running else -28.
			if running and b.age(r.time_passed)<.72: base=-42.
			heat=.68+.32*(1.-smoothstep(2.,17.,a.p.distance_to(b.hunter))) if running and b.age(r.time_passed)>.72 else 0.
			start=4.
	danger=move_toward(danger,heat,dt*(6. if heat>danger else 1.85))
	var db=lerpf(-24.,-9.,danger) if danger>.065 else -65.
	if chapter==7: db-=2.
	if chapter==6 and heat==0.: db=-65.
	var duck=8.*danger if chapter<6 else 0.
	# Local stress response. Do not mask school commands, capture dialogue
	# or the independently orchestrated breach.
	respite=maxf(0.,respite-dt)
	if chapter<7 and playing:
		var score_level=clampf(danger,.0,1.)
		var layer=-40.+score_level*23. if score_level>.085 else -66.
		if chapter==6:layer-=7.
		pulse.pitch_scale=lerpf(.77,1.17,score_level)
		fade(pulse,layer-trim,dt,31.,23.)
		if previous_heat<.72 and danger>=.72 and respite<=0. and chapter!=6:
			intake.pitch_scale=.91+chapter*.033
			intake.volume_db=-16.-trim
			intake.play()
			respite=11.
		if score_level>.56:duck+=2.
		previous_heat=danger
	else:
		if pulse.playing:pulse.stop()
		if intake.playing:intake.stop()
		previous_heat=0.
	if chapter==7:
		if r.runout.phase==Final.FLEE:base=-41.
		fade(room,base-trim if playing else -65.,dt,17.,88.,START[chapter])
		return
	fade(room,base-duck-trim if playing else -65.,dt,17.,32. if playing else 190.,START[chapter])
	fade(chase,db-trim if playing else -65.,dt,117. if chapter==6 else 65.,66. if playing else 245.,start)
