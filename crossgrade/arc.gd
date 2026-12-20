extends RefCounted
## Coordinates: both flights point along -Z. On the second flight, +Y
## points to the right and -X is up. Only the worker changes their basis.
const RADIUS:=3.2
const ARC:=PI*.5*RADIUS
const LEAVES:=32
const RISE:=2.88
const RUN:=8.0
const WIDTH:=5.18
const HALF_BAND:=2.23
const DOCK:=1.083
const LIMIT:=1.56
const SLOT:=1.375
const REST:=.421
const STRIDE:=2.279
const CROSS_STRIDE:=1.412
const GRAVITY:=16.338
const START:=Vector3(-2.558,-RISE,19.952)
const FRAME:=Vector3(.258,3.184,-2.842)
const STANDOFF:=.522
const HINGE:=FRAME+Vector3.BACK*STANDOFF
const LENGTH:=1.078
const LATCH:=Vector3(2.468,1.079,-20.742)
const SHUTTER_Z:=-21.09
const SLIDE:=2.937
const CLOCK:=1.849
const SWEEP:=2.218
const UP_B:=Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK)
const POST_B:=Vector3(RADIUS,RADIUS,0.)
enum Phase {FREE, UNBOLT, ON_RAIL, SECURE}
enum Sound {TOE, PULL, CLASP, WIRE, KNOCK, OPEN, HUM, TREAD}
var phase:=Phase.FREE
var age:=.0
var face:=0
var direction:=1.
var speed:=.0
var s:=-DOCK
var pinned_z:=.0
var latch:=.0
var turn_age:=.0
var last_press:=-10.
var attempts:=0
var transits:=0
var returns:=0
var reversals:=0
var pendulum_age:=-1.
var pendulum:=.0
var exit_age:=-1.
var shutter:=.0
var finished:=false
var memory_a:=.0
var memory_b:=.0
var held:=.0
var missed:=false
var witnessed:=false
var clicks:Array[Array]=[]

static func basis_for(plane:int)->Basis:
	return Basis.IDENTITY if plane==0 else UP_B

static func terrain(plane:int,d:float)->float:
	var f:=clampf((d-8.)/RUN,.0,1.) if plane==1 else clampf((d+16.)/RUN,.0,1.)
	return RISE*(f if plane==1 else f-1.)

static func place(plane:int,u:float,h:float,d:float)->Vector3:
	return Vector3(u,h,-d) if plane==0 else POST_B+Vector3(-h,u,-d)

static func local_on(plane:int,p:Vector3)->Vector3:
	return p if plane==0 else Vector3(p.y-RADIUS,RADIUS-p.x,p.z)

static func pose(q:float)->Basis:
	if q<=.0:return Basis.IDENTITY
	if q>=ARC:return UP_B
	return Basis(Vector3.BACK,q/RADIUS)

static func foot(q:float,z:float)->Vector3:
	if q<=.0:return Vector3(q,.0,z)
	if q>=ARC:return POST_B+Vector3(.0,q-ARC,z)
	return Vector3.UP*RADIUS-pose(q).y*RADIUS+Vector3.BACK*z

static func pin(angle:float)->Vector3:
	return HINGE+Vector3.DOWN.rotated(Vector3.BACK,-PI*.5*angle)*LENGTH

static func in_slot(plane:int,p:Vector3)->bool:
	var a:=local_on(plane,p)
	var gap:float=a.x*(-1. if plane==0 else 1.)
	return gap>=.194 and gap<=LIMIT and absf(a.z)<=SLOT and absf(a.y)<.021

func active()->bool:return phase!=Phase.FREE
func can_leave()->bool:return face==1 and not active() and shutter>=SLIDE and not finished

