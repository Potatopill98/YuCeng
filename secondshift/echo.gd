extends Node3D
const R:=preload("res://secondshift/relay.gd")
const BANK:=[preload("res://secondshift/audio/grip.res"),preload("res://secondshift/audio/prick.res"),preload("res://secondshift/audio/slip.res"),
	preload("res://secondshift/audio/bell.res"),preload("res://secondshift/audio/turn.res"),preload("res://secondshift/audio/sole.res"),
	preload("res://secondshift/audio/lift.res"),preload("res://secondshift/audio/rest.res"),preload("res://secondshift/audio/click.res"),
	preload("res://secondshift/audio/tooth.res"),preload("res://secondshift/audio/stamp.res"),preload("res://secondshift/audio/catch.res"),
	preload("res://secondshift/audio/room.res")]
const DB:=[-15.6,-17.1,-18.2,-21.2,-16.2,-15.4,-15.93,-15.1,-14.7,-17.9,-9.94,-14.8,-23.8]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0,0,0,0]
var count:=0
func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in BANK.size():
			var player:=AudioStreamPlayer3D.new()
			player.stream=BANK[i]
			player.volume_db=DB[i]
			player.max_distance=35.
			player.unit_size=12.82 if i==12 else (5.82 if i==10 else 3.118)
			player.attenuation_filter_cutoff_hz=15000.
			add_child(player)
			channels.append(player)
	hit(12,Vector3(2.735,5.156,-9.443))
func hit(id:int,p:Vector3)->void:
	hits[id]+=1
	if channels.is_empty():return
	var a:=channels[id]
	a.position=p
	a.pitch_scale=.933 if id!=12 and p.z< -8.001 else 1.
	a.play()
	count+=1
func tick(r:R)->void:
	for event in r.sounds:hit(event[0],event[1])
	r.sounds.clear()
func hold(yes:bool)->void:
	for ch in channels:ch.stream_paused=yes
func stop()->void:
	for ch in channels:
		ch.stream_paused=false
		ch.stop()