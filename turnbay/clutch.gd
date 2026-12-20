extends RefCounted
## One rack, two detents. Only a valid, unbroken push commits the next
## notch. Until then the spring takes the rack back to its starting side.
enum Phase {OPEN, BAR, CHECK, DRIVE, RETURN, PIN, SEALED, UNBAR}
const START:=Vector3(-2.287,.044,15.87)
const EXIT:=Vector3(2.10,0.,16.28)
const FOOT:=3.31
const BAY:=1.68
const SCREEN:=5.267
const TOP:=2.88
const ARC:=5.937
const PAD:=[Vector3(-3.61,0.,7.90),Vector3(.0,0.,-7.90)]
const WHEEL:=[Vector3(-3.61,.905,6.327),Vector3(.0,.905,-6.327)]
const WINDOW:=Vector3(.0,1.64,-6.251)
const HALFTURN:=2.29
const SEAL_TIME:=2.07
const ARRIVE:=[.152,.372,.609,.986,1.196]
var phase:=Phase.OPEN
var notch:=0
var src:=0
var opener:=-1
var holding:=false
var progress:=0.
var angle:=0.
var bolt:=1.
var time:=0.
var clearance:=TOP
var passes:=0
var reached:=false
var home:=false
var marked:=false
var damp:=.0
var taps:=0
var seen:=false
var dwell:=.0
var finished:=false
var events:Array=[]
var message:=""
var timeout:=0.
var lapped:=false
var proof:=false
var sealed_age:=0.
var source_step:=-1
var last_tooth:=0

static func at_pad(p:Vector3)->int:
	for k in 2:
		var d:Vector3=p-PAD[k]
		if absf(d.x)<=.82 and absf(d.z)<=.754:return k
	return -1

static func clear_of_bay(p:Vector3)->bool:
	return absf(p.z)>ARC

func alert(code:String,secs:=1.27)->void:
	message=code
	timeout=secs

func press(p:Vector3,ground:bool)->bool:
	if finished or phase!=Phase.OPEN or holding:return false
	if not ground:
		alert("land")
		return false
	var i:=at_pad(p)
	if i<0 or not clear_of_bay(p):
		alert("pad")
		return false
	holding=true
	opener=i
	src=notch
	progress=0.
	last_tooth=0
	time=0.
	timeout=.0
	phase=Phase.BAR
	events.append([0,WHEEL[i]])
	return true

func let_go()->void:
	holding=false
	if phase in [Phase.BAR,Phase.CHECK,Phase.DRIVE]:
		alert("return",1.5)
		if phase==Phase.BAR or phase==Phase.CHECK:
			phase=Phase.UNBAR
			bolt=1.
		else:
			phase=Phase.RETURN
			events.append([5,WHEEL[opener]])

func tooth()->void:
	var tooth_id:=floori(progress*14.)
	if last_tooth==tooth_id:return
	last_tooth=tooth_id
	var axis:=Vector3(1.84,.92,-2.55 if opener==1 else 2.55)
	events.append([2,axis.rotated(Vector3.UP,angle)])

func update_pose()->void:
	angle=PI*lerpf(float(src),float(1-src),smoothstep(.0,1.,progress))
	tooth()

func imprint(dt:float)->void:
	if not marked:return
	damp=minf(damp+dt,4.)
	while taps<ARRIVE.size() and damp>=ARRIVE[taps]:
		events.append([6+taps%2,WINDOW+Vector3(RIGHT[taps],.0,.0)])
		taps+=1
	if damp>1.51 and not lapped:
		events.append([8,WINDOW])
		lapped=true

const RIGHT:=[.118,.048,-.011,-.072,-.154]

func witness(dt:float,yes:bool)->void:
	if seen:return
	dwell=(dwell+dt) if yes and taps>=4 else 0.
	if dwell>=.275:seen=true

func step(dt:float,p:Vector3,ground:bool,locked:bool,docked:bool)->void:
	if finished or dt<=0.:return
	timeout=maxf(0.,timeout-dt)
	if holding and (not ground or at_pad(p)!=opener):let_go()
	if phase==Phase.OPEN and ground:
		if p.z< -6.09 and notch==1:reached=true
		if reached and p.z>6.17 and p.x>0. and notch==0:home=true
		if home and p.z>=EXIT.z and absf(p.x-EXIT.x)<1.266:
			finished=true
			return
	match phase:
		Phase.OPEN:
			pass
		Phase.BAR:
			if not clear_of_bay(p) or not holding:
				let_go()
				return
			clearance=move_toward(clearance,.0,TOP*dt/.521)
			if clearance==0.:
				time=0.
				phase=Phase.CHECK
				events.append([1,Vector3(.0,.22,SCREEN if opener==0 else -SCREEN)])
		Phase.CHECK:
			# A previous step commanded the shutters. Wait for two real
			# bodies and all four spatial queries, not just 'progress == 0'.
			if not locked or not clear_of_bay(p):
				time=0.
				return
			time+=dt
			if time>=.113:
				phase=Phase.DRIVE
				bolt=.0
				events.append([3,WHEEL[opener]])
		Phase.DRIVE,Phase.RETURN:
			if not locked or not clear_of_bay(p):return
			progress=move_toward(progress,1. if phase==Phase.DRIVE else .0,dt/HALFTURN*(1. if phase==Phase.DRIVE else 1.416))
			update_pose()
			if (phase==Phase.DRIVE and progress==1.) or (phase==Phase.RETURN and progress==0.):
				holding=false
				if progress==1.:
					notch=1-src
					passes+=1
				time=0.
				phase=Phase.PIN
		Phase.PIN:
			# Require rack pose and collision to settle before dropping the bolt.
			if not locked or not docked:return
			bolt=move_toward(bolt,1.,dt/.181)
			if bolt==1.:
				events.append([4,Vector3(0.,2.419,SCREEN if opener==0 else -SCREEN)])
				if opener==1 and reached and notch==0 and progress==1. and not marked:
					phase=Phase.SEALED
					marked=true
				else:phase=Phase.UNBAR
		Phase.SEALED:
			if not (locked and docked):return
			sealed_age+=dt
			if sealed_age>=SEAL_TIME:phase=Phase.UNBAR
		Phase.UNBAR:
			if not docked or bolt<1.:return
			clearance=move_toward(clearance,TOP,TOP*dt/.534)
			if clearance==TOP:
				phase=Phase.OPEN
				events.append([9,WHEEL[opener]])
				opener=-1
	if marked and (phase!=Phase.SEALED or (locked and docked)):imprint(dt)
