extends Node3D
## Chapter 8 V3 Photorealistic Horror Choreography, Extreme Map Deformations,
## Nightmare Encounters (Doorway Stalkers, Smilers, Ceiling Crawlers, Blinking Stalker,
## Capture Jumpscare), and 13 Cinema-Grade Horror SFX.

const Rules = preload("res://runout/service.gd")
const NightmareActors = preload("res://runout/breach/nightmare_actors.gd")

const CORNER_STATIONS := [50., 100., 160., 225., 295., 360., 425., 475., 515., 595., 635., 710.]
const CORNER_HAS_FORK := [true, false, true, false, false, true, false, true, false, true, false, false]

const INK := "14191b"
const STEEL := "454c4e"
const RED := "d92218"

var stage
var nightmare := NightmareActors.new()
var plush := preload("res://runout/breach/plush_cast.gd").new()
var clips: Dictionary = {}
var voice_a: AudioStreamPlayer3D
var voice_b: AudioStreamPlayer3D
var thunder_player: AudioStreamPlayer
var siren_player: AudioStreamPlayer
var heart_player: AudioStreamPlayer
var scare_player: AudioStreamPlayer

var spark_pool: Array[GPUParticles3D] = []
var spark_cursor := 0
var wind_streaks: GPUParticles3D
var seal_debris: GPUParticles3D

# Extreme deformation nodes
var sinking_ceilings: Array = []
var chasm_fall_slabs: Array = []
var warped_l0_frames: Array = []
var corner100_duct: Node3D
var corner100_steam: GPUParticles3D
var corner295_door: Node3D
var corner635_louvre: Node3D
var crane_rig: Node3D
var storm_lamp_rig: Node3D
var exit_beacon: OmniLight3D
var storm_light: DirectionalLight3D
var final_airlock_door: Node3D

# Horror entities & scares
var door_blowouts: Array = []
var ambushes: Array = []
var smilers: Array = []
var crawlers: Array = []
var blink_stalker: Dictionary = {}
var blink_lamp: OmniLight3D
var blink_root: Node3D
var capture_rig: Dictionary = {}
var capture_cam: Camera3D
var capture_age := -1.0

var fired: Dictionary = {}
var epoch := -2.0
var trauma := 0.0
var shock_lens := 0.0
var fov_kick := 0.0
var lightning_energy := 0.0
var lightning := 0.0
var blackout_power := 0.0
var blackout_flash := 0.0
var next_heart := 0.0
var last_lost := false
var win_clock := -1.0
var slalom_body: StaticBody3D


func build(owner_level) -> void:
	stage = owner_level
	name = "BreachChoreographyV3"
	_load_sfx()
	_build_audio_voices()
	_build_spark_pool()
	_build_hospital_dressing()
	_build_corner_portals()
	_build_sinking_ceiling_wave()
	_build_abyssal_chasm_bridge()
	_build_warped_level0_fracture()
	_build_storm_viaduct_monoliths()
	_build_slalom_clutter()
	_build_door_blowouts_and_ambushes()
	_build_smilers()
	_build_ceiling_crawlers()
	_build_blinking_stalker()
	_build_cooling_well_spectacle()
	_build_storm_finale()
	_build_wind_streaks()
	_build_seal_debris()
	plush.dress(self,stage.lighting.cotton)

func _exit_tree():
	# Both close-ups are parented to the shared camera outside the chapter.
	if is_instance_valid(plush.capture):plush.capture.queue_free()
	if not capture_rig.is_empty() and is_instance_valid(capture_rig.root):capture_rig.root.queue_free()


func reset_round() -> void:
	fired.clear()
	trauma = 0.0
	shock_lens = 0.0
	fov_kick = 0.0
	lightning_energy = 0.0
	lightning = 0.0
	blackout_power = 0.0
	blackout_flash = 0.0
	next_heart = 0.0
	if plush.capture:plush.capture.hide()
	capture_age = -1.0
	last_lost = false
	win_clock = -1.0
	for amb in ambushes:
		amb.at = -10.0
		amb.rig.root.visible = false
		amb.lamp.light_energy = 0.0
	for db in door_blowouts:
		db.at = -10.0
		db.pivot.rotation.y = 0.0
	for sm in smilers:
		sm.lunge_at = -10.0
		sm.rig.root.position = sm.home
	for cr in crawlers:
		cr.at = -10.0
		cr.rig.root.visible = false
	if blink_root:
		blink_root.visible = false
	if not capture_rig.is_empty():
		capture_rig.root.visible = false
	for p in [voice_a, voice_b, thunder_player, siren_player, heart_player, scare_player]:
		if p:
			p.stop()
	if wind_streaks:
		wind_streaks.emitting = false
	if corner100_steam:
		corner100_steam.emitting = false


func _load_sfx() -> void:
	for key in [
		"arc_burst", "steam_hiss", "truss_crash", "thunder_crack", "seal_shatter",
		"siren_wail", "glass_ambush", "shriek_close", "blackout_drop", "heartbeat_surge",
		"smiler_hiss", "door_blow", "capture_roar"
	]:
		var path := "res://runout/breach/audio/%s.tres" % key
		if ResourceLoader.exists(path):
			clips[key] = load(path)


func _build_audio_voices() -> void:
	var bus = stage.audio_pass
	if bus == null or bus.disabled:
		return
	voice_a = bus.point("ChoreoVoiceA", 9.0, 32.0, -7.5)
	voice_b = bus.point("ChoreoVoiceB", 9.0, 32.0, -7.5)
	thunder_player = AudioStreamPlayer.new()
	thunder_player.name = "StormThunderVoice"
	bus.add_child(thunder_player)
	siren_player = AudioStreamPlayer.new()
	siren_player.name = "LockdownSirenVoice"
	bus.add_child(siren_player)
	heart_player = AudioStreamPlayer.new()
	heart_player.name = "ClosePanicHeartbeat"
	bus.add_child(heart_player)
	scare_player = AudioStreamPlayer.new()
	scare_player.name = "HorrorScareVoice"
	bus.add_child(scare_player)


func _place(d: float) -> Transform3D:
	var p: Vector3 = stage.track.at(d)
	var ahead: Vector3 = stage.track.at(minf(stage.track.total, d + 0.35))
	var behind: Vector3 = stage.track.at(maxf(0.0, d - 0.35))
	var f := (ahead - behind)
	f.y = 0.0
	if f.length_squared() < 0.0001:
		f = Vector3.FORWARD
	return Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), p)


func _add_solid_box(tr: Transform3D, size: Vector3) -> void:
	if slalom_body == null:
		slalom_body = StaticBody3D.new()
		slalom_body.name = "ChoreoSlalomCollision"
		add_child(slalom_body)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	col.transform = tr
	slalom_body.add_child(col)


func _build_hospital_dressing() -> void:
	## Authentic Escape-the-Backrooms Level ! ceiling fluorescent banks, red caged sconces,
	## fire alarms, and electrical cabinets along key zones (real CC0 3D models!).
	var rw = stage.real_world
	if rw == null:
		return
	# Act 1 Hospital ceiling fluorescent light banks (some crooked & broken!)
	for i in 14:
		var d := 16.0 + float(i) * 9.0
		var tr := _place(d)
		var yaw: float = tr.basis.get_euler().y
		var crooked := -0.18 if i % 4 == 2 else (0.14 if i % 5 == 3 else 0.0)
		rw.spawn_model(self, "mounted_fluorescent_lights", tr * Vector3(0.0, 4.12 if d < 70.0 else 7.45, 0.0), Vector3(0.0, yaw, crooked), Vector3(1.6, 1.4, 1.4), false, 48.0)
		if i % 3 == 1:
			var side := -1.0 if i % 2 == 0 else 1.0
			rw.spawn_model(self, "fire_alarm", tr * Vector3(side * 2.34, 1.45, 1.2), Vector3(0.0, yaw - side * PI * 0.5, 0.0), Vector3.ONE * 1.4, false, 36.0)
	# Real photo-scanned caged hanging emergency lights at dramatic horror intervals
	for d in [26.0, 74.0, 128.0, 188.0, 342.0, 435.0, 484.0, 560.0]:
		var tr := _place(d)
		var b_idx: int = stage.track.band(d)
		var cy: float = 3.95 if b_idx in [0, 5] else (4.35 if b_idx == 2 else 5.2)
		rw.spawn_model(self, "caged_hanging_light", tr * Vector3(0.0, cy, 0.0), Vector3(0.0, tr.basis.get_euler().y, 0.0), Vector3.ONE * 1.05, false, 46.0)
	# Wall-mounted rusted power boxes in Zone 5 Substation
	for d in [482.0, 502.0, 522.0, 546.0, 574.0]:
		var tr := _place(d)
		var side := -1.0 if int(d) % 4 == 0 else 1.0
		rw.spawn_model(self, "power_box_01", tr * Vector3(side * 2.26, 1.62, 0.0), Vector3(0.0, tr.basis.get_euler().y - side * PI * 0.5, 0.0), Vector3.ONE * 1.15, false, 38.0)


