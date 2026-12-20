extends Node3D
const R:=preload("res://dialtone/filter.gd")
const BANK:=[preload("res://dialtone/pcm/dial.res"),preload("res://dialtone/pcm/stop.res"),
	preload("res://dialtone/pcm/seat.res"),preload("res://dialtone/pcm/slide.res"),
	preload("res://dialtone/pcm/off.res"),preload("res://dialtone/pcm/vane.res"),
	preload("res://dialtone/pcm/sole.res"),preload("res://dialtone/pcm/hush.res"),
	preload("res://dialtone/pcm/breaks.res"),preload("res://dialtone/pcm/band.res")]
const GAIN:=[-17.31,-24.2,-21.92,-24.27,-17.34,-21.12,-26.97,-31.24,-26.51,-29.23]
var channels:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0,0,0,0,0]
var current:=[Vector2(-1.,-1.),Vector2(-1.,-1.)]
var mixed:=0
var halted:=false

func _ready()->void:
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--dial-voices"):
		for bay in 2:
			for i in BANK.size():
				var player:=AudioStreamPlayer3D.new()
				player.stream=BANK[i]
				player.unit_size=7.44 if i==R.HUM else 2.77
				player.max_distance=18.51 if i==R.HUM else (7.643 if i>=R.CUT else 13.41)
				player.attenuation_filter_cutoff_hz=8789.
				player.volume_db=GAIN[i] if i<R.CUT else -77.
				add_child(player)
				channels.append(player)
	for n in 2:
		say(R.HUM,Vector3(3.172 if n==0 else -3.18,3.43,-1.91 if n==0 else -17.211),n)
		for j in 2:say(R.CUT+j,R.Rx[n]+Vector3(.0,-.193,.0),n)

func _clicks(_t:Array,_d:float,_p:float,_r:float)->AudioStreamWAV:return BANK[R.STEP]
func say(i:int,p:Vector3,n:=0)->void:
	hits[i]+=1
	if channels.is_empty():return
	var voice:=channels[i+n*BANK.size()]
	voice.position=p
	voice.pitch_scale=.973 if n==1 and i<R.CUT else 1.
	voice.play()
	mixed+=1

func tick(state:R)->void:
	for event in state.events:say(event[0],event[1],event[2])
	state.events.clear()
	if channels.is_empty() or halted:return
	for i in 2:
		if current[i]==state.needle[i]:continue
		for j in 2:
			var player:=channels[i*BANK.size()+R.CUT+j]
			player.volume_db=GAIN[R.CUT+j]+linear_to_db(maxf(.001,state.needle[i][j]))
		current[i]=state.needle[i]
	if state.current==.0:
		halted=true
		for i in 2:
			for j in 2:channels[i*BANK.size()+R.CUT+j].stop()

func paused(value:bool)->void:
	for player in channels:
		if player.playing:player.stream_paused=value

func stop(release:=false)->void:
	for player in channels:
		player.stream_paused=false
		player.stop()
		if release:player.stream=null
