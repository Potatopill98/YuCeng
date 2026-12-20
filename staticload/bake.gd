extends SceneTree
## Offline generator. The runtime loads compressed 16-bit mono samples once.
const NAMES:=["well","rollers","chain","shoes","pawl","catch"]
const LENGTH:=[2.0,.88,1.0,.84,.47,.8]
const RATE:=22050
func _initialize()->void:
	for i in NAMES.size():
		var sample:=make(i)
		var path:="res://staticload/audio/"+str(NAMES[i])+".res"
		var error:=ResourceSaver.save(sample,path,ResourceSaver.FLAG_COMPRESS)
		if error!=OK:
			printerr("cannot bake: ",path," ",error)
			quit(1)
			return
		print(path," ",sample.data.size())
	quit()
func make(i:int)->AudioStreamWAV:
	var length:float=LENGTH[i]
	var n:=roundi(RATE*length)
	var data:=PackedByteArray()
	data.resize(n*2)
	var rand:=RandomNumberGenerator.new()
	rand.seed=178000+i*219
	var slow:=0.0
	var mid:=0.0
	for k in n:
		var t:=float(k)/RATE
		var white:=rand.randf_range(-1.0,1.0)
		slow=lerpf(slow,white,.013)
		mid=lerpf(mid,white,.28)
		var v:=0.0
		match i:
			0:
				v=.12*sin(TAU*t*48.0)+.052*sin(TAU*t*96.0)+.024*sin(TAU*t*101.5)+.042*cos(TAU*t*37.0)
				v+=slow*.41+mid*.046
			1:
				var s:=fmod(t,.22)
				v=slow*1.14+mid*.168+exp(-s*41.0)*(.24*sin(TAU*143.0*s)+.39*mid)
			2:
				var s:=fmod(t,.125)
				v=slow*1.13+mid*.11+.062*sin(TAU*76.0*t)
				v+=exp(-s*35.0)*(.21*sin(TAU*260.0*s)+.12*sin(TAU*376.0*s)+mid*.51)
			3:
				for hit in [.03,.54]:
					var s:=t-float(hit)
					if s>0.0:v+=smoothstep(0.0,.006,s)*exp(-s*18.0)*(.76*sin(TAU*(71.0-s*80.0)*s)+.23*mid+.20*sin(TAU*134.0*s))
			4:
				for hit in [.02,.137,.211]:
					var s:=t-float(hit)
					if s>0.0:v+=exp(-s*33.0)*(.35*mid+.42*sin(TAU*144.0*s)+.19*sin(TAU*480.0*s))
			5:
				v=.51*sin(TAU*(64.-t*15.0)*t)*exp(-t*5.0)+mid*.55*exp(-t*11.)
				v+=sin(TAU*345.0*t)*.16*exp(-t*4.8)+.18*sin(TAU*151.0*t)*exp(-t*8.)
		var ramp:=.005 if i<3 else .012
		v*=smoothstep(0.0,ramp,t)*(1.0-smoothstep(length-.019,length,t))
		data.encode_s16(k*2,roundi(clampf(v,-.98,.98)*27500.0))
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=RATE
	audio.data=data
	if i<3:
		audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
		audio.loop_end=n
	return audio
