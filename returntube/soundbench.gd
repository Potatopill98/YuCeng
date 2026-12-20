extends SceneTree
## Offline, original mono samples. No sampled third-party material.
const RATE:=22050
const NAMES:=["cuff","jaw","roll","punch","basket","dock","hoist","carbon","guide","motor"]
const TIMES:=[.282,.341,3.063,.424,.762,.891,1.638,1.188,.176,4.272]
func _initialize()->void:
	var size:=0
	for i in NAMES.size():
		var voice:=sample_voice(i)
		size+=voice.data.size()
		var err:=ResourceSaver.save(voice,"res://returntube/audio/"+NAMES[i]+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:quit(1);return
	print("RT_BANK count=",NAMES.size()," raw=",size)
	quit()

func sample_voice(i:int)->AudioStreamWAV:
	var r:=RandomNumberGenerator.new()
	r.seed=682403+1237*i
	var frames:=roundi(TIMES[i]*RATE)
	var lap:=4513 if i==9 else 0
	var track:=PackedFloat32Array()
	track.resize(frames+lap)
	var prev:=.0
	var bass:=.0
	var rasp:=.0
	var peak:=.001
	for n in track.size():
		var v:=r.randf_range(-1.,1.)
		var treble:=v-prev
		prev=v
		bass=lerpf(bass,v,.018)
		rasp=lerpf(rasp,v,.217)
		var t:=float(n)/RATE
		var z:=float(n)/frames
		var a:=.0
		match i:
			0,1,3,4,5,8:
				# Wood, brass spring, impact stamp, shallow tray and terminal clutch.
				var key:float=[168.4,271.8,.0,95.6,419.7,81.36,.0,.0,533.4][i]
				var positions:Array
				match i:
					0:positions=[.0,.081]
					1:positions=[.0,.037,.113]
					3:positions=[.0,.024,.205]
					4:positions=[.0,.159,.263,.318]
					5:positions=[.0,.064,.301,.659]
					_:positions=[.0,.027]
				for j in positions.size():
					var at:=t-float(positions[j])
					if at<.0:continue
					var k:=key*(1.+.041*j)
					var factor:=(.94/(1.+.72*j))*smoothstep(.0,.0017,at)
					var hit:=.372*rasp+.047*treble+.796*bass
					var ring:=.184*sin(TAU*k*at)+.118*sin(TAU*2.37*k*at)+.061*sin(TAU*3.111*k*at)
					a+=factor*(hit*exp(-37.43*at)+ring*exp((-7.4 if i in [4,5] else -19.6)*at))
				if i==5:a+=.056*sin(TAU*753.4*t)*exp(-4.311*t)
			2:
				# Roll follows the actual carrier; ease into the two inspection stops.
				var at:=absf(t-.959)
				var coast:=(.25+.75*smoothstep(.129,.38,at))*(1.-.61*(1.-smoothstep(.0,.187,absf(t-2.164))))
				a=(.371*bass+.192*rasp+.017*treble+.075*sin(TAU*110.3*t+.98*sin(13.29*t)))*coast
				a*=.743+.205*sin(TAU*(t*18.3+.069*sin(7.93*t)))
				a*=smoothstep(.0,.103,t)*(1.-smoothstep(2.814,3.063,t))
			6:
				var motor:=sin(TAU*t*(55.137+13.45*minf(.27,t)))
				var link:=pow(.5+.5*sin(TAU*t*(16.29+1.96*t)),6.)
				a=(.129*motor+.27*bass+.078*rasp)+(.033*treble+.231*rasp+.135*motor)*link
				a*=smoothstep(.0,.158,z)*(1.-smoothstep(.86,1.,z))
				if t>1.444:a+=.39*sin(TAU*74.7*(t-1.444))*exp(-18.*(t-1.444))
			7:
				# A cheap domestic spring and coarse paper in the wrong place.
				a=(.106*treble+.287*rasp+.157*bass)*smoothstep(.06,.186,t)*(1.-smoothstep(.83,1.101,t))
				a*=.55+.286*sin(TAU*8.1*t)+.163*sin(TAU*18.43*t)
				a+=(.37*sin(TAU*371.3*t)+.175*sin(TAU*1131.7*t))*exp(-18.91*t)
				if t>.317:a+=.108*sin(TAU*139.7*(t-.317))*exp(-9.131*(t-.317))
			9:
				a=.212*bass+.036*rasp+.064*sin(TAU*49.23*t)+.029*sin(TAU*98.21*t+.19*sin(4.17*t))
				a+=.021*sin(TAU*116.61*t)*(.57+.389*sin(3.4*t))
		if i!=9:
			if n>557:a+=.169*track[n-557]
			if n>1238:a+=.091*track[n-1238]
			a*=smoothstep(.0,.002,t)*(1.-smoothstep(TIMES[i]-.044,TIMES[i],t))
		track[n]=a
		peak=maxf(peak,absf(a))
	var data:=PackedByteArray()
	data.resize(frames*2)
	for n in frames:
		var sample:=track[n]
		if n<lap:sample=lerpf(track[frames+n],sample,smoothstep(.0,float(lap),float(n)))
		data.encode_s16(n*2,roundi(sample*19338./peak))
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=RATE
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.data=data
	if lap>0:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_begin=0
		clip.loop_end=frames
	return clip
