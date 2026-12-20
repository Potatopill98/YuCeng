extends RefCounted
## Latches are mechanical events, not invisible player portals. The repeat is
## an accessible, separately furnished room on the same continuous floor.
enum { NONE, PULL, TAKE, PROP, LIFT, PUT_BACK, SHIFT, CLEAR, SNUG }
enum { ON_MARK, IN_HAND, IN_JAMB }
const START:=Vector3(0.,.045,5.68)
const SPEED:=3.05
const JAMB:=.97
const LENGTH:=1.94
const HALF_THICK:=.049
const RADIUS:=.294
const FULL:=PI*.499
const HELD:=PI*71./180.
const STOP_D:=.226
const STOP_W:=.20
const STOP_H:=.315
const REPEAT:=-10.
const FAR:=-16.65
const RACK:=Vector3(1.48,0.,FAR+1.61)
const EXIT_Z:=-22.68
const RAIL:=Vector3(-1.03,0.,FAR-1.71)
const ORIGIN:=Vector3(-JAMB,0,0)
const BACK:=Vector3(JAMB,0,FAR)
const SCREEN:=Vector3(-JAMB,0,REPEAT)
var stop:=ON_MARK
var leaf:=0.
var opening:=false
var pulled_from:=0
var stalled:=false
var seated:=false
var screen:=0.
var other:=0.
var stir:=0.
var reveal:=false
var other_stop:=RAIL
var finished:=false
var visited:=false
var closures:=0
var pulls:=0
var braces:=0
var lifts:=0
var seats:=0
var last_at:=Vector3.ZERO
var boot_dist:=0.
var steps:=0
var slid:=false
var met:=false
var bumped:=0
var elapsed:=0.
var far_step:=0

static func mark(far:=false)->Vector3:
	var p:=ORIGIN+Vector3(1.43,0.,HALF_THICK+STOP_D).rotated(Vector3.UP,HELD)
	if far:return Vector3(-p.x,.0,FAR+p.z)
	return p

static func _box_dist(p:Vector3,c:Vector3,theta:float,hx:float,hz:float)->float:
	var q:=(p-c).rotated(Vector3.UP,-theta)
	return Vector2(maxf(0.,absf(q.x)-hx),maxf(0.,absf(q.z)-hz)).length()

static func clearance(p:Vector3,hinge:Vector3,angle:float,mirror:=false)->float:
	var turn:=-angle if mirror else angle
	var center:=hinge+Vector3(-JAMB if mirror else JAMB,0.,0.).rotated(Vector3.UP,turn)
	return _box_dist(p,center,turn,JAMB,HALF_THICK)

func sees_pocket(p:Vector3)->bool:
	# No interaction from behind the metal leaf, even if its handle is near.
	var relative:=(p-ORIGIN).rotated(Vector3.UP,-leaf)
	return p.z<.08 and relative.z>HALF_THICK and distance(p,mark())<1.72

static func crowded(p:Vector3,c:Vector3,theta:float)->bool:
	return _box_dist(p,c,theta,STOP_W,STOP_D)<RADIUS+.032

static func distance(p:Vector3,q:Vector3)->float:
	return Vector2(p.x-q.x,p.z-q.z).length()

func target(p:Vector3,on_ground:bool)->int:
	if not on_ground or finished:return NONE
	if distance(p,RACK)<1.81:
		if stop==ON_MARK:return TAKE
		if stop==IN_HAND:return SHIFT if crowded(p,RACK,0.) else PUT_BACK
	if absf(p.x)>1.55 or p.z>1.91 or p.z< -2.49:return NONE
	if stalled:return CLEAR
	if stop==IN_JAMB:
		if sees_pocket(p):return LIFT if seated else SNUG
		return NONE
	if not opening and leaf<FULL-.005:return PULL
	if stop==IN_HAND and leaf>=FULL-.005 and sees_pocket(p):
		return SHIFT if crowded(p,mark(),HELD) else PROP
	return NONE

func first_swing(p:Vector3)->bool:
	return p.z< -1.04 and leaf>0. and not visited and not opening and not stalled and stop!=IN_JAMB

