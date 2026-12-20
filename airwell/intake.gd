extends Node3D
## Intake geometry and animated fittings shared by all Airwell sessions.
const Fittings := preload("res://airwell/intake_fittings.gd")
var impellers:=preload("res://airwell/floodworks_plant.gd").new()
var fan_lamps:Array[OmniLight3D]=[]
const VENTS := [Vector3(-2.1,0,-2.35),Vector3(2.1,0,-16.0)]
const PAD := Color("#484d49")
const METAL := Color("#303b3c")
const LINE := Color("#ba985e")
var local_words := preload("res://airwell/locale.gd").new()
var overhead: Array[OmniLight3D] = []
var door: MeshInstance3D
var counter: Node3D
var count_faces: Array[Label3D] = []
var story_plate: Label3D
var valve_titles: Array[Label3D] = []
var blades: Array[Node3D] = []
var strips: Array[Node3D] = []
var marks: Array[StandardMaterial3D] = []
var needle: Array[Node3D] = []
var wheels: Array[Node3D] = []
var state_lamps: Array[StandardMaterial3D] = []
var library: Dictionary = {}

func build_intake() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#101b1e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9eb6b3")
	env.ambient_light_energy = .44
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=18.
	env.fog_depth_end=94.
	env.fog_depth_curve=1.38
	env.fog_light_color=Color("#293d40")
	env.fog_light_energy=.58
	env.fog_density=.94
	env.glow_enabled=true
	env.glow_intensity=.36
	env.glow_hdr_threshold=1.14
	env.glow_bloom=.024
	world.environment = env
	add_child(world)
	# Three simple safe platforms and two raised decks; one body per walking surface.
	for deck in [[11.65,7.9,8.7],[-2.6,5.5,8.7],[-18.8,11.9,8.7],[3.925,7.55,3.4],[-9.10,7.50,3.4]]:
		var pos := Vector3(0,-.17,deck[0])
		box(pos,Vector3(deck[2],.34,deck[1]),PAD,true)
		for x in [-1,1]:
			box(pos+Vector3(x*(deck[2]*.5-.15),.179,0),Vector3(.09,.018,deck[1]-.04),LINE)
	box(Vector3(-8,-1.86,-4),Vector3(.25,12.5,42),METAL,true)
	# The former side doors are sealed pipe returns, with no connecting rooms.
	box(Vector3(8,-1.86,-4),Vector3(.25,12.5,42),METAL,true)
	# Static return grilles are batched with the sump fittings.
	# Buttresses close the dry deck ends. There is no traversable void
	# under the walk or the bank, and a rescue line stays in its own pool.
	for slab in [[11.65,7.9,8.7],[-2.6,5.5,8.7],[-18.8,11.9,8.7],[3.925,7.55,3.4],[-9.1,7.5,3.4]]:
		var wide:bool=slab[2]>4.
		box(Vector3(0,-2.49,slab[0]),Vector3(15.8 if wide else 3.4,4.30,slab[1]),METAL,true)
		if wide:
			for side in [-1.,1.]:
				box(Vector3(side*6.11,-.17,slab[0]),Vector3(3.52,.34,slab[1]),PAD,true)
	for x in [-1,1]:
		box(Vector3(x*7.78,4.52,-4),Vector3(.34,.31,42),Color("#53615e"))
	for z in [-24.62,15.52]:
		if z < -24.0:
			for flank in [-1.0,1.0]:
				box(Vector3(flank*4.65,2.75,z),Vector3(6.70,5.5,.32),METAL,true)
			box(Vector3(0,4.21,z),Vector3(2.60,2.58,.32),METAL,true)
		else:
			box(Vector3(0,2.75,z),Vector3(16,5.5,.32),METAL,true)
		for x in [-3.8,3.8]:
			box(Vector3(x,2.52,z+.20),Vector3(.27,5,.34),Color("#4b5755"))
	box(Vector3(0,-6.55,-4),Vector3(16,.3,42),Color("#112125"))
	box(Vector3(0,5.30,-4),Vector3(16,.24,42),METAL)
	for z in [13.4,7.9,1.4,-5.1,-11.6,-18.1,-22.3]:
		box(Vector3(0,4.76,z),Vector3(15.5,.36,.32),Color("#415053"))
		var duty:bool=z>0.0
		var tube:=Color("#fff1cf") if z>3.0 else Color("#dae1c9")
		box(Vector3(0,4.46,z),Vector3(1.60,.08,.19),tube if duty else Color("#ced3af"),false,true)
		if duty:
			# The first lamps share the old circuit and fixture count. Their falloff
			# can actually reach the concrete. The colder first fan is a step away.
			var source:=light(Vector3(0,4.29,z),Color("#ffe6c7") if z>3.0 else Color("#dce0cf"),1.36 if z>3.0 else .97,12.3)
			source.omni_attenuation=.78
			overhead.push_back(source)
		else:
			overhead.push_back(light(Vector3(0,4.2,z),Color("#b8d2c2"),1.04 if z< -21. else .86,7.2))
	for i in 2:
		sector(i)
		valve(i)
	# Family resemblance to the duty desks, not a copied directory: worn
	# enamel inset and small returns, with two physical hanging rods.
	box(Vector3(0,2.56,8.49),Vector3(3.16,.57,.112),Color("#263b32"))
	box(Vector3(0,2.56,8.544),Vector3(3.12,.531,.034),Color("#76684a"))
	box(Vector3(0,2.56,8.565),Vector3(3.075,.487,.019),Color("#345044"))
	for side in [-1.,1.]:
		var x:float=float(side)*1.345
		box(Vector3(x,3.84,8.52),Vector3(.046,2.06,.064),Color("#4a584f"))
		box(Vector3(x,5.104,8.52),Vector3(.136,.16,.194),Color("#4a584f"))
		box(Vector3(x,4.99,8.52),Vector3(.077,.11,.090),Color("#76684a"))
		for y in [2.392,2.734]:
			box(Vector3(x,y,8.583),Vector3(.037,.037,.025),Color("#9c9372"))
		box(Vector3(1.493*side,2.56,8.577),Vector3(.027,.432,.008),Color("#b0986f"))
	box(Vector3(0,2.516,8.578),Vector3(2.76,.007,.008),Color("#a19975"))
	label_sign(Vector3(0,2.661,8.581),"换气层 · 值守通道",Color("#e1d5b5"),.00585)
	label_sign(Vector3(0,2.431,8.581),"试风带垂下时通过｜阵风中按 Alt 扶稳",Color("#c6c5ae"),.00384)
	for x in [-3.92,-2.92]:
		box(Vector3(x,.69,-2.78),Vector3(.052,1.38,.062),Color("#52594a"))
	box(Vector3(-3.42,1.32,-2.76),Vector3(1.63,.40,.10),Color("#4d4b39"))
	box(Vector3(-3.42,1.324,-2.695),Vector3(1.54,.30,.032),Color("#343629"))
	story_plate=label_sign(Vector3(-3.42,1.326,-2.671),"停机记录：\n全班只有一名值班员。",Color("#c5b79b"),.0033)
	box(Vector3(-1.30,1.92,-2.89),Vector3(1.27,.199,.041),Color("#313c32"))
	label_sign(Vector3(-1.30,1.92,-2.859),"落水找浅色梯档",Color("#dbc396"),.0038)
	for support in [-1.82,-.78]: box(Vector3(support,.92,-2.91),Vector3(.044,1.84,.05),Color("#4d5448"))
	label_sign(Vector3(0,2.92,-21.802),"人员清退口",Color("#b6cfab"),.007)
	box(Vector3(-2.98,1.33,-22.05),Vector3(3.18,2.66,.24),METAL,true)
	box(Vector3(2.98,1.33,-22.05),Vector3(3.18,2.66,.24),METAL,true)
	box(Vector3(0,3.59,-22.05),Vector3(2.78,2.05,.47),METAL,true)
	door=box(Vector3(0,1.37,-22.05),Vector3(2.75,2.71,.19),Color("#657066"),true)
	for y in [-.84,-.43,0,.43,.84]:
		box(door.position+Vector3(0,y,.11),Vector3(2.70,.048,.035),Color("#464f47")).reparent(door,true)
	light(Vector3(0,2.4,-23.4),Color("#9dbeb1"),.64,4.6)
	# Portal frames set the walking scale. All feet sit outside the usable deck.
	for z in [7.71,.12,-5.30,-12.90,-20.74]:
		for side in [-1.,1.]:
			var x:float=side*3.95
			var toe:=Vector3(x,.0,z)
			box(toe+Vector3(0,1.99,0),Vector3(.249,4.24,.42),METAL,true)
			# The post foot, painted collars and braces use the dressing batches.
			for t in 5:
				var cut:=Vector3(side*(2.20+t*.297),.017,z+(.13 if z in [7.71,-5.30] else -.13))
				box(cut,Vector3(.132,.018,.255),LINE).rotation.y=side*.42
	for z in [3.9,-9.1]:
		var side:=1. if z>0 else -1.
		var at:=Vector3(4.88*side,-.16,z)
		light(at+Vector3(-side,0,0),Color("#81b6bd"),1.32,6.4)
	build_counter()

