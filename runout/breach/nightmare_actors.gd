extends RefCounted
## Procedural multi-jointed nightmare horror actors for Chapter 8 V3:
## - Nightmare Stalker (emaciated twisted spine/ribs/claws/hollow-eyed skull)
## - Escape-the-Backrooms Smiler (void body + glowing white eyes & razor-toothed grin)
## - Ceiling Spider-Crawler (6-limbed overhead vent/pipe stalker)
## - Close-up Capture Jumpscare Rig (standard mode only, zeroed in cotton/reduced)

var _flesh_mat: StandardMaterial3D
var _bone_mat: StandardMaterial3D
var _void_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _red_eye_mat: StandardMaterial3D
var _box_mesh := BoxMesh.new()
var _cyl_mesh := CylinderMesh.new()
var _sphere_mesh := SphereMesh.new()


func _init() -> void:
	_cyl_mesh.radial_segments = 10
	_cyl_mesh.rings = 1
	_sphere_mesh.radial_segments = 12
	_sphere_mesh.rings = 8

	_flesh_mat = StandardMaterial3D.new()
	_flesh_mat.albedo_color = Color("0c0a0b")
	_flesh_mat.roughness = 0.24
	_flesh_mat.metallic = 0.08
	_flesh_mat.clearcoat_enabled = true
	_flesh_mat.clearcoat = 0.45
	_flesh_mat.clearcoat_roughness = 0.22

	_bone_mat = StandardMaterial3D.new()
	_bone_mat.albedo_color = Color("4a453e")
	_bone_mat.roughness = 0.68

	_void_mat = StandardMaterial3D.new()
	_void_mat.albedo_color = Color(0.008, 0.006, 0.01)
	_void_mat.roughness = 0.95
	_void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(1.0, 0.98, 0.94)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1.0, 0.96, 0.90)
	_eye_mat.emission_energy_multiplier = 4.6
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_red_eye_mat = StandardMaterial3D.new()
	_red_eye_mat.albedo_color = Color(1.0, 0.22, 0.14)
	_red_eye_mat.emission_enabled = true
	_red_eye_mat.emission = Color(1.0, 0.16, 0.08)
	_red_eye_mat.emission_energy_multiplier = 4.2
	_red_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, scale: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	m.scale = scale
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m


