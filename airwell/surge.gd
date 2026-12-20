extends Node3D
## Presentation follows accepted world state. No timers or collisions here award the bypass.
const Rules:=preload("res://airwell/floodworks_more_rules.gd")
const OXIDE:=Color("#86432d")
const IRON:=Color("#33403e")
const BRASS:=Color("#cea049")
const CLEAR:=Color("#83ffbd")
const HOT:=Color("#ff882f")
const HEADER:=Vector3(Rules.C3_X,Rules.C3_Y+2.53,Rules.VENT_Z)
const PLATE:=Vector3(11.84,Rules.B2_Y,Rules.B2_ALCOVE.y)
var pilot:MeshInstance3D
var strip:MeshInstance3D
var beacon:OmniLight3D
var relief:OmniLight3D
var steam:GPUParticles3D
var leaks:Array[GPUParticles3D]=[]
var cues:Array[AudioStreamPlayer3D]=[]
var opened:=false
var knocked:=false
var warned:=false
var lifting:=false
var paused:=false
var halo:GradientTexture2D

func build(w) -> void:
	halo=GradientTexture2D.new()
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(.5,0)
	halo.gradient=Gradient.new()
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	# Yellow tread, diagonal black edges and a pilot facing the approach.
	w.skin(PLATE+Vector3.UP*.018,Vector3(1.22,.022,3.30),BRASS)
	for side in [-1.,1.]:
		for i in 15:
			w.skin(PLATE+Vector3(.494*side,.032,i*.213-1.49),Vector3(.208,.008,.106),IRON,false,Basis(Vector3.UP,.52*side))
	for i in 11:
		w.skin(PLATE+Vector3(0,.032,i*.28-1.40),Vector3(.61,.006,.042),OXIDE)
	var panel:=PLATE+Vector3(.38,1.18,-1.96)
	w.skin(panel,Vector3(.51,.32,.18),IRON)
	w.skin(panel+Vector3(0,-.66,0),Vector3(.092,1.13,.086),OXIDE)
	pilot=w.moving_box(panel+Vector3.BACK*.096,Vector3(.37,.135,.028),HOT,self,true)
	relief=w.lamp(panel+Vector3.BACK*.35,HOT,2.65)
	# Feed pipe, expansion joints, isolators and four downward nozzles.
	w.plant.line(HEADER-Vector3.RIGHT*2.25,HEADER+Vector3.RIGHT*2.25,.275,OXIDE)
	for sign_value in [-1.,1.]:
		var collar:Vector3=HEADER+Vector3.RIGHT*1.21*sign_value
		w.plant.line(collar-Vector3.UP*2.72,collar,.103,IRON)
		w.plant.line(collar-Vector3.UP*2.67,HEADER+Vector3.DOWN*2.67,.104,IRON)
		for d in [-.046,.046]:
			w.plant.fitting(collar+Vector3.RIGHT*d,Vector3.RIGHT,.44,.054,BRASS)
		for i in 8:
			var a:=TAU*i/8.
			w.plant.fitting(collar+Vector3(0,sin(a),cos(a))*.181,Vector3.RIGHT,.046,.188,IRON)
		w.skin(collar+Vector3.UP*.29,Vector3(.054,.57,.113),IRON)
		for k in [.23,.67]:
			var tap:Vector3=HEADER+Vector3.RIGHT*k*sign_value
			w.plant.fitting(tap+Vector3.DOWN*.193,Vector3.UP,.13,.23,IRON)
			w.plant.fitting(tap+Vector3.DOWN*.291,Vector3.UP,.197,.067,BRASS)
	w.plaque(HEADER+Vector3.UP*.39,0,"高压排汽   /   蹲下通过","STEAM   /   CROUCH",2.68,.0045)
	strip=w.moving_box(HEADER+Vector3.BACK*.142,Vector3(1.68,.063,.036),HOT,self,true)
	beacon=w.lamp(HEADER+Vector3(0,-.64,.61),HOT,4.6)
	steam=_mist(HEADER+Vector3.DOWN*.30,false)
	var law:=Rules.new()
	for i in 12:
		var at:=law.ladder_top(i)
		var side:=law.ladder_normal(i).cross(Vector3.UP)
		_drain(w,Vector3(at.x,-2.28,at.z)+side*.46)
	# The submerged feed intake marks the beginning of each fast current.
	for feed:Vector3 in Rules.FEEDS:
		var at:=feed+Vector3.DOWN*3.85
		w.plant.fitting(at,Vector3.UP,1.23,.26,OXIDE)
		w.plant.fitting(at+Vector3.UP*.153,Vector3.UP,1.21,.93,BRASS,1)
		for j in range(-5,6):
			w.skin(at+Vector3(j*.09,.147,0),Vector3(.043,.043,sqrt(.29-j*j*.0081)*2.),IRON)
		leaks.append(_mist(at+Vector3.UP*.18,true))
	if DisplayServer.get_name()!="headless":
		_source(Vector3(9.,2.92,-43.6),"pipe_answer",.70,16.)
		_source(panel,"rotor_latch",.84,13.)
		_source(HEADER,"pipe_answer",1.26,15.)
		_source(HEADER,"duct_vent",1.22,15.)

