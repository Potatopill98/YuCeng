extends Node3D
## Chapter 8 V3 Photorealistic Asset & Atmospheric Horror Pipeline.
## Loads 10 CC0 Poly Haven photogrammetry 1K PBR texture sets & 10 CC0 3D models,
## replaces corridor shell materials with real normal/roughness triplanar shaders,
## builds authentic Escape-the-Backrooms red hospital EXIT lightboxes, and drives
## the chapter-local found-footage bodycam post-process overlay (disabled in soft/cotton).

const PhotorealShader = preload("res://runout/breach/photoreal.gdshader")
const HorrorLensShader = preload("res://runout/breach/horror_lens.gdshader")
const GrimeTex = preload("res://art/fixed/grime.res")

const TEX_BASE := "res://runout/breach/assets/textures/"
const MOD_BASE := "res://runout/breach/assets/models/"

var _tex_cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _mod_cache: Dictionary = {}
var _all_mats: Array[ShaderMaterial] = []

var lens_layer: CanvasLayer
var lens_rect: ColorRect
var lens_mat: ShaderMaterial


func _tex(set_name: String, map_name: String) -> Texture2D:
	var key := set_name + "/" + map_name
	if _tex_cache.has(key):
		return _tex_cache[key]
	var path := TEX_BASE + set_name + "/" + map_name + ".jpg"
	var t: Texture2D = load(path) as Texture2D
	_tex_cache[key] = t
	return t


func material(
	set_name: String,
	tint: Color = Color.WHITE,
	uv_scale: float = 0.42,
	wet: float = 0.25,
	blood: float = 0.0,
	grime_dark: float = 0.45,
	metallic: float = 0.0,
	normal_str: float = 1.18,
	rough_bias: float = 0.0
) -> ShaderMaterial:
	var key := "%s_%s_%.2f_%.2f_%.2f_%.2f_%.2f" % [set_name, tint.to_html(false), uv_scale, wet, blood, grime_dark, metallic]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = PhotorealShader
	m.set_shader_parameter("albedo_tex", _tex(set_name, "diff"))
	m.set_shader_parameter("normal_tex", _tex(set_name, "nor"))
	m.set_shader_parameter("rough_tex", _tex(set_name, "rough"))
	m.set_shader_parameter("grime_tex", GrimeTex)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("normal_strength", normal_str)
	m.set_shader_parameter("rough_bias", rough_bias)
	m.set_shader_parameter("metallic_base", metallic)
	m.set_shader_parameter("wet_amount", wet)
	m.set_shader_parameter("blood_amount", blood)
	m.set_shader_parameter("grime_dark", grime_dark)
	_mat_cache[key] = m
	_all_mats.append(m)
	return m


func spawn_model(
	parent: Node3D,
	model_id: String,
	pos: Vector3,
	rot: Vector3 = Vector3.ZERO,
	sc: Vector3 = Vector3.ONE,
	cast_shadow: bool = false,
	vis_range: float = 52.0
) -> Node3D:
	if not _mod_cache.has(model_id):
		var path := MOD_BASE + model_id + "/" + model_id + ".gltf"
		_mod_cache[model_id] = load(path)
	var packed = _mod_cache[model_id]
	if packed == null:
		return Node3D.new()
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation = rot
	inst.scale = sc
	parent.add_child(inst)
	var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			mi.cast_shadow = shadow_mode
			if vis_range > 0.0:
				mi.visibility_range_end = vis_range
		for ch in cur.get_children():
			stack.append(ch)
	return inst


func make_exit_sign(parent: Node3D, tr: Transform3D, text: String = "EXIT") -> Node3D:
	## Authentic Escape-the-Backrooms Level ! red glowing institutional hospital EXIT box (NOT an arcade banner).
	var root := Node3D.new()
	root.transform = tr
	parent.add_child(root)

	var housing_mat := material("rusty_metal_02", Color("3e4244"), 0.85, 0.0, 0.0, 0.45, 0.55)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.76, 0.28, 0.12)
	box.mesh = bm
	box.material_override = housing_mat
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(box)

	# Glowing crimson institutional acrylic faceplate
	var face := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.68, 0.21, 0.025)
	face.mesh = fm
	face.position = Vector3(0.0, 0.0, 0.058)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("5e0806")
	glow.emission_enabled = true
	glow.emission = Color("ff1e14")
	glow.emission_energy_multiplier = 2.6
	glow.roughness = 0.22
	face.material_override = glow
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 76
	lbl.pixel_size = 0.0022
	lbl.position = Vector3(0.0, 0.0, 0.075)
	lbl.modulate = Color("fff2ec")
	lbl.outline_size = 3
	lbl.outline_modulate = Color("420404")
	lbl.shaded = false
	lbl.double_sided = true
	lbl.visibility_range_end = 48.0
	root.add_child(lbl)

	# Thin ceiling suspension rods
	for sx in [-0.26, 0.26]:
		var rod := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.012
		rm.bottom_radius = 0.012
		rm.height = 0.58
		rm.radial_segments = 6
		rod.mesh = rm
		rod.material_override = housing_mat
		rod.position = Vector3(sx, 0.42, 0.0)
		rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rod)

	return root


