extends Node3D

const Metal=preload("res://mirror_show/silver.gd")
const Paint=preload("res://mirror_show/textile.gdshader")
var silver=Metal.new()
var stars={}
var gate
var grain
var batches={}
var lamps=[]
var cuboid=BoxMesh.new()
var bulb=SphereMesh.new()
var font=SystemFont.new()
var env=Environment.new()
var level=0
var low_spec=false
var landmarks
var midpoint=Vector3.ZERO

func setup(noise,low,width=5,depth=7,act=0):
	level=act
	low_spec=low
	grain=noise
	font.font_names=["Microsoft YaHei","SimHei"]
	font.font_weight=800
	bulb.radial_segments=10
	bulb.rings=5
	add_child(silver)
	silver.configure(low)
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("120b0b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d2c8bc")
	env.ambient_light_energy=.24
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.89
	env.fog_enabled=true
	env.fog_density=.026
	env.fog_light_color=Color("69444a")
	env.fog_light_energy=.48
	env.glow_enabled=not low
	env.glow_intensity=.72
	env.glow_bloom=.014
	env.glow_hdr_threshold=1.1
	if level>0:
		env.fog_light_color=Color(["69444a","6f4844","274b60","3a5956","752526"][act])
		env.fog_density=.045 if level<4 else .061
		env.ambient_light_energy=.19 if level<4 else .15
	for row in [["ebbb68",.8,0.],["633321",.6,0.],["14272a",.35,0.],["690f20",.08,0.],["ffce78",.18,2.65],["86ffdf",.18,2.3],["281618",.12,0.]]:
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(row[0])
		mat.metallic=row[1]
		mat.roughness=.36
		if row[2]>0:
			mat.emission_enabled=true
			mat.emission=Color(row[0])
			mat.emission_energy_multiplier=row[2]
		if level>0:
			if row[0]=="690f20":mat.albedo_color=Color(["690f20","561238","0e394c","164139","501413"][level])
			if row[0]=="ffce78":
				mat.emission=Color(["ffce78","ffd096","94edff","b3f6d0","ff8249"][level])
				mat.emission_energy_multiplier=1.7 if level!=4 else 1.25
		batches[row[0]]={"material":mat,"poses":[]}
	for i in 3:
		var mat=ShaderMaterial.new()
		mat.shader=Paint
		mat.set_shader_parameter("fabric",preload("res://runout/breach/assets/textures/dirty_carpet/diff.jpg"))
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("style",i)
		mat.set_shader_parameter("act",level)
		batches[["carpet","canopy","drape"][i]]={"material":mat,"poses":[]}
	var mid=-1.7*(depth-1)
	midpoint=Vector3(0.,0.,mid)
	var extent=Vector3(width*3.4+.4,.18,depth*3.4+.4)
	put(Transform3D.IDENTITY,"carpet",Vector3(0,-.09,mid),extent)
	put(Transform3D.IDENTITY,"canopy",Vector3(0,3.58,mid),extent)
	solid(Vector3(0,-.09,mid),extent,0.)

func solid(at,size,yaw):
	var body=StaticBody3D.new()
	body.position=at
	body.rotation.y=yaw
	var box=CollisionShape3D.new()
	box.shape=BoxShape3D.new()
	box.shape.size=size
	body.add_child(box)
	add_child(body)
	return body

func put(t,key,p,size,roll=0.):
	var xf=t*Transform3D(Basis(Vector3.BACK,roll).scaled_local(size),p)
	# Mirrored booth trim shares a MultiMesh with the right-handed pieces.
	if xf.basis.determinant()<0.:xf.basis.x=-xf.basis.x
	batches[key].poses.append(xf)

func letter(t,at,copy,height,tint="ffe1a1"):
	var text=Label3D.new()
	text.font=font
	text.font_size=72
	text.pixel_size=height/72.
	text.outline_size=6
	text.outline_modulate=Color("240e14")
	text.modulate=Color(tint)
	text.text=copy
	text.transform=t*Transform3D(Basis.IDENTITY,at)
	text.double_sided=false
	text.shaded=false
	add_child(text)
	return text