func _build_corner_portals() -> void:
	## Authentic Escape-the-Backrooms red hospital EXIT lightboxes on pure 90-degree bends
	## (NEVER on fork junctions, keeping all 9 blind decoys unspoiled) + collapsing corner setpieces.
	var pbr = stage.pbr
	var rw = stage.real_world
	for i in CORNER_STATIONS.size():
		var d: float = CORNER_STATIONS[i]
		var has_fork: bool = CORNER_HAS_FORK[i]
		var entry := _place(d - 2.35)
		var apex := Transform3D(entry.basis, stage.track.at(d))

		# Pure 90-degree bends get an authentic glowing crimson institutional EXIT box overhead
		if not has_fork and rw:
			var eh := 3.15 if stage.track.band(d) != 6 else 2.95
			rw.make_exit_sign(self, apex * Transform3D(Basis.IDENTITY, Vector3(0.0, eh, -1.65)), "EXIT")

		# Bend #2 (100m, pure Left): Collapsing rusted corrugated ceiling duct + steam burst
		if is_equal_approx(d, 100.0):
			corner100_duct = Node3D.new()
			corner100_duct.name = "Corner100DuctDrop"
			corner100_duct.transform = apex * Transform3D(Basis.IDENTITY, Vector3(1.55, 3.85, -1.78))
			add_child(corner100_duct)
			pbr.box(corner100_duct, Vector3(-1.35, 0.0, 0.0), Vector3(3.15, 0.52, 0.64), STEEL, 2)
			pbr.cyl(corner100_duct, Vector3(-2.65, -0.25, 0.0), Vector3(-2.65, 0.25, 0.0), 0.52, INK, 3)
			if rw:
				rw.spawn_model(corner100_duct, "mounted_fluorescent_lights", Vector3(-0.6, -0.32, 0.1), Vector3(0.0, 0.2, 0.12), Vector3(1.5, 1.4, 1.4))
			corner100_steam = _make_corner_steam(Color(0.84, 0.88, 0.90, 0.42))
			corner100_steam.transform = apex * Transform3D(Basis.IDENTITY, Vector3(-0.3, 2.2, -1.85))
			add_child(corner100_steam)

		# Bend #5 (295m, downramp exit): Heavy rusted blast door slamming shut on outer wall
		if is_equal_approx(d, 295.0):
			corner295_door = Node3D.new()
			corner295_door.name = "Corner295OuterSlam"
			corner295_door.transform = apex * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2, -2.18))
			add_child(corner295_door)
			pbr.box(corner295_door, Vector3.ZERO, Vector3(4.35, 3.65, 0.24), STEEL, 2)

		# Bend #11 (635m, Warped Level 0): Massive cracked wallpaper/steel beam collapsing across bend
		if is_equal_approx(d, 635.0):
			corner635_louvre = Node3D.new()
			corner635_louvre.name = "Corner635FractureDrop"
			corner635_louvre.transform = apex * Transform3D(Basis.IDENTITY, Vector3(-1.35, 3.35, -1.75))
			add_child(corner635_louvre)
			pbr.box(corner635_louvre, Vector3(1.25, 0.0, 0.0), Vector3(2.85, 0.36, 0.65), STEEL, 2)
			if rw:
				rw.spawn_model(corner635_louvre, "mounted_fluorescent_lights", Vector3(0.6, -0.24, 0.0), Vector3(0.0, 0.0, -0.2), Vector3(1.5, 1.4, 1.4))

		# Bend #12 (710m, Storm Viaduct): Real CC0 Floodlight tower swaying wildly in gale!
		if is_equal_approx(d, 710.0):
			storm_lamp_rig = Node3D.new()
			storm_lamp_rig.name = "StormGantryFloodlight"
			storm_lamp_rig.transform = apex * Transform3D(Basis.IDENTITY, Vector3(0.0, 4.95, -0.8))
			add_child(storm_lamp_rig)
			if rw:
				rw.spawn_model(storm_lamp_rig, "flood_lights", Vector3(0.0, -0.85, 0.0), Vector3(0.28, PI, 0.0), Vector3.ONE * 0.45)
			var spot := SpotLight3D.new()
			spot.position = Vector3(0.0, -0.95, 0.25)
			spot.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
			spot.light_color = Color("b6d4f2")
			spot.spot_range = 24.0
			spot.spot_angle = 44.0
			spot.light_energy = 5.2
			spot.shadow_enabled = false
			storm_lamp_rig.add_child(spot)


func _build_sinking_ceiling_wave() -> void:
	## EXTREME MAP DEFORMATION #1 (136..178m): Massive suspended concrete ceiling slabs +
	## crooked fluorescent fixtures that physically detach, tilt, and slam downward overhead!
	var rw = stage.real_world
	if rw == null:
		return
	var slab_mat: Material = rw.material("dirty_concrete", Color("666460"), 0.38, 0.08, 0.25, 0.62, 0.0, 1.35)
	for i in 7:
		var d := 136.0 + float(i) * 6.2
		if absf(d - 148.0) < 3.5 or absf(d - 160.0) < 3.5:
			continue
		var tr := _place(d)
		var piv := Node3D.new()
		piv.name = "SinkingCeiling_%d" % i
		piv.transform = tr * Transform3D(Basis.IDENTITY, Vector3(0.0, 4.45, 0.0))
		add_child(piv)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.65, 0.32, 3.85)
		mi.mesh = bm
		mi.material_override = slab_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(mi)
		rw.spawn_model(piv, "mounted_fluorescent_lights", Vector3(0.0, -0.20, 0.0), Vector3(0.0, 0.0, 0.08 * (1.0 if i % 2 == 0 else -1.0)), Vector3(1.6, 1.4, 1.4), false, 44.0)
		sinking_ceilings.append({node = piv, base_tr = tr, d = d, side = 1.0 if i % 2 == 0 else -1.0})


func _build_abyssal_chasm_bridge() -> void:
	## EXTREME MAP DEFORMATION #2 (246..296m at y=3.3m):
	## Opaque side walls are ripped open onto an 18-meter-deep blood-red brutalist chasm!
	## Monumental concrete pillars stretch from y=-15m to +14m, crimson chasm lights glow below,
	## and flanking outer concrete bridge slabs crack & plummet into the abyss beside you!
	var rw = stage.real_world
	if rw == null:
		return
	var pillar_mat: Material = rw.material("dirty_concrete", Color("464a4e"), 0.22, 0.25, 0.0, 0.68, 0.0, 1.35)
	var steel_mat: Material = rw.material("rusty_metal_02", Color("4d4a48"), 0.45, 0.15, 0.0, 0.58, 0.62, 1.28)
	var box_m := BoxMesh.new()

	# Monumental abyssal brutalist columns & deep cross-girders on BOTH sides of the skybridge
	for i in 8:
		var d := 248.0 + float(i) * 6.5
		var tr := _place(d)
		for side in [-1.0, 1.0]:
			var col := MeshInstance3D.new()
			col.mesh = box_m
			col.material_override = pillar_mat
			col.transform = tr * Transform3D(Basis.IDENTITY.scaled_local(Vector3(1.9, 32.0, 2.2)), Vector3(side * 6.8, -2.5, 0.0))
			col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(col)
			# Glowing red warning aviation beacon + pillar uplight so abyss monoliths loom ominously in the void!
			if i % 2 == 1:
				stage.pbr.caged_lamp(self, tr * Vector3(side * 5.75, 2.8, 0.0), RED, 3.2)
			# Deep abyssal cross-girders visible below the catwalk
			if i % 2 == 0:
				var girder := MeshInstance3D.new()
				girder.mesh = box_m
				girder.material_override = steel_mat
				girder.transform = tr * Transform3D(Basis(Vector3.BACK, side * 0.22).scaled_local(Vector3(15.5, 0.65, 0.72)), Vector3(0.0, -5.2 - float(i % 3) * 2.0, 0.0))
				girder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(girder)
		# Flanking outer concrete catwalk wings that physically BREAK OFF & FALL into the abyss!
		if i >= 1 and i <= 6:
			var fall_side := -1.0 if i % 2 == 0 else 1.0
			var slab := Node3D.new()
			slab.name = "ChasmCollapseSlab_%d" % i
			slab.transform = tr * Transform3D(Basis.IDENTITY, Vector3(fall_side * 3.85, -0.18, 0.0))
			add_child(slab)
			var sm := MeshInstance3D.new()
			sm.mesh = box_m
			sm.material_override = pillar_mat
			sm.scale = Vector3(2.45, 0.36, 4.8)
			sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			slab.add_child(sm)
			chasm_fall_slabs.append({node = slab, base_tr = tr, d = d, side = fall_side})

	# Deep ominous blood-red abyss lights glowing BELOW the skybridge illuminating rising chasm mist & monoliths!
	for ld in [254.0, 268.0, 284.0]:
		var ltr := _place(ld)
		var abyss_lamp := OmniLight3D.new()
		abyss_lamp.position = ltr * Vector3(0.0, -4.5, 0.0)
		abyss_lamp.light_color = Color("e02016")
		abyss_lamp.omni_range = 32.0
		abyss_lamp.omni_attenuation = 0.72
		abyss_lamp.light_energy = 11.5
		abyss_lamp.shadow_enabled = false
		add_child(abyss_lamp)


