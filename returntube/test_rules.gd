extends SceneTree
const C=preload("res://returntube/level.gd")
var checks:=0
var bad:=0
var frames:=0
var peak:=.0
func verify(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		if bad<8:printerr(reason)
		bad+=1
func run(r:C,hz:int)->void:
	var n:=0
	var dt:=1./hz
	while not (r.state in [C.BIN,C.HAND,C.DOCK]) and n<4*hz:
		var old:=r.cylinder
		var line:=r.state==C.LINE
		verify(not r.touch(0) and not r.touch(1) and not r.touch(2),"contact while moving")
		r.advance(dt,C.START)
		verify(r.coherent(),"unbalanced send")
		if line:peak=maxf(peak,r.cylinder.distance_to(old)/dt)
		n+=1
		frames+=1
func _initialize()->void:
	for hz in [15,20,24,30,45,60,90,120,144]:
		for loops in [0,1,3,22]:
			for repeats in [1,2,5]:
				var r:=C.new()
				verify(r.state==C.BIN and not r.stamped and not r.touch(1) and not r.touch(2),"initial state")
				var exit:=Vector3(-3.93,.0,-12.)
				r.advance(.1,exit)
				verify(not r.finished and r.gate==0.,"no panel bypass")
				for j in loops+repeats+1:
					verify(r.touch(0) and not r.touch(0),"lift")
					run(r,hz)
					var send:=1 if j>=loops and j<loops+repeats else 2
					verify(r.state==C.HAND and r.touch(send) and not r.touch(1),"hand")
					run(r,hz)
					if j<loops+repeats:
						verify(r.state==C.BIN and r.cylinder==C.TRAY and r.stamped==(j>=loops) and r.gate==0.,"wrong + stamp + re-stamp")
				verify(r.state==C.DOCK and r.returns==loops and r.bites==repeats and not r.seen and r.loops==loops+repeats,"through")
				for n in 4*hz:
					r.advance(1./hz,C.START)
					r.observe(1./hz,true)
				verify(not r.seen and r.offset==1. and r.gate==C.CLEARANCE and r.coherent(),"no accidental echo without prior observation")
				verify(not r.touch(0) and not r.touch(1) and not r.touch(2),"locked final")
				r.advance(.04,exit)
				verify(r.finished,"finish")
	verify(peak<2.68,"excess route velocity")
	print("RT_RULES checks=",checks," failures=",bad," frames=",frames," peak=",peak)
	quit(int(bad!=0))
