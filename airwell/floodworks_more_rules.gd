extends "res://airwell/floodworks_rules.gd"
## Second/third span policy. First-span values continue to come from the proven slice.
const B2_NEAR := -91.80
const B2_FAR := -148.25
const C3_NEAR := -157.05
const C3_FAR := -212.90
const B2_X := 10.28
const C3_X := 5.0
const B2_Y := 7.25
const C3_Y := 10.75
const B2_WIDTH := 1.25
const C3_WIDTH := 1.22
const B2_WATER := Rect2(-5.64,-152.85,28.60,64.04)
const C3_WATER := Rect2(-7.80,-218.69,29.20,65.15)
const B2_ZONES := [Vector2(-101.8,.2),Vector2(-112.7,3.0),Vector2(-124.7,.2),Vector2(-137.4,3.0)]
const C3_ZONES := [Vector2(-166.8,.85),Vector2(-181.3,.85),Vector2(-198.5,3.15),Vector2(-207.3,3.15)]
const B2_ALCOVE := Vector2(11.74,-118.34)
# The two spans at the intake have independent sumps on either side.
# Keep all downstream ladder indices and basin IDs stable.
const INTAKE := [
	Rect2(-7.875,.15,6.175,7.55), Rect2(1.70,.15,6.175,7.55),
	Rect2(-7.875,-12.85,6.175,7.50), Rect2(1.70,-12.85,6.175,7.50)]
const EXTRA_LADDERS := [
	Vector3(B2_X+.90,B2_Y,B2_NEAR-.025),
	Vector3(B2_X+2.19,B2_Y,B2_ALCOVE.y),
	Vector3(B2_X+1.15,B2_Y,-138.61),
	Vector3(B2_X-1.05,B2_Y,B2_FAR+.035),
	Vector3(C3_X+1.56,C3_Y,C3_NEAR-.012),
	Vector3(C3_X-1.12,C3_Y,-176.80),
	Vector3(C3_X+1.14,C3_Y,-196.90),
	Vector3(C3_X-1.35,C3_Y,C3_FAR+.025),
	Vector3(-2.67,0,7.70),Vector3(-2.67,0,.15),
	Vector3(2.67,0,7.70),Vector3(2.67,0,.15),
	Vector3(-2.67,0,-5.35),Vector3(-2.67,0,-12.85),
	Vector3(2.67,0,-5.35),Vector3(2.67,0,-12.85),
]
const EXTRA_NORMALS := [
	Vector3(0,0,-1),Vector3(1,0,0),Vector3(1,0,0),Vector3(0,0,1),
	Vector3(0,0,-1),Vector3(-1,0,0),Vector3(1,0,0),Vector3(0,0,1),
	Vector3.FORWARD,Vector3.BACK,Vector3.FORWARD,Vector3.BACK,
	Vector3.FORWARD,Vector3.BACK,Vector3.FORWARD,Vector3.BACK,
]
# Open from D/return-water side. Two low ceiling screens are set at the back
# and a long side, leaving an actual exit toward the next ladder.
const POCKETS := [Rect2(14.2,-114.60,2.42,2.55),Rect2(13.8,-135.13,2.42,2.55)]
const UPPER_BANKS := [
	Vector3(B2_X,B2_Y,-90.75),Vector3(B2_X+.70,B2_Y,-148.86),
	Vector3(C3_X,C3_Y,-156.08),Vector3(C3_X,C3_Y,-215.0),
]
const FINAL_SWITCH := Vector3(6.80,C3_Y+1.08,-215.15)
const FINAL_EXIT_Z := -217.69
# Intake runs are surveyed from the C deck to the reachable side of a ladder.
# The same end points drive the pressure pipe, arrows and water force.
const FEEDS:=[Vector3(6.90,0,-163.1),Vector3(3.53,0,-182.8),Vector3(5.0,0,-201.0)]
const FLOW_WIDTH:=1.55
const FLOW_DEPTH:=-3.09
const FLOW_LADDERS:=[9,10,11]
var pocket_index:=-1
var current_basin:=0
var saves_under_cover:=0
var furthest:=0
var gate:=false
var gate_age:=0.0
var depth_sign:Dictionary={}