func _limb_seg(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var diff := b - a
	var length := maxf(0.02, diff.length())
	var m := MeshInstance3D.new()
	m.mesh = _cyl_mesh
	m.material_override = mat
	m.position = (a + b) * 0.5
	var sc_v := Vector3(radius * 2.0, length * 0.5, radius * 2.0)
	var up := diff.normalized()
	if absf(up.dot(Vector3.UP)) > 0.99:
		m.basis = Basis(Vector3.RIGHT, PI if up.y < 0.0 else 0.0).scaled_local(sc_v)
	else:
		var side := Vector3.UP.cross(up).normalized()
		var fwd := side.cross(up).normalized()
		m.basis = Basis(side, up, fwd).scaled_local(sc_v)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m


func make_nightmare_stalker(parent: Node3D, total_height: float = 3.15, red_eyes: bool = false) -> Dictionary:
	## Grotesque emaciated Backrooms nightmare stalker (twisted spine, exposed ribs, splayed claws, twitching skull).
	var root := Node3D.new()
	root.name = "NightmareStalker"
	var sc := total_height / 3.15
	root.scale = Vector3.ONE * sc
	parent.add_child(root)

	var torso := Node3D.new()
	torso.position = Vector3(0.0, 1.55, 0.0)
	root.add_child(torso)

	# Emaciated hunched pelvis & curved jagged spine
	_part(torso, _sphere_mesh, Vector3(0.0, -0.18, 0.0), Vector3(0.32, 0.24, 0.24), _flesh_mat)
	for i in 8:
		var u := float(i) / 7.0
		var sy := -0.05 + u * 1.15
		var sz := sin(u * PI) * -0.18 - u * 0.16
		_part(torso, _sphere_mesh, Vector3(0.0, sy, sz), Vector3(0.14 - u * 0.03, 0.14, 0.16), _flesh_mat)
		_part(torso, _box_mesh, Vector3(0.0, sy, sz - 0.12), Vector3(0.05, 0.06, 0.16), _bone_mat, Vector3(-0.35, 0.0, 0.0))

	# Exposed asymmetric gaunt ribcage
	for r in 6:
		var ry := 0.28 + r * 0.135
		var w := 0.34 + sin(float(r) / 5.0 * PI) * 0.12
		for side in [-1.0, 1.0]:
			_limb_seg(torso, Vector3(0.0, ry, -0.16), Vector3(side * w, ry - 0.03, 0.04), 0.026, _bone_mat)
			_limb_seg(torso, Vector3(side * w, ry - 0.03, 0.04), Vector3(side * w * 0.42, ry - 0.08, 0.16), 0.022, _flesh_mat)

	# Hollow dark torso core
	_part(torso, _sphere_mesh, Vector3(0.0, 0.56, -0.04), Vector3(0.42, 0.54, 0.28), _flesh_mat)

	# Unnaturally long crooked neck + twitching gaunt skull/head
	var head := Node3D.new()
	head.position = Vector3(0.0, 1.16, 0.16)
	torso.add_child(head)
	_limb_seg(head, Vector3(0.0, -0.14, -0.14), Vector3(0.0, 0.16, 0.05), 0.065, _flesh_mat)
	# Elongated sunken skull
	_part(head, _sphere_mesh, Vector3(0.0, 0.34, 0.08), Vector3(0.28, 0.42, 0.32), _bone_mat)
	_part(head, _sphere_mesh, Vector3(0.0, 0.36, 0.04), Vector3(0.29, 0.38, 0.28), _flesh_mat)
	# Deep pitch-black hollow eye sockets + tiny piercing glowing pupils
	var emat := _red_eye_mat if red_eyes else _eye_mat
	for side in [-1.0, 1.0]:
		_part(head, _sphere_mesh, Vector3(side * 0.078, 0.38, 0.21), Vector3(0.075, 0.088, 0.06), _void_mat)
		_part(head, _sphere_mesh, Vector3(side * 0.078, 0.38, 0.245), Vector3(0.022, 0.022, 0.022), emat)
	# Gaping vertically stretched black screaming jaw with jagged teeth hints
	_part(head, _sphere_mesh, Vector3(0.0, 0.17, 0.20), Vector3(0.14, 0.22, 0.12), _void_mat)
	for t in 5:
		var tx := (float(t) - 2.0) * 0.026
		_part(head, _box_mesh, Vector3(tx, 0.25, 0.245), Vector3(0.012, 0.036, 0.014), _bone_mat)
		_part(head, _box_mesh, Vector3(tx, 0.09, 0.245), Vector3(0.012, 0.034, 0.014), _bone_mat)

	# Twin unnaturally elongated spider-crooked arms with splayed claws
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.42, 0.96, -0.02)
		torso.add_child(shoulder)
		var elbow := Vector3(side * 0.28, -0.68, 0.22)
		var wrist := Vector3(side * 0.12, -1.38, 0.68)
		_limb_seg(shoulder, Vector3.ZERO, elbow, 0.055, _flesh_mat)
		_part(shoulder, _sphere_mesh, elbow, Vector3(0.09, 0.09, 0.09), _bone_mat)
		_limb_seg(shoulder, elbow, wrist, 0.042, _flesh_mat)
		# Five splayed razor-long claws per hand
		for f in 5:
			var ang := (float(f) - 2.0) * 0.24
			var tip := wrist + Vector3(sin(ang) * 0.22 + side * 0.04, -0.34, 0.28 + cos(ang) * 0.14)
			_limb_seg(shoulder, wrist, tip, 0.016, _bone_mat)
		arms.append(shoulder)

	# Digitigrade/crooked long gaunt legs
	var legs: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.20, 1.42, 0.0)
		root.add_child(hip)
		var knee := Vector3(side * 0.08, -0.68, 0.24)
		var foot := Vector3(side * 0.04, -1.42, -0.05)
		_limb_seg(hip, Vector3.ZERO, knee, 0.062, _flesh_mat)
		_limb_seg(hip, knee, foot, 0.044, _flesh_mat)
		legs.append(hip)

	return {root = root, torso = torso, head = head, arms = arms, legs = legs}


