extends Node3D
## Independent sounds; no hearing-dependent rule. All timing is local.
const F=preload("res://ghostlamp/focus.gd")
const STOCK:=[preload("res://ghostlamp/audio/room.res"),preload("res://ghostlamp/audio/rail.res"),
	preload("res://ghostlamp/audio/lowtab.res"),preload("res://ghostlamp/audio/hightab.res"),
	preload("res://ghostlamp/audio/clutch.res"),preload("res://ghostlamp/audio/winch.res"),
	preload("res://ghostlamp/audio/brake.res"),preload("res://ghostlamp/audio/valve.res"),
	preload("res://ghostlamp/audio/step.res"),preload("res://ghostlamp/audio/sleeve.res"),
	preload("res://ghostlamp/audio/stop.res")]
var hits:=[0,0,0,0,0,0,0,0,0,0,0]
var channels:Array[AudioStreamPlayer3D]=[]
var started:=false
var tabs:=[0,0]

func _ready()->void:
	if DisplayServer.get_name()!="headless":
		for i in STOCK.size():
			var a:=AudioStreamPlayer3D.new()
			add_child(a)
			a.max_distance=23.6
			a.unit_size=6.13 if i==0 else 3.89
			a.stream=STOCK[i]
			channels.append(a)
	hit(0,Vector3(.0,2.761,1.08),-27.4)

func hit(i:int,origin:Vector3,db:float,tune:=1.)->void:
	hits[i]+=1
	if channels.is_empty():return
	var a:=channels[i]
	a.position=origin
	a.volume_db=db
	a.pitch_scale=tune
	a.play()

func tick(r:F,p:Vector3)->void:
	for i in 2:
		if r.chimes[i]>tabs[i] and started:hit(2+i,F.target(i),-15.1)
		tabs[i]=r.chimes[i]
	started=true
	if r.gears!=hits[1]:
		if r.shift_at.x!=.0:hit(1,r.light(),-13.3)
		else:hit(1,Vector3(.0,.275,r.z),-10.8,.79)
	if r.catches!=hits[4]:hit(4,p+Vector3.UP*.9,-16.)
	if r.locked and not hits[5]:hit(5,Vector3(F.AISLE,-.86,1.7),-14.3)
	if r.raise>=1. and not hits[6]:hit(6,Vector3(F.AISLE,.315,F.FRONT),-13.)
	if r.reveal>=.71 and not hits[7]:hit(7,F.HOUSE,-15.5)
	if r.steps!=hits[8]:hit(8,p,-15.92,.89 if r.steps%2==0 else 1.031)
	if r.reveal>=2.14 and not hits[9]:hit(9,F.SEAT+Vector3.UP*.81,-18.6)
	if r.clamp_hits!=hits[10]:hit(10,Vector3(.0,1.,4.1),-17.735)

func hold(yes:bool)->void:
	for a in channels:a.stream_paused=yes

func stop()->void:
	for a in channels:
		a.stream_paused=false
		a.stop()
