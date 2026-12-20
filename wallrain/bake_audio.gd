extends SceneTree
## Offline textures only. Original filtered noise and resonances, 22.05 kHz mono,
## with a wrap overlap for rain beds. Outputs live next to the scene.
const HZ:=22050
const NAMES:=["canal","seam","handle","rollers","hinge","seat","boot","wade"]
const RUN:=[3.28,2.73,.283,1.131,1.297,.398,.278,.361]
func _initialize()->void:
	for i in NAMES.size():
		var wave:=clip(i)
		var path:="res://wallrain/audio/"+str(NAMES[i])+".res"
		if ResourceSaver.save(wave,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		print(NAMES[i]," ",wave.data.size())
	quit(0)

func clip(index:int)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=638723+index*2341
	var duration:float=RUN[index]
	var n:=roundi(HZ*duration)
	var across:=3451 if index<2 else 0
	var wave:=PackedFloat32Array()
	wave.resize(n+across)
	var lo:=.0
	var mid:=.0
	var high:=.0
	var cloud:=.0
	var splash:=.0
	var f:=.0
	var active:=.0
	var phase:=.0
	for k in wave.size():
		var t:=float(k)/HZ
		var v:=rng.randf_range(-1.,1.)
		lo=lerpf(lo,v,.017)
		mid=lerpf(mid,v,.122)
		high=lerpf(high,v,.542)
		var a:=0.
		match index:
			0,1:
				cloud=lerpf(cloud,v,.0012)
				if rng.randf()<(.0043 if index==0 else .0023):
					f=rng.randf_range(740.,2880.) if index==0 else rng.randf_range(440.,1570.)
					splash=rng.randf_range(.086,.218)
					active=0.
				active+=1./HZ
				phase+=TAU*(f+active*7160.)/HZ
				a=splash*(sin(phase)*.52+high)*exp(-active*146.)
				a+=((high-mid)*.113+mid*.352+lo*.723)*(.73+cloud*6.)
				if index==1:
					a+=lo*.763+.102*(v-mid)+mid*.18
			2,5:
				for start in [.014,.076,.105] if index==2 else [.013,.067,.164,.196]:
					var u:float=t-start
					if u>=0.:
						var tone:float=241. if index==2 else 92.
						a+=exp(-u*36.)*(mid*.51+high*.177+sin(u*TAU*tone)*.371)
						a+=sin(TAU*(742. if index==2 else 363.)*u)*.148*exp(-u*19.)
			3:
				var u:=fposmod(t,.111)
				a=(lo*.64+mid*.342+sin(TAU*t*82.)*.098)*pow(sin(PI*t/duration),.49)
				a+=exp(-u*56.)*(high*.264+sin(TAU*u*171.)*.228)
			4:
				var f0:=153.*t+18.*sin(PI*t/duration)+.73*sin(TAU*t*7.)
				a=(lo*.83+mid*.112+.133*sin(TAU*f0)+.057*sin(TAU*f0*3.63))*sin(PI*t/duration)
				a+=mid*.382*exp(-fposmod(t,.179)*23.)
			6,7:
				for onset in [.008,.063]:
					var elapsed:float=t-onset
					if elapsed>.0:
						a+=exp(-elapsed*27.)*(mid*.57+high*.176+.446*sin(TAU*elapsed*(93.-133.*elapsed)))
				if index==7:
					a+=(high*.283+mid*.527+lo*.345)*exp(-t*7.1)
					for onset in [.014,.087,.128,.192]:
						var u:float=t-onset
						if u>.0:a+=.131*exp(-u*61.)*sin(TAU*u*(631.+u*1611.+onset*659.))
		if index>=2:a*=smoothstep(0.,.004,t)*(1.-smoothstep(duration-.038,duration,t))
		wave[k]=a
	var rom:=PackedByteArray()
	rom.resize(n*2)
	for i in n:
		var a:=wave[i]
		if i<across:a=lerpf(wave[n+i],a,smoothstep(0.,float(across),float(i)))
		rom.encode_s16(i*2,roundi(clampf(a,-.965,.965)*30728.))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=HZ
	stream.data=rom
	if index<2:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=n
	return stream
