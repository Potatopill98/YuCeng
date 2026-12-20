extends RefCounted
## Shared water exposure, wind and recovery policy for the airwell.
const Swimming := preload("res://player/swimming.gd")
const Survey := preload("res://airwell/floodworks_path.gd")
enum Mode { LAND, SWIM, CLIMB, DOWN }
enum Threat { CLEAR, WARNING, CHASE }
const FLOOR_Y := 3.90
const WATER_Y := -.88
const FLOAT_Y := -2.27
const DIVE_Y := -3.76
const LANE_X := 7.20
const NEAR_Z := -28.30
const FAR_Z := -83.30
const WIDTH := 1.34
const WET_RECT := Rect2(-5.65,-87.45,25.30,61.80)
const BANKS := [Vector3(7.2,3.90,-27.06),Vector3(7.2,3.90,-84.64)]
const LADDERS := [
	Vector3(8.75,3.90,-28.32),
	Vector3(8.92,3.90,-46.45),
	Vector3(5.48,3.90,-65.00),
	Vector3(5.65,3.90,-83.27),
]
const LADDER_NORMALS := [Vector3(0,0,-1),Vector3(1,0,0),Vector3(-1,0,0),Vector3(0,0,1)]
const ZONES := [Vector2(-36.6,0),Vector2(-55.1,2.4),Vector2(-74.6,4.15)]
const PERIOD := 6.0
const WARNING_AT := 1.18
const LOCK_AT := 3.45
const MONSTER_PACE := 5.55
const KILL_DISTANCE := .79
const KILL_GRACE := .58
const SWIM_PACE := 3.25 * (2.0 / 3.0)
const CLIMB_DURATION := 1.75
const DOWN_DURATION := 1.13
var time := 0.0
var mode := Mode.LAND
var threat := Threat.CLEAR
var wet_time := 0.0
var entry_age:=1.
var chase_age := 0.0
var swim_from := Vector3.ZERO
var monster := Vector3.ZERO
var ladder := -1
var climb_at := 0.0
var climb_from := Vector3.ZERO
var down_at := 0.0
var checkpoint := -1
var slippage := 0.0
var slip_side := 1.0
var entered := 0
var alerts := 0
var locks := 0
var retreats := 0
var deaths := 0
var climbed := 0
# Solo advances time locally. Crew seats instead receive the shared fan clock,
# so the protection must expire even when run_clock() is not called per seat.
const GRIP_SECONDS := 1.0
var _grip_until := 0.0
var landing_grip:float:
	get: return clampf(_grip_until-time,0.0,GRIP_SECONDS)
	set(seconds): _grip_until=time+clampf(seconds,0.0,GRIP_SECONDS)

func run_clock(dt:float) -> void:
	if dt > 0.0 and is_finite(dt):
		time += dt

func in_water(at:Vector3) -> bool:
	return WET_RECT.has_point(Vector2(at.x,at.z)) and at.y < WATER_Y-.08

func at_safe_platform(at:Vector3, grounded:bool) -> void:
	if not grounded or absf(at.y-FLOOR_Y)>.15:
		return
	if at.z>=NEAR_Z and at.z< -25.72 and at.x>2.82 and at.x<9.86:
		checkpoint=maxi(0,checkpoint)
	elif at.z<=FAR_Z and at.z> -86.42 and at.x>3.68 and at.x<10.44:
		checkpoint=1

func recovery() -> Vector3:
	return BANKS[checkpoint] if checkpoint>=0 else Vector3(0,0,-25.83)

func bridge(at:Vector3) -> bool:
	return absf(at.x-Survey.center_x(0,at.z))<WIDTH*.5+.27 and absf(at.y-FLOOR_Y)<.50 and at.z<NEAR_Z-.075 and at.z>FAR_Z+.075

func pulse(zone:int) -> float:
	var phase := fposmod(time+ZONES[zone].y,PERIOD)
	return smoothstep(.64,1.29,phase)*(1.0-smoothstep(2.30,3.28,phase))

static func direction(zone:int) -> float:
	return -1.0 if zone==1 else 1.0

func wind(at:Vector3) -> float:
	if not bridge(at):
		return 0.0
	var force := 0.0
	for i in ZONES.size():
		var edge := 1.0-smoothstep(2.45,3.82,absf(at.z-ZONES[i].x))
		force += pulse(i)*edge*direction(i)*4.90
	return force

func dry_transport(dt:float,at:Vector3,fast:bool,crouched:bool,braced:bool) -> float:
	if not bridge(at) or landing_grip>0.0:
		slippage=0.0
		return 0.0
	var gust:=wind(at)
	# Wet grating only slides under an actual lateral load. The player
	# can sprint a calm window and arrest an incipient skid by bracing.
	if fast and not crouched and not braced and absf(gust)>.55:
		slip_side=signf(gust)
		slippage=minf(1.0,slippage+dt*smoothstep(.55,3.4,absf(gust))/.48)
	else:
		slippage=move_toward(slippage,0.0,dt*(8.0 if crouched or braced else 3.1))
	var reduced:=.033 if braced else (.085 if crouched else 1.0)
	return gust*reduced + slip_side*smoothstep(.22,.96,slippage)*2.4

