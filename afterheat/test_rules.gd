extends SceneTree
const C=preload("res://afterheat/level.gd")
var checks:=0
var failures:=0
func chk(cond:bool,note:String)->void:
	checks+=1
	if cond:return
	if failures<13:print("FAIL ",note)
	failures+=1

func door(c:C,i:int,dt:float)->void:
	var p:Vector3=C.LEVELS[i]+Vector3.BACK*1.2
	chk(not c.push(i,p,false,true),"midair")
	chk(not c.push(i,p,true,false),"opaque")
	chk(not c.push(i,p+Vector3.BACK,true,true),"remote")
	chk(not c.push(i,p+Vector3.LEFT*1.601,true,true),"side")
	chk(not c.push(i,p+Vector3.FORWARD*1.8,true,true),"back")
	chk(c.push(i,p,true,true),"physical")
	var time:=.0
	for _step in ceili(1.54/dt):
		time+=dt
		var old:float=c.height[i]
		c.advance(dt,p,true)
		chk(c.height[i]>=old and c.height[i]<=C.TALL and c.clicks[i]>=0 and c.clicks[i]<=1.,"lift bounds")
		if time<.186:chk(c.height[i]==0.,"contact before lift")
		chk(not c.push(i,p,true,true),"no double lift")
		chk(not c.arrivals[i],"not through")
	chk(c.height[i]==C.TALL and c.clicks[i]==0.,"clear")
	c.advance(dt,C.LEVELS[i]+Vector3.FORWARD*.551,true)
	chk(c.arrivals[i],"crossed")

func probe(hz:int,variant:int)->void:
	var c:=C.new()
	var dt:=1./hz
	chk(not c.push(2,C.LEVELS[2]+Vector3.BACK,true,true),"no skipping")
	door(c,0,dt)
	if variant==0 or variant==4:door(c,1,dt)
	if variant!=1:c.visor(C.START)
	door(c,2,dt)
	if variant==0 or variant==4:door(c,4,dt)
	door(c,3,dt)
	chk(c.openings==(5 if variant==0 or variant==4 else 3),"accepted once")
	chk(c.rejected[0]==(variant==0 or variant==4) and c.rejected[1]==c.rejected[0],"recesses")
	chk(not c.triggered and not c.seen,"not by time alone")
	var p:=Vector3(-2.72,.0,-15.147)
	var ticks:=[0,0,0]
	var earlier:=[.0,.0,.0]
	for t in ceili(4.56/dt):
		c.advance(dt,p,true)
		if variant==3 and c.on and c.seconds>1.59:c.visor(p)
		if variant==4 and c.on and c.seconds<.143:c.visor(p)
		if variant==4 and not c.on and c.seconds>2.166:c.visor(p)
		c.observe(dt,variant!=2)
		for n in 3:
			chk(c.pads[n]>=earlier[n] and c.pads[n]<=1.,"travel monotonic")
			earlier[n]=c.pads[n]
			if c.pads[n]>.0 and c.pads[n]<1.:ticks[n]+=1
		chk(c.pads[0]>=c.pads[1] and c.pads[1]>=c.pads[2],"physically sequential")
		chk(not c.seen or (c.taps==3 and c.seen_low),"observed order")
	chk(ticks.min()>=2 and c.taps==3,"no missing pad")
	chk(c.seen==(variant==0),"no false witnesses")
	chk(c.triggered and c.passed and not c.finished,"separate reveal from progress")
	c.advance(dt,C.START,true)
	c.advance(dt,p,true)
	for j in 5:
		c.advance(dt,Vector3(3.5,0.,C.LEAVE+.011),true)
		c.advance(dt,Vector3(3.5,.3,C.LEAVE-.18),false)
	chk(not c.finished,"land over actual three lines")
	c.advance(dt,Vector3(3.55,0.,C.LEAVE-.08),true)
	chk(c.finished,"completion even without scanning")
	var counts:=[0,0,0,0,0,0,0,0,0,0,0]
	for e in c.events:counts[e[0]]+=1
	for i in range(6,11):chk(counts[i]==1,"single event "+str(i))
	for i in range(2,5):chk(counts[i]==c.openings,"one per door")
	chk(counts[5]==c.openings-3,"wrong branch fan once")
func _initialize()->void:
	for hz:int in [15,20,30,45,60,90,120]:
		for v in 5:probe(hz,v)
	print("AH_RULES checks=",checks," errors=",failures)
	quit(int(failures>0))
