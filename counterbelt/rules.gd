extends RefCounted
## One load, one receiving cradle. The floor clock is independent of the player.
enum { FREE, GRIPPED, PARKED }
enum { GRAB, LET_GO, RUBBER, BUMPER, CLAMP, HOIST, SINK, HUM, WATER }
const START:=Vector3(.0,.0,8.47)
const BOX:=Vector3(.0,.0,6.859)
const CATCH:=Vector3(-2.086,.0,-14.683)
const STRIDE:=3.46
const DRIFT:=1.438
const LANE_X:=2.087
const WIDTH:=.982
const HEAD:=5.793
const TAIL:=-14.925
const GAP_A:=-.701
const GAP_B:=1.677
const BRIDGE:=.501
const END_Z:=-21.126
const END_X:=3.746
const SHUTTER:=Vector3(3.731,.0,-16.156)
const CLEARANCE:=2.81
const EMPTY_A:=Vector3(.608,1.687,-15.579)
const EMPTY_B:=Vector3(2.169,1.687,-15.579)
const SEAT_WAIT:=.682
const SHUTTER_TIME:=1.67
const SINK_WAIT:=1.449
const SINK_TIME:=2.617
const WATCH:=.27
const DIP:=.595
const SIGHT_Z:=-13.735
const MAX_TETHER:=1.86
const APPROACH:=1.927
const DRAG_MAX:=4.83
var mode:=FREE
var age:=.0
var parked_age:=.0
var gate:=.0
var dark:=.0
var seats:=0
var grabs:=0
var drops:=0
var old_seen:=false
var both_seen:=false
var watching:=.0
var finished:=false
var offset:=Vector2.ZERO
var recent:=.0
var alert:=.0
var events:Array[Array]=[]
var rejected:=0
var samples:=0
var feet_ride:=[0,0]
var loads_ride:=[0,0]
var hit_near:=false

static func lane(p:Vector3)->int:
	if p.z>HEAD or p.z<TAIL:return -1
	if absf(p.x+LANE_X)<WIDTH:return 0
	if absf(p.x-LANE_X)<WIDTH:return 1
	return -1

static func rate(i:int)->float:
	return -DRIFT if i==0 else DRIFT if i==1 else .0

static func weight(p:Vector3)->bool:
	return p.y<.034 and absf(p.x+LANE_X)<.581 and p.z<=CATCH.z+.038 and p.z>TAIL-.31

func grab(p:Vector3,cart:Vector3)->bool:
	if mode!=FREE or p.distance_to(cart)>APPROACH or p.y> .15:return false
	offset=Vector2(cart.x-p.x,cart.z-p.z).limit_length(1.48)
	mode=GRIPPED
	grabs+=1
	recent=.163
	events.push_back([GRAB,cart+Vector3.UP*.423])
	return true

func let_go(cart:Vector3)->bool:
	if mode!=GRIPPED:return false
	mode=FREE
	drops+=1
	recent=.201
	events.push_back([LET_GO,cart+Vector3.UP*.341])
	return true

func apply(cart:Vector3,p:Vector3)->Vector2:
	var v:=Vector2(.0,rate(lane(cart)))
	if mode==GRIPPED:
		var want:=Vector2(p.x,p.z)+offset-Vector2(cart.x,cart.z)
		# Damp relative motion on BOTH directions. Floor drive remains a
		# separate actual contribution, even with a player on the handle.
		v+=(8.1*want).limit_length(DRAG_MAX)
	return v

func buckle(cart:Vector3)->bool:
	if mode!=FREE or not weight(cart):return false
	mode=PARKED
	parked_age=.0
	seats+=1
	# Fresh before/after witness windows cannot be merged.
	watching=.0
	events.push_back([CLAMP,cart+Vector3.UP*.308])
	return true

func obstruct(cart:Vector3)->void:
	if hit_near:return
	hit_near=true
	events.push_back([BUMPER,cart+Vector3.UP*.281])

func drop_far(p:Vector3,cart:Vector3,clear:bool)->void:
	if mode==GRIPPED and recent<=.0 and (not clear or Vector2(cart.x-p.x,cart.z-p.z).length()>MAX_TETHER):
		if let_go(cart):
			alert=1.973
			rejected+=1

func observe(dt:float,notice:bool)->void:
	if both_seen or finished:return
	var earlier:=mode!=PARKED or parked_age<SINK_WAIT
	var later:=mode==PARKED and dark>=1.
	if not notice or not (earlier or later):
		watching=.0
		return
	watching+=dt
	if earlier and watching>=WATCH:old_seen=true
	if later and old_seen and watching>=WATCH:both_seen=true

func advance(dt:float,p:Vector3)->void:
	if not is_finite(dt) or dt<=.0 or finished:return
	age+=dt
	recent=maxf(.0,recent-dt)
	alert=maxf(.0,alert-dt)
	if mode==PARKED:
		var old:=parked_age
		parked_age+=dt
		if old<SEAT_WAIT and parked_age>=SEAT_WAIT:events.push_back([HOIST,SHUTTER+Vector3.UP*1.623])
		if old<SINK_WAIT and parked_age>=SINK_WAIT:events.push_back([SINK,EMPTY_A])
		gate=CLEARANCE*smoothstep(SEAT_WAIT,SEAT_WAIT+SHUTTER_TIME,parked_age)
		dark=smoothstep(SINK_WAIT,SINK_WAIT+SINK_TIME,parked_age)
		if gate>2.43 and p.z<END_Z and absf(p.x-END_X)<1.26:finished=true

func coherent()->bool:
	if not is_finite(age) or mode<FREE or mode>PARKED:return false
	if seats!=int(mode==PARKED) or grabs-drops!=int(mode==GRIPPED):return false
	if dark<.0 or dark>1. or gate<.0 or gate>CLEARANCE:return false
	if mode!=PARKED and (dark>.0 or gate>.0 or finished or both_seen):return false
	return not both_seen or old_seen
