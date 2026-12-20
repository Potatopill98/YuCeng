extends RefCounted
## The carrier is not an integer inventory. One location, one embossed cap.
## The sealed domestic slot has no inventory code path.
enum { BIN, LIFT, HAND, FEED, LINE, DOCK }
enum { TAKE, INJECT, PASS, PRESS, DROP, RATCHET, SHOE, SLOT, TICK, MOTOR }
const HEIGHT:=1.78
const RADIUS:=.294
const WALK:=3.52
const START:=Vector3(0.,0.,11.84)
const TRAY:=Vector3(.0,1.072,.12)
const A:=Vector3(-1.43,1.46,-.077)
const B:=Vector3(1.43,1.46,-.077)
const READER:=Vector3(2.857,1.524,-.077)
const MAIL:=Vector3(3.726,1.524,-.077)
const HUB:=Vector3(.0,2.46,-.077)
const TARGETS:=[TRAY,A,B]
const GATE:=Vector3(5.74,.0,-.64)
const CLEARANCE:=2.75
const LIFT_TIME:=.305
const FEED_TIME:=.267
const DOOR_TIME:=1.56
const EYELET:=.79
const RISE:=.78
const CRUISE:=1.04
const FALL:=.93
const REST:=.34
const PIN:=.47
const SLOT_SHOW:=2.15
const LOOK:=.21
const LATCH:=.27
const SWITCH:=RISE+REST
const CORNER:=SWITCH+CRUISE
const LENGTH:=CORNER+FALL
const ENDZ:=-11.388
var state:=BIN
var stamped:=false
var route:=0
var correct:=false
var phase:=.0
var slot_age:=-1.
var offset:=.0
var gate:=.0
var recess:=.0
var shoe:=.0
var cylinder:=TRAY
var seen_blank:=false
var seen:=false
var matched:=.0
var finished:=false
var events:Array[Array]=[]
var pickups:=0
var sends:=0
var loops:=0
var returns:=0
var bites:=0
var invalid_crossings:=0

func active(i:int)->bool:
	if finished or i<0 or i>2:return false
	return (state==BIN and i==0) or (state==HAND and i!=0)

func touch(i:int)->bool:
	if not active(i):return false
	phase=.0
	if state==BIN:
		state=LIFT
		pickups+=1
		events.push_back([TAKE,TRAY])
	else:
		state=FEED
		route=i
		correct=(i==2 and stamped)
		sends+=1
		events.push_back([INJECT,TARGETS[i]])
	return true

func upper()->Vector3:
	return Vector3(TARGETS[route].x,HUB.y,HUB.z)
func across()->Vector3:
	return Vector3(READER.x,HUB.y,HUB.z) if correct else HUB

func _roll(t:float)->float:
	# Brisk in the glass, gentler into the stops. Not a fluid simulation.
	var x:=clampf(t,.0,1.)
	return lerpf(x,smoothstep(.0,1.,x),.58)

func _travel(before:float)->void:
	var start:Vector3=TARGETS[route]
	var top:=upper()
	var next:=across()
	var accepting:=READER if correct else TRAY
	if phase<RISE:
		cylinder=start.lerp(top,_roll(phase/RISE))
	elif phase<SWITCH:
		cylinder=top
	elif phase<CORNER:
		cylinder=top.lerp(next,_roll((phase-SWITCH)/CRUISE))
	else:
		cylinder=next.lerp(accepting,_roll((phase-CORNER)/FALL))
	if route==1:
		shoe=smoothstep(RISE-.049,RISE+.153,phase)*(1.-smoothstep(RISE+.19,SWITCH+.036,phase))
		if before<RISE+.153 and phase>=RISE+.153:
			events.push_back([PRESS,top])
			stamped=true
			bites+=1
	else:
		recess=smoothstep(.24,.67,phase)*(1.-smoothstep(CORNER,CORNER+.351,phase))*(-1. if not correct else 1.)
	if before<SWITCH and phase>=SWITCH:events.push_back([TICK,top])
	if before<CORNER and phase>=CORNER:events.push_back([TICK,next])
	if phase<LENGTH:return
	phase=.0
	shoe=.0
	recess=.0
	cylinder=accepting
	if correct:
		state=DOCK
		slot_age=.0
		events.push_back([RATCHET,READER])
	else:
		state=BIN
		loops+=1
		if route==2:returns+=1
		events.push_back([DROP,TRAY])

func observe(dt:float,in_frame:bool)->void:
	# Optional witnessed echo, never a prerequisite for swinging the gate.
	if seen:return
	if not in_frame or (state==DOCK and offset<.999):
		matched=.0
		return
	matched+=dt
	if state!=DOCK and matched>=LOOK:seen_blank=true
	if state==DOCK and seen_blank and matched>=LOOK:seen=true

func advance(dt:float,p:Vector3)->void:
	if finished or dt<=.0 or not is_finite(dt):return
	var before:=phase
	phase+=dt
	match state:
		LIFT:
			if phase>=LIFT_TIME:
				state=HAND
				phase=.0
		FEED:
			if phase>=FEED_TIME:
				state=LINE
				phase=.0
				cylinder=TARGETS[route]
				events.push_back([PASS,cylinder])
		LINE:_travel(before)
		DOCK:
			var old:=slot_age
			slot_age+=dt
			if old<LATCH and slot_age>=LATCH:events.push_back([SHOE,GATE+Vector3.UP])
			if old<1.018 and slot_age>=1.018:events.push_back([SLOT,MAIL])
			if old<SLOT_SHOW and slot_age>=SLOT_SHOW:events.push_back([TICK,MAIL])
			gate=CLEARANCE*smoothstep(LATCH,LATCH+DOOR_TIME,slot_age)
			offset=smoothstep(1.071,SLOT_SHOW,slot_age)
	if p.z<ENDZ and absf(p.x+3.85)<1.252 and state==DOCK and gate>2.63:
		finished=true

func coherent()->bool:
	if not is_finite(phase) or state<0 or state>DOCK:return false
	if not cylinder.is_finite() or offset<.0 or offset>1.:return false
	if sends-loops!=int(state==FEED or state==LINE or state==DOCK):return false
	if pickups-sends!=int(state==LIFT or state==HAND):return false
	if state==DOCK and (not stamped or not correct or route!=2 or cylinder!=READER):return false
	if state!=DOCK and (finished or gate!=.0 or offset!=.0):return false
	return true
