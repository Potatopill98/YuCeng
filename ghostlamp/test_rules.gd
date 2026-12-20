extends SceneTree
const R:=preload("res://ghostlamp/focus.gd")
var checks:=0
var errors:=0
func verify(x:bool,what:String)->void:
	checks+=1
	if not x:
		if errors<12:print("FAIL ",what)
		errors+=1

func _initialize()->void:
	for fps in [15,24,30,60,90,120,240]:
		var dt:float=1./fps
		var r:=R.new()
		var park:=Vector3(.0,.0,5.211)
		r.use(park,false)
		verify(not r.grip,"air interaction denied")
		r.use(park,true,true)
		for i in fps:r.act(Vector2.UP,dt);r.slide(dt)
		verify(r.grip and r.iz==1,"no inherited held move")
		r.act(Vector2.ZERO,dt)
		r.act(Vector2.RIGHT,dt)
		for i in fps:r.slide(dt)
		verify(r.ix==1 and not r.turning,"lamp settles")
		r.act(Vector2.UP,dt)
		for i in fps*2:
			r.slide(dt)
			r.register(3 if absf(r.z)<.019 else 2,dt)
			r.act(Vector2.UP,dt)
		verify(r.iz==0 and r.locked and not r.grip,"stable dual lock beats autorepeat")
		var old:=r.height()
		for i in fps*5:
			r.monitor(park,dt,true,Vector3.ZERO,Vector3.FORWARD)
			r.use(park,true)
			verify(r.height()>=old,"no reverse lift")
			verify(r.handrail==.0 or is_zero_approx(r.height()),"deck before barrier")
			verify(not r.grip,"no reopening controls")
			old=r.height()
		verify(r.ready() and r.handrail==1.,"safe passage latches")
		var wings:=Vector3(4.8,.0,-5.765)
		for i in fps:
			r.monitor(wings,dt,true,Vector3.ZERO,Vector3.BACK)
		for i in fps:
			r.monitor(wings,dt,true,Vector3.RIGHT*.01,Vector3.FORWARD)
		verify(not r.noticed,"need both stillness and a view")
		var v:=1.
		for i in fps*6:
			r.monitor(wings,dt,true,Vector3.ZERO,Vector3.FORWARD)
			verify(r.voltage()<=v,"monotonic blackout")
			verify(r.voltage()==.0 or r.stand()==.0,"physical light off before the figure stands")
			v=r.voltage()
		verify(r.saw_rise and r.voltage()==.0 and r.stand()>.999 and r.shape()>.999,"optional cue stays")
		r.monitor(Vector3(-5.,.0,-15.61),dt,true,Vector3.ZERO,Vector3.FORWARD)
		verify(r.finished,"exit walk-through")
		var missed:=R.new()
		missed.locked=true
		for i in fps*5:missed.monitor(park,dt,true,Vector3.ZERO,Vector3.FORWARD)
		for i in fps:missed.monitor(wings,dt,true,Vector3.ZERO,Vector3.FORWARD)
		for i in fps*5:missed.monitor(wings,dt,true,Vector3.ZERO,Vector3.BACK)
		verify(missed.noticed and not missed.saw_rise,"looking away mid-cue does not claim witness")
	print("GHOSTLAMP_RULES ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
