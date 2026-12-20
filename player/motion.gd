extends CharacterBody3D

# Only the host owns collision and vertical velocity. Tasks, enemy navigation
# and triggers use floor coordinates. The visual offset travels separately.
const STAND=1.76
const DROP=.47
const GRAVITY=15.8
const IMPULSE=4.58
const COYOTE_TIME=.12
const STAND_REQUEST_TIME=.23
const MAX_SPRINT_CARRY=.90
const SPRINT_CARRY_TIME=.24
const CARRY_TURN_DOT=.55
const WALK=2.68
const SPRINT=4.92
const SNEAK=1.34
var capsule=CollisionShape3D.new()
var last_press=0
var _stand_request=0.
var _coyote_left=0.
var _floor_checked=false
var _runup_time=0.
var _runup_pace=0.
var _runup_dir=Vector3.ZERO
var _carry_left=0.
var _carry_time=0.
var _carry_pace=0.
var _carry_dir=Vector3.ZERO
var peak=0.
var landing_noise=0.
var moving=false
var escape_speed=0.
var walk_speed:float=WALK
var sprint_speed:float=SPRINT
var sneak_speed:float=SNEAK

# The active body's peers are still solid. Only their crowns are not floors.
# Populated by the host's existing-round policy. Solo/preview movement takes
# the exact original no-query path.
var peer_floor_actors:Array[CharacterBody3D]=[]:
	set(value):
		peer_floor_actors=value
		_peer_only_floor=false
		_peer_escape=Vector3.ZERO
var _peer_only_floor=false
var _peer_escape:=Vector3.ZERO
var _support_params:PhysicsTestMotionParameters3D
var _support_hit:PhysicsTestMotionResult3D


func set_ground_pace(walk:float,sprint:float,sneak:float=SNEAK)->void:
	# Authored chapter pacing; all posture and movement rules remain shared.
	if not (is_finite(walk) and is_finite(sprint) and is_finite(sneak)):
		return
	if sneak<=0. or walk<sneak or sprint<walk:
		return
	walk_speed=walk
	sprint_speed=sprint
	sneak_speed=sneak

func _init():
	collision_layer=0
	floor_snap_length=.055
	floor_max_angle=deg_to_rad(40.)
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.radius=.31
	add_child(capsule)
	resize(0.)

func resize(amount):
	var h=STAND-DROP*amount
	capsule.shape.height=h
	capsule.position.y=h*.5

# Scene input can preserve its own interaction locks and still forward this edge.
func can_start_ground_jump()->bool:
	return (_floor_checked and is_on_floor()) or _coyote_left>0.

func _clear_runup()->void:
	_runup_time=0.
	_runup_pace=0.
	_runup_dir=Vector3.ZERO

func cancel_jump_intent()->void:
	_stand_request=0.
	_coyote_left=0.
	_peer_only_floor=false
	_peer_escape=Vector3.ZERO
	_clear_runup()
	_carry_left=0.

func _take_runup(dir:Vector3,allowed:bool)->void:
	_carry_left=0.
	var carried:=minf(MAX_SPRINT_CARRY,_runup_pace-walk_speed)
	if allowed and carried>0. and _runup_time>0. and dir.dot(_runup_dir)>CARRY_TURN_DOT:
		# Only retain a fraction of speed already earned by actual paid sprint
		# steps. The tail cannot outlast those steps or carry into another jump.
		_carry_time=_runup_time
		_carry_left=_carry_time
		_carry_pace=carried
		_carry_dir=_runup_dir
	_clear_runup()

func reset(a,press):
	last_press=press
	moving=false
	cancel_jump_intent()
	_floor_checked=false
	peak=0.
	landing_noise=0.
	escape_speed=0.
	velocity=Vector3.ZERO
	position=a.p
	a.alt=0.
	a.air=false
	a.crouch=0.
	resize(0.)

