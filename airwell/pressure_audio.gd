extends Node3D
const RATE:=22050
enum Cue { REVERSE, LOCK, SERVICE, STOP, COUNTER }
const BED = preload("res://airwell/audio/pressure.res")
const RETURN_BED = preload("res://airwell/audio/return_bank_pump.tres")
const FlowView = preload("res://airwell/flow.gd")
# A second space behind the 02 shutter: sources on this side are not the A bridge fans.
const RETURN_AT := Vector3(-1.85,.62,-26.10)
const BAKED_CUES = [
	preload("res://airwell/audio/reverse.res"),
	preload("res://airwell/audio/lock.res"),
	preload("res://airwell/audio/service.res"),
	preload("res://airwell/audio/stop.res"),
	preload("res://airwell/audio/counter.res"),
]
var voices:Array[AudioStreamPlayer3D]=[]
var cues:Array[int]=[0,0,0,0,0]
var knocked_at:float=-999.0
var paused:=false
var speakers:Array[AudioStreamPlayer3D]=[]
var env:Array[float]=[0.0,0.0]
var return_voice:AudioStreamPlayer3D
var return_mix:=0.0
var return_started:=false
var guest_flow:=FlowView.new() # Read-only-in-game view of the existing host pressure clock.

func prepare()->void:
	if DisplayServer.get_name()=="headless":return
	var stream:AudioStreamWAV=BED
	for at in [Vector3(-5.45,1.35,3.9),Vector3(5.45,1.35,-9.1)]:
		var p:=AudioStreamPlayer3D.new()
		p.position=at
		p.stream=stream
		p.unit_size=4.8
		p.max_distance=16.0
		p.volume_db=-36.0
		add_child(p)
		p.play()
		speakers.push_back(p)
	for mode in Cue.size():
		var voice:=AudioStreamPlayer3D.new()
		voice.stream=BAKED_CUES[mode]
		voice.max_distance=10.0
		voice.unit_size=2.2
		voice.volume_db=[-10.0,-15.0,-13.0,-12.0,-10.5][mode]
		add_child(voice)
		voices.push_back(voice)
	return_voice=AudioStreamPlayer3D.new()
	return_voice.name="ReturnBankPump"
	return_voice.stream=RETURN_BED
	return_voice.position=RETURN_AT
	return_voice.unit_size=3.8
	return_voice.max_distance=13.8
	return_voice.volume_db=-80.0
	add_child(return_voice)

func pause_audio(state:bool)->void:
	if state==paused:return
	paused=state
	for p in speakers+voices:
		if p.stream_paused!=state:p.stream_paused=state
	if is_instance_valid(return_voice):
		return_voice.stream_paused=state

func hit(mode:int,at:Vector3,event_clock:float)->void:
	if mode==Cue.LOCK:
		if event_clock-knocked_at<.32:return
		knocked_at=event_clock
	cues[mode]+=1
	if mode>=voices.size():return
	voices[mode].position=at
	voices[mode].play()

func transient(mode:int)->AudioStreamWAV:
	# Dry electro-mechanical layers. Both variants are original samples with gentle attacks.
	var duration:float=[.31,.16,.79,.51,.22][mode]
	var count:=roundi(RATE*duration)
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	var noise:=RandomNumberGenerator.new()
	noise.seed=uint_value(mode)
	var low:=0.0
	var mid:=0.0
	var points:Array[float]=[.015,.122]
	if mode==Cue.LOCK:points=[.012]
	elif mode==Cue.SERVICE:points=[.025,.24,.45,.68]
	elif mode==Cue.STOP:points=[.018,.31,.385]
	elif mode==Cue.COUNTER:points=[.016,.062]
	var frequency:float=[190.0,109.0,87.0,115.0,477.0][mode]
	var decay:float=[29.0,34.0,18.0,18.0,51.0][mode]
	for i in count:
		var t:=float(i)/RATE
		var white:=noise.randf_range(-1.0,1.0)
		low=lerpf(low,white,.14)
		mid=lerpf(mid,white,.59)
		var total:=0.0
		for shape in points:
			var n:=t-shape
			if n<0.0:continue
			total+=smoothstep(0.0,.003,n)*exp(-n*decay)*(sin(TAU*n*frequency)*.35+(mid-low)*.40+sin(TAU*n*(frequency*2.45))*.09)
		if mode==Cue.SERVICE:
			total+=low*.30*smoothstep(.05,.11,t)*(1.0-smoothstep(.63,.76,t))*(.67+.33*cos(TAU*t*27.0))
		elif mode==Cue.STOP:
			total+=low*.28*smoothstep(.028,.053,t)*(1.0-smoothstep(.29,.46,t))
		total*=1.0-smoothstep(duration-.022,duration,t)
		bytes.encode_s16(i*2,roundi(clampf(total,-.92,.92)*24000.0))
	return pcm(bytes,false,count)

