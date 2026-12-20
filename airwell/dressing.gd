extends Node3D
## Fixed, opaque, local-only airwell surfaces. Call once, after the worker has been dressed.
## The strip, needle, amber/green indicator, rotor, wheel and moving shutter stay owned by Bridge.
const FINISH = preload("res://airwell/patina.gdshader")
const SLATE := Color("#3b504e")
const JOINT := Color("#293537")
const ZINC := Color("#92998a")
const OAK := Color("#a1845e")
const BLUE := Color("#596e6c")
const GREY := Color("#657672")
const BROWN := Color("#80503b")
const INK := Color("#1c2b2d")
const PIPE := Color("#51635e")
const TRUSS := Color("#455c58")
const LIGHTS := [13.4, 7.9, 1.4, -5.1, -11.6, -18.1, -22.3]
const DIAL := Color("#d2c198")
const NORMAL_X := Vector3.RIGHT
const NORMAL_Z := Vector3.BACK
var _batches: Dictionary = {}
var _paints: Array[ShaderMaterial] = []
var _duty: Dictionary = {}
var part_count := 0

func build(room) -> void:
	if not _paints.is_empty():
		return
	assert(room.uniforms.grain != null, "Dress the airwell after spawn()")
	for kind in 5:
		var paint := ShaderMaterial.new()
		paint.shader = FINISH
		paint.set_shader_parameter("grain",room.uniforms.grain)
		paint.set_shader_parameter("stock",kind)
		_paints.push_back(paint)
	# A/B/C and bypass retain the original shader materials from finish().
	# Only the main well's pre-existing top deck, concrete and roof use these.
	for kind in [1,2,3]:
		var finish_copy:=_paints[kind].duplicate() as ShaderMaterial
		finish_copy.set_shader_parameter("duty_surfaces",true)
		_duty[kind]=finish_copy
	_finish_existing(room)
	_steelwork()
	_floor_edges()
	_portals()
	for i in 2:
		_intake(room.blades[i].position)
		_dial(room.needle[i].position)
		_cabinet(room.VENTS[i])
	_airlock()
	_bake()

func finish(kind:int) -> ShaderMaterial:
	return _paints[clampi(kind,0,_paints.size()-1)]

func _finish_existing(room) -> void:
	# Only brush the large, known flat surfaces; never walk the hierarchy of the player or devices.
	for part in room.get_children():
		if not (part is MeshInstance3D and part.mesh is BoxMesh):
			continue
		var dim: Vector3 = part.mesh.size
		var at: Vector3 = part.position
		if is_equal_approx(at.y,-.17) and is_equal_approx(dim.y,.34) and dim.x >= 3.39:
			part.material_override = _duty[1]
		elif (absf(at.x) > 7.97 and dim.y >= 12.4) or (dim.x >= 15.99 and dim.y >= 5.49):
			part.material_override = _duty[2]
		elif dim.z >= 41.9 and dim.x >= 15.99 and at.y > 5.:
			part.material_override = _duty[3]
		elif (is_equal_approx(at.z,-22.05) and is_equal_approx(dim.y,2.66)) or dim.is_equal_approx(Vector3(.79,1.19,.55)):
			part.material_override = _paints[4]

func _put(at: Vector3, size: Vector3, paint: Color, bounce:=.34,
	rot:=Basis.IDENTITY, round_part:=false) -> void:
	# Four longitudinal cells, two primitive families. No per-part nodes and no per-frame updates.
	var key := clampi(floori((at.z+24.6)/10.1),0,3)*2 + int(round_part)
	if not _batches.has(key):
		_batches[key] = []
	paint.a = bounce
	_batches[key].append([Transform3D(rot.scaled_local(size),at),paint])
	part_count += 1

func _round(at: Vector3, diameter: float, depth: float, axis: Vector3, ink: Color, bounce:=.37) -> void:
	var basis := Basis(Quaternion(Vector3.UP,axis))
	_put(at,Vector3(diameter,depth,diameter),ink,bounce,basis,true)

func _brace(a: Vector3, b: Vector3, width: float, depth: float, tint: Color, bounce:=.31) -> void:
	var delta := b-a
	_put((a+b)*.5,Vector3(width,delta.length(),depth),tint,bounce,Basis(Quaternion(Vector3.UP,delta.normalized())))

