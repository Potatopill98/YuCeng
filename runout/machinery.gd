extends Node3D
## Chapter 8 V3 Photorealistic Industrial & Hospital Machinery (760m).
## Zero arcade tutorial signboards, zero neon Mario-Kart floor arrows.
## Every vault obstacle uses real CC0 photo-scanned 3D models (old_bed_frame,
## industrial_storage_cart, Barrel_01, concrete_road_barrier, mounted_fluorescent_lights,
## caged_hanging_light, flood_lights) and real CC0 photogrammetry PBR textures.

const R = preload("res://runout/service.gd")
const Plate = preload("res://office/maintenance_plate.gd")
const INK = "161c1e"
const IRON = "495052"
const PALE = "8b9294"
const YELLOW = "c4842c"
const BLUE = "5894b8"
const RED = "c92a1d"
const OPEN = "58b09a"

var stage
var lock = []
var lock_bolts = []
var lock_beacons = []
var cart_trusses = []
var pipe_rigs = []
var fans = []
var vanes = []
var stripes = []
var belt_crates = []
var boards = []
var pads = []
var stamp: Label3D
var door_sign
var fan_house
var tread: Node3D
var tread_ring
var tread_light: OmniLight3D
var bleed_nodes = []
var bleed_steam = []
var bleed_signs = []
var mute_light: OmniLight3D
var sources := {}
var hit := {}
var epoch := -2.0


func point(d):
	var f = stage.track.at(d + .2) - stage.track.at(d - .2)
	var n = Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), stage.track.at(d))
	add_child(n)
	return n


func part(parent, pos, size, col, glow = 0., kind = 0):
	return stage.pbr.box(parent, pos, size, col, kind, glow)


func obstacle(parent, center, size):
	var body = AnimatableBody3D.new()
	body.sync_to_physics = false
	parent.add_child(body)
	body.position = center
	stage.plant.solid(body, Transform3D.IDENTITY, size)
	return body


func _make_steam_particle(dir: Vector3, extents: Vector3, tint: Color, amount: int = 120) -> GPUParticles3D:
	var sp := GPUParticles3D.new()
	sp.amount = amount
	sp.lifetime = .62
	sp.local_coords = true
	sp.visibility_aabb = AABB(Vector3(-3., -1., -4.), Vector3(6., 3., 8.))
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = extents
	mat.direction = dir
	mat.gravity = Vector3(0., .45, 0.)
	mat.spread = 14.
	mat.initial_velocity_min = 2.2
	mat.initial_velocity_max = 4.6
	mat.scale_min = .42
	mat.scale_max = 1.45
	mat.color = tint
	sp.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(.88, .88)
	var fuzz := GradientTexture2D.new()
	fuzz.width = 64
	fuzz.height = 64
	fuzz.fill = GradientTexture2D.FILL_RADIAL
	fuzz.fill_from = Vector2(.5, .5)
	fuzz.fill_to = Vector2(1.0, .5)
	fuzz.gradient = Gradient.new()
	fuzz.gradient.colors = PackedColorArray([Color(1., 1., 1., .72), Color(1., 1., 1., .26), Color(1., 1., 1., 0.)])
	fuzz.gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.albedo_color = tint
	smat.albedo_texture = fuzz
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = smat
	sp.draw_pass_1 = quad
	return sp


func build(owner):
	stage = owner
	for i in R.CARTS.size():
		build_cart_at(R.CARTS[i], i)
	for i in R.PIPES.size():
		build_pipe_at(R.PIPES[i], i)
	build_tread()
	build_lock()
	build_fans()
	for i in R.BELTS.size():
		build_belt_at(R.BELTS[i], i)
	build_mute()
	for i in R.BLEEDS.size():
		build_bleed_at(R.BLEEDS[i], i)
	build_seal()
	var bus = stage.audio_pass
	if bus and not bus.disabled:
		for pos in [R.LOCK, R.FAN, R.SEAL] + R.BLEEDS:
			sources[pos] = bus.point("Mach_%d" % int(pos), 8., 22., -11.)


