extends Node3D
## Stereo panning follows the real aisle, never a fixed channel. Clips are
## original offline resources; the headless harness logs events without audio.
const C=preload("res://closingshift/level.gd")
const BANK:=[
	preload("res://closingshift/audio/bell.res"),
	preload("res://closingshift/audio/clock.res"),
	preload("res://closingshift/audio/shutter.res"),
	preload("res://closingshift/audio/sill.res"),
	preload("res://closingshift/audio/reverse.res"),
	preload("res://closingshift/audio/close.res"),
	preload("res://closingshift/audio/heel.res"),
	preload("res://closingshift/audio/toe.res"),
	preload("res://closingshift/audio/roll.res"),
	preload("res://closingshift/audio/safe.res"),
	preload("res://closingshift/audio/china.res"),
	preload("res://closingshift/audio/flip.res"),
	preload("res://closingshift/audio/paw.res"),
	preload("res://closingshift/audio/fan.res"),
	preload("res://closingshift/audio/sole1.res"),
	preload("res://closingshift/audio/sole2.res")]
const DB:=[-12.5,-16.4,-16.1,-14.5,-18.7,-15.4,-15.8,-15.4,-15.7,-15.9,-17.7,-14.4,-18.2,-26.2,-20.8,-20.4]
var hits:=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var channels:Array[AudioStreamPlayer3D]=[]
var count:=0
var floor_pos:=C.START
var walked:=.0
var foot:=0
var rear:=Vector3.ZERO
func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in BANK.size():
			var voice:=AudioStreamPlayer3D.new()
			voice.name="Counter%02d"%i
			voice.stream=BANK[i]
			voice.volume_db=DB[i]
			voice.unit_size=8.15 if i<5 else (5.142 if i<14 else 1.785)
			voice.max_distance=40.
			voice.attenuation_filter_cutoff_hz=11300.
			voice.max_db=-4.
			add_child(voice)
			channels.append(voice)
	hit(13,Vector3(.0,3.372,.539))
func hit(i:int,p:Vector3)->void:
	hits[i]+=1
	if i==6 or i==7:rear=p
	if channels.is_empty():return
	var ch:=channels[i]
	ch.position=p
	if i in [1,2,3,6,7,12,14,15]:ch.pitch_scale=.966+.026*(hits[i]%4)
	ch.play()
	count+=1
func tick(c:C,p:Vector3,on_floor:bool)->void:
	for e in c.events:hit(e[0],e[1])
	c.events.clear()
	var dist:=floor_pos.distance_to(p)
	floor_pos=p
	if dist>.389 or not on_floor:walked=.0
	else:walked+=dist
	var step:=1.554 if c.in_run else 1.16
	if walked>=step:
		walked-=step
		hit(14+foot,p+Vector3((foot-.5)*.437,.072,.0))
		foot=1-foot
	if not channels.is_empty():
		channels[13].position=Vector3(.0,3.372,p.z-2.)
		channels[13].volume_db=DB[13]-(6.5 if c.in_run else (11. if c.stage==3 else .0))
func hold(value:bool)->void:
	for ch in channels:ch.stream_paused=value
func stop()->void:
	for ch in channels:
		ch.stream_paused=false
		ch.stop()