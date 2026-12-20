extends RefCounted
## Lingchuan Civil Hall, night shift. A local prop, not an inventory item.
const Cord=preload("res://servicelead/tendon.gd")
enum { REEL, LIFT, HAND, RETURNING, FIT, SEATED }
enum { TAKE, ROLLER, PULL, STOP, RESET, CLAMP, GRILLE, SEEP, WHIR }
const HEIGHT:=1.78
const RADIUS:=.294
const WALK:=3.54
const START:=Vector3(.0,.0,9.34)
const GUIDE:=.844
const HOLDER:=1.106
const REEL_AT:=Vector3(.0,HOLDER,11.)
const STAND:=Vector3(.0,HOLDER,-11.)
const GLASS:=Vector3(.0,2.237,-11.081)
const END_A:=GLASS+Vector3(-.878,.0,.0)
const END_B:=GLASS+Vector3(.878,.0,.0)
const GATE:=Vector3(3.76,.0,-11.685)
const ENDZ:=-17.46
const CLEARANCE:=2.81
const LIFT_TIME:=.28
const FIT_TIME:=.334
const VIEW:=.26
const RAISE:=.343
const BLOOM:=1.243
const COMPLETE:=3.36
const LONG:=.99
var wire:=Cord.new()
var state:=REEL
var phase:=.0
var gate:=.0
var extension:=.0
var events:Array[Array]=[]
var warning:=.0
var taut:=.0
var hint_age:=.0
var seen_single:=false
var seen:=false
var matched:=.0
var finished:=false
var pickups:=0
var drops:=0
var refusals:=0
var bumps:=0
var seats:=0
var invalid_crossings:=0
var cue_lock:=.0
var spool:=.0
var fit_from:=Vector2.ZERO
var returning_speed:=.0
var closest_fault:=.0

func active(i:int)->bool:
	return not finished and ((i==0 and state==REEL) or (i==1 and state==HAND))

func touch(i:int,p:Vector3)->bool:
	if not active(i):return false
	var at:=Vector2(p.x,p.z)
	if p.y>.165:return false
	if i==0:
		if at.distance_to(Cord.DRUM)>2.04:return false
		state=LIFT
		pickups+=1
		wire.walk(at)
		events.push_back([TAKE,REEL_AT])
	else:
		if at.distance_to(Cord.KEY)>2.04 or at.distance_to(wire.tip)>.001:return false
		# The last reach must pay the distance all the way to the socket.
		# There is no way to pass by looking up, jumping or using shoulder.
		var reach:=wire.dock_cost()
		if reach>Cord.STOCK:
			if warning<1.5:events.push_back([STOP,p+Vector3.UP*GUIDE])
			refusals+=1
			warning=3.56
			closest_fault=reach-Cord.STOCK
			return false
		state=FIT
		seats+=1
		fit_from=at
		events.push_back([CLAMP,STAND])
	phase=.0
	warning=.0
	hint_age=.0
	taut=.0
	return true

func recall()->bool:
	if state!=HAND and state!=LIFT:return false
	drops+=1
	state=RETURNING
	phase=.0
	returning_speed=maxf(4.2,wire.used/1.91)
	warning=.0
	taut=.0
	events.push_back([RESET,tip_3d()])
	return true

func tethered()->bool:return state==HAND or state==LIFT
func tip_3d()->Vector3:return Vector3(wire.tip.x,HOLDER,wire.tip.y)

func tether(p:Vector3)->Vector3:
	if not tethered():return p
	var before:=wire.nodes.size()
	var before_m:=wire.used
	var tip:=wire.walk(Vector2(p.x,p.z))
	if wire.stalled:
		if taut<=.0:
			events.push_back([STOP,tip_3d()])
			bumps+=1
		taut=.91
	elif before!=wire.nodes.size() and cue_lock<=.0:
		events.push_back([ROLLER,Vector3(wire.nodes[-1].x,GUIDE,wire.nodes[-1].y) if wire.nodes.size()>1 else tip_3d()])
		cue_lock=.28
	spool+=absf(before_m-wire.used)
	if spool>=1.53:
		spool=.0
		events.push_back([PULL,tip_3d()])
	return Vector3(tip.x,p.y,tip.y)

func observe(dt:float,clear:bool)->void:
	if seen or finished:return
	var prior:=state==HAND
	var after:=state==SEATED and extension>=.99999
	if not clear or not (prior or after):
		matched=.0
		return
	matched+=dt
	if prior and matched>=VIEW:seen_single=true
	if after and seen_single and matched>=VIEW:seen=true

func advance(dt:float,p:Vector3)->void:
	if dt<=.0 or not is_finite(dt) or finished:return
	var old:=phase
	phase+=dt
	hint_age+=dt
	warning=maxf(.0,warning-dt)
	taut=maxf(.0,taut-dt)
	cue_lock=maxf(.0,cue_lock-dt)
	match state:
		LIFT:
			if phase>=LIFT_TIME:
				state=HAND
				phase=.0
		RETURNING:
			wire.draw_in(returning_speed*dt)
			if wire.used<.00001:
				wire.reset()
				state=REEL
				phase=.0
				spool=.0
				events.push_back([ROLLER,REEL_AT])
		FIT:
			wire.walk(fit_from.lerp(Cord.KEY,smoothstep(.0,FIT_TIME,phase)))
			if phase>=FIT_TIME:
				state=SEATED
				phase=.0
		SEATED:
			if old<RAISE and phase>=RAISE:events.push_back([GRILLE,GATE+Vector3.UP*1.617])
			if old<BLOOM and phase>=BLOOM:events.push_back([SEEP,GLASS])
			extension=smoothstep(BLOOM,COMPLETE,phase)
			gate=CLEARANCE*smoothstep(RAISE,RAISE+1.64,phase)
			# The corridor is independent of the optional observation.
			if p.z<ENDZ and absf(p.x)<1.412 and gate>2.56:finished=true

func coherent()->bool:
	if not wire.intact() or not is_finite(phase):return false
	if state<REEL or state>SEATED or extension<.0 or extension>1.:return false
	if pickups-drops-seats!=int(tethered()):return false
	if seats!=int(state==SEATED or state==FIT):return false
	if state==REEL and (wire.tip!=Cord.DRUM or wire.used>.0001):return false
	if state==SEATED and wire.tip.distance_to(Cord.KEY)>.0003:return false
	if state!=SEATED and (gate>.0 or extension>.0 or finished or seen):return false
	if seen and not seen_single:return false
	return true