func build_tread():
	var middle:float=(R.TREAD_IN+R.TREAD_OUT)*.5
	var p = point(middle)
	tread = stage.root3(p, Vector3(-1.26, 0., 0.))
	# Authentic recessed industrial foot-switch plate (no glowing neon runway arrows!)
	part(tread, Vector3(0., .018, 0.), Vector3(1.52, .036, 3.65), INK, 0., 0)
	tread_ring = part(tread, Vector3(0., .044, 0.), Vector3(1.24, .032, 3.15), IRON, 0., 2)
	part(tread, Vector3(0., .054, 1.56), Vector3(1.06, .016, .06), YELLOW, .75, 6)
	tread_light = OmniLight3D.new()
	tread_light.position = Vector3(0., 1.15, 0.)
	tread_light.light_color = Color("d98c44")
	tread_light.omni_range = 4.2
	tread_light.light_energy = .55
	tread_light.shadow_enabled = false
	tread.add_child(tread_light)
	# Quiet weathered maintenance plate only (not an arcade billboard)
	var approach = point(middle - 3.0)
	stamp = Plate.install(approach, Vector3(0., 2.75, 0.), 0, "P-08", "左踏板 / 闸前 E", 2.85)


func build_bleed_at(b_pos: float, bi: int):
	var p = point(b_pos)
	var low_ceil: bool = (stage.track.band(b_pos) == 6)
	var y_sign: float = 2.65 if low_ceil else 2.75
	var ind: Label3D = Plate.install(p, Vector3(0., y_sign, 3.39), 0, "V-%02d" % (8 + bi * 2), "", 2.75)
	bleed_signs.append(ind)
	var manifold = Node3D.new()
	p.add_child(manifold)
	# Heavy corroded flanged industrial steam manifold
	stage.pbr.cyl(manifold, Vector3(-2.30, 1.72, -3.55), Vector3(-2.30, 1.72, 3.55), .48, IRON, 3)
	for z in [-2.6, 0., 2.6]:
		stage.pbr.cyl(manifold, Vector3(-2.30, 1.72, z - .12), Vector3(-2.30, 1.72, z + .12), .58, INK, 0)
		stage.pbr.cyl(manifold, Vector3(-2.30, 1.72, z), Vector3(-1.32, 1.58, z), .24, IRON, 3)
		stage.pbr.box(manifold, Vector3(-1.26, 1.56, z), Vector3(.14, .26, .26), INK, 0)
	var sp := _make_steam_particle(Vector3(1., -.05, 0.), Vector3(.08, .22, 3.35), Color(.82, .88, .92, .44), 210)
	sp.position = Vector3(-1.18, 1.55, 0.)
	manifold.add_child(sp)
	bleed_nodes.append(manifold)
	bleed_steam.append(sp)


