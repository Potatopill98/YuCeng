extends Node3D
## The two latches and the dragging wood are localized. No remote player voice.
const R:=preload("res://ajar/latch.gd")
const SONG:=[preload("res://ajar/audio/ballast.res"),preload("res://ajar/audio/lever.res"),
	preload("res://ajar/audio/spring.res"),preload("res://ajar/audio/latch.res"),
	preload("res://ajar/audio/take.res"),preload("res://ajar/audio/wood.res"),
	preload("res://ajar/audio/screen.res"),preload("res://ajar/audio/scrape.res"),
	preload("res://ajar/audio/rubber.res"),preload("res://ajar/audio/porcelain.res")]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0]
var last_close:=0
var last_steps:=0
var last_pull:=0
var last_seat:=0
var last_far:=0
var last_met:=false
var last_stop:=R.ON_MARK
var last_screen:=false
var creak:=false
var cup:=false

func _ready()->void:
	if DisplayServer.get_name()=="headless":return
	for i in SONG.size():
		var a:=AudioStreamPlayer3D.new()
		add_child(a)
		a.stream=SONG[i]
		a.max_distance=17.
		a.unit_size=3.791 if i!=8 else 2.012
		a.max_polyphony=2 if i>0 else 1
		channels.append(a)
	hit(0,Vector3(0.,2.807,-3.72),-29.3)

func hit(id:int,p:Vector3,db:float,rate:=1.)->void:
	hits[id]+=1
	if channels.is_empty():return
	var a:=channels[id]
	a.position=p
	a.volume_db=db
	a.pitch_scale=rate
	a.play()

func tick(r:R,p:Vector3)->void:
	if last_pull!=r.pulls:hit(1,Vector3(.71,1.17,.0),-13.6)
	if last_close!=r.closures:hit(3,Vector3(.765,1.06,.0),-9.7)
	if last_seat!=r.seats:hit(5,R.mark(),-10.93)
	if last_steps!=r.steps:hit(8,r.last_at,-15.6,1.02 if r.steps%2 else .953)
	if last_stop!=r.stop:
		if r.stop==R.IN_HAND:hit(4,R.RACK if last_stop==R.ON_MARK else R.mark(),-13.)
		else:hit(5,R.RACK if r.stop==R.ON_MARK else R.mark(),-14.8,1.19)
	var swinging:=not r.stalled and not r.opening and r.leaf>0. and not r.seated
	if swinging and not creak:hit(2,Vector3(-.97,1.918,0.),-18.)
	if not swinging and creak and not channels.is_empty():channels[2].stop()
	creak=swinging
	if not last_screen and r.visited:hit(6,R.SCREEN+Vector3.UP,-11.52)
	if not cup and p.z<R.REPEAT-.98:
		hit(9,R.RACK+Vector3(.887,.93,-.59),-19.27)
		cup=true
	if last_far!=r.far_step:
		if r.far_step==1:hit(6,R.BACK+Vector3.UP*1.61,-12.7,.711)
		if r.far_step==2:hit(7,R.mark(true),-11.)
	if not last_met and r.met:hit(5,R.mark(true),-10.93)
	last_pull=r.pulls
	last_close=r.closures
	last_seat=r.seats
	last_steps=r.steps
	last_stop=r.stop
	last_screen=r.visited
	last_far=r.far_step
	last_met=r.met

func hold(yes:bool)->void:
	for v in channels:v.stream_paused=yes

func stop()->void:
	for v in channels:
		v.stream_paused=false
		v.stop()