func use(p:Vector3,floor_ok:bool)->int:
	var choice:=target(p,floor_ok)
	match choice:
		PULL:
			opening=true
			pulled_from=1 if p.z>=0. else -1
			pulls+=1
		TAKE:stop=IN_HAND
		PUT_BACK:stop=ON_MARK
		PROP:
			stop=IN_JAMB
			opening=false
			seated=false
			braces+=1
		LIFT:
			stop=IN_HAND
			seated=false
			opening=false
			lifts+=1
	return choice

## Sweep in angular steps of at most 0.6 degrees; even a slow frame cannot
## send a moving edge across the player's capsule. No impulse, no crush.
func sweep(p:Vector3,hinge:Vector3,a:float,b:float,mirror:=false)->float:
	var count:=maxi(1,ceili(absf(b-a)/.010))
	var prev:=a
	for i in count:
		var next:=lerpf(a,b,float(i+1)/count)
		var next_d:=clearance(p,hinge,next,mirror)
		# One can press the handle while leaning on the push side. Always
		# allow separating motion; only an approaching edge can be blocked.
		if next_d<RADIUS+.011 and next_d<=clearance(p,hinge,prev,mirror):return prev
		prev=next
	return b

func _close(dt:float,p:Vector3)->void:
	if opening and leaf>=FULL:
		if p.z*float(pulled_from)< -1.04 or distance(p,Vector3.ZERO)>2.68:
			opening=false
	var aim:=FULL if opening else (HELD if stop==IN_JAMB else 0.)
	var before:=leaf
	var requested:=move_toward(leaf,aim,dt*(2.12 if opening else 1.62))
	if leaf!=requested:leaf=sweep(p,ORIGIN,leaf,requested)
	var blocked:=leaf!=requested
	if blocked and not stalled:bumped+=1
	stalled=blocked
	if leaf==0. and before>0.:
		closures+=1
		if p.z<0.:visited=true
	if leaf==HELD and stop==IN_JAMB and not seated:
		seated=true
		seats+=1
	# The first full click on the corridor side releases a self-closing
	# privacy screen. It catches against the alcove and stays folded.
	if visited and screen<FULL:
		screen=sweep(p,SCREEN,screen,move_toward(screen,FULL,dt*1.51))

func _far(dt:float,p:Vector3)->void:
	if seated and p.z<REPEAT+.35 and not reveal:
		reveal=true
		far_step=1
	# Taking back the stop is not the event; the return is armed only by
	# the first physical latch. Standing in the arc postpones it safely.
	if not seated and reveal and leaf==0. and p.z>FAR+2.:
		far_step=4
	if not reveal:return
	match far_step:
		1:
			other=sweep(p,BACK,other,move_toward(other,FULL,dt*1.025),true)
			if other==FULL:far_step=2
		2:
			var next:=move_toward(stir,1.,dt*1.87)
			var proposed:=RAIL.lerp(mark(true),smoothstep(0.,1.,next))
			if not crowded(p,proposed,-HELD):
				other_stop=proposed
				stir=next
			if stir==1.:
				slid=true
				far_step=3
		3:
			other=sweep(p,BACK,other,move_toward(other,HELD,dt*.83),true)
			if other==HELD:met=true
		4:
			# Take the pressure off before drawing the block away.
			if stir>0.:
				other=move_toward(other,FULL,dt*1.62)
				if other==FULL:
					stir=move_toward(stir,0.,dt*1.87)
					other_stop=RAIL.lerp(mark(true),smoothstep(0.,1.,stir))
			else:
				other=move_toward(other,0.,dt*1.65)
				if other==0.:
					reveal=false
					slid=false
					met=false
					far_step=0

func tick(p:Vector3,dt:float,ground:bool,travel:Vector3)->void:
	if finished:return
	elapsed+=dt
	if ground:
		boot_dist+=Vector2(travel.x,travel.z).length()
		if boot_dist>=.653:
			boot_dist=fmod(boot_dist,.653)
			steps+=1
			last_at=p
	_close(dt,p)
	_far(dt,p)
	if p.z<EXIT_Z and absf(p.x)<1.21 and seated and met:finished=true