func _build_warped_level0_fracture() -> void:
	## EXTREME MAP DEFORMATION #3 (595..685m): REALITY FRACTURE INTO TWISTED BACKROOMS LEVEL 0!
	## 16 massive yellow-wallpapered + acoustic-ceiling Backrooms portal shells physically
	## TWIST & ROLL +18° -> -21° -> +17° -> -18° around the player's corridor while
	## fluorescent lights buzz & crimson blood-light bleeds through jagged wall fractures!
	var rw = stage.real_world
	if rw == null:
		return
	var wall_mat: Material = rw.material("decrepit_wallpaper", Color("e4d58c"), 0.44, 0.12, 0.24, 0.44, 0.0, 1.32)
	var ceil_mat: Material = rw.material("ceiling_interior", Color("d8ce9a"), 0.56, 0.0, 0.10, 0.45, 0.0, 1.25)
	var trim_mat: Material = rw.material("wood_planks_dirt", Color("7a6140"), 0.65, 0.0, 0.14, 0.48, 0.0, 1.15)
	var box_m := BoxMesh.new()

	for i in 16:
		var d := 598.0 + float(i) * 5.3
		if absf(d - 635.0) < 3.6:
			continue
		var tr := _place(d)
		var base_roll := sin(float(i) * 0.85) * 0.34  # Up to +-19.5 degrees dramatic roll!
		var piv := Node3D.new()
		piv.name = "WarpedLevel0Frame_%d" % i
		piv.transform = tr * Transform3D(Basis(Vector3.BACK, base_roll), Vector3(0.0, 1.65, 0.0))
		add_child(piv)

		# Tilted Left & Right decaying yellow wallpaper walls (seamless overlapping segments!)
		for side in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			w.mesh = box_m
			w.material_override = wall_mat
			w.position = Vector3(side * 2.22, 0.15, 0.0)
			w.scale = Vector3(0.24, 3.85, 5.75)
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(w)
			# Dark wood baseboard molding tilted along the warped wall
			var base := MeshInstance3D.new()
			base.mesh = box_m
			base.material_override = trim_mat
			base.position = Vector3(side * 2.06, -1.42, 0.0)
			base.scale = Vector3(0.10, 0.28, 5.75)
			base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(base)

		# Crushing tilted acoustic drop-ceiling slab + real fluorescent light fixture
		var c := MeshInstance3D.new()
		c.mesh = box_m
		c.material_override = ceil_mat
		c.position = Vector3(0.0, 1.52, 0.0)
		c.scale = Vector3(4.68, 0.22, 5.75)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(c)

		if i % 2 == 0:
			rw.spawn_model(piv, "mounted_fluorescent_lights", Vector3(0.0, 1.32, 0.0), Vector3.ZERO, Vector3(1.5, 1.3, 1.3), false, 44.0)

		warped_l0_frames.append({node = piv, base_tr = tr, d = d, base_roll = base_roll})


func _build_storm_viaduct_monoliths() -> void:
	## EXTREME MAP DEFORMATION #4 (685..755m): Towering 30-meter brutalist concrete storm monoliths
	## flanking the open torrential rain spillway, dramatically backlit by blinding lightning!
	var rw = stage.real_world
	if rw == null:
		return
	var mono_mat: Material = rw.material("dirty_concrete", Color("3c444c"), 0.18, 0.65, 0.0, 0.62, 0.0, 1.35)
	var box_m := BoxMesh.new()
	for i in 7:
		var d := 690.0 + float(i) * 9.5
		var tr := _place(d)
		for side in [-1.0, 1.0]:
			var tower := MeshInstance3D.new()
			tower.mesh = box_m
			tower.material_override = mono_mat
			var tilt: float = float(side) * (0.08 if i % 2 == 0 else -0.05)
			tower.transform = tr * Transform3D(Basis(Vector3.BACK, tilt).scaled_local(Vector3(3.4, 34.0, 4.2)), Vector3(side * (8.4 + float(i % 2) * 2.6), 6.0, 0.0))
			tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tower)
			# High red tower obstruction beacon + stormy side wash so brutalist monoliths loom in the rain!
			if i % 2 == 0:
				stage.pbr.caged_lamp(self, tr * Vector3(side * 6.8, 9.5, 0.0), RED, 4.5)
				var t_wash := OmniLight3D.new()
				t_wash.position = tr * Vector3(side * 5.2, 5.5, 0.0)
				t_wash.light_color = Color("5a7ea6")
				t_wash.omni_range = 18.0
				t_wash.light_energy = 3.2
				t_wash.shadow_enabled = false
				add_child(t_wash)
			# Shattered concrete road barriers lining the viaduct edges
			if i % 2 == 0 and absf(d - 698.0) > 4.0 and absf(d - 742.0) > 4.0:
				rw.spawn_model(self, "concrete_road_barrier", tr * Vector3(side * 2.24, 0.0, 0.0), Vector3(0.0, tr.basis.get_euler().y + PI * 0.5, 0.0), Vector3(1.0, 0.85, 0.85), false, 45.0)


func _build_slalom_clutter() -> void:
	## 6 photorealistic CC0 3D-model slalom wrecks (keeping >= 2.95 m silky passing lane!).
	_install_slalom(124.5, 1, 0)   # Overturned hospital bed right -> dodge left
	_install_slalom(166.5, 1, 1)   # Fallen shelf + barrels right -> dodge left
	_install_slalom(174.5, -1, 0)  # Overturned hospital bed left -> dodge right onto tread pad
	_install_slalom(495.0, 1, 2)   # Sparking blown breaker cabinet + shelf right (Blackout) -> dodge left
	_install_slalom(584.0, -1, 3)  # Overturned cart + concrete barrier left (Blackout) -> dodge right
	_install_slalom(648.0, 1, 0)   # Crashed hospital bed right (Warped Level 0) -> dodge left


