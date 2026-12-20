extends RefCounted
## The pumphouse contains one reversible transfer circuit. The marked
## strip is read from the same rounded scale as the physical indicator.
enum Phase {IDLE, FLOW, PAUSED, TRIM, PROVE, OPENING, OPEN, CLOSING, DRAIN}
const START:=Vector3(-4.28,.028,17.59)
const DESK:=Vector3(-1.36,0.,8.64)
const SWITCH:=Vector3(-1.36,1.232,7.24)
const DRY:=Vector3(4.28,1.3,14.569)
const OUT:=Vector3(13.46,0.,11.54)
const WIDTH:=4.28
const EDGE:=6.6
const LANDING:=2.48
const LOW:=-1.35
const CLEAR:=2.88
const CAP:=1.12
const FLOOR:=.748
const LIFT:=1.74
const FREEBOARD:=.36
const FOOT:=3.36
const RISE_SEC:=2.14
const IMPACTS:=[.17,.85,1.42,1.77]
var phase:=Phase.IDLE
var level:=0.
var direction:=1.
var clearance:=0.
var held:=false
var jammed:=false
var reverse_count:=0
var corrections:=0
var stops:=0
var restarts:=0
var pulses:=0
var output:=0.
var start_height:=0.
var trim_age:=0.
var tick_time:=0.
var message:=""
var timer:=0.
var gate_clock:=0.
var on_ramp:=false
var reached:=false
var boarded:=false
var inside:=false
var finished:=false
var marked:=false
var moisture:=0.
var first_seen:=9.
var upper_seen:=-1.
var gaze_time:=0.
var seen:=false
var drips:=0
var events:Array=[]

static func near(p:Vector3)->bool:
	return absf(p.x-DESK.x)<=1.845 and p.z>=7.12 and p.z<=9.34 and p.y>-.15

static func on_mat(p:Vector3)->bool:
	return absf(p.x+WIDTH)<1.624 and p.z<7.92

static func safe(p:Vector3)->bool:
	# Deliberately includes the dry yellow approach, not only the deck.
	# A jump cannot defeat either the mat or an occupied east apron.
	return p.z>6.94 and p.x<1.635 and not on_mat(p)

static func floor_west(z:float)->float:
	return LOW*(1.-clampf((absf(z)-LANDING)/(EDGE-LANDING),0.,1.))

func west()->float:return -FREEBOARD-LIFT*level
func east()->float:return -FREEBOARD-LIFT*(1.-level)
func height()->float:return LIFT*(level-1.)
func dial()->int:return roundi(100.*level)
func band()->bool:return dial()>=85 and dial()<=102
func pumping()->bool:return phase in [Phase.FLOW,Phase.DRAIN,Phase.TRIM] and not held
func say(s:String,ttl:=1.22)->void:
	message=s
	timer=ttl

func hit(n:int,p:Vector3)->void:
	events.append([n,p])

func press(p:Vector3,ground:bool)->bool:
	if finished:return false
	if not safe(p):
		say("mat")
		return false
	if not near(p):return false
	if not ground:
		say("land")
		return false
	timer=0.
	match phase:
		Phase.IDLE,Phase.PAUSED:
			phase=Phase.FLOW
			hit(0,SWITCH)
		Phase.FLOW:
			stops+=1
			hit(1,SWITCH)
			if band():
				# Capture the pressed reading, not where the deck coasts.
				phase=Phase.TRIM
				start_height=level
				trim_age=0.
			else:
				phase=Phase.PAUSED
				corrections+=1
		Phase.OPEN:
			phase=Phase.CLOSING
			hit(8,Vector3(-WIDTH,2.1,EDGE))
		_:return false
	pulses+=1
	return true

func pumping_step(dt:float)->void:
	# A full pass in the stop strip takes slightly over two seconds.
	# A bypass recirculates at the limits. No reset if the player is late.
	var speed:=.081 if level>.798 else (.252 if direction>0. else .164)
	level=move_toward(level,CAP if direction>0. else FLOOR,speed*dt)
	if (direction>0. and level==CAP) or (direction<0. and level==FLOOR):
		direction=-direction
		reverse_count+=1
		hit(5,Vector3(WIDTH if direction<0. else -WIDTH,.48,3.))
	if band() and not jammed:
		hit(2,SWITCH)
	jammed=band()

func witness(dt:float,watch:bool)->void:
	if seen:return
	if not watch or not marked:
		gaze_time=0.
		return
	gaze_time+=dt
	if gaze_time<.108:return
	first_seen=minf(first_seen,moisture)
	upper_seen=maxf(upper_seen,moisture)
	if upper_seen-first_seen>.32 and upper_seen>.66:seen=true

func passage(p:Vector3,ground:bool,dt:float)->void:
	if phase!=Phase.OPEN:return
	if ground:
		if p.x<0. and absf(p.z)<LANDING and p.y < -1.:on_ramp=true
		if on_ramp and p.z< -6.87:reached=true
		if reached and p.x>0. and absf(p.z)<5.8:boarded=true
		if boarded and p.x>0. and p.z>6.973:inside=true
	if inside and p.x>1.97 and p.z>8.21 and not marked:
		marked=true
		hit(6,DRY)
	if marked:
		tick_time+=dt
		moisture=smoothstep(.22,RISE_SEC+.22,tick_time)
		while drips<IMPACTS.size() and tick_time>IMPACTS[drips]:
			hit(3+(drips%2),DRY+Vector3(-1.22+.65*drips,1.76*moisture-.8,.0))
			drips+=1
	if inside and ground and p.x>=OUT.x and absf(p.z-OUT.z)<1.98:finished=true

func step(dt:float,p:Vector3,ground:bool,bars:bool,docked:bool)->void:
	if finished or dt<=0.:return
	timer=maxf(0.,timer-dt)
	passage(p,ground,dt)
	var blocked:=not safe(p)
	if phase==Phase.CLOSING and blocked:
		# A foot returned to the approach before the descending gate locked.
		phase=Phase.OPENING
		say("back")
		hit(8,Vector3(-WIDTH,1.,EDGE))
	held=phase in [Phase.FLOW,Phase.TRIM,Phase.PROVE,Phase.DRAIN] and (blocked or not bars)
	if held:return
	match phase:
		Phase.FLOW:pumping_step(dt)
		Phase.TRIM:
			trim_age+=dt
			level=lerpf(start_height,1.,smoothstep(0.,.67,trim_age))
			if trim_age>=.67:
				level=1.
				phase=Phase.PROVE
				gate_clock=0.
				hit(7,Vector3(WIDTH,.08,EDGE))
		Phase.PROVE:
			gate_clock=(gate_clock+dt) if docked else 0.
			if gate_clock>=.155:
				phase=Phase.OPENING
				hit(8,Vector3(-WIDTH,.17,EDGE))
		Phase.OPENING:
			if not docked:return
			clearance=move_toward(clearance,CLEAR,dt*CLEAR/.706)
			if clearance==CLEAR:
				phase=Phase.OPEN
				hit(9,Vector3(-WIDTH,1.9,EDGE))
		Phase.CLOSING:
			clearance=move_toward(clearance,0.,dt*CLEAR/.612)
			if clearance==0.:
				phase=Phase.DRAIN
				hit(5,Vector3(-WIDTH,.66,EDGE))
		Phase.DRAIN:
			level=move_toward(level,0.,dt*.582)
			if level==0.:
				phase=Phase.IDLE
				direction=1.
				jammed=false
				restarts+=1
				on_ramp=false
				reached=false
				boarded=false
				inside=false
				hit(1,SWITCH)
	output=move_toward(output,1. if pumping() else 0.,dt*3.47)
