extends SceneTree
const R:=preload("res://coldaisle/caster.gd")
var fail:=0
var checks:=0
var rate:=60
var dt:=1./60.

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		fail+=1
		if fail<24:print("FAIL hz=",rate," ",why)

func roll(r:R,v:Vector2,clamp:bool,seconds:float)->void:
	for i in ceili(seconds/dt):r.advance(dt,v,clamp,r.hand())

func one(i:int)->void:
	rate=i
	dt=1./i
	for j in 12:
		var r:=R.new()
		r.spin=TAU*j/12.
		r.grab(false)
		r.linked(r.hand())
		roll(r,Vector2.UP,false,3.92)
		check(r.bad and r.drops==1 and r.clear==0 and r.doors[0]<-.99,"blind push stalls before closed gate")
		check(r.s<5.685 and r.s>=5.56-R.FORE and absf(r.v)<.00001,"coast stopped outside shutter")
		var stalled:=r.s
		roll(r,Vector2.UP,true,2.)
		check(absf(r.s-stalled)<.001,"held brake cannot undo an impact")
		roll(r,Vector2.DOWN,false,1.683)
		check(not r.bad and r.s+R.FORE<R.BACK[0],"backing past brass frees the gate")
		roll(r,Vector2.UP,true,32.)
		check(r.clear==2 and r.lifts==2 and r.hard==7,"both groups crossed by keeping clamp on")
		roll(r,Vector2.UP,true,3.49)
		check(r.parked and not r.grip and r.v==0.,"braked stop in the dock")
		roll(r,Vector2.ZERO,false,4.711)
		check(r.replayed_turns>1.8 and absf(r.spare-r.spin)<.003,"shelf ends at same tooth as cart")
		var b:=R.new()
		b.grab(false)
		b.linked(b.hand())
		b.spin=TAU*j/12.
		for stage in 2:
			while absf(b.x-R.PAD[stage])>.083 and b.clock<18.:
				b.advance(dt,Vector2(signf(R.PAD[stage]-b.x),0.),false,b.hand())
			if b.clock>=18.:check(false,"steering");return
			var until:=float(R.GATES[stage])-.028
			while b.s<until and b.clock<35.:b.advance(dt,Vector2.UP,false,b.hand())
			roll(b,Vector2.ZERO,true,.734)
			check(b.clear==stage+1 and b.muted==3*(stage+1) and b.drops==0,"mat alone damped wheel")
		roll(b,Vector2.UP,false,3.5)
		check(not b.parked and b.jam>.0 and absf(b.s-(R.HOME-1.265))<.001,"no lateral teleport into mouth")
		roll(b,Vector2.LEFT,false,.505)
		roll(b,Vector2.ZERO,false,.291)
		roll(b,Vector2.UP,false,1.317)
		check(not b.parked and b.misfeeds==1,"spring stop rejects a crash")
		roll(b,Vector2.UP,true,4.0)
		check(b.parked and b.misfeeds==1,"brake parks after one rebound")
		var c:=R.new()
		c.grab(false)
		c.linked(c.hand())
		roll(c,Vector2.UP,false,1.821)
		var letgo:=c.s
		check(letgo+R.FORE<R.SEAM[0][0],"hands off before the stone seam")
		c.let_go()
		roll(c,Vector2.ZERO,false,2.93)
		check(c.s>letgo+.293 and c.v==0. and not c.grip,"finite free coast")
		check(c.bad and c.clear==0,"unattended hard crossing not free")
		check(c.can_grab(c.hand(),true,Vector3.FORWARD) and not c.can_grab(c.hand(),true,Vector3.BACK),"handle side and gaze")

func edge_guard()->void:
	# Compare contact with the light felt, not the broader rubber support.
	var old_false_negative:=0
	var old_false_positive:=0
	var matches:=0
	for i in 2:
		for direction in [-1.,1.]:
			for n in [0.,.354,.491,.499,.502,.503,.549,.725]:
				var axle:float=R.PAD[i]+direction*n
				var physical_x:=axle+.327
				var left:float=R.PAD[i]+.327-.536
				var right:float=R.PAD[i]+.327+.536
				var fits:=physical_x-.034>=left-.000001 and physical_x+.034<=right+.000001
				var old:=absf(physical_x-R.PAD[i])+.034<=.851
				var accepts:=R.lane(i,axle,R.SEAM[i][0])
				if old and not accepts:old_false_negative+=1
				if not old and accepts:old_false_positive+=1
				if fits==accepts:matches+=1
				check(fits==accepts,"both tread edges agree with the light felt")
				if absf(axle)>R.LIMIT:continue
				for hz in [15,30,60,120]:
					var sim:=R.new()
					sim.clear=i
					if i==1:sim.doors[0]=1.
					sim.x=axle
					sim.s=R.SEAM[i][0]-R.FORE-1.33/hz
					sim.v=3.21
					sim.grab(false)
					sim.linked(sim.hand())
					sim.advance(1./hz,Vector2.UP,false,sim.hand())
					check(sim.strikes==1 and sim.bad!=fits,"swept rim contact, hz="+str(hz))
	print("TRACKS ",matches," of 32; plain backing looked safe ",old_false_negative," / looked outside ",old_false_positive)

func _initialize()->void:
	edge_guard()
	for rate0 in [15,24,30,50,60,90,120,144,240]:one(rate0)
	print("COLD_RULES ",checks," failures ",fail)
	quit(int(fail>0))
