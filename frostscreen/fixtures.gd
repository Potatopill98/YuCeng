extends RefCounted
const R=preload("res://frostscreen/rules.gd")
const GLASS_SHADER=preload("res://frostscreen/frost.gdshader")
const SURFACE=preload("res://frostscreen/fabric.gdshader")
const CERAMIC=preload("res://frostscreen/pot.gdshader")
const MATERIALS:=[
	"#495452","#56605a","#282f36","#3c514b","#536866","#9c815b","#756b57","#6b5240",
	"#6b4937","#3a462e","#6b7147","#47281b","#a8aba0","#2f241b","#556764","#202a32",
	"#9faeac","#253a31","#4e3123","#3f4944","#1e302a","#747e74",
	"#c8a56c","#80adc0","#454e4f","#30221a","#292e33","#354449"]
enum { CONCRETE, COLD_TILE, HAZE, STEEL, SHINE, BRASS, WOOD, WOOD2, CLAY, OLIVE, LEAF,
	SOIL, STENCIL, BLACK, SLATE, NIGHT, EDGE, PLANTBOX, POT, SCRUB, ALGAE, MORTAR,
	LUX, COLD_LUX, SHUTTER, RUST, GUTTER, MATTE }
var materials:Array[Material]=[]
var placements:Dictionary={}
var counts:=Vector3i.ZERO
var solids:=StaticBody3D.new()
var random:=RandomNumberGenerator.new()
var box:=BoxMesh.new()
var round_mesh:=CylinderMesh.new()
var stem:=SphereMesh.new()

static func mat(i:int)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(MATERIALS[i])
	m.roughness=.82 if i not in [SHINE,BRASS,EDGE,SLATE,STENCIL] else .46
	m.metallic=.24 if i in [STEEL,SHINE,BRASS,EDGE,GUTTER] else .02
	if i in [LUX,COLD_LUX]:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=m.albedo_color.lightened(.22)
	return m

static func glaz(seed:float)->ShaderMaterial:
	var g:=ShaderMaterial.new()
	g.shader=GLASS_SHADER
	g.set_shader_parameter("phase",seed)
	return g

func paint(i:int,tint:Color,rough:float=.7)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=SURFACE
	m.set_shader_parameter("paint",Color(MATERIALS[i]))
	m.set_shader_parameter("fleck",tint)
	m.set_shader_parameter("rough",rough)
	return m

func b(i:int,p:Vector3,s:Vector3,r:=Vector3.ZERO,k:=0)->void:
	var section:=3 if s.z>8. or i in [CONCRETE,MORTAR,HAZE] else clampi(floori((p.z+28.)/16.),0,2)
	var key:=i*4+section
	if not placements.has(key):placements[key]=[]
	placements[key].append([k,Transform3D(Basis.from_euler(r).scaled_local(s),p)])
	counts.x+=1

func wall(c:Vector3,s:Vector3,bits:=3)->void:
	var shape:=CollisionShape3D.new()
	var cube:=BoxShape3D.new()
	cube.size=s
	shape.shape=cube
	shape.position=c
	if bits==3:
		solids.add_child(shape)
	else:
		var shell:=StaticBody3D.new()
		shell.collision_layer=bits
		shell.collision_mask=0
		shell.add_child(shape)
		solids.add_child(shell)
	counts.y+=1

static func cube(parent:Node3D,tag:String,at:Vector3,size:Vector3,m:Material)->MeshInstance3D:
	var x:=MeshInstance3D.new()
	var q:=BoxMesh.new()
	q.size=size
	x.mesh=q
	x.material_override=m
	x.position=at
	x.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	x.name=tag
	parent.add_child(x)
	return x

func face(parent:Node3D,tag:String,p:Vector3,w:float,h:float,angle:float,phase:float)->void:
	var mesh:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(w,h)
	mesh.mesh=quad
	mesh.material_override=glaz(phase)
	mesh.position=p
	mesh.rotation.y=angle
	mesh.name=tag
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	counts.z+=1

