extends RefCounted
## Pure rule state. Caller supplies actual opaque-collider visibility per physics step.
const START:=Vector3(.52,.03,17.4)
const AREA:=[6.38,-7.66]
const REST:=[Vector3(.62,.035,10.7),Vector3(1.08,.035,-3.37)]
const HANDLE:=[Vector3(-.61,1.24,11.53),Vector3(1.59,1.25,-2.49)]
const LOOKER:=[Vector3(-5.17,1.48,6.38),Vector3(-5.17,1.41,-7.66)]
const STOP:=[Vector3(-2.06,1.0,6.38),Vector3(-.02,1.0,-7.66)]
const POT:=Vector3(2.16,1.18,-17.36)
const REACH:=1.68
const PEEK:=.31
const TIMEOUT:=1.63
const LIGHTOUT:=.54
const RETURN:=1.14
const COOL:=.94
const SHUT:=.69
const ALERT_VIEW:=.42
enum { SLIDE, LOOK, WITHDRAW, LOST, CUP, LATCH, DRAIN, FINISH }
enum { QUIET, SEEN, FADE, SHELTER }
var time:=.0
var shut:=Vector2.ZERO
var target:=Vector2.ZERO
var heat:=.0
var level:=QUIET
var fade:=.0
var look_at:=-1
var rest:=-1
var return_at:=-1
var lost_count:=0
var retreat_count:=0
var scan_count:=0
var open_count:=0
var move_count:=0
var observed:=false
var watched:=.0
var cup_t:=.0
var pot_foley:=false
var leave:=.0
var finished:=false
var events:Array[Array]=[]

static func port(p:Vector3)->int:
	if p.x< -4.94 or p.x>4.83:return -1
	for i in AREA.size():
		if absf(p.z-AREA[i])<=3.4:return i
	return -1

static func near_handle(p:Vector3,i:int)->bool:
	return p.distance_to(HANDLE[i])<REACH

func toggle(p:Vector3,i:int)->bool:
	if finished or level>=FADE or i<0 or i>=AREA.size() or not near_handle(p,i):
		return false
	if absf(shut[i]-target[i])>.001:return false
	target[i]=1.-target[i]
	if target[i]==0.:open_count+=1
	move_count+=1
	events.append([SLIDE,HANDLE[i]])
	return true

func opening(i:int)->float:
	return smoothstep(0.,1.,shut[i])

func lock() -> bool:
	return level>=FADE

func step(dt:float,p:Vector3,gaze:bool,witness:bool)->void:
	if dt<=.0 or not is_finite(dt) or finished:return
	time+=dt
	for i in AREA.size():shut[i]=move_toward(shut[i],target[i],dt/SHUT)
	var sec:=port(p)
	match level:
		QUIET, SEEN:
			if sec>=0 and gaze:
				look_at=sec
				var old:=heat
				heat=minf(TIMEOUT,heat+dt)
				if old<PEEK and heat>=PEEK:
					level=SEEN
					scan_count+=1
					events.append([LOOK,LOOKER[sec]])
				if heat>=TIMEOUT:
					level=FADE
					fade=.0
					rest=sec
					lost_count+=1
					events.append([LOST,LOOKER[sec]])
			else:
				if level==SEEN:
					retreat_count+=1
					level=QUIET
					events.append([WITHDRAW,p])
				heat=maxf(.0,heat-dt*3.25)
				if heat<=.0:look_at=-1
		FADE:
			fade+=dt
			if fade>=RETURN:
				return_at=rest
				level=SHELTER
				fade=COOL
				heat=.0
				look_at=-1
		SHELTER:
			fade=maxf(.0,fade-dt)
			if fade<=.0:
				level=QUIET
				rest=-1
	var near := Vector2(p.x,p.z).distance_to(Vector2(POT.x,POT.z))<3.15
	if witness and near and not lock():
		watched+=dt
		if cup_t==0. and watched>=ALERT_VIEW:
			cup_t=dt
			events.append([CUP,POT])
	elif not observed and cup_t==0.:
		watched=.0
	if cup_t>0.:
		var past:=cup_t
		cup_t=minf(3.24,cup_t+dt)
		if past<1.40 and cup_t>=1.40:
			pot_foley=true
			events.append([DRAIN,POT])
		if cup_t>=1.53 and witness and near:observed=true
	if leave==0. and p.z < -22.2 and absf(p.x-.62)<2.28:
		leave=dt
		events.append([LATCH,Vector3(.62,1.34,-24.56)])
	elif leave>0.:
		leave=minf(2.07,leave+dt)
	if leave>=1.39 and p.z< -26.29 and absf(p.x-.62)<1.02 and p.y>-.25:
		finished=true
		events.append([FINISH,p])

func shade()->float:
	match level:
		FADE:return smoothstep(.0,LIGHTOUT,fade)
		SHELTER:return smoothstep(.0,COOL,fade)
	return 0.

func gate()->float:return smoothstep(.25,1.39,leave)
func sip()->float:return smoothstep(.67,2.44,cup_t)

func coherent()->bool:
	return level>=QUIET and level<=SHELTER and shut.x>=.0 and shut.x<=1. and shut.y>=.0 and shut.y<=1. and heat>=.0 and heat<=TIMEOUT and (not observed or cup_t>=1.53) and (return_at<0 or level==SHELTER) and (not finished or leave>=1.39) and (rest>=0 or level<FADE)