func animate_stalker(rig: Dictionary, clock: float, speed_mul: float = 1.0) -> void:
	if rig.is_empty():
		return
	var t := clock * speed_mul
	# Horrifying unnatural stop-motion / Jacob's Ladder twitching!
	var twitch_gate := smoothstep(0.72, 0.92, sin(t * 7.3) * cos(t * 11.7))
	var head: Node3D = rig.head
	head.rotation.z = sin(t * 4.2) * 0.22 + sin(t * 53.0) * 0.42 * twitch_gate
	head.rotation.y = cos(t * 3.1) * 0.18 + cos(t * 47.0) * 0.36 * twitch_gate
	head.rotation.x = 0.16 + sin(t * 9.0) * 0.08
	var torso: Node3D = rig.torso
	torso.rotation.x = 0.24 + sin(t * 11.0) * 0.06
	torso.rotation.z = sin(t * 5.5) * 0.11
	torso.position.y = 1.55 + absf(sin(t * 5.5)) * 0.14
	for i in 2:
		var phase := t * 11.0 + float(i) * PI
		var arm: Node3D = rig.arms[i]
		arm.rotation.x = -0.58 + sin(phase) * 0.48 + sin(t * 39.0 + i) * 0.18 * twitch_gate
		arm.rotation.z = (1.0 if i == 1 else -1.0) * (0.14 + 0.10 * cos(phase))
		var leg: Node3D = rig.legs[i]
		leg.rotation.x = -sin(phase) * 0.62


func make_smiler(parent: Node3D, scale_mul: float = 1.0) -> Dictionary:
	## Iconic Escape-the-Backrooms Smiler: pitch-black void shroud + luminous white eyes & razor-toothed smile.
	var root := Node3D.new()
	root.name = "BackroomsSmiler"
	root.scale = Vector3.ONE * scale_mul
	parent.add_child(root)

	# Light-devouring dark body aura
	_part(root, _sphere_mesh, Vector3(0.0, 0.0, -0.18), Vector3(1.15, 1.85, 0.72), _void_mat)
	for k in 5:
		var ang := (float(k) - 2.0) * 0.48
		_part(root, _sphere_mesh, Vector3(sin(ang) * 0.42, -0.55 - absf(ang) * 0.25, -0.22), Vector3(0.35, 0.95, 0.35), _void_mat)

	var face := Node3D.new()
	face.position = Vector3(0.0, 0.28, 0.22)
	root.add_child(face)

	# Piercing wide white staring eyes (two stark glowing crescents/ovals)
	for side in [-1.0, 1.0]:
		var eye := _part(face, _sphere_mesh, Vector3(side * 0.22, 0.22, 0.04), Vector3(0.14, 0.22, 0.04), _eye_mat)
		eye.rotation.z = -side * 0.18
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Wide sinister curved grin composed of 14 jagged glowing razor teeth!
	var teeth_count := 14
	for i in teeth_count:
		var u := (float(i) / float(teeth_count - 1)) * 2.0 - 1.0
		var tx := u * 0.44
		var ty := -0.18 + u * u * 0.22
		var th := lerpf(0.12, 0.045, absf(u)) * (1.0 + 0.25 * float(i % 2))
		var tooth := _part(face, _box_mesh, Vector3(tx, ty, 0.06), Vector3(0.036, th, 0.03), _eye_mat, Vector3(0.0, 0.0, -u * 0.42))
		tooth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return {root = root, face = face}


func make_ceiling_crawler(parent: Node3D) -> Dictionary:
	## 6-limbed black spider-humanoid horror that scuttles upside-down along ceilings & pipes!
	var root := Node3D.new()
	root.name = "CeilingCrawler"
	parent.add_child(root)

	_part(root, _sphere_mesh, Vector3(0.0, 0.0, 0.0), Vector3(0.52, 0.26, 0.95), _flesh_mat)
	_part(root, _sphere_mesh, Vector3(0.0, -0.08, 0.56), Vector3(0.28, 0.24, 0.34), _bone_mat)
	for side in [-1.0, 1.0]:
		var eye := _part(root, _sphere_mesh, Vector3(side * 0.08, -0.12, 0.72), Vector3(0.032, 0.032, 0.032), _eye_mat)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var legs: Array[Node3D] = []
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := float(i / 2) - 1.0
		var piv := Node3D.new()
		piv.position = Vector3(side * 0.24, 0.04, row * 0.32)
		root.add_child(piv)
		var knee := Vector3(side * 0.68, 0.34, row * 0.16)
		var tip := Vector3(side * 1.18, 0.06, row * 0.28)
		_limb_seg(piv, Vector3.ZERO, knee, 0.042, _flesh_mat)
		_limb_seg(piv, knee, tip, 0.026, _bone_mat)
		legs.append(piv)

	return {root = root, legs = legs}


