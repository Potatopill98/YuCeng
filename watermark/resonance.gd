extends Node3D
const L:=preload("res://watermark/level.gd")
const BANK:=[preload("res://watermark/audio/rocker.res"),preload("res://watermark/audio/stop.res"),
	preload("res://watermark/audio/detent.res"),preload("res://watermark/audio/brine.res"),
	preload("res://watermark/audio/drain.res"),preload("res://watermark/audio/relief.res"),
	preload("res://watermark/audio/suction.res"),preload("res://watermark/audio/bolt.res"),
	preload("res://watermark/audio/screen.res"),preload("res://watermark/audio/open.res"),
	preload("res://watermark/audio/motor.res"),preload("res://watermark/audio/breath.res")]
const DB:=[-15.8,-14.9,-17.7,-12.5,-11.8,-15.1,-12.7,-13.3,-15.6,-13.8,-20.1,-24.2]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0,0,0]
var count:=0
var running:=false
func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in BANK.size():
			var ch:=AudioStreamPlayer3D.new()
			ch.stream=BANK[i]
			ch.volume_db=DB[i]
			ch.unit_size=12.6 if i==11 else (5.12 if i in [3,4,5,6,7,8,9,10] else 2.38)
			ch.max_distance=31.
			ch.attenuation_filter_cutoff_hz=11200.
			add_child(ch)
			channels.append(ch)
	hit(11,Vector3(.0,3.271,1.82))

func hit(i:int,where:Vector3)->void:
	hits[i]+=1
	if channels.is_empty():return
	var ch:=channels[i]
	ch.position=where
	if i in [3,4]:ch.pitch_scale=1.087-.079*hits[i]
	ch.play()
	count+=1

func tick(c:L)->void:
	for e in c.events:hit(e[0],e[1])
	c.events.clear()
	var pumping:=c.pumping()
	if running!=pumping:
		running=pumping
		if running:hit(10,Vector3(-6.97,2.081,9.312))
		elif not channels.is_empty():channels[10].stop()
	if running and not channels.is_empty():
		channels[10].pitch_scale=.916+.16*c.level
		channels[10].volume_db=DB[10]-6.*(1.-c.output)
func hold(value:bool)->void:
	for ch in channels:ch.stream_paused=value
func stop()->void:
	for ch in channels:
		ch.stream_paused=false
		ch.stop()
