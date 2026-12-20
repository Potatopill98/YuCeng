extends RefCounted
## Commercial-grade Ch1-unified presentation for Level 6 telephone dispatch mode.
## Replaces prototype graybox primitives with PBR-shaded facility hardware,
## desktop status lamps (zero glass obstruction), animated single-seat lift,
## volumetric patrol searchlight, live CRT/clipboard sync, and proper NPC acting.
## Strictly presentation-only: never alters host rules, collisions, or wire schema.

var room
var extras: Node3D
var cab_panel: StandardMaterial3D
var cab_light: OmniLight3D
var front_leaves: Array[Node3D] = []
var stop_panel: StandardMaterial3D
var go_panel: StandardMaterial3D
var stop_light: OmniLight3D
var go_light: OmniLight3D
var field_panel: StandardMaterial3D
var field_bulb: OmniLight3D
var scan: SpotLight3D
var scan_pivot: Node3D
var scan_cone_mat: StandardMaterial3D
var scan_lens_mat: StandardMaterial3D
var field_lamps: Array = []
var legacy_fixture_powers: Array[float] = []
var lever: Node3D
var last_answer := -1.
var loose_plug: Node3D
var cable_lamp: StandardMaterial3D
var cable_light: OmniLight3D
var cable_card: Label3D
var last_phase := -1
var last_blackout := false
var npc_yaw := 0.
var mimic_figure: Node3D
var mimic_head: GeometryInstance3D

func _emissive(hex: String, emit: float = 0.0, rough: float = 0.34) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.emission_enabled = true
	m.emission = Color(hex)
	m.emission_energy_multiplier = emit
	return m

func _pbr_box(parent: Node3D, at: Vector3, dim: Vector3, hex: String, k: int = 4, glow: float = 0.0) -> MeshInstance3D:
	var m: MeshInstance3D = room.box(parent, at, dim, hex, k, false, glow)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _enamel_plate(parent: Node3D, at: Vector3, span: float, h: float, txt: String, px: float, yaw: float = 0.0, tint: String = "ede0bc") -> Label3D:
	var n: Node3D = room.root3(parent, at, yaw)
	_pbr_box(n, Vector3.ZERO, Vector3(span, h, 0.044), "7c6644", 4)
	_pbr_box(n, Vector3(0.0, 0.0, 0.018), Vector3(span - 0.04, h - 0.04, 0.016), "172b29", 4)
	for sy in [-1.0, 1.0]:
		_pbr_box(n, Vector3(0.0, sy * (h * 0.5 - 0.02), 0.028), Vector3(span - 0.036, 0.011, 0.008), "a88d5f", 4)
	var card: Label3D = room.label(n, Vector3(0.0, 0.0, 0.036), txt, px, tint, true)
	card.visibility_range_end = 24.0
	return card

func _desk_lamp_unit(parent: Node3D, at: Vector3, plate_txt: String, bulb_mat: StandardMaterial3D) -> OmniLight3D:
	# Sits cleanly ON the Formica counter (y=0.93..1.12), completely below window sightline!
	var n: Node3D = room.root3(parent, at)
	_pbr_box(n, Vector3(0.0, 0.035, 0.0), Vector3(0.24, 0.07, 0.20), "222c2b", 4)
	_pbr_box(n, Vector3(0.0, 0.075, 0.0), Vector3(0.21, 0.018, 0.17), "947b52", 4)
	# Caged indicator jewel housing
	_pbr_box(n, Vector3(0.0, 0.145, -0.02), Vector3(0.14, 0.13, 0.12), "1b2424", 4)
	var lens: MeshInstance3D = _pbr_box(n, Vector3(0.0, 0.145, 0.042), Vector3(0.105, 0.088, 0.022), "ffe2a0", -1, 0.3)
	lens.material_override = bulb_mat
	for sx in [-0.056, 0.056]:
		_pbr_box(n, Vector3(sx, 0.145, 0.052), Vector3(0.012, 0.11, 0.012), "786343", 4)
	# Angled small brass nameplate on the front base
	var tag: Node3D = room.root3(n, Vector3(0.0, 0.038, 0.106))
	tag.rotation.x = -0.32
	_pbr_box(tag, Vector3.ZERO, Vector3(0.21, 0.058, 0.012), "172b29", 4)
	var lbl: Label3D = room.label(tag, Vector3(0.0, 0.0, 0.010), plate_txt, 0.00058, "f0e2be", true)
	lbl.visibility_range_end = 10.0
	var lamp := OmniLight3D.new()
	lamp.omni_range = 1.65
	lamp.omni_attenuation = 1.5
	lamp.light_energy = 0.0
	lamp.position = Vector3(0.0, 0.18, 0.14)
	n.add_child(lamp)
	return lamp