func build_cart_at(d: float, idx: int):
	var p = point(d)
	var rw = stage.real_world
	# Authoritative waist-high vault barrier (top 0.50m < 0.663m player jump apex -> silky SPACE vault!)
	var b = obstacle(p, Vector3.UP * .25, Vector3(4.78, .50, .92))
	var mattress_mat: Material = rw.material("dirty_carpet", Color("c8c6bc"), 0.72, 0.08, 0.72, 0.45, 0.0, 1.1) if rw else null

	if rw:
		if idx == 0:
			# 41m Act 1 (Escape the Backrooms Level ! Hospital): Overturned rusty hospital bed + stained mattress + cart!
			rw.spawn_model(b, "old_bed_frame", Vector3(-0.78, -0.20, 0.06), Vector3(0.0, PI * 0.46, 0.14), Vector3(0.95, 0.54, 1.04), true)
			var mat_m := MeshInstance3D.new()
			var mb := BoxMesh.new()
			mb.size = Vector3(1.92, 0.24, 0.84)
			mat_m.mesh = mb
			mat_m.material_override = mattress_mat
			mat_m.position = Vector3(-0.78, 0.12, 0.06)
			mat_m.rotation = Vector3(0.14, 0.04, 0.06)
			mat_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			b.add_child(mat_m)
			rw.spawn_model(b, "industrial_storage_cart", Vector3(1.18, 0.12, -0.04), Vector3(0.0, 0.22, -1.46), Vector3(0.58, 0.52, 0.62), true)
			rw.spawn_model(p, "fire_alarm", Vector3(-2.36, 1.48, 2.2), Vector3(0.0, PI * 0.5, 0.0), Vector3.ONE * 1.4)
			var lamp_hang = Node3D.new()
			lamp_hang.position = Vector3(-0.2, 3.55, -1.25)
			p.add_child(lamp_hang)
			rw.spawn_model(lamp_hang, "mounted_fluorescent_lights", Vector3.ZERO, Vector3(0.08, 0.15, -0.18), Vector3(1.6, 1.4, 1.4))
			cart_trusses.append([lamp_hang, d])
		elif idx == 1:
			# 464m Act 4 (Substation Approach): Tipped industrial cart + spilled rusted explosive barrels!
			rw.spawn_model(b, "industrial_storage_cart", Vector3(-0.82, 0.12, 0.0), Vector3(0.0, -0.18, 1.42), Vector3(0.76, 0.54, 0.64), true)
			rw.spawn_model(b, "Barrel_01", Vector3(0.68, 0.04, 0.08), Vector3(0.0, 0.4, PI * 0.5), Vector3(0.92, 0.92, 0.92), true)
			rw.spawn_model(b, "Barrel_01", Vector3(1.48, 0.04, -0.10), Vector3(0.0, -0.3, PI * 0.5), Vector3(0.92, 0.92, 0.92), true)
			var truss = Node3D.new()
			truss.position = Vector3(0., 3.65, -1.5)
			p.add_child(truss)
			rw.spawn_model(truss, "caged_hanging_light", Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.12), Vector3.ONE * 1.15)
			cart_trusses.append([truss, d])
		elif idx == 2:
			# 606m Act 5 (Warped Level 0 Backrooms): Twisted iron hospital beds + stained mattresses jammed across yellow carpet!
			rw.spawn_model(b, "old_bed_frame", Vector3(-0.88, -0.20, 0.05), Vector3(0.0, PI * 0.52, -0.12), Vector3(0.95, 0.54, 1.02), true)
			rw.spawn_model(b, "old_bed_frame", Vector3(1.12, -0.20, -0.06), Vector3(0.0, PI * 0.44, 0.14), Vector3(0.88, 0.52, 0.96), true)
			for mx in [-0.88, 1.12]:
				var mm := MeshInstance3D.new()
				var mb2 := BoxMesh.new()
				mb2.size = Vector3(1.85, 0.22, 0.80)
				mm.mesh = mb2
				mm.material_override = mattress_mat
				mm.position = Vector3(mx, 0.12, 0.0)
				mm.rotation = Vector3(-0.08, 0.06, 0.05)
				b.add_child(mm)
			var truss = Node3D.new()
			truss.position = Vector3(0., 2.98, -1.35)
			p.add_child(truss)
			rw.spawn_model(truss, "mounted_fluorescent_lights", Vector3.ZERO, Vector3(0.12, 0.0, 0.24), Vector3(1.8, 1.5, 1.5))
			cart_trusses.append([truss, d])
		else:
			# 698m Act 6 (Storm Viaduct): Real shattered concrete road barriers!
			rw.spawn_model(b, "concrete_road_barrier", Vector3(-1.35, -0.25, 0.0), Vector3(0.0, 0.08, 0.0), Vector3(1.05, 0.66, 0.92), true)
			rw.spawn_model(b, "concrete_road_barrier", Vector3(0.35, -0.25, 0.06), Vector3(0.0, -0.06, 0.0), Vector3(1.05, 0.66, 0.92), true)
			rw.spawn_model(b, "concrete_road_barrier", Vector3(1.82, -0.25, -0.04), Vector3(0.0, 0.14, 0.0), Vector3(0.85, 0.66, 0.92), true)
	else:
		stage.pbr.box(b, Vector3.ZERO, Vector3(4.64, .48, .88), IRON, 2)

	# Low practical worklight/spill illuminating the obstacle naturally (NOT neon arcade strips!)
	var spill := OmniLight3D.new()
	spill.position = Vector3(0.0, 1.45, 1.15)
	spill.light_color = Color("d45036") if idx in [0, 1] else (Color("e0d494") if idx == 2 else Color("8cb2d8"))
	spill.omni_range = 5.6
	spill.omni_attenuation = 1.35
	preload("res://runout/breach/finishes.gd").new(stage,b,"RubRail").bumper()
	spill.light_energy = 1.26
	spill.shadow_enabled = false
	p.add_child(spill)


