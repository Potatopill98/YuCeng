extends RefCounted

var car
var sedan=preload("res://garage/sedan.gd").new()
var motor
var cart
var tracks=[]
var sprays=[]
var lamps=[]
var lenses=[]
var haze=ShaderMaterial.new()
var last_horn=-10.
var last_bell=-1
var last_step=-1
var last_time=-1.
var crash=false
var engine_pitch=.92
var reduced_lighting := false
var lamp_quality_applied := false

func build(g, with_sound: bool=true):
	car=g.root3(g,Vector3.ZERO)
	sedan.build(g,car)
	var spray_mesh := SphereMesh.new()
	spray_mesh.radial_segments=8
	spray_mesh.rings=3
	var spray_material: Material = g.material("abc5be",-1,.34)
	for s in [-1,1]:
		var lamp=SpotLight3D.new()
		car.add_child(lamp)
		lamp.position=Vector3(.67*s,.76,0)
		lamp.rotation=Vector3(-.084,-.025*s,0.)
		lamp.spot_angle=19.
		lamp.spot_angle_attenuation=1.8
		lamp.spot_range=21.
		lamp.spot_attenuation=.75
		lamp.light_color=Color("fff0c6")
		lamp.light_energy=12.
		if s==1: g.shadow_lamps.append(lamp)
		lamps.append(lamp)
		var lens=g.box(car,Vector3(.67*s,.76,-.048),Vector3(.26,.094,.032),"fff5d2",-1,false,6.)
		lens.material_override=lens.material_override.duplicate()
		lenses.append(lens)
		var brake=g.light(car,Vector3(s*.7,.63,4.42),"fc451f",.32,2.22)
		brake.light_specular=.19
		for i in 10:
			var spray := MeshInstance3D.new()
			spray.mesh=spray_mesh
			spray.material_override=spray_material
			spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.add_child(spray)
			spray.scale=Vector3(.017,.038,.017)
			sprays.append([spray,s,i])
	var mist=MeshInstance3D.new()
	mist.name="HeadlightHaze"
	car.add_child(mist)
	mist.position=Vector3(0,.76,-7)
	mist.mesh=BoxMesh.new()
	mist.mesh.size=Vector3(5.6,2.56,14.)
	haze.shader=preload("res://garage/haze.gdshader")
	mist.material_override=haze
	mist.cast_shadow=0
	cart=g.root3(g,Vector3(-2,0,15))
	for x in [-.36,.36]:
		for z in [-.25,.25]:
			var p=Vector3(x,.106,z)
			g.beam(cart,p-Vector3.RIGHT*.041,p+Vector3.RIGHT*.041,.096,g.BLACK)
			g.beam(cart,p,p+Vector3.UP*.79,.019,g.STEEL)
		g.beam(cart,Vector3(x,.9,-.25),Vector3(x,.9,.25),.025,g.STEEL)
	for y in [.22,.67]: g.box(cart,Vector3(0,y,0),Vector3(.86,.078,.62),"3f7878")
	g.box(cart,Vector3(.1,.44,0),Vector3(.47,.35,.41),g.GOLD)
	g.beam(cart,Vector3(-.2,.71,0),Vector3(.14,1.61,.16),.018,"9e805d",0)
	g.box(cart,Vector3(-.2,.74,0),Vector3(.26,.12,.28),"7a8474")
	g.label(cart,Vector3(0,.43,.214),"保洁",.0014,g.BLACK,true,false)
	for i in 12:
		var foot=g.root3(g,Vector3((.097 if i%2 else -.097)+maxf(0,i-6)*.18,.008,24.5-i*.5),-.28 if i>6 else 0.)
		g.oval(foot,Vector3(0,0,-.065),Vector3(.123,.008,.173),"172422",4)
		g.oval(foot,Vector3(0,0,.069),Vector3(.094,.008,.084),"172422",4)
		foot.visible=false
		tracks.append(foot)
	if with_sound: start_audio(g)

func start_audio(g):
	motor=g.sound("garage_engine",Vector3.ZERO,-12.,true)
	motor.unit_size=5.
	g.sound("air",null,-21.,true)
	g.sound("drip",Vector3(19,1,7),-10.,true)
	g.sound("ballast",Vector3(-14,2,-6),-20.,true)

