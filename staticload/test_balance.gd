extends SceneTree
## Pure shaft checks. Separately, test_hall.gd traverses the real scene via input.
const R=preload("res://staticload/balance.gd")
const P=R.Phase
var r:R
var dt:float
var failures:=0
var ticks:=0
var hz:int
var choice:int

func require(ok:bool,label:String)->void:
	if ok:return
	if failures<12:printerr("FAIL ",hz,"Hz path ",choice,": ",label," [",P.keys()[r.phase],"]")
	failures+=1

func spin(n:int,on_b:=false,on_a:=false)->void:
	for i in n:
		r.update(dt,on_b,on_a)
		ticks+=1
		require(absf(r.a_y()+r.b_y()+R.DROP)<.00001 and r.stroke>=0 and r.stroke<=R.DROP,"stroke conserved")
		require(r.gates[R.Gate.SIDE_A]==0 or (r.stroke==R.DROP and r.latched),"side gate interlock")
		require(r.exit_slide==0 or r.latched,"service threshold interlock")

func reach(state:int,on_b:=false,on_a:=false)->void:
	for i in hz*8:
		if r.phase==state:return
		spin(1,on_b,on_a)
	require(false,"cannot reach "+str(P.keys()[state]))

func run()->void:
	r=R.new()
	dt=1.0/hz
	spin(hz)
	require(not r.discharge() and not r.brake(),"no remote actions at start")
	r.tow=true
	for i in hz*3:
		r.push(1.65,dt)
		spin(1)
	reach(P.LOAD)
	require(r.cart==0 and r.load_a==240.0,"whole test weight before lowering A")
	reach(P.BOARD)
	spin(hz)
	require(r.discharge(),"B can discharge")
	reach(P.RIDE,true)
	# A passenger temporarily off the plate cannot accelerate an unloaded shaft.
	spin(hz*2)
	require(r.stroke==R.DROP and r.load_a==0 and r.load_b==0 and r.rate==0,"zero-load hold")
	spin(roundi(hz*.40),true)
	var v:=absf(r.rate)
	spin(2)
	require(absf(r.rate)<v,"coast during jump")
	reach(P.LAND,true)
	spin(hz,true)
	r.mark_clear()
	spin(2*hz)
	r.approach_exit()
	require(r.phase==P.ZERO and r.stroke==0 and not r.released and not r.brake(),"empty well stays still, locked")
	r.witness()
	spin(maxi(1,hz/3))
	require(r.stroke==0 and r.load_a==0,"brief visible zero")
	if choice==1:require(r.brake(),"brake before landing")
	if choice!=1:
		reach(P.WARN)
		spin(hz)
		require(r.load_a==68.0 and r.load_b==0,"unoccupied load")
		if choice==0:require(r.brake(),"brake on landing")
		else:
			r.step_unbraked()
			reach(P.CAUGHT,false,true)
			require(absf(r.stroke-(R.DROP-1.86))<.001 and r.brake(),"overspeed catch and manual reset")
	reach(P.SAFE,false,true)
	spin(hz,false,true)
	require(r.load_a==136.0 and r.gates[R.Gate.SIDE_A]==1,"rider on latched car")
	r.approach_exit()
	spin(hz)
	require(r.exit_slide==1.0 and r.load_a==68.0,"service gate opened, unexplained load remains")

func _initialize()->void:
	for freq in [15,30,60,120]:
		hz=freq
		for path in 3:
			choice=path
			run()
	print("SHAFT 4 rates x 3 choices | ticks=",ticks," fails=",failures)
	quit(1 if failures else 0)
