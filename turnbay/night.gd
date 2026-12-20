extends Node3D
const C:=preload("res://turnbay/clutch.gd")
const BANK:=[preload("res://turnbay/audio/hold.res"),
	preload("res://turnbay/audio/floor.res"),
	preload("res://turnbay/audio/dog.res"),
	preload("res://turnbay/audio/roll.res"),
	preload("res://turnbay/audio/lock.res"),
	preload("res://turnbay/audio/return.res"),
	preload("res://turnbay/audio/glass.res"),
	preload("res://turnbay/audio/tip.res"),
	preload("res://turnbay/audio/wiper.res"),
	preload("res://turnbay/audio/clear.res"),
	preload("res://turnbay/audio/fan.res")]
const DB:=[-15.8,-15.3,-20.,-14.2,-13.9,-16.,-11.8,-12.3,-19.,-17.,-23.7]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0,0]
var count:=0
func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in BANK.size():
			var ch:=AudioStreamPlayer3D.new()
			ch.stream=BANK[i]
			ch.volume_db=DB[i]
			ch.unit_size=11.8 if i==10 else (4.47 if i in [3,1,4] else 2.267)
			ch.max_distance=30.
			ch.attenuation_filter_cutoff_hz=12600.
			add_child(ch)
			channels.append(ch)
	hit(10,Vector3(.0,3.817,2.84))
func hit(i:int,p:Vector3)->void:
	hits[i]+=1
	if channels.is_empty():return
	var ch:=channels[i]
	if i==5:channels[3].stop()
	if i==4:channels[5].stop()
	if i==3:channels[5].stop()
	ch.position=p
	ch.pitch_scale=1. if i not in [2,6,7] else .956+float(hits[i]%4)*.029
	ch.play()
	count+=1
func tick(r:C)->void:
	for e in r.events:hit(e[0],e[1])
	r.events.clear()
func hold(value:bool)->void:
	for ch in channels:ch.stream_paused=value
func stop()->void:
	for ch in channels:
		ch.stream_paused=false
		ch.stop()
