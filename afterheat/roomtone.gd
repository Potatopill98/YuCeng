extends Node3D
const C:=preload("res://afterheat/level.gd")
const BANK:=[
	preload("res://afterheat/audio/lens.res"),
	preload("res://afterheat/audio/stow.res"),
	preload("res://afterheat/audio/relay.res"),
	preload("res://afterheat/audio/runner.res"),
	preload("res://afterheat/audio/catch.res"),
	preload("res://afterheat/audio/exhaust.res"),
	preload("res://afterheat/audio/isolation.res"),
	preload("res://afterheat/audio/lug1.res"),
	preload("res://afterheat/audio/lug2.res"),
	preload("res://afterheat/audio/lug3.res"),
	preload("res://afterheat/audio/bell.res"),
	preload("res://afterheat/audio/tone.res")]
const DB:=[-18.2,-19.7,-15.3,-19.5,-15.8,-17.1,-13.2,-12.8,-13.1,-11.7,-17.7,-26.1]
var hits:=[0,0,0,0,0,0,0,0,0,0,0,0]
var channels:Array[AudioStreamPlayer3D]=[]
var count:=0
func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in BANK.size():
			var voice:=AudioStreamPlayer3D.new()
			voice.name="Desk%02d"%i
			voice.stream=BANK[i]
			voice.volume_db=DB[i]
			voice.unit_size=16.52 if i==11 else (2.14 if i<2 else 5.04)
			voice.max_distance=42.
			voice.attenuation_filter_cutoff_hz=11190.
			add_child(voice)
			channels.append(voice)
	hit(11,Vector3(.0,2.86,.23))
func hit(i:int,p:Vector3)->void:
	hits[i]+=1
	if channels.is_empty():return
	var ch:=channels[i]
	ch.position=p
	if i in [2,3,4]:ch.pitch_scale=.95+.049*(hits[i]%4)
	ch.play()
	count+=1
func tick(c:C)->void:
	for e in c.events:hit(e[0],e[1])
	c.events.clear()
	if not channels.is_empty():channels[11].volume_db=DB[11]-11.*smoothstep(.0,.598,c.seconds)
func hold(value:bool)->void:
	for ch in channels:ch.stream_paused=value
func stop()->void:
	for ch in channels:
		ch.stream_paused=false
		ch.stop()
