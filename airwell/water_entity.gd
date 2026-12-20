extends Node3D
## Local presentation only. The same solver and net snapshot supply every
## position. The two skins share reach, breathing, wake and attack timings.
const Rules := preload("res://airwell/floodworks_rules.gd")
const Sound := preload("res://airwell/sluice_mix.gd")
var mix:=Sound.new()
var root:=Node3D.new()
var face:Node3D
var skull:=Node3D.new()
var jaw:=Node3D.new()
var tail:=Node3D.new()
var arms:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var wakes:Array[MeshInstance3D]=[]
var cotton:=false
var quiet:=false
var orb:=SphereMesh.new()
var batches:Dictionary={}
var reveal:=0.0
var down_age:=0.0

static func uses_cotton() -> bool:
	var args:=OS.get_cmdline_user_args()
	if "--original" in args:return false
	if "--cotton" in args:return true
	var prefs:=ConfigFile.new()
	return prefs.load("user://cotton.cfg")==OK and prefs.get_value("appearance","cotton",false)==true

func _ready() -> void:
	name="IntakeSwimmer"
	cotton=uses_cotton()
	mix.cotton=cotton
	add_child(mix)
	quiet=mix.soft
	root.hide()
	add_child(root)
	orb.radial_segments=16
	orb.rings=9
	_build()
	_flush()

func pause_audio(on:bool) -> void:
	mix.pause_audio(on)

# Bake all fixed details of each articulated piece into a single draw.
func _piece(parent:Node3D,at:Vector3,diameter:Vector3,tint:Color,angle:=Vector3.ZERO) -> void:
	if not batches.has(parent):batches[parent]=[]
	batches[parent].append([Transform3D(Basis.from_euler(angle).scaled_local(diameter),at),tint])

func _flush() -> void:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.27 if not cotton else .67
	m.metallic_specular=.72
	m.emission_enabled=true
	m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission=Color.WHITE
	m.emission_energy_multiplier=.62 if cotton else .43
	var cuticle:=ShaderMaterial.new()
	cuticle.shader=preload("res://airwell/membrane.gdshader")
	cuticle.set_shader_parameter("limb",true)
	for parent in batches:
		var parts:Array=batches[parent]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=orb
		mm.instance_count=parts.size()
		for i in parts.size():
			mm.set_instance_transform(i,parts[i][0])
			mm.set_instance_color(i,parts[i][1])
		var mesh:=MultiMeshInstance3D.new()
		mesh.multimesh=mm
		mesh.material_override=m if cotton else cuticle
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mesh)
	batches.clear()

func _build() -> void:
	var skin:=Color("#8ecec9") if cotton else Color("#34493e")
	var bone:=Color("#ffbe97") if cotton else Color("#809077")
	var belly:=Color("#fff2d3") if cotton else Color("#506754")
	var slit:=Color("#2d3744") if cotton else Color("#081511")
	var rim:=Color("#ff957e") if cotton else Color("#56664f")
	_piece(root,Vector3(0,-.12,.4),Vector3(.83,.56,1.23),skin)
	_piece(root,Vector3(0,-.27,.21),Vector3(.67,.4,.96),belly)
	_piece(root,Vector3(0,.13,.28),Vector3(.17,.19,1.38),bone)
	root.add_child(skull)
	skull.position=Vector3(0,.115,-.15)
	skull.add_child(jaw)
	jaw.position=Vector3(0,-.176,-.12)
	if cotton:
		_piece(skull,Vector3.ZERO,Vector3(.81,.65,.75),belly)
		_piece(skull,Vector3(0,.092,-.24),Vector3(.66,.4,.29),skin)
		for v in range(-3,4):
			_piece(skull,Vector3(v*.02,-.061+v*v*.002,-.385),Vector3(.028,.019,.02),slit)
	else:
		face=preload("res://airwell/maw.gd").new()
		skull.add_child(face)
	for sign_x in [-1.0,1.0]:
		var side:float=sign_x
		if cotton:
			var socket:=Vector3(side*.158,.073,-.354)
			_piece(skull,socket,Vector3(.157,.18,.128),slit)
			_piece(skull,socket+Vector3(.012,.018,-.062),Vector3(.043,.048,.023),Color("#fffab9"))
			_piece(skull,Vector3(side*.251,-.021,-.319),Vector3(.113,.062,.069),rim)
		else:
			for i in 6:
				var z_arc:float=.158-.043*i
				_piece(skull,Vector3(side*(.204+.029*i),.057,.104+i*.031),Vector3(.018,.50+.117*i,.035),skin,Vector3(-.52-i*.035,0,side*.226))
				_piece(skull,Vector3(side*(.251+.031*i),.016,z_arc),Vector3(.022,.034,.54),bone,Vector3(.29-.211*i,side*.568,0))
		for i in 3:
			var y:=.18-i*.133
			_piece(skull,Vector3(side*.354,y,.033),Vector3(.119,.16,.385),rim,Vector3(.24-i*.32,side*(.83 if cotton else .34),side*.34))
		for i in 6:
			var z:=.06+i*.122
			_piece(root,Vector3(side*(.35-i*.01),-.108,z),Vector3(.117,.419-.018*i,.065),belly if cotton else bone,Vector3(.2,0,side*.4))
		var shoulder:=Node3D.new()
		shoulder.position=Vector3(side*.338,-.089,.015)
		root.add_child(shoulder)
		arms.append(shoulder)
		_piece(shoulder,Vector3(side*.263,-.062,.0),Vector3(.69,.16,.21),skin,Vector3(0,0,-side*.22))
		_piece(shoulder,Vector3(side*.44,-.061,.016),Vector3(.38,.074,.098),bone)
		var elbow:=Node3D.new()
		shoulder.add_child(elbow)
		elbow.position=Vector3(.542*side,-.127,0)
		elbows.append(elbow)
		_piece(elbow,Vector3(0,.021,-.287),Vector3(.126,.14,.707),skin)
		_piece(elbow,Vector3(0,.046,-.578),Vector3(.236,.101,.27),belly)
		for i in 5:
			var v:=float(i-2)*.053
			_piece(elbow,Vector3(v,.043,-.729+.034*absf(i-2)),Vector3(.043,.055,.255),bone,Vector3(-.29,-v*3,0))
			if not cotton:
				_piece(elbow,Vector3(v*1.47,-.01,-.833+.034*absf(i-2)),Vector3(.026,.034,.165),belly,Vector3(-.73,-v*3,0))
	root.add_child(tail)
	tail.position=Vector3(0,-.19,.81)
	for i in 5:
		_piece(tail,Vector3(0,.0,i*.238),Vector3(.51-i*.088,.41-i*.057,.71),skin)
		_piece(tail,Vector3(0,.134,i*.238),Vector3(.076,.28,.41),rim,Vector3(.45,0,0))
	var foam:=StandardMaterial3D.new()
	foam.albedo_color=Color("#668f89")
	foam.emission_enabled=true
	foam.emission=Color("#47746b")
	foam.emission_energy_multiplier=.38
	var ring:=TorusMesh.new()
	ring.inner_radius=.49
	ring.outer_radius=.512
	ring.rings=36
	ring.ring_segments=5
	for i in 2:
		var wake:=MeshInstance3D.new()
		wake.mesh=ring
		wake.material_override=foam
		wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wake.hide()
		add_child(wake)
		wakes.append(wake)