func build_pipe_at(d: float, idx: int):
	var p = point(d)
	var low_ceil: bool = (stage.track.band(d) == 6)
	# Dynamic ruptured pipe settles dead-level at y=2.34 (bottom face 1.47m > 1.29m crouching player).
	var p_body = obstacle(p, Vector3.UP * 2.34, Vector3(4.83, 1.74, .85))
	for i in 2:
		var y = -.47 + i * .82
		stage.pbr.cyl(p_body, Vector3(-2.38, y, 0.), Vector3(2.38, y, 0.), .78, "56463b" if idx != 0 else "4a5558", 3)
		for sx in [-1.55, 0., 1.55]:
			stage.pbr.cyl(p_body, Vector3(sx - .10, y, 0.), Vector3(sx + .10, y, 0.), .88, IRON, 0)
	# Thick billowing scalding steam venting from the upper rupture (gap below stays clear & readable)
	var p_steam := _make_steam_particle(Vector3(1., -.02, .12), Vector3(.08, .12, .16), Color(.82, .88, .92, .42), 145)
	p_steam.position = Vector3(-1.35, -.42, .22)
	p_body.add_child(p_steam)
	# Subtle warm/cold floor-level spill light BEHIND the low pipe so the silhouette of the crawl opening pops naturally!
	var under_glow := OmniLight3D.new()
	under_glow.position = Vector3(0.0, 0.55, -1.65)
	under_glow.light_color = Color("d88a48") if idx != 1 else Color("7cb4dc")
	under_glow.omni_range = 5.4
	under_glow.omni_attenuation = 1.4
	preload("res://runout/breach/finishes.gd").new(stage,p_body,"JointBands").sleeve()
	under_glow.light_energy = 1.58
	under_glow.shadow_enabled = false
	p.add_child(under_glow)
	pipe_rigs.append([p_body, p_steam, d, low_ceil])


func build_lock():
	var p = point(R.LOCK)
	var rw = stage.real_world
	# Quiet weathered indicator stencil (compatible with drive())
	door_sign = stage.label(p, Vector3(0., 3.16, .28), "LOCKED", .0026, "c93224", true)
	door_sign.visibility_range_end = 24.
	for s in [-1, 1]:
		var leaf = obstacle(p, Vector3(1.2 * s, 1.46, 0), Vector3(2.4, 2.92, .33))
		stage.pbr.box(leaf, Vector3.ZERO, Vector3(2.4, 2.92, .30), IRON, 2)
		for y in [-.95, 0., .95]:
			stage.pbr.box(leaf, Vector3(0, y, .16), Vector3(1.78, .68, .06), INK, 0)
		stage.pbr.box(leaf, Vector3(-.43 * s, .01, .23), Vector3(.28, .64, .16), "4a221c", 0)
		var bolt = stage.pbr.cyl(leaf, Vector3(-1.28 * s, .01, .23), Vector3(-.76 * s, .01, .23), .15, "9ea6a8", 3)
		lock_bolts.append([bolt, s])
		lock.append(leaf)
		var beacon = stage.root3(p, Vector3(s * 1.85, 3.12, .36))
		if rw:
			rw.spawn_model(beacon, "caged_hanging_light", Vector3(0., 0.35, 0.), Vector3.ZERO, Vector3.ONE * 0.72)
		else:
			stage.pbr.caged_lamp(beacon, Vector3.ZERO, RED, 1.8)
		lock_beacons.append(beacon)


