extends SceneTree
## Deterministic, original mono Foley. Only run explicitly when regenerating the resources.
const RATE:=22050
const NAMES:=["ballast","lever","spring","latch","take","wood","screen","scrape","rubber","porcelain"]
const SECS:=[3.12,.297,1.02,.57,.342,.427,.967,.549,.207,.756]
func _initialize()->void:
	for i in NAMES.size():
		var wave:=_wave(i)
		var path:="res://ajar/audio/"+str(NAMES[i])+".res"
		if ResourceSaver.save(wave,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1);return
		print(NAMES[i],": ",wave.data.size())
	quit(0)

func _wave(id:int)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=127711+id*363
	var duration:float=SECS[id]
	var n:=roundi(RATE*duration)
	var overlap:=3277 if id==0 else 0
	var sound:=PackedFloat32Array()
	sound.resize(n+overlap)
	var low:=.0
	var mid:=.0
	var last:=.0
	var peak:=.0001
	for i in sound.size():
		var t:=float(i)/RATE
		var raw:=rng.randf_range(-1.,1.)
		low=lerpf(low,raw,.019)
		mid=lerpf(mid,raw,.287)
		var hi:=raw-last
		last=raw
		var value:=.0
		var env:=maxf(.0,sin(PI*t/duration))
		match id:
			0:
				value=.248*sin(TAU*50.*t)+.113*sin(TAU*100.*t+.42)+.34*low+.018*hi
				value+=.052*sin(TAU*202.57*t)*(1.+.4*sin(TAU*.64*t))
			1,3,4,5,8:
				var base:float=[0.,337.,0.,72.,226.,141.,0.,0.,89.][id]
				for pulse in 2:
					var u:=t-(.012 if pulse==0 else (.127 if id==1 else .061))
					if u<.0:continue
					var weight:=1. if pulse==0 else .64
					value+=weight*(sin(TAU*(base+7.*pulse)*u)*.305*exp(-u*(12. if id==3 else 27.))+(.44*mid+.133*hi)*exp(-u*59.))
					value+=weight*.087*sin(TAU*base*2.573*u)*exp(-u*16.)
					if id==4 or id==1:value+=weight*.153*sin(TAU*(857.+95.*id)*u)*exp(-u*41.)
					if id==3:value+=weight*(low*1.14+.095*sin(TAU*211.*u))*exp(-u*7.8)
					if id==8:value+=mid*.261*exp(-u*22.)
			2,6:
				var osc:=t*(171. if id==2 else 109.)-.541*sin(TAU*1.121*t)+.039*sin(TAU*t*19.)
				value=env*(.178*sin(TAU*osc)+.091*sin(TAU*osc*3.19)+.53*low+.057*mid)
				if id==6:value+=env*exp(-fposmod(t,.102)*41.)*(.52*mid+.175*sin(TAU*492.*t))
			7:
				value=(.62*mid+.84*low+.143*hi)*pow(env,.62)*(.74+.246*sin(TAU*14.*t))
				value+=.164*exp(-fposmod(t,.143)*27.)*env*sin(TAU*159.*t)
			9:
				for hz in [821.,1517.,2369.]:
					value+=.217*sin(TAU*hz*t)*exp(-t*7.)
				value+=.143*hi*exp(-t*121.)
		if id>0:value*=smoothstep(.0,.004,t)*(1.-smoothstep(duration-.04,duration,t))
		sound[i]=value
		peak=maxf(peak,absf(value))
	var data:=PackedByteArray()
	data.resize(n*2)
	for i in n:
		var value:=sound[i]
		if i<overlap:value=lerpf(sound[n+i],value,smoothstep(0.,float(overlap),float(i)))
		data.encode_s16(i*2,roundi(value*24811./peak))
	var audio:=AudioStreamWAV.new()
	audio.mix_rate=RATE
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.data=data
	if id==0:
		audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
		audio.loop_end=n
	return audio