func uint_value(mode:int)->int:
	return 1740780+mode*9517

func pcm(bytes:PackedByteArray,loops:bool, count:int)->AudioStreamWAV:
	var out:=AudioStreamWAV.new()
	out.format=AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate=RATE
	out.data=bytes
	if loops:
		out.loop_mode=AudioStreamWAV.LOOP_FORWARD
		out.loop_end=count
	return out

func drive(dt:float,flow,running:bool)->void:
	for i in 2:
		var t:float=flow.phase(i)
		var early:=smoothstep(.36,.91,t)*(1.0-smoothstep(2.18,2.99,t))
		var peak:float=maxf(early*.32,flow.pulse(i))
		env[i]=lerpf(env[i],peak if running else 0.0,1.0-exp(-dt*9.0))
		if i>=speakers.size():continue
		var p:=speakers[i]
		p.volume_db=lerpf(-36.0,-24.0,smoothstep(0.0,.32,env[i]))+16.0*smoothstep(.32,1.0,env[i])
		p.pitch_scale=lerpf(.87,1.12,env[i])
		if p.playing and not running and env[i]<.022:p.stop()
		elif not p.playing and running:p.play()

func drive_guest(dt:float, received_clock:float, stopped:bool, real_door_phase:float)->void:
	# Reuse the same wind timing, not a client-side hazard or a new wire field.
	if is_finite(received_clock):
		guest_flow.clock=received_clock
	drive(dt,guest_flow,not stopped)
	reveal_return_bank(dt,real_door_phase)

func reveal_return_bank(dt:float, real_door_phase:float)->void:
	# Actual shutter movement is already authoritative. This only mixes one spatial loop.
	if paused or not is_finite(dt) or dt<=0.0 or not is_finite(real_door_phase):return
	var opening:=smoothstep(.13,.88,clampf(real_door_phase,0.0,1.0))
	return_mix=lerpf(return_mix,opening,1.0-exp(-dt*(14.0 if opening>return_mix else 8.0)))
	if not is_instance_valid(return_voice):return
	return_voice.volume_db=lerpf(-80.0,-17.0,pow(return_mix,.46))
	if return_mix>.025 and not return_started:
		return_voice.play()
		return_started=true
	elif return_mix<.008 and return_started:
		return_voice.stop()
		return_started=false

func synthesize()->AudioStreamWAV:
	# Same seeded noise twice so filters join the loop already stabilized.
	# The slow fan drone remains, with non-musical pressure and turbulent rumble over it.
	var count := RATE*3
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	var slow:=0.0
	var medium:=0.0
	var fast:=0.0
	for pass_number in 2:
		rng.seed=8362071
		for i in count:
			var white:=rng.randf_range(-1.0,1.0)
			slow=lerpf(slow,white,.010)
			medium=lerpf(medium,white,.059)
			fast=lerpf(fast,white,.31)
			if pass_number==0:continue
			var t:=float(i)/RATE
			var breath:=.79+.14*cos(TAU*t*6.0)+.07*sin(TAU*t*13.0)
			var beta:float=(medium-slow)*1.36+(fast-medium)*.24+slow*.95
			var rotor:=.071*sin(TAU*t*44.0)+.032*sin(TAU*t*88.0)+.026*sin(TAU*t*176.0)
			bytes.encode_s16(i*2,roundi(clampf(beta*breath+rotor,-.95,.95)*22500.0))
	return pcm(bytes,true,count)