func build_fans():
	fan_house = point(259.)
	for z in [-3., 1.8, 5.]:
		var hub = stage.root3(fan_house, Vector3(2.1, 1.53, z))
		stage.pbr.box(hub, Vector3(.15, 0, 0), Vector3(.28, 2.72, 2.72), INK, 0)
		stage.pbr.cyl(hub, Vector3(-.05, 0, 0), Vector3(.14, 0, 0), 2.45, "2b3235", 3)
		var rotor = Node3D.new()
		hub.add_child(rotor)
		stage.pbr.cyl(rotor, Vector3(-.16, 0, 0), Vector3(.14, 0, 0), .58, "424a4c", 3)
		for i in 8:
			var angle = TAU * i / 8.
			var blade = stage.root3(rotor, Vector3.ZERO)
			blade.rotation.x = angle
			stage.pbr.box(blade, Vector3(0, .72, 0), Vector3(.08, 1.02, .36), "545e60", 3, 0., Vector3(.28, 0., 0.))
		for i in 7:
			stage.pbr.cyl(hub, Vector3(-.16, -1.32, (i - 3) * .375), Vector3(-.16, 1.32, (i - 3) * .375), .045, IRON, 3)
		for ry in [-.95, 0., .95]:
			stage.pbr.cyl(hub, Vector3(-.16, ry, -1.28), Vector3(-.16, ry, 1.28), .045, INK, 3)
		fans.append(rotor)
		for y in [1.02, 2.28]:
			var tail = stage.root3(hub, Vector3(-.2, y - 1.53, .42))
			for j in 4:
				var flag = part(tail, Vector3(-.105 - j * .204, 0., 0.), Vector3(.209, .055, .018), PALE, .15, 0)
				vanes.append([flag, j, z + y])


func build_belt_at(d: float, _bi: int):
	var p = point(d)
	var rw = stage.real_world
	# Grimy industrial steel sorting arches (no glowing arcade header!)
	for gz in [-4.8, 0., 4.8]:
		for sx in [-2.18, 2.18]:
			part(p, Vector3(sx, 1.48, gz), Vector3(.18, 2.96, .22), IRON, 0., 0)
		part(p, Vector3(0., 2.92, gz), Vector3(4.54, .20, .24), INK, 0., 0)
		part(p, Vector3(1.02, 2.80, gz + .11), Vector3(.95, .055, .04), OPEN, .75, 6)
		part(p, Vector3(-1.02, 2.80, gz + .11), Vector3(.95, .055, .04), RED, .85, 6)
	for s in [-1, 1]:
		var deck = stage.root3(p, Vector3(1.01 * s, 0., 0.))
		# Grimy vulcanized rubber belt deck
		part(deck, Vector3(0, .036, 0), Vector3(1.88, .05, 16.5), "222628", 0., 5)
		for side in [-1, 1]:
			part(deck, Vector3(.93 * side, .062, 0), Vector3(.055, .038, 16.5), IRON, 0., 0)
		# Muted painted industrial directional marks (NO glowing neon disco floor!)
		var col = OPEN if s > 0 else RED
		for i in 12:
			var a = stage.root3(deck, Vector3(0, .072, (i - 5.5) * 1.38))
			for k in [-1, 1]:
				var bar = part(a, Vector3(.24 * k, 0, 0), Vector3(.62, .014, .10), col, .32, 6)
				bar.rotation.y = .48 * k * s
			stripes.append([a, s, (i - 5.5) * 1.38])
	for ci in 3:
		var crate = stage.root3(p, Vector3(-1.02, .22, -6. + ci * 5.2))
		if rw:
			rw.spawn_model(crate, "Barrel_01", Vector3(0., -0.18, 0.), Vector3(0., ci * 1.1, 0.), Vector3(0.65, 0.65, 0.65))
		else:
			part(crate, Vector3.ZERO, Vector3(.64, .36, .76), IRON, 0., 0)
		belt_crates.append([crate, -6. + ci * 5.2, d])


