extends RefCounted

# The two levels are mutually exclusive. Reuse the room's replicated enemy
# transform, wake time and alarm clock for the face and first beam contact.
const BOOTH = Vector3(-11,0,-20.15)
const HOLD = 1.56
const WINDUP = 1.85
const REACH = 14.
var grid=AStarGrid2D.new()
var route=PackedVector2Array()
var refresh=0.
var victim=-1
var intercepted=false

func build(blocks):
	grid.region=Rect2i(-57,-55,115,111)
	grid.cell_size=Vector2(.5,.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for rect in blocks:
		var area=rect.grow(.34)
		var start=Vector2i((area.position*2.).ceil())
		var end=Vector2i((area.end*2.).floor())
		var cut=Rect2i(start,end-start+Vector2i.ONE).intersection(grid.region)
		if cut.has_area(): grid.fill_solid_region(cut,true)

func closest(p):
	var c=Vector2i(roundi(p.x*2.),roundi(p.z*2.))
	for radius in 4:
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				var cell=c+Vector2i(x,y)
				if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell): return cell
	return c

func begin(r,p):
	r.keeper_pos=p
	r.keeper_heading=0.
	r.awake_at=r.time_passed
	r.alarm_until=-1.
	refresh=0.
	victim=-1
	route.clear()

func hide(r):
	r.awake_at=-1.
	r.alarm_until=-1.
	route.clear()

func illuminated(r,a):
	if not a.lit or a.down: return false
	var delta=r.keeper_pos-a.p
	if delta.length()>REACH: return false
	var beam=Vector3.FORWARD.rotated(Vector3.RIGHT,a.pitch).rotated(Vector3.UP,a.yaw)
	var eye=a.p+Vector3.UP*(1.598+a.get("alt",0.)-.47*a.get("crouch",0.))
	var face=r.keeper_pos+Vector3.UP*1.62
	if beam.dot((face-eye).normalized())<.897: return false
	var ray=PhysicsRayQueryParameters3D.create(eye,face,1)
	return r.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func simulate(r,dt):
	var traffic=r.traffic
	if traffic.phase==traffic.CLEAR:
		hide(r)
		return
	if traffic.phase==traffic.TOLL and not traffic.checkpoint and not intercepted:
		for a in r.peers.values():
			if not a.down and a.p.x<2. and a.p.z<5.:
				intercepted=true
				if r.awake_at<0.:
					var den=Vector3(-7,0,-2.85)
					if a.p.distance_to(den)<5.: den=Vector3(3,0,6.)
					begin(r,den)
				break
	if r.awake_at<0.: return
	var now=r.time_passed
	var nearest=INF
	var target=-1
	var lit=false
	for id in r.peers:
		var a=r.peers[id]
		if a.down or a.grace>0.: continue
		if illuminated(r,a): lit=true
		var distance=a.p.distance_to(r.keeper_pos)
		if distance<nearest:
			nearest=distance
			target=id
	if target<0:
		r.alarm_until=-1.
		return
	if lit and now-r.awake_at>=.38:
		if r.alarm_until<0: r.alarm_until=now
		if now-r.alarm_until>=HOLD:
			hide(r)
			r.notify("它缩回暗处了。","relay")
		return
	r.alarm_until=-1.
	var player=r.peers[target]
	var offset=player.p-r.keeper_pos
	var age=now-r.awake_at
	r.keeper_heading=atan2(offset.x,offset.z)
	if age<WINDUP: return
	if nearest<1.12 and r.clear_line(r.keeper_pos,player.p):
		player.marked=true
		hide(r)
		r.knock_down(player,"")
		return
	refresh-=dt
	if refresh<=0. or target!=victim:
		refresh=.22
		victim=target
		route=grid.get_point_path(closest(r.keeper_pos),closest(player.p))
		if route.size()>1: route.remove_at(0)
	if route.is_empty(): return
	var goal=Vector3(route[0].x,0,route[0].y)
	var speed=3.62 if traffic.phase==traffic.LEAVING else 3.04
	r.keeper_pos=r.keeper_pos.move_toward(goal,speed*dt)
	if r.keeper_pos.distance_to(goal)<.01: route.remove_at(0)

