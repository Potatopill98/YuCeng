extends SceneTree
const Mech:=preload("res://turnbay/clutch.gd")
var checks:=0
var faults:=0
func ck(v:bool,why:String)->void:
	checks+=1
	if v:return
	faults+=1
	if faults<=10:print("FAIL ",why)
func solve(fps:int,release:float,mistake:int)->void:
	var c:=Mech.new()
	var dt:=1./fps
	var p:Vector3=Mech.PAD[0]
	ck(not c.press(p,false) and not c.press(Vector3.ZERO,true),"jump / wrong side")
	ck(c.press(p,true) and not c.press(p,true),"fresh push only")
	var off:=false
	var n_pulses:=0
	for i in 9*fps:
		var t:=dt*i
		if t>=release and not off:
			off=true
			if mistake==0:c.let_go()
			elif mistake==1:p.z+=.934
		var before:=c.angle
		var shut:=c.clearance==.0
		var lock_good:=shut and i%31!=1
		var pin_good:=absf(c.angle-c.notch*PI)<.00002 and i%47!=2
		c.step(dt,p,not (off and mistake==2),lock_good,pin_good)
		if before!=c.angle:
			n_pulses+=1
			ck(lock_good and c.bolt==.0,"closed while rotating")
		if not lock_good:ck(c.angle==before,"no blind turn")
		if c.clearance>0.:ck(c.bolt==1. and absf(c.angle-c.notch*PI)<.00002,"no early unlock")
		ck(c.progress>=0. and c.progress<=1. and c.clearance>=0. and c.clearance<=Mech.TOP,"range")
		if c.phase==Mech.Phase.OPEN:break
	ck(c.phase==Mech.Phase.OPEN and c.notch==int(release>=4.) and not c.holding,"return or complete")
	ck(not c.marked and c.taps==0 and not c.seen,"no false record")
	if release<4.:return
	p=Mech.PAD[1]
	c.step(dt,p,true,false,true)
	ck(c.reached and c.press(p,true),"back aisle")
	for i in fps*9:
		c.step(dt,p,true,c.clearance==0.,absf(c.angle-c.notch*PI)<.00001)
		if c.marked and c.damp<2.0:ck(c.clearance==.0 and c.bolt==1. and c.notch==0,"fully trapped when traces start")
		if c.phase==Mech.Phase.OPEN:break
	ck(c.notch==0 and c.marked and c.taps==5 and c.lapped,"one hand")
	c.witness(.21,true);c.witness(.011,false);c.witness(.20,true)
	ck(not c.seen,"only continuous visible")
	c.witness(.17,true)
	ck(c.seen,"recognize print")
	c.step(dt,Mech.EXIT+Vector3.RIGHT*1.55,true,false,true)
	ck(not c.finished,"exit sideways")
	c.step(dt,Mech.EXIT,false,false,true)
	ck(not c.finished,"airborne")
	c.step(dt,Mech.EXIT,true,false,true)
	ck(c.finished and c.passes==2,"crossed both")
func _initialize()->void:
	for fps in [15,20,30,45,60,90,120]:
		for moment in [.0,.37,.57,.91,1.537,2.688,4.99]:
			for err in 3:solve(fps,moment,err)
	var c:=Mech.new()
	c.press(Mech.PAD[0],true)
	for n in 180:c.step(1./60,Mech.PAD[0],true,false,true)
	ck(c.angle==.0 and c.phase==Mech.Phase.CHECK,"missing shutter confirmation")
	for n in 250:c.step(1./60,Mech.PAD[0],true,true,false)
	ck(c.angle==PI and c.phase==Mech.Phase.PIN and c.clearance==.0,"unconfirmed index")
	print("TURN_RULES ",checks," errors=",faults)
	quit(int(faults>0))