func mount(lvl, b) -> void:
	if extras != null:
		return
	room = lvl
	extras = Node3D.new()
	extras.name = "PhoneDispatchStaging"
	lvl.add_child(extras)
	for lamp in lvl.stage.find_children("*", "OmniLight3D", true, false):
		if lamp.global_position.z < -0.64:
			field_lamps.append(lamp)
			legacy_fixture_powers.append(lamp.light_energy)

	# Keep the built-in overhead enamel placards visible & update their wording for phone mode!
	var overhead_names := ["①   监  控", "左 机  ·  停", "右 机  ·  走", "②   配 线 台"]
	for i in mini(room.signs.size(), overhead_names.size()):
		room.signs[i].show()
		room.signs[i].text = overhead_names[i]
		room.signs[i].modulate = Color("a8f0cf" if i in [0, 2] else "f4d699")
	if room.site_names.size() >= 2:
		room.site_names[0].text = "左 机   ·   停"
		room.site_names[1].text = "右 机   ·   走"
	# Relabel legacy "空台 000" skirt plaque so ZERO text overlaps the right patch box.
	for lbl in lvl.stage.find_children("*", "Label3D", true, false):
		if "空台" in lbl.text:
			lbl.text = "窗 后 配 线  /  报 时 口"
		elif "翻 页" in lbl.text:
			lbl.text = "窗 后 监 控  /  登 记 簿"

	# 1) Authentic Ch1-unified recessed single-seat staff elevator (south wall, x=3.85).
	cab_panel = _emissive("86e8c2", 1.15)
	var cab_root: Node3D = room.root3(extras, Vector3(b.CAB.x, 0.0, 7.82), PI)
	# Outer chamfered dark-steel surround & brushed brass reveal
	for sx in [-1.26, 1.26]:
		_pbr_box(cab_root, Vector3(sx, 1.24, 0.02), Vector3(0.20, 2.48, 0.24), "283536", 4)
		_pbr_box(cab_root, Vector3(sx - signf(sx) * 0.085, 1.24, 0.13), Vector3(0.032, 2.44, 0.04), "9e8356", 4)
	_pbr_box(cab_root, Vector3(0.0, 2.52, 0.02), Vector3(2.74, 0.26, 0.26), "232f30", 4)
	_pbr_box(cab_root, Vector3(0.0, 2.39, 0.14), Vector3(2.54, 0.035, 0.04), "a88d5e", 4)
	# Dark recessed elevator shaft backing
	_pbr_box(cab_root, Vector3(0.0, 1.19, -0.06), Vector3(2.34, 2.38, 0.06), "0d1314", 4)
	# Animated bi-parting ribbed elevator doors
	front_leaves.clear()
	for side in [-1.0, 1.0]:
		var leaf: Node3D = room.root3(cab_root, Vector3(side * 0.56, 0.0, 0.03))
		_pbr_box(leaf, Vector3(0.0, 1.18, 0.0), Vector3(1.10, 2.34, 0.075), "3d5456", 4)
		_pbr_box(leaf, Vector3(0.0, 1.18, 0.042), Vector3(0.94, 2.12, 0.014), "324648", 5)
		_pbr_box(leaf, Vector3(0.0, 0.18, 0.046), Vector3(1.06, 0.28, 0.016), "6b7470", 4)
		_pbr_box(leaf, Vector3(-side * 0.50, 1.18, 0.045), Vector3(0.045, 2.32, 0.022), "1b2425", 4)
		# Small recessed frosted vision slit on each door
		_pbr_box(leaf, Vector3(-side * 0.22, 1.62, 0.046), Vector3(0.18, 0.42, 0.012), "23383b", 4)
		front_leaves.append(leaf)
	# Overhead enamel transom & caged status lamp
	_enamel_plate(cab_root, Vector3(0.0, 2.74, 0.12), 2.26, 0.34, "单 席 电 梯  ·  仅 限 一 人", 0.0021)
	_pbr_box(cab_root, Vector3(0.0, 2.52, 0.155), Vector3(0.42, 0.13, 0.06), "192222", 4)
	var cab_lens: MeshInstance3D = _pbr_box(cab_root, Vector3(0.0, 2.52, 0.19), Vector3(0.30, 0.075, 0.022), "86e8c2", -1, 1.15)
	cab_lens.material_override = cab_panel
	# Brass wall call-button plate on left jamb
	_pbr_box(cab_root, Vector3(1.26, 1.16, 0.155), Vector3(0.13, 0.24, 0.032), "9b8155", 4)
	_pbr_box(cab_root, Vector3(1.26, 1.19, 0.174), Vector3(0.05, 0.05, 0.016), "93edc9", -1, 1.1)
	_pbr_box(cab_root, Vector3(1.26, 1.11, 0.174), Vector3(0.05, 0.05, 0.016), "4d5753", 4)
	# Steel sill plate + restrained painted yellow/cream landing perimeter stripes (no bathmat!)
	_pbr_box(cab_root, Vector3(0.0, 0.008, 0.18), Vector3(2.38, 0.016, 0.26), "495452", 4)
	for sx in [-1.06, 1.06]:
		_pbr_box(cab_root, Vector3(sx, 0.007, 0.94), Vector3(0.065, 0.008, 1.38), "c9a664", 0)
	_pbr_box(cab_root, Vector3(0.0, 0.007, 1.62), Vector3(2.18, 0.008, 0.065), "c9a664", 0)
	cab_light = OmniLight3D.new()
	cab_light.light_color = Color("bfead6")
	cab_light.light_energy = 0.68
	cab_light.omni_range = 3.8
	cab_light.position = Vector3(0.0, 2.42, 0.55)
	cab_root.add_child(cab_light)

	# 2) Desktop bakelite/brass status lamps right beside the left (停) and right (走) phones.
	stop_panel = _emissive("ffb660", 0.18)
	go_panel = _emissive("92f0c8", 0.18)
	stop_light = _desk_lamp_unit(extras, Vector3(b.DESK_STOP.x - 0.52, 0.928, 0.34), "左 机 · 停", stop_panel)
	go_light = _desk_lamp_unit(extras, Vector3(b.DESK_GO.x + 0.52, 0.928, 0.34), "右 机 · 走", go_panel)

	# 3) Right-side brass & steel desktop telephone patch box (replaces floating blocks).
	cable_lamp = _emissive("86e8c2", 0.25)
	var patch: Node3D = room.root3(extras, Vector3(5.10, 0.928, 0.42))
	_pbr_box(patch, Vector3(0.0, 0.19, 0.0), Vector3(1.64, 0.38, 0.34), "263333", 4)
	_pbr_box(patch, Vector3(0.0, 0.39, 0.0), Vector3(1.68, 0.032, 0.38), "8b744d", 4)
	_pbr_box(patch, Vector3(0.0, 0.19, 0.172), Vector3(1.56, 0.32, 0.018), "172a28", 4)
	# Two recessed bakelite jack sockets: left = 窗后 (x=-0.58 => world 4.52), right = 报时 (x=+0.58 => world 5.68)
	for j in 2:
		var lx := -0.58 if j == 0 else 0.58
		_pbr_box(patch, Vector3(lx, 0.135, 0.186), Vector3(0.32, 0.16, 0.022), "9b8155", 4)
		_pbr_box(patch, Vector3(lx, 0.135, 0.198), Vector3(0.24, 0.10, 0.014), "121818", 4)
		room.beam(patch, Vector3(lx, 0.135, 0.18), Vector3(lx, 0.135, 0.225), 0.024, "0a0e0e", 4)
		var jack_lbl: Label3D = room.label(patch, Vector3(lx, 0.282, 0.194), "窗  后" if j == 0 else "报  时", 0.00138, "f2e2bc" if j == 0 else "b9c2b8", true)
		jack_lbl.visibility_range_end = 12.0
	# Caged fault/live jewel lamp right beside the 窗后 jack
	_pbr_box(patch, Vector3(-0.18, 0.16, 0.188), Vector3(0.11, 0.11, 0.035), "1d2626", 4)
	var clens: MeshInstance3D = _pbr_box(patch, Vector3(-0.18, 0.16, 0.208), Vector3(0.078, 0.078, 0.018), "86e8c2", -1, 0.3)
	clens.material_override = cable_lamp
	cable_light = OmniLight3D.new()
	cable_light.light_color = Color("ffb467")
	cable_light.light_energy = 0.0
	cable_light.omni_range = 1.9
	cable_light.position = Vector3(-0.22, 0.24, 0.34)
	patch.add_child(cable_light)
	# Braided patch plug & cord pivoting from the 窗后 socket
	loose_plug = room.root3(patch, Vector3(-0.58, 0.135, 0.22))
	room.beam(loose_plug, Vector3(0.0, 0.0, -0.02), Vector3(0.0, 0.0, 0.08), 0.022, "c29a58", 4)
	room.beam(loose_plug, Vector3(0.0, 0.0, 0.08), Vector3(0.0, -0.10, 0.14), 0.014, "2e2620", 4)
	room.beam(loose_plug, Vector3(0.0, -0.10, 0.14), Vector3(0.04, -0.20, 0.11), 0.012, "2e2620", 4)
	cable_card = room.label(patch, Vector3(-0.58, 0.48, 0.16), "▲  窗后线断开", 0.00175, "ffbe70", true)
	cable_card.visibility_range_end = 14.0
	cable_card.hide()
	if room.signal_bulbs.size() >= 4:
		room.signal_bulbs[1].material_override = _emissive("ffb65c", 1.5)
		room.signal_bulbs[3].material_override = _emissive("ff9c5a", 1.4)

	# 4) Behind-glass industrial wall breaker box (SWITCH_AT = -1.58, 1.04, -11.55)
	var sw: Node3D = room.root3(extras, b.SWITCH_AT)
	_pbr_box(sw, Vector3(0.0, 0.0, -0.06), Vector3(0.36, 0.48, 0.14), "2c3b3a", 4)
	_pbr_box(sw, Vector3(0.0, 0.0, 0.012), Vector3(0.30, 0.42, 0.02), "1a2626", 4)
	_pbr_box(sw, Vector3(0.0, 0.16, 0.026), Vector3(0.08, 0.045, 0.02), "91f0c8", -1, 1.45)
	lever = room.root3(sw, Vector3(0.0, -0.02, 0.03))
	_pbr_box(lever, Vector3(0.0, 0.08, 0.025), Vector3(0.036, 0.22, 0.032), "adb5b0", 4)
	_pbr_box(lever, Vector3(0.0, 0.19, 0.04), Vector3(0.095, 0.048, 0.048), "9e3120", 4)
	_enamel_plate(sw, Vector3(0.0, 0.34, 0.0), 0.56, 0.18, "窗 后 照 明", 0.00135)
	field_bulb = OmniLight3D.new()
	field_bulb.light_color = Color("a8eed0")
	field_bulb.light_energy = 0.45
	field_bulb.omni_range = 3.2
	field_bulb.position = b.SWITCH_AT + Vector3(0.08, 0.28, 0.58)
	extras.add_child(field_bulb)

	# 5) Behind-glass weathered white safety line & oak/steel inspection lectern (FIELD_MARK)
	for i in 9:
		var sx := -1.12 + i * 0.28
		_pbr_box(extras, Vector3(sx, 0.009, b.FIELD_WAIT.z), Vector3(0.21, 0.008, 0.095), "ded6bc", 0, 0.16)
	for sx in [-1.26, 1.26]:
		_pbr_box(extras, Vector3(sx, 0.011, b.FIELD_WAIT.z), Vector3(0.08, 0.012, 0.34), "c9a664", 4)
	field_panel = _emissive("d7e8cf", 0.22)
	var lectern: Node3D = room.root3(extras, Vector3(b.FIELD_MARK.x, 0.0, b.FIELD_MARK.z), PI)
	_pbr_box(lectern, Vector3(0.0, 0.03, 0.0), Vector3(0.54, 0.06, 0.42), "2a3536", 4)
	_pbr_box(lectern, Vector3(0.0, 0.48, 0.0), Vector3(0.11, 0.88, 0.11), "354444", 4)
	var top_tilt: Node3D = room.root3(lectern, Vector3(0.0, 0.94, 0.0))
	top_tilt.rotation.x = -0.34
	_pbr_box(top_tilt, Vector3.ZERO, Vector3(0.58, 0.045, 0.42), "745034", 0)
	_pbr_box(top_tilt, Vector3(0.0, 0.03, 0.0), Vector3(0.42, 0.012, 0.32), "d8cba2", 0)
	_pbr_box(top_tilt, Vector3(0.0, 0.044, -0.14), Vector3(0.14, 0.022, 0.04), "9c8256", 4)
	var mark_lamp: MeshInstance3D = _pbr_box(lectern, Vector3(0.0, 1.12, -0.16), Vector3(0.32, 0.06, 0.08), "d7e8cf", -1, 0.35)
	mark_lamp.material_override = field_panel
	_enamel_plate(lectern, Vector3(0.0, 1.24, -0.14), 0.72, 0.20, "白 线 记 录", 0.00145)

	# 6) Ceiling-mounted industrial patrol searchlight rig + volumetric light cone!
	scan_pivot = room.root3(extras, Vector3(2.9, 3.12, -9.96))
	_pbr_box(scan_pivot, Vector3(0.0, 0.22, 0.0), Vector3(0.16, 0.42, 0.16), "253031", 4)
	scan = SpotLight3D.new()
	scan.light_color = Color("ffc274")
	scan.spot_range = 10.5
	scan.spot_angle = 24.0
	scan.light_energy = 0.0
	scan_pivot.add_child(scan)
	# Housing & glowing lens mounted on scan so it aims physically along the light ray (-Z)
	_pbr_box(scan, Vector3(0.0, 0.0, 0.04), Vector3(0.28, 0.26, 0.44), "2a3536", 4)
	_pbr_box(scan, Vector3(0.0, 0.0, -0.18), Vector3(0.32, 0.30, 0.06), "8c734c", 4)
	scan_lens_mat = _emissive("ffc470", 0.0, 0.18)
	var lens_mesh: MeshInstance3D = _pbr_box(scan, Vector3(0.0, 0.0, -0.215), Vector3(0.24, 0.22, 0.02), "ffc470", -1, 0.0)
	lens_mesh.material_override = scan_lens_mat
	# Subtle translucent sweeping light cone (readable in 820x540 low quality & muted!)
	scan_cone_mat = StandardMaterial3D.new()
	scan_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	scan_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scan_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	scan_cone_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	scan_cone_mat.albedo_color = Color(1.0, 0.76, 0.40, 0.0)
	var cone := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.12
	cmesh.bottom_radius = 1.65
	cmesh.height = 5.4
	cmesh.radial_segments = 16
	cmesh.rings = 1
	cmesh.cap_top = false
	cmesh.cap_bottom = false
	cone.mesh = cmesh
	cone.material_override = scan_cone_mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.position = Vector3(0.0, 0.0, -2.92)
	cone.rotation.x = PI * 0.5
	scan.add_child(cone)

	# 7) Subtle behind-lift mimic apparition (reuses substitute.scn on CUE_MIMIC with the local costume).
	if room.receiver != null and is_instance_valid(room.receiver.figure):
		mimic_figure = room.receiver.figure
		mimic_head = room.receiver.head