func _steelwork() -> void:
	# Closed flanges high on the slab; warm, aging coolant lines stay away from the two moving flags.
	for side in [-1.,1.]:
		for z in [10.375,.425,-9.525,-19.475]:
			_put(Vector3(side*3.56,4.83,z),Vector3(.25,.36,9.934),TRUSS)
			_put(Vector3(side*3.56,4.62,z),Vector3(.42,.09,9.934),GREY)
			_round(Vector3(side*4.12,3.67,z),.245,9.934,NORMAL_Z,PIPE,.47)
			_round(Vector3(side*4.46,3.65,z),.149,9.934,NORMAL_Z,BROWN,.49)
			_put(Vector3(side*7.58,3.48 if side>0 else 1.20,z),Vector3(.29,.17,9.934),BLUE)
			_put(Vector3(side*7.60,-.78,z),Vector3(.32,.25,9.934),JOINT)
			_put(Vector3(side*1.42,4.37,z),Vector3(.26,.14,9.934),JOINT)
			for x in [1.32,1.52]:
				_put(Vector3(side*x,4.29,z),Vector3(.032,.038,9.934),GREY)
		for joint_z in [5.4,-4.55,-14.50]:
			_round(Vector3(side*4.12,3.67,joint_z),.287,.102,NORMAL_Z,BLUE,.41)
			_round(Vector3(side*4.46,3.65,joint_z),.183,.090,NORMAL_Z,GREY,.41)
		for z in LIGHTS:
			# Stiffening knee brackets, with the floor under them deliberately left clear.
			var upright := Vector3(side*6.95,0,z)
			_put(upright+Vector3(0,-.73,0),Vector3(.36,10.78,.28),TRUSS)
			_put(upright+Vector3(-side*.2,-.73,0),Vector3(.06,10.72,.41),GREY)
			_brace(Vector3(side*6.86,2.13,z),Vector3(side*4.34,4.64,z),.23,.21,TRUSS,.48)
			_put(Vector3(side*6.8,2.19,z),Vector3(.45,.53,.3),BLUE)
			_put(Vector3(side*6.64,2.3,z+.16),Vector3(.08,.20,.037),OAK,.61)
			_put(Vector3(side*3.56,4.60,z),Vector3(.68,.11,.67),JOINT)
			_put(Vector3(side*4.27,3.48,z),Vector3(.77,.066,.13),GREY)
			_put(Vector3(side*4.64,4.04,z),Vector3(.054,1.15,.064),BLUE)
			for x in [4.12,4.46]:
				_round(Vector3(side*x,3.67 if x<4.3 else 3.65,z),.312 if x<4.3 else .205,.12,NORMAL_Z,ZINC,.46)
			# Envelope the existing lit strips; no new light or shadow source.
			_put(Vector3(.853*side,4.46,z),Vector3(.098,.16,.27),BLUE)
			_put(Vector3(.72*side,4.52,z),Vector3(.042,.16,.23),GREY)
			_put(Vector3(side*1.414,4.29,z),Vector3(.31,.075,.096),ZINC)
			_put(Vector3(0,4.53,z+side*.128),Vector3(1.77,.096,.032),ZINC)
		for z in ([-13.7,-4.68,6.4] if side>0 else [-13.7,-3.55,6.4]):
			# Cable looms on the outside of the maintenance frame, not a climbable ladder.
			_put(Vector3(side*7.12,1.38,z),Vector3(.57,1.96,1.28),BLUE)
			_put(Vector3(side*6.79,1.42,z),Vector3(.09,1.78,1.16),SLATE)
			for j in 5:
				_put(Vector3(side*6.74,1.72+.082*j,z),Vector3(.04,.033,.78),INK,.06)
			_put(Vector3(side*6.71,1.28,z-.27),Vector3(.027,.179,.32),OAK,.38)
	for z in LIGHTS:
		_put(Vector3(0,4.56,z),Vector3(1.87,.08,.32),SLATE)