func tile(p,r,c):
	var xf=Transform3D(Basis.IDENTITY,p)
	put(xf,"14272a",Vector3(0,3.446,0),Vector3(.53,.11,.53),PI*.25)
	put(xf,"ebbb68",Vector3(0,3.38,0),Vector3(.385,.046,.385),PI*.25)
	for j in 8:
		var a=j*PI/4.
		put(xf,"ffce78",Vector3(.157*cos(a),3.33,.157*sin(a)),Vector3.ONE*.089)
	for j in 2:
		var rail=xf.rotated_local(Vector3.UP,j*PI*.5)
		put(rail,"633321",Vector3(0,3.459,1.7),Vector3(3.4,.11,.13))
		if level>0 and (r+c+j)%2==0:continue
		for i in 9:
			put(rail,"ffce78",Vector3((i-4)*.37,3.324-.194*sin(PI*i/8.),1.7),Vector3.ONE*.05)
			put(rail,"633321",Vector3((i-4)*.37,3.358-.194*sin(PI*i/8.),1.7),Vector3(.38,.013,.013),-.212*cos(PI*i/8.))
	if (c+r)%2==0 or r==0:
		var light=OmniLight3D.new()
		light.position=p+Vector3.UP*2.74
		light.light_color=Color("ffb565" if r<3 or c%2 else "79cfc9")
		light.omni_range=5.45
		light.light_energy=1.31
		if level>0:
			light.light_color=Color(["ffffff","ffc789","64c8f5","9cd6bf","ff6247"][level])
			light.light_energy=1.29 if level<4 else .93
		add_child(light)
		lamps.append(light)

func wall(p,yaw,role="plain",col=0):
	var xf=Transform3D(Basis(Vector3.UP,yaw),p)
	var body=solid(p+Vector3.UP*1.75,Vector3(3.405,3.5,.18),yaw)
	for s in [-1.,1.]:
		var x=s*1.615
		put(xf,"14272a",Vector3(x,1.76,0),Vector3(.175,3.52,.202))
		for side in [-1,1]:
			put(xf,"ebbb68",Vector3(x+.061*side,1.76,0),Vector3(.019,3.52,.243))
		for y in [.09,.24,2.746,2.894,3.31]:
			put(xf,"633321",Vector3(x,y,0),Vector3(.237,.125,.257))
			put(xf,"ebbb68",Vector3(x,y+.04,0),Vector3(.247,.026,.276))
		for i in range(0,8,2 if level>0 and role=="plain" else 1):
			var y=.395+i*.31
			put(xf,"ebbb68",Vector3(x,y,0),Vector3(.084,.084,.232),PI*.25)
			for side in [-1,1]:
				put(xf,"ffce78",Vector3(x,y,.129*side),Vector3.ONE*(.08 if role=="star" else .057))
	for y in [.067,2.92]:
		put(xf,"14272a",Vector3(0,y,0),Vector3(3.15,.129,.18))
		put(xf,"ebbb68",Vector3(0,y+.047,0),Vector3(3.15,.024,.206))
		put(xf,"633321",Vector3(0,y-.046,0),Vector3(3.15,.033,.193))
	put(xf,"690f20",Vector3(0,3.233,0),Vector3(3.12,.536,.167))
	put(xf,"ebbb68",Vector3(0,3.454,0),Vector3(3.12,.027,.24))
	for i in range(-6,7,2 if level>0 else 1):
		var y=3.23+.13*cos(i*PI/3.)
		put(xf,"ebbb68",Vector3(.231*i,y,0),Vector3(.13,.13,.19),PI*.25)
		put(xf,"14272a",Vector3(.231*i,y,0),Vector3(.098,.098,.21),PI*.25)
	if role in ["exit","velvet"]:
		put(xf,"drape",Vector3(0,1.5,0),Vector3(3.06,2.74,.12))
		if role=="exit":
			gate=p+Vector3.UP*1.45
			put(xf,"14272a",Vector3(0,2.19,.12),Vector3(1.87,.51,.12))
			var wording="北 门 验 票" if level==1 else ("安 全 出 口" if level==4 else "下 一 幕")
			letter(xf,Vector3(0,2.19,.193),wording,.258,"95ffdd")
			for i in 14:
				put(xf,"86ffdf",Vector3(-.9+.139*i,2.49,.16),Vector3.ONE*.066)
		return
	var root=Node3D.new()
	root.transform=xf
	add_child(root)
	var pane=silver.add_pane(root,grain,role=="star" or role=="booth")
	if role=="star":
		stars[col]={"pane":pane,"body":body,"at":p+Vector3.UP*1.47}
		put(xf,"14272a",Vector3(0,3.21,.12),Vector3(1.75,.44,.088))
		letter(xf,Vector3(0,3.21,.175),"★    %s    ★"%["Ⅰ","Ⅱ","Ⅲ"][(col+2)/2],.254)
		for s in [-1.,1.]:
			put(xf,"ebbb68",Vector3(s*1.39,2.72,.113),Vector3(.29,.29,.052),PI*.25)
			letter(xf,Vector3(s*1.39,2.72,.147),"★",.21,"551514")
	elif role=="entrance":
		put(xf,"14272a",Vector3(0,3.18,.12),Vector3(2.412,.46,.083))
		letter(xf,Vector3(0,3.19,.168),"✦    镜  中  加  演    ✦",.228)
		letter(xf,Vector3(0,.57,.035),"请 勿 带 走 自 己 的 倒 影",.088)
	for side in [-1.,1.]:
		for j in 3:
			var w=.57-.114*j
			put(xf,"ebbb68",Vector3(side*(1.53-w*.35),2.852-w*.35,0),Vector3(w,.021,.061),side*PI*.25)

	return pane