func _drain(w,at:Vector3):
	w.plant.line(at+Vector3.DOWN*1.67,at+Vector3.UP*1.41,.124,OXIDE)
	for y in [-.85,-.31,.31,.94]:
		w.plant.fitting(at+Vector3.UP*y,Vector3.UP,.228,.096,BRASS)
	w.plant.fitting(at,Vector3.UP,.195,.54,IRON)
	for i in 6:
		var a:=i*TAU/6.
		w.plant.fitting(at+Vector3(cos(a),0,sin(a))*.126,Vector3.UP,.014,.572,BRASS)
	for y in [-.139,0.,.139]:
		w.skin(at+Vector3.UP*y,Vector3(.188,.067,.188),CLEAR,true)
	w.lamp(at+Vector3.UP*.56,Color("#71d5bb"),2.39).light_energy=.83
	leaks.append(_mist(at+Vector3.UP*.43,true))

func _mist(at:Vector3,water:bool)->GPUParticles3D:
	var p:=GPUParticles3D.new()
	p.emitting=false
	p.position=at
	p.amount=22 if water else 132
	p.lifetime=.96 if water else .43
	p.visibility_aabb=AABB(Vector3(-2,-2,-2),Vector3(4,6,4))
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process:=ParticleProcessMaterial.new()
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents=Vector3(.079 if water else .82,.044,.055)
	process.direction=Vector3.UP if water else Vector3(0,-1,.63)
	process.spread=12. if water else 22.
	process.gravity=Vector3(.16,.48,0) if water else Vector3(.08,3.85,2.4)
	process.initial_velocity_min=.65 if water else 2.6
	process.initial_velocity_max=1.23 if water else 4.1
	process.scale_min=.015 if water else .35
	process.scale_max=.059 if water else .95
	var ramp:=GradientTexture1D.new()
	ramp.gradient=Gradient.new()
	ramp.gradient.offsets=PackedFloat32Array([0.,.18,1.])
	ramp.gradient.colors=PackedColorArray([Color.TRANSPARENT,Color(1,1,1,.88 if water else .29),Color(1,1,1,0)])
	process.color_ramp=ramp
	p.process_material=process
	var quad:=QuadMesh.new()
	var foam:=StandardMaterial3D.new()
	foam.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	foam.billboard_keep_scale=true
	foam.vertex_color_use_as_albedo=true
	foam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.albedo_texture=halo
	foam.albedo_color=Color("#a6efec") if water else Color("#d9d7c7")
	quad.material=foam
	p.draw_pass_1=quad
	add_child(p)
	return p

func _source(at:Vector3,clip:String,pitch:float,reach:float):
	var out:=AudioStreamPlayer3D.new()
	out.position=at
	out.stream=load("res://airwell/audio/"+clip+".tres")
	out.unit_size=3.7
	out.max_distance=reach
	out.pitch_scale=pitch
	add_child(out)
	cues.append(out)

func pause_audio(on:bool):
	paused=on
	for cue in cues:cue.stream_paused=on
	for p in leaks:p.speed_scale=0. if on else 1.
	steam.speed_scale=0. if on else 1.

func _play(index:int,db:float):
	if paused or cues.is_empty():return
	cues[index].volume_db=db
	cues[index].play()

func follow(w,state,who:Vector3,eye:Vector3,quiet:bool,cotton:bool):
	var soft:=quiet or cotton
	var phase:float=state.vent_phase()
	var jet:float=state.discharge()
	var warning:=phase<1.35
	var near_jet:=eye.distance_squared_to(HEADER)<225.
	beacon.light_energy=(1.25 if soft else 2.13+.69*sin(phase*5.)) if phase<3.64 else .11
	strip.material_override=w.rubber(HOT if phase<3.64 else CLEAR,true)
	steam.emitting=jet>.02 and near_jet
	for p in leaks:p.emitting=eye.y<.1 and eye.distance_squared_to(p.position)<49.
	relief.light_color=CLEAR if state.bypass else HOT
	pilot.material_override=w.rubber(relief.light_color,true)
	if not knocked and who.z< -37. and who.z> -43. and who.y>2.:
		knocked=true
		if not cotton:_play(0,-19. if quiet else -11.)
	if state.bypass and not opened and eye.distance_to(PLATE)<12.:_play(1,-16.)
	opened=state.bypass
	if near_jet and warning and not warned:_play(2,-22. if soft else -13.)
	warned=warning
	if near_jet and jet>.01 and not lifting:_play(3,-17.)
	lifting=jet>.01
	if not cues.is_empty() and cues[3].playing:
		cues[3].volume_db=lerpf(-48.,-18. if soft else -10.,jet)
		if not lifting:cues[3].stop()