func _portals() -> void:
	# Existing post bodies and floor markings live in Intake. The collars,
	# web plates and braces share the ceiling batches.
	for z in [7.71,.12,-5.30,-12.90,-20.74]:
		_put(Vector3(0,4.45,z),Vector3(8.02,.24,.41),SLATE)
		_put(Vector3(0,4.33,z),Vector3(8.08,.056,.49),GREY)
		for side in [-1.,1.]:
			var toe:=Vector3(side*3.95,0,z)
			_put(toe+Vector3.UP*.176,Vector3(.428,.352,.59),JOINT)
			_put(toe+Vector3.UP*.055,Vector3(.467,.097,.634),INK)
			_put(toe+Vector3.UP*.328,Vector3(.451,.066,.626),GREY)
			_put(toe+Vector3.UP*2.245,Vector3(.257,3.81,.431),SLATE)
			for y in [.64,1.12,1.60]:
				_put(toe+Vector3.UP*y,Vector3(.279,.169,.455),Color("#c09a59"),.57)
			for end in [-1.,1.]:
				var face:=toe+Vector3(0,0,end*.233)
				_put(face+Vector3.UP*2.01,Vector3(.174,.344,.054),JOINT)
				_put(face+Vector3.UP*2.03,Vector3(.092,.194,.067),OAK,.55)
				_put(face+Vector3.UP*3.72,Vector3(.301,.76,.055),GREY)
				for y in [.213,3.49,3.89]:
					_put(face+Vector3(0,y,end*(.072 if y<1. else .038)),Vector3(.066,.066,.037),ZINC,.58)
				for x in [-.156,.156]:
					_put(toe+Vector3(x,.378,end*.238),Vector3(.064,.041,.061),OAK,.51)
			var joint:=toe+Vector3(-side*.145,3.225,0)
			var upper:=toe+Vector3(-side*1.56,4.34,0)
			_brace(joint,upper,.235,.373,TRUSS)
			_brace(joint+Vector3.UP*.131,upper+Vector3.UP*.131,.062,.426,GREY)
			_put(toe+Vector3(-side*.157,3.26,0),Vector3(.092,.485,.462),BLUE)
			_put(toe+Vector3(-side*1.51,4.31,0),Vector3(.50,.112,.506),SLATE)
			var feed:=toe+Vector3(side*.164,2.29,0)
			_round(feed,.055,3.85,Vector3.UP,BROWN)
			for y in [.5,1.82,3.24]:
				_put(Vector3(feed.x,y,z),Vector3(.115,.065,.12),GREY)

func _floor_edges() -> void:
	for deck in [[11.65,7.9,4.35],[-2.60,5.50,4.35],[-18.80,11.90,4.35],[3.925,7.55,1.70],[-9.10,7.50,1.70]]:
		var z: float = deck[0]
		var length_m: float = deck[1]
		var half: float = deck[2]
		# Everything stays flush with/below the existing top face. There is no false handrail.
		for side in [-1.,1.]:
			_put(Vector3(side*(half+.008),-.194,z),Vector3(.056,.32,length_m-.05),SLATE)
			_put(Vector3(side*(half-.071),-.344,z),Vector3(.228,.077,length_m-.043),TRUSS)
			_put(Vector3(side*(half+.032),-.067,z),Vector3(.061,.085,length_m-.072),GREY)
			for j in 6:
				var anchor := Vector3(side*(half+.047),-.195,z+length_m*(float(j)/6.-.418))
				_put(anchor,Vector3(.044,.29,.136),GREY)
				_round(anchor+Vector3(side*.029,.06,0),.048,.031,NORMAL_X,ZINC,.55)
				_round(anchor+Vector3(side*.029,-.061,0),.048,.031,NORMAL_X,JOINT,.13)
			if half > 3.0:
				for t in [-1.,1.]:
					var edge: float = z + t*(length_m*.5-.13)
					_put(Vector3(side*3.94,-3.31,edge),Vector3(.32,6.02,.39),TRUSS)
					_put(Vector3(side*3.94,-.483,edge),Vector3(.68,.35,.61),GREY)
					_brace(Vector3(side*3.94,-2.32,edge),Vector3(side*1.7,-.4,edge),.13,.23,SLATE)
					_put(Vector3(side*3.02,-.151,edge+t*.122),Vector3(2.49,.18,.056),BLUE)
					_put(Vector3(side*3.02,-.101,edge+t*.152),Vector3(2.29,.042,.032),OAK,.62)