func advance(a,cmd,clock,dt,locked,escape=false,transport=Vector3.ZERO):
	var live=clock-cmd[4]<.38
	var press=cmd[8] if cmd.size()>8 else last_press
	var tapped=press!=last_press
	last_press=press
	landing_noise=maxf(0.,landing_noise-dt)
	if locked:
		cancel_jump_intent()
		_floor_checked=false
	if locked and a.down:
		# Keep the real floor height, including on stairs and under beams.
		moving=false
		a.fast=false
		velocity=Vector3(0.,maxf(-16.,velocity.y-GRAVITY*dt),0.)
		if a.air:
			move_and_slide()
			a.alt=maxf(0.,position.y)
			a.air=not is_on_floor()
		else: velocity=Vector3.ZERO
		return
	if locked:
		if a.air or a.crouch>0. or a.alt>.002:
			reset(a,press)
		moving=false
		a.fast=false
		return
	a.yaw=cmd[1]
	a.pitch=cmd[5]
	a.lit=cmd[3]
	var dir:=Vector3(cmd[0].x,0,cmd[0].y).rotated(Vector3.UP,a.yaw) if live else Vector3.ZERO
	var heading:=dir.normalized()
	var low=live and cmd.size()>7 and cmd[7]
	var own_drive:bool=not escape and live and not low and transport.is_zero_approx() and get_platform_velocity().is_zero_approx()
	var grounded:=_floor_checked and is_on_floor()
	_coyote_left=maxf(0.,_coyote_left-dt)
	var can_jump:=grounded or _coyote_left>0.
	# A qualified press may finish standing up, but never waits for a landing.
	_stand_request=maxf(0.,_stand_request-dt) if can_jump else 0.
	if tapped and live and can_jump: _stand_request=STAND_REQUEST_TIME
	var target=1. if low and _stand_request<=0. and not a.air else 0.
	var amount=move_toward(a.crouch,target,dt*6.25)
	# Sweep the existing capsule upwards before restoring standing height.
	if amount<a.crouch and test_move(global_transform,up_direction*((a.crouch-amount)*DROP+.002)):
		amount=a.crouch
	if amount!=a.crouch:
		a.crouch=amount
		resize(amount)
	# Crossgrade free walking: the wall landing has a rotated, orthonormal
	# body basis. Project into that frame for the same jump/gravity step.
	var wall:=up_direction!=Vector3.UP
	if wall:velocity=basis.transposed()*velocity
	var was_air=a.air
	var jumped:bool=_stand_request>0. and a.crouch<=0.
	if jumped:
		_stand_request=0.
		_coyote_left=0.
		_take_runup(heading,own_drive and a.stamina>.01)
		velocity.y=IMPULSE
		peak=position.dot(up_direction) if wall else position.y
	a.fast=cmd[2] and not low and a.crouch==0. and dir.length_squared()>.1 and a.stamina>.01
	if escape: a.stamina=1.
	elif a.fast: a.stamina=maxf(0.,a.stamina-.203*dt)
	elif not jumped and not was_air and (low or not cmd[2] or dir==Vector3.ZERO):
		a.stamina=minf(1.,a.stamina+dt*.151)
	var speed=sprint_speed if a.fast else lerpf(walk_speed,sneak_speed,a.crouch)
	if _carry_left>0.:
		var alignment:=heading.dot(_carry_dir)
		if not own_drive or a.crouch>0. or a.stamina<=.01 or alignment<=CARRY_TURN_DOT:
			_carry_left=0.
		else:
			if not a.fast:
				var fraction:=clampf((alignment-CARRY_TURN_DOT)/(1.-CARRY_TURN_DOT),0.,1.)
				speed=minf(sprint_speed,speed+_carry_pace*(_carry_left/_carry_time)*fraction)
			_carry_left=maxf(0.,_carry_left-dt)
	if escape:
		# Holding Shift and Ctrl keeps momentum through the low pipe.
		var slide=cmd[2] and a.crouch>0. and live
		speed=8. if a.fast else 6.95 if slide else lerpf(4.2,SNEAK,a.crouch)
		escape_speed=move_toward(escape_speed,speed if dir.length_squared()>.001 else 0.,dt*27.)
		speed=escape_speed
	velocity.x=dir.x*speed+transport.x
	velocity.z=dir.z*speed+transport.z
	if _peer_escape!=Vector3.ZERO:
		# Slide off a teammate by motion, never change either position here.
		var drift:=maxf(0.,1.5-Vector3(velocity.x,0.,velocity.z).dot(_peer_escape))
		velocity.x+=_peer_escape.x*drift
		velocity.z+=_peer_escape.z*drift
	velocity.y=maxf(-16.,velocity.y-GRAVITY*dt)
	if wall:velocity=basis*velocity
	move_and_slide()
	a.air=not _sample_authored_floor(heading)
	if a.air:
		# Only leaving a real floor while grounded earns the one-use window.
		# Launches (including being carried upward) cannot earn a second jump.
		if _peer_only_floor:
			_coyote_left=0.
			_stand_request=0.
			_carry_left=0.
		elif grounded and not jumped and velocity.dot(up_direction)<=.001: _coyote_left=COYOTE_TIME
	else:
		_coyote_left=0.
		_carry_left=0.
		if not grounded: _stand_request=0.
	_floor_checked=not a.air
	var at:=basis.transposed()*position if wall else position
	a.alt=maxf(0.,at.y)
	a.p=Vector3(at.x,0,at.z)
	var step:=get_position_delta()
	if wall:step=basis.transposed()*step
	moving=Vector2(step.x,step.z).length_squared()>.00000001
	if not moving: a.fast=false
	if not jumped and grounded and a.fast and own_drive and get_platform_velocity().is_zero_approx():
		var pace:=clampf(step.dot(heading)/dt,0.,sprint_speed) if dt>0. else 0.
		if pace>walk_speed+.025:
			_runup_time=minf(SPRINT_CARRY_TIME,(_runup_time if heading.dot(_runup_dir)>CARRY_TURN_DOT else 0.)+dt)
			_runup_pace=pace
			_runup_dir=heading
		else:
			_clear_runup()
	elif grounded or not a.air or _coyote_left<=0. or not own_drive:
		_clear_runup()
	peak=maxf(peak,at.y)
	if not a.air:
		if was_air and peak-at.y>.16: landing_noise=.39
		peak=at.y

