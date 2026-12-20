extends RefCounted
## The two strokes are independent. No random branch, life counter, helper
## teleport, hidden floor or checkpoint. The real guards protect the open gap.
enum { APART, DRAW, LOWER, PASS, RAISE, SPREAD }
enum { KNELL, DRIVE, SEAT, LOCK, PAWL, GRIT, CHALK, AIR, RAIN }
const AXIS:=[Vector3(-1.83,0,0),Vector3(1.83,0,-23.5)]
const LEDGE:=[7.86,-7.86]
const START:=Vector3(-1.83,0,12.41)
const END_Z:=-36.114
const END_X:=-3.357
const STRIDE:=3.73
const WIDTH:=2.49
const ACCESS:=7.12
## Binary-exact shoulder and half-depth keep centre rays closed in bay B.
const LEAF:=3.625
const GATE:=4.142
const HEIGHT:=1.347
const STROKE:=1.635
const CLEAR:=.573
const SPAN:=GATE+CLEAR
const DRAW_FOR:=2.02
const DOWN_FOR:=.731
const UP_FOR:=.791
const APART_FOR:=3.294
const HOLD_FOR:=4.611
const REVEAL_FOR:=9.66
const WATCH:=.31
const LINE_X:=-.681
const LINE_Y:=-.191
const RULER_X:=-.992
const RULER_Y:=-.788
var phase:=[APART,APART]
var elapsed:=[.0,1.106]
var split:=[STROKE,STROKE]
var guard:=[HEIGHT,HEIGHT]
var held:=[false,false]
var caps:=[0,0]
var turns:=[0,0]
var reversals:=[0,0]
var contacts:=[0,0]
var crosses:=[-1,-1]
var entry_mark:=[false,false]
var age:=.0
var hold_left:=.0
var presentation:=false
var bound:=false
var finished:=false
var first_seen:=false
var both_seen:=false
var observed:=.0
var events:Array[Array]=[]

static func within(i:int,p:Vector3)->bool:
	var v:=p-Vector3(AXIS[i])
	return absf(v.x)<WIDTH+.398 and absf(v.z)<SPAN

static func distance_z(i:int,p:Vector3)->float:return p.z-Vector3(AXIS[i]).z

func passable(i:int)->bool:
	return phase[i]==PASS and split[i]==.0 and guard[i]==.0

func emit_sound(i:int,id:int,y:=.0)->void:
	events.append([id,Vector3(AXIS[i])+Vector3.UP*y,i])

func step(i:int,dt:float,p:Vector3)->void:
	var offset:=distance_z(i,p)
	var inside:=within(i,p)
	if offset>ACCESS-.9:entry_mark[i]=false
	if inside:entry_mark[i]=true
	if crosses[i]==-1 and offset< -ACCESS-.083:
		crosses[i]=int(not entry_mark[i])
	if i==1 and not presentation and ((entry_mark[i] and offset< -GATE-.413) or crosses[i]>=0):
		# Keep the just-completed joint together for a few seconds so
		# someone who takes the inspection spur can look at it.
		presentation=true
		hold_left=REVEAL_FOR
	if i==1 and hold_left>0. and phase[i]==PASS:hold_left=maxf(.0,hold_left-dt)
	elapsed[i]+=dt
	var t:float=elapsed[i]
	match phase[i]:
		APART:
			if t>=APART_FOR:
				phase[i]=DRAW
				elapsed[i]=.0
				emit_sound(i,DRIVE,-.47)
		DRAW:
			split[i]=STROKE*(1.-smoothstep(.0,DRAW_FOR,t))
			if t>=DRAW_FOR:
				split[i]=.0
				elapsed[i]=.0
				phase[i]=LOWER
				emit_sound(i,SEAT)
		LOWER:
			guard[i]=maxf(.0,float(guard[i])-HEIGHT*dt/DOWN_FOR)
			if guard[i]<=.00001:
				guard[i]=.0
				phase[i]=PASS
				elapsed[i]=.0
				emit_sound(i,LOCK,.33)
		PASS:
			if t<HOLD_FOR or (i==1 and hold_left>0.):return
			if inside:
				if not held[i]:
					held[i]=true
					caps[i]+=1
					emit_sound(i,PAWL,-.127)
				return
			held[i]=false
			phase[i]=RAISE
			elapsed[i]=.0
			emit_sound(i,KNELL,1.424)
		RAISE:
			# An approaching toe or airborne body wins while either barrier
			# is moving. Reverse the guard, not the player. The leaves are
			# still closed. On the next attempt a full pass time is available.
			if inside:
				phase[i]=LOWER
				elapsed[i]=.0
				reversals[i]+=1
				emit_sound(i,PAWL,-.127)
				return
			guard[i]=HEIGHT*smoothstep(.0,UP_FOR,t)
			if t>=UP_FOR:
				guard[i]=HEIGHT
				phase[i]=SPREAD
				elapsed[i]=.0
				if i==1 and presentation and hold_left<=.0 and not bound:
					bound=true
					events.append([CHALK,Vector3(LINE_X,LINE_Y,AXIS[1].z),i])
				emit_sound(i,DRIVE,-.47)
		SPREAD:
			split[i]=STROKE*smoothstep(.0,DRAW_FOR,t)
			if t>=DRAW_FOR:
				split[i]=STROKE
				turns[i]+=1
				phase[i]=APART
				elapsed[i]=.0
				emit_sound(i,SEAT,-.14)

func advance(dt:float,p:Vector3)->void:
	if not is_finite(dt) or dt<=.0 or not p.is_finite() or finished:return
	age+=dt
	for i in 2:step(i,dt,p)
	if p.z<END_Z and absf(p.x-END_X)<1.527 and crosses.min()>=0:finished=true

func observe(dt:float,clear_sight:bool)->void:
	if both_seen or finished:return
	var shut:bool=split[1]==.0 and presentation
	var open:bool=split[1]>=STROKE-.0001 and bound
	if not clear_sight or not (open or shut):
		observed=.0
		return
	observed+=dt
	if shut and observed>=WATCH:first_seen=true
	if open and first_seen and observed>=WATCH:both_seen=true

func coherent()->bool:
	for i in 2:
		if split[i]<.0 or split[i]>STROKE or guard[i]<.0 or guard[i]>HEIGHT:return false
		if split[i]>.00001 and guard[i]<HEIGHT-.00001:return false
		if held[i] and not passable(i):return false
		if crosses[i] not in [-1,0,1]:return false
	return not (bound and not presentation or both_seen and not first_seen or finished and crosses.min()<0)