func _room(scene:Node3D)->void:
	b(CONCRETE,Vector3(0.,-.137,-4.48),Vector3(10.35,.267,47.2))
	wall(Vector3(0.,-.14,-4.484),Vector3(10.35,.28,47.2))
	# Glazing is physically solid to the walker, not opaque to the fictitious shadow.
	wall(Vector3(-5.075,1.76,-4.52),Vector3(.20,3.56,47.1),1)
	wall(Vector3(5.075,1.76,-4.52),Vector3(.20,3.56,47.1))
	wall(Vector3(0.,1.58,19.13),Vector3(10.36,3.20,.21))
	wall(Vector3(-2.71,1.57,-24.84),Vector3(4.45,3.15,.22))
	wall(Vector3(3.29,1.57,-24.84),Vector3(3.03,3.15,.22))
	wall(Vector3(.612,1.57,-28.02),Vector3(10.1,3.15,.24))
	wall(Vector3(0.,3.76,-4.),Vector3(10.33,.20,47.))
	for x in [-5.06,5.06]:
		b(HAZE,Vector3(x,.327,-4.5),Vector3(.27,.66,46.7))
		b(SHINE,Vector3(x,.686,-4.5),Vector3(.29,.055,46.65))
		b(STEEL,Vector3(x,2.178,-4.5),Vector3(.14,.045,46.8))
		b(STEEL,Vector3(x,3.375,-4.5),Vector3(.20,.105,46.8))
	for z in range(-27,20):
		b(MORTAR,Vector3(0.,.001,float(z)),Vector3(10.19,.009,.019))
		if abs(z)%3==0:
			for n in 24:
				var xx:=random.randf_range(-4.8,4.75)
				b([COLD_TILE,MORTAR,SCRUB][n%3],Vector3(xx,.009,float(z)+random.randf()),Vector3(random.randf_range(.033,.85),.002,random.randf_range(.014,.068)),Vector3(.0,random.randf_range(-.44,.44),.0))
	for x in [-3.85,-2.77,-1.5,-.25,1.0,2.26,3.55,4.73]:
		b(MORTAR,Vector3(x,.001,-4.52),Vector3(.019,.008,46.6))
	for col in 17:
		var z:=17.87-2.71*col
		for side in [-1.,1.]:
			var x:float=side*5.01
			b(STEEL,Vector3(x,1.83,z+1.37),Vector3(.13,3.03,.09))
			b(STEEL,Vector3(x,3.67,z),Vector3(.094,.72,2.72),Vector3(.0,.0,-side*.97))
			face(scene,"Pane%02d%s"%[col,"L" if side<0. else "R"],Vector3(x+.022*side,1.991,z),2.652,2.62,-side*PI*.5,(col*7+int(side))*1.36)
			if col%3==0:
				for j in 7:
					var offset:=random.randf_range(-1.21,1.21)
					b(SHINE,Vector3(x-side*.028,random.randf_range(.83,2.48),z+offset),Vector3(.004,random.randf_range(.057,.43),.008))
		if col%2==0:
			for side in [-1.,1.]:
				b(SHINE,Vector3(side*2.53,4.08,z),Vector3(5.68,.126,.10),Vector3(.0,.0,-side*.397))
				b(STEEL,Vector3(side*2.83,3.27,z+.065),Vector3(4.75,.068,.062))
				b(MATTE,Vector3(side*2.35,4.09,z-.695),Vector3(5.74,.055,1.3),Vector3(.0,.0,-side*.42))
	var spine:=Vector3(0.,5.147,-4.34)
	b(STEEL,spine,Vector3(.14,.11,46.50))
	for x in [-3.85,3.45]:
		for y in [.64,3.334]:
			b(GUTTER,Vector3(x,y,-4.61),Vector3(.082,.082,46.15))
			for z in range(-23,18,4):
				b(SHINE,Vector3(x,y,float(z)),Vector3(.126,.113,.122))
	for side in [-1.,1.]:
		for i in 29:
			var z:=random.randf_range(-27.,18.5)
			var h:=random.randf_range(.56,4.1)
			b(NIGHT,Vector3(side*5.17,h*.49,z),Vector3(.065,h,.034),Vector3(random.randf_range(-.28,.42),.0,random.randf_range(-.17,.18)))
	b(SLATE,Vector3(0.,1.62,19.09),Vector3(10.22,3.25,.23))
	b(MATTE,Vector3(-2.71,1.55,-24.84),Vector3(4.45,3.15,.20))
	b(MATTE,Vector3(3.29,1.55,-24.84),Vector3(3.03,3.15,.20))
	b(NIGHT,Vector3(.612,1.58,-27.98),Vector3(10.14,3.15,.21))
	for zz in [-24.64,-25.16]:
		b(EDGE,Vector3(.612,.012,zz),Vector3(2.23,.015,.041))
	for zz in [15.58,-3.38,-11.05,-21.73]:
		b(SHINE,Vector3(-3.82,.048,zz),Vector3(.55,.085,.39))
		for i in 6:b(BLACK,Vector3(-4.026+i*.080,.094,zz),Vector3(.031,.007,.325))

