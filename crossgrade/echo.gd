extends Node3D
const R:=preload("res://crossgrade/arc.gd")
const BANK:=[preload("res://crossgrade/pcm/toe.res"),preload("res://crossgrade/pcm/pull.res"),
	preload("res://crossgrade/pcm/clasp.res"),preload("res://crossgrade/pcm/wire.res"),
	preload("res://crossgrade/pcm/knock.res"),preload("res://crossgrade/pcm/open.res"),
	preload("res://crossgrade/pcm/hum.res"),preload("res://crossgrade/pcm/tread.res")]
const GAIN:=[-22.5,-19.4,-20.7,-17.3,-16.9,-18.9,-31.6,-21.4]
var voices:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0]
var stride:=.0
var mixed:=0

func _ready()->void:
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--cross-voices"):
		for i in BANK.size():
			var v:=AudioStreamPlayer3D.new()
			v.stream=BANK[i]
			v.unit_size=6.7 if i==R.Sound.HUM else 3.163
			v.max_distance=27.414 if i==R.Sound.HUM else 16.194
			v.attenuation_filter_cutoff_hz=8591.
			v.volume_db=GAIN[i]
			add_child(v)
			voices.append(v)
	say(R.Sound.HUM,Vector3(.23,4.71,-.46))

func _clicks(_t:Array,_d:float,_p:float,_r:float)->AudioStreamWAV:return BANK[R.Sound.TOE]

func say(i:int,p:Vector3)->void:
	hits[i]+=1
	if voices.is_empty():return
	var v:=voices[i]
	v.position=p
	v.pitch_scale=.965 if i in [R.Sound.TOE,R.Sound.TREAD] and hits[i]%2==0 else 1.
	v.play()
	mixed+=1

func tick(s:R,p:Vector3,d:float)->void:
	for c in s.clicks:say(c[0],c[1])
	s.clicks.clear()
	stride+=d
	var step:=.512 if s.active() else .721
	if stride>=step:
		stride-=step
		say(R.Sound.TREAD if s.active() else R.Sound.TOE,p)

func paused(value:bool)->void:
	for v in voices:
		if v.playing:v.stream_paused=value

func stop(release:=false)->void:
	for v in voices:
		v.stream_paused=false
		v.stop()
		if release:v.stream=null