func basin(at:Vector3) -> int:
	var p:=Vector2(at.x,at.z)
	if at.z> -14.:
		for i in INTAKE.size():
			if INTAKE[i].has_point(p):return 3+i
		return -1
	if WET_RECT.has_point(p): return 0
	if B2_WATER.has_point(p): return 1
	if C3_WATER.has_point(p): return 2
	return -1

func in_water(at:Vector3) -> bool:
	return at.y<WATER_Y-.08 and basin(at)>=0

func where(at:Vector3) -> int:
	if at.z<NEAR_Z-.075 and at.z>FAR_Z+.075 and absf(at.y-FLOOR_Y)<.50 and absf(at.x-Survey.center_x(0,at.z))<WIDTH*.5+.27:
		return 0
	if at.z<B2_NEAR-.075 and at.z>B2_FAR+.075 and absf(at.y-B2_Y)<.50 and absf(at.x-Survey.center_x(1,at.z))<B2_WIDTH*.5+.27:
		return 1
	if at.z<C3_NEAR-.075 and at.z>C3_FAR+.075 and absf(at.y-C3_Y)<.50 and absf(at.x-Survey.center_x(2,at.z))<C3_WIDTH*.5+.27:
		return 2
	return -1

func bridge(at:Vector3) -> bool:
	return where(at)>=0

func winds_for(section:int) -> Array:
	if section==1: return B2_ZONES
	if section==2: return C3_ZONES
	return ZONES

const VENT_Z := -190.6
const PAD_TIME := 1.15
var bypass := false
var pad_seconds := 0.

func sample_bypass(dt:float,at:Vector3,grounded:bool) -> void:
	if gate or bypass:return
	var on_plate:=grounded and in_shelter(at) and absf(at.z-B2_ALCOVE.y)<1.65
	pad_seconds=minf(PAD_TIME,pad_seconds+dt) if on_plate else 0.
	bypass=pad_seconds>=PAD_TIME

# Warning precedes each discharge. The host clock drives force, sound and vapour.
func vent_phase() -> float:
	return 8. if gate else fposmod(time,9.)

func discharge() -> float:
	var t:=vent_phase()
	return smoothstep(1.35,1.62,t)*(1.-smoothstep(3.15,3.64,t))

func blowback(at:Vector3,low:bool,steady:bool) -> float:
	if low or steady or absf(at.x-C3_X)>1.22 or at.y<C3_Y-.22 or at.y>C3_Y+1.87:return 0.
	return 4.5*discharge()*(1.-smoothstep(.6,1.34,absf(at.z-VENT_Z)))

func zone_pulse(section:int, i:int) -> float:
	if gate:
		return 0.0
	var zones:=winds_for(section)
	var phase:=fposmod(time+zones[i].y,PERIOD)
	var scale:=.18 if bypass and section==1 and i>=2 else 1.
	return scale*smoothstep(.64,1.29,phase)*(1.0-smoothstep(2.30,3.28,phase))

func zone_direction(section:int,i:int) -> float:
	if section==1: return -1.0 if i%2==0 else 1.0
	if section==2: return 1.0 if i<2 else -1.0
	return direction(i)

func in_shelter(at:Vector3) -> bool:
	return at.x>11.20 and at.x<12.55 and absf(at.z-B2_ALCOVE.y)<2.73 and absf(at.y-B2_Y)<.5

func pulse(zone:int) -> float:
	return 0.0 if gate else super.pulse(zone)

func wind(at:Vector3) -> float:
	if gate or in_shelter(at): return 0.0
	var section:=where(at)
	if section<0:
		return 0.0
	if section==0: return super.wind(at)
	if section==1 and absf(at.z-B2_ALCOVE.y)<1.16:
		return 0.0
	var f:=0.0
	var zones:=winds_for(section)
	for i in zones.size():
		var edge:=1.0-smoothstep(2.1,4.38,absf(at.z-zones[i].x))
		f+=zone_pulse(section,i)*edge*zone_direction(section,i)*(4.84 if section==1 else 5.2)
	return f