func _bay(scene:Node3D,i:int)->void:
	# Ceiling rail, weathered sockets and anchored steel posts all remain baked.
	var c:Vector3=R.STOP[i]
	var z0:=c.z
	b(SHINE,Vector3(c.x,2.194,z0+1.96),Vector3(.105,.087,13.48))
	b(STEEL,Vector3(c.x,2.262,z0+1.96),Vector3(.23,.052,13.53))
	for off in [-3.,-.9,1.3,3.58,5.71,8.2]:
		b(SLATE,Vector3(c.x,2.99,z0+off),Vector3(.095,1.49,.09))
	for off in [-2.93,3.82,7.07]:
		b(BRASS,Vector3(c.x,.016,z0+off),Vector3(.184,.031,.19))
	for off in [-2.64,2.56]:
		b(SHINE,Vector3(-4.989,1.474,z0+off),Vector3(.165,.049,.042))
		b(MATTE,Vector3(-4.947,.56,z0+off),Vector3(.218,1.119,.056))
	for off in [-2.92,2.92]:
		b(BRASS,Vector3(-4.951,2.42,z0+off),Vector3(.132,.34,.156))
	for j in 3:
		b(STEEL,Vector3(-4.946,1.424+.61*j,z0),Vector3(.092,.043,5.55))
	var h:Vector3=R.HANDLE[i]
	b(SHINE,h-Vector3(0.,.677,.09),Vector3(.13,1.124,.15))
	b(GUTTER,h+Vector3(.0,.069,-.076),Vector3(.29,.248,.22))
	b(BRASS,h+Vector3(.0,.037,.05),Vector3(.194,.045,.095))
	b(EDGE,h+Vector3(.0,.08,.082),Vector3(.056,.213,.059))
	b(RUST,h-Vector3(0.,1.196,.06),Vector3(.46,.066,.411))
	# Solid shoulders of the alcove. Recovery location is ahead of the window.
	var alc:Vector3=R.REST[i]
	b(STEEL,alc+Vector3(-.46,1.06,.57),Vector3(.107,2.10,1.94))
	wall(alc+Vector3(-.46,1.06,.57),Vector3(.107,2.10,1.94))
	b(MATTE,alc+Vector3(-.448,1.06,.57),Vector3(.08,1.87,1.76))
	b(EDGE,alc+Vector3(-.46,1.06,-.407),Vector3(.10,2.10,.043))
	for n in 7:b(COLD_TILE,alc+Vector3(.23,.008,-.17+.206*n),Vector3(.69,.012,.021))
	# Work lamp: fixed pool plus separate steel cage; no shadow-map allocation.
	var lum:=OmniLight3D.new()
	lum.name="Pool%d"%i
	lum.position=Vector3(1.42,2.92,z0+.69)
	lum.light_color=Color("#e9c7a0") if i==0 else Color("#b7c3a9")
	lum.light_energy=.77 if i==0 else .65
	lum.omni_range=7.26
	lum.omni_attenuation=1.28
	scene.add_child(lum)
	b(GUTTER,lum.position+Vector3(.0,.222,.0),Vector3(.62,.158,1.62))
	b(LUX,lum.position+Vector3(.0,.130,.0),Vector3(.52,.039,1.49))
	for n in 6:b(STEEL,lum.position+Vector3(.0,.108,-.62+.244*n),Vector3(.56,.021,.027))

