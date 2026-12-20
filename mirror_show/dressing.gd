extends RefCounted
var h
var time=-1.
var base_eye
var base_fov
var base_pose
func paint(name_,col,metal=0.,emit=0.):
	var mt=StandardMaterial3D.new()
	if name_ in ["steel","green","paint","ceramic"]:
		mt.albedo_texture=preload("res://runout/breach/assets/textures/rusty_metal_02/rough.jpg")
		mt.uv1_triplanar=true
		mt.uv1_scale=Vector3.ONE*.55
		mt.uv1_world_triplanar=true
	mt.albedo_color=Color(col)
	mt.metallic=metal
	mt.roughness=.48
	if emit>0.:
		mt.emission_enabled=true
		mt.emission=Color(col)
		mt.emission_energy_multiplier=emit
	h.batches[name_]={"material":mt,"poses":[]}
func locker(t,num):
	h.put(t,"shade",Vector3(0,1.14,0),Vector3(.593,2.25,.56))
	h.put(t,"steel" if num%3 else "green",Vector3(0,1.146,.29),Vector3(.575,2.15,.042))
	for y in [.22,1.86]:
		for j in 5:
			h.put(t,"shade",Vector3(0,y+j*.046,.317),Vector3(.354,.016,.016))
			h.put(t,"steel",Vector3(0,y+.012+j*.046,.323),Vector3(.35,.012,.019))
	h.put(t,"shade",Vector3(-.196,1.11,.33),Vector3(.087,.223,.038))
	h.put(t,"14272a",Vector3(-.206,1.13,.362),Vector3(.024,.175,.048))
	h.put(t,"old",Vector3(0,1.631,.322),Vector3(.21,.095,.013))
	h.letter(t,Vector3(0,1.63,.336),str(num),.064,"f2ebcd")
func build(g):
	h=g.hall
	g.sound.tune.stop()
	h.env.ambient_light_energy=.23
	h.env.fog_density=.009
	h.env.fog_light_color=Color("738c81")
	h.batches.carpet.poses.clear()
	h.batches.canopy.poses.clear()
	var I=Transform3D.IDENTITY
	paint("paint","a1a99f")
	paint("green","476967",.34)
	paint("steel","557b77",.37)
	paint("shade","132222",.35)
	paint("old","684632",.14)
	paint("ceramic","727975",.16)
	paint("tube","e8ffee",0.,2.7)
	paint("glassedge","b2b8af",.68)
	h.put(I,"shade",Vector3(0,-.05,-3.),Vector3(6,.075,9.))
	h.put(I,"paint",Vector3(0,3.164,-3.),Vector3(6,.09,9.))
	for i in range(-5,5):
		for j in range(-13,3):h.put(I,"ceramic",Vector3(.6*i+.3,-.025,j*.6+.3),Vector3(.593,.05,.593))
	for wall in [[Vector3(0,0,-6.96),.0],[Vector3(0,0,1.19),PI],[Vector3(-2.86,0,-3.),PI/2.],[Vector3(2.86,0,-3.),-PI/2.]]:
		var t=Transform3D(Basis(Vector3.UP,wall[1]),wall[0])
		h.put(t,"paint",Vector3(0,2.09,-.1),Vector3(8.42,2.02,.18))
		h.put(t,"green",Vector3(0,.62,-.1),Vector3(8.42,1.23,.19))
		h.put(t,"shade",Vector3(0,1.26,-.007),Vector3(8.42,.062,.047))
		h.put(t,"shade",Vector3(0,.08,.026),Vector3(8.42,.139,.074))
		h.put(t,"shade",Vector3(0,2.833,.052),Vector3(8.42,.051,.072))
		if absf(wall[1])>1. and absf(wall[1])<2.:
			for i in 11:locker(t*Transform3D(Basis.IDENTITY,Vector3((i-5)*.6,0,.328)),(10 if wall[1]>0. else 21)+i)
	for side in [-1.,1.]:
		locker(Transform3D(Basis.IDENTITY,Vector3(side*1.92,0,-6.6)),38 if side>0. else 39)
		for j in 4:h.put(I,"old",Vector3(side*1.56+.115*(j-1.5),.45,-2.95),Vector3(.107,.066,3.37))
		for j in [-1.,1.]:
			h.put(I,"shade",Vector3(side*1.56,.21,-2.95+j*1.31),Vector3(.33,.43,.065))
	for z in [-5.64,-2.3,.27]:
		h.put(I,"shade",Vector3(0,3.032,z),Vector3(2.07,.152,.397))
		for j in [-1.,1.]:h.put(I,"tube",Vector3(0,2.938,z+j*.096),Vector3(1.91,.048,.062))
		var light=OmniLight3D.new()
		h.add_child(light)
		light.position=Vector3(0,2.74,z)
		light.omni_range=5.3
		light.light_energy=1.9
		light.light_color=Color("bde9de")
		h.lamps.append(light)
	var mount=Node3D.new()
	h.add_child(mount)
	mount.position=Vector3(0,0,-6.88)
	var pane=h.silver.add_pane(mount,h.grain,true)
	h.silver.slots[0][0].size=Vector2i(864,768) if g.low else Vector2i(1620,1440)
	pane.mat.set_shader_parameter("distortion",.00026)
	for s in [-1.,1.]:
		h.put(I,"glassedge",Vector3(s*1.55,1.5,-6.86),Vector3(.059,2.78,.104))
		h.put(I,"glassedge",Vector3(0,1.495+1.365*s,-6.86),Vector3(3.15,.055,.103))
	h.put(I,"shade",Vector3(0,.68,-6.83),Vector3(3.065,1.36,.088))
	h.put(I,"glassedge",Vector3(0,1.351,-6.81),Vector3(3.12,.075,.17))
	h.put(I,"shade",Vector3(0,2.735,-6.83),Vector3(3.065,.24,.088))
	h.letter(I,Vector3(0,2.729,-6.77),"员 工 更 衣 室      /      0 2",.116,"d5e1c4")
	h.gate=Vector3(0,1.58,-6.88)
	h.solid(Vector3(0,1.6,-6.95),Vector3(6,3.2,.26),0.)
	h.solid(Vector3(0,1.6,1.18),Vector3(6,3.2,.21),0.)
	for s in [-1.,1.]:
		h.solid(Vector3(s*2.55,1.48,-3.),Vector3(.71,3.,8.6),0.)
		h.solid(Vector3(s*1.56,.215,-2.95),Vector3(.51,.474,3.39),0.)
		h.solid(Vector3(s*1.9,1.1,-6.6),Vector3(.61,2.3,.63),0.)

