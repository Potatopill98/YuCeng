extends SceneTree
# Developer-only, offline: godot --headless --path . -s res://school/bake.gd
const Design=preload("res://school/architecture.gd")
const OUT="res://school/campus.res"
const RATE=24000

func _initialize():
	run.call_deferred()

func sound_for(i):
	# Original PA chimes: three different wooden hits through an enamel horn,
	# followed by a muted, doubled recess bell. A fifth sound releases the hold.
	var f=[322.,411.,491.,617.,698.][i]
	var duration=[.51,.49,.63,1.08,1.17][i]
	var frames=int(duration*RATE)
	var pcm=PackedByteArray()
	pcm.resize(frames*2)
	var rnd=RandomNumberGenerator.new()
	rnd.seed=6707+i
	for n in frames:
		var t=n/float(RATE)
		var y=0.
		for echo in 2:
			var a=t-.093*echo
			if a<0.: continue
			var q=TAU*f*a
			var gain=1. if echo==0 else .132
			var tone=0.
			if i<3:
				tone=sin(q+.62*sin(q*1.49)*exp(-a*21.))*exp(-a*8.1)
				tone+=.406*sin(q*2.713)*exp(-a*18.)+.163*sin(q*.51)*exp(-a*9.6)
				tone+=.119*rnd.randf_range(-1.,1.)*exp(-a*74.)
			elif i==3:
				var after=maxf(0.,a-.145)
				tone=.58*(sin(q)+.496*sin(q*1.57)+.23*sin(q*2.39))*exp(-a*6.)
				tone+=.48*(sin(after*TAU*481.)+.42*sin(after*TAU*935.))*exp(-after*5.)
			else:
				var after=maxf(0.,a-.21)
				tone=.413*(sin(q)+.457*sin(q*2.003))*exp(-a*4.)
				tone+=.627*sin(after*TAU*523.2)*exp(-after*4.8)
			y+=tone*gain*minf(a*415.,1.)
		y*=minf(1.,(duration-t)*25.)
		pcm.encode_s16(n*2,clampi(roundi(y*18400.),-29500,29500))
	var a=AudioStreamWAV.new()
	a.format=AudioStreamWAV.FORMAT_16_BITS
	a.mix_rate=RATE
	a.stereo=false
	a.data=pcm
	return a

func inspect(data):
	var n=0
	for cell in data.cells:
		var buf:PackedFloat32Array=cell[2]
		if buf.size()==0 or buf.size()%20!=0 or not cell[4].has_volume(): return false
		for j in buf.size():
			if not is_finite(buf[j]): return false
		n+=buf.size()/20
	for row in data.bounds:
		if not row[0].is_finite() or row[1][row[1].min_axis_index()]<=0.: return false
	return n==data.totals.instances and n>1200 and data.bounds.size()>40 and data.cues.size()==5

func run():
	var b=Design.new().generate()
	for i in 5: b.cues.append(sound_for(i))
	print("SCHOOL STATIC: ",b.totals)
	if not inspect(b):
		printerr("SCHOOL BAKE: bad preflight")
		quit(1)
		return
	var error=ResourceSaver.save(b,OUT,ResourceSaver.FLAG_COMPRESS)
	if error!=OK:
		printerr("SCHOOL BAKE: ",error)
		quit(2)
		return
	var restored=ResourceLoader.load(OUT,"",ResourceLoader.CACHE_MODE_IGNORE)
	var valid=restored and inspect(restored)
	print("SCHOOL BAKE round trip = ",valid)
	quit(0 if valid else 3)