func freeze_geometry(g) -> Dictionary:
	haze.resource_local_to_scene=true
	sedan.mat.resource_local_to_scene=true
	sedan.contact.resource_local_to_scene=true
	var contact_node: MeshInstance3D
	for part in sedan.shell.get_children():
		if part.material_override==sedan.contact:
			contact_node=part
			break
	assert(is_instance_valid(contact_node))
	for lens in lenses: lens.material_override.resource_local_to_scene=true
	var jets := []
	for row in sprays: jets.append([g.get_path_to(row[0]),row[1],row[2]])
	return {"car":g.get_path_to(car),"cart":g.get_path_to(cart),"fog":g.get_path_to(car.get_node("HeadlightHaze")),
		"shell":g.get_path_to(sedan.shell),"wheels":g.garage_paths(sedan.wheels),
		"lenses":g.garage_paths(lenses),"contact":g.get_path_to(contact_node),"tracks":g.garage_paths(tracks),"lamps":g.garage_paths(lamps),"jets":jets}

func rebind_geometry(g,d: Dictionary):
	car=g.get_node(d.car)
	cart=g.get_node(d.cart)
	haze=g.get_node(d.fog).material_override
	sedan.shell=g.get_node(d.shell)
	sedan.mat=sedan.shell.material_override
	sedan.mat.set_shader_parameter("grain",g.grain)
	sedan.contact=g.get_node(d.contact).material_override
	lenses=g.garage_nodes(d.lenses)
	sedan.wheels=g.garage_nodes(d.wheels)
	tracks=g.garage_nodes(d.tracks)
	lamps=g.garage_nodes(d.lamps)
	for row in d.jets: sprays.append([g.get_node(row[0]),row[1],row[2]])


func animate(g,r,dt,here):
	var t=r.traffic
	var now=r.time_passed
	if now<last_time:
		crash=false
		last_bell=-1
		last_step=-1
		last_horn=-10.
	last_time=now
	var elapsed=now-t.footprints if t.footprints>=0 else -1.
	if now>=t.OPEN_AT and elapsed<1.6 and int(now*1.27)>last_bell and not t.checkpoint:
		last_bell=int(now*1.27)
		g.sound("garage_bell",Vector3(0,2,24),-15.)
	var visible_steps=clampi(int((elapsed-1.65)*3.3)+1,0,12)
	for i in tracks.size(): tracks[i].visible=i<visible_steps
	if visible_steps>last_step and visible_steps>0 and elapsed<5.5:
		g.sound("step1",tracks[visible_steps-1].position,-13.).pitch_scale=.67
	last_step=visible_steps
	var age=now-t.cart_at if t.cart_at>=0 else -1.
	var travel=clampf(age/1.08,0.,1.)
	cart.position=Vector3(-2,0,15).lerp(Vector3(5.6,0,17.47),1.-pow(1.-travel,1.46))
	cart.rotation.y=-travel*1.8
	cart.rotation.z=.27*travel+.18*sin(travel*PI*3.)
	if not crash and age>=0. and age<1.6:
		crash=true
		g.sound("garage_cart",cart.position,-3.)
	if t.horn_at>last_horn and now-t.horn_at<.6:
		g.sound("garage_horn",t.position+Vector3.UP,-4.)
		last_horn=t.horn_at
	car.visible=t.phase!=t.CLEAR and t.speed>0.
	var jump=car.position.distance_to(t.position)>2.
	car.position=t.position if jump else car.position.lerp(t.position,1.-exp(-dt*34.))
	car.rotation.y=t.heading if jump else lerp_angle(car.rotation.y,t.heading,1.-exp(-dt*19.))
	motor.position=car.position+Vector3.UP*.4
	engine_pitch=move_toward(engine_pitch,.76+t.speed*.046,dt*.79)
	motor.pitch_scale=engine_pitch
	motor.volume_db=move_toward(motor.volume_db,-7. if car.visible else -65.,dt*85.)
	if not car.visible: return
	sedan.update(car,here,now)
	for lens in lenses:
		var facing=-car.to_local(here).z
		lens.visible=facing>-.04
		lens.material_override.emission_energy_multiplier=6.*smoothstep(-.04,.55,facing)
	if not lamp_quality_applied or reduced_lighting != g.lighting.reduced:
		reduced_lighting=g.lighting.reduced
		lamp_quality_applied=true
		haze.set_shader_parameter("intensity",.62 if reduced_lighting else 1.78)
		for lamp in lamps: lamp.light_energy=7. if reduced_lighting else 13.
	for item in sprays:
		var f=fmod(now*3.65+item[2]*.37,1.)
		item[0].position=Vector3(item[1]*(.73+.27*f),.175*sin(f*PI),.2+f*1.67)