func start(g):
	time=0.
	base_eye=g.eye.global_transform
	base_fov=g.eye.fov
	base_pose=g.reflection.transform
	g.actor.cancel_intent()
	g.focus=null
	g.hop=false
	g.rig.kit.hide_kit()
	g.rig.figure.hide()
	g.rig.beam.hide()
	g.vision.end_body_tracking()
	g.sound.cue("tap")

func straighten_collar(worker,g,dt):
	# The gloved hand continues smoothing the collar after the first pass.
	# Keep the two rigs on the same pose across the change of face.
	var reach=smoothstep(.44,1.24,time)*(1.-smoothstep(2.46,3.21,time))
	var lift=sin(smoothstep(.86,2.56,time)*TAU*1.44)
	worker.held_lit=false
	worker.animate(dt,g.rig,false,false,-.38*reach)
	worker.turn("ArmL",-.79*reach,-.63*reach,.103-.29*reach)
	worker.turn("ElbowL",-.23-reach*(1.76+.19*lift))
	worker.turn("WristL",.08+.41*reach,-.46*reach,.19*lift*reach)

func update(g,dt):
	if time<0.:return
	var before=time
	time+=dt
	var t=smoothstep(0.,1.54,time)
	var end=Transform3D(Basis(Vector3.UP,0.),Vector3(0,1.623,-6.23))
	g.eye.global_transform=base_eye.interpolate_with(end,t)
	if time<1.73:
		g.reflection.transform=base_pose.interpolate_with(Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,-6.23)),t)
		straighten_collar(g.reflection,g,dt)
	if before<1.73 and time>=1.73:
		g.sound.whisper()
		g.reflection.hide()
		g.layers(g.double,4)
		g.double.rotation=Vector3(0,PI,0)
		g.double.inclination=g.reflection.inclination
		g.double.movement=0.
		g.double.running=0.
		g.double.last_pos=Vector3(0,0,-6.23)
		g.double.show()
	if time>=1.73:
		var x=smoothstep(1.76,5.,time)
		g.eye.fov=lerpf(base_fov,49. if g.desk.comfort else 29.,x)
		g.double.position=Vector3(0,0,-6.23-.163*x)
		g.double.head_tilt=-.145*x
		g.face.reveal(.01+.99*smoothstep(1.78,2.96,time),-.21+1.47*smoothstep(2.84,5.2,time))
		straighten_collar(g.double,g,dt)
	for lamp in h.lamps:
		lamp.light_energy=.08 if time>1.64 and time<1.81 and not g.desk.comfort and not g.desk.cotton else 1.72
	if time>5.75:
		g.eye.fov=base_fov
		g.complete()
