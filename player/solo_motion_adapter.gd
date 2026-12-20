extends "res://player/motion.gd"
## Solo levels feed the same player body as the original Round.
## Intents are sampled by the scene; movement/stamina/crouch/landing are not reimplemented here.
var gait := {p=Vector3.ZERO,alt=0.,air=false,crouch=0.,yaw=0.,pitch=0.,lit=false,down=false,fast=false,stamina=1.}
var _clock := 0.
var _jump_serial := 0

func spawn_at(at: Vector3, refill_stamina := false) -> void:
	gait.p = at
	if refill_stamina:
		gait.stamina = 1.
	reset(gait,_jump_serial)
	gait.alt = maxf(0.0,at.y)
	gait.p = Vector3(at.x,0.0,at.z)
	reset_physics_interpolation()

func cancel_intent() -> void:
	# Pause and authored movement cannot leave a pending jump or stale grace.
	# The actual body, velocity and stamina are unchanged.
	cancel_jump_intent()
	last_press = _jump_serial

func drive(dt: float, axis: Vector2, heading: float, tilt: float, lamp: bool,
		sprint: bool, crouch: bool, jump_pressed: bool,
		world_force := Vector3.ZERO, strength := 1.0) -> void:
	_clock += dt
	if jump_pressed:
		_jump_serial = (_jump_serial+1)&65535
	var axis_on_plate := axis.normalized()*clampf(strength,0.0,1.0)
	var packet := [axis_on_plate,heading,sprint and not crouch,lamp,_clock,
		clampf(tilt,-1.49,1.49),false,crouch,_jump_serial]
	advance(gait,packet,_clock,dt,false,false,world_force)

func crouch_drop() -> float:
	return DROP*float(gait.crouch)

## Only the level knows whether this capsule is wet. Keep its replicated gait
## coherent while the swim or ladder integrator owns the velocity.
func water_pose(heading: float, tilt: float, lamp: bool, is_moving: bool) -> void:
	gait.p = Vector3(position.x,0.,position.z)
	gait.alt = maxf(0.,position.y)
	gait.air = true
	gait.fast = false
	gait.crouch = 0.
	gait.yaw = heading
	gait.pitch = tilt
	gait.lit = lamp
	resize(0.)
	moving = is_moving
