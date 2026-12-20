extends RefCounted
## All three drywalks share one interlock: cover catches the rain, plate seats,
## then the grille retracts. No player warps, damage or compulsory countdown.
const START:=Vector3(0,.024,11.62)
const SPEED:=3.48
const W:=1.98
const STALL:=[Vector3(-W,0.,3.42),Vector3(W,0.,3.42),Vector3(1.92,0.,-15.52)]
const Z1:=0.
const Z2:=-19.
const LENGTH:=8.6
const BRIDGE:=[Vector3(-W,0.,Z1-LENGTH*.5),Vector3(W,0.,Z1-LENGTH*.5),Vector3(0.,0.,Z2-LENGTH*.5)]
const GRILLE:=.312
const DRAIN:=.49
const SHIFT:=1.14
const FOLD:=1.29
const SINK:=.62
const TREAD_LIMIT:=26
const PHANTOM_LIMIT:=22
const END_WALL:=-33.6
var canopy:=0.
var wing:=0.
var side:=0
var lowered:=false
var level:=[1.,0.,0.]
var opening:=[1.,0.,0.]
var count:=0
var step_seconds:=0.
var steps:=0
var stopped_steps:=0
var solo_steps:=0
var saw_booth:=false
var finished:=false
var station:=-1
var stage:=0
var age:=0.
var tread_distance:=.52
var clock:=0.
var mute:=0.
var phantom_moving:=false
var active_heel:=-1
var grounded:=false
var tracked_still:=0.
var latch_events:=0
var own_mark:=false
var own_at:=Vector3.ZERO
var own_turn:=0.
var own_wet:=false
var print_index:=0
var moved:=0.

# Side-mounted pedestals keep the straight line from the input boxes clear.
static func mount(idx:int)->Vector3:
	var p:Vector3=STALL[idx]
	p.x+=-.962 if idx==0 else .962
	return p

func control(at:Vector3,on_ground:bool)->int:
	if finished or not on_ground or absf(at.y)>.08:return -1
	for idx in STALL.size():
		var d:Vector3=at-STALL[idx]
		if absf(d.x)<1.22 and d.z>.34 and d.z<2.55:return idx
	return -1

func pull(at:Vector3,on_ground:bool)->bool:
	if station!=-1 or finished:return false
	var point:=control(at,on_ground)
	if point<0 or point==side:return false
	if point==2:lowered=not lowered
	else:side=point
	station=point
	stage=0
	age=0.
	count+=1
	return true

func shade_x()->float:
	return lerpf(-W,W,smoothstep(0.,1.,canopy))

func angle()->float:
	return smoothstep(0.,1.,wing)*PI*.5

func catches(idx:int)->bool:
	if idx==2:return angle()>=PI*.5-.00001
	return absf(shade_x()-BRIDGE[idx].x)<.001

func open(idx:int)->bool:
	return opening[idx]>=1. and level[idx]>=1. and catches(idx)

func _motor(dt:float)->void:
	if station<0:return
	age+=dt
	var old:=2 if station==2 else 1-station
	var into:=station
	var closing:=old!=2 or not lowered
	var opening_next:=into!=2 or lowered
	match stage:
		0: # Grilles protect both ends before a plate can leave its supports.
			if closing:opening[old]=move_toward(opening[old],0.,dt/GRILLE)
			if opening[old]==0.:stage=1
		1:
			if closing:level[old]=move_toward(level[old],0.,dt/DRAIN)
			if level[old]==0.:stage=2
		2:
			if into==2:
				wing=move_toward(wing,float(lowered),dt/FOLD)
				if wing==float(lowered):stage=3
			else:
				canopy=move_toward(canopy,float(side),dt/SHIFT)
				if canopy==float(side):stage=3
		3:
			if opening_next and catches(into):level[into]=move_toward(level[into],1.,dt/DRAIN)
			if not opening_next or level[into]==1.:stage=4
		4:
			if opening_next:opening[into]=move_toward(opening[into],1.,dt/GRILLE)
			if not opening_next or opening[into]==1.:
				station=-1
				stage=0
				latch_events+=1

func wet(p:Vector3)->bool:
	return (p.z>7.04 and p.z<9.68 and p.x>-.02) or (p.z< -11.35 and p.z> -14.18 and p.x< -1.65)

func hush(at:Vector3)->float:
	var splash:=clampf(1.-absf(at.z-8.25)*.29,0.,1.)*smoothstep(-1.83,1.33,at.x)
	var front:=clampf(1.-maxf(absf(at.z+4.3)-4.3,0.)*.29,0.,1.)
	front*=.32+.64*smoothstep(.25,3.7,absf(at.x-shade_x()))
	var behind:=clampf(1.-maxf(absf(at.z+23.3)-4.3,0.)*.20,0.,1.)*(1.-.88*wing)
	return maxf(splash,maxf(front,behind))

func highprint(i:int)->bool:
	return i>=17

func boot(i:int)->Vector3:
	var l:=-1. if i%2==0 else 1.
	if highprint(i):return Vector3(.21+l*.165,.26+(i-17)*.403,END_WALL+.224)
	var cx:=-.62+smoothstep(9.,16.,float(i))*.83
	return Vector3(cx+l*.164,.019,-20.76-.769*i)

func _trace(p:Vector3,dt:float,advance:Vector3)->void:
	moved=Vector2(advance.x,advance.z).length()
	tracked_still=tracked_still+dt if moved<.0001 else 0.
	own_mark=false
	phantom_moving=false
	if not grounded:return
	# Only travel along the actual ground deposits a mark. No procedural trail
	# during airborne time, on a frozen controller, or against a closed barrier.
	if moved>.0001:
		tread_distance+=moved
		if tread_distance>=.716:
			tread_distance-=.716
			own_at=p + Vector3(-advance.z,0.,advance.x).normalized()*(.13 if solo_steps%2 else -.13)
			own_at.y=.012
			own_turn=atan2(-advance.x,-advance.z)
			own_mark=true
			own_wet=wet(own_at)
			print_index=solo_steps%TREAD_LIMIT
			solo_steps+=1
	# Three acceleration points keep the double trail legible for a walker
	# even if they remain under the eaves after the rain has stopped.
	var eligible:=0
	if open(2):
		if p.z< -17.20:eligible=7
		if p.z< -21.42:eligible=14
		if p.z< -25.56:eligible=PHANTOM_LIMIT
	if steps<eligible:
		step_seconds-=dt
		if step_seconds<=0.:
			active_heel=steps
			steps+=1
			phantom_moving=true
			if tracked_still>.25:stopped_steps+=1
			# Keep ahead of an uninterrupted walk. When the actor stops, footsteps
			# carry on at a slower, clearly observable cadence, without halting input.
			step_seconds=(.156 if moved>.0001 else .273) if steps<17 else (.17 if moved>.0001 else .286)
	else:step_seconds=.116

func tick(p:Vector3,dt:float,on_ground:bool,advance:Vector3)->void:
	if finished or not is_finite(dt) or dt<=0.:return
	clock+=dt
	grounded=on_ground
	_motor(dt)
	mute=hush(p)
	_trace(p,dt,advance)
	if p.x< -.54 and p.z< -9.18 and p.z> -11.00:saw_booth=true
	if p.x< -8.4 and p.z< -29.97 and p.z> -33.57 and grounded and open(2):finished=true