func _update_monitors_and_clipboard(b, t: float, soft: bool, danger: float) -> void:
	# Keep the left CRT monitor & clipboard genuinely alive in phone dispatch mode!
	var walking_frac := clampf(inverse_lerp(b.FIELD_START.z, b.MARK_FEET.z, b.npc.z), 0.0, 1.0)
	if room.display:
		room.display.set_shader_parameter("quiet", 1.0 if soft else 0.0)
		room.display.set_shader_parameter("cotton", room.lighting.cotton)
		room.display.set_shader_parameter("sector", 0.0 if not b.blackout else (1.0 if not b.completed else 2.0))
		room.display.set_shader_parameter("walking", walking_frac)
		room.display.set_shader_parameter("reporting", 1.0 if b.phase in [b.APPROACH, b.PASS, b.RETURNING] else 0.0)
		room.display.set_shader_parameter("sweep", danger)
		room.display.set_shader_parameter("takeover", 0.85 if b.phase == b.RETURNING and not soft else 0.0)
		room.display.set_shader_parameter("off", 0.72 if b.phase == b.BROKEN else 0.0)
		room.display.set_shader_parameter("reply", Vector3(1.0 if b.blackout else 0.0, 1.0 if b.phase in [b.WARNING, b.SWEEP] else 0.0, 1.0 if b.phase in [b.CALL, b.CLEAR, b.REPAIRED, b.RETURN_READY] else 0.0))
	if room.ledger:
		room.ledger.text = "窗后调度    |    23:57" if b.phase < b.SIGNED else "早班已到    |    23:58"
	if room.watch_stamp:
		var stamp_txt := "待进电梯"
		var stamp_col := "83ffcd"
		match b.phase:
			b.RIDING, b.RIDING_HOME: stamp_txt = "轿厢交接中"
			b.SWITCH: stamp_txt = "窗后正在熄灯"
			b.CALL: stamp_txt = "右机发「走」"
			b.APPROACH: stamp_txt = "外勤接近白线"
			b.WARNING, b.SWEEP:
				stamp_txt = "巡灯扫过 · 停"
				stamp_col = "ffc681"
			b.CLEAR: stamp_txt = "巡灯已过 · 走"
			b.PASS: stamp_txt = "核验白线记录"
			b.FIRST_DONE: stamp_txt = "白线已确认"
			b.BROKEN:
				stamp_txt = "窗后线断开"
				stamp_col = "ffc681"
			b.REPAIRED: stamp_txt = "线路恢复 · 召回"
			b.RETURNING:
				stamp_txt = "来电先答「到了」"
				stamp_col = "ffc681"
			b.RETURN_READY: stamp_txt = "梯口就位 · 放行"
			b.SIGNING: stamp_txt = "全员南侧签退"
			b.SIGNED: stamp_txt = "早班已签退"
		room.watch_stamp.text = stamp_txt
		room.watch_stamp.modulate = Color(stamp_col)
	# Update the 3 clipboard rows next to the CRT!
	if room.stamped_rows.size() >= 3:
		var rows := [
			"①  窗后熄灯   " + ("印" if b.blackout else "待核"),
			"②  白线确认   " + ("印" if b.completed else "待核"),
			"③  回线签退   " + ("印" if b.phase in [b.SIGNING, b.SIGNED] else "修线" if b.phase == b.BROKEN else "待核"),
		]
		for j in 3:
			room.stamped_rows[j].visible = true
			if room.stamped_rows[j].text != rows[j]:
				room.stamped_rows[j].text = rows[j]
	# Drop the 3 brass counterfoil flags on the printer rack for the 3 milestones!
	if room.counterfoil != null and room.counterfoil.flags.size() >= 3:
		room.counterfoil.flag(0, 1.0 if b.blackout else 0.0)
		room.counterfoil.flag(1, 1.0 if b.completed else 0.0)
		room.counterfoil.flag(2, 1.0 if b.repaired else 0.0)
	# Overhead status bulbs (built into booth top frame, zero window obstruction!)
	var show_stop: bool = b.phase in [b.WARNING, b.SWEEP]
	var show_go: bool = b.phase in [b.CALL, b.CLEAR, b.REPAIRED, b.RETURN_READY]
	var show_wire: bool = b.phase == b.BROKEN
	if room.signal_bulbs.size() >= 4:
		room.signal_bulbs[0].visible = b.phase in [b.SWITCH, b.APPROACH, b.PASS, b.RETURNING]
		room.signal_bulbs[1].visible = show_stop
		room.signal_bulbs[2].visible = show_go
		room.signal_bulbs[3].visible = show_wire
	# Subtle mimic apparition beside the far elevator during CUE_MIMIC.
	if mimic_figure != null and is_instance_valid(mimic_figure):
		var show_mimic: bool = (not soft or room.lighting.cotton) and b.phase == b.RETURNING and b.cue == b.CUE_MIMIC
		var age_m := maxf(0.0, t - b.stamp)
		var alpha := smoothstep(0.18, 0.85, age_m) * (1.0 - smoothstep(2.1, 3.1, age_m)) if show_mimic else 0.0
		mimic_figure.visible = alpha > 0.015
		if mimic_figure.visible:
			mimic_figure.position = Vector3(0.68, 0.0, -12.35)
			if mimic_head:
				mimic_head.rotation = Vector3(-0.04, 0.12 * sin(t * 2.1), -0.14)
			room.receiver.pose(t, alpha * (1.0 if room.lighting.cotton else 0.85))