func begin_wet(at:Vector3, heading:float) -> void:
	if mode != Mode.LAND:
		return
	mode=Mode.SWIM
	landing_grip=0.0
	wet_time=0.0
	chase_age=0.0
	threat=Threat.CLEAR
	slippage=0.0
	entry_age=0.
	entered+=1
	var back:=Vector3(0,0,1).rotated(Vector3.UP,heading)
	swim_from=at
	monster=Vector3(clampf(at.x+back.x*8.4,-5.25,19.25),DIVE_Y,clampf(at.z+back.z*8.4,-86.95,-26.10))
	# Spawn far enough to allow the published response window, even at the wall.
	if flat_distance(monster,at)<5.5:
		var inward:=Vector3(LANE_X+6.3,DIVE_Y,at.z-8.5 if at.z>-55.0 else at.z+8.5)
		monster=inward

static func flat_distance(a:Vector3,b:Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func swim_velocity(at:Vector3,previous:Vector3,axis:Vector2,yaw:float,dt:float,dive:bool,rise:bool) -> Vector3:
	entry_age=minf(1.,entry_age+dt)
	return Swimming.velocity(at,previous,axis,yaw,dt,dive,rise,FLOAT_Y,DIVE_Y,SWIM_PACE,entry_age)

func advance_threat(dt:float, at:Vector3) -> void:
	if mode != Mode.SWIM:
		return
	wet_time+=dt
	if threat==Threat.CLEAR and wet_time>=WARNING_AT:
		threat=Threat.WARNING
		alerts+=1
	if threat==Threat.WARNING and wet_time>=LOCK_AT:
		threat=Threat.CHASE
		locks+=1
		chase_age=0.0
	if threat!=Threat.CHASE:
		return
	chase_age+=dt
	var target:=Vector3(at.x,minf(WATER_Y-.18,at.y+1.05),at.z)
	monster=monster.move_toward(target,MONSTER_PACE*dt)
	if chase_age>=KILL_GRACE and flat_distance(monster,at)<KILL_DISTANCE and absf(monster.y-target.y)<.80:
		mode=Mode.DOWN
		down_at=0.0
		deaths+=1

func ladder_at(at:Vector3, yaw:float) -> int:
	if mode!=Mode.SWIM or at.y>WATER_Y-.18 or at.y<DIVE_Y+.22:
		return -1
	var face:=Vector3(0,0,-1).rotated(Vector3.UP,yaw)
	for i in LADDERS.size():
		var top:Vector3=LADDERS[i]
		var normal:Vector3=LADDER_NORMALS[i]
		var anchor:=top+normal*.64
		var inset:float=(at-top).dot(normal)
		if inset>.37 and inset<1.66 and flat_distance(anchor,at)<1.03 and face.dot(-normal)>.10:
			return i
	return -1

func latch_ladder(at:Vector3, yaw:float) -> bool:
	var index:=ladder_at(at,yaw)
	if index<0:
		return false
	ladder=index
	climb_at=0.0
	climb_from=at
	cancel_threat()
	mode=Mode.CLIMB
	return true

func cancel_threat() -> void:
	if threat!=Threat.CLEAR:
		retreats+=1
	threat=Threat.CLEAR
	wet_time=0.0
	chase_age=0.0

func climb_goal(dt:float) -> Vector3:
	climb_at=minf(CLIMB_DURATION,climb_at+dt)
	var t:=climb_at/CLIMB_DURATION
	var top:Vector3=LADDERS[ladder]
	var normal:Vector3=LADDER_NORMALS[ladder]
	var out:=top+normal*.58
	if t<.18:
		return climb_from.lerp(Vector3(out.x,climb_from.y,out.z),smoothstep(0.0,.18,t))
	if t<.78:
		return Vector3(out.x,lerpf(climb_from.y,top.y+.08,smoothstep(.18,.78,t)),out.z)
	return Vector3(out.x,top.y+.08,out.z).lerp(top+Vector3.UP*.08-normal*.74,smoothstep(.78,1.0,t))

func climb_clear(at:Vector3) -> bool:
	var top:Vector3=LADDERS[ladder]
	var normal:Vector3=LADDER_NORMALS[ladder]
	return climb_at>=CLIMB_DURATION and at.y>top.y-.03 and (at-top).dot(normal) < -.30

func end_climb(success:bool) -> void:
	mode=Mode.LAND if success else Mode.SWIM
	if success:
		climbed+=1
		landing_grip=GRIP_SECONDS
	else:
		# Rare blocked ascent (e.g. stale collision) returns control in water.
		wet_time=.0
	ladder=-1

func complete_down(dt:float) -> bool:
	down_at+=dt
	return down_at>=DOWN_DURATION

func respawn() -> void:
	landing_grip=0.0
	slippage=0.0
	threat=Threat.CLEAR
	wet_time=0.0
	chase_age=0.0
	down_at=0.0
	mode=Mode.LAND
