extends RefCounted
## Physical query for the fifth yard. This trajectory is shared by the
## authority query and the onlooker's mesh; views never adjudicate a grab.
const WARNING:float=.72
const TURN_START:float=1.73
const WITHDRAW:float=3.47
const FIRST_HOLD:float=.82
const DRAG_BEGIN:float=.66
const MAX_GRIP:float=1.64
const DRAG_SPEED:float=7.94
const ARM_HALF:float=1.07
const FRONT_REACH:float=.44
const PLAYER_RADIUS:float=.31

static func center_z(age:float,curtain:float,safe:float)->float:
	if age<=WARNING: return curtain+.03*smoothstep(.06,WARNING,age)
	if age<TURN_START:
		return lerpf(curtain+.03,curtain-3.49,smoothstep(WARNING,1.58,age))
	return lerpf(curtain-3.49,safe-.32,smoothstep(TURN_START,3.14,age))

static func moves_south(age:float)->bool:
	return age>=TURN_START

static func touches(foot:Vector3,alt:float,age:float,dt:float,lane_x:float,curtain:float,safe:float)->bool:
	if age<WARNING or age>WITHDRAW or foot.z>=safe or alt>1.48:
		return false
	if absf(foot.x-lane_x)>ARM_HALF+PLAYER_RADIUS:
		return false
	var z:float=center_z(age,curtain,safe)
	var prev:float=center_z(maxf(WARNING,age-clampf(dt,0.,.12)),curtain,safe)
	var r:float=FRONT_REACH+PLAYER_RADIUS*.73
	return foot.z>=minf(z,prev)-r and foot.z<=maxf(z,prev)+r