func at_safe_platform(at:Vector3,grounded:bool) -> void:
	if not grounded: return
	if absf(at.y-FLOOR_Y)<.15:
		if at.z>=NEAR_Z and at.z< -25.72 and at.x>2.82 and at.x<9.86: checkpoint=0
		elif at.z<=FAR_Z and at.z> -86.42 and at.x>3.68 and at.x<10.44: checkpoint=1
	elif absf(at.y-B2_Y)<.15:
		if at.z>=B2_NEAR and at.z< -89.72 and at.x>8.30 and at.x<12.44: checkpoint=2
		elif at.z<=B2_FAR and at.z> -151.77 and at.x>7.08 and at.x<13.77: checkpoint=3
	elif absf(at.y-C3_Y)<.15:
		if at.z>=C3_NEAR and at.z< -154.65 and at.x>2.98 and at.x<7.30: checkpoint=4
		elif at.z<=C3_FAR and at.z> -218.32 and at.x>2.0 and at.x<8.54: checkpoint=5
	furthest=maxi(furthest,checkpoint)

func recovery() -> Vector3:
	# B has an overhead cross staircase further back than this short front apron.
	if checkpoint==1:
		return Vector3(LANE_X,FLOOR_Y,-83.92)
	return UPPER_BANKS[checkpoint-2] if checkpoint>=2 else super.recovery()

func begin_wet(at:Vector3,heading:float) -> void:
	super.begin_wet(at,heading)
	current_basin=basin(at)
	pocket_index=-1
	if current_basin>=3:
		var pool:Rect2=INTAKE[current_basin-3]
		var edge:=pool.get_center()
		var x:=pool.end.x-.57 if at.x<edge.x else pool.position.x+.57
		var z:=pool.end.y-.57 if at.z<edge.y else pool.position.y+.57
		monster=Vector3(x,DIVE_Y,z)
	elif current_basin>0:
		place_wake_behind(at,heading)

func feed_end(i:int)->Vector3:
	var number:int=FLOW_LADDERS[i]
	var p:=ladder_top(number)+ladder_normal(number)*.79
	return Vector3(p.x,0.,p.z)

func feed_at(at:Vector3)->int:
	if gate or at.z>C3_NEAR or at.z<C3_FAR or at.y>WATER_Y:return -1
	var flat:=Vector3(at.x,0.,at.z)
	for i in FEEDS.size():
		var start:Vector3=FEEDS[i]
		var end:=feed_end(i)
		var near:=Geometry3D.get_closest_point_to_segment(flat,start,end)
		if flat.distance_squared_to(near)<FLOW_WIDTH*FLOW_WIDTH:return i
	return -1

func swim_velocity(at:Vector3,previous:Vector3,axis:Vector2,yaw:float,dt:float,dive:bool,rise:bool) -> Vector3:
	var v:=super.swim_velocity(at,previous,axis,yaw,dt,dive,rise)
	if not dive or rise or at.y>FLOW_DEPTH or axis.length_squared()<.16:return v
	var i:=feed_at(at)
	if i<0:return v
	var end:=feed_end(i)
	var ahead:Vector3=FEEDS[i].direction_to(end)
	var heading:=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)
	if heading.dot(ahead)<.46:return v
	var offset:=end-Vector3(at.x,0.,at.z)
	var remaining:=offset.dot(ahead)
	var pull:=smoothstep(1.1,2.85,remaining)*smoothstep(.0,.38,FLOW_DEPTH-at.y)
	var thrust:=ahead*5.85+(offset-ahead*remaining).limit_length(1.)*2.5
	# Cap the horizontal target. Do not accumulate last tick's force or
	# override the common controller's vertical speed, float or reverse.
	v.x=lerpf(v.x,thrust.x,pull)
	v.z=lerpf(v.z,thrust.z,pull)
	return v

func cover(at:Vector3) -> int:
	if current_basin!=1:
		return -1
	for i in POCKETS.size():
		if POCKETS[i].has_point(Vector2(at.x,at.z)) and at.y>=DIVE_Y-.4 and at.y<WATER_Y:
			return i
	return -1

func place_wake_behind(at:Vector3,heading:float) -> void:
	var wet:Rect2=B2_WATER if current_basin==1 else C3_WATER
	var b:=Vector3(0,0,1).rotated(Vector3.UP,heading)
	var candidate:=at+b*8.4
	monster=Vector3(clampf(candidate.x,wet.position.x+.6,wet.end.x-.6),DIVE_Y,clampf(candidate.z,wet.position.y+.6,wet.end.y-.6))
	if flat_distance(monster,at)<6.3:
		var space:=Vector3(7.7 if at.x<wet.get_center().x else -7.7,0,3.2 if at.z<wet.get_center().y else -3.2)
		candidate=at+space
		monster=Vector3(clampf(candidate.x,wet.position.x+.6,wet.end.x-.6),DIVE_Y,clampf(candidate.z,wet.position.y+.6,wet.end.y-.6))

