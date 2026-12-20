extends SceneTree
## Authored mono PCM, damped resonators and filtered noise only. Two early
## gym reflections and a short diffuse tail on the heavy objects. Offline.
const RATE:=22050
const BANK:=["grip","prick","slip","bell","turn","sole","lift","rest","click","tooth","stamp","catch","room"]
const LENGTH:=[.317,.576,.419,1.24,.437,.523,1.34,1.451,.489,.432,1.741,.723,4.2]

func _initialize()->void:
	var total:=0
	for k in BANK.size():
		var wave:=make(k)
		var err:=ResourceSaver.save(wave,"res://secondshift/audio/"+BANK[k]+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:quit(1);return
		total+=wave.data.size()
	print("SHIFT_SOUND ",BANK.size()," clips / ",total," bytes")
	quit()

func make(k:int)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=129377+k*79
	var wave:=AudioStreamWAV.new()
	var dur:float=LENGTH[k]
	var loop:=k==12
	var size:=roundi(dur*RATE)
	var overlap:=3741 if loop else 0
	var raw:=PackedFloat32Array()
	raw.resize(size+overlap)
	var mid:=.0
	var low:=.0
	var peak:=.000001
	var prev:=.0
	for i in raw.size():
		var t:=float(i)/RATE
		var z:=rng.randf_range(-1.,1.)
		low=lerpf(low,z,.024)
		mid=lerpf(mid,z,.18)
		var high:=z-prev
		prev=z
		var s:=.0
		if loop:
			var glow:=.7+.142*sin(2.31*t)+.078*sin(4.119*t)
			s=(.036*sin(TAU*t*49.974)+.021*sin(TAU*t*99.967)+.009*sin(TAU*t*299.971)+.266*low)*glow
			s+=.018*sin(TAU*t*79.7+.24*sin(t*2.032))+.006*mid
		elif k in [6,7]:
			var span:=.687 if k==6 else 1.107
			var phase:=t*(17.33+.5*sin(t*5.))
			var reel:=.69*mid+.172*low+.013*high+.073*sin(phase*TAU*5.51)
			s+=reel*exp(-fposmod(phase,1.)*5.6)*(1.-smoothstep(span-.089,span,t))
			s+=(.374*low+.059*sin(TAU*(67.*t+t*t*23.)))*sin(minf(1.,t/span)*PI)
			var impact:=t-span
			if impact>=.0:s+=(.51*mid+.343*low+.117*sin(TAU*impact*79.2))*exp(-impact*22.)
		elif k in [3,10]:
			var root:=689. if k==3 else 146.71
			var hit:=1. if k==3 else .654
			for j in 4:
				var harm:float=[1.,2.133,3.111,4.007][j]
				s+=hit*(.139/(j+1))*sin(TAU*t*root*harm)*exp(-t*(5.2+j*2.79))
			s+=(.42*mid+.158*low)*exp(-t*62.)
			if k==10:
				for q in [.071,.204,.682]:
					var u:float=t-q
					if u>=.0:s+=(.643*mid+.309*low+.188*sin(TAU*u*64.023))*exp(-u*29.)*(1.-q)
				s+=sin(TAU*t*53.23)*.048*exp(-t*2.82)
		else:
			var f:float=[176.,246.,104.,0.,311.,67.7,0.,0.,413.,187.,0.,86.][k]
			var rate:=11. if k in [4,2] else 27.2
			for j in (4 if k in [1,4] else 2):
				var u:=t-.005-j*(.048 if k!=5 else .028)
				if u<.0:continue
				var chirp:=TAU*(f*u+(-41.3 if k in [2,8] else 26.91)*u*u)
				s+=(.185*sin(chirp)+.058*sin(chirp*2.918)+.39*mid+.371*low)*exp(-u*rate)/(1.+j)
				s+=.044*high*exp(-u*73.)
		if not loop:
			if i>936:s+=.168*raw[i-936]
			if i>1863:s+=.161*raw[i-1863]
			if i>3061:s+=.114*raw[i-3061]
			s*=smoothstep(.0,.004,t)*(1.-smoothstep(dur-.059,dur,t))
		raw[i]=s
		peak=maxf(peak,absf(s))
	var data:=PackedByteArray()
	data.resize(size*2)
	for i in size:
		var v:=raw[i]
		if i<overlap:v=lerpf(raw[i+size],v,smoothstep(.0,float(overlap),float(i)))
		data.encode_s16(2*i,roundi(23814.*v/peak))
	wave.data=data
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=RATE
	if loop:wave.loop_mode=AudioStreamWAV.LOOP_FORWARD;wave.loop_end=size
	return wave