func _plant(c:Vector3,h:float,index:int)->void:
	var m:=CLAY if index%3!=0 else GUTTER
	var p:=c+Vector3.UP*.115
	b(m,p,Vector3(.20,.227,.20),Vector3.ZERO,1)
	b(SOIL,p+Vector3.UP*.117,Vector3(.188,.018,.188),Vector3.ZERO,1)
	b(STEEL,p+Vector3.UP*.11,Vector3(.215,.034,.215),Vector3.ZERO,1)
	for n in 3:
		var y:=random.randf_range(.20,.38)*h
		var dx:=random.randf_range(-.11,.11)*h
		var z:=random.randf_range(-.075,.11)*h
		b([OLIVE,LEAF,ALGAE][(n+index)%3],p+Vector3(dx,.1+y,z),Vector3(.088*h,.23*h,.06*h),Vector3(-1.4+z*7.,.65*n,-.37+dx*18.),2)
	b(SCRUB,p+Vector3.UP*(h*.155+.10),Vector3(.018,.35*h,.018),Vector3(-.1,.0,.14),1)

func _greenhouse()->void:
	for i in 6:
		var z:=15.-i*6.15
		var x:=3.93+(.20 if i==3 else .0)
		var l:=2.44 if i%2==0 else 2.85
		var y:=.89+i%3*.07
		b(WOOD2,Vector3(x,y,z),Vector3(1.28,.085,l))
		b(WOOD,Vector3(x,y-.037,z),Vector3(1.312,.054,l))
		for j in [-1,1]:
			for k in [-1,1]:
				b(STEEL,Vector3(x+.555*j,.466,z+(l/2.-.11)*k),Vector3(.078,.915,.084))
		b(MATTE,Vector3(x,y-.537,z),Vector3(1.25,.03,l-.08))
		b(SOIL,Vector3(x+.115,y+.05,z),Vector3(.92,.038,l-.25))
		wall(Vector3(x,.5,z),Vector3(1.27,1.012,l))
		for j in 9:
			var p:=Vector3(x-.39+j%3*.36,y+.037,z-.71+j/3*.435)
			_plant(p,random.randf_range(.54,1.26),j+i)
		for n in 4:
			var p:=Vector3(x-.45+.28*n,y-.487,z+.73-.17*n)
			b(CLAY,p,Vector3(.20,.217,.20),Vector3.ZERO,1)
			b(BLACK,p+Vector3.UP*.10,Vector3(.154,.024,.154),Vector3.ZERO,1)
	# Left lane changes from empty wet flooring to low pots, never fake fog cover.
	for j in 8:
		var z:=17.74-5.08*j
		var x:=-4.38
		b(STEEL,Vector3(x,.26,z),Vector3(.12,.48,.52))
		b(WOOD2,Vector3(x,.538,z),Vector3(.77,.085,.64))
		b(ALGAE,Vector3(x,.608,z),Vector3(.63,.064,.49))
		for n in 6:_plant(Vector3(x-.19+.18*(n%3),.64,z-.13+.29*(n/3)),random.randf_range(.4,1.2),n+j)
	# Opaque nursery trough: waist height, distinct from rolling shutter.
	var zz:float=R.AREA[1]
	b(PLANTBOX,Vector3(-.938,.81,zz),Vector3(.847,.88,6.23))
	b(SOIL,Vector3(-.938,1.218,zz),Vector3(.769,.053,6.20))
	for x in [-1.384,-.492]:
		b(EDGE,Vector3(x,1.252,zz),Vector3(.061,.055,6.24))
		b(STEEL,Vector3(x,.394,zz),Vector3(.148,.784,6.21))
	for j in 32:
		var z:=zz-3.035+j*.196
		var x:=-.927+random.randf_range(-.21,.21)
		b([LEAF,ALGAE,OLIVE][j%3],Vector3(x,1.295,z),Vector3(.10,.14,.1),Vector3(.0,.28*j,.38-j%4*.29),2)
		b(SHINE,Vector3(-.445,.847,z),Vector3(.025,.610,.024))
	wall(Vector3(-.938,.638,zz),Vector3(.906,1.277,6.25))
	# Slatted ceiling shades and drip trays are silhouette-only.
	for d in 9:
		var z:=17.0-d*4.8
		b(GUTTER,Vector3(-2.8,2.525,z),Vector3(.68,.05,1.99))
		for n in 9:b(STEEL,Vector3(-2.72,2.487,z-.85+.21*n),Vector3(.55,.026,.04))
	for i in 19:
		b(ALGAE,Vector3(2.51+random.randf_range(-.10,.37),.013,random.randf_range(-22.0,18.3)),Vector3(random.randf_range(.021,.112),.002,random.randf_range(.115,.44)),Vector3(.0,.14*i,.0))