func build_mute():
	var p = point(414.5)
	# Dread-silence blood-stained acoustic damping bay
	part(p, Vector3(0, .022, 0), Vector3(3.15, .038, 7.6), "242120", 0., 5)
	for z in [-3.4, -1.7, 0., 1.7, 3.4]:
		part(p, Vector3(0., 3.72, z), Vector3(4.52, .18, .28), INK, 0., 0)
	mute_light = OmniLight3D.new()
	mute_light.position = Vector3(0., 3.1, 0.)
	mute_light.light_color = Color("968a78")
	mute_light.omni_range = 8.0
	mute_light.light_energy = .28
	mute_light.shadow_enabled = false
	p.add_child(mute_light)


func build_seal():
	var p = point(R.SEAL)
	# Heavy nailed rotting weathered timber planks (real wood_planks_dirt CC0 texture, zero arcade text!)
	for i in 8:
		var s = -1 if i % 2 == 0 else 1
		var row = i / 2
		var board = obstacle(p, Vector3(1.16 * s, .33 + row * .58, 0), Vector3(2.38, .48, .15))
		stage.pbr.box(board, Vector3.ZERO, Vector3(2.38, .48, .14), "8a6d4b", 4)
		stage.pbr.box(board, Vector3(1.06 * s, 0., .08), Vector3(.12, .42, .05), IRON, 0)
		stage.pbr.box(board, Vector3(-1.05 * s, 0., .08), Vector3(.16, .46, .04), "2a2520", 0)
		boards.append([board, Vector3(1.16 * s, .33 + row * .58, 0), s, row])
	# Warm extraction light bleeding dramatically through the cracks between planks!
	var crack_light := OmniLight3D.new()
	crack_light.position = Vector3(0.0, 1.35, -1.8)
	crack_light.light_color = Color("f0c482")
	crack_light.omni_range = 10.0
	crack_light.light_energy = 1.9
	crack_light.shadow_enabled = false
	p.add_child(crack_light)