func _sample_authored_floor(heading:Vector3)->bool:
	_peer_only_floor=false
	_peer_escape=Vector3.ZERO
	if not is_on_floor(): return false
	if peer_floor_actors.size()<2 or up_direction!=Vector3.UP: return true
	var other_under:CharacterBody3D
	var best:=INF
	var at:=global_position
	for peer in peer_floor_actors:
		if not is_instance_valid(peer) or peer==self: continue
		var d:=at-peer.global_position
		var horizontal:=Vector2(d.x,d.z).length_squared()
		# With two .31m capsules and a forty-degree floor limit, a
		# floor-like head contact is confined to this feet/crest band.
		# Wider side contacts keep the normal handling and need no probe.
		var h:float=peer.get("capsule").shape.height
		if horizontal<.43*.43 and horizontal<best and d.y>h-.20 and d.y<h+floor_snap_length+.018:
			best=horizontal
			other_under=peer
	if not other_under: return true
	if not _support_params:
		_support_params=PhysicsTestMotionParameters3D.new()
		_support_hit=PhysicsTestMotionResult3D.new()
	var excluded:Array[RID]=[]
	for peer in peer_floor_actors:
		if is_instance_valid(peer) and peer!=self: excluded.append(peer.get_rid())
	_support_params.exclude_bodies=excluded
	_support_params.from=global_transform
	_support_params.margin=safe_margin
	_support_params.max_collisions=4
	_support_params.collide_separation_ray=true
	_support_params.recovery_as_collision=true
	_support_params.motion=-up_direction*maxf(floor_snap_length+.006,safe_margin)
	if PhysicsServer3D.body_test_motion(get_rid(),_support_params,_support_hit):
		for i in _support_hit.get_collision_count():
			if _support_hit.get_collision_normal(i).dot(up_direction)>=cos(floor_max_angle+.01): return true
	_peer_only_floor=true
	var off:=at-other_under.global_position
	off.y=0.
	off=off.normalized() if off.length_squared()>.0025 else (heading if heading.length_squared()>.5 else Vector3.FORWARD)
	# Pick a physical way out when exactly centred or boxed beside a rail.
	# This clearance check excludes teammates; the actual movement below
	# still goes through the normal world AND teammate collision masks.
	_support_params.recovery_as_collision=false
	for angle in [0.,PI*.25,-PI*.25,PI*.5,-PI*.5,PI*.75,-PI*.75,PI]:
		var escape:=off.rotated(Vector3.UP,angle)
		_support_params.motion=escape*.10
		if not PhysicsServer3D.body_test_motion(get_rid(),_support_params,_support_hit):
			_peer_escape=escape
			break
	return false

func audible_radius(a):
	if a.down: return 0.
	if landing_noise>0.: return 10.
	if a.air: return 0.
	if a.fast: return 15.
	if moving and a.crouch<.25: return 3.6
	return 0.
