extends RefCounted
## Unified commercial PBR industrial prop kit for Chapter 8 V3.
## Uses REAL Poly Haven CC0 photogrammetry textures (rusty metal, corrugated iron,
## dirty concrete, weathered wood) via photoreal.gdshader for solid structures,
## plus hardware.gdshader for luminous beacons & hazard metalwork — ZERO greybox cubes.

const HardwareShader = preload("res://runout/breach/hardware.gdshader")
const PhotorealShader = preload("res://runout/breach/photoreal.gdshader")
const GrimeTex = preload("res://art/fixed/grime.res")
const TEX_BASE := "res://runout/breach/assets/textures/"

var _mats: Dictionary = {}
var _tex: Dictionary = {}
var _all_mats: Array[ShaderMaterial] = []
var _box_mesh := BoxMesh.new()
var _cyl_mesh := CylinderMesh.new()


func _init() -> void:
	_cyl_mesh.radial_segments = 12
	_cyl_mesh.rings = 1


func _load_tex(set_name: String, map_name: String) -> Texture2D:
	var k := set_name + "/" + map_name
	if _tex.has(k):
		return _tex[k]
	var t: Texture2D = load(TEX_BASE + set_name + "/" + map_name + ".jpg") as Texture2D
	_tex[k] = t
	return t


func mat(
	hex_color: String,
	kind: int = 0,
	glow: float = 0.0,
	stripe_hex: String = "c9842e",
	uv_scale: float = 0.72
) -> ShaderMaterial:
	var key := "%s|%d|%.2f|%s|%.2f" % [hex_color, kind, glow, stripe_hex, uv_scale]
	if _mats.has(key):
		return _mats[key]
	# Solid non-glowing industrial materials route directly to REAL CC0 photogrammetry textures!
	if glow <= 0.05 and kind in [0, 2, 3, 4, 5]:
		var set_name := "rusty_metal_02"
		var met := 0.52
		var wet := 0.14
		var blood := 0.0
		if kind == 2:
			set_name = "rusty_corrugated_iron"
			met = 0.45
		elif kind == 3:
			set_name = "rusty_metal_02"
			met = 0.68
			wet = 0.08
		elif kind == 4:
			set_name = "wood_planks_dirt"
			met = 0.0
			wet = 0.30
		elif kind == 5:
			set_name = "worn_asphalt"
			met = 0.05
			wet = 0.35
			blood = 0.12
		var pm := ShaderMaterial.new()
		pm.shader = PhotorealShader
		pm.set_shader_parameter("albedo_tex", _load_tex(set_name, "diff"))
		pm.set_shader_parameter("normal_tex", _load_tex(set_name, "nor"))
		pm.set_shader_parameter("rough_tex", _load_tex(set_name, "rough"))
		pm.set_shader_parameter("grime_tex", GrimeTex)
		# Preserve subtle hue modulation while letting real photogrammetry detail lead
		var tint_col := Color(hex_color).lerp(Color.WHITE, 0.52)
		pm.set_shader_parameter("tint", tint_col)
		pm.set_shader_parameter("uv_scale", uv_scale * 0.78)
		pm.set_shader_parameter("normal_strength", 1.25)
		pm.set_shader_parameter("metallic_base", met)
		pm.set_shader_parameter("wet_amount", wet)
		pm.set_shader_parameter("blood_amount", blood)
		pm.set_shader_parameter("grime_dark", 0.42)
		_mats[key] = pm
		_all_mats.append(pm)
		return pm

	# Glowing fixtures, lenses, and weathered hazard chevron trim use hardware.gdshader
	var m := ShaderMaterial.new()
	m.shader = HardwareShader
	m.set_shader_parameter("grime", GrimeTex)
	m.set_shader_parameter("base_color", Color(hex_color))
	m.set_shader_parameter("stripe_color", Color(stripe_hex))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("glow_strength", glow)
	m.set_shader_parameter("uv_scale", uv_scale)
	_mats[key] = m
	_all_mats.append(m)
	return m


func set_environment(power_loss: float, plush: bool) -> void:
	var pf := 1.0 if plush else 0.0
	for m in _all_mats:
		m.set_shader_parameter("power_loss", power_loss)
		m.set_shader_parameter("plush", pf)


func box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	hex_color: String,
	kind: int = 0,
	glow: float = 0.0,
	rot: Vector3 = Vector3.ZERO,
	stripe_hex: String = "c9842e",
	vis_range: float = 0.0
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh
	mi.material_override = mat(hex_color, kind, glow, stripe_hex)
	mi.position = pos
	mi.rotation = rot
	mi.scale = size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_range > 0.0:
		mi.visibility_range_end = vis_range
	parent.add_child(mi)
	return mi


func cyl(
	parent: Node3D,
	a: Vector3,
	b: Vector3,
	diameter: float,
	hex_color: String,
	kind: int = 3,
	glow: float = 0.0,
	vis_range: float = 0.0
) -> MeshInstance3D:
	var diff := b - a
	var length := diff.length()
	var mi := MeshInstance3D.new()
	mi.mesh = _cyl_mesh
	mi.material_override = mat(hex_color, kind, glow)
	mi.position = (a + b) * 0.5
	mi.scale = Vector3(diameter, length * 0.5, diameter)
	var up := diff.normalized()
	if absf(up.dot(Vector3.UP)) > 0.99:
		mi.rotation.x = PI if up.y < 0.0 else 0.0
	else:
		var side := Vector3.UP.cross(up).normalized()
		var fwd := side.cross(up).normalized()
		mi.basis = Basis(side, up, fwd)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_range > 0.0:
		mi.visibility_range_end = vis_range
	parent.add_child(mi)
	return mi


func caged_lamp(parent: Node3D, pos: Vector3, color_hex: String, glow: float = 2.0, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation = rot
	parent.add_child(root)
	cyl(root, Vector3(0.0, 0.14, 0.0), Vector3(0.0, 0.24, 0.0), 0.24, "252c2f", 0)
	cyl(root, Vector3(0.0, -0.14, 0.0), Vector3(0.0, 0.14, 0.0), 0.18, color_hex, 6, glow)
	for i in 4:
		var ang := float(i) * PI * 0.5
		var ox := cos(ang) * 0.115
		var oz := sin(ang) * 0.115
		cyl(root, Vector3(ox, -0.16, oz), Vector3(ox, 0.15, oz), 0.022, "20272a", 3)
	cyl(root, Vector3(0.0, -0.17, 0.0), Vector3(0.0, -0.13, 0.0), 0.22, "20272a", 0)
	return root


func hydraulic_piston(parent: Node3D, a: Vector3, b: Vector3, radius: float = 0.16) -> void:
	var mid := a.lerp(b, 0.56)
	cyl(parent, a, mid, radius * 2.0, "343d40", 0)
	cyl(parent, mid - (b - a).normalized() * 0.05, mid + (b - a).normalized() * 0.05, radius * 2.35, "6b3b28", 0)
	cyl(parent, mid, b, radius * 1.15, "9ea6a8", 3)
