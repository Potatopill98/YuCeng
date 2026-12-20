extends SceneTree
# Offline import of the authored joint-tagged surfaces from tools/carve_monitor.py.
const OUT="res://school/roll_doll"
const R=24000

func build(path):
	var f=FileAccess.open(path,FileAccess.READ)
	var n=f.get_32()
	var count=f.get_32()
	var raw=f.get_buffer(n*40).to_float32_array()
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var tags=PackedVector2Array()
	for i in range(0,raw.size(),10):
		vertices.append(Vector3(raw[i],raw[i+1],raw[i+2]))
		normals.append(Vector3(raw[i+3],raw[i+4],raw[i+5]).normalized())
		colors.append(Color(raw[i+6],raw[i+7],raw[i+8]))
		tags.append(Vector2(floor(raw[i+9]),round(fposmod(raw[i+9],1.)*10.)))
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=tags
	a[Mesh.ARRAY_INDEX]=f.get_buffer(count*4).to_int32_array()
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.custom_aabb=AABB(Vector3(-1.1,-.22,-1.24),Vector3(2.2,2.56,2.93))
	return m

func strike(k):
	# Dry wood ratchet, receding spring, then a cloth-muffled school desk
	# slam. Mono, positioned at the puppet; no samples or continuous loop.
	var seconds=[.193,.427,.39][k]
	var size=roundi(R*seconds)
	var data=PackedByteArray()
	data.resize(size*2)
	var rg=RandomNumberGenerator.new()
	rg.seed=7120+k
	var low=0.
	var peak=0.
	var energy=0.
	for i in size:
		var t=float(i)/R
		var noise=rg.randf_range(-1.,1.)
		low=lerpf(low,noise,.074)
		var y=0.
		if k==0:
			for j in 2:
				var a=t-.047*j
				if a<0.: continue
				var f=TAU*(153.-37.*j)*a
				var hit=(sin(f)+.42*sin(f*2.37)+.22*sin(f*4.92))*exp(-a*28.)+.38*noise*exp(-a*80.)
				y+=hit*(.39 if j==0 else .22)*minf(1.,a*600.)
		elif k==1:
			y=(sin(TAU*(518.-t*377.)*t)*.28+.16*sin(TAU*(284.-t*163.)*t)+low*.47)*exp(-t*6.)
			y+=sin(TAU*(105.-28.*t)*t)*.085*sin(PI*t/seconds)
		else:
			y=(sin(TAU*(81.-96.*t)*t)*.64+low*1.47+noise*.17*exp(-t*60.))*exp(-t*12.)
			y+=.27*sin(TAU*179.*t)*exp(-t*25.)
		y*=minf(1.,minf(620.*t,(seconds-t)*52.))
		y=tanh(y)
		peak=maxf(peak,absf(y))
		energy+=y*y
		data.encode_s16(i*2,roundi(31500.*y))
	var snd=AudioStreamWAV.new()
	snd.format=AudioStreamWAV.FORMAT_16_BITS
	snd.mix_rate=R
	snd.stereo=false
	snd.data=data
	print("cue=",k," peak=",peak," rms=",sqrt(energy/size))
	return snd

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the directory produced by tools/carve_monitor.py")
		quit(1)
		return
	for key in ["monitor","felt"]:
		var figure=build(args[0].path_join(key+".raw"))
		print(key," triangles=",figure.surface_get_array_index_len(0)/3)
		var path=OUT+".res" if key=="monitor" else "res://school/roll_felt.res"
		if ResourceSaver.save(figure,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	if "--audio" in args:
		for k in 3:
			if ResourceSaver.save(strike(k),OUT+str(k)+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
				quit(1)
				return
	quit(0)
