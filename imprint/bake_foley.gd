extends SceneTree
## Original short dry cues. No recorded audio or runtime DSP.
const RATE:=22050
const CLIPS:=["line","pawl","rinse","shutter","expose","chair","grate","heel"]
const SECS:=[2.0,.38,1.91,.42,1.24,1.0,.99,.72]

func _initialize()->void:
	for i in CLIPS.size():
		var sound:=build(i)
		if ResourceSaver.save(sound,"res://imprint/audio/"+str(CLIPS[i])+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		print(CLIPS[i]," ",sound.data.size())
	quit(0)

func build(index:int)->AudioStreamWAV:
	var length:float=SECS[index]
	var n:=roundi(RATE*length)
	var buf:=PackedByteArray()
	buf.resize(2*n)
	var random:=RandomNumberGenerator.new()
	random.seed=287+index*423
	var lo:=0.
	var md:=0.
	var hi:=0.
	for k in n:
		var t:=float(k)/RATE
		var salt:=random.randf_range(-1.,1.)
		lo=lerpf(lo,salt,.022)
		md=lerpf(md,salt,.266)
		hi=lerpf(hi,salt,.618)
		var v:=0.
		match index:
			0:
				v=lo*.314+md*.041+sin(TAU*t*50.)*.13+sin(TAU*t*100.5)*.071+sin(TAU*t*193.)*.035
				v+=sin(TAU*(t*38.+sin(PI*t)*.07))*.102
			1,3:
				var peaks:=[.014,.084,.157] if index==1 else [.01,.042,.156,.182,.246]
				for onset in peaks:
					var d:float=t-onset
					if d>0.0:
						v+=exp(-34.*d)*(.28*md+.14*hi+.24*sin(TAU*129.*d)+.23*sin(TAU*557.*d))
						if index==3:v+=.26*sin(TAU*211.*d)*exp(-24.*d)
			2:
				v=md*.188+lo*.29+.032*hi
				for onset in [.017,.082,.36,.69,.93,1.03,1.41,1.79]:
					var d:float=t-onset
					if d>=0.:
						v+=exp(-19.*d)*(.17*hi+.31*md+.143*sin(TAU*d*(338.+d*1410.+onset*117.)))
			4:
				v=(lo*.73+md*.213+.162*sin(TAU*(65.*t+14.*t*t)))*sin(PI*t/length)
				v+=exp(-34.*fmod(t,.31))*(.18*md+.16*sin(TAU*309.*t))
			5:
				var squeak:=.191*sin(TAU*t*157.+.84*sin(TAU*13.*t))+.05*sin(TAU*t*426.)
				v=.91*lo+.24*md+squeak*(.62+sin(TAU*3.*t)*.31)
				v+=.072*sin(TAU*t*52.)+md*.224*exp(-41.*fmod(t,.16667))
			6:
				var lap:=fmod(t,.092)
				v=.856*lo+.243*md+exp(-33.*lap)*(.146*sin(TAU*221.*lap)+.17*sin(TAU*111.*lap)+.21*hi)
			7:
				for onset in [.012,.365]:
					var d:float=t-onset
					if d>=0.:v+=exp(-13.*d)*(.291*md+.16*hi+.48*sin(TAU*d*(89.-34.*d)))
		v*=smoothstep(0.,.009,t)*(1.-smoothstep(length-.024,length,t))
		buf.encode_s16(k*2,roundi(clampf(v,-.967,.967)*30100.))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=buf
	if index in [0,5]:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=n
	return wav
