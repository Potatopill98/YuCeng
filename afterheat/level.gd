extends RefCounted
## Lingchuan exchange. None of these rules ask what the camera sees
## to open a route: every handle, including both wrong choices, is real.
const START:=Vector3(.0,.04,21.7)
const FOOT:=3.48
const LEVELS:=[Vector3(0.,0.,15.),Vector3(-2.68,.0,4.),Vector3(2.68,.0,4.),Vector3(-2.68,.0,-8.),Vector3(2.68,.0,-8.)]
const DRILL:=0
const FIRST:=2
const LAST:=3
const WIDTH:=1.164
const BAR:=1.217
const TALL:=2.684
const DESK:=Vector3(-2.68,1.188,-19.142)
const CALL:=Vector3(-2.68,2.515,-19.142)
const TIME:=[.572,1.077,1.982]
const LEAVE:=-22.17

var pressed:=[false,false,false,false,false]
var clocks:=[.0,.0,.0,.0,.0]
var height:=[.0,.0,.0,.0,.0]
var clicks:=[.0,.0,.0,.0,.0]
var openings:=0
var on:=false
var mix_level:=.0
var arrivals:=[false,false,false,false,false]
var rejected:=[false,false]
var turned:=0
var triggered:=false
var passed:=false
var seconds:=.0
var pads:=[.0,.0,.0]
var taps:=0
var events:Array=[]
var finished:=false
var seen:=false
var read_early:=.0
var read_late:=.0
var seen_low:=false
var holder:=0.
var blade:=0.

static func sample(i:int)->bool:return i==DRILL or i==FIRST or i==LAST
static func target(i:int)->Vector3:return LEVELS[i]+Vector3(.0,BAR,.253)
static func reach(i:int,p:Vector3)->bool:
	if i<0 or i>=LEVELS.size():return false
	var d:Vector3=p-LEVELS[i]
	return d.z>.174 and d.z<1.683 and absf(d.x)<1.197 and absf(d.y)<.096 and Vector2(d.x,d.z-.253).length()<=1.47
static func in_recess(p:Vector3)->int:
	if p.x<-.102 and p.z<3.657 and p.z> -2.238:return 1
	if p.x>.102 and p.z< -8.347 and p.z> -14.239:return 4
	return -1

func visor(p:Vector3)->void:
	if finished:return
	on=not on
	turned+=1
	events.append([0 if on else 1,p+Vector3.UP*1.37])

func push(i:int,p:Vector3,grounded:bool,line_of_sight:bool)->bool:
	if finished or not grounded or not line_of_sight or not reach(i,p) or pressed[i]:return false
	# A hand must touch the physical handle; no scanning requirement,
	# no forced repeat. Guards are progress checks, not hidden switches.
	if i in [1,2] and not arrivals[0]:return false
	if i in [3,4] and not arrivals[2]:return false
	pressed[i]=true
	openings+=1
	events.append([2,target(i)])
	return true

func advance(dt:float,p:Vector3,standing:bool)->void:
	if finished:return
	mix_level=move_toward(mix_level,float(on),dt*5.6)
	for i in 5:
		if not pressed[i] or height[i]==TALL:continue
		var last:float=clocks[i]
		clocks[i]+=dt
		var t:float=clocks[i]
		clicks[i]=smoothstep(.0,.061,t)*(1.-smoothstep(.093,.223,t))
		if t>=.186 and last<.186:events.append([3,LEVELS[i]+Vector3.UP*2.3])
		height[i]=TALL*smoothstep(.186,1.149,t)
		if height[i]>=TALL-.000002:
			height[i]=TALL
			events.append([4,LEVELS[i]+Vector3.UP*2.7])
	for i in 5:
		if arrivals[i] or height[i]<1.775:continue
		var d:Vector3=p-LEVELS[i]
		if d.z<-.246 and d.z> -1.697 and absf(d.x)<WIDTH:
			arrivals[i]=true
			if i==1 or i==4:events.append([5,LEVELS[i]+Vector3(0.,1.,-4.7)])
	var blocked:=in_recess(p)
	if blocked>0:rejected[int(blocked==4)]=true
	if arrivals[LAST] and p.x<-.13 and p.z< -13.415:passed=true
	if passed and not triggered and p.z< -14.919:
		triggered=true
		events.append([6,DESK])
	if triggered and seconds<4.41:
		var before:=seconds
		seconds+=dt
		for i in 3:
			var begin:float=TIME[i]
			if before<begin and seconds>=begin:
				events.append([7+i,CALL+Vector3.RIGHT*(i-1)*.168])
				taps+=1
			pads[i]=smoothstep(begin,begin+.169,seconds)
		# The disconnected receiver twitches only after the third key.
		holder=smoothstep(2.215,2.38,seconds)*(1.-smoothstep(2.387,2.861,seconds))
		blade=(.124*sin((seconds-2.197)*27.1)*exp(-maxf(.0,seconds-2.197)*2.46)) if seconds>2.197 and seconds<4.4 else 0.
		if before<2.22 and seconds>=2.22:events.append([10,DESK])
	if passed and standing and p.x>2.2 and p.x<5.021 and p.z<=LEAVE:finished=true

func observe(dt:float,clear:bool)->void:
	# Record a comparison, not mere proximity to the last contact.
	if finished or seen or not triggered:return
	if clear and on and mix_level>=.926 and seconds<1.497:
		read_early+=dt
		if read_early>=.109:seen_low=true
	elif not seen_low:read_early=.0
	if seen_low and clear and on and mix_level>=.926 and pads[2]>.964:
		read_late+=dt
		if read_late>=.179:seen=true
	else:read_late=.0