func touch(p:Vector3,on_floor:bool)->bool:
	if finished or not on_floor:return false
	if active():
		# Reversing never changes position, yaw or the current tangent.
		if phase==Phase.SECURE or age-last_press<.232:return false
		direction=-direction
		last_press=age
		reversals+=1
		clicks.append([Sound.PULL,p])
		return true
	if not in_slot(face,p):return false
	phase=Phase.UNBOLT
	speed=.0
	s=p.x if face==0 else ARC+p.y-RADIUS
	pinned_z=p.z
	direction=1. if face==0 else -1.
	last_press=age
	latch=.0
	turn_age=.0
	attempts+=1
	clicks.append([Sound.PULL,p])
	return true

func release_exit()->void:
	if finished or active() or face!=1 or exit_age>=.0:return
	exit_age=.0
	clicks.append([Sound.OPEN,place(1,LATCH.x,RISE+1.755,-SHUTTER_Z)])

func advance(dt:float)->void:
	if finished:return
	age+=dt
	if active():turn_age+=dt
	match phase:
		Phase.UNBOLT:
			latch=minf(1.,latch+dt/REST)
			if latch==1.:phase=Phase.ON_RAIL
		Phase.ON_RAIL:
			speed=move_toward(speed,direction*CROSS_STRIDE,dt*5.06)
			s=clampf(s+speed*dt,-LIMIT,ARC+LIMIT)
			# Already safe if the player cancels before passing their own landing.
			if (s>=ARC+DOCK and direction>0.) or (s<=-DOCK and direction<0.):
				speed=.0
				phase=Phase.SECURE
				var side:=int(s>ARC*.5)
				if side!=face:transits+=1
				else:returns+=1
				face=side
				clicks.append([Sound.CLASP,foot(s,pinned_z)])
		Phase.SECURE:
			latch=maxf(.0,latch-dt/REST)
			if latch==.0:
				phase=Phase.FREE
				if face==1 and pendulum_age<.0:pendulum_age=.0
	if pendulum_age>=.0 and pendulum_age<CLOCK+SWEEP+.95:
		var last:=pendulum_age
		pendulum_age+=dt
		pendulum=smoothstep(CLOCK,CLOCK+SWEEP,pendulum_age)
		if last<CLOCK and pendulum_age>=CLOCK:clicks.append([Sound.WIRE,HINGE])
		if last<CLOCK+SWEEP and pendulum_age>=CLOCK+SWEEP:clicks.append([Sound.KNOCK,pin(1.)])
	if exit_age>=.0 and shutter<SLIDE:
		exit_age+=dt
		shutter=SLIDE*smoothstep(.144,1.684,exit_age)

func confirm(p:Vector3,on_floor:bool)->void:
	if not can_leave() or not on_floor:return
	var u:=local_on(face,p)
	if u.z<SHUTTER_Z-.913 and absf(u.x-LATCH.x)<1.492 and absf(u.y-RISE)<.021:finished=true

func observe(dt:float,seen:bool)->void:
	if finished or missed or witnessed:return
	var live:=seen and not active()
	if pendulum_age<.0:
		if memory_a<.308:memory_a=memory_a+dt if live and face==0 else .0
	elif pendulum_age<CLOCK:
		memory_b=memory_b+dt if live and face==1 else .0
	elif memory_a<.308 or memory_b<.293 or not live or face!=1:
		missed=true
	elif pendulum==1.:
		held+=dt
		witnessed=held>=.383

func valid()->bool:
	if not is_finite(s) or not is_finite(latch) or not is_finite(speed):return false
	if s< -LIMIT-.0001 or s>ARC+LIMIT+.0001 or absf(pinned_z)>SLOT+.00001:return false
	if latch<.0 or latch>1. or pendulum<.0 or pendulum>1. or shutter<.0 or shutter>SLIDE:return false
	if active() and phase==Phase.ON_RAIL and latch!=1.:return false
	if not active() and (latch!=.0 or speed!=.0):return false
	if witnessed and (missed or pendulum<1. or memory_a<.308 or memory_b<.293):return false
	if face!=transits%2 or attempts<transits+returns:return false
	if finished and (face!=1 or active() or shutter<SLIDE):return false
	return true