func animate_crawler(rig: Dictionary, clock: float) -> void:
	if rig.is_empty():
		return
	var legs: Array = rig.legs
	for i in legs.size():
		var leg: Node3D = legs[i]
		var ph := clock * 24.0 + float(i) * 1.4
		leg.rotation.y = sin(ph) * 0.42
		leg.rotation.z = cos(ph) * 0.22


# A collapsed industrial breathing hood. Concentric rings run from the throat,
# across the torn gasket to the cranium. The eyes sit inside modelled sockets.
func _hood_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:=[[.009,.014,-.089,.064],[.074,.094,-.087,.142],[.082,.105,-.086,.206],[.092,.112,-.084,.227],[.106,.128,-.081,.209],[.119,.155,-.053,.185],[.143,.201,-.011,.162],[.157,.233,.011,.123],[.166,.256,.018,.056],[.162,.237,.026,-.052],[.119,.179,.03,-.15],[.003,.01,.04,-.19]]
	var count:=64
	for j in rings.size():
		var row:Array=rings[j]
		for i in count+1:
			var a:=TAU*i/count
			var x:float=row[0]*sin(a)
			var y:float=row[2]+row[1]*cos(a)
			var z:float=row[3]
			var ripple:=sin(a*13.+j*.36)*.0028+cos(a*23.-.16*j)*.0019
			var shade:=1.
			if j>=4:
				var socket:=exp(-pow((absf(x)-.078)/.048,2.)-pow((y-.099)/.044,2.))
				z+=ripple-.051*socket+.016*exp(-pow(x/.031,2.))
				shade-=socket*.71
				x+=.005*sin(17.*y)
			elif j<=2:shade=.046 if j<2 else .21
			else:shade=.64+.21*cos(13.*a)
			y+=.007*sin(3.*a+.42)
			st.set_color(Color(shade,shade*.86,shade*.71))
			st.set_uv(Vector2(float(i)/count,j*.106))
			st.add_vertex(Vector3(x,y,z))
			if i and j:
				var k:=j*(count+1)+i
				for v in [k-count-2,k-1,k,k-count-2,k,k-count-1]:st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func make_capture_jumpscare(parent: Node3D) -> Dictionary:
	var root:=Node3D.new()
	root.name="CaptureJumpscareRig"
	root.visible=false
	parent.add_child(root)
	var head:=Node3D.new()
	root.add_child(head)
	var jaw:=Node3D.new()
	head.add_child(jaw)
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=Color("7c7162")
	skin.vertex_color_use_as_albedo=true
	skin.albedo_texture=preload("res://runout/breach/assets/textures/peeling_painted_wall/diff.jpg")
	skin.normal_enabled=true
	skin.normal_texture=preload("res://runout/breach/assets/textures/peeling_painted_wall/nor.jpg")
	skin.normal_scale=.66
	skin.roughness=.43
	skin.clearcoat_enabled=true
	skin.clearcoat=.14
	skin.clearcoat_roughness=.37
	_part(head,_hood_mesh(),Vector3.ZERO,Vector3.ONE,skin)
	var steel:=StandardMaterial3D.new()
	steel.albedo_color=Color("685b40")
	steel.metallic=.55
	steel.roughness=.43
	var bone:=StandardMaterial3D.new()
	bone.albedo_color=Color("a69975")
	bone.roughness=.39
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color("48301f")
	glass.roughness=.16
	var pearl:=SphereMesh.new()
	pearl.radial_segments=28
	pearl.rings=14
	_part(head,pearl,Vector3(0,-.089,.139),Vector3(.16,.2,.069),_void_mat)
	_part(head,pearl,Vector3(0,-.255,-.095),Vector3(.207,.37,.175),_flesh_mat)
	_part(head,pearl,Vector3(0,-.347,-.127),Vector3(.808,.234,.326),_flesh_mat)
	# Uneven tooth lengths follow the curved opening, recessed behind the lip.
	var fang:=CylinderMesh.new()
	fang.top_radius=.0013
	fang.bottom_radius=.008
	fang.height=1.
	fang.radial_segments=9
	for sign_y in [-1.,1.]:
		for i in range(-6,7):
			var t:float=i*.183+sign_y*.026
			var h:float=.028+.013*cos(6.76*i+sign_y)+(.023 if abs(i)==4 else 0.)
			var y:float=-.086+sign_y*(.109*cos(t)-h*.46)
			var pos:=Vector3(.081*sin(t),y+.003*sin(i),.205-.014*absf(t))
			var angle:=PI if sign_y>0 else 0.
			_part(head if sign_y>0 else jaw,fang,pos,Vector3(.89,h,1.0),bone,Vector3(angle,0,-sign_y*t*.64))
	for s in [-1.,1.]:
		var eye:=Vector3(s*.077,.092+s*.007,.15)
		_part(head,pearl,eye,Vector3(.099,.085,.06),_void_mat,Vector3(0,0,-.29*s))
		_part(head,pearl,eye+Vector3(0,0,.018),Vector3(.049,.038,.032),glass)
		_part(head,pearl,eye+Vector3(-s*.004,0,.032),Vector3(.027,.031,.009),_void_mat)
		_part(head,_sphere_mesh,eye+Vector3(-s*.008,.005,.037),Vector3.ONE*.006,_eye_mat)
		# The gasket follows the socket, terminating in two wet, split seams.
		for j in 7:
			var a:float=(j-3)*.419
			var lid:=eye+Vector3(s*.049*sin(a),.039*cos(a)-.005*sin(3.*a),.009-.018*sin(a))
			_part(head,pearl,lid,Vector3(.034,.016,.02),_flesh_mat,Vector3(0,0,-a*s))
		for j in 4:
			var at:=Vector3(s*(.061+.009*j),.061,.171)
			_limb_seg(head,at,at+Vector3(.009*s,-.018-.006*j,.006),.002,_flesh_mat)
		# Rubber edge, ear clamps and paired breathing tubes.
		_part(head,pearl,Vector3(s*.144,-.01,.038),Vector3(.094,.153,.129),_flesh_mat)
		for j in 6:
			var a:=Vector3(s*(.138+j*.007),-.047-j*.023,.112+.024*sin(j*.63))
			_part(head,pearl,a,Vector3(.068,.046,.074),steel if j==0 or j==5 else _flesh_mat)
		_limb_seg(head,Vector3(s*.171,-.176,.123),Vector3(s*.2,-.337,-.08),.042,_flesh_mat)
		for j in 8:
			var p:=Vector3(s*(.124-.006*j),.041-j*.022,.162+.005*j)
			_limb_seg(head,p,p+Vector3(s*.016,-.007,-.014),.0023,steel)
		# Five articulated fingers curl toward the lens on each side.
		_part(head,pearl,Vector3(.293*s,-.16,.171),Vector3(.133,.191,.078),_flesh_mat)
		_limb_seg(head,Vector3(.282*s,-.18,.15),Vector3(.34*s,-.39,-.117),.051,_flesh_mat)
		for j in 5:
			var f:=float(j)-2.
			var a:=Vector3(s*(.279+f*.023),-.104-.017*f*f,.18)
			var b:=a+Vector3(.024*s*f,.167-.016*f*f,.067)
			var c:=b+Vector3(-s*.064,.084-.009*f*f,.035)
			var tip:=c+Vector3(-s*.029,-.039,.01)
			_limb_seg(head,a,b,.013,_flesh_mat)
			_limb_seg(head,b,c,.009,_flesh_mat)
			_limb_seg(head,c,tip,.0048,_flesh_mat)
			_part(head,_sphere_mesh,b,Vector3.ONE*.029,_flesh_mat)
	var strobe:=OmniLight3D.new()
	strobe.position=Vector3(-.265,.175,.364)
	strobe.light_color=Color("ff6e49")
	strobe.omni_range=.892
	root.add_child(strobe)
	var rim:=OmniLight3D.new()
	rim.position=Vector3(.32,.041,.23)
	rim.light_color=Color("80aac5")
	rim.light_energy=.61
	rim.omni_range=.82
	root.add_child(rim)
	return {root=root,head=head,jaw=jaw,strobe=strobe}