func _cabinet()->void:
	var p:=R.POT
	b(WOOD2,p+Vector3(.0,.0,-.259),Vector3(1.36,1.70,.23))
	b(WOOD,p+Vector3(.0,-.433,-.037),Vector3(1.44,.086,.61))
	b(WOOD,p+Vector3(.0,.853,-.04),Vector3(1.42,.091,.60))
	for x in [-.69,.69]:
		b(WOOD,p+Vector3(x,.196,.062),Vector3(.11,1.32,.588))
		b(BRASS,p+Vector3(x*.89,.19,.357),Vector3(.083,1.156,.027))
	for y in [-.398,.758]:b(BRASS,p+Vector3(.0,y,.344),Vector3(1.309,.034,.021))
	b(MATTE,p+Vector3(.0,.27,-.145),Vector3(1.27,1.05,.19))
	b(BRASS,p+Vector3(.616,.169,.370),Vector3(.16,.10,.049))
	b(BLACK,p+Vector3(.615,.169,.400),Vector3(.025,.043,.01))
	b(STEEL,p+Vector3(.616,.265,.365),Vector3(.11,.095,.032))
	b(WOOD2,p+Vector3(.0,-.856,.021),Vector3(1.44,.041,.59))
	for x in [-.62,.62]:
		b(WOOD2,p+Vector3(x,-.831,.031),Vector3(.10,.68,.50))
	# Fired ceramic nursery scale; fixed marks to judge a moving stain.
	var gauge:=p+Vector3(.296,-.083,.234)
	b(CLAY,gauge,Vector3(.066,.383,.023))
	for i in 4:
		b(EDGE,gauge+Vector3(-.011,-.123+float(i)*.083,.013),Vector3(.043,.008,.004))
	b(LUX,p+Vector3(.426,.519,.351),Vector3(.017,.017,.007))
	b(EDGE,p+Vector3(.488,.633,.331),Vector3(.013,.189,.006),Vector3(.0,.0,.39))
	b(EDGE,p+Vector3(-.407,.564,.331),Vector3(.011,.254,.007),Vector3(.0,.0,.56))
	wall(p+Vector3(.0,-.165,.0),Vector3(1.42,2.036,.61))

