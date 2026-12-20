extends RefCounted
const CELL=5.
# 760 m expanded 8-zone escape gauntlet (152 grid cells, 12 corners).
# KNOTS[0..2] (0..100m) remain byte-identical so offline art/fixed meshes align cleanly.
# All coordinates stay strictly inside x in [-75, +115], z in [-305, +5] (within wire.gd +-327m).
const KNOTS=[
	Vector2i(0,0),Vector2i(0,-10),Vector2i(10,-10),Vector2i(10,-22),
	Vector2i(-3,-22),Vector2i(-3,-36),Vector2i(10,-36),Vector2i(10,-49),
	Vector2i(20,-49),Vector2i(20,-57),Vector2i(4,-57),Vector2i(4,-49),
	Vector2i(-11,-49),Vector2i(-11,-59)
]
# Nine blind decoy spurs; return walls remain hidden behind the second elbow.
const BRANCHES=[
	[Vector2i(0,-6),Vector2i(-2,-6),Vector2i(-2,-4)],
	[Vector2i(0,-10),Vector2i(0,-12),Vector2i(-2,-12)],
	[Vector2i(10,-22),Vector2i(10,-24),Vector2i(12,-24)],
	[Vector2i(4,-22),Vector2i(4,-24),Vector2i(6,-24)],
	[Vector2i(-3,-30),Vector2i(-5,-30),Vector2i(-5,-28)],
	[Vector2i(10,-36),Vector2i(12,-36),Vector2i(12,-34)],
	[Vector2i(20,-49),Vector2i(22,-49),Vector2i(22,-47)],
	[Vector2i(4,-57),Vector2i(2,-57),Vector2i(2,-59)],
	[Vector2i(-11,-49),Vector2i(-13,-49),Vector2i(-13,-47)]
]
const BAYS=[
	Vector2i(0,-1),Vector2i(4,-10),Vector2i(10,-19),Vector2i(1,-22),
	Vector2i(-3,-34),Vector2i(7,-36),Vector2i(10,-47),Vector2i(16,-49),
	Vector2i(12,-57),Vector2i(-4,-49),Vector2i(-11,-58)
]
const NAMES=["样本复核间","双层观测厅","标本库","冷却井","废物装卸坡道","高压配电暗道","排风压迫道","室外雨槽"]
const BANDS=[0.,70.,147.,246.,348.,475.,595.,685.]
var cells={}
var stations={}
var points:Array[Vector3]=[]
var path_grid:Array[Vector2i]=[]
var mains:Array[Vector3]=[]
var dead_end:Array[Vector3]=[]
var spurs=[]
var spur_cells={}
var total=0.

func setup():
	for i in KNOTS.size()-1:
		var a=KNOTS[i]
		var b=KNOTS[i+1]
		var step=Vector2i(signi(b.x-a.x),signi(b.y-a.y))
		while a!=b:
			stations[a]=float(path_grid.size())*CELL
			path_grid.append(a)
			cells[a]=stations[a]
			a+=step
	stations[KNOTS[-1]]=float(path_grid.size())*CELL
	path_grid.append(KNOTS[-1])
	cells[KNOTS[-1]]=stations[KNOTS[-1]]
	total=stations[KNOTS[-1]]
	for a in KNOTS: mains.append(pos(a))
	for a in path_grid: points.append(pos(a))
	for i in BRANCHES.size():
		var chain=BRANCHES[i]
		var a:Vector2i=chain[0]
		var station=stations[a]
		var up=Vector3.UP*deck(station)
		var origin=pos(a)+up
		var elbow=pos(chain[1])+up
		var finish=pos(chain[2])+up
		var first=origin.distance_to(elbow)
		spurs.append({entry=origin,bend=elbow,dir=(elbow-origin).normalized(),
			out=(finish-elbow).normalized(),first=first,length=first+elbow.distance_to(finish),s=station})
		dead_end.append(finish)
		for endpoint in [chain[1],chain[2]]:
			var step=Vector2i(signi(endpoint.x-a.x),signi(endpoint.y-a.y))
			assert(absi(step.x)+absi(step.y)==1,"branch must be rectilinear")
			while a!=endpoint:
				a+=step
				assert(not cells.has(a),"decoy shouldn't reconnect")
				cells[a]=station
				spur_cells[a]=i
	for a in BAYS:
		for x in range(-1,2):
			for z in range(-1,2):
				var k=a+Vector2i(x,z)
				if not cells.has(k): cells[k]=cells[a]

static func pos(a): return Vector3(a.x*CELL,0.,a.y*CELL)

func band(d):
	var b=0
	for i in BANDS.size():
		if d>=BANDS[i]: b=i
	return b

# Map 8 authored visual zones onto the 6 existing room/footstep audio banks (band 7 -> outdoor 5).
func audio_band(d:float) -> int:
	return [0,1,2,3,4,3,2,5][band(d)]

# Arc length, not a shortcut through the partition. On a spur x stays
# at the junction (for one-shot doors/checkpoints); y is the walked depth.
func spur_at(index,d):
	var b=spurs[index]
	if d<=b.first: return b.entry+b.dir*maxf(0.,d)
	return b.bend+b.out*minf(d-b.first,b.length-b.first+1.42)

func nearest(p):
	var cell=Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))
	var branch=spur_cells.get(cell,-1)
	if branch>=0:
		var b=spurs[branch]
		var along=(p-b.entry).dot(b.dir)
		var across=(p-b.bend).dot(b.out)
		var half=CELL*.5
		# Parameterize the elbow as a corner, even if the runner cuts it.
		var d=along
		if across>=half:
			d=b.first+across
		elif along>b.first-half:
			var inwards=along-(b.first-half)
			d=b.first-half+2.*half*clampf(inwards/maxf(.01,inwards+half-across),0.,1.)
		return Vector3(b.s,d,-1.-float(branch))
	var offset=0.
	var best=INF
	var miles=0.
	var i=0
	for j in mains.size()-1:
		var a=mains[j]
		var b=mains[j+1]
		var span=b-a
		var u=clampf((p-a).dot(span)/span.length_squared(),0.,1.)
		var q=a+u*span
		var d=Vector2(p.x-q.x,p.z-q.z).length_squared()
		if d<best:
			best=d
			miles=offset+u*span.length()
			i=j
		offset+=span.length()
	return Vector3(miles,sqrt(best),float(i))

static func deck(d):
	return 3.3*minf(clampf((d-237.5)/15.,0.,1.),clampf((282.5-d)/15.,0.,1.))

func at(d):
	var left=clampf(d,0.,total)
	for j in mains.size()-1:
		var a=mains[j]
		var b=mains[j+1]
		var span=a.distance_to(b)
		if left<=span: return a.lerp(b,left/span)+Vector3.UP*deck(d)
		left-=span
	return mains[-1]
