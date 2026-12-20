extends SceneTree
# Offline: godot --headless --path source -s res://runout/bake.gd
const Design=preload("res://runout/bake_arch.gd")
const OUT="res://runout/transfer.res"
const RATE=24000
var rng=RandomNumberGenerator.new()

func _initialize(): run.call_deferred()

func hit(t,f,decay):
	if t<=0.: return 0.
	var wave=TAU*f*t
	var y=sin(wave+.86*exp(-26.*t)*sin(wave*1.864))+.28*sin(wave*2.33)
	return y*exp(-decay*t)*minf(1.,t*300.)

func cue(idx):
	var length=[1.465,1.008,.696,.758,2.498][idx]
	var frames=roundi(length*RATE)
	var dst=PackedByteArray()
	dst.resize(frames*2)
	var prev=0.
	var tone=0.
	var peak=0.
	rng.seed=470047+idx
	for n in frames:
		var t=float(n)/RATE
		var wt=rng.randf_range(-1.,1.)
		var grain=wt-.76*prev
		prev=wt
		tone=lerpf(tone,wt,.077)
		var y=0.
		match idx:
			0:
				# PA warning, two empty cashier strikes, heavy door closing.
				y=.47*hit(t,411.,5.2)+.5*hit(t-.308,326.,4.96)
				y+=.15*hit(t-.114,814.,8.11)+.11*hit(t-.431,648.,10.)
				y+=.57*hit(t-.749,92.,6.)+.54*hit(t-1.078,64.,9.)
				y+=.18*tone*smoothstep(.45,.91,t)
			1:
				# Short repeating press drive. Breathing room between strokes.
				var age=fmod(t,.504)
				y=.419*hit(age,64.,9.41)+.235*hit(age-.192,112.,16.)
				y+=.32*tone*exp(-age*4.)+.29*hit(age-.107,374.,36.)
				y+=.069*grain*(exp(-age*18.)+smoothstep(.287,.49,age))
				y+=.16*sin(TAU*41.66667*t)*sin(PI*t/length)
			2:
				y=.39*hit(t,833.,15.)+.32*hit(t-.08,513.,10.)+.39*hit(t-.172,174.,14.)
				y+=.05*grain*exp(-9.*t)
			3:
				var sweep=TAU*(148.-t*69.)*t
				y=.33*sin(sweep)*exp(-t*3.2)+.28*tone+.075*grain*absf(sin(t*36.))*exp(-t*2.)
				y+=.44*hit(t-.287,57.,11.)+.284*hit(t-.389,199.,17.)
			4:
				var press=t-.044
				if press>=0. and press<.66:
					var tick=fmod(press,.063)
					y=.27*hit(tick,343.,57.)+.073*grain*exp(-tick*30.)
				y+=.391*hit(t-.675,411.,2.7)+.289*hit(t-.882,617.,2.98)
				y+=.16*hit(t-1.123,823.,3.3)+.217*hit(t-1.252,208.,2.62)
		y*=minf(1.,t*122.)*minf(1.,(length-t)*(96. if idx==1 else 10.))
		peak=maxf(peak,absf(y))
		dst.encode_s16(2*n,clampi(roundi(y*25500.),-29300,29300))
	var clip=AudioStreamWAV.new()
	clip.mix_rate=RATE
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.stereo=false
	clip.data=dst
	if idx==1:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_begin=0
		clip.loop_end=frames
	print("cue ",idx," frames=",frames," max=",peak)
	return clip

func ground_mask(bounds):
	# R8 contact shadows baked once, never rebuilt inside a running game.
	# Shared for walls, cages and the exit counter regardless of quality.
	var out=Image.create(512,512,false,Image.FORMAT_R8)
	out.fill(Color.WHITE)
	for row in bounds:
		var p:Vector3=row[0]
		var size:Vector3=row[1]
		if p.y<.08 or (size.y<1.3 and size.x>6. and size.z>4.): continue
		if absf(row[2].y.y)<.995: continue
		var half=(row[2]*size).abs()*.5
		var radius=1.33 if size.y>4. else 1.63
		var pad=radius+1.3
		var x0=maxi(0,floori((p.x-half.x-pad+32.)*8.))
		var z0=maxi(0,floori((p.z-half.z-pad+32.)*8.))
		var x1=mini(512,ceili((p.x+half.x+pad+32.)*8.))
		var z1=mini(512,ceili((p.z+half.z+pad+32.)*8.))
		var center=Vector2(p.x,p.z)
		var cast=Vector2(.39,.694) if size.y<4. else Vector2.ZERO
		for z in range(z0,z1):
			for x in range(x0,x1):
				var uv=Vector2((x+.5)/8.-32.,(z+.5)/8.-32.)-center
				var edges=Vector2(half.x,half.z)
				var d=(uv.abs()-edges).max(Vector2.ZERO).length()
				var proj=((uv-cast).abs()-edges).max(Vector2.ZERO).length()
				var ao=.74*(1.-smoothstep(-.11,radius,d))+.16*(1.-smoothstep(.01,.33,d))
				var shadow=.62*(1.-smoothstep(.025,.59,proj))
				out.set_pixel(x,z,Color(minf(out.get_pixel(x,z).r,1.-maxf(ao,shadow)),0.,0.))
	out.generate_mipmaps()
	return out

func verify(a):
	if a.ground_mask==null or a.ground_mask.get_width()!=512: return false
	if not a or a.cues.size()!=5 or a.bounds.size()<30: return false
	var n=0
	for batch in a.cells:
		var arr:PackedFloat32Array=batch[2]
		if arr.size()%20 or not batch[3].has_volume(): return false
		for v in arr:
			if not is_finite(v): return false
		n+=arr.size()/20
	for row in a.bounds:
		if not row[0].is_finite() or not row[2].is_finite() or row[1][row[1].min_axis_index()]<=0.: return false
		if maxf(absf(row[0].x),absf(row[0].z))>=30.: return false
	return n==a.totals.parts and n>1500 and a.totals.lights==0

func run():
	var data=Design.new().generate()
	data.ground_mask=ground_mask(data.bounds)
	print("Runout static: ",data.totals)
	for i in 5: data.cues.append(cue(i))
	if not verify(data):
		printerr("Runout invalid data")
		quit(1)
		return
	var e=ResourceSaver.save(data,OUT,ResourceSaver.FLAG_COMPRESS)
	if e!=OK:
		printerr("Runout failed saving ",e)
		quit(2)
		return
	var copy=ResourceLoader.load(OUT,"",ResourceLoader.CACHE_MODE_IGNORE)
	var valid=verify(copy)
	print("Runout roundtrip=",valid)
	quit(0 if valid else 3)
