extends SceneTree
## Original offline contacts, Bakelite, handwheel, tumbler, HVAC and line hum.
## No sound clip is decoded or fetched as an input.
const RATE:=22050
const LENGTH:=[.208,.26,.242,.842,.26,.84,.523,.354,.313,.41,1.924,3.82]
const NAMES:=["lens","stow","relay","runner","catch","exhaust","isolation","lug1","lug2","lug3","bell","tone"]
func _initialize()->void:
	var total:=0
	for id in NAMES.size():
		var clip:=synth(id)
		total+=clip.data.size()
		if ResourceSaver.save(clip,"res://afterheat/audio/"+NAMES[id]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	print("AH_BANK files=",NAMES.size()," payload=",total)
	quit()

func synth(id:int)->AudioStreamWAV:
	var r:=RandomNumberGenerator.new()
	r.seed=81371+id*371
	var first:=0.
	var bass:=0.
	var rasp:=0.
	var peak:=.001
	var count:=roundi(LENGTH[id]*RATE)
	var lap:=4160 if id==11 else 0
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
			0,1:
				var f:=543. if id==0 else 664.
				amp=(rasp*.234+bass*.832+bright*.036)*exp(-sec*39.)
				amp+=.125*exp(-sec*15.)*sin(TAU*(f*sec+(.5-id)*2360.*sec*sec))
			2,4,6,7,8,9:
				var f:float=[0.,0.,134.,.0,87.,.0,49.,428.,521.,317.][id]
				var t:=21.8 if id!=6 else 9.91
				for m in 3:
					var a:=sec-float([.0,.021,.062][m])
					if a<.0:continue
					var carrier:=.272*sin(TAU*f*a)+.145*sin(TAU*f*1.883*a)+.034*sin(TAU*f*3.138*a)
					var hit:=exp(-a*t)/(1.+1.36*m)
					amp+=hit*(.48*rasp+.089*bright+.579*bass+carrier)
			3:
				var knock:=pow(.5+.5*sin(TAU*31.*sec),7.)
				var k:=.8+.144*cos(TAU*28.*sec)
				amp=sin(PI*dt)*(.371*bass+.171*rasp+.017*bright+.107*sin(TAU*(81.*sec+21.*sec*sec)))*k
				amp+=.085*knock*exp(-4.2*dt)*sin(TAU*(215.*sec+55.*sec*sec))
			5:
				amp=sin(PI*dt)*(.453*bass+.101*rasp+.093*sin(TAU*91.7*sec+sin(42.*sec)))*(.651+.283*sin(TAU*12.*sec))
			10:
				# A brittle mechanical half-ring: not a recognisable electronic ringtone.
				for j in 3:
					var t:float=sec-float([.0,.091,.443][j])
					if t<0.:continue
					var strike:=exp(-t*(3.22+1.7*j))
					amp+=strike*(.319*sin(TAU*581.4*t)+.142*sin(TAU*978.2*t)+.115*sin(TAU*1322.9*t)+.127*sin(TAU*575.1*t)+.227*rasp*exp(-t*42.))
				amp+=.071*bass*exp(-1.661*sec)
			11:
				amp=.143*bass+.047*rasp+.094*sin(TAU*64.2*sec)+.041*sin(TAU*128.1*sec+.27*sin(13.81*sec))
				amp+=.017*sin(TAU*191.2*sec)*(.712+.253*sin(1.864*sec))
		if id!=11:
			if i>701:amp+=.133*track[i-701]
			if i>1423:amp+=.093*track[i-1423]
			amp*=smoothstep(.0,.002,sec)*(1.-smoothstep(LENGTH[id]-.043,LENGTH[id],sec))
		track[i]=amp
		peak=maxf(peak,absf(amp))
	var pcm:=PackedByteArray()
	pcm.resize(count*2)
	for i in count:
		var level:=track[i]
		if i<lap:level=lerpf(track[count+i],level,smoothstep(.0,float(lap),float(i)))
		pcm.encode_s16(i*2,roundi(21622.*level/peak))
	var bank:=AudioStreamWAV.new()
	bank.mix_rate=RATE
	bank.format=AudioStreamWAV.FORMAT_16_BITS
	bank.data=pcm
	if lap>0:
		bank.loop_mode=AudioStreamWAV.LOOP_FORWARD
		bank.loop_end=count
	return bank
