extends Node3D
const R:=preload("res://coldaisle/caster.gd")
const BANK:=[preload("res://coldaisle/audio/compressor.res"),preload("res://coldaisle/audio/grip.res"),
	preload("res://coldaisle/audio/patch.res"),preload("res://coldaisle/audio/brittle.res"),
	preload("res://coldaisle/audio/felt.res"),preload("res://coldaisle/audio/grate.res"),
	preload("res://coldaisle/audio/drop.res"),preload("res://coldaisle/audio/spring.res"),
	preload("res://coldaisle/audio/slot.res"),preload("res://coldaisle/audio/bearing.res"),
	preload("res://coldaisle/audio/sole.res"),preload("res://coldaisle/audio/start.res"),
	preload("res://coldaisle/audio/soft.res")]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0,0,0,0]
var count:=0
var press:=false
var events:=0
var sound_calls:=0

func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for stock in BANK:
			var node:=AudioStreamPlayer3D.new()
			node.stream=stock
			node.unit_size=3.615
			node.max_distance=19.
			node.attenuation_filter_cutoff_hz=15900.
			add_child(node)
			channels.append(node)
		channels[0].unit_size=11.
		channels[0].max_distance=29.
	hit(0,Vector3(2.,2.49,-13.),-23.3)

func hit(i:int,p:Vector3,gain:float,ratio:=1.)->void:
	hits[i]+=1
	if channels.is_empty():return
	var a:=channels[i]
	a.position=p
	a.volume_db=gain
	a.pitch_scale=ratio
	a.play()
	sound_calls+=1

func tick(r:R,p:Vector3)->void:
	var origin:=r.wheel()
	var gate:=Vector3(0.,1.256,-R.GATES[r.last_gate])
	if hits[1]!=r.grips:hit(1,r.hand(),-15.6)
	if count!=r.clacks:
		count=r.clacks
		if r.scrape>.21:hit(2,origin,-21.413+5.288*r.scrape,.825+.313*r.scrape)
	if r.strikes!=events:
		events=r.strikes
		if r.click_v>1.12:hit(3,origin,-18.04+1.167*r.click_v)
		else:hit(4,origin,-20.76,.891+.131*r.click_v)
	if hits[5]!=r.lifts:hit(5,gate,-13.4)
	if hits[6]!=r.drops:hit(6,gate,-10.457)
	if hits[7]!=r.misfeeds:hit(7,r.centre(),-12.31)
	if hits[8]==0 and r.parked:hit(8,R.SHELF,-13.78)
	if hits[9]!=r.replays:hit(9,R.SHELF,-12.521,.974)
	if hits[10]!=r.steps:hit(10,p,-17.761,1.075 if hits[10]%2==1 else .928)
	if hits[11]!=r.bumps:hit(11,origin,-17.5)
	if r.applied and not press:hit(12,origin+Vector3.UP*.63,-17.6)
	press=r.applied

func hold(yes:bool)->void:
	for ch in channels:ch.stream_paused=yes

func stop()->void:
	for ch in channels:
		ch.stream_paused=false
		ch.stop()
