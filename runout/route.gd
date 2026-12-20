extends RefCounted
# 压印道：三段实景和两个回弯，共 188 m。单位是中心线里程，不是世界 Z。
# 与 16 位毫米联机包共用同一真实空间。没有换段传送、滚动地图、换图触发器。
const HALF=3.7
const STARTS=[Vector3(-19,0,24),Vector3(-20.16,0,24.64),Vector3(-17.84,0,24.64),Vector3(-19,0,25.33)]
const HEAD=[0.,69.,138.]
const PLATES=[8.,77.,146.]
const EXIT=182.3
const RISE=1.08
# [里程, 通路所在一侧 (+1 向右，-1 向左，0 两侧均可), 稳定的道具类型]
const SLOTS=[
	[18.,1,0],[34.,-1,1],[43.,0,2],
	[60.,0,3],
	[85.,0,2],[95.,-1,0],[106.,1,1],[114.,0,3],
	[128.,-1,0],
	[152.,1,1],[160.5,-1,2],[169.,0,3],[176.,1,0]
]
const FORKS=[43.,85.,169.]
const FORK_OPEN=[1,-1,1]
const FORK_TAIL=2.77
const BENDS=[50.,69.,119.,138.]

static func fork_open(i):
	return FORK_OPEN[i]

static func slot_side(row):
	if row[1]!=0: return int(row[1])
	var i=FORKS.find(row[0])
	return 0 if i<0 else fork_open(i)
const TURNS=[1,1,-1,-1]

static func segment(s):
	return 0 if s<50. else 1 if s<69. else 2 if s<119. else 3 if s<138. else 4

static func yaw(s):
	return [0.,-PI*.5,PI,-PI*.5,0.][segment(s)]

static func point(s,offset=0.):
	if s<50.: return Vector3(-19.+offset,0.,25.-s)
	if s<69.: return Vector3(s-69.,0.,-25.+offset)
	if s<119.: return Vector3(-offset,0.,s-94.)
	if s<138.: return Vector3(s-119.,0.,25.+offset)
	return Vector3(19.+offset,0.,163.-s)

static func height(s):
	return clampf(minf((s-87.)/5.4,(105.-s)/5.4),0.,1.)*RISE

static func on_floor(s,offset=0.):
	return point(s,offset)+Vector3.UP*height(s)

static func corner(center,inside,remaining):
	# Distances to the entry and exit sides of a square elbow, monotone
	# even when cutting close to the inside wall. The capsule keeps the
	# singularity at the join unreachable. No nearest-segment snapping.
	return center-HALF+2.*HALF*clampf(inside/maxf(.001,inside+remaining),0.,1.)

static func along(p):
	if p.z<=-25.+HALF:
		if p.x<=-19.+HALF: return corner(50.,-25.+HALF-p.z,-19.+HALF-p.x)
		if p.x<-HALF: return 69.+p.x
		if p.x<=HALF: return corner(69.,p.x+HALF,-25.+HALF-p.z)
	if p.z>=25.-HALF:
		if p.x>=19.-HALF: return corner(138.,p.x-19.+HALF,p.z-25.+HALF)
		if p.x>HALF: return 119.+p.x
		if p.x>=-HALF: return corner(119.,p.z-25.+HALF,HALF-p.x)
	if p.x<-HALF: return 25.-p.z
	if p.x>HALF: return 163.-p.z
	return 94.+p.z

static func lateral(p,s):
	return (p-point(s)).rotated(Vector3.UP,-yaw(s)).x

static func offset(s,preference=1):
	# The service cutter goes through the gaps, never through a cage.
	# The two open sides of a splitter remain equivalent for a player.
	var result=0.
	for row in SLOTS:
		var distance=absf(s-row[0])
		if FORKS.has(row[0]) and s>row[0]: distance=maxf(0.,distance-FORK_TAIL)
		if distance>=4.45: continue
		var assigned=slot_side(row)
		var side=assigned if assigned!=0 else preference
		result+=float(side)*2.12*(1.-smoothstep(1.32,4.45,distance))
	return result

static func aim(p):
	var s=along(p)
	for v in BENDS:
		if s>=v-HALF and s<v+HALF:
			# Steer past the corner before asking for the next gate.
			return point(v+HALF+.1)
	for row in SLOTS:
		var tail=FORK_TAIL+.33 if FORKS.has(row[0]) else 1.18
		if row[0]+tail<s or row[0]-s>7.7: continue
		var side=slot_side(row)
		if side==0: side=-1 if lateral(p,s)<0. else 1
		return point(row[0]+tail+.24,2.15*side)
	return point(minf(s+4.6,EXIT+1.5))
