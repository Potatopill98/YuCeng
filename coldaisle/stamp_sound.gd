extends SceneTree
## Offline, deterministic mono recordings made from damped oscillators and
## filtered noise only. The compressor has an overlap loop; the yoke does not.
const RATE:=22050
const STOCK:=["compressor","grip","patch","brittle","felt","grate","drop","spring","slot","bearing","sole","start","soft"]
const LENGTH:=[3.316,.172,.126,.317,.204,.839,.737,.399,.884,.158,.147,.379,.226]
func _initialize()->void:
	var size:=0
	for i in STOCK.size():
		var sample:=make(i)
		if ResourceSaver.save(sample,"res://coldaisle/audio/"+STOCK[i]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1);return
		size+=sample.data.size()
	print("COLD_FOLEY ",STOCK.size()," sources; PCM ",size)
	quit()

func make(id:int)->AudioStreamWAV:
	var random:=RandomNumberGenerator.new()
	random.seed=737919+id*77
	var peak:=.00001
	var tlen:float=LENGTH[id]
	var qty:=roundi(tlen*RATE)
	var overlap:=3276 if id==0 else 0
	var field:=PackedFloat32Array()
	field.resize(qty+overlap)
	var low:=.0
	var band:=.0
	var prev:=.0
	for i in field.size():
		var t:=float(i)/RATE
		var white:=random.randf_range(-1.,1.)
		var high:=white-prev
		prev=white
		low=lerpf(low,white,.014)
		band=lerpf(band,white,.174)
		var f:=.0
		if id==0:
			f=.109*sin(TAU*50.*t)+.036*sin(TAU*101.38*t)+.021*sin(TAU*(148.3*t+.019*sin(t*29.)))
			f+=(.504*low+.026*band)*(.87+.14*sin(t*4.07))
		elif id==2 or id==9 or id==12:
			var period:=391. if id==2 or id==9 else 122.
			var chirp:=TAU*(period*t+23.18*t*t)+.441*sin(62.*t)
			f=(.077*sin(chirp)+.034*sin(1.932*chirp)+.134*low)*sin(PI*t/tlen)*exp(-t*11.)
			f+=(.169*band+.027*high)*exp(-t*59.)
			if id==9:f+=.037*sin(3.91*chirp)*exp(-t*15.)
		elif id==5 or id==6 or id==8:
			var speed:=10.2 if id==5 else (17.8 if id==6 else 6.9)
			var phase:=speed*(t+.116*t*t)
			var stop:=maxf(.0,t-tlen+.195)
			f=(.411*low+.153*band+.014*high)*sin(t*PI/tlen)
			f+=exp(-fposmod(phase,1.)*6.1)*(.381*band+.066*sin(TAU*t*167.))
			if stop>.0:
				f+=(.262*sin(TAU*stop*74.)+.216*band+.312*low)*exp(-stop*23.)
		else:
			for j in 2:
				var u:=t-.011-float(j)*(.026 if id==10 else .063)
				if u<0.:continue
				var note:float=[0.,234.,.0,162.,86.,0.,0.,119.,.0,.0,71.,208.,.0][id]
				f+=(.178*sin(TAU*note*u)+.463*band+.323*low)*exp(-u*(28.8+8.*j))*(1.-.42*j)
				if id in [1,3,7,11]:
					f+=.097*sin(TAU*u*(2.89*note+29.))*exp(-u*16.)
					f+=.032*high*exp(-u*69.)
		if id!=0:f*=smoothstep(.0,.004,t)*(1.-smoothstep(tlen-.036,tlen,t))
		field[i]=f
		peak=maxf(peak,absf(f))
	var pcm:=PackedByteArray()
	pcm.resize(2*qty)
	for i in qty:
		var u:=field[i]
		if i<overlap:u=lerpf(field[i+qty],u,smoothstep(0.,float(overlap),float(i)))
		pcm.encode_s16(i*2,roundi(u*25644./peak))
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=RATE
	if id==0:
		wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wave.loop_end=qty
	wave.data=pcm
	return wave
