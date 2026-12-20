extends SceneTree
## Offline synthesis: twin ratchet, steel drag, elastic groan, damp ventilation.
const RATE:=22050
const NAMES:=["hook","turn","pull","limit","spring","lock","gate","taffy","wind"]
const TIMES:=[.367,.304,.193,.68,1.944,.644,1.843,2.301,3.48]

func _initialize()->void:
	var size:=0
	for i in NAMES.size():
		var voice:=sample_voice(i)
		size+=voice.data.size()
		var err:=ResourceSaver.save(voice,"res://servicelead/audio/"+NAMES[i]+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:quit(1);return
	print("SL_BANK count=",NAMES.size()," raw=",size)
	quit()

func sample_voice(i:int)->AudioStreamWAV:
	var dice:=RandomNumberGenerator.new()
	dice.seed=128389+512*i
	var frames:=roundi(TIMES[i]*RATE)
	var lap:=5491 if i==8 else 0
	var track:=PackedFloat32Array()
	track.resize(frames+lap)
	var prev:=.0
	var bass:=.0
	var rasp:=.0
	var peak:=.001
	for n in track.size():
		var v:=dice.randf_range(-1.,1.)
		var treble:=v-prev
		prev=v
		bass=lerpf(bass,v,.021)
		rasp=lerpf(rasp,v,.172)
		var t:=float(n)/RATE
		var z:=float(n)/frames
		var a:=.0
		match i:
			0,1,2,3,5:
				var f:float=[191.3,414.72,151.62,78.72,.0,142.6][i]
				var stamps:Array=[[.0,.073,.152],[.0,.062],[.0,.04,.099],[.0,.026,.191],[],[.0,.209,.371]][i]
				for j in stamps.size():
					var h:=t-float(stamps[j])
					if h<.0:continue
					var harmonic:=f*(1.+.077*j)
					var snap:=.449*rasp+.053*treble+.699*bass
					var ring:=.257*sin(TAU*harmonic*h)+.082*sin(TAU*3.181*harmonic*h)
					a+=(snap*exp(-36.8*h)+ring*exp((-8.75 if i==3 else -18.34)*h))*smoothstep(.0,.0018,h)/(1.+.48*j)
				if i==3:a+=.176*sin(TAU*(207.*t-23.6*t*t))*exp(-7.43*t)
			4,6:
				var notch:=pow(.5+.5*sin(TAU*t*(14.8+4.1*t if i==4 else 8.93)),8.)
				var pitch:=(295.5-41.4*t) if i==4 else (54.27+2.91*t)
				a=(.148*rasp+.233*bass+.059*sin(TAU*pitch*t))+(.035*treble+.258*rasp+.091*sin(TAU*pitch*2.13*t))*notch
				a*=smoothstep(.0,.081,z)*(1.-smoothstep(.78,.977,z))
				if i==6 and t>1.591:a+=.274*sin(TAU*83.46*(t-1.591))*exp(-21.4*(t-1.591))
			7:
				var stretch:=TAU*(129.71*t-13.331*t*t)+.6*sin(10.41*t)
				a=.227*rasp+.077*treble+.132*sin(stretch)+.073*sin(stretch*2.46)
				a*=.362+.047*sin(61.4*t)+.155*sin(15.72*t)+.186*sin(7.93*t+.714)
				a*=smoothstep(.0,.266,t)*(1.-smoothstep(1.79,2.062,t))
				if t>2.071:a+=.31*sin(TAU*471.9*(t-2.071))*exp(-26.*(t-2.071))
			8:
				a=.256*bass+.025*rasp+.046*sin(TAU*53.48*t)+.034*sin(TAU*106.89*t+.21*sin(3.7*t))
				a+=.024*sin(TAU*89.12*t)*(.75+.25*sin(5.32*t))
		if i!=8:
			if n>654:a+=.162*track[n-654]
			if n>1547:a+=.096*track[n-1547]
			a*=smoothstep(.0,.002,t)*(1.-smoothstep(TIMES[i]-.043,TIMES[i],t))
		track[n]=a
		peak=maxf(peak,absf(a))
	var data:=PackedByteArray()
	data.resize(frames*2)
	for n in frames:
		var sample:=track[n]
		if n<lap:sample=lerpf(track[frames+n],sample,smoothstep(.0,float(lap),float(n)))
		data.encode_s16(n*2,roundi(sample*19240./peak))
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=RATE
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.data=data
	if lap>0:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_begin=0
		clip.loop_end=frames
	return clip
