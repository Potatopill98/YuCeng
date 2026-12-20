extends Node3D
const Workwear = preload("res://player/worker.gd")
const Motion = preload("res://player/motion.gd")
const SoloMotion = preload("res://player/solo_motion_adapter.gd")
const Kit = preload("res://player/first_person_kit.gd")
const PlayerView = preload("res://player/player_view.gd")
const Flashlight = preload("res://player/flashlight.gd")
const Swimming = preload("res://player/swimming.gd")
var kit := Kit.new()
var _screen_time := 0.
var _impact := 0.
var _was_air := false
var _tracked := false
var _feet := Vector3.ZERO
var grain: ImageTexture
var boots
var figure
var hands: Node3D
var beam: SpotLight3D
var eye_mount:Transform3D

# In shoulder view the camera is behind the worker. Emit from the lifted
# torch, retaining the real aim and the first-person lamp's light budget.
func place_beam() -> void:
	if shoulder and figure.visible and visible_torch:
		var hand:Transform3D=figure.rig.global_transform*figure.rig.get_bone_global_pose(figure.bones.WristR)
		beam.global_position=hand*Vector3(.046,-.28,.017)
	else:
		beam.transform=eye_mount

var lens: ShaderMaterial
var boot_sound: AudioStreamPlayer3D
var boom:=preload("res://player/shoulder.gd").new()
var shoulder := false
var stride := 0.0
var visible_torch := false:
	set(value):
		visible_torch=value
		if is_instance_valid(figure): figure.held_lit=value

func build(camera: Camera3D, mechanical, shared_beam: SpotLight3D = null) -> void:
	var raw := FileAccess.get_file_as_bytes("res://station.bin")
	var image: Image
	if raw.size() == 4194304:
		image = Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,raw)
	else:
		image = Image.create(8,8,false,Image.FORMAT_RGBA8)
		image.fill(Color(.5,.5,.5))
	image.generate_mipmaps()
	grain = ImageTexture.create_from_image(image)
	add_child(kit)
	kit.mount_view(self,camera,0,Vector2.ZERO)
	boots = kit.legs
	hands = kit.hand
	lens = kit.lamp
	boots.hide()
	figure = Workwear.new()
	add_child(figure)
	figure.construct(self,0)
	figure.number.hide()
	figure.held_lit=visible_torch
	figure.hide()
	# Only one of the two bodies advances per frame. Perspective changes
	# therefore preserve stroke phase, including mid-climb.
	figure.swim = boots.swim
	beam = shared_beam if shared_beam != null else Flashlight.make()
	beam.visible = visible_torch
	camera.add_child(beam)
	eye_mount=beam.transform
	boot_sound = AudioStreamPlayer3D.new()
	add_child(boot_sound)
	if DisplayServer.get_name() != "headless":
		boot_sound.stream = mechanical._clicks([.006,.043],.12,.07,62.0)
	boot_sound.max_distance = 9.0

func set_water_pose(mode: int, water_y: float) -> void:
	boots.set_water_pose(mode,water_y)

func update(dt: float, actor: CharacterBody3D, camera: Camera3D, yaw: float, pitch: float, moving: bool, crouch := 0.0, fast := false, owns_first_person_pose := true) -> void:
	var pos := actor.global_position
	var wet: bool = boots.swim.active()
	var down: bool = boots.swim.mode == Swimming.DOWN
	# Replicated bodies receive their grounded state through the shared gait.
	# Their local capsule never advances physics and has no floor contacts.
	var airborne: bool = actor.gait.air if actor is SoloMotion else not actor.is_on_floor()
	var air := airborne and not wet and not down
	var distance := Vector2(pos.x-_feet.x,pos.z-_feet.z).length()
	if _tracked and not wet and PlayerView.has_ground_stride(distance,down,air,1. if moving else 0.):
		stride += PlayerView.ground_stride_distance(distance,fast,false,dt)*PlayerView.GROUND_PACE_PER_METRE
	_impact = PlayerView.landing_impact(_impact,_was_air,air,down or wet,dt)
	_was_air = air
	_screen_time += dt
	if _tracked:
		boots.last_pos = _feet
		figure.last_pos = _feet
	else:
		kit.previous = Vector2(pitch,yaw)
	_feet = pos
	_tracked = true
	beam.visible = visible_torch
	if shoulder:
		var head := pos+Vector3.UP*(1.72-Motion.DROP*crouch)
		var full_body:=boom.follow(actor,camera,head,yaw,pitch,dt,wet)
		figure.position = pos
		figure.rotation.y = yaw+PI
		figure.visible = full_body
		figure.animate(dt,self,false,fast,pitch,crouch,air)
		kit.hide_kit()
	else:
		if owns_first_person_pose and boom.last.is_finite():camera.rotation=Vector3(pitch,yaw,0)
		boom.last=Vector3.INF
		if owns_first_person_pose:
			camera.position = Vector3(0,1.57-Motion.DROP*crouch,0)
		figure.hide()
		if down:
			kit.hide_kit()
		else:
			kit.pose_view(dt,self,pos,pitch,yaw,crouch,fast,air or wet,moving and not wet,
				stride,_screen_time,_impact,visible_torch,true)

	place_beam()

func label(parent: Node3D, at: Vector3, value: String, px: float, colour: String, _book:=false) -> Label3D:
	var text := Label3D.new()
	text.position = at
	text.text = value
	text.pixel_size = px
	text.modulate = Color(colour)
	parent.add_child(text)
	return text

func sound(_cue: String, at: Variant, gain: float) -> AudioStreamPlayer3D:
	if at is Vector3:
		boot_sound.global_position = at
	boot_sound.volume_db = gain
	if boot_sound.stream != null:
		boot_sound.play()
	return boot_sound
