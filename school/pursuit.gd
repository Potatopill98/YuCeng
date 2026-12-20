extends RefCounted
# One per offender. Find a door-to-target course on the baked campus.
# Once released, follow the actual trail, including the stair taken by this
# particular player. A clear sight line can shorten the trail on flat ground.
const Path=preload("res://school/echo_path.gd")
const CELL=.25
const SPEED=preload("res://office/motion.gd").SPRINT*.98
static var floors=[]
var trace:Array[Vector3]=[]
var at=Vector3.ZERO
var yaw=0.
var release=0.
var last=Vector3.ZERO
var scan=0.

static func prepare():
	if not floors.is_empty(): return
	Path.prepare()
	for n in 2:
		var grid=AStarGrid2D.new()
		grid.region=Rect2i(-112,-41,225,50 if n else 110)
		grid.cell_size=Vector2.ONE*CELL
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for wall in Path.walls[n]:
			var lo=Vector2i(ceilf(wall.position.x/CELL),ceilf(wall.position.z/CELL))
			var hi=Vector2i(floorf(wall.end.x/CELL),floorf(wall.end.z/CELL))
			var box=grid.region.intersection(Rect2i(lo,hi-lo+Vector2i.ONE))
			if box.has_area(): grid.fill_solid_region(box)
		floors.append(grid)

static func cell(p):
	return Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))

func launch(a,t):
	prepare()
	var dest=a.p
	var stair=Path.in_stairway(dest)
	var n=1 if a.alt>1.65 else 0
	var side=signf(dest.x)
	if stair: dest=Vector3(26.95*side,0.,-9.26 if n else -.8)
	var grid=floors[n]
	var end=cell(dest)
	var choices=[]
	for room in [-18.,-9.,0.,9.,18.]:
		for s in [-1.,1.]:
			var x=room+s*3.
			var p=Vector3(x,0,-6.75)
			var d=p.distance_to(dest)
			# Start out of reach, preferably in the adjacent room.
			choices.append([absf(d-11.)+(55. if d<8.4 else 0.)+(.7 if s>0 and a.slot%2 else 0.),cell(p)])
	choices.sort_custom(func(x,y): return x[0]<y[0])
	var line=PackedVector2Array()
	for row in choices:
		if grid.is_point_solid(row[1]): continue
		line=grid.get_point_path(row[1],end)
		if line.size()>4: break
	if line.size()<2:
		# The capsule may touch a wall between two grid samples.
		line=grid.get_point_path(choices[0][1],end,true)
	for pt in line: trace.append(Vector3(pt.x,n*Path.UPPER,pt.y))
	if trace.size()<2: return false
	at=trace.pop_front()
	var dir=trace[0]-at
	yaw=atan2(dir.x,dir.z)
	last=foot(a)
	trace.append(last)
	release=t
	return true

func foot(a):
	var p=a.p
	var y=Path.walk_y(p.x,p.z,int(a.alt>1.65)) if Path.in_stairway(p) else (Path.UPPER if a.alt>1.65 else 0.)
	return Vector3(p.x,y,p.z)

func step(r,a,dt):
	var target=foot(a)
	if last.distance_to(target)>.16:
		last=target
		trace.append(target)
	scan-=dt
	if scan<=0.:
		scan=.13
		if absf(at.y-target.y)<.16 and not Path.in_stairway(target) and not Path.in_stairway(at):
			var d=target-at
			d.y=0.
			if d.length()>.09 and Path.limit(Vector3(at.x,0,at.z),d.normalized(),int(at.y>1.),d.length())>=d.length()-.001:
				trace.clear()
				trace.append(target)
				last=target
	var elapsed=r.time_passed-release
	var budget=dt*SPEED*smoothstep(0.,.31,elapsed)
	while budget>0. and not trace.is_empty():
		var delta=trace[0]-at
		if delta.length()>.003: yaw=atan2(delta.x,delta.z)
		at=at.move_toward(trace[0],budget)
		budget-=delta.length()
		if at.distance_squared_to(trace[0])<.00001: trace.pop_front()
	return elapsed>.64 and at.distance_to(a.p+Vector3.UP*a.alt)<1.01 and r.clear_line(at,a.p+Vector3.UP*a.alt)

