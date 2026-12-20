extends Node3D
const R:=preload("res://expansionjoint/travel.gd")
const BANK:=[preload("res://expansionjoint/pcm/warn.res"),
	preload("res://expansionjoint/pcm/piston.res"),
	preload("res://expansionjoint/pcm/seat.res"),
	preload("res://expansionjoint/pcm/clear.res"),
	preload("res://expansionjoint/pcm/pawl.res"),
	preload("res://expansionjoint/pcm/sole.res"),
	preload("res://expansionjoint/pcm/line.res"),
	preload("res://expansionjoint/pcm/plenum.res"),
	preload("res://expansionjoint/pcm/rain.res")]
const GAIN:=[-21.3,-24.4,-17.4,-23.7,-20.8,-27.7,-23.4,-31.6,-34.]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0]
var mixed:=0

func _ready()->void:
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--joint-voices"):
		for zone in 2:
			for i in BANK.size():
				var s:=AudioStreamPlayer3D.new()
				s.stream=BANK[i]
				s.unit_size=13.3 if i>=R.AIR else 4.031
				s.max_distance=25.812
				s.attenuation_filter_cutoff_hz=9150.
				s.volume_db=GAIN[i]
				add_child(s)
				channels.append(s)
	for i in 2:
		say(R.AIR,R.AXIS[i]+Vector3(.0,-1.826,.0),i)
		say(R.RAIN,R.AXIS[i]+Vector3(R.LEDGE[i],4.41,.0),i)

func _clicks(_t:Array,_d:float,_p:float,_r:float)->AudioStreamWAV:return BANK[R.GRIT]

func say(i:int,at:Vector3,bay:int)->void:
	hits[i]+=1
	if channels.is_empty():return
	var voice:=channels[i+bay*BANK.size()]
	voice.position=at
	voice.pitch_scale=.978 if bay==1 and i!=R.DRIVE else 1.
	voice.play()
	mixed+=1

func tick(state:R)->void:
	for event in state.events:say(event[0],event[1],event[2])
	state.events.clear()

func paused(value:bool)->void:
	for voice in channels:
		if voice.playing:voice.stream_paused=value

func stop(release:=false)->void:
	for voice in channels:
		voice.stream_paused=false
		voice.stop()
		if release:voice.stream=null