func _install_slalom(d: float, side: int, archetype: int) -> void:
	var base := _place(d)
	var sx := float(side)
	var h_col := 1.48 if archetype >= 2 else 1.32
	_add_solid_box(base * Transform3D(Basis.IDENTITY, Vector3(sx * 1.48, h_col * 0.5, 0.0)), Vector3(1.56, h_col, 2.16))

	var anchor := Node3D.new()
	anchor.transform = base * Transform3D(Basis.IDENTITY, Vector3(sx * 1.44, 0.0, 0.0))
	add_child(anchor)

	var rw = stage.real_world
	if rw:
		match archetype:
			0:
				# Overturned rusty hospital bed frame + blood-stained clinical mattress
				var bed_piv := Node3D.new()
				bed_piv.position = Vector3(-sx * 0.12, 0.42, 0.0)
				bed_piv.rotation = Vector3(0.0, sx * 0.22, sx * 0.62)
				anchor.add_child(bed_piv)
				rw.spawn_model(bed_piv, "old_bed_frame", Vector3.ZERO, Vector3.ZERO, Vector3(0.92, 0.92, 0.92), true)
				var mm := MeshInstance3D.new()
				var mb := BoxMesh.new()
				mb.size = Vector3(0.82, 0.20, 1.88)
				mm.mesh = mb
				mm.material_override = rw.material("dirty_carpet", Color("c8c6bc"), 0.72, 0.08, 0.72, 0.45, 0.0, 1.1)
				mm.position = Vector3(0.0, 0.42, 0.0)
				bed_piv.add_child(mm)
			1:
				# Toppled steel specimen shelf + dented explosive barrels
				rw.spawn_model(anchor, "steel_frame_shelves_01", Vector3(sx * 0.15, 0.02, 0.0), Vector3(0.0, sx * 0.25, -sx * 0.32), Vector3.ONE * 0.105, true)
				rw.spawn_model(anchor, "Barrel_01", Vector3(-sx * 0.28, 0.28, 0.45), Vector3(0.0, 0.4, PI * 0.5), Vector3.ONE * 0.95, true)
			2:
				# Blown electrical rack & smoking shelf in Zone 5 Blackout
				rw.spawn_model(anchor, "steel_frame_shelves_01", Vector3(0.0, 0.02, 0.0), Vector3(0.0, -sx * 0.18, sx * 0.24), Vector3.ONE * 0.105, true)
				rw.spawn_model(anchor, "power_box_01", Vector3(-sx * 0.35, 1.15, 0.3), Vector3(0.25, -sx * 0.8, 0.4), Vector3.ONE * 1.35, true)
				var sp_l := OmniLight3D.new()
				sp_l.position = Vector3(-sx * 0.45, 1.1, 0.4)
				sp_l.light_color = Color("6ab4ff")
				sp_l.omni_range = 4.6
				sp_l.light_energy = 1.4
				anchor.add_child(sp_l)
			3:
				# Crashed industrial cart + concrete barrier + broken red caged lamp in Zone 5 Blackout
				rw.spawn_model(anchor, "industrial_storage_cart", Vector3(0.0, 0.42, 0.0), Vector3(0.14, sx * 0.35, sx * 1.12), Vector3(0.82, 0.82, 0.82), true)
				rw.spawn_model(anchor, "Barrel_01", Vector3(-sx * 0.22, 0.0, 0.72), Vector3.ZERO, Vector3.ONE * 0.92, true)
				var red_l := OmniLight3D.new()
				red_l.position = Vector3(-sx * 0.35, 1.1, 0.5)
				red_l.light_color = Color("e82c1a")
				red_l.omni_range = 5.0
				red_l.light_energy = 1.5
				anchor.add_child(red_l)


func _build_door_blowouts_and_ambushes() -> void:
	## Four violent hospital/containment side doors that BLAST OPEN as you sprint past!
	## At 60m (Left) & 550m (Right Blackout), a grotesque Nightmare Stalker violently LUNGES out!
	var pbr = stage.pbr
	var specs := [
		[32.0, 1, false],    # Early Act 1 hospital door blow-out right
		[60.0, -1, true],    # Act 1 Left doorway STALKER LUNGE!
		[112.0, -1, false],  # Act 1 post-corner hospital door blow-out
		[550.0, 1, true],    # Act 4 Blackout Right STALKER LUNGE!
	]
	for idx in specs.size():
		var d: float = specs[idx][0]
		var side: int = specs[idx][1]
		var has_stalker: bool = specs[idx][2]
		var s := float(side)
		var base := _place(d)

		var root := Node3D.new()
		root.name = "HorrorDoorway_%d" % idx
		root.transform = base * Transform3D(Basis.IDENTITY, Vector3(s * 2.26, 0.0, 0.0))
		add_child(root)

		# Dark recessed hospital doorway casing + pitch-black room interior backing
		pbr.box(root, Vector3(s * 0.16, 1.38, 0.0), Vector3(0.08, 2.72, 1.68), "07080a", 0)
		pbr.box(root, Vector3(0.0, 2.74, 0.0), Vector3(0.28, 0.18, 1.92), INK, 0)
		for z in [-0.92, 0.92]:
			pbr.box(root, Vector3(0.0, 1.36, z), Vector3(0.26, 2.72, 0.16), STEEL, 0)

		# Hinged heavy rusted hospital steel door leaf that blasts open violently!
		var pivot := Node3D.new()
		pivot.position = Vector3(-s * 0.06, 0.0, -0.82)
		root.add_child(pivot)
		pbr.box(pivot, Vector3(0.0, 1.32, 0.80), Vector3(0.09, 2.62, 1.58), "4d5456", 2)
		pbr.box(pivot, Vector3(-s * 0.06, 1.32, 1.38), Vector3(0.05, 0.22, 0.06), "8c9496", 3)
		door_blowouts.append({d = d, side = s, pivot = pivot, root = root, at = -10.0})

		if has_stalker:
			var rig := nightmare.make_nightmare_stalker(root, 2.95, true)
			rig.root.position = Vector3(s * 0.55, 0.0, 0.0)
			rig.root.rotation.y = -s * PI * 0.5
			rig.root.visible = false
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(-s * 0.35, 2.15, 0.0)
			lamp.light_color = Color("ff1e12")
			lamp.omni_range = 7.5
			lamp.light_energy = 0.0
			lamp.shadow_enabled = false
			root.add_child(lamp)
			ambushes.append({d = d, side = s, root = root, rig = rig, lamp = lamp, at = -10.0})


func _build_smilers() -> void:
	## Iconic Escape-the-Backrooms Smilers lurking in pitch-black Zone 5 alcoves AND
	## deep inside ALL 9 blind decoy dead-ends (never blocking or spoiling the fork!).
	# 1) All 9 blind decoy dead-ends
	for i in stage.track.spurs.size():
		var sp = stage.track.spurs[i]
		var pos: Vector3 = sp.bend + sp.out * 5.2 + Vector3.UP * 1.45
		var look_dir: Vector3 = -sp.out
		var yaw := atan2(look_dir.x, look_dir.z)
		var holder := Node3D.new()
		holder.position = pos
		holder.rotation.y = yaw
		add_child(holder)
		var rig := nightmare.make_smiler(holder, 1.15)
		smilers.append({holder = holder, rig = rig, home = Vector3.ZERO, d = float(sp.s), world_pos = pos, lunge_at = -10.0, is_decoy = true})

	# 2) Two terrifying Zone 5 Blackout corridor side-alcove Smilers peering right out of the dark fog!
	for row in [[492.0, -1.0], [542.0, 1.0]]:
		var d: float = row[0]
		var side: float = row[1]
		var tr := _place(d)
		var holder := Node3D.new()
		holder.transform = tr * Transform3D(Basis(Vector3.UP, side * -0.55), Vector3(side * 1.92, 1.48, 0.0))
		add_child(holder)
		var rig := nightmare.make_smiler(holder, 0.95)
		smilers.append({holder = holder, rig = rig, home = Vector3.ZERO, d = d, world_pos = holder.global_position, lunge_at = -10.0, is_decoy = false})


func _build_ceiling_crawlers() -> void:
	## Two 6-limbed black ceiling spider-horrors that scuttle furiously upside-down right over your head!
	for row in [[288.0, 4.15], [626.0, 3.05]]:
		var d: float = row[0]
		var ceil_y: float = row[1]
		var tr := _place(d)
		var root := Node3D.new()
		root.transform = tr * Transform3D(Basis.IDENTITY, Vector3(0.0, ceil_y, -8.5))
		add_child(root)
		var rig := nightmare.make_ceiling_crawler(root)
		rig.root.visible = false
		crawlers.append({anchor = root, rig = rig, d = d, ceil_y = ceil_y, tr = tr, at = -10.0})


func _build_blinking_stalker() -> void:
	## 631m Warped Level 0 Horror Setpiece (straight 40m tilted yellow hallway 595..635m!):
	## Motionless hunched Nightmare Stalker stands ahead under a buzzing fluorescent tube ->
	## light flickers BLACK -> snaps back ON -> IT TELEPORTED 10m CLOSER sprinting straight at you!
	var tr := _place(631.0)
	blink_root = Node3D.new()
	blink_root.name = "BlinkingStalkerLevel0"
	blink_root.transform = tr
	blink_root.visible = false
	add_child(blink_root)
	blink_stalker = nightmare.make_nightmare_stalker(blink_root, 2.75, false)
	blink_lamp = OmniLight3D.new()
	blink_lamp.position = Vector3(0.0, 2.55, 1.2)
	blink_lamp.light_color = Color("f4e8b4")
	blink_lamp.omni_range = 16.0
	blink_lamp.light_energy = 3.2
	blink_lamp.shadow_enabled = false
	blink_root.add_child(blink_lamp)