func _intake(center: Vector3) -> void:
	var side := signf(center.x)
	# The rotor clears its radial keepers. The opposite baffle has no blades or pilots.
	var hub := center - Vector3(side*.254,0,0)
	var keeper:=Color("#737b6b") if center.z>0.0 else BLUE
	var rim:=Color("#afa18a") if center.z>0.0 else ZINC
	for j in 24:
		var angle := TAU*float(j)/24.
		var radial := Vector3(0,cos(angle),sin(angle))
		var tangent := Basis(Vector3.RIGHT,angle)
		_put(hub+radial*1.806, Vector3(.155,.154,.481),keeper,.57 if center.z>0.0 else .65,tangent)
		_put(hub+radial*1.704-Vector3(side*.013,0,0),Vector3(.128,.048,.458),rim,.47,tangent)
		if j%3==0:
			_round(hub+radial*1.813-Vector3(side*.10,0,0),.088,.074,NORMAL_X,OAK,.60)
	_round(hub,.478,.273,NORMAL_X,SLATE,.38)
	_round(hub-Vector3(side*.145,0,0),.35,.052,NORMAL_X,GREY,.54)
	_round(hub-Vector3(side*.19,0,0),.138,.061,NORMAL_X,OAK,.56)
	for s in [-1.,1.]:
		_put(center+Vector3(0,0,s*2.047),Vector3(.182,4.019,.113),TRUSS)
		_put(center+Vector3(0,2.08*s,0),Vector3(.182,.121,4.21),GREY)
		_put(center+Vector3(side*.36,-2.015,s*1.82),Vector3(.24,8.08,.36),SLATE)
	_put(Vector3(-side*5.82,.83,center.z),Vector3(.215,1.47,7.08),SLATE)
	for j in 11:
		var blade := Vector3(-side*5.53,.85,center.z-3.02+.595*j)
		_put(blade,Vector3(.34,1.37,.12),TRUSS,.47,Basis(Vector3.UP,.30*side))
		_put(blade+Vector3(side*.147,0,-.055),Vector3(.042,1.27,.093),BLUE,.51)

func _dial(c: Vector3) -> void:
	# The needle travels from twelve o'clock to the right. Marks stay behind its swept face.
	_round(c+Vector3(0,0,-.088),.563,.161,NORMAL_Z,BLUE,.34)
	_round(c+Vector3(0,0,-.009),.518,.028,NORMAL_Z,INK,.015)
	_round(c+Vector3(0,0,.051),.047,.04,NORMAL_Z,DIAL,.56)
	for j in 11:
		var angle := -.24+.169*j
		var tick := Vector3(sin(angle),cos(angle),0)
		var long_tick := j%5==0
		_put(c+tick*.220+Vector3(0,0,.009),Vector3(.012 if not long_tick else .023,.024 if not long_tick else .052,.006),DIAL if j<8 else OAK,.81,Basis(Vector3.BACK,-angle))
	_put(c+Vector3(0,-.194,-.004),Vector3(.189,.103,.11),JOINT)
	_put(c+Vector3(0,-1.79,0),Vector3(.306,.060,.298),GREY)
	for a in [-1.,1.]:
		_round(c+Vector3(a*.103,-1.753,.096),.036,.034,Vector3.UP,ZINC,.40)

