extends Node3D
## One bounded spatial voice per baked cue; the chair rub follows actual travel.
const Rules=preload("res://imprint/negative.gd")
const FILES:=[
	preload("res://imprint/audio/line.res"),preload("res://imprint/audio/pawl.res"),
	preload("res://imprint/audio/rinse.res"),preload("res://imprint/audio/shutter.res"),
	preload("res://imprint/audio/expose.res"),preload("res://imprint/audio/chair.res"),
	preload("res://imprint/audio/grate.res"),preload("res://imprint/audio/heel.res")]
var voices:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0]
var was_wet:=-.01
var rubbed:=0.
var opened:=false
var clamped:=false
var prior_rail:=0.
var prior_slide:=0.
var prior_exposure:=false
var prior_grab:=false
var passed:=false
var heater:=0.
var prior_position:=0.

func _ready()->void:
	if DisplayServer.get_name()=="headless":return
	for i in FILES.size():
		var v:=AudioStreamPlayer3D.new()
		add_child(v)
		v.stream=FILES[i]
		v.max_distance=19.0
		v.volume_db=-12.0 if i!=0 else -38.0
		v.unit_size=4.05 if i!=0 else 7.1
		voices.append(v)
	voices[0].position=Vector3(-1.82,2.77,-6.16)
	voices[0].play()

func ping(i:int,p:Vector3)->void:
	hits[i]+=1
	if voices.is_empty():return
	voices[i].position=p
	voices[i].play()

func hold(yes:bool)->void:
	for v in voices:v.stream_paused=yes

func stop()->void:
	for v in voices:
		v.stream_paused=false
		v.stop()

func tick(r:Rules,dt:float)->void:
	var station:=Rules.TABLE+Vector3.UP*1.43
	if r.engaged and not prior_grab:ping(1,station)
	if r.slide!=prior_slide and r.slide in [0.,1.]:ping(1,station)
	if r.developing and not prior_exposure:ping(4,Vector3(0,1.6,.44))
	if not r.developing and prior_exposure:ping(3,Vector3(0,1.7,3.79))
	prior_grab=r.engaged
	prior_exposure=r.developing
	prior_slide=r.slide
	if r.soak>.0 and was_wet<=.0:ping(2,Rules.TRAY+Vector3.UP)
	if r.soak>1.83 and was_wet<=1.83:ping(3,Vector3(3.08,2.61,-16.72))
	if r.rail>0. and prior_rail<=.0:ping(6,Vector3(3,1.2,-16.57))
	if r.latched and not clamped:ping(1,Vector3(4.5,.75,-21.4))
	if not passed and r.moved>.29:
		# Two sounds behind the camera, and no extra team member.
		passed=true
		ping(7,Vector3(3,.14,-14.92))
	if r.door>0. and not opened:
		ping(6,Vector3(-3.9,1.14,-27.17))
		opened=true
	clamped=r.latched
	prior_rail=r.rail
	was_wet=r.soak
	rubbed=move_toward(rubbed,clampf(absf(prior_position-r.moved)/dt,0.,1.),dt*9.25)
	prior_position=r.moved
	if voices.is_empty():return
	heater=move_toward(heater,.13 if r.ready else 1.,dt*.86)
	voices[0].volume_db=linear_to_db(.152*maxf(.011,heater))
	var scrape:=voices[5]
	scrape.position=Vector3(r.chair_x(),.11,-21.37)
	if rubbed>.015 and not scrape.playing:scrape.play()
	if rubbed<=.015 and scrape.playing:scrape.stop()
	scrape.pitch_scale=.79+rubbed*.284
	scrape.volume_db=linear_to_db(maxf(.00001,rubbed*.343))
