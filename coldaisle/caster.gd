extends RefCounted
## Travel is positive toward the cold dock. Only wheel displacement advances
## its damaged patch: there is no rhythm timer and no microphone dependence.
const START:=Vector3(0.,.015,3.84)
const FOOT:=3.68
const FORE:=.429
const HANDLE:=1.275
const HUB:=.327
const TYRE_HALF:=.034
const TRACK_HALF:=.536
const RADIUS:=.121
const LIMIT:=1.548
const GATES:=[10.45,22.08]
const BACK:=[3.95,15.41]
const SEAM:=[[5.56,6.29,7.064],[16.96,17.53,18.67]]
const PAD:=[-1.17,1.047]
const HOME:=28.81
const GAP:=.46
const SHELF:=Vector3(0,1.555,-29.797)
const EXIT_Z:=-33.67
const MAX_TAPE:=961
const CLIP:=3.46
const DELAY:=.918
var s:=0.
var x:=0.
var v:=0.
var side:=0.
var spin:=.77
var bend:=.0
var squeeze:=.0
var strike:=.0
var grip:=false
var settling:=false
var applied:=false
var clear:=0
var bad:=false
var doors:Array[float]=[0.,0.]
var held_at_entry:=false
var jam:=.0
var bounced:=.0
var parked:=false
var cabinet:=.0
var spare:=.0
var first_spin:=.0
var saw_turn:=false
var finished:=false
var strikes:=0
var clacks:=0
var grips:=0
var drops:=0
var lifts:=0
var misfeeds:=0
var squeaks:=0
var bumps:=0
var replays:=0
var steps:=0
var click_v:=0.
var last_gate:=0
var clock:=0.
var tape:=PackedVector3Array()
var write_index:=0
var count:=0
var replay:=0
var replayed_turns:=0.
var walk:=.0
var near_pad:=false
var crossed:=[0,0]
var muted:=0
var hard:=0
var scrape:=.0

func _init()->void:
	tape.resize(MAX_TAPE)

func centre()->Vector3:return Vector3(x,0.,-s)
func hand()->Vector3:return centre()+Vector3.BACK*HANDLE
func wheel()->Vector3:return centre()+Vector3(HUB,RADIUS,-FORE)
func can_grab(p:Vector3,ground:bool,look:Vector3)->bool:
	if parked or not ground or p.y>.124:return false
	var d:=p-hand()
	return absf(d.x)<.87 and d.z>-.315 and d.z<.799 and look.z<-.27

func let_go()->void:
	grip=false
	settling=false
	held_at_entry=false
	if v<0.:v=0.
	side=0.

func grab(moving:bool)->void:
	if grip:let_go();return
	if parked:return
	grips+=1
	grip=true
	settling=true
	held_at_entry=moving

func linked(p:Vector3)->void:
	if settling and Vector2(p.x-x,p.z+s-HANDLE).length()<.036:settling=false

static func lane(i:int,axle_x:float,d:float)->bool:
	# The 68 mm tyre must fit the 1072 mm felt strip. The extra strip to
	# the left is the backing for the other caster, not a wider sweet spot.
	var hub:=axle_x+HUB
	var strip:float=PAD[i]+HUB
	return absf(hub-strip)+TYRE_HALF<=TRACK_HALF+.000001 and d>=BACK[i]-.427 and d<=float(SEAM[i][-1])+1.16

func ready(i:int)->bool:return doors[i]>=.993
func extent(i:int)->float:
	return .645+.635*minf(doors[i],0.)+2.153*maxf(doors[i],0.)

func _tape(dt:float)->void:
	clock+=dt
	tape[write_index]=Vector3(clock,spin,scrape)
	write_index=(write_index+1)%MAX_TAPE
	count=mini(count+1,MAX_TAPE)
	while count>2 and tape[pos(1)].x<=clock-CLIP:count-=1

func pos(j:int)->int:return (write_index-count+j+MAX_TAPE)%MAX_TAPE

func _cabinet(dt:float)->void:
	cabinet=minf(cabinet+dt,DELAY+CLIP+.4)
	if cabinet<=DELAY or count<2:return
	var t:=minf(clock,tape[pos(0)].x+cabinet-DELAY)
	while replay<count-2 and tape[pos(replay+1)].x<t:replay+=1
	var a:=tape[pos(replay)]
	var b:=tape[pos(replay+1)]
	var prev:=spare
	spare=lerpf(a.y,b.y,clampf((t-a.x)/maxf(.00001,b.x-a.x),0.,1.))
	replayed_turns+=absf(spare-prev)/TAU
	if floori(spare/TAU)!=floori(prev/TAU):replays+=1

