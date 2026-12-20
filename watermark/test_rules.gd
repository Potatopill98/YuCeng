extends SceneTree
const L=preload("res://watermark/level.gd")
var count:=0
var faults:=0
const MARGIN:=Vector3(-3.06,0.,7.66)
func ck(valid:bool,what:String)->void:
	count+=1
	if valid:return
	if faults<13:print("FAIL ",what)
	faults+=1

func until(c:L,dt:float,predicate:Callable,limit:float,point:=L.DESK)->void:
	var n:=0
	while not predicate.call() and n<ceili(limit/dt):
		n+=1
		var prev:=c.level
		c.step(dt,point,true,c.clearance==0.,c.level==1.)
		ck(absf(c.west()+c.east()+2.*L.FREEBOARD+L.LIFT)<.000001,"closed displacement")
		ck(c.east()<-.144 and c.west()<=-.36 and c.level<=L.CAP and c.level>=0.,"freeboard")
		ck(c.clearance==0. or (c.level==1. and c.height()==0. and c.west()<L.LOW-.6),"dry before pass")
		ck(absf(c.level-prev)<=.59*dt,"no hydraulic snap")
	ck(predicate.call(),"bounded wait: phase %d level %.4f"%( [c.phase,c.level]))

func solve(freq:int,goal:int,reverse:bool)->void:
	var c:=L.new()
	var d:=1./freq
	ck(L.near(MARGIN) and not L.safe(MARGIN),"dry approach counts as occupied")
	ck(not c.press(MARGIN,true) and not c.press(L.DESK,false) and c.level==0.,"locked / airborne")
	ck(not c.press(L.START,true) and c.press(L.DESK,true),"station only")
	until(c,d,func():return c.level>.276,2.)
	var h:=c.level
	c.step(d,L.DESK,true,false,false)
	ck(c.held and c.level==h,"loss of gate proof stops deck")
	c.step(d,MARGIN,false,true,false)
	ck(c.held and c.level==h and not c.press(MARGIN,true),"approach pad also holds in air")
	ck(c.press(L.DESK,true) and c.phase==L.Phase.PAUSED,"early stop not accepted")
	c.step(d,L.DESK,true,true,false)
	ck(c.level==h and c.press(L.DESK,true),"retry from captured height")
	if reverse:
		until(c,d,func():return c.level>1.073,7.)
		ck(c.press(L.DESK,true) and c.phase==L.Phase.PAUSED and c.press(L.DESK,true),"late stop retry")
		until(c,d,func():return c.direction<0. and c.dial()<=goal,5.)
	else:until(c,d,func():return c.dial()>=goal,6.)
	ck(c.band() and c.press(L.DESK,true) and c.phase==L.Phase.TRIM,"capture actual band %d"%goal)
	until(c,d,func():return c.phase==L.Phase.PROVE,1.)
	for i in 5:c.step(d,L.DESK,true,true,false)
	ck(c.clearance==0.,"sensor denies false dock")
	until(c,d,func():return c.phase==L.Phase.OPEN,1.2)
	ck(not c.press(Vector3(L.WIDTH,.0,.0),true) and c.press(L.DESK,true),"no deck remote")
	c.step(d,L.DESK,true,false,true)
	c.step(d,MARGIN,true,false,true)
	ck(c.phase in [L.Phase.OPEN,L.Phase.OPENING] and c.level==1.,"occupancy reverses gate")
	until(c,d,func():return c.phase==L.Phase.OPEN,1.)
	ck(c.press(L.DESK,true),"intentional reset")
	until(c,d,func():return c.phase==L.Phase.IDLE,3.)
	ck(c.restarts==1 and c.level==0. and not c.marked,"reset")
	ck(c.press(L.DESK,true),"next transfer")
	var lit:=0.
	while c.reverse_count<int(reverse)+2 and lit<2.38:
		c.step(d,L.DESK,true,true,false)
		if c.band():lit+=d
	ck(lit>1.97,"wide window runs for two seconds")
	until(c,d,func():return c.band(),4.)
	ck(c.press(L.DESK,true),"stop on relief pass")
	until(c,d,func():return c.phase==L.Phase.OPEN,2.)
	c.step(d,L.OUT,true,false,true)
	ck(not c.finished and not c.marked,"no skipped circuit")
	for pt in [Vector3(-L.WIDTH,L.LOW,0.),Vector3(-L.WIDTH,0.,-9.),Vector3(L.WIDTH,0.,-2.),Vector3(L.WIDTH,.0,8.37)]:c.step(d,pt,true,false,true)
	for k in freq*4:
		c.step(d,L.DRY,true,false,true)
		c.witness(d,not reverse)
	ck(c.drips==4 and c.seen!=reverse,"one wall event and optional sight")
	c.step(d,L.OUT,false,false,true)
	ck(not c.finished and c.inside,"ground needed")
	c.step(d,L.OUT,true,false,true)
	ck(c.finished and c.clearance==L.CLEAR and c.drips==4,"physical exit")
func _initialize()->void:
	for hz in [15,20,30,45,60,90,120]:
		for tick in [85,94,102]:
			solve(hz,tick,false)
			solve(hz,tick,true)
	print("WM_RULES checks=",count," failures=",faults)
	quit(1 if faults else 0)
