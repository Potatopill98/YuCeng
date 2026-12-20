extends RefCounted
## The guide rollers run at a fixed waist height. A short factory loop is part
## of the lamp; pitch, shoulder camera and jump cannot feed extra main line.
## Keep the actual contact history, including turns around the same roller.
## Positions are (world x, world z), no state tied to scripted crossings.
const DRUM:=Vector2(.0,11.)
const KEY:=Vector2(.0,-11.)
const POSTS:=[Vector2(1.34,4.5),Vector2(-1.34,-4.5)]
const SURFACE:=1.92
const RIM:=1.971
const EDGES:=36
const PITCH:=TAU/EDGES
const VERTEX:=RIM/cos(PITCH*.5)
const R2:=RIM*RIM-.00008
const STOCK:=22.52
const MAX_TURNS:=83
var nodes:=PackedVector2Array([DRUM])
var tip:=DRUM
var used:=.0
var pulls:=0
var slackened:=0
var fault:=0
var stalled:=false
var checks:=0

func blocked(a:Vector2,b:Vector2)->int:
	var segment:=b-a
	var d:=segment.length_squared()
	if d<.00000001:return -1
	var index:=-1
	var first:=2.
	for i in 2:
		var c:Vector2=POSTS[i]
		var t:=clampf((c-a).dot(segment)/d,.0,1.)
		if t<first and (a+t*segment).distance_squared_to(c)<R2:
			index=i
			first=t
	return index

func tangent(from:Vector2,to:Vector2,obstacle:int)->Vector2:
	var centre:Vector2=POSTS[obstacle]
	var v:=from-centre
	var direction:=1 if v.cross(to-from)>=.0 else -1
	# For a point outside a convex regular polygon the adjacent grazing
	# corner lies within half one pitch of the inner-circle tangent.
	var theta:=v.angle()
	var adjacent:=roundi(theta/PITCH)
	if absf(v.length()-VERTEX)<.00023:
		adjacent+=direction
	else:
		var angle:=acos(clampf(RIM/v.length(),.0,1.))
		adjacent=roundi((theta+direction*angle)/PITCH)
	return centre+Vector2.from_angle(adjacent*PITCH)*VERTEX

func propose(p:Vector2)->PackedVector2Array:
	var out:=nodes.duplicate()
	# A reverse move can peel several adjacent contacts in one step, but
	# never an obstruction. A whole turn cannot disappear on a U-turn.
	while out.size()>1 and blocked(out[-2],p)<0:
		out.resize(out.size()-1)
	for j in MAX_TURNS:
		var i:=blocked(out[-1],p)
		if i<0:return out
		var v:=tangent(out[-1],p,i)
		if blocked(out[-1],v)>=0 or out.size()>=MAX_TURNS:break
		out.append(v)
	fault+=1
	return PackedVector2Array()

func amount(path:PackedVector2Array,p:Vector2)->float:
	if path.is_empty():return INF
	var total:=p.distance_to(path[-1])
	for i in range(1,path.size()):total+=path[i].distance_to(path[i-1])
	return total

func commit(path:PackedVector2Array,p:Vector2,cost:float)->void:
	pulls+=maxi(0,path.size()-nodes.size())
	slackened+=maxi(0,nodes.size()-path.size())
	nodes=path
	tip=p
	used=cost

func walk(next:Vector2)->Vector2:
	stalled=false
	if tip==next:return tip
	checks+=1
	var route:=propose(next)
	var cost:=amount(route,next)
	if cost<=STOCK:
		commit(route,next,cost)
		return next
	# Never correct through a physics obstacle. Trim the displacement
	# just made by CharacterBody3D to a legal prefix. The player can
	# step back or recall immediately; no extra reach at low FPS.
	stalled=true
	var low:=tip
	var high:=next
	for i in 8:
		var middle:=(low+high)*.5
		var estimate:=propose(middle)
		var needed:=amount(estimate,middle)
		if needed<=STOCK:
			route=estimate
			cost=needed
			low=middle
		else:high=middle
	if cost<=STOCK:commit(route,low,cost)
	return tip

func dock_cost()->float:
	return amount(propose(KEY),KEY)

func draw_in(metres:float)->void:
	var step:=metres
	while step>.0:
		var d:=tip.distance_to(nodes[-1])
		if d>step:
			tip=tip.move_toward(nodes[-1],step)
			break
		tip=nodes[-1]
		if nodes.size()==1:break
		nodes.resize(nodes.size()-1)
		step-=d
	used=amount(nodes,tip)
	stalled=false

func reset()->void:
	nodes=PackedVector2Array([DRUM])
	tip=DRUM
	used=.0
	stalled=false

func intact()->bool:
	if nodes.is_empty() or nodes[0]!=DRUM or fault!=0 or not tip.is_finite():return false
	if absf(used-amount(nodes,tip))>.0005 or used>STOCK+.000005:return false
	for i in range(1,nodes.size()):
		if blocked(nodes[i-1],nodes[i])>=0:return false
	return blocked(nodes[-1],tip)<0