func step(game, b, dt: float) -> float:
	mount(game.level, b)
	var t: float = game.game.time_passed
	var reduced: bool = room.lighting.reduced or room.lighting.cotton

	# Phase transition spatial foley cues
	if last_phase != b.phase:
		if b.phase == b.RIDING or b.phase == b.RIDING_HOME:
			room.sound("rail_doors", b.CAB, -15.0).pitch_scale = 1.15
		elif b.phase == b.WARNING:
			room.sound("rail_glass", Vector3(2.9, 2.6, -9.96), -16.0).pitch_scale = 0.72
		elif b.phase == b.BROKEN:
			room.sound("punch", b.WIRE_AT, -13.0).pitch_scale = 0.62
		elif b.phase == b.SIGNING:
			room.sound("chime", b.PRINTER, -14.0)
	if b.blackout and not last_blackout:
		room.sound("relay", b.SWITCH_AT, -11.0).pitch_scale = 0.78
	last_blackout = b.blackout

	# Smooth blackout dimming of behind-glass ceiling fixtures
	var full := 0.22 if reduced else 0.085
	for i in field_lamps.size():
		var lamp = field_lamps[i]
		if is_instance_valid(lamp):
			lamp.light_energy = move_toward(lamp.light_energy, legacy_fixture_powers[i] * (full if b.blackout else 1.0), dt * 3.8)
	lever.rotation.x = lerpf(lever.rotation.x, 0.62 if b.blackout else -0.45, minf(1.0, dt * 11.0))

	# Front single-seat elevator door & transom status lamp
	var cab_busy: bool = b.phase != b.BOARD
	var cab_col := Color("ffbd70" if cab_busy else "86e8c2")
	cab_panel.albedo_color = cab_col
	cab_panel.emission = cab_col
	cab_panel.emission_energy_multiplier = 1.55 if b.phase == b.BOARD else 0.75
	cab_light.light_color = cab_col
	cab_light.light_energy = 0.82 if b.phase == b.BOARD else 0.45
	var front_open: float = 1.0 if b.phase in [b.BOARD, b.SIGNING] else 0.0
	for j in front_leaves.size():
		var side := -1.0 if j == 0 else 1.0
		front_leaves[j].position.x = lerpf(front_leaves[j].position.x, side * lerpf(0.56, 0.94, front_open * 0.42), minf(1.0, dt * 5.5))

	# Desktop phone status lamps (below window sill — crystal-clear, never blocking view!)
	var show_stop: bool = b.phase in [b.WARNING, b.SWEEP]
	var show_go: bool = b.phase in [b.CALL, b.CLEAR, b.REPAIRED, b.RETURN_READY]
	var pulse := 1.0 if reduced else (0.85 + 0.15 * sin(t * 7.2))
	stop_panel.emission_energy_multiplier = (2.15 * pulse) if show_stop else 0.12
	go_panel.emission_energy_multiplier = (1.95 * pulse) if show_go else 0.12
	stop_light.light_color = Color("ff9e52")
	stop_light.light_energy = (0.72 * pulse) if show_stop else 0.0
	go_light.light_color = Color("86f0c6")
	go_light.light_energy = (0.62 * pulse) if show_go else 0.0
	field_panel.emission_energy_multiplier = 1.45 if b.phase == b.PASS else 0.14

	# Sweeping patrol searchlight + volumetric cone
	var danger := 0.0
	var age := maxf(0.0, t - b.stamp)
	if show_stop:
		var sweep: float = clampf(age / b.SWEEP_SECONDS, 0.0, 1.0) if b.phase == b.SWEEP else 0.0
		var aim_x: float = lerpf(1.65, -1.85, sweep) if b.phase == b.SWEEP else lerpf(2.35, 1.65, clampf(age / b.WARN_SECONDS, 0.0, 1.0))
		scan.look_at(Vector3(aim_x, 0.15, -9.85), Vector3.UP)
		danger = 0.42 if b.phase == b.WARNING else 0.85
	var beam_power: float = move_toward(scan.light_energy, danger * (2.2 if reduced else 4.6), dt * 5.5)
	scan.light_energy = beam_power
	var beam_norm := clampf(beam_power / 3.5, 0.0, 1.0)
	scan_lens_mat.emission_energy_multiplier = beam_norm * 2.4
	scan_cone_mat.albedo_color = Color(1.0, 0.72, 0.34, beam_norm * (0.11 if reduced else 0.20))

	# Patch box fault state & dangling braided plug
	var broken: bool = b.phase == b.BROKEN
	cable_card.visible = broken
	var wire_col := Color("ffad5c" if broken else "86e8c2")
	cable_lamp.albedo_color = wire_col
	cable_lamp.emission = wire_col
	cable_lamp.emission_energy_multiplier = (2.2 * pulse) if broken else 0.25
	cable_light.light_energy = (0.75 * pulse) if broken else 0.0
	loose_plug.rotation.x = lerpf(loose_plug.rotation.x, 1.05 if broken else 0.0, minf(1.0, dt * 8.0))
	loose_plug.position.y = lerpf(loose_plug.position.y, 0.05 if broken else 0.145, minf(1.0, dt * 8.0))
	loose_plug.position.z = lerpf(loose_plug.position.z, 0.28 if broken else 0.22, minf(1.0, dt * 8.0))

	# Booth lighting & atmosphere
	room.env.ambient_light_energy = 0.22 if room.lighting.cotton else 0.125
	room.env.tonemap_exposure = room.lighting.brightness * (1.0 - danger * (0.05 if reduced else 0.14))
	room.lighting.alarm = danger
	room.backlight.light_energy = move_toward(room.backlight.light_energy, 1.95 if b.phase == b.SIGNING else 1.15, dt * 2.0)

	_update_monitors_and_clipboard(b, t, reduced, danger)

	# Far elevator leaves + properly oriented behind-glass NPC operator!
	var close := 1.0 if b.phase in [b.RIDING, b.RIDING_HOME] else 0.0
	for j in 2:
		room.lift_leaf[j].position.x = lerpf(room.lift_leaf[j].position.x, (j * 2.0 - 1.0) * lerpf(1.96, 0.692, close), minf(dt * 6.0, 1.0))
		room.operators[j].visible = j == 0 and b.occupant < 0 and b.phase not in [b.BOARD, b.RIDING, b.RIDING_HOME, b.SIGNING, b.SIGNED]
	if room.operators[0].visible:
		var op = room.operators[0]
		var prev_pos: Vector3 = op.position
		op.position = b.npc
		# Correct facing! Worker faces +Z at yaw=0 and -Z at yaw=PI.
		var target_yaw := 0.0
		match b.phase:
			b.SWITCH: target_yaw = -PI * 0.42
			b.RETURNING: target_yaw = PI
			b.RETURN_READY: target_yaw = 0.0
			_: target_yaw = 0.0
		var move_vec: Vector3 = b.npc - prev_pos
		if Vector2(move_vec.x, move_vec.z).length_squared() > 0.00001:
			target_yaw = atan2(move_vec.x, move_vec.z)
		npc_yaw = lerp_angle(npc_yaw, target_yaw, minf(1.0, dt * 9.0))
		op.rotation.y = npc_yaw
		var age_cmd: float = t - b.cue_at
		var answers: bool = b.cue in [b.CUE_GO, b.CUE_STOP]
		if answers and age_cmd > 0.21 and age_cmd < 0.56 and b.cue_at != last_answer:
			last_answer = b.cue_at
			room.sound("relay", b.npc + Vector3.UP * 1.18, -14.0)
		var crouched: float = 0.44 if (b.phase in [b.WARNING, b.SWEEP] and b.cue == b.CUE_STOP) else 0.0
		op.head_tilt = -0.22 if (answers and age_cmd > 0.18 and age_cmd < 0.85) else (0.16 if show_stop else 0.0)
		# Keep the operator's flashlight ON after blackout so they remain atmospheric & readable through the glass!
		op.beam_light.visible = b.blackout and not (show_stop and crouched > 0.2)
		op.lens_mat.set_shader_parameter("powered", 0.85 if op.beam_light.visible else 0.0)
		op.animate(dt, room, false, false, 0.0, crouched)
		if b.phase == b.SWITCH and b.npc.distance_to(b.NPC_LIGHT_START) < 0.55:
			op.turn("ArmR", -0.68, -0.12, -0.15)
			op.turn("ElbowR", -0.75)
		elif answers and age_cmd > 0.18 and age_cmd < 0.86:
			op.turn("ArmR", -0.44, -0.16, -0.15)
			op.turn("ElbowR", -1.06)

	last_phase = b.phase
	game.keeper.hide()
	return danger * (0.20 if reduced else 0.52)