func advance_threat(dt:float,at:Vector3) -> void:
	if mode!=Mode.SWIM:
		return
	if current_basin<=0:
		super.advance_threat(dt,at)
		return
	var current:=cover(at)
	if current>=0:
		if current!=pocket_index:
			if threat==Threat.CHASE:
				saves_under_cover+=1
			cancel_threat()
			pocket_index=current
		return
	if pocket_index>=0:
		var from:Vector2=POCKETS[pocket_index].get_center()
		place_wake_behind(at,atan2(from.x-at.x,from.y-at.z))
		pocket_index=-1
	super.advance_threat(dt,at)

func ladder_top(i:int) -> Vector3:
	return LADDERS[i] if i<LADDERS.size() else EXTRA_LADDERS[i-LADDERS.size()]

func ladder_normal(i:int) -> Vector3:
	return LADDER_NORMALS[i] if i<LADDERS.size() else EXTRA_NORMALS[i-LADDERS.size()]

func ladder_at(at:Vector3,yaw:float) -> int:
	var first:=super.ladder_at(at,yaw)
	if first>=0 or mode!=Mode.SWIM or at.y>WATER_Y-.18 or at.y<DIVE_Y+.22:
		return first
	var face:=Vector3(0,0,-1).rotated(Vector3.UP,yaw)
	for i in EXTRA_LADDERS.size():
		var top:Vector3=EXTRA_LADDERS[i]
		var normal:Vector3=EXTRA_NORMALS[i]
		var anchor:=top+normal*.64
		var inset:float=(at-top).dot(normal)
		if inset>.37 and inset<1.62 and flat_distance(anchor,at)<1.03 and face.dot(-normal)>.10:
			return LADDERS.size()+i
	return -1

func climb_duration() -> float:
	return CLIMB_DURATION+.31*maxf(0.0,ladder_top(ladder).y-FLOOR_Y)

func climb_goal(dt:float) -> Vector3:
	if ladder<LADDERS.size():
		return super.climb_goal(dt)
	var duration:=climb_duration()
	climb_at=minf(duration,climb_at+dt)
	var t:=climb_at/duration
	var top:=ladder_top(ladder)
	var normal:=ladder_normal(ladder)
	var edge:=top+normal*.58
	if t<.18:
		return climb_from.lerp(Vector3(edge.x,climb_from.y,edge.z),smoothstep(0.0,.18,t))
	if t<.79:
		return Vector3(edge.x,lerpf(climb_from.y,top.y+.08,smoothstep(.18,.79,t)),edge.z)
	return Vector3(edge.x,top.y+.08,edge.z).lerp(top+Vector3.UP*.08-normal*.74,smoothstep(.79,1.0,t))

func climb_clear(at:Vector3) -> bool:
	if ladder<LADDERS.size():
		return super.climb_clear(at)
	var top:=ladder_top(ladder)
	return climb_at>=climb_duration() and at.y>top.y-.03 and (at-top).dot(ladder_normal(ladder))<-.30

func climb_timeout() -> bool:
	return climb_at>=climb_duration()

func switch_available(at:Vector3,grounded:bool) -> bool:
	return not gate and mode==Mode.LAND and grounded and furthest>=5 and absf(at.y-C3_Y)<.20 and flat_distance(at,FINAL_SWITCH)<1.19

func release_gate(at:Vector3,grounded:bool) -> bool:
	if not switch_available(at,grounded):
		return false
	gate=true
	gate_age=0.0
	return true

func run_clock(dt:float) -> void:
	super.run_clock(dt)
	if gate:
		gate_age=minf(1.35,gate_age+dt)

func can_leave(at:Vector3,grounded:bool) -> bool:
	return grounded and gate and gate_age>1.34 and at.z<FINAL_EXIT_Z and absf(at.x-C3_X)<1.10 and absf(at.y-C3_Y)<.16
