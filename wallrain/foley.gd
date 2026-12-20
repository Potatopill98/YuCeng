extends Node3D
## Three interior rain emitters, a mechanical channel per action and bounded footsteps.
## There is deliberately no street emitter behind the wired glass.
const Rule=preload("res://wallrain/runoff.gd")
const FILES:=[
	preload("res://wallrain/audio/canal.res"),preload("res://wallrain/audio/canal.res"),
	preload("res://wallrain/audio/seam.res"),preload("res://wallrain/audio/handle.res"),
	preload("res://wallrain/audio/rollers.res"),preload("res://wallrain/audio/hinge.res"),
	preload("res://wallrain/audio/seat.res"),preload("res://wallrain/audio/boot.res"),
	preload("res://wallrain/audio/wade.res"),preload("res://wallrain/audio/boot.res")]
var voices:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0]
var previous:=-1
var last_stage:=0
var previous_count:=0
var last_gate:=-1
var liquid:=0.

func _ready()->void:
	if DisplayServer.get_name()=="headless":return
	for i in FILES.size():
		var track:=AudioStreamPlayer3D.new()
		add_child(track)
		track.stream=FILES[i]
		track.volume_db=-15.
		track.max_distance=15.5
		track.unit_size=5.5 if i<3 else 3.42
		track.max_polyphony=2 if i>=7 else 1
		voices.append(track)
	voices[0].position=Vector3(1.968,1.03,8.34)
	voices[1].position=Vector3(1.98,1.03,-4.3)
	voices[2].position=Vector3(3.55,1.56,-23.3)
	for i in 3:
		voices[i].volume_db=-22.5
		voices[i].play(.347 if i==1 else 0.)

func hit(i:int,p:Vector3,db:float,rate:=1.)->void:
	hits[i]+=1
	if voices.is_empty():return
	var t:=voices[i]
	t.volume_db=db
	t.pitch_scale=rate
	t.position=p
	t.play()

func hold(yes:bool)->void:
	for v in voices:v.stream_paused=yes

func stop()->void:
	for v in voices:
		v.stream_paused=false
		v.stop()

func tick(r:Rule,_at:Vector3,dt:float)->void:
	if r.station>=0:
		if previous!=r.station:hit(3,Rule.mount(r.station)+Vector3.UP,-12.7)
		if last_stage!=2 and r.stage==2:
			if r.station==2:hit(5,Vector3(2.54,2.892,-19.42),-12.)
			else:hit(4,Vector3(0.,2.93,-.76),-10.5)
		last_gate=r.station
	if previous_count!=r.latch_events:
		hit(6,Rule.BRIDGE[last_gate]+Vector3(0.,.81,4.22),-10.1)
		previous_count=r.latch_events
	last_stage=r.stage
	previous=r.station
	liquid=move_toward(liquid,r.mute,dt*3.1)
	if r.own_mark:hit(8 if r.own_wet else 7,r.own_at,-12.6-liquid*13.4,.979 if r.solo_steps%2 else 1.032)
	if r.phantom_moving:hit(9,r.boot(r.active_heel),-10.9-liquid*10.6,.979 if r.active_heel%2 else 1.032)
	if voices.is_empty():return
	voices[0].volume_db=-18.3+liquid*4.54
	voices[1].position.x=-r.shade_x()
	voices[1].volume_db=-19.7+liquid*5.8
	voices[2].volume_db=-14.2-r.wing*15.9
	voices[4].position.x=r.shade_x()
