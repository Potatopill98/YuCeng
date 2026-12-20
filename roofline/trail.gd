extends RefCounted
## Route geometry and intent. No Actor access, camera, forced turn, clock race or save.
enum { WALK, LESSON, OUT, CART, RETURN }
const START:=Vector3(.0,.05,5.63)
const Z0:=-9.42
const Z1:=-26.
const Z2:=-28.34
const SLOT:=23.80
const OFFSET:=.445
const GRAB_Y:=1.345
const X0:=Vector2(3.,9.8)
const X1:=Vector2(17.,35.)
const RESPAWN:=[Vector3(1.43,.013,Z0),Vector3(11.46,.013,Z0),
	Vector3(15.32,.013,Z1),Vector3(36.69,.013,Z2)]
const HATCH:=Vector2(18.25,34.25)
const HALL_Z:=-44.4
const FAR_X:=75.04
const MARK:=Vector3(68.05,1.74,-9.37)
const WALK_SPEED:=3.92
const HAND_SPEED:=2.53
const LOW_SPEED:=1.71
const NET_Y:=-1.09
var mode:=WALK
var checkpoint:=0
var trolley:=Z1
var origin:=OUT
var crouch:=false
var recover:=.0
var rescue_count:=0
var mounts:=0
var handoffs:=0
var slides:=0
var paces:=0
var overhang:=0
var low_steps:=0
var drags:=0
var stride:=.0
var ongoing:=.0
var entered:=false
var outer:=false
var inner:=false
var reached:=false
var watch:=.0
var reveal:=.0
var saw_drop:=false
var saw_close:=false
var saw_reply:=false
var saw_rows:=false
var finished:=false
var net_message:=.0
var last_attempt:=.0
var arrival:=.0

static func in_gallery(p:Vector3)->bool:
	return absf(p.z-HALL_Z)<1.48 and p.x>HATCH.x-2.79 and p.x<HATCH.y+2.79

static func blocked(p:Vector3)->bool:
	# Capsule radius plus margin; collision under the entire rigid cladding.
	return absf(p.z-HALL_Z)<1.6 and p.x>HATCH.x-.37 and p.x<HATCH.y+.37

static func dock(p:Vector3)->int:
	for i in RESPAWN.size():
		var post:Vector3=RESPAWN[i]
		var reach:=p.x-post.x if i%2==0 else post.x-p.x
		var across:=p.z-post.z
		if reach>=-.05 and reach<=1.81 and across>=-.314 and across<=.514 and absf(p.y)<.072:
			return i
	return -1

func prompt(p:Vector3,floor_ok:bool)->int:
	if mode!=WALK or crouch or recover>0. or not floor_ok:return -1
	return dock(p)

func grab(p:Vector3,floor_ok:bool)->bool:
	var i:=prompt(p,floor_ok)
	if i<0:return false
	checkpoint=i
	mode=LESSON if i<2 else (OUT if i==2 else RETURN)
	mounts+=1
	if i>=2:trolley=Z1 if i==2 else Z2
	stride=0.
	return true

func release()->void:
	mode=WALK
	stride=0.

func edge(p:Vector3)->bool:
	return (mode==OUT or mode==RETURN) and absf(p.x-SLOT)<.16 and absf(p.z-rail_z())<.036

func transfer(p:Vector3)->bool:
	if not edge(p):return false
	trolley=rail_z()
	origin=mode
	mode=CART
	slides+=1
	return true

func rail_z()->float:
	match mode:
		LESSON:return Z0
		OUT:return Z1
		RETURN:return Z2
	return trolley

func axis()->Vector3:
	return Vector3.FORWARD if mode==CART else Vector3.RIGHT

func forward_intent()->float:
	if mode==CART:return -1. if origin==RETURN else 1.
	return -1. if checkpoint%2==1 else 1.

func already_across()->bool:
	return (mode==RETURN and checkpoint==2) or (mode==OUT and checkpoint==3)

func speed(v:Vector3)->float:
	var wanted:=v.dot(axis())
	if absf(wanted)<.11:return .0
	return signf(wanted)*minf(1.,absf(wanted)*1.25)

