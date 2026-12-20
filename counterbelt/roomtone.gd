extends Node3D
const R:=preload("res://counterbelt/rules.gd")
const BANK:=[preload("res://counterbelt/pcm/pull.res"),preload("res://counterbelt/pcm/loose.res"),preload("res://counterbelt/pcm/tread.res"),
	preload("res://counterbelt/pcm/buffer.res"),preload("res://counterbelt/pcm/clamp.res"),preload("res://counterbelt/pcm/grille.res"),
	preload("res://counterbelt/pcm/creep.res"),preload("res://counterbelt/pcm/drive.res"),preload("res://counterbelt/pcm/basin.res")]
const GAIN:=[-17.9,-18.4,-25.6,-16.7,-18.1,-23.1,-19.6,-27.3,-29.5]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0]
var mixed:=0

func _ready()->void:
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--cb-voices"):
		for i in BANK.size():
			var s:=AudioStreamPlayer3D.new()
			s.stream=BANK[i]
			s.unit_size=12.48 if i in [R.HUM,R.WATER] else 3.79
			s.max_distance=28.
			s.attenuation_filter_cutoff_hz=10750.
			s.volume_db=GAIN[i]
			add_child(s)
			channels.append(s)
	say(R.HUM,Vector3(-2.071,.183,-4.631))
	say(R.WATER,Vector3(6.438,-.417,-2.093))

func _clicks(_t:Array,_d:float,_p:float,_r:float)->AudioStreamWAV:return BANK[R.RUBBER]

func say(i:int,at:Vector3)->void:
	hits[i]+=1
	if channels.is_empty():return
	var voice:=channels[i]
	voice.position=at
	if i in [R.GRAB,R.LET_GO,R.RUBBER]:voice.pitch_scale=.939+.029*(hits[i]%5)
	voice.play()
	mixed+=1

func tick(state:R)->void:
	for event in state.events:say(event[0],event[1])
	state.events.clear()
	if not channels.is_empty():
		channels[R.HUM].volume_db=GAIN[R.HUM]-4.2*smoothstep(.624,1.203,state.parked_age)

func paused(value:bool)->void:
	for voice in channels:
		if voice.playing:voice.stream_paused=value

func stop(release:=false)->void:
	for voice in channels:
		voice.stream_paused=false
		voice.stop()
		if release:voice.stream=null