func _build_cooling_well_spectacle() -> void:
	var pbr = stage.pbr
	var pivot := Node3D.new()
	pivot.name = "CoolingWellGantryCrane"
	pivot.transform = _place(258.0) * Transform3D(Basis.IDENTITY, Vector3(0.0, 7.6, 0.0))
	add_child(pivot)
	crane_rig = Node3D.new()
	pivot.add_child(crane_rig)
	pbr.box(crane_rig, Vector3(0.0, 0.0, 0.0), Vector3(7.6, 0.54, 0.68), STEEL, 2)
	pbr.cyl(crane_rig, Vector3(0.45, -0.25, 0.0), Vector3(0.45, -2.35, 0.0), 0.08, INK, 3)
	pbr.box(crane_rig, Vector3(0.45, -2.42, 0.0), Vector3(0.56, 0.44, 0.44), STEEL, 0)
	pbr.caged_lamp(crane_rig, Vector3(0.45, -2.72, 0.0), RED, 2.2)


func _build_storm_finale() -> void:
	var rw = stage.real_world
	var end_tr := _place(stage.track.total - 3.5)
	# Heavy armored brutalist steel extraction shelter + slamming final airlock blast door
	var shelter := Node3D.new()
	shelter.name = "ExtractionAirlockShelter"
	shelter.transform = _place(stage.track.total - 1.2)
	add_child(shelter)
	stage.pbr.box(shelter, Vector3(0.0, 3.65, -0.4), Vector3(5.4, 0.28, 4.8), STEEL, 2)
	for sx in [-2.35, 2.35]:
		stage.pbr.cyl(shelter, Vector3(sx, 0.0, 1.85), Vector3(sx, 3.58, 1.85), 0.20, INK, 3)
	if rw:
		rw.make_exit_sign(shelter, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.22, 1.98)), "EXIT")
		rw.spawn_model(shelter, "caged_hanging_light", Vector3(0.0, 3.55, 0.2), Vector3.ZERO, Vector3.ONE * 0.95)
	# Overhead blast door ready to slam shut behind you on victory!
	final_airlock_door = Node3D.new()
	final_airlock_door.position = Vector3(0.0, 5.25, 1.82)
	shelter.add_child(final_airlock_door)
	stage.pbr.box(final_airlock_door, Vector3.ZERO, Vector3(4.65, 3.45, 0.24), STEEL, 2)

	exit_beacon = OmniLight3D.new()
	exit_beacon.name = "ExitShelterBeacon"
	exit_beacon.position = end_tr * Vector3(0.0, 3.05, 0.0)
	exit_beacon.light_color = Color("f6d49c")
	exit_beacon.omni_range = 22.0
	exit_beacon.omni_attenuation = 1.0
	exit_beacon.light_energy = 2.6
	exit_beacon.shadow_enabled = false
	add_child(exit_beacon)

	# Directional sky lightning light for dramatic storm monolith silhouettes!
	storm_light = DirectionalLight3D.new()
	storm_light.rotation_degrees = Vector3(-58.0, 28.0, 0.0)
	storm_light.light_color = Color("cfe2ff")
	storm_light.light_energy = 0.0
	storm_light.shadow_enabled = false
	add_child(storm_light)


func _make_spark_emitter(tag: String) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = tag
	p.amount = 64
	p.lifetime = 0.68
	p.one_shot = true
	p.explosiveness = 0.90
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4.0, -4.0, -4.0), Vector3(8.0, 8.0, 8.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.0, 0.25, 0.65)
	mat.spread = 76.0
	mat.gravity = Vector3(0.0, -14.0, 0.0)
	mat.initial_velocity_min = 3.2
	mat.initial_velocity_max = 8.4
	mat.damping_min = 1.1
	mat.damping_max = 2.2
	mat.scale_min = 0.7
	mat.scale_max = 1.4
	mat.color = Color(1.0, 0.78, 0.34, 1.0)
	p.process_material = mat
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.024, 0.024, 0.16)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.88, 0.56)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.66, 0.24)
	smat.emission_energy_multiplier = 4.2
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = smat
	p.draw_pass_1 = mesh
	p.emitting = false
	return p


func _build_spark_pool() -> void:
	for i in 6:
		var sp := _make_spark_emitter("SparkBurst_%d" % i)
		add_child(sp)
		spark_pool.append(sp)


func _make_corner_steam(tint: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 140
	p.lifetime = 0.74
	p.local_coords = true
	p.visibility_aabb = AABB(Vector3(-4.0, -2.0, -4.0), Vector3(8.0, 5.0, 8.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(0.65, 0.22, 0.22)
	mat.direction = Vector3(0.0, -0.35, 1.0)
	mat.gravity = Vector3(0.0, 0.45, 0.0)
	mat.spread = 24.0
	mat.initial_velocity_min = 2.6
	mat.initial_velocity_max = 5.4
	mat.scale_min = 0.55
	mat.scale_max = 1.65
	mat.color = tint
	p.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.92, 0.92)
	var fuzz := GradientTexture2D.new()
	fuzz.width = 64
	fuzz.height = 64
	fuzz.fill = GradientTexture2D.FILL_RADIAL
	fuzz.fill_from = Vector2(0.5, 0.5)
	fuzz.fill_to = Vector2(1.0, 0.5)
	fuzz.gradient = Gradient.new()
	fuzz.gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.72), Color(1.0, 1.0, 1.0, 0.25), Color(1.0, 1.0, 1.0, 0.0)])
	fuzz.gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.albedo_color = tint
	smat.albedo_texture = fuzz
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = smat
	p.draw_pass_1 = quad
	p.emitting = false
	return p


func _build_wind_streaks() -> void:
	wind_streaks = GPUParticles3D.new()
	wind_streaks.name = "CoolingWellWindStreaks"
	wind_streaks.amount = 110
	wind_streaks.lifetime = 0.56
	wind_streaks.local_coords = true
	wind_streaks.visibility_aabb = AABB(Vector3(-6.0, -3.0, -9.0), Vector3(12.0, 6.0, 18.0))
	wind_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(0.28, 1.4, 5.2)
	mat.direction = Vector3(-1.0, -0.05, 0.0)
	mat.gravity = Vector3.ZERO
	mat.spread = 6.0
	mat.initial_velocity_min = 10.5
	mat.initial_velocity_max = 15.5
	mat.color = Color(0.76, 0.84, 0.88, 0.22)
	wind_streaks.process_material = mat
	var m := BoxMesh.new()
	m.size = Vector3(0.95, 0.012, 0.012)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.76, 0.84, 0.88, 0.22)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = smat
	wind_streaks.draw_pass_1 = m
	wind_streaks.transform = _place(259.0) * Transform3D(Basis.IDENTITY, Vector3(2.15, 1.65, 0.0))
	wind_streaks.emitting = false
	add_child(wind_streaks)


func _build_seal_debris() -> void:
	seal_debris = GPUParticles3D.new()
	seal_debris.name = "SealShatterDebris"
	seal_debris.amount = 110
	seal_debris.lifetime = 1.05
	seal_debris.one_shot = true
	seal_debris.explosiveness = 0.94
	seal_debris.local_coords = false
	seal_debris.visibility_aabb = AABB(Vector3(-5.0, -2.0, -9.0), Vector3(10.0, 7.0, 12.0))
	seal_debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(2.0, 1.1, 0.16)
	mat.direction = Vector3(0.0, 0.35, -1.0)
	mat.spread = 46.0
	mat.gravity = Vector3(0.0, -15.2, 0.0)
	mat.initial_velocity_min = 4.6
	mat.initial_velocity_max = 11.4
	mat.angular_velocity_min = -11.0
	mat.angular_velocity_max = 11.0
	mat.color = Color("7a6144")
	seal_debris.process_material = mat
	var splinter := BoxMesh.new()
	splinter.size = Vector3(0.46, 0.10, 0.06)
	splinter.material = stage.pbr.mat("7a6144", 4)
	seal_debris.draw_pass_1 = splinter
	seal_debris.transform = _place(Rules.SEAL) * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.35, 0.0))
	seal_debris.emitting = false
	add_child(seal_debris)


func emit_spark(world_pos: Vector3, soft: bool) -> void:
	if soft or spark_pool.is_empty():
		return
	var p: GPUParticles3D = spark_pool[spark_cursor % spark_pool.size()]
	spark_cursor += 1
	p.global_position = world_pos
	p.restart()
	p.emitting = true


