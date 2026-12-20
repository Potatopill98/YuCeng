extends SceneTree
const C=preload("res://closingshift/level.gd")
var checks:=0
var bad:=0
func ok(v:bool,k:String)->void:
	checks+=1
	if not v:
		if bad<9:print("FAIL ",k)
		bad+=1
func _initialize()->void:
	for rate:int in [15,20,30,45,60,90,120]:
		var dt:=1./rate
		for i in C.N:
			var s=C.new()
			s.strike(i)
			var p=C.latch(i)
			for frame in ceili(1.035*rate):
				s.advance_gate(i,p+Vector3.BACK*4.,dt)
				ok(s.heights[i]>=.0 and s.heights[i]<=C.OPEN,"height")
				if frame*dt<C.WARN-dt:ok(absf(s.heights[i]-C.OPEN)<.0001,"no early drop")
			for edge:float in [-.711,.711]:
				var h:float=s.heights[i]
				for f in rate:
					s.advance_gate(i,p+Vector3.BACK*edge,dt)
					ok(s.heights[i]>=h-.00001,"anti crush")
				if i==0:ok(s.sample_done,"intro recovery")
			for f in rate*2:s.advance_gate(i,p+Vector3.FORWARD*3.,dt)
			if i>0 and i%3==0:
				ok(absf(s.heights[i]-2.394)<.0001,"actual clearance under refuge")
				s.secured[i/3-1]=true
				for f in rate:s.advance_gate(i,p+Vector3.FORWARD*2.,dt)
				ok(s.heights[i]==.0,"close from downstream")
			elif i>0:ok(s.heights[i]==.0,"bad shortcut closed")
		for leg in 3:
			var a=C.new()
			a.stage=leg
			var b:float=C.BEGIN[leg]
			var p:=Vector3(.0,.0,-b)
			for f in ceili(1.32*rate):
				if a.rest>0.:break
				a.advance(dt,p)
			ok(a.rest>0. and a.failures==1 and a.stage==leg,"stay caught")
			var t:=0.
			while not a.respawn and t<2.:
				t+=dt
				a.advance(dt,p)
			ok(t>=1.56 and t<1.64 and a.respawn,"brief restart")
			a.respawn=false
			p=C.advance_point(leg)
			for f in rate*4:a.advance(dt,p)
			ok(a.rest==0. and a.stage==leg and not a.in_run,"local checkpoint")
			var passed:=false
			for f in rate*8:
				p.z-=C.RUN*dt
				a.advance(dt,p)
				if a.stage>leg:
					passed=true
					break
				if a.in_run:ok(a.approach>4.8,"moving gap")
			ok(passed and a.failures==1 and not a.in_run,"faster than chase")
			# Intentionally turn straight back through a moving threshold.
			for f in ceili(.31*rate):
				p.z+=C.RUN*dt
				a.advance(dt,p)
			ok(a.heights[3+leg*3]>=2.2,"no stranded walk-back")
			var c=C.new()
			c.stage=leg
			for f in rate*42:
				if c.rest>0.:break
				var ang:=f*dt*3.59
				c.advance(dt,Vector3(cos(ang)*2.,.0,-b-3.-sin(ang)*2.))
			ok(c.rest>0. and c.seconds>6. and c.seconds<38.,"running circles not endless")
			for blind in 3:
				var d=C.new()
				d.stage=3
				for f in rate*6:
					d.advance(dt,Vector3(.0,.0,-148.3))
					d.observe(dt,blind==0 or (blind==1 and f>rate))
					ok(d.paw>=0. and d.paw<1. and d.twist>=0. and d.twist<=1.,"motion bound")
				ok(d.seen==(blind==0),"witness needs before and after")
				d.advance(dt,Vector3(2.9,.0,-156.))
				ok(d.finished,"exit independent")
	print("CS_RULES ",checks," checks, ",bad," failures")
	quit(int(bad>0))
