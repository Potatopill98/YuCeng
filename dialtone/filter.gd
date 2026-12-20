extends RefCounted
## Imaginary phonetics trainer: two independent envelope detectors, not radio
## frequencies. All pass tests consume the indicated amplitudes, never slots.
const START:=Vector3(.0,.0,8.762)
const STRIDE:=3.68
const Rx:=[Vector3(.0,1.40,2.415),Vector3(.0,1.40,-15.94)]
const EMIT:=[Vector3(-1.056,1.40,-6.84),Vector3(1.056,1.40,-6.84)]
# x min/max, z. The physical baffles in the sound booth use the same extents.
const FIN:=[Vector3(.213,1.812,-3.182),Vector3(-1.812,-.213,-10.589)]
const SOURCE:=[-1.758,.997]
const MID:=Vector3(-4.90,1.411,-22.841)
const STOP:=Vector3(-5.883,1.36,-22.841)
const FLAG:=Vector3(-4.411,1.525,-22.716)
const SOCKET:=Vector3(-3.757,1.332,-22.707)
const PLUG:=Vector3(-3.717,.982,-22.559)
const PORT:=Vector3(-4.92,1.445,-17.92)
const OUT:=Vector3(-8.096,1.445,-24.548)
const LO:=.124
const HI:=.874
const LOCK:=.735
const CATCH:=.53
const GAP:=2.56
const FOLD_START:=2.572
const FOLD_END:=3.497
const KNOB:=0
const LIMIT:=1
const CLICK:=2
const DOOR:=3
const DROP:=4
const TONGUE:=5
const STEP:=6
const HUM:=7
const CUT:=8
const JOIN:=9
var dial:=[0,0]
var pointer:=[.0,.0]
var needle:=[Vector2.ZERO,Vector2.ZERO]
var feed:=[Vector2.ZERO,Vector2.ZERO]
var seat:=[.0,.0]
var wing:=[.0,.0]
var trapped:=false
var isolated:=false
var open_age:=.0
var off_age:=.0
var age:=.0
var current:=1.
var lever:=.0
var tongue:=.0
var contacts:=0
var moved:=[0,0]
var dry_clicks:=[0,0]
var seen:=[.0,.0]
var first_seen:=false
var both_seen:=false
var finished:=false
var events:Array=[]

static func hits(from:Vector3,to:Vector3,fin:Vector3)->bool:
	if is_equal_approx(from.z,to.z):return false
	var frac:=(fin.z-from.z)/(to.z-from.z)
	if frac<.0 or frac>1.:return false
	var x:=lerpf(from.x,to.x,frac)
	return x>=fin.x and x<=fin.y

static func envelope(from:Vector3,at:float,baffles:=true)->Vector2:
	var power:=Vector2.ZERO
	for j in 2:
		var to:Vector3=EMIT[j]
		var gain:=minf(1.,1.49/(1.+.00566*from.distance_squared_to(to)))
		if baffles:
			for panel:Vector3 in FIN:
				if hits(from,to,panel):gain*=.631
		# A wide skirt makes simultaneous pickup audible and visible at centre.
		var d:float=(at-float(SOURCE[j]))/1.104
		power[j]=gain*exp(-.5*d*d)
	return power

func _init()->void:
	for i in 2:
		feed[i]=envelope(Rx[i],.0)
		needle[i]=feed[i]

func cue(id:int,p:Vector3,n:=0)->void:events.append([id,p,n])

func ready(i:int)->bool:
	return needle[i][i]>=HI and needle[i][1-i]<=LO

func step(i:int,way:int)->void:
	if trapped or i<0 or i>1 or absi(way)!=1:return
	var next:=clampi(dial[i]+way,-2,2)
	if dial[i]==next:
		dry_clicks[i]+=1
		cue(LIMIT,Rx[i],i)
		return
	dial[i]=next
	seat[i]=.0
	moved[i]+=1
	cue(KNOB,Rx[i],i)

func disconnect_pair()->void:
	if not trapped or isolated or open_age<1.426:return
	isolated=true
	contacts+=1
	cue(DROP,STOP)

func _track(i:int,dt:float)->void:
	var old:float=pointer[i]
	pointer[i]=move_toward(old,float(dial[i]),dt*6.19)
	if pointer[i]!=old:feed[i]=envelope(Rx[i],pointer[i])
	var raw:Vector2=feed[i]*current
	var v:Vector2=needle[i]
	needle[i]=v.move_toward(raw,dt*(2.472 if isolated else 1.966))
	if trapped:return
	if not ready(i) or pointer[i]!=float(dial[i]):
		seat[i]=.0
		return
	if seat[i]<LOCK:
		seat[i]=minf(LOCK,seat[i]+dt)
		if seat[i]==LOCK:cue(CLICK,Rx[i],i)

func advance(dt:float,p:Vector3)->void:
	if finished:return
	age+=dt
	if isolated:
		var before:=off_age
		off_age+=dt
		lever=smoothstep(.0,.402,off_age)
		current=1.-smoothstep(.151,.534,off_age)
		tongue=smoothstep(FOLD_START,FOLD_END,off_age)
		if before<FOLD_START and off_age>=FOLD_START:cue(TONGUE,FLAG)
		if before<CATCH and off_age>=CATCH:cue(DOOR,OUT,1)
		wing[1]=smoothstep(CATCH,CATCH+1.328,off_age)*GAP
	for i in 2:_track(i,dt)
	if not trapped and seat[0]==LOCK and seat[1]==LOCK:
		trapped=true
		cue(DOOR,PORT)
	if trapped:
		open_age+=dt
		wing[0]=smoothstep(.086,1.414,open_age)*GAP
	if isolated and wing[1]>=GAP*.95 and absf(p.x-OUT.x)<1.219 and p.z<OUT.z-.694:
		finished=true

func observe(dt:float,within:bool)->void:
	# Assert an eyewitness account only when all evidence was in frame across
	# the entire motion. Away, shoulder and a late arrival all remain valid.
	if both_seen or not isolated:return
	if not within:
		seen=[.0,.0]
		first_seen=false
		return
	if off_age>=1.006 and tongue==.0:
		seen[0]+=dt
		first_seen=first_seen or seen[0]>=.294
	if first_seen and tongue>=1.:
		seen[1]+=dt
		both_seen=seen[1]>=.364

func coherent()->bool:
	if finished and not isolated or isolated and not trapped or both_seen and not first_seen:return false
	if tongue>.0 and (current>.0001 or not isolated or off_age<FOLD_START):return false
	if not trapped and wing[0]>.0 or not isolated and wing[1]>.0:return false
	for i in 2:
		if not needle[i].is_finite() or not feed[i].is_finite():return false
		if absf(pointer[i])>2.001 or absi(dial[i])>2 or seat[i]>.7351:return false
		if wing[i]<.0 or wing[i]>GAP+.001:return false
		if trapped and (seat[i]<LOCK or not isolated and not ready(i)):return false
		for j in 2:
			if needle[i][j]<-.0001 or needle[i][j]>1.0001:return false
	return true