func play_spatial(clip_key: String, world_pos: Vector3, vol_db: float, pitch: float, soft: bool) -> void:
	var bus = stage.audio_pass
	if bus == null or bus.disabled or stage.sound_paused:
		return
	if stage.lighting.cotton:
		if clip_key in ["glass_ambush","shriek_close","smiler_hiss"]:
			var toy_voice: AudioStreamPlayer3D = voice_a if not voice_a.playing else voice_b
			toy_voice.stream=preload("res://sound/cotton_call.wav") if clip_key=="glass_ambush" else preload("res://sound/cotton_pop.wav")
			toy_voice.global_position=world_pos
			toy_voice.pitch_scale=pitch
			toy_voice.volume_db=-18.
			toy_voice.play()
		return
	var stream = clips.get(clip_key)
	if stream == null:
		return
	var v: AudioStreamPlayer3D = voice_a if not voice_a.playing else voice_b
	bus.one(v, stream, world_pos, vol_db - (7.0 if soft else 0.0), pitch)


func play_2d(player: AudioStreamPlayer, clip_key: String, vol_db: float, pitch: float, soft: bool) -> void:
	var bus = stage.audio_pass
	if bus == null or bus.disabled or stage.lighting.cotton or stage.sound_paused or player == null:
		return
	var stream = clips.get(clip_key)
	if stream == null:
		return
	player.stream = stream
	player.volume_db = vol_db - (8.0 if soft else 0.0)
	player.pitch_scale = pitch
	player.play()


func add_trauma(amount: float, kick_fov: float = 0.0, shock: float = 0.0) -> void:
	if stage.lighting.reduced or stage.lighting.cotton:
		return
	trauma = minf(1.0, trauma + amount)
	shock_lens = minf(1.0, shock_lens + shock)
	if kick_fov != 0.0:
		fov_kick = clampf(fov_kick + kick_fov, -3.5, 6.5)


func _trigger_once(tag: String, world_pos: Vector3, clip_key: String, vol_db: float, pitch: float, shake: float, spark: bool, soft: bool, shock: float = 0.0) -> void:
	if fired.has(tag):
		return
	fired[tag] = true
	if spark:
		emit_spark(world_pos, soft)
	if shake > 0.0 or shock > 0.0:
		add_trauma(shake, 0.0, shock)
	if clip_key != "":
		play_spatial(clip_key, world_pos, vol_db, pitch, soft)


func ensure_capture_rig(cam: Camera3D) -> void:
	if cam == null:
		return
	capture_cam = cam
	if not capture_rig.is_empty():
		return
	capture_rig = nightmare.make_capture_jumpscare(cam)


func _process(dt: float) -> void:
	if stage == null or capture_rig.is_empty():
		return
	var soft: bool = stage.lighting.reduced or stage.lighting.cotton
	var is_lost: bool = stage.state == Rules.LOST
	if is_lost and not last_lost:
		last_lost = true
		capture_age = 0.0
		if not soft:
			add_trauma(1.0, 5.5, 1.0)
			play_2d(scare_player, "capture_roar", -4.5, 0.96, soft)
	elif not is_lost:
		last_lost = false
		capture_age = -1.0
	var in_cue := is_lost and capture_age >= 0.0 and capture_age < 0.78
	capture_rig.root.visible = in_cue and not soft
	if in_cue:capture_age += dt
	if in_cue and stage.lighting.cotton:
		plush.hug(capture_cam,capture_age,stage.lighting.reduced)
	elif plush.capture:plush.capture.hide()
	if capture_rig.root.visible:
		var u := smoothstep(0.0, 0.09, capture_age)
		capture_rig.root.position = Vector3(sin(capture_age * 78.0) * 0.022, -0.01 + cos(capture_age * 64.0) * 0.018, lerpf(-1.05, -0.59, u))
		capture_rig.head.rotation = Vector3(sin(capture_age * 52.0) * 0.14, cos(capture_age * 60.0) * 0.16, sin(capture_age * 88.0) * 0.24)
		# Side light follows the head instead of flattening the face with full-frame strobes.
		capture_rig.strobe.light_energy = 1.03 + .42*cos(capture_age*15.)
		capture_rig.jaw.rotation.x = -.18 + .21*sin(capture_age*19.)
		capture_rig.jaw.position.y = -.024*smoothstep(.018,.17,capture_age)
		if stage.real_world:
			stage.real_world.update_env(0.85, false, 1.0, 1.0, 0.3, 1.0, true)


