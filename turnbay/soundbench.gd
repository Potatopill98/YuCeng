extends SceneTree
## A drawer's compressed return spring, chain dogs and dull taps
## behind wired glass. Offline synthesis only, no recorded source.
const RATE:=22050
const BANK:=["hold","floor","dog","roll","lock","return","glass","tip","wiper","clear","fan"]
const SECONDS:=[.416,.631,.167,2.321,.79,1.201,.291,.318,1.126,.553,3.876]
func _initialize()->void:
	var bytes:=0
	for k in BANK.size():
		var wave:=make(k)
		bytes+=wave.data.size()
		if ResourceSaver.save(wave,"res://turnbay/audio/"+BANK[k]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	print("TURN_AUDIO ",BANK.size()," same-bank PCM ",bytes)
	quit()
func make(k:int)->AudioStreamWAV:
	var wave:=AudioStreamWAV.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=427012+k*23
	var loop:=k==10
	var secs:float=SECONDS[k]
	var n:=roundi(secs*RATE)
	var overlap:=5023 if loop else 0
	var raw:=PackedFloat32Array()
	raw.resize(n+overlap)
	var slow:=.0
	var mid:=.0
	var peak:=.000001
	var noise:=.0
	for j in raw.size():
		var t:=float(j)/RATE
		var z:=rng.randf_range(-1.,1.)
		mid=lerpf(mid,z,.143)
		slow=lerpf(slow,z,.026)
		var hiss:=z-noise
		noise=z
		var body:=.0
		match k:
			10:
				body=.267*slow+.039*mid+.026*sin(2.15*t+sin(t*1.856)*2.88+TAU*49.55*t)
				body+=.031*sin(99.81*t*TAU)*(.69+.25*sin(4.08*t))+.015*sin(149.05*t*TAU)
			3,5:
				var h:=sin(PI*t/secs)
				body=(.38*slow+.19*mid+.02*hiss+.061*sin(53.1*TAU*t+.231*sin(171.*t)))*h
				body+=.039*sin(TAU*(118.13*t+10.*h))*(.12+h*.64)
				body+=.021*sin(TAU*(437.9*t+9.112*h))*(h*h)
			6,7:
				var f:=164.3 if k==6 else 201.81
				for i in 3:
					var e:=exp(-t*(17.2+i*8.12))/(1.+i)
					body+=.161*sin(t*TAU*f*(1.+i*1.31))*e
				body+=.395*mid*exp(-t*54.)+.522*slow*exp(-t*29.)
			8:
				var s:=sin(PI*t/secs)
				body=s*(.389*mid+.034*hiss+.08*slow)*(.6+.26*sin(34.*t))
				body+=.048*sin(TAU*(591.*t-124.*t*t+.035*sin(29.*t)))*pow(s,2.)
			_:
				var f:float=[136.,79.,289.,.0,113.,.0,.0,.0,.0,371.][k]
				for i in 3:
					var d:=t-i*(.019 if k==2 else .07)
					if d<.0:continue
					var speed:=36. if k==2 else 18.7
					var env:=exp(-d*speed)/(1.+i*.52)
					body+=(.371*mid+.571*slow+.052*hiss+.197*sin(TAU*d*f)+.113*sin(TAU*d*f*2.19))*env
		if not loop:
			if j>719:body+=.143*raw[j-719]
			if j>1191:body+=.113*raw[j-1191]
			body*=smoothstep(.0,.003,t)*(1.-smoothstep(secs-.047,secs,t))
		raw[j]=body
		peak=maxf(peak,absf(body))
	var data:=PackedByteArray()
	data.resize(2*n)
	for i in n:
		var v:=raw[i]
		if i<overlap:v=lerpf(raw[i+n],v,smoothstep(.0,float(overlap),float(i)))
		data.encode_s16(2*i,roundi(v/peak*23177.))
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.data=data
	wave.mix_rate=RATE
	if loop:wave.loop_mode=AudioStreamWAV.LOOP_FORWARD;wave.loop_end=n
	return wave
