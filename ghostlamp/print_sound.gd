extends SceneTree
## Deterministic, original mono Foley. Only run explicitly when regenerating the resources.
const RATE:=22050
const NAMES:=["room","rail","lowtab","hightab","clutch","winch","brake","valve","step","sleeve","stop"]
const SECS:=[3.795,.38,.455,.36,.24,2.33,.77,.836,.238,1.603,.171]
func _initialize()->void:
	for i in NAMES.size():
		var wave:=_wave(i)
		var path:="res://ghostlamp/audio/"+str(NAMES[i])+".res"
		if ResourceSaver.save(wave,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1);return
		print(NAMES[i],": ",wave.data.size())
	quit(0)

func _wave(id:int)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=342886+id*363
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
				value=.212*sin(TAU*t*62.)+.11*sin(TAU*123.29*t)+.41*low+.024*mid
				value+=.033*sin(TAU*274.7*t+.29*sin(TAU*1.02*t))
			1,5,7,9:
				var base:float=131. if id==1 else (73. if id==5 else 193.)
				var scrape:=.267*low+.193*mid+.032*hi
				var roll:float=5.1 if id==1 else 2.27
				var phase:=t*(base+8.2*env)+.13*sin(37.4*t)
				value=env*(scrape+.162*sin(TAU*phase)+.078*sin(TAU*phase*2.71))
				value+=env*exp(-fposmod(t,.107)*37.)*(.077*hi+.26*mid)
				if id==5:value+=env*.104*sin(TAU*45.11*t)
				if id==9:value=(low*.736+.212*mid+.014*hi)*env*(.46+.512*sin(t*PI*roll))
			2,3:
				var hz:=399. if id==2 else 543.
				for f in [1.,1.81,3.27]:
					value+=.148*exp(-t*10.9)*sin(TAU*f*hz*t)
				value+=.33*mid*exp(-t*72.)
			4,6,8,10:
				for click in 2:
					var u:=t-.008-click*(.049 if id==8 else .079)
					if u<.0:continue
					var thump:=sin(TAU*u*(92. if id==8 else (76. if id==6 else 238.)))
					value+=(1.-click*.418)*(.285*thump*exp(-u*(8.1 if id==6 else 26.))+.427*mid*exp(-u*28.)+.082*hi*exp(-u*54.))
					if id!=8:value+=.114*sin(TAU*u*711.3)*exp(-u*37.)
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
