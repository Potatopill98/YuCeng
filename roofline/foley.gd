extends Node3D
const R=preload("res://roofline/trail.gd")
const FILES:=[preload("res://roofline/audio/motor.res"),preload("res://roofline/audio/sole.res"),
	preload("res://roofline/audio/mesh.res"),preload("res://roofline/audio/pin.res"),
	preload("res://roofline/audio/wool.res"),preload("res://roofline/audio/hall.res"),
	preload("res://roofline/audio/roller.res"),preload("res://roofline/audio/stop.res"),
	preload("res://roofline/audio/cloth.res"),preload("res://roofline/audio/reply.res"),
	preload("res://roofline/audio/catch.res")]
var tracks:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0,0]
var pads:=0
var chuffs:=0
var carriage:=.0
func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in FILES.size():
			var player:=AudioStreamPlayer3D.new()
			add_child(player)
			player.stream=FILES[i]
			player.max_distance=77. if i==0 else 24.
			player.unit_size=19.8 if i==0 else (9.12 if i==9 else 3.16)
			tracks.append(player)
	cue(0,Vector3(31.,.239,-17.),-27.71)

func cue(i:int,p:Vector3,db:float,tune:=1.)->void:
	hits[i]+=1
	if tracks.is_empty():return
	var speaker:=tracks[i]
	speaker.position=p
	speaker.volume_db=db
	speaker.pitch_scale=tune
	speaker.play()

func update(r:R,p:Vector3,dt:float,travel:float)->void:
	if pads!=r.paces:
		pads=r.paces
		cue(2 if p.z<-32. or (p.x>46. and p.x<56.) else 1,p,-18.9,.945 if pads%2 else 1.028)
	if hits[3]!=r.mounts:cue(3,p+Vector3.UP*1.38,-17.)
	if chuffs!=r.drags:
		chuffs=r.drags
		cue(4,p+Vector3(.0,1.34,-.446),-15.3,.925 if chuffs%2 else 1.064)
	if hits[5]!=r.low_steps:cue(5,p,-18.131,.966 if r.low_steps%2 else 1.091)
	carriage=maxf(.0,carriage-dt)
	if r.mode==R.CART and travel>.0001 and carriage<=.0:
		cue(6,p+Vector3.UP*1.644,-15.055,.956 if hits[6]%2 else 1.032)
		carriage=.432
	if hits[7]!=r.handoffs:cue(7,p+Vector3.UP*1.5,-14.8)
	if r.reveal>.036 and hits[8]==0:cue(8,R.MARK,-13.24)
	if r.reveal>1.454 and hits[9]==0:cue(9,Vector3(R.FAR_X,2.013,-10.),-11.9)
	if hits[10]!=r.rescue_count:cue(10,p,-17.093)

func mute(value:bool)->void:
	for speaker in tracks:speaker.stream_paused=value
func release()->void:
	for speaker in tracks:
		speaker.stream_paused=false
		speaker.stop()
