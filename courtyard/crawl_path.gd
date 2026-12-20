extends RefCounted
## The patrol clock is the existing, replicated entry stamp. No peer needs
## to integrate velocity, pick a random branch or send an extra transform.
const SPEED:=.76
const GRIP:=.54
const REST:=3.8
const ROUTE:=[
	Vector2(-2.8,-20.65),Vector2(.2,-19.88),Vector2(3.45,-18.8),
	Vector2(3.68,-15.22),Vector2(8.64,-15.04),Vector2(10.34,-17.32),
	Vector2(9.29,-21.92),Vector2(9.02,-24.92),Vector2(4.96,-25.62),
	Vector2(3.57,-27.28),Vector2(-2.8,-27.41),Vector2(-4.96,-25.62),
	Vector2(-8.78,-25.02),Vector2(-9.16,-22.3),Vector2(-10.23,-18.42),
	Vector2(-8.9,-15.04),Vector2(-3.56,-15.1),Vector2(-3.32,-18.24)]
var path:=Curve3D.new()

func _init():
	path.bake_interval=.08
	for i in ROUTE.size()+1:
		var j:=i%ROUTE.size()
		var p:Vector2=ROUTE[j]
		var tangent:Vector2=(ROUTE[(j+1)%ROUTE.size()]-ROUTE[j-1]).normalized()
		var h:=Vector3(tangent.x,0,tangent.y)*(.56 if absf(p.y+25.3)<.45 else .93)
		path.add_point(Vector3(p.x,0,p.y),-h,h)

func at(age:float)->Vector3:
	return path.sample_baked(fposmod(age*SPEED,path.get_baked_length()),true)

func direction(age:float)->Vector3:
	return (at(age+.19)-at(age-.19)).normalized()

func check(b,r):
	if not r.host or not b.rear or b.round_idx!=0 or r.outcome!=r.PLAY:return
	# A successful contact lasts long enough to show the hands closing.
	# The shared knockdown/revive flow takes over after that short hold.
	var t:float=r.time_passed
	if b.victim>=0:
		if t-b.caught_at<GRIP:return
		var slot:int=b.victim
		b.victim=-1
		for id in r.peers:
			var a=r.peers[id]
			if a.slot==slot and id==b.runner and not a.down:
				b.store_grab_retry(r,id)
				r.knock_down(a,"")
				break
		b.runner=-1
		r.sync_progress()
		r.snapshot()
		return
	var age:float=t-b.stamp
	if age<3.5 or b.delivered or t-b.caught_at<REST:return
	var center:=at(age)
	var reach:=center+direction(age)*.42
	for id in r.peers:
		var a=r.peers[id]
		if a.down or a.grace>0. or a.alt>.50:continue
		var nearest:=Geometry3D.get_closest_point_to_segment(a.p,center,reach)
		if a.p.distance_squared_to(nearest)>.51*.51:continue
		if not r.clear_line(a.p+Vector3.DOWN*.67,center+Vector3.DOWN*.67):continue
		b.victim=a.slot
		b.runner=id
		b.caught_at=t
		a.fast=false
		if b.holder==id:
			b.holder=-1
			b.carrier=-1
		r.sync_progress()
		r.snapshot()
		return
