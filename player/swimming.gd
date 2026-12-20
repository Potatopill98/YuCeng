extends RefCounted
## Shared water controller and skeletal pose. Chapters supply water limits,
## collision and hazards. Remote actors derive strokes from replicated motion.
enum { LAND, SWIM, CLIMB, DOWN }
var mode := LAND
var water_y := 0.
var phase := 0.
var effort := 0.
var depth := 0.
var bank := 0.
var forward := 0.
var plunge := 0.
var climb := 0.

static func velocity(at: Vector3, previous: Vector3, axis: Vector2, yaw: float, dt: float,
		dive: bool, rise: bool, float_y: float, dive_y: float, pace: float, entry_age:=1.) -> Vector3:
	var horizontal := Vector3(axis.x,0,axis.y).limit_length().rotated(Vector3.UP,yaw)*pace
	# After entry, neutral input holds depth. Only a deliberate ascent can
	# supply upward velocity. A released ascent must not coast to the surface.
	var aim_y:=minf(at.y,float_y+.15)
	if rise:
		aim_y=lerpf(dive_y,float_y+.15,smoothstep(.09,.34,entry_age))
	elif dive:
		aim_y=dive_y
	else:
		aim_y=lerpf(minf(aim_y,dive_y),aim_y,smoothstep(.54,.82,entry_age))
	horizontal.y = clampf((aim_y-at.y)*3.6,-4.6,3.25)
	return Vector3(move_toward(previous.x,horizontal.x,dt*14.2),
		move_toward(previous.y if rise else minf(0.,previous.y),horizontal.y,dt*14.),move_toward(previous.z,horizontal.z,dt*14.2))

func active() -> bool:
	return mode == SWIM or mode == CLIMB

func advance(displacement: Vector3, feet_y: float, dt: float) -> void:
	var step := displacement if displacement.length_squared()<.65*.65 else Vector3.ZERO
	var speed := step/maxf(.001,dt)
	var follow := 1.-exp(-7.*dt)
	# Vertical kick follows the actual ascent, including a blocked dive.
	bank=lerpf(bank,clampf(speed.x/3.,-1.,1.),follow)
	forward=lerpf(forward,clampf(speed.z/3.,-1.,1.),follow)
	var drive := Vector2(speed.x,speed.z).length()+.32*absf(speed.y)
	effort = lerpf(effort,smoothstep(.09,1.95,drive),follow)
	depth = lerpf(depth,smoothstep(.02,.57,water_y-feet_y-1.57),follow)
	plunge = lerpf(plunge,clampf(-speed.y*.31,-1.,1.),follow)
	if mode == CLIMB:
		# A rung every 32 cm. Hands hold still when the climber stops.
		climb = fposmod(climb+step.y*PI/.32,TAU)
	else:
		phase = fposmod(phase+dt*lerpf(2.35,5.52,effort),TAU)

func pose(body, pitch: float) -> void:
	if mode == CLIMB:
		_pose_climb(body)
		return
	var drive := maxf(effort,.52*depth)
	var lean := .21+.89*drive+.28*depth+.25*plunge+.39*minf(0.,forward)
	var roll := (.035+.126*drive)*sin(phase)-bank*.23
	# Keep the head near the capsule eye as the hips rise behind it.
	var hip := 1.56-.63*cos(lean)+.024*sin(2.*phase)
	body.rig.set_bone_pose_position(body.bones.Hips,Vector3(.024*sin(phase),hip,-.45*sin(lean)))
	body.turn("Hips",lean,bank*.35,roll)
	for sign_value in [-1.,1.]:
		var side := "L" if sign_value>0. else "R"
		var kick := float(sign_value)*sin(phase*2.+.35)
		var tuck := .5+.5*float(sign_value)*cos(phase*2.)
		body.turn("Leg"+side,-.20-.35*(1.-drive)+kick*(.32+.077*drive),0.,sign_value*(.29-.21*drive))
		body.turn("Knee"+side,.18+(.83-.38*drive)*tuck)
		body.turn("Foot"+side,.23+.31*drive-.24*tuck,sign_value*.11)
	if body.local_legs: return
	var aim := clampf(pitch,-.86,.86)
	var recovery := .5-.5*cos(phase)
	var sweep := maxf(0.,sin(phase))
	body.turn("Spine",-.076,roll*.46-bank*.17,-.07*bank)
	body.turn("Chest",-.06,-roll*1.54-bank*.18,-.18*roll)
	body.turn("Neck",-.30*lean-.16*aim+.058*sin(phase*2.))
	body.turn("Head",-.53*lean-.61*aim,-.08*sin(phase),-roll*.6)
	# One arm sculls while the torch arm braces against the current.
	body.turn("ArmL",-lean-1.07+.97*recovery+drive*(1.23*recovery-.28),-.18*sweep,.28+.93*sweep)
	body.turn("ElbowL",-.38-.29*recovery-.75*maxf(0.,-sin(phase)))
	body.turn("WristL",-.22*sweep,.25*sin(phase))
	body.turn("ArmR",-lean-.68-.35*aim+.07*sin(phase),.05,-.18)
	body.turn("ElbowR",-.76-.55*aim-.056*sin(phase))
	body.turn("WristR",.016*cos(phase))
	body.number.position.y = 1.96+.025*sin(phase*2.)

func _pose_climb(body) -> void:
	var reach := sin(climb)
	body.rig.set_bone_pose_position(body.bones.Hips,Vector3(.036*reach,.89-.045*cos(2.*climb),-.14))
	body.turn("Hips",.12,.13*reach)
	for sign_value in [-1.,1.]:
		var side := "L" if sign_value>0. else "R"
		var up := .5+.5*reach*float(sign_value)
		body.turn("Leg"+side,-1.16+.95*up,0.,.14*sign_value)
		body.turn("Knee"+side,1.77-1.46*up)
		body.turn("Foot"+side,-.69+.48*up)
		if body.local_legs: continue
		body.turn("Arm"+side,-.51-1.93*up,0.,.18*sign_value)
		body.turn("Elbow"+side,-1.88+1.46*up)
		body.turn("Wrist"+side,.12)
	if body.local_legs: return
	body.turn("Spine",.14,-.21*reach)
	body.turn("Chest",-.09)
	body.turn("Neck",-.12)
	body.turn("Head",-.27)
	body.number.position.y = 1.93
