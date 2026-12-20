extends RefCounted
# The roll-call puppet walks one sheet of the already-baked school. Both
# the host contact test and the visible model use this exact projection.
# Collision data is immutable, shared by all four slots and all retries.
const Campus=preload("res://school/campus.res")
const UPPER=3.25
const FAN=[0.,.35,-.35,.63,-.63,1.,-1.,1.57,-1.57,2.27,-2.27,PI]
const REACH=6.45
const NEAR=.64
static var walls=[[],[]]

static func prepare():
	if not walls[0].is_empty(): return
	# This is a projection of the original, baked collision boxes, not an
	# extra physics world. A standing figure must clear both desks and
	# partitions. Ignore the two sloped ramp slabs; handle their Y below.
	for row in Campus.bounds:
		if not row[2].is_zero_approx(): continue
		var p:Vector3=row[0]
		var r:Vector3=row[1]*.5
		for n in 2:
			var y=n*UPPER
			if p.y+r.y<y+.25 or p.y-r.y>y+1.84: continue
			var box=AABB(Vector3(p.x-r.x,-.5,p.z-r.z),Vector3(r.x*2.,1.,r.z*2.))
			walls[n].append(box.grow(.205))
	# The open edge of a stair must not be used as a continuation of the
	# adjacent flat corridor. Real ramp paths are handled by ramp_path().
	for side in [-1,1]:
		var x=25.43 if side>0 else -28.6
		walls[0].append(AABB(Vector3(x,-.5,-10.7),Vector3(3.17,1.,9.02)))
		walls[1].append(AABB(Vector3(x,-.5,-8.24),Vector3(3.17,1.,10.8)))

static func in_stairway(p):
	return absf(p.x)>25.50 and p.z> -8.74 and p.z< -.96

static func walk_y(x,z,n):
	if absf(x)>25.50: return clampf((-z-1.65)/6.6,0.,1.)*UPPER
	return n*UPPER

static func limit(p,d,n,span):
	if in_stairway(p):
		# Keep the echo on the same stair flight or its landing.
		return minf(span,(-10.03-p.z)/d.z if d.z<0. else (4.5-p.z)/d.z) if absf(d.z)>.999 else 0.
	var end=p+d*span
	for cut in walls[n]:
		var hit=cut.intersects_segment(p,end)
		if hit==null: continue
		span=maxf(0.,p.distance_to(hit)-.04)
		if span<.12: return 0.
		end=p+d*span
	return span

static func choose(f,p,n,axis):
	# Prefer a readable line of sight, but never materialise at a player's
	# toes simply because the camera was facing a desk. Locked to world
	# space once chosen: looking around must not steer the doll.
	var best=-INF
	var ray=Vector3.FORWARD
	var gap=0.
	if in_stairway(p):
		ray=Vector3.FORWARD if p.z> -4.86 else Vector3.BACK
		if absf(axis.z)>.65 and limit(p,Vector3.BACK*signf(axis.z),n,REACH)>3.85:
			ray=Vector3.BACK*signf(axis.z)
		gap=limit(p,ray,n,REACH)
	else:
		for tilt in FAN:
			var dir=axis.rotated(Vector3.UP,tilt)
			var room=limit(p,dir,n,REACH)
			if room<.78: continue
			var score=minf(room,5.44)+axis.dot(dir)*2.73-(8. if room<2.65 else 0.)
			if score>best:
				best=score
				ray=dir
				gap=room
			if tilt==0. and room>5.31: break
		# In a corner the coarse fan may miss a long diagonal. Prefer
		# a farther entrance; approaching from the side is fairer than
		# silently materialising at arm's length.
		if gap<2.65:
			for k in 32:
				var dir=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/32.)
				var room=limit(p,dir,n,REACH)
				if room>gap:
					gap=room
					ray=dir
	f.aim=ray
	f.range=gap
	f.home=p+ray*gap


static func project(f,a,yaw,h,first):
	var p=a.p
	var n=1 if a.alt>1.65 else 0
	if first:
		var axis=Vector3.FORWARD.rotated(Vector3.UP,yaw)
		choose(f,p,n,axis)
	# Hold the initial direction, yet travel toward the player's most
	# recent footprint. A corner forces a new clear line on this storey.
	var delta=f.home-p
	delta.y=0.
	var near=NEAR
	var span=limit(p,f.aim,n,REACH)
	if span<near-.02:
		choose(f,p,n,-f.aim)
		delta=f.home-p
		span=f.range
	var gap=minf(span,minf(f.range,maxf(near+.79,delta.dot(f.aim))))
	var rest=near+(gap-near)*(1.-h)
	var offset=f.aim*minf(span,rest)
	var point=p+offset
	point.y=walk_y(point.x,point.z,n)
	f.spot=point
	f.has_path=span>.27 and f.range>.27
	return f.has_path

static func contact(f,a):
	# Recheck the actual reach, including vertical separation, instead of
	# treating "a timer elapsed" as proof the puppet reached a person.
	if not f.has_path or absf(f.spot.y-a.alt)>.80: return false
	var gap=f.spot-a.p
	gap.y=0.
	var reach=gap.length()
	if reach<.26 or reach>NEAR+.025: return false
	var n=1 if a.alt>1.65 else 0
	return limit(a.p,gap/reach,n,reach+.05)+.001>=reach