func command(p:Vector3,v:Vector3,dt:float)->Vector3:
	var run:=speed(v)
	var goal:=p
	if mode==CART:
		goal.x=move_toward(p.x,SLOT,HAND_SPEED*dt)
		if absf(p.x-SLOT)<.012:goal.z=clampf(p.z-run*dt*1.648,Z2,Z1)
	else:
		goal.z=move_toward(p.z,rail_z(),HAND_SPEED*dt)
		if absf(p.z-rail_z())<.012:
			goal.x=p.x+run*dt*HAND_SPEED
			if mode==OUT:goal.x=minf(goal.x,SLOT)
			if mode==RETURN:goal.x=maxf(goal.x,SLOT)
	# Only dip once the real capsule has cleared each lip.
	var hole:=X0 if mode==LESSON else X1
	var margin:=minf(goal.x-hole.x,hole.y-goal.x)
	goal.y=-.216*smoothstep(.42,1.19,margin)
	if margin<.052:goal.y=-.729*dt
	return (goal-p)/dt

func seated(p:Vector3,v:Vector3,floor_ok:bool)->void:
	var run:=speed(v)
	if mode==CART:
		trolley=clampf(p.z,Z2,Z1)
		if absf(p.x-SLOT)<.012:
			if run>.0 and p.z<=Z2+.001:
				mode=RETURN
				handoffs+=1
			elif run<.0 and p.z>=Z1-.001:
				mode=OUT
				handoffs+=1
		return
	if not floor_ok:return
	var gap:=X0 if mode==LESSON else X1
	if (p.x>gap.y+.831 and run>0.) or (p.x<gap.x-.831 and run<0.):
		release()

func mark_launch(p:Vector3,floor_ok:bool)->void:
	if mode!=WALK or not floor_ok or p.y<-.04:return
	# A rounded foot can still touch the floor for several ticks after the
	# body has passed the edge. Never infer a *new* dock from the open gap.
	if p.x<=X0.x:checkpoint=0
	elif p.x>=X0.y and p.x<=X1.x:checkpoint=1 if p.z>-17.36 else 2
	elif p.x>=X1.y:checkpoint=3

func landed(p:Vector3,floor_ok:bool)->bool:
	if mode!=WALK or recover>0.:return false
	if (p.y<-.64 and floor_ok) or p.y< -1.71:
		recover=.73
		rescue_count+=1
		net_message=2.74
		return true
	return false

func walk(dt:float,p:Vector3,d:float,floor_ok:bool,watch_close:bool,watch_row:bool)->void:
	net_message=maxf(.0,net_message-dt)
	last_attempt=maxf(.0,last_attempt-dt)
	arrival=maxf(.0,arrival-dt)
	if mode!=WALK or (floor_ok and p.y>-.17):
		stride+=d
		var period:=.469 if mode!=WALK else (.548 if crouch else .782)
		if stride>=period:
			stride-=period
			if mode!=WALK:drags+=1
			elif crouch:low_steps+=1
			else:paces+=1
	if mode!=WALK:overhang+=1
	if p.x>10.19 and p.y>=-.04:entered=true
	if p.x>34.73 and p.z>-29.38 and p.z< -27.42 and mode==RETURN and checkpoint==2:outer=true
	if crouch and p.x>HATCH.y+.17 and absf(p.z-HALL_Z)<1.45:inner=true
	if p.x>56. and p.y>=-.04:reached=true
	if reached and watch_close and floor_ok:watch+=dt
	else:watch=.0
	if watch>.159 or reveal>0.:
		reveal=minf(3.82,reveal+dt)
		# A belated look at the settled clothes must not create a witness.
		# Require a moving and a settled phase on either side, in that order.
		if watch_close and reveal>=.17 and reveal<=.614:saw_drop=true
		if saw_drop and watch_close and watch_row and reveal>=.699 and reveal<=1.422:saw_close=true
		if saw_close and watch_row and reveal>=1.587 and reveal<=2.032:saw_reply=true
		if saw_reply and watch_row and reveal>=2.114 and reveal<=2.674:saw_rows=true
	if floor_ok and p.z< -15.21 and p.x>61.49 and p.x<64.51:finished=true

static func cuff(t:float)->float:
	# A pin holds the upper seam. One drop with a muted recoil, never a flap.
	if t<=.0:return .0
	return smoothstep(.0,.678,t)+.041*sin((t-.678)*12.91)*smoothstep(.53,.688,t)*(1.-smoothstep(.7,1.29,t))