func upgrade_world(stage) -> void:
	## Replace corridor geometry MultiMesh surfaces (post art_pass) with true CC0 photogrammetry PBR materials
	## matched distinctly to all 8 horror acts (Hospital Level ! -> Fracture -> Pipes -> Blackout -> Level 0 -> Storm).
	var names: Array = stage.groups.keys()
	var idx := 0
	for node in stage.get_children():
		if not (node is MultiMeshInstance3D):
			continue
		if idx >= names.size():
			break
		var key: String = str(names[idx])
		idx += 1
		var cols: PackedStringArray = key.split(":")
		if cols.size() < 4:
			continue
		var band: int = int(cols[0])
		var role: String = cols[cols.size() - 1]
		if role == "lamp":
			continue
		var m := _zone_material(band, role)
		if m != null:
			node.material_override = m


func _zone_material(band: int, role: String) -> Material:
	match role:
		"f":
			match band:
				0: return material("dirty_tiles", Color("9aa3a0"), 0.46, 0.62, 0.46, 0.50, 0.0, 1.25, -0.05)
				1: return material("dirty_tiles", Color("8a9290"), 0.46, 0.65, 0.52, 0.54, 0.0, 1.25, -0.06)
				2: return material("dirty_concrete", Color("7a7670"), 0.36, 0.52, 0.42, 0.58, 0.0, 1.32)
				3: return material("dirty_concrete", Color("667275"), 0.35, 0.78, 0.16, 0.58, 0.05, 1.30, -0.08)
				4: return material("dirty_concrete", Color("7d736a"), 0.36, 0.54, 0.28, 0.56, 0.0, 1.25)
				5: return material("worn_asphalt", Color("60666c"), 0.38, 0.74, 0.15, 0.65, 0.0, 1.35, -0.08)
				6: return material("dirty_carpet", Color("c9ba80"), 0.52, 0.36, 0.24, 0.52, 0.0, 1.25, 0.10)
				_: return material("worn_asphalt", Color("646c74"), 0.34, 0.94, 0.08, 0.58, 0.0, 1.35, -0.14)
		"wall":
			match band:
				0: return material("peeling_painted_wall", Color("9ea6a2"), 0.38, 0.12, 0.34, 0.54, 0.0, 1.32)
				1: return material("peeling_painted_wall", Color("8f9490"), 0.38, 0.16, 0.44, 0.58, 0.0, 1.36)
				2: return material("dirty_concrete", Color("7e776f"), 0.34, 0.14, 0.32, 0.62, 0.0, 1.35)
				3: return material("dirty_concrete", Color("5e696d"), 0.32, 0.28, 0.10, 0.62, 0.05, 1.38)
				4: return material("dirty_concrete", Color("756d66"), 0.34, 0.18, 0.22, 0.60, 0.0, 1.35)
				5: return material("dirty_concrete", Color("525960"), 0.34, 0.24, 0.18, 0.68, 0.08, 1.38)
				6: return material("decrepit_wallpaper", Color("dfd08e"), 0.44, 0.14, 0.22, 0.48, 0.0, 1.30)
				_: return material("dirty_concrete", Color("58626b"), 0.30, 0.56, 0.0, 0.60, 0.0, 1.40, -0.08)
		"h":
			match band:
				0, 1: return material("ceiling_interior", Color("868b88"), 0.55, 0.0, 0.10, 0.56, 0.0, 1.22)
				6: return material("ceiling_interior", Color("cfc596"), 0.58, 0.0, 0.12, 0.48, 0.0, 1.25)
				_: return material("rusty_corrugated_iron", Color("606669"), 0.44, 0.0, 0.0, 0.60, 0.45, 1.30)
		"siding", "rail", "pipes", "lamp-case", "rim":
			if band == 6 and role == "rim":
				return material("wood_planks_dirt", Color("7c6546"), 0.65, 0.0, 0.12, 0.45, 0.0, 1.15)
			if role == "siding":
				return material("rusty_corrugated_iron", Color("6c7072"), 0.52, 0.12, 0.18 if band <= 2 else 0.0, 0.55, 0.42, 1.25)
			return material("rusty_metal_02", Color("666d70"), 0.62, 0.08, 0.14 if band <= 1 else 0.0, 0.52, 0.58, 1.25)
		"floor-water":
			return material("worn_asphalt", Color("262d32"), 0.45, 1.0, 0.28 if band <= 2 else 0.0, 0.55, 0.0, 0.45, -0.35)
		_:
			return null


func install_lens(stage) -> void:
	lens_layer = CanvasLayer.new()
	lens_layer.name = "Ch08HorrorBodycamLens"
	lens_layer.layer = 0
	stage.add_child(lens_layer)

	lens_rect = ColorRect.new()
	lens_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens_mat = ShaderMaterial.new()
	lens_mat.shader = HorrorLensShader
	lens_rect.material = lens_mat
	lens_rect.visible = false
	lens_layer.add_child(lens_rect)


func update_env(power_loss: float, plush: bool, dread: float, shock: float, blackout: float, pulse: float, active: bool) -> void:
	var pf := 1.0 if plush else 0.0
	for m in _all_mats:
		m.set_shader_parameter("power_loss", power_loss)
		m.set_shader_parameter("plush", pf)
	if lens_rect:
		lens_rect.visible = active
		if active and lens_mat:
			lens_mat.set_shader_parameter("dread", clampf(dread, 0.0, 1.0))
			lens_mat.set_shader_parameter("shock", clampf(shock, 0.0, 1.0))
			lens_mat.set_shader_parameter("blackout", clampf(blackout, 0.0, 1.0))
			lens_mat.set_shader_parameter("pulse", clampf(pulse, 0.0, 1.0))