func fired_pot(scene:Node3D)->void:
	var profile:=[Vector2(.214,.0),Vector2(.225,.017),Vector2(.236,.104),Vector2(.262,.234),Vector2(.283,.343),Vector2(.294,.354),Vector2(.301,.371),Vector2(.297,.387),Vector2(.284,.389),Vector2(.272,.381),Vector2(.267,.36),Vector2(.254,.318),Vector2(.232,.200),Vector2(.204,.086),Vector2(.171,.057),Vector2(.006,.057)]
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var tris:=PackedInt32Array()
	const SIDES:=28
	for i in profile.size():
		var a:Vector2=profile[maxi(0,i-1)]
		var b0:Vector2=profile[mini(profile.size()-1,i+1)]
		var p0:Vector2=profile[i]
		var tangent:Vector2=(b0-a).normalized()
		for j in SIDES+1:
			var u:=float(j)/float(SIDES)
			var theta:=u*TAU
			var radial:=Vector3(cos(theta),0.,sin(theta))
			var seam:=.0029*sin(theta*3.0+.38)+.0013*sin(theta*7.0-i*.318)
			v.append(radial*(p0.x+seam)+Vector3.UP*p0.y)
			n.append((radial*tangent.y-Vector3.UP*tangent.x).normalized())
			tex.append(Vector2(u+(2.0 if i>8 else 0.),p0.y/.389))
	for i in profile.size()-1:
		for j in SIDES:
			var a:=i*(SIDES+1)+j
			var b0:=a+SIDES+1
			for index in [a,a+1,b0,b0,a+1,b0+1]:tris.append(index)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_TEX_UV]=tex
	data[Mesh.ARRAY_INDEX]=tris
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var ceramic:=ShaderMaterial.new()
	ceramic.shader=CERAMIC
	ceramic.set_shader_parameter("damp_height",.764)
	var actor:=MeshInstance3D.new()
	actor.name="MoisturePot"
	actor.mesh=mesh
	actor.material_override=ceramic
	actor.position=R.POT+Vector3(-.172,-.411,-.027)
	actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.set_meta("cabinet",true)
	scene.add_child(actor)
func bake(scene:Node3D)->void:
	random.seed=0x104506
	solids.name="AnchoredCollision"
	solids.collision_layer=3
	solids.collision_mask=0
	scene.add_child(solids)
	for i in MATERIALS.size():materials.append(mat(i))
	materials[CONCRETE]=paint(CONCRETE,Color("#586461"))
	materials[WOOD2]=paint(WOOD2,Color("#766348"),.83)
	materials[HAZE]=paint(HAZE,Color("#3b4c52"),.66)
	materials[MORTAR]=paint(MORTAR,Color("#5f6760"),.82)
	round_mesh.height=1.
	round_mesh.radial_segments=8
	stem.radial_segments=7
	stem.rings=3
	_room(scene)
	_bay(scene,0)
	_bay(scene,1)
	_greenhouse()
	_cabinet()
	fired_pot(scene)
	var forms:=[box.get_mesh_arrays(),round_mesh.get_mesh_arrays(),stem.get_mesh_arrays()]
	var baked_v:=0
	var baked_tri:=0
	for key in placements.keys():
		var pos:=PackedVector3Array()
		var norm:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var idx:=PackedInt32Array()
		for inst:Array in placements[key]:
			var mesh:Array=forms[inst[0]]
			var x:Transform3D=inst[1]
			var basis_normal:=x.basis.inverse().transposed()
			var begin:=pos.size()
			var vertices:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=mesh[Mesh.ARRAY_NORMAL]
			var tx:PackedVector2Array=mesh[Mesh.ARRAY_TEX_UV]
			for j in vertices.size():
				pos.append(x*vertices[j])
				norm.append((basis_normal*normals[j]).normalized())
				uv.append(tx[j])
			var indices:PackedInt32Array=mesh[Mesh.ARRAY_INDEX]
			for j in indices:idx.append(begin+j)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=pos
		data[Mesh.ARRAY_NORMAL]=norm
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_INDEX]=idx
		var cpu:=ArrayMesh.new()
		cpu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var actor:=MeshInstance3D.new()
		actor.name="Fixed%02d"%key
		actor.mesh=cpu
		actor.material_override=materials[int(float(key)/4.)]
		actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.set_meta("vertices",pos.size())
		actor.set_meta("triangles",int(float(idx.size())/3.))
		scene.add_child(actor)
		baked_v+=pos.size()
		baked_tri+=int(float(idx.size())/3.)
	scene.set_meta("vertex_count",baked_v)
	scene.set_meta("tri_count",baked_tri)
	scene.set_meta("counts",counts)