func drive(rule, clock):
	var open = 0. if rule.released < 0. else smoothstep(0., .72, maxf(0., clock - rule.released))
	for i in 2:
		var s = -1 if i == 0 else 1
		lock[i].position.x = (1.2 + open * 1.15) * s
		if i < lock_bolts.size():
			lock_bolts[i][0].position.x = (-1.02 - open * .44) * s
	var pad_lit = rule.released >= 0.
	if tread_light:
		tread_light.light_color = Color("62c8a8" if pad_lit else "d98c44")
		tread_light.light_energy = 1.35 if pad_lit else .55
	var legend = "已放行 / 通过" if pad_lit else "左踏板 / 闸前 E"
	if stamp and stamp.text != legend:
		stamp.text = legend
	if door_sign:
		door_sign.text = "OPEN" if open > .66 else "LOCKED"
		door_sign.modulate = Color("6cd4b2" if open > .66 else "c93224")

	# Dynamic ruptured steam pipes slam down cleanly to y=2.34 as runner approaches
	var front: float = maxf(0., rule.front) if rule.phase == R.FLEE else 0.
	for pr in pipe_rigs:
		var p_body = pr[0]
		var p_steam = pr[1]
		var pd: float = pr[2]
		var low_c: bool = pr[3]
		var drop_u: float = smoothstep(pd - 16., pd - 9.5, front) if rule.phase == R.FLEE else 0.
		var rest_y: float = 2.72 if low_c else 3.24
		p_body.position.y = lerpf(rest_y, 2.34, drop_u * drop_u)
		p_body.rotation.z = sin(drop_u * PI) * .065
		if p_steam:
			var active_steam: bool = rule.phase == R.FLEE and drop_u > .25
			if p_steam.emitting != active_steam:
				p_steam.emitting = active_steam
			p_steam.speed_scale = 0. if stage.sound_paused else 1.

	# Overhead hanging fixtures tilt/drop sharply as runner nears vault barriers
	for ct in cart_trusses:
		var truss = ct[0]
		var cd: float = ct[1]
		var ct_u: float = smoothstep(cd - 14., cd - 8., front) if rule.phase == R.FLEE else 0.
		truss.position.y = lerpf(3.55, 2.86, ct_u * ct_u)
		truss.rotation.z = lerpf(0., -.24, ct_u)

	var gust = rule.lane(0)
	fan_house.scale.x = gust
	for i in fans.size():
		fans[i].rotation.x = clock * (7.2 + i * 1.1)
	for v in vanes:
		v[0].rotation.y = sin(clock * 11. + v[2] + v[1] * .82) * (.18 + v[1] * .12)

	for bi in bleed_nodes.size():
		var dir_b = rule.lane(1 if bi == 0 else 3)
		bleed_nodes[bi].scale.x = dir_b
		var bs = bleed_steam[bi]
		if bs:
			var show_s: bool = rule.phase == R.FLEE
			if bs.emitting != show_s:
				bs.emitting = show_s
			bs.speed_scale = 0. if stage.sound_paused else 1.
		if bi < bleed_signs.size():
			var side_txt = "右侧通行" if dir_b > 0 else "左侧通行"
			if bleed_signs[bi].text != side_txt:
				bleed_signs[bi].text = side_txt

	var belt_dir = rule.lane(2)
	for s in stripes:
		s[0].position.z = wrapf(s[2] - clock * 4.5 * s[1] * belt_dir, -8.25, 8.25)
	for bc in belt_crates:
		bc[0].position.z = wrapf(bc[1] + clock * 4.5 * belt_dir, -7.8, 7.8)
		bc[0].position.x = -1.02 * belt_dir

	var smash = 0. if rule.broken < 0. else smoothstep(0., .44, maxf(0., clock - rule.broken))
	for a in boards:
		var board = a[0]
		var home = a[1]
		var s = a[2]
		var row = a[3]
		board.position = home + Vector3(s * smash * (.76 + row * .16), smash * (.36 + row * .18), -smash * (2.6 + row * .45))
		board.rotation = Vector3(-smash * (.45 + row * .22), s * smash * 1.18, s * smash * .48)
		board.collision_layer = 0 if rule.broken >= 0. else 1
		board.visible = smash < .99
	for i in lock_beacons.size():
		if not pad_lit:
			lock_beacons[i].rotation.y = clock * 4.2 + float(i) * PI


func cues(b, d, t):
	if sources.is_empty() or stage.sound_paused:
		return
	if epoch != b.opened:
		hit.clear()
		epoch = b.opened
		for p in sources.values():
			p.stop()
	if b.phase != R.FLEE:
		return
	for pos in sources:
		if hit.has(pos):
			continue
		var event = b.released if pos == R.LOCK else b.broken if pos == R.SEAL else -2.
		var near = pos - d > 0. and pos - d < (13. if pos == R.FAN else 9.)
		if event == -2. and not near:
			continue
		if event != -2. and (event < 0. or t - event > .75):
			continue
		hit[pos] = true
		var audio = stage.audio_pass
		var clip = "case_break" if pos == R.SEAL else "gate_slam" if pos == R.LOCK else "screed"
		var pitch = .86 if pos in R.BLEEDS else .68 if pos == R.FAN else .81 if pos == R.SEAL else 1.03
		var source = stage.track.at(pos if pos != R.FAN else 259.) + Vector3.UP * 1.32
		audio.one(sources[pos], audio.get_clip(clip), source, (-16. if stage.lighting.reduced else -11.), pitch)