func build_counter() -> void:
	var base := Vector3(0,2.42,-24.105)
	for bolt in [-.58,.58]: box(Vector3(bolt,2.42,-24.37),Vector3(.095,.14,.42),Color("#4b5649"))
	box(base,Vector3(1.68,.37,.14),Color("#394837"))
	box(base+Vector3(0,0,.083),Vector3(1.60,.29,.035),Color("#242a26"))
	for x in [-.74,.74]:
		box(base+Vector3(x,0,.109),Vector3(.031,.031,.017),Color("#9b9674"))
	label_sign(base+Vector3(-.25,0,.115),"本班清退人数",Color("#c3c1a0"),.0046)
	counter=Node3D.new()
	counter.position=base+Vector3(.46,0,.133)
	add_child(counter)
	box(counter.position,Vector3(.37,.266,.031),Color("#4d5645")).reparent(counter,true)
	for i in 2:
		var facing:=1.0 if i==0 else -1.0
		var number:=label_sign(counter.position+Vector3(0,0,.025*facing),"01" if i==0 else "02",Color("#ddd3af"),.0069)
		number.rotation.x=0.0 if i==0 else PI
		number.reparent(counter,true)
		count_faces.push_back(number)

func material(color:Color,unlit:bool) -> StandardMaterial3D:
	var key := color.to_html()+str(unlit)
	if library.has(key): return library[key].duplicate()
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.92
	if unlit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	library[key]=mat
	return mat.duplicate()

