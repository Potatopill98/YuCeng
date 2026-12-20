extends Node3D
const C:=preload("res://returntube/level.gd")
const BANK:=[preload("res://returntube/audio/cuff.res"),preload("res://returntube/audio/jaw.res"),
	preload("res://returntube/audio/roll.res"),preload("res://returntube/audio/punch.res"),
	preload("res://returntube/audio/basket.res"),preload("res://returntube/audio/dock.res"),
	preload("res://returntube/audio/hoist.res"),preload("res://returntube/audio/carbon.res"),
	preload("res://returntube/audio/guide.res"),preload("res://returntube/audio/motor.res")]
const GAINS:=[-17.9,-17.7,-19.1,-14.2,-16.3,-15.7,-22.4,-13.4,-20.1,-27.4]
var hits:=[0,0,0,0,0,0,0,0,0,0]
var channels:Array[AudioStreamPlayer3D]=[]
var count:=0
func _ready()->void:
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--rt-voices"):
		for i in BANK.size():
			var box:=AudioStreamPlayer3D.new()
			box.name="Return%02d"%i
			box.stream=BANK[i]
			box.unit_size=13.41 if i==C.MOTOR else 4.171
			box.max_distance=29.
			box.volume_db=GAINS[i]
			box.attenuation_filter_cutoff_hz=11300.
			add_child(box)
			channels.append(box)
	hit(C.MOTOR,Vector3(-1.116,2.811,-.31))

func hit(i:int,point:Vector3)->void:
	hits[i]+=1
	if channels.is_empty():return
	var speaker:=channels[i]
	speaker.position=point
	if i in [C.TAKE,C.DROP,C.TICK]:speaker.pitch_scale=.94+.03*(hits[i]%5)
	speaker.play()
	count+=1

func tick(c:C)->void:
	for e in c.events:hit(e[0],e[1])
	c.events.clear()
	if not channels.is_empty():
		channels[C.PASS].position=c.cylinder
		channels[C.MOTOR].volume_db=GAINS[C.MOTOR]-12.*smoothstep(.73,1.04,c.slot_age)

func hold(value:bool)->void:
	for speaker in channels:speaker.stream_paused=value
func stop()->void:
	for speaker in channels:
		speaker.stream_paused=false
		speaker.stop()
