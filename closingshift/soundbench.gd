extends SceneTree
## Offline one-shots and loop: struck tubes, shutter, shoes and ceramic.
## No sound clip is decoded or fetched as an input.
const RATE:=22050
const LENGTH:=[1.394,.191,.924,.641,.843,1.168,.373,.322,.531,.951,1.744,.432,.597,3.861,.265,.309]
const NAMES:=["bell","clock","shutter","sill","reverse","close","heel","toe","roll","safe","china","flip","paw","fan","sole1","sole2"]
func _initialize()->void:
	var total:=0
	for id in NAMES.size():
		var clip:=synth(id)
		total+=clip.data.size()
		if ResourceSaver.save(clip,"res://closingshift/audio/"+NAMES[id]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	print("CS_BANK files=",NAMES.size()," payload=",total)
	quit()

func synth(id:int)->AudioStreamWAV:
	var r:=RandomNumberGenerator.new()
	r.seed=218007+id*791
	var first:=0.
	var bass:=0.
	var rasp:=0.
	var peak:=.001
	var count:=roundi(LENGTH[id]*RATE)
	var lap:=4160 if id==13 else 0
	var track:=PackedFloat32Array()
	track.resize(count+lap)
	for i in track.size():
		var z:=r.randf_range(-1.,1.)
		var bright:=z-first
		first=z
		bass=lerpf(bass,z,.026)
		rasp=lerpf(rasp,z,.185)
		var sec:=float(i)/RATE
		var dt:=float(i)/count
		var amp:=0.
		match id:
			0,9,12:
				# Uneven overtones of three different struck objects; no melody.
				var f:=515.37 if id==0 else (281.23 if id==9 else 1173.7)
				var tail:=3.62 if id==0 else (5.7 if id==9 else 10.31)
				var tip:=sin(TAU*f*sec)+.36*sin(TAU*2.529*f*sec)+.084*sin(TAU*3.441*f*sec)
				amp=(.187*tip+.078*sin(TAU*(f+3.777)*sec))*exp(-sec*tail)
				amp+=(.621*rasp+.137*bright+.572*bass)*exp(-sec*63.)
				if id==0:amp+=.116*sin(TAU*133.67*sec)*exp(-12.21*sec)
			1,3,8,11:
				var mass:=.0
				var f:=163.8 if id==1 else (61.23 if id==3 else (38.17 if id==8 else 382.5))
				for k in 3:
					var t:=sec-float([.0,.026,.117 if id==11 else .066][k])
					if t<.0:continue
					var edge:=exp(-t*(29.741 if id==1 else 12.368))/(1.+k*1.15)
					var knock:=.281*sin(TAU*f*t)+.118*sin(TAU*1.926*f*t)+.056*sin(TAU*2.553*f*t)
					mass+=edge*(knock+.43*rasp+.076*bright+.851*bass)
				amp=mass
				if id==8:amp+=.2*exp(-4.224*sec)*sin(TAU*(151.3*sec-121.*sec*sec))
			2,4:
				var sign0:=-1. if id==4 else 1.
				var turn:=sec*(23.62+sign0*7.2*sec)
				var rattle:=pow(.5+.5*sin(TAU*turn),9.)
				var spin:=sin(TAU*sec*(84.+sign0*31.*sec))
				var hum:=sin(TAU*sec*(188.+sign0*88.*sec))
				amp=(.387*bass+.186*rasp+.013*bright+.116*spin+.052*hum)*(.351+.573*sin(PI*dt))
				amp+=rattle*(.361*rasp+.076*bright+.102*hum+.243*bass)
			5:
				# Mains dip, followed by a doubled PA cone as the rear aisle wakes.
				amp=.194*sin(TAU*(101.64*sec-28.37*sec*sec))*exp(-2.712*sec)+.251*bass+.081*rasp
				var t:=sec-.233
				if t>.0:amp+=.257*sin(TAU*167.63*t)*sin(PI*t*.964)*exp(-1.54*t)
			6,7,14,15:
				var heavy:=id<8
				var f:=51.37 if heavy else 105.1
				var w:=.037 if id%2==0 else .065
				var slam:=exp(-sec*(17.262 if heavy else 22.36))
				amp=slam*(.313*sin(TAU*f*sec)+.1*sin(TAU*1.72*f*sec)+.779*bass+.329*rasp+.019*bright)
				if sec>w:
					var t:=sec-w
					var scrape:=exp(-t*21.)*(.633*bass+.237*rasp+.046*bright)
					amp+=scrape+.186*sin(TAU*(f*2.197+17.*(id%2))*t)*exp(-16.4*t)
				if heavy:amp+=.079*sin(TAU*37.33*sec)*exp(-8.41*sec)
			10:
				var teeth:=pow(.5+.5*sin(TAU*(13.82*sec+1.347*sec*sec)),4.)
				var tone:=sin(TAU*(454.*sec+3.14*sec*sec)+.232*sin(83.3*sec))
				amp=(teeth*.65+.24)*(.247*rasp+.071*tone+.041*bright+.161*bass)
				amp*=smoothstep(.231,.652,sec)*(1.-smoothstep(1.372,1.732,sec))
			13:
				amp=.176*bass+.038*rasp+.083*sin(TAU*49.816*sec)+.034*sin(TAU*99.48*sec+.273*sin(13.3*sec))
				amp+=.023*sin(TAU*174.9*sec)*(.687+.298*sin(2.64*sec))
		if id!=13:
			if i>613:amp+=.169*track[i-613]
			if i>1239:amp+=.107*track[i-1239]
			amp*=smoothstep(.0,.002,sec)*(1.-smoothstep(LENGTH[id]-.043,LENGTH[id],sec))
		track[i]=amp
		peak=maxf(peak,absf(amp))
	var pcm:=PackedByteArray()
	pcm.resize(count*2)
	for i in count:
		var level:=track[i]
		if i<lap:level=lerpf(track[count+i],level,smoothstep(.0,float(lap),float(i)))
		pcm.encode_s16(i*2,roundi(20316.*level/peak))
	var bank:=AudioStreamWAV.new()
	bank.mix_rate=RATE
	bank.format=AudioStreamWAV.FORMAT_16_BITS
	bank.data=pcm
	if lap>0:
		bank.loop_mode=AudioStreamWAV.LOOP_FORWARD
		bank.loop_end=count
	return bank