func _cabinet(at: Vector3) -> void:
	# Rolled edges on the enamel title and a cage under the work light.
	for side in [-1.,1.]:
		_put(at+Vector3(0,1.722+side*.152,.133),Vector3(1.377,.024,.012),OAK,.48)
		_put(at+Vector3(side*.678,1.722,.133),Vector3(.021,.302,.012),OAK,.48)
		_put(at+Vector3(side*.46,1.875,.262),Vector3(.052,.067,.104),SLATE)
		_put(at+Vector3(side*.64,1.932,.14),Vector3(.098,.092,.434),GREY)
		for y in [1.622,1.822]:
			_round(at+Vector3(side*.617,y,.144),.027,.022,NORMAL_Z,ZINC,.58)
	_put(at+Vector3(0,1.931,.351),Vector3(1.466,.061,.029),TRUSS)
	_put(at+Vector3(0,1.906,.369),Vector3(1.46,.014,.017),ZINC,.51)
	for i in range(-3,4):
		_put(at+Vector3(i*.119,1.875,.262),Vector3(.011,.052,.086),JOINT)
	# A stationary recess behind the moving handwheel, not a second control.
	var c := at+Vector3(0,1.12,.284)
	_round(c,.545,.043,NORMAL_Z,JOINT,.17)
	_round(c+Vector3(0,0,.017),.486,.037,NORMAL_Z,INK,.12)
	_round(c+Vector3(0,0,.106),.124,.073,NORMAL_Z,ZINC,.53)
	_round(c+Vector3(0,0,.143),.050,.039,NORMAL_Z,BROWN,.47)
	for j in 16:
		var a := TAU*float(j)/16.
		_put(c+Vector3(cos(a)*.226,sin(a)*.226,.036),Vector3(.05,.096,.021),BROWN,.63,Basis(Vector3.BACK,a))
	for x in [-1.,1.]:
		_put(at+Vector3(x*.359,.47,.303),Vector3(.043,.757,.047),GREY,.36)
		for y in [.168,.779]:
			_round(at+Vector3(x*.360,y,.334),.034,.014,NORMAL_Z,ZINC,.42)
	_put(at+Vector3(.337,1.215,.26),Vector3(.115,.161,.116),INK,.11)
	_put(at+Vector3(0,.088,0),Vector3(.864,.173,.634),SLATE,.21)
	_put(at+Vector3(0,.605,.28),Vector3(.60,.324,.027),JOINT,.15)
	for i in 5:
		_put(at+Vector3(0,.506+.050*i,.304),Vector3(.49,.018,.029),GREY,.39)
	_put(at+Vector3(0,.34,.281),Vector3(.36,.075,.028),OAK,.52)

func _airlock() -> void:
	# Flank the open return-water portal with the old extraction louvres.
	for s in [-1.,1.]:
		_put(Vector3(s*1.455,1.37,-21.82),Vector3(.122,2.75,.27),GREY,.52)
		_put(Vector3(s*1.593,1.35,-21.86),Vector3(.115,2.72,.11),JOINT,.38)
		for j in 5:
			_round(Vector3(s*1.457,.27+j*.523,-21.673),.041,.037,NORMAL_Z,ZINC,.58)
		_put(Vector3(s*1.47,3.345,-21.819),Vector3(.45,.365,.107),SLATE)
		_put(Vector3(s*2.58,.36,-21.884),Vector3(1.72,.151,.042),OAK,.36)
		_put(Vector3(s*1.87,1.59,-24.345),Vector3(.173,3.17,.213),GREY)
		_round(Vector3(s*1.655,1.51,-24.249),.099,2.98,Vector3.UP,PIPE)
		_put(Vector3(s*2.42,1.87,-24.304),Vector3(1.37,1.19,.16),JOINT,.13)
		for j in 8:
			_put(Vector3(s*2.42,1.367+j*.139,-24.202),Vector3(1.284,.060,.094),GREY,.32,Basis(Vector3.RIGHT,-.36))
		_put(Vector3(s*2.42,.731,-24.239),Vector3(1.30,.056,.083),BLUE)
		_put(Vector3(s*2.8,3.18,-22.07),Vector3(2.47,1.03,.135),TRUSS)
		for j in 4:
			_put(Vector3(s*2.79,2.926+j*.162,-21.98),Vector3(2.23,.066,.06),SLATE,.26)
	_put(Vector3(0,.012,-24.264),Vector3(2.58,.024,.16),SLATE)

func _bake() -> void:
	var block := BoxMesh.new()
	block.size = Vector3.ONE
	var barrel := CylinderMesh.new()
	barrel.height = 1.
	barrel.top_radius = .5
	barrel.bottom_radius = .5
	barrel.radial_segments = 12
	barrel.rings = 0
	for key: int in _batches:
		var bits: Array = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = barrel if key%2==1 else block
		mm.instance_count = bits.size()
		for i in bits.size():
			mm.set_instance_transform(i,bits[i][0])
			mm.set_instance_color(i,bits[i][1])
		var batch := MultiMeshInstance3D.new()
		batch.name = "AirwellTrim_%02d" % key
		batch.multimesh = mm
		batch.material_override = _paints[0]
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(batch)
	_batches.clear()