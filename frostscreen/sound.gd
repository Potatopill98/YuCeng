extends Node3D
const BANK:=[ "slide", "pane", "release", "veil", "cup", "latch", "drop", "sill", "air" ]
const GAINS:=[-17.5,-12.7,-21.1,-16.4,-19.3,-14.7,-23.4,-19.7,-27.3]
const DISTANCE:=[24.,18.,13.,23.,10.,17.,10.,12.,37.3]
var hits:Array[int]=[0,0,0,0,0,0,0,0,0]
var speakers:Array[AudioStreamPlayer3D]=[]
var stream_count:=0
var silent:=false

func _ready()->void:
	var sound_enabled:=(DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--fs-silent")) or OS.get_cmdline_user_args().has("--fs-voices")
	if sound_enabled:
		for i in BANK.size():
			var speaker:=AudioStreamPlayer3D.new()
			speaker.name="GlassBank%d"%i
			speaker.stream=load("res://frostscreen/audio/"+BANK[i]+".res") as AudioStreamWAV
			speaker.volume_db=GAINS[i]
			speaker.max_distance=DISTANCE[i]
			speaker.unit_size=14.0 if i==8 else 5.10
			speaker.attenuation_filter_cutoff_hz=11430.0
			speaker.max_polyphony=1
			add_child(speaker)
			speakers.append(speaker)
	play_at(8,Vector3(1.12,2.84,1.6))

func play_at(i:int,p:Vector3)->void:
	hits[i]+=1
	if speakers.is_empty() or silent:return
	var speaker:=speakers[i]
	if speaker.stream==null:return
	speaker.position=p
	speaker.play()
	stream_count+=1

func consume(events:Array[Array])->void:
	for e in events:play_at(e[0],e[1])
	events.clear()

func hold(value:bool)->void:
	for speaker in speakers:speaker.stream_paused=value

func stop_audio()->void:
	for speaker in speakers:
		speaker.stop()
		speaker.stream_paused=false