func observe(dt:float,state,who:Vector3,eye:Vector3) -> void:
	mix.observe(dt,state,who,eye)
	var down:bool=state.mode==Rules.Mode.DOWN
	down_age=down_age+dt if down else 0.0
	var awake:bool=state.mode==Rules.Mode.SWIM and state.threat!=Rules.Threat.CLEAR
	var chase:bool=state.threat==Rules.Threat.CHASE or down
	var anchor:Vector3=state.monster
	var valid:=anchor.is_finite() and anchor.distance_squared_to(who)<625.0
	var t:float=state.time
	var held:bool=(awake or (down and down_age<.82)) and valid
	reveal=move_toward(reveal,1.0 if held else .0,dt*(4.2 if held else 6.0))
	root.visible=reveal>.01 and valid and (awake or down)
	for i in wakes.size():
		var wake:=wakes[i]
		wake.visible=awake and valid and eye.y>Rules.WATER_Y-.06
		if wake.visible:
			var p:=fposmod(t*(1.36 if chase else .76)+i*.5,1.0)
			wake.position=Vector3(anchor.x,Rules.WATER_Y+.024,anchor.z)
			wake.scale=Vector3(.39+p*1.62,.06+.94*sin(PI*p),.6+p*1.94)
	if not root.visible:return
	var pace:=t*(7.9 if chase else 3.4)*(0.68 if quiet else 1.0)
	root.basis=Basis.IDENTITY
	if valid:root.position=anchor
	root.position.y=anchor.y-.82*(1.0-reveal)+.037*sin(pace)
	# Break the surface only when physically close enough to the surface.
	var delta:=who-root.position
	if delta.x*delta.x+delta.z*delta.z>.005:root.rotation.y=atan2(-delta.x,-delta.z)
	root.rotation.z=.095*cos(pace)
	tail.rotation.y=.42*sin(pace-.63)
	skull.rotation=Vector3(.24+.073*cos(pace),.085*sin(pace),.16*sin(t*2.5))
	var reach:=1.0-smoothstep(.95,3.0,anchor.distance_to(who+Vector3.UP))
	if face:
		face.bite(t,reach,down_age)
		var camera:=get_viewport().get_camera_3d()
		var first:=Vector2(eye.x-who.x,eye.z-who.z).length()<.52
		if down and first and camera and not quiet:
			# Turn on the grip, then the distorted face forces its way into
			# the lamplight. This never moves the physical pursuer or camera.
			var f:=smoothstep(.034,.215,down_age)
			var lunge:=smoothstep(.187,.324,down_age)
			var fall:=smoothstep(.548,.82,down_age)
			var offset:=Vector3(.22*(1.-f)+.037*sin(t*10.),-.025-.255*fall,-1.47+.57*lunge-.28*fall)
			var front:=camera.global_basis*Basis(Vector3.UP,PI)*Basis(Vector3.BACK,.15-.41*fall)
			var target:=camera.global_position+camera.global_basis*offset-front*skull.position
			root.global_transform=root.global_transform.interpolate_with(Transform3D(front,target),f)
			skull.rotation.x=lerpf(skull.rotation.x,-.055,f)
	jaw.rotation.x=-.025 if cotton else -.16-.44*reach-.065*sin(pace)
	for i in arms.size():
		var side:float=-1.0 if i==0 else 1.0
		var sweep:=sin(pace+PI*i)
		arms[i].rotation.y=side*lerpf(.13+.72*sweep,.57 if down and not cotton else 1.24,reach)
		arms[i].rotation.z=side*(.18+.24*cos(pace+PI*i)+.38*reach)
		elbows[i].rotation.y=side*lerpf(.34-.45*sweep,-.99,reach)
		elbows[i].rotation.x=.21+.22*reach
