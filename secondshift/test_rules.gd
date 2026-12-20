extends SceneTree
const R:=preload("res://secondshift/relay.gd")
var bad:=0
var total:=0
var max_delay:=.0
func ck(ok:bool,s:String)->void:
	total+=1
	if not ok:
		if bad<12:print("FAIL ",s)
		bad+=1

func wait(r:R,p:Vector3,dt:float,seconds:float,ground:=true)->void:
	for j in roundi(seconds/dt):
		r.step(dt,p,ground)
		r.sounds.clear()

func record(r:R,dt:float,t:float)->float:
	var p:Vector3=R.DESK[r.stage]+Vector3.BACK*1.231
	var mark:=R.marker(r.stage)
	ck(not r.begin(mark,true),"empty tape")
	ck(not r.begin(p,false),"midair rejected")
	ck(r.begin(p,true),"on lever")
	wait(r,p,dt,.38)
	r.release(p,true)
	ck(r.notice=="short" and r.tape[r.stage]==.0,"short does not record")
	ck(r.begin(p,true),"second hold")
	wait(r,p,dt,1.07)
	r.step(dt,mark,true)
	ck(not r.recording and r.tape[r.stage]==.0,"walk out cancels")
	ck(r.begin(p,true),"hold")
	wait(r,p,dt,t)
	r.release(p,true)
	var seconds:=minf(R.MAX_TIME,roundi(t/dt)*dt)
	ck(absf(r.tape[r.stage]-seconds)<.00001,"exact hold")
	wait(r,p,dt,.618)
	ck(r.preview>.99 and r.lift[r.stage]==0.,"safe miniature")
	ck(r.begin(p,true),"retake")
	wait(r,p,dt,.312)
	r.release(p,true)
	ck(absf(r.tape[r.stage]-seconds)<.00001,"bad take preserves last roll")
	return seconds

func run(fps:int,t:float)->void:
	var r:=R.new()
	var dt:float=1./fps
	for i in 2:
		var port:Vector3=R.PORT[i]
		var plate:=R.weight(i)
		var mark:=R.marker(i)
		var sec:=record(r,dt,t)
		wait(r,plate,dt,3.)
		ck(r.lift[i]==.0,"plate alone")
		ck(r.begin(mark,true),"play")
		wait(r,plate,dt,sec+.69,false)
		ck(r.lift[i]<=R.PILOT and r.failed and r.stamped==0.,"airborne is not weight")
		ck(r.begin(mark,true),"retry")
		wait(r,plate,dt,1.74)
		ck((r.lift[i]>3.) if i==0 else (r.lift[i]<=R.PILOT),"different gate law")
		wait(r,mark,dt,sec+2.8)
		ck(r.failed and r.lift[i]==.0 and r.stamped==0.,"retreat; no stamp")
		ck(r.begin(mark,true),"same actuator")
		var at:Vector3=mark
		var reached:=false
		for j in ceili((sec+1.9)/dt):
			if j*dt>.427:at=at.move_toward(plate,R.FOOT*.852*dt)
			r.step(dt,at,true)
			if r.playing:ck(absf(r.depth[i]-R.stroke(r.elapsed,sec))<.000002,"physical curve")
			if r.lift[i]>R.HIGH-.01:
				reached=true
				if i==1:
					ck(r.elapsed>=sec and absf(r.stamped-sec)<.00001,"B latched on release; exact early stamp")
					max_delay=maxf(max_delay,(j+1)*dt-sec)
				break
		ck(reached,"open")
		wait(r,port,dt,sec+4.,false)
		ck(r.lift[i]>=R.HIGH-.01 and r.stage==i,"jumping in threshold safe")
		wait(r,port+Vector3.FORWARD*1.34,dt,.24)
		ck(r.stage==i+1,"physical passage")
		wait(r,port,dt,.29)
		ck(r.lift[i]==R.HIGH,"backtracking")
		ck(not r.saw_stamp,"never invent witness")
	r.witness(.15,true)
	r.witness(.15,false)
	ck(not r.saw_stamp,"glance does not assert")
	r.witness(.26,true)
	ck(r.saw_stamp,"evidence")
	wait(r,R.EXIT+Vector3.FORWARD,dt,.31)
	ck(r.finished,"exit")

func _initialize()->void:
	for fps in [15,20,30,45,60,90,120]:
		var dt:float=1./fps
		var r:=R.new()
		var quick:=record(r,dt,5.749)
		var plate:=R.weight(0)
		var door:Vector3=R.PORT[0]
		ck(r.begin(R.marker(0),true),"fast crossing")
		wait(r,plate,dt,1.26)
		var time:=r.elapsed
		r.step(dt,door+Vector3.FORWARD,true)
		ck(r.stage==1 and absf(r.spent[0]-time-dt)<.00001,"crossing consumes exactly one physics tick")
		for j in ceili((quick-time+R.RETURN)/dt):
			r.step(dt,door+Vector3.FORWARD*1.48,true)
			ck(absf(r.depth[0]-R.stroke(time+(j+2)*dt,quick))<.00001,"no lost sample on other side")
		ck(r.depth[0]==.0,"no stuck lever")
		for t in [2.4,2.553,3.867,5.533,6.,7.3]:run(fps,t)
	print("SHIFT_RULES checks=",total," failed=",bad," slowest_delay=",max_delay)
	quit(int(bad>0 or total<17000))