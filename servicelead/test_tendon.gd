extends SceneTree
const Cord=preload("res://servicelead/tendon.gd")
var c:=Cord.new()
var checks:=0
var fail:=0
var largest:=0
var delta:=0.
func verify(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		fail+=1
		if fail<6:print("BAD ",why," tip=",c.tip," used=",c.used," nodes=",c.nodes," fault=",c.fault)

func to(p:Vector2,step:=.061)->void:
	var start:=c.tip
	var n:=maxi(1,ceili(start.distance_to(p)/step))
	for i in range(1,n+1):
		var prev:=c.tip
		var before:=c.used
		c.walk(start.lerp(p,float(i)/n))
		largest=maxi(largest,c.nodes.size())
		var extra:=absf(c.used-before)-c.tip.distance_to(prev)
		delta=maxf(extra,delta)
		verify(c.intact() and extra<.003,"geometry")
		if c.stalled:break

func _initialize()->void:
	for step:float in [.139,.057,.037,.013]:
		for a:float in [-1.,1.]:
			for b:float in [-1.,1.]:
				c.reset()
				var ax:=1.34+a*2.43
				var bx:=-1.34+b*2.43
				var journey:=[Vector2(.0,9.4),Vector2(ax,7.5),Vector2(ax,1.29),Vector2(bx,-1.31),Vector2(bx,-7.46),Vector2(.0,-9.14)]
				for p:Vector2 in journey:to(p,step)
				var ok:=a<.0 and b>.0
				if step>.1:print("ROUTE ",a," ",b," tip=",c.tip," stand=",c.dock_cost()," length=",c.used," turns=",c.nodes.size()-1)
				verify((c.dock_cost()<Cord.STOCK)==ok,"stand")
				to(Cord.KEY,step)
				verify(c.tip.is_equal_approx(Cord.KEY)==ok,"finish")
				journey.reverse()
				for p:Vector2 in journey:to(p,step)
				to(Cord.DRUM,step)
				verify(c.nodes.size()==1 and c.used<.0001,"unwrap")
		for s:float in [-1.,1.]:
			var trace:Array[Vector2]=[]
			c.reset()
			var o:Vector2=Cord.POSTS[0]
			for k in 391:
				var at:=o+Vector2.from_angle(PI*.5+s*TAU*k/151.)*(2.24+.2*sin(k*.067))
				to(at,step)
				trace.append(c.tip)
				if c.stalled:break
			verify(c.stalled and c.nodes.size()>36,"second wrap")
			trace.reverse()
			for t in trace:to(t,step)
			to(Cord.DRUM,step)
			verify(c.used<.0005 and c.nodes.size()==1,"reverse loops")
	print("SL_TENDON checks=",checks," failures=",fail," largest=",largest," max_excess=",delta)
	quit(int(fail>0))