func drive(rule, clock: float, player_d: float, player_pos: Vector3, gap: float, dt: float, cam: Camera3D = null) -> void:
	if epoch != rule.opened:
		epoch = rule.opened
		reset_round()

	var soft: bool = stage.lighting.reduced or stage.lighting.cotton
	var cotton: bool = stage.lighting.cotton
	if cotton:plush.toys.update(clock,.34+.17*sin(clock*3.))
	var running: bool = rule.phase == Rules.FLEE
	var front: float = maxf(0.0, rule.front) if running else 0.0
	trauma = maxf(0.0, trauma - dt * 1.95)
	shock_lens = maxf(0.0, shock_lens - dt * 2.15)
	fov_kick = move_toward(fov_kick, 0.0, dt * 8.5)
	lightning_energy = maxf(0.0, lightning_energy - dt * 4.0)
	lightning = lightning_energy
	blackout_power = smoothstep(474.0, 480.0, player_d) * (1.0 - smoothstep(591.0, 597.0, player_d)) if running else 0.0
	blackout_flash = maxf(0.0, blackout_flash - dt * 2.8)

	# 0. Ensure close-up capture jumpscare rig is mounted on active camera (driven in _process on LOST).
	if cam != null:
		ensure_capture_rig(cam)

	# 1. Echoing Escape-the-Backrooms Level ! Hospital Emergency Klaxon Sirens!
	if running and rule.age(clock) >= 0.06 and not fired.has("siren_0"):
		fired["siren_0"] = true
		play_2d(siren_player, "siren_wail", -8.5, 0.98, soft)
	if running and front >= 242.0 and not fired.has("siren_1"):
		fired["siren_1"] = true
		play_2d(siren_player, "siren_wail", -9.5, 0.94, soft)
	if running and front >= 596.0 and not fired.has("siren_2"):
		fired["siren_2"] = true
		play_2d(siren_player, "siren_wail", -8.8, 1.06, soft)

	# 2. VIOLENT HOSPITAL DOOR BLOW-OUTS (32m, 60m, 112m, 550m)
	for i in door_blowouts.size():
		var db: Dictionary = door_blowouts[i]
		var dist: float = db.d - player_d
		if running and not fired.has("doorblow_%d" % i) and dist < 9.5 and dist > -1.5:
			fired["doorblow_%d" % i] = true
			db.at = clock
			emit_spark(db.root.global_position + Vector3.UP * 2.3, soft)
			add_trauma(0.48, 1.4, 0.45)
			play_spatial("door_blow", db.root.global_position + Vector3.UP * 1.4, -6.5, 0.96 + i * 0.04, soft)
		var age := clock - float(db.at)
		if age >= 0.0 and running:
			var swing := smoothstep(0.0, 0.14, age) + sin(minf(1.0, age * 5.0) * PI) * 0.08 * exp(-age * 4.0)
			db.pivot.rotation.y = db.side * 1.62 * clampf(swing, 0.0, 1.08)
		else:
			db.pivot.rotation.y = 0.0

	# 3. CLOSE-RANGE NIGHTMARE STALKER DOORWAY LUNGES (60m Left & 550m Right Blackout!)
	for i in ambushes.size():
		var amb: Dictionary = ambushes[i]
		var dist: float = amb.d - player_d
		if running and not fired.has("ambush_%d" % i) and dist < 8.8 and dist > -1.5:
			fired["ambush_%d" % i] = true
			amb.at = clock
			if not soft:
				emit_spark(amb.root.global_position + Vector3.UP * 2.4, soft)
				add_trauma(0.76, 2.8, 0.85)
			play_spatial("glass_ambush", amb.root.global_position + Vector3.UP * 1.8, -5.5, 0.98 + i * 0.06, soft)
		var age := clock - float(amb.at)
		var show_amb: bool = running and age >= 0.0 and age < 1.65
		amb.rig.root.visible = show_amb
		if show_amb:
			var lunge := smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(1.10, 1.62, age))
			amb.rig.root.position.x = amb.side * lerpf(0.65, -0.52, lunge)
			nightmare.animate_stalker(amb.rig, clock, 1.8)
			amb.lamp.light_color=Color("ffe3a1" if cotton else "ff1e12")
			amb.lamp.light_energy = 1.2*lunge*stage.lighting.brightness if cotton else (7.5 if not soft else 1.6) * lunge * (1.0 if int(age * 24.0) % 2 == 0 else 0.35) * stage.lighting.brightness
		else:
			amb.lamp.light_energy = 0.0

	# 4. EXTREME DEFORMATION #1: SINKING CEILING COLLAPSE WAVE (136..178m)
	for sc in sinking_ceilings:
		var sd: float = sc.d
		var u := smoothstep(sd - 13.0, sd - 4.5, front) if running else 0.0
		var y_now := lerpf(4.45, 2.44, u * u)
		sc.node.transform = sc.base_tr * Transform3D(Basis(Vector3.BACK, sc.side * 0.16 * u) * Basis(Vector3.RIGHT, 0.09 * u), Vector3(0.0, y_now, 0.0))
		if running and front >= sd - 10.5 and player_d < sd + 12.0:
			_trigger_once("sink_ceil_%d" % int(sd), sc.base_tr * Vector3(0.0, 2.8, 0.0), "truss_crash" if int(sd) % 2 == 0 else "arc_burst", -9.5, 0.88, 0.32, true, soft, 0.25)

	# 5. EXTREME DEFORMATION #2: CHASM SKYBRIDGE COLLAPSING SLABS (248..292m)
	for cs in chasm_fall_slabs:
		var cd: float = cs.d
		var fall_u := smoothstep(cd - 10.5, cd + 1.5, front) if running else 0.0
		var drop_y := -0.18 - 17.0 * fall_u * fall_u
		var roll_a: float = float(cs.side) * 1.15 * fall_u
		cs.node.transform = cs.base_tr * Transform3D(Basis(Vector3.BACK, roll_a), Vector3(cs.side * (3.85 + 1.4 * fall_u), drop_y, 0.0))
		if running and front >= cd - 9.0 and player_d < cd + 10.0:
			_trigger_once("chasm_slab_%d" % int(cd), cs.base_tr * Vector3(cs.side * 3.0, 0.5, 0.0), "truss_crash", -8.5, 0.74, 0.42, true, soft, 0.32)

	# 6. EXTREME DEFORMATION #3: WARPED TWISTING LEVEL 0 REALITY FRACTURE (595..685m)
	for wf in warped_l0_frames:
		var wd: float = wf.d
		var twist_live := smoothstep(wd - 18.0, wd + 2.0, front) if running else 0.0
		var live_roll: float = float(wf.base_roll) * (0.42 + 0.68 * twist_live) + (sin(clock * 2.2 + wd) * 0.035 if not soft else 0.0)
		var squeeze_y := lerpf(1.75, 1.50, twist_live)
		wf.node.transform = wf.base_tr * Transform3D(Basis(Vector3.BACK, live_roll), Vector3(0.0, squeeze_y, 0.0))

	# 7. CEILING SPIDER-CRAWLER HORRORS (288m Pipe Plunge & 626m Warped Level 0!)
	for i in crawlers.size():
		var cr: Dictionary = crawlers[i]
		var dist: float = cr.d - player_d
		if running and not fired.has("crawler_%d" % i) and dist < 13.5 and dist > -2.0:
			fired["crawler_%d" % i] = true
			cr.at = clock
			emit_spark(cr.tr * Vector3(0.0, cr.ceil_y - 0.2, -3.5), soft)
			add_trauma(0.45, 1.6, 0.48)
			play_spatial("shriek_close", cr.tr * Vector3(0.0, cr.ceil_y, -2.0), -6.5, 1.24 - i * 0.12, soft)
		var age := clock - float(cr.at)
		var show_cr: bool = running and age >= 0.0 and age < 1.35
		cr.rig.root.visible = show_cr
		if show_cr:
			var rush := clampf(age / 1.15, 0.0, 1.0)
			cr.anchor.transform = cr.tr * Transform3D(Basis.IDENTITY, Vector3(sin(age * 16.0) * 0.48, cr.ceil_y - 0.18, lerpf(-11.5, 5.5, rush)))
			nightmare.animate_crawler(cr.rig, clock)

	# 8. 631m BLINKING STALKER TELEPORT HORROR IN WARPED LEVEL 0 (long straight tilted corridor 595..635m)!
	if blink_root:
		var active_b: bool = running and player_d >= 598.0 and player_d < 629.0
		blink_root.visible = active_b
		if active_b:
			var tr631 := _place(631.0)
			if player_d < 614.0:
				# Phase A: Eerily motionless facing AWAY down the tilted yellow hallway under buzzing fluorescent
				blink_root.transform = tr631 * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, 0.0))
				blink_lamp.light_energy = 1.45 if cotton else 3.2 if sin(clock * 32.0) > -0.5 else 0.4
			elif player_d < 617.0:
				# Phase B: LIGHT SNAPS DEAD BLACK FOR SPLIT SECOND!
				blink_root.visible = false
				blink_lamp.light_energy = 0.0
				_trigger_once("blink_pop", tr631 * Vector3(0.0, 2.4, 0.0), "arc_burst", -7.5, 0.85, 0.28, true, soft, 0.35)
			elif player_d < 626.5:
				# Phase C: LIGHT SNAPS BACK ON — TELEPORTED RIGHT IN FRONT OF YOU, SPRINTING STRAIGHT AT YOU!
				var charge_u := clampf((player_d - 617.0) / 8.0, 0.0, 1.0)
				blink_root.transform = tr631 * Transform3D(Basis.IDENTITY, Vector3(sin(clock * 22.0) * 0.14, 0.0, lerpf(5.0, 9.5, charge_u)))
				nightmare.animate_stalker(blink_stalker, clock, 2.4)
				blink_lamp.light_energy = 1.85 if cotton else 6.2 if int(clock * 24.0) % 2 == 0 else 2.2
				_trigger_once("blink_scare", player_pos + Vector3.UP * 1.8, "shriek_close", -5.2, 1.08, 0.65, true, soft, 0.78)
			else:
				blink_root.visible = false

	# 9. BACKROOMS SMILERS IN BLACKOUT ALCOVES & ALL 9 BLIND DECOYS!
	for i in smilers.size():
		var sm: Dictionary = smilers[i]
		var pdist: float = player_pos.distance_to(sm.world_pos)
		if running and pdist < (11.5 if sm.is_decoy else 13.5) and not fired.has("smiler_%d" % i):
			fired["smiler_%d" % i] = true
			sm.lunge_at = clock
			add_trauma(0.55, 1.8, 0.65)
			play_spatial("smiler_hiss", sm.world_pos, -5.8, 0.94 + float(i % 4) * 0.06, soft)
		var age := clock - float(sm.lunge_at)
		if age >= 0.0 and age < 1.8:
			var rush := smoothstep(0.0, 0.22, age) * (1.0 - smoothstep(1.1, 1.75, age))
			if cotton:
				sm.rig.root.position=Vector3(.08*sin(age*5.),.13*sin(age*4.),rush*(2.6 if sm.is_decoy else 1.25))
				continue
			sm.rig.root.position = Vector3(sin(age * 44.0) * 0.14, sin(age * 28.0) * 0.12, rush * (2.6 if sm.is_decoy else 1.25))
		else:
			sm.rig.root.position = Vector3(0.0, sin(clock * 2.2 + float(i)) * 0.10, 0.0)

	# 10. All 4 jump barriers, 3 dynamic pipes, crushers, shutters, bends, blackout & storm!
	for ci in Rules.CARTS.size():
		var cd: float = Rules.CARTS[ci]
		if running and front >= cd - 12.0 and player_d < cd + 14.0:
			_trigger_once("cart_%d" % ci, stage.track.at(cd - 1.0) + Vector3.UP * 2.5, "truss_crash", -8.8, 1.04 - ci * 0.04, 0.36, true, soft)
	for pd in [84.0, 532.0]:
		if running and front >= pd - 9.0 and player_d < pd + 14.0:
			_trigger_once("press_%d" % int(pd), stage.track.at(pd) + Vector3.UP * 1.6, "truss_crash", -8.2, 0.78, 0.48, true, soft, 0.35)
	for sd in [115.0, 452.0, 676.0]:
		if running and front >= sd - 10.5 and player_d < sd + 12.0:
			_trigger_once("shutter_arc_%d" % int(sd), stage.track.at(sd) + Vector3.UP * 2.6, "arc_burst", -9.5, 1.04, 0.25, true, soft)
	for pi in Rules.PIPES.size():
		var ppd: float = Rules.PIPES[pi]
		if running and front >= ppd - 14.5 and player_d < ppd + 14.0:
			_trigger_once("pipe_drop_%d" % pi, stage.track.at(ppd) + Vector3.UP * 2.3, "truss_crash", -8.6, 0.90, 0.38, true, soft)
		if running and front >= ppd - 11.5 and player_d < ppd + 16.0:
			_trigger_once("pipe_steam_%d" % pi, stage.track.at(ppd) + Vector3.UP * 1.9, "steam_hiss", -9.5, 0.96, 0.14, false, soft)

	# 100m Corner collapsing duct
	var c100_u := smoothstep(88.5, 95.5, front) if running else 0.0
	if corner100_duct:
		var apex100 := Transform3D(_place(97.65).basis, stage.track.at(100.0))
		corner100_duct.transform = apex100 * Transform3D(Basis(Vector3.BACK, lerpf(0.0, -0.58, c100_u)), Vector3(1.55, lerpf(3.85, 2.05, c100_u * c100_u), -1.78))
	if corner100_steam:
		var steam_on := running and front >= 92.0 and player_d > 75.0 and player_d < 126.0
		if corner100_steam.emitting != steam_on:
			corner100_steam.emitting = steam_on
		corner100_steam.speed_scale = 0.0 if stage.sound_paused else 1.0
	if running and front >= 89.5 and player_d < 115.0:
		_trigger_once("corner100_crash", stage.track.at(100.0) + Vector3.UP * 2.4, "truss_crash", -8.2, 0.92, 0.50, true, soft, 0.42)

	# 200m airlock, 218m inspection deck, 295m slam, 319m fold, 259m wind
	if running and rule.released >= 0.0 and clock - rule.released < 0.9:
		_trigger_once("lock_release_arc", stage.track.at(Rules.LOCK) + Vector3.UP * 2.3, "arc_burst", -10.0, 1.12, 0.22, true, soft)
	if running and stage.use_inspection_deck and rule.flap_at[2] >= 0.0 and clock - rule.flap_at[2] >= 0.55:
		_trigger_once("deck_shear_shake", stage.track.at(218.0) + Vector3.UP * 0.8, "", 0.0, 1.0, 0.48, true, soft, 0.35)
	if wind_streaks:
		var wind_on := running and player_d > 230.0 and player_d < 296.0
		if wind_streaks.emitting != wind_on:
			wind_streaks.emitting = wind_on
		wind_streaks.speed_scale = 0.0 if stage.sound_paused else 1.0
		var dir_sign := -float(rule.lane(0))
		var wmat := wind_streaks.process_material as ParticleProcessMaterial
		if wmat:
			wmat.direction = Vector3(dir_sign, -0.05, 0.0)
		wind_streaks.transform = _place(259.0) * Transform3D(Basis.IDENTITY, Vector3(-dir_sign * 2.15, 1.65, 0.0))
	if crane_rig:
		var sway_amp := 0.03 if soft else (0.12 if running else 0.04)
		crane_rig.rotation.z = sin(clock * 1.35) * sway_amp
	var c295_u := smoothstep(284.0, 291.5, front) if running else 0.0
	if corner295_door:
		var apex295 := Transform3D(_place(292.65).basis, stage.track.at(295.0))
		corner295_door.transform = apex295 * Transform3D(Basis.IDENTITY, Vector3(0.0, lerpf(3.4, 1.85, c295_u * c295_u), -2.18))
	if running and front >= 285.5 and player_d < 312.0:
		_trigger_once("corner295_slam", stage.track.at(295.0) + Vector3.UP * 1.8, "door_blow", -8.0, 0.82, 0.48, true, soft, 0.35)

	# 480m CATASTROPHIC SUBSTATION GRID EXPLOSION & TOTAL BLACKOUT!
	if running and front >= 477.0 and not fired.has("blackout_boom"):
		fired["blackout_boom"] = true
		if not soft:
			blackout_flash = 1.0
			add_trauma(0.75, 2.6, 0.88)
			emit_spark(stage.track.at(482.0) + Vector3.UP * 3.1, soft)
		play_2d(thunder_player, "blackout_drop", -5.2, 0.96, soft)
	if running and front >= 507.0 and player_d < 532.0:
		_trigger_once("corner515_arc", stage.track.at(515.0) + Vector3.UP * 2.5, "arc_burst", -8.5, 0.90, 0.38, true, soft, 0.32)

	# 635m Warped Level 0 corner fracture drop
	var c635_u := smoothstep(624.0, 631.5, front) if running else 0.0
	if corner635_louvre:
		var apex635 := Transform3D(_place(632.65).basis, stage.track.at(635.0))
		corner635_louvre.transform = apex635 * Transform3D(Basis(Vector3.BACK, lerpf(0.0, 0.62, c635_u)), Vector3(-1.35, lerpf(3.35, 1.85, c635_u * c635_u), -1.75))
	if running and front >= 626.0 and player_d < 650.0:
		_trigger_once("corner635_drop", stage.track.at(635.0) + Vector3.UP * 2.2, "truss_crash", -8.2, 0.88, 0.44, true, soft, 0.35)

	# Zone 7 Torrential Storm Lightning (dual dramatic multi-flash lightning bolts!)
	if running and front >= 683.0 and not fired.has("storm_thunder_1"):
		fired["storm_thunder_1"] = true
		if not soft:
			lightning_energy = 1.0
			add_trauma(0.45, 1.6, 0.55)
		play_2d(thunder_player, "thunder_crack", -6.2, 0.98, soft)
	if running and front >= 716.0 and not fired.has("storm_thunder_2"):
		fired["storm_thunder_2"] = true
		if not soft:
			lightning_energy = 1.0
			add_trauma(0.55, 1.8, 0.68)
		play_2d(thunder_player, "thunder_crack", -5.2, 0.90, soft)
	if storm_light:
		var flash_bolt := lightning_energy * (1.0 if int(clock * 26.0) % 2 == 0 else 0.35)
		var base_moon := 0.34 if player_d >= 682.0 else 0.0
		storm_light.light_energy = base_moon + (7.2 * flash_bolt if not soft else 0.0)
	if storm_lamp_rig:
		var gust := sin(clock * 3.1) * (0.06 if soft else 0.32) + sin(clock * 6.8) * (0.02 if soft else 0.10)
		storm_lamp_rig.rotation.z = gust

	# 742m Final timber barricade shatter + 760m slamming extraction blast door!
	if rule.broken >= 0.0 and not fired.has("seal_shatter"):
		fired["seal_shatter"] = true
		add_trauma(0.70, 4.4, 0.65)
		if seal_debris:
			seal_debris.restart()
			seal_debris.emitting = true
		emit_spark(stage.track.at(Rules.SEAL) + Vector3.UP * 2.0, soft)
		play_spatial("seal_shatter", stage.track.at(Rules.SEAL) + Vector3.UP * 1.4, -5.2, 0.98, soft)
	if final_airlock_door:
		if rule.phase == Rules.WON and win_clock < 0.0:
			win_clock = clock
		elif rule.phase != Rules.WON:
			win_clock = -1.0
		var slam_u := smoothstep(0.0, 0.24, clock - win_clock) if win_clock >= 0.0 else 0.0
		final_airlock_door.position.y = lerpf(5.25, 1.72, slam_u * slam_u)
		if rule.phase == Rules.WON and not fired.has("airlock_slam"):
			fired["airlock_slam"] = true
			play_2d(scare_player, "door_blow", -6.0, 0.78, soft)

	if exit_beacon:
		var pulse_e := 1.0 + (0.0 if soft else 0.18 * sin(clock * 5.2))
		exit_beacon.light_energy = 2.6 * pulse_e * stage.lighting.brightness

	# 047 Close-range shrieks & panicked chest-thumping heartbeat (< 12.5m)
	for si in [180.0, 405.0, 520.0, 650.0]:
		if running and front >= si and gap < 14.5:
			_trigger_once("shriek_%d" % int(si), stage.track.at(maxf(0.0, player_d - 6.0)) + Vector3.UP * 2.0, "shriek_close", -7.5, 0.90 + float(int(si) % 3) * 0.06, 0.34, false, soft, 0.40)
	if running and not soft and gap < 12.5 and rule.age(clock) > Rules.APPEAR:
		var panic_u := clampf(1.0 - (gap - 3.0) / 9.5, 0.0, 1.0)
		if clock >= next_heart:
			next_heart = clock + lerpf(0.74, 0.33, panic_u)
			play_2d(heart_player, "heartbeat_surge", lerpf(-14.5, -5.2, panic_u), lerpf(0.95, 1.24, panic_u), soft)