func box(at:Vector3, dimensions:Vector3, color:Color, solid:=false, unlit:=false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size=dimensions
	part.mesh=mesh
	part.material_override=material(color,unlit)
	part.position=at
	add_child(part)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bound := BoxShape3D.new()
		bound.size=dimensions
		shape.shape=bound
		body.add_child(shape)
		part.add_child(body)
	return part

func label_sign(at:Vector3, words:String, color:Color, scale_px:float) -> Label3D:
	var t := Label3D.new()
	t.position=at
	t.text=words
	t.modulate=color
	t.double_sided=false
	t.font_size=36
	t.pixel_size=scale_px
	t.outline_size=6
	add_child(t)
	local_words.put(t,words)
	return t

func light(at:Vector3, color:Color, power:float, reach:float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position=at
	l.light_color=color
	l.light_energy=power
	l.omni_range=reach
	add_child(l)
	return l

func sector(i:int) -> void:
	var z := 3.9 if i==0 else -9.1
	var x := -5.9 if i==0 else 5.9
	# Local static structure and 2 moving meshes per vane; no particle volume or dynamic shadows.
	box(Vector3(x,1.42,z),Vector3(.45,4.29,4.34),Color("#37423c" if i==0 else "#293538"))
	box(Vector3(-x,.05,z),Vector3(.28,2.0,7.0),Color("#334041"))
	var fan := Node3D.new()
	fan.position=Vector3(x-signf(x)*.28,1.32,z)
	add_child(fan)
	var rotor:=MeshInstance3D.new()
	rotor.mesh=impellers.blades(-signf(x))
	var enamel:=material(Color("#b5783f"),false)
	enamel.roughness=.47
	enamel.metallic=.32
	enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
	rotor.material_override=enamel
	fan.add_child(rotor)
	# The red telltale lives behind a slotted guard, in front of the intake.
	var facing:float=-signf(x)
	var p:=fan.position+Vector3(facing*.49,2.02,0)
	box(p,Vector3(.20,.32,1.06),METAL)
	box(p+Vector3(facing*.108,0,0),Vector3(.06,.148,.91),Color("#e89f5e"),false,true)
	for k in 7:
		box(p+Vector3(facing*.15,0,(k-3)*.14),Vector3(.025,.23,.022),METAL)
	fan_lamps.append(light(p+Vector3(facing*.92,-.32,.42),Color("#ffa24f"),.95,5.6))
	# Round intake vent outside the moving blades.
	for rad in [.78,1.28]:
		var guard:=TorusMesh.new()
		guard.rings=40
		guard.ring_segments=6
		guard.inner_radius=rad-.019
		guard.outer_radius=rad+.019
		var ring:=MeshInstance3D.new()
		ring.mesh=guard
		ring.rotation.z=PI*.5
		ring.position=fan.position+Vector3(facing*.22,0,0)
		ring.material_override=material(Color("#506361"),false)
		add_child(ring)
	blades.push_back(fan)
	for j in range(-3,4):
		box(Vector3(fan.position.x-signf(x)*.14,1.32+j*.49,z),Vector3(.055,.075,3.45),Color("#455550"))
	var pole := 1.96 if i==0 else -1.96
	var inlet := 6.46 if i==0 else -6.22
	box(Vector3(pole*.89,-.145,inlet),Vector3(.52,.218,.41),METAL)
	box(Vector3(pole,.77,inlet),Vector3(.11,1.52,.11),Color("#52625d"))
	var flag := Node3D.new()
	flag.position=Vector3(pole,1.45,inlet+.096)
	add_child(flag)
	box(flag.position+Vector3(0,-.23,0),Vector3(.15,.48,.026),Color("#d6b478"),false,true).reparent(flag,true)
	box(flag.position+Vector3(0,-.37,.018),Vector3(.15,.09,.012),Color("#493d2d"),false,true).reparent(flag,true)
	strips.push_back(flag)
	var hint := box(Vector3(pole,1.63,inlet+.078),Vector3(.14,.069,.06),Color("#668e81"),false,true)
	marks.push_back(hint.material_override)
	var gauge := Node3D.new()
	gauge.position=Vector3(pole,1.82,inlet)
	add_child(gauge)
	box(gauge.position+Vector3(0,.12,.027),Vector3(.027,.23,.025),Color("#e2cda3"),false,true).reparent(gauge,true)
	needle.push_back(gauge)

func valve(i:int) -> void:
	var at:Vector3=VENTS[i]
	box(at+Vector3(0,.60,0),Vector3(.79,1.19,.55),Color("#42534f"),true)
	var marker := box(at+Vector3(.337,1.255,.333),Vector3(.096,.066,.070),LINE,false,true)
	state_lamps.push_back(marker.material_override)
	var wheel := Node3D.new()
	wheel.position=at+Vector3(0,1.12,.35)
	add_child(wheel)
	Fittings.wheel(wheel)
	for side in [-1.,1.]:
		box(at+Vector3(.311*side,1.47,.055),Vector3(.04,.60,.04),METAL)
	box(at+Vector3(0,1.722,.09),Vector3(1.39,.34,.084),Color("#28372f"))
	box(at+Vector3(0,1.928,.14),Vector3(1.45,.075,.42),METAL)
	box(at+Vector3(0,1.876,.262),Vector3(.88,.035,.062),Color("#ffd392"),false,true)
	var work:=light(at+Vector3(0,1.75,.69),Color("#ffd09b"),1.65,2.72)
	work.omni_attenuation=.76
	wheels.push_back(wheel)
	if i==0:
		valve_titles.push_back(label_sign(at+Vector3(0,1.722,.146),"01  换向手轮",Color("#d2c8a7"),.00445))
	else:
		box(at+Vector3(0,.792,.297),Vector3(.64,.085,.037),Color("#b88842"))
		valve_titles.push_back(label_sign(at+Vector3(0,1.722,.146),"02 停机手轮",Color("#d2c8a7"),.00445))
