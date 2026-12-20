extends SceneTree
const Rule=preload("res://wallrain/runoff.gd")
const Cues=preload("res://wallrain/foley.gd")
const Gutter=preload("res://wallrain/gutter.gd")
const Climate=preload("res://wallrain/weather.gd")
var count:=0
var err:=0
func verify(valid:bool,key:String)->void:
	count+=1
	if not valid:
		err+=1
		if err<=15:push_error(key)

func _initialize()->void:
	for fps in [15.,30.,60.,120.]:
		check_rate(fps)
	var g:=Gutter.new()
	for i in 3:
		verify(g.intercept(i,.0)==1. and g.point(i,1.).is_equal_approx(Gutter.HIT[i]),"unobstructed seam")
		for f in range(1,181):
			var angle:=f*PI/360.
			var q:=g.intercept(i,angle)
			var impact:=g.point(i,q)
			verify(q>0. and q<=1. and impact.y>=-.112,"bounded jet")
			if q<1.:
				var d:=Vector2(Gutter.HINGE_X-impact.x,Gutter.HINGE_Y-impact.y)
				verify(absf(d.x*sin(angle)-d.y*cos(angle))<.00012 and d.length()<=Gutter.WIDTH+.001,"first physical intersection")
			if f==180:verify(q<.49 and absf(impact.x-Gutter.HINGE_X)<.00006,"wall stop")
	verify(Climate.TREAD.get_size()==Vector2(120.,224.),"tread matrix")
	for i in Cues.FILES.size():
		var stream:AudioStreamWAV=Cues.FILES[i]
		var buf:=stream.data
		var high:=0
		var nonzero:=0
		for k in range(0,buf.size(),2):
			var v:=absi(buf.decode_s16(k))
			high=maxi(high,v)
			if v>21:nonzero+=1
		verify(stream.mix_rate==22050 and high<32767 and high>1600 and nonzero>buf.size()*.031,"clip "+str(i))
		if i<3:verify(stream.loop_end*2==buf.size() and stream.loop_begin==0,"loop "+str(i))
	print("WALLRAIN_RULES ",count," checks, ",err," failures")
	quit(1 if err else 0)

func check_rate(fps:float)->void:
	var r:=Rule.new()
	var dt:=1./fps
	verify(r.open(0) and not r.open(1) and not r.open(2),"spawn")
	verify(not r.pull(Rule.START,true) and not r.pull(Rule.STALL[1]+Vector3.BACK,false),"no far or airborne use")
	verify(not r.pull(Rule.STALL[0]+Vector3.BACK,true),"same detent")
	for i in [1,0,1,2,2,2]:
		var reach:Vector3=Rule.STALL[i]+Vector3.BACK
		verify(r.pull(reach,true),"activate")
		for frame in ceili(fps*3.5):
			if r.station<0:break
			verify(not r.pull(reach,true),"no double toggles")
			r.tick(reach,dt,true,Vector3.ZERO)
			verify(not (r.open(0) and r.open(1)),"exclusive")
			for j in 3:
				verify(r.opening[j]==0. or (r.level[j]==1. and r.catches(j)),"no aperture over a wet board")
				verify(r.level[j]>=0. and r.level[j]<=1. and r.opening[j]>=.0 and r.opening[j]<=1.,"bounds")
			verify(r.solo_steps==0 and r.steps==0,"no remote marks")
		verify(r.station==-1 and r.latch_events==r.count,"eventual arrival")
	verify(r.open(1) and r.open(2),"full shelter")
	var front:=Vector3(.43,0.,-18.147)
	for f in ceili(fps*4.):r.tick(front,dt,true,Vector3.ZERO)
	verify(r.steps==7 and r.stopped_steps>=5 and r.solo_steps==0,"stationary witness")
	for f in ceili(fps*6.):r.tick(front,dt,true,Vector3.ZERO)
	verify(r.steps==7,"no unlimited spawning")
	r.tick(Vector3(.3,1.,-29.5),dt,false,Vector3(0.,0.,-.1))
	verify(r.steps==7 and r.solo_steps==0,"not airborne")
	for f in ceili(fps*8.):r.tick(Vector3(.3,0.,-28.99),dt,true,Vector3.ZERO)
	verify(r.steps==Rule.PHANTOM_LIMIT and r.boot(17).y>.2 and r.boot(21).y>1.75,"up the wall")
	r.tick(Vector3(-8.74,.58,-31.8),dt,false,Vector3.ZERO)
	verify(not r.finished,"landing required")
	r.tick(Vector3(-8.74,0.,-31.8),dt,true,Vector3.ZERO)
	verify(r.finished and not r.pull(front,true),"done")
	var d:=r.clock
	r.tick(Rule.START,dt,true,Vector3.ZERO)
	verify(r.clock==d,"no drift after end")