func _event(i:int,k:int,axle:float,speed:float,angle:float)->void:
	# The spalled sector of the tyre excites the loose brass yoke.
	# At a walking push either the mat OR holding the clamp is sufficient.
	var transfer:=.84+.16*cos(angle-.41)
	var soft:=lane(i,axle,float(SEAM[i][k]))
	var impact:=speed*transfer*(.30 if soft else 1.)*(1.-.66*squeeze)
	strikes+=1
	click_v=impact
	bend=maxf(bend,clampf(impact*.37,.10,1.))
	if soft:muted+=1
	else:hard+=1
	if impact>1.492:
		bad=true
		last_gate=i
		drops+=1
		velocity_cut()
		return
	crossed[i]|=1<<k
	if crossed[i]==7:
		last_gate=i
		clear+=1
		lifts+=1

func velocity_cut()->void:
	strike=1.
	v=minf(.715,v)

func advance(dt:float,input:Vector2,brake:bool,p:Vector3)->void:
	if finished:return
	strike=move_toward(strike,0.,dt*.67)
	bend=move_toward(bend,0.,dt*3.8)
	scrape=move_toward(scrape,0.,dt*7.)
	jam=maxf(0.,jam-dt)
	for i in 2:
		var to:=1. if clear>i else (-1. if bad and clear==i else 0.)
		doors[i]=move_toward(doors[i],to,dt*(1.187 if to>0. else 2.236))
	if parked:
		_cabinet(dt)
		return
	if held_at_entry and input.length()<.17:held_at_entry=false
	var driving:=grip and not settling and not held_at_entry
	var push:=clampf(-input.y,-1.,1.) if driving else 0.
	var steer:=clampf(input.x,-1.,1.) if driving else 0.
	applied=grip and brake
	squeeze=move_toward(squeeze,1. if applied else 0.,dt*5.46)
	var old_x:=x
	var old_s:=s
	side=move_toward(side,steer*1.925,dt*10.83)
	x=clampf(x+side*dt,-LIMIT,LIMIT)
	near_pad=clear<2 and lane(clear,x,s+FORE)
	var top:=1.863 if near_pad else 3.223
	var wanted:=push*(minf(top,1.534) if push<0. else top)
	if applied:wanted=push*.89
	if bad:wanted=minf(wanted,0.)
	var resistance:=3.52
	if applied:resistance=8.705
	elif bad:resistance=6.41
	elif is_zero_approx(wanted):resistance=2.39 if near_pad else 1.873
	elif signf(wanted)!=signf(v) or absf(wanted)<absf(v):resistance=5.88
	if bounced>0.:
		bounced=maxf(.0,bounced-dt)
		v=move_toward(v,0.,dt*2.211)
	else:v=move_toward(v,wanted,dt*resistance)
	s=maxf(0.,s+v*dt)
	if s<=0.:v=maxf(0.,v)
	if not grip and p.z< -old_s-.2 and absf(p.x-x)<.82 and -p.z-s<1.:
		s=old_s
		v=0.
	# Physical end stops are outside the crossing. A quiet delivery latches the
	# gate open; no gate can descend on a person or a released cart.
	for i in 2:
		if not ready(i) and s>float(GATES[i])-.877:
			s=float(GATES[i])-.877
			v=0.
	if clear==2:
		if absf(x)>GAP and s>=HOME-1.265:
			if old_s>HOME-1.265+.00001 and absf(old_x)<=GAP:
				x=clampf(x,-GAP,GAP)
				side=0.
			else:
				s=HOME-1.265
				v=0.
				jam=.73
		if s>=HOME:
			s=HOME
			if v>1.26:
				v=-2.114
				bounced=.95
				misfeeds+=1
				velocity_cut()
			else:
				parked=true
				let_go()
				v=0.
	var delta:=s-old_s
	var before:=spin
	spin+=delta/RADIUS
	if floori(spin/TAU)!=floori(before/TAU):
		clacks+=1
		scrape=clampf(absf(delta)/dt*.317,.0,1.)*(1.-.83*squeeze)*(.34 if near_pad else 1.)
		bend=maxf(bend,.247*scrape)
		if scrape>.253:squeaks+=1
	if old_s+FORE<2.314 and s+FORE>=2.314:
		bumps+=1
		bend=maxf(.32,bend)
	if bad and s+FORE<=float(BACK[clear]):
		bad=false
		crossed[clear]=0
		strike=0.
	if not bad and clear<2 and delta>.0:
		var idx:=clear
		for k in 3:
			var seam:float=SEAM[idx][k]-FORE
			if old_s<seam and seam<=s:
				var u:=(seam-old_s)/delta
				_event(idx,k,lerpf(old_x,x,u),delta/dt,lerpf(before,spin,u))
				if bad:break
	_tape(dt)
	if parked:
		first_spin=tape[pos(0)].y
		spare=first_spin

func observe(p:Vector3,eye:Vector3,face:Vector3,ground:bool,distance:float)->void:
	if ground:
		walk+=distance
		if walk>=.946:
			walk-=.946
			steps+=1
	if not parked:return
	if cabinet>=DELAY and cabinet<DELAY+CLIP and replayed_turns>.135 and eye.distance_to(SHELF)<5.0:
		if face.dot((SHELF-eye).normalized())>.888:saw_turn=true
	if p.x>1.33 and p.z<EXIT_Z and ground and p.y<.12:finished=true
