extends RefCounted
## One dry rehearsal: the lamp trolley moves across, the flat moves along stage.
## A carriage NOTCH is never a solution. Two working apertures must each pass
## three independent light rays to a physical toe plate before the brake engages.
const START:=Vector3(.0,.018,8.51)
const SPEED:=3.37
const LAMP_Y:=3.05
const LAMP_Z:=3.18
const STEP_X:=.84
const STEP_Z:=1.14
const EARS:=Vector2(-.355,1.195)
const HALF_HOLE:=.249
const SILL:=.985
const OVER:=2.445
const SKIN:=.069
const TOE:=Vector3(1.55,.236,-3.18)
const FRONT:=3.68
const BACK:=-4.22
const AISLE:=4.74
const PIT:=-1.62
const HOUSE:=Vector3(3.86,.41,-5.94)
const SEAT:=Vector3(4.502,.0,-8.636)
const SHEET:=-12.69
const EXIT:=-15.33
var lx:=.0
var z:=STEP_Z
var ix:=0
var iz:=1
var grip:=false
var locked:=false
var finished:=false
var aperture:=0
var prior:=0
var turning:=false
var repeat:=.0
var wait_neutral:=false
var axis:=Vector2i.ZERO
var backoff:=.0
var good:=.0
var raise:=.0
var handrail:=.0
var cam_time:=.0
var noticed:=false
var saw_rise:=false
var watching:=false
var reveal:=.0
var still:=.0
var ash:=[.0,.0]
var walk:=.0
var steps:=0
var gears:=0
var catches:=0
var clamp_hits:=0
var chimes:=[0,0]
var shift_at:=Vector2.ZERO

func light()->Vector3:
	return Vector3(lx,LAMP_Y,LAMP_Z)

static func target(side:int,edge:int=0)->Vector3:
	return Vector3(TOE.x*(-1. if side==0 else 1.)+edge*.064,TOE.y,TOE.z)

func access(p:Vector3,floor_ok:bool)->bool:
	return floor_ok and absf(p.x)<=1.174 and p.z>FRONT and p.z<5.938 and not locked

func use(p:Vector3,on_floor:bool,carrying_motion:=false)->void:
	if grip:
		release()
	elif access(p,on_floor):
		grip=true
		wait_neutral=carrying_motion
		repeat=.0
		axis=Vector2i.ZERO
		catches+=1

func release()->void:
	grip=false
	wait_neutral=false
	backoff=.0
	axis=Vector2i.ZERO
	repeat=.0

func act(v:Vector2,dt:float)->void:
	if not grip or locked:return
	var wish:=Vector2i.ZERO
	if v.length()>.438:
		if absf(v.x)>absf(v.y):wish.x=int(signf(v.x))
		else:wish.y=int(signf(v.y))
	if wait_neutral:
		wait_neutral=wish!=Vector2i.ZERO
		return
	if wish==axis and aperture==3 and not turning:return
	if wish!=axis:
		axis=wish
		repeat=.0
	repeat=maxf(.0,repeat-dt)
	if wish==Vector2i.ZERO or repeat>0. or turning:return
	repeat=.64
	var x:=clampi(ix+wish.x,-2,2)
	var d:=clampi(iz+wish.y,-1,1)
	if ix==x and iz==d:
		clamp_hits+=1
		backoff=.61
	else:
		gears+=1
		backoff=.0
		turning=true
		shift_at=Vector2(wish)
	ix=x
	iz=d

func slide(dt:float)->void:
	backoff=maxf(.0,backoff-dt)
	lx=move_toward(lx,STEP_X*ix,2.68*dt)
	z=move_toward(z,STEP_Z*iz,3.11*dt)
	turning=absf(lx-STEP_X*ix)>.0001 or absf(z-STEP_Z*iz)>.0001

func seen(n:int)->bool:
	return (aperture & (1<<n))!=0

func register(bits:int,dt:float)->void:
	if locked:return
	prior=aperture
	aperture=bits
	for i in 2:
		var lit:=seen(i)
		if lit and (prior & (1<<i))==0:chimes[i]+=1
		ash[i]=move_toward(ash[i],1. if lit else .0,dt*3.42)
	if bits==3 and not turning:
		good+=dt
		if good>=.64:
			locked=true
			release()
	else:good=.0

func height()->float:
	return lerpf(PIT,.0,smoothstep(.0,1.,raise))

func ready()->bool:
	return locked and raise>=1. and handrail>=1.

func voltage()->float:
	return 1.-smoothstep(.33,1.63,reveal)

func shape()->float:
	return smoothstep(.09,.82,reveal)

func stand()->float:
	return smoothstep(2.14,3.72,reveal)

func monitor(p:Vector3,dt:float,floor_ok:bool,motion:Vector3,forward:Vector3)->void:
	if finished:return
	if floor_ok:
		walk+=motion.length()
		if walk>.741:
			walk-=.741
			steps+=1
	if not locked:return
	cam_time=minf(3.488,cam_time+dt)
	raise=minf(1.,cam_time/2.27)
	# Both brakes are mechanical. Neither returning, operating a handle nor
	# turning off a personal flashlight can lower this crossing after release.
	if raise>=1.:handrail=minf(1.,handrail+dt/1.04)
	if not ready():return
	var sight:=Vector3(5.37,1.74,SHEET)-p-Vector3.UP*1.57
	watching=p.z<BACK+.21 and p.z> -9.16 and p.x>1.291 and forward.dot(sight.normalized())>.79
	if not noticed:
		if watching and floor_ok and motion.length_squared()<.000001:
			still+=dt
			if still>=.465:noticed=true
		else:still=.0
	if noticed:reveal=minf(5.15,reveal+dt)
	if watching and reveal>=3.72:saw_rise=true
	if p.z<EXIT and p.x< -3.9 and floor_ok:
		finished=true