func marker(xf,copy):
	put(xf,"14272a",Vector3(0,3.181,.123),Vector3(2.44,.43,.097))
	for s in [-1.,1.]:
		put(xf,"ebbb68",Vector3(1.19*s,3.181,.18),Vector3(.039,.4,.027))
		put(xf,"86ffdf",Vector3(1.035*s,3.181,.18),Vector3.ONE*.102)
	letter(xf,Vector3(0,3.18,.183),copy,.186,"ffdfad")

func counter(st):
	var t=st.xf
	marker(t,st.title)
	st.sign=letter(t,Vector3(0,.54,.136),st.note,.108,"ffe19f")
	# Walnut ledge, brass edging and lamps under the counter glass.
	put(t,"633321",Vector3(0,.822,.126),Vector3(2.31,.089,.251))
	put(t,"ebbb68",Vector3(0,.841,.258),Vector3(2.36,.016,.021))
	put(t,"14272a",Vector3(0,.528,.07),Vector3(2.13,.51,.11))
	for i in 9:put(t,"ffce78",Vector3((i-4)*.213,.328,.15),Vector3.ONE*.04)
	for side in [-1.,1.]:
		put(t,"ebbb68",Vector3(.912*side,.592,.159),Vector3(.03,.35,.05))
		put(t,"633321",Vector3(.941*side,.639,.14),Vector3(.07,.25,.063),PI*.25)
	if st.kind=="seat":
		if not landmarks:landmarks=preload("res://mirror_show/landmarks.gd").new()
		landmarks.booth(self,t)
		# Reflection layer only. The inversion is intentional: the camera
		# behind the pane is laterally flipped by glass.gdshader.
		var stamp=letter(t,Vector3(.73,1.92,.22),str(st.value),.48,"ffdd91")
		stamp.layers=32
		stamp.double_sided=true
		stamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.stamp=stamp

func seats_ready(all_found):
	if landmarks:landmarks.illuminate(all_found)

func finish():
	if landmarks:landmarks.build(self)
	for key in batches:
		var batch=batches[key]
		if batch.poses.is_empty():continue
		var node=MultiMeshInstance3D.new()
		var data=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.mesh=bulb if key in ["ffce78","86ffdf"] else cuboid
		data.instance_count=batch.poses.size()
		for j in data.instance_count:data.set_instance_transform(j,batch.poses[j])
		node.multimesh=data
		node.material_override=batch.material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()
