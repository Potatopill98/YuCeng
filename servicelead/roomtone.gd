extends Node3D
const C=preload("res://servicelead/level.gd")
const BANK:=[preload("res://servicelead/audio/hook.res"),preload("res://servicelead/audio/turn.res"),
	preload("res://servicelead/audio/pull.res"),preload("res://servicelead/audio/limit.res"),
	preload("res://servicelead/audio/spring.res"),preload("res://servicelead/audio/lock.res"),
	preload("res://servicelead/audio/gate.res"),preload("res://servicelead/audio/taffy.res"),
	preload("res://servicelead/audio/wind.res")]
const GAINS:=[-17.3,-18.4,-23.9,-14.65,-17.43,-15.68,-21.19,-14.52,-26.13]
var hits:=[0,0,0,0,0,0,0,0,0]
var channels:Array[AudioStreamPlayer3D]=[]
var count:=0

func _ready()->void:
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--sl-voices"):
		for i in BANK.size():
			var box:=AudioStreamPlayer3D.new()
			box.name="Reel%02d"%i
			box.stream=BANK[i]
			box.volume_db=GAINS[i]
			box.unit_size=15.36 if i==C.WHIR else 4.266
			box.max_distance=31.5
			box.attenuation_filter_cutoff_hz=11400.
			add_child(box)
			channels.append(box)
	hit(C.WHIR,Vector3(-2.35,3.58,.26))

func hit(i:int,point:Vector3)->void:
	hits[i]+=1
	if channels.is_empty():return
	var speaker:=channels[i]
	speaker.position=point
	if i in [C.PULL,C.ROLLER,C.TAKE]:speaker.pitch_scale=.937+.021*(hits[i]%7)
	speaker.play()
	count+=1

func tick(c:C)->void:
	for e in c.events:hit(e[0],e[1])
	c.events.clear()
	if channels.is_empty():return
	if c.state==C.RETURNING:channels[C.RESET].position=c.tip_3d()
	elif channels[C.RESET].playing:channels[C.RESET].stop()
	channels[C.WHIR].volume_db=GAINS[C.WHIR]-15.*smoothstep(.79,1.28,c.phase) if c.state==C.SEATED else GAINS[C.WHIR]

func hold(value:bool)->void:
	for speaker in channels:speaker.stream_paused=value
func stop()->void:
	for speaker in channels:
		speaker.stream_paused=false
		speaker.stop()
