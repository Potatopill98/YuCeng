extends Node3D

const Worker = preload("res://player/worker.gd")
const VIEW_SCALE = .39
var hand
var legs
var lift = 0.
var sprint = 0.
var moving = 0.
var sway = Vector2.ZERO
var previous = Vector2.ZERO
var use_time = 0.
var lamp
var slot = -1

var stroke_arm: MeshInstance3D

func equip(g,player):
	mount_view(g.level,g.cam,player,Vector2(g.pitch,g.game.local_yaw))

func mount_view(level,camera: Camera3D,player: int,angles: Vector2) -> void:
	slot = player
	legs = Worker.new()
	add_child(legs)
	legs.construct(level,slot,true)
	# Place the eye ahead of the chest without adding camera rotation to gait distance.
	legs.rig.position.z = -.357
	hand = Worker.HAND.instantiate()
	camera.add_child(hand)
	lamp = Worker.dress(hand,level,slot,true)
	# Moving the whole view model closer preserves its angular size at walls.
	hand.scale = Vector3.ONE*VIEW_SCALE
	previous = angles

func hide_kit():
	if hand:
		hand.hide()
		legs.hide()
	if stroke_arm: stroke_arm.hide()

func update(g,st,dt):
	if slot<0: equip(g,st.slot)
	if st.down:
		hide_kit()
		return
	pose_view(dt,g.level,g.current+Vector3.UP*g.foot_height,g.pitch,g.game.local_yaw,
		st.crouch,st.fast,st.air,g.game.local_axis.length()>.1,g.pace,g.screen_time,
		g.impact,g.torch.visible,not (g.note or g.panel>=0))

func pose_view(dt: float,level,feet: Vector3,pitch: float,yaw: float,crouch: float,
		fast: bool,air: bool,walking: bool,pace: float,clock: float,impact: float,
		lit: bool,show_hand: bool) -> void:
	legs.visible = pitch<-.62
	legs.position = feet
	legs.rotation.y = yaw+PI
	legs.animate(dt,level,false,fast,0.,crouch,air)
	hand.visible = show_hand
	var t = 1.-exp(-dt*11.)
	var angles = Vector2(pitch,yaw)
	sway = (sway+(angles-previous)*.41).limit_length(.105)*exp(-dt*9.)
	previous = angles
	use_time = maxf(0.,use_time-dt)
	var dip = sin(use_time*PI/.41)
	lift = lerpf(lift,1. if lit else 0.,t)
	sprint = lerpf(sprint,1. if fast else 0.,t)
	moving = lerpf(moving,1. if walking and not air else 0.,t)
	var sweep = sin(pace*.5)*moving*(1.-crouch*.66)
	var bounce = cos(pace)*moving*(1.-crouch*.78)
	var breath = sin(clock*2.18)
	hand.position = Vector3(.251-.018*lift+.014*sweep+.025*sprint*sweep,
		-.2+.028*lift+.003*breath+.008*bounce-.017*sprint-.065*dip-.017*crouch-.022*legs.tucked+.02*impact,-.449-.015*lift+.022*sprint*sweep)*VIEW_SCALE
	hand.rotation = Vector3(-.13+.235*lift+.018*bounce-.2*dip-sway.x-.105*legs.tucked+.09*impact,
		.32+.09*sprint*sweep-sway.y,-.24+.055*sweep+.04*breath-.17*sprint)
	lamp.set_shader_parameter("powered",lift)
	if show_hand and legs.swim.active():
		_stroke(level,legs.swim)
	elif stroke_arm:
		stroke_arm.hide()

# Reuse the workwear glove, cuff, fabric and tape, with the same player colour.
# Keep only left forearm triangles. This happens once on entering water, never
# each frame, and never for dry chapters. No second torch or extra skeleton.
func _make_arm(level) -> MeshInstance3D:
	var model = Worker.BODY.instantiate()
	var rig: Skeleton3D = model.get_node("Skeleton3D")
	var coat: Mesh = rig.get_node("Coat").mesh
	var forearm := rig.find_bone("ElbowL")
	var wrist := rig.find_bone("WristL")
	var mesh := ArrayMesh.new()
	for i in coat.get_surface_count():
		var source := coat.surface_get_material(i)
		if source.resource_name not in ["Serge","Rubber","Tape","Uniform"]: continue
		var arrays := coat.surface_get_arrays(i)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var selected := PackedInt32Array()
		for face in range(0,indices.size(),3):
			var bone := bones[4*indices[face]]
			if bone == forearm or bone == wrist:
				selected.append(indices[face])
				selected.append(indices[face+1])
				selected.append(indices[face+2])
		if selected.is_empty(): continue
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		arrays[Mesh.ARRAY_INDEX] = selected
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,source)
	model.free()
	var arm := MeshInstance3D.new()
	arm.mesh = mesh
	arm.name = "PaddleArm"
	var mount := Node3D.new()
	hand.get_parent().add_child(mount)
	mount.add_child(arm)
	mount.scale = Vector3.ONE*VIEW_SCALE
	Worker.dress(mount,level,slot,true)
	return arm

func _stroke(level,swim) -> void:
	if not stroke_arm: stroke_arm = _make_arm(level)
	stroke_arm.show()
	var phase: float = swim.phase
	var reach := .5+.5*cos(phase)
	var drive: float = swim.effort
	var swing := sin(phase)
	var wrist := Vector3(-.25-.105*swing,-.28+.112*reach-.044*swing,-.31-.19*reach)
	wrist += Vector3(.08*reach,-.041*swim.plunge,-.089*reach)*drive
	wrist.x+=swim.bank*.055
	wrist.y+=swim.depth*.026
	var twist:float= -.65-.46*swing+swim.bank*.31
	if swim.mode == swim.CLIMB:
		var pull := sin(swim.climb)
		wrist = Vector3(-.207,-.095+.159*pull,-.469-.05*cos(swim.climb))
		twist = -.27
		hand.position += Vector3(.014,-.087*pull,.052)*VIEW_SCALE
		hand.rotation.x -= .22*pull
	else:
		hand.position += Vector3(.018*swing,.033*(1.-reach)-.022*swim.plunge,-.064*drive)*VIEW_SCALE
		hand.rotation += Vector3(-.073*swing,.031*drive,-.081*swing)
	# Worker's authored left wrist and elbow in the GLB rest frame.
	var direction := (wrist-Vector3(-.33,-.43,-.139)).normalized()
	var rest := Vector3(-.008,-.276,-.047).normalized()
	stroke_arm.basis = Basis(direction,twist)*Basis(Quaternion(rest,direction))*Basis(Vector3.UP,PI)
	stroke_arm.position = wrist-stroke_arm.basis*Vector3(.266,.858,.035)
