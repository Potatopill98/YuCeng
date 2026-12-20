extends SceneTree
# Real title scene, normal host-owned movement and collisions. No position,
# timer, phase or outcome writes. Optional paired runs use loopback ENet only.
const S=preload("res://school/service.gd")
const Floor=preload("res://office.tscn")
var g
var r
var b
var age=0
var checks=0
var fails=0
var network=false
var guest=false
var limit=0
var walked=0.
var shots=false
var stopped=false
var reached=0
var lastp
var penalties=0
var north=false
var mode=""
var watchdog=0

func _initialize(): main.call_deferred()

func verify(ok,txt):
	checks+=1
	if not ok:
		printerr("FAIL ",txt)
		fails+=1
	else:
		print("OK ",txt)
	return ok

func reject(txt):
	if stopped: return
	stopped=true
	fails+=1
	var p=me() if r and r.peers.has(r.me) else {}
	printerr("ABORT ",txt," ",p," at ",r.time_passed if r else -1," snap=",b.pack() if b else [])
	if g:
		g.stop_audio()
		r.shutdown()
		g.queue_free()
	quit(1)

func _process(_dt):
	if not stopped and limit and Time.get_ticks_msec()>limit: reject("wall timeout")
	if not stopped and r and r.ready_to_play and r.peers.has(r.me):
		var a=me()
		if lastp!=null and a.p.distance_to(lastp)<.49: walked+=a.p.distance_to(lastp)
		lastp=a.p
	return false

func key(k):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g.testing=false
	g._input(event)
	g.testing=true

func frames(n):
	for j in n: await physics_frame

func me(): return r.peers[r.me]

func photo(tag):
	if not shots: return
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	var where=ProjectSettings.globalize_path("res://").path_join("../qa/school/").simplify_path()+"/"
	verify(image.save_jpg(where+tag+".jpg",.93)==OK,"photo "+tag)

func ready_to_move():
	if b.phase==S.WAIT: return true
	var t=r.time_passed
	return b.signal_at(t)!=S.STOP and b.signal_at(t+(.30 if guest else .086))!=S.STOP

func walk(x,z,tol=0.):
	if stopped: return
	if tol<=0.: tol=.228 if guest else .078
	var dest=Vector3(x,0,z)
	var best=INF
	var still=0
	g.pitch=-.093
	for j in 2400:
		if not r.peers.has(r.me):
			reject("missing self")
			return
		var a=me()
		var delta=dest-a.p
		if delta.length()<=tol: break
		if delta.length()<best-.018:
			best=delta.length()
			still=0
		if not ready_to_move(): r.local_axis=Vector2.ZERO
		else:
			# Input packets, not body coordinates. Turn to the waypoint and
			# walk forward. Guest releases early enough for transport jitter.
			r.local_yaw=atan2(-delta.x,-delta.z)
			r.local_axis=Vector2(0,-1)
			if guest and delta.length()<.63: r.local_axis=Vector2(0,-.67)
			still+=1
			if still>190:
				reject("blocked on walk "+str(dest))
				return
		await physics_frame
	r.local_axis=Vector2.ZERO
	await frames(5)
	if dest.distance_to(me().p)>.43:
		reject("missed "+str(dest))
		return
	reached+=1
	if north: print("WALK ",reached," ",me().p," alt ",me().alt," t=",r.time_passed)

func use(obj):
	var d=S.POINTS[obj]-g.cam.position
	r.local_yaw=atan2(-d.x,-d.z)
	g.pitch=asin(d.normalized().y)
	await frames(5)
	if not verify(g.focus_id==obj,"interaction "+str(obj)+" focus="+str(g.focus_id)):
		reject("focus")
		return
	key(KEY_E)
	await frames(8 if guest else 3)

func wait_phase(q):
	var countdown=0
	while b.phase<q and not stopped:
		if countdown>8500:
			reject("wait phase "+str(q))
			return
		countdown+=1
		await physics_frame
	verify(b.phase==q,"phase "+str(q))

func roll(i,lane):
	var point=S.CIRCLES[i]
	await walk(lane,.115)
	await walk(lane,-7.827)
	await walk(point.x,point.z)
	verify(b.on_circle(me(),i),"stand in "+S.ROOMS[i]+" at "+str(me().alt))
	r.local_yaw=0.
	g.pitch=-.056
	if i==0: await photo("lectern")
	for j in 710:
		if b.marks&(1<<i): break
		await physics_frame
	if not verify(b.marks&(1<<i),"hold until call "+S.ROOMS[i]):
		reject("no roll stamp")
		return
	await walk(lane,-7.77)
	await walk(lane,.079)

func stairs(side,up):
	var path=[Vector2(26.95,.02),Vector2(26.95,-9.26),Vector2(23.915,-9.26),Vector2(23.915,.02)]
	if not up: path.reverse()
	for p in path:
		await walk(p.x*side,p.y)
		if absf(p.x-26.95)<.01 and p.y< -8.:
			verify(absf(me().alt-S.UPPER)<.09,"actual upper landing "+str(side))
	verify(absf(me().alt-(S.UPPER if up else 0.))<.07,"stair walk "+str(side)+" up="+str(up))

func next_red():
	for j in 670:
		if b.signal_at(r.time_passed)==S.STOP and b.remains(r.time_passed)>2.115: return
		await physics_frame
	reject("no complete stop signal")

func challenge(_upper):
	await next_red()
	await frames(34)
	r.local_yaw=0.
	r.local_axis=Vector2(0,-1)
	for n in 25:
		await physics_frame
		if b.fault(me(),r.time_passed): break
	r.local_axis=Vector2.ZERO
	await frames(44)
	verify(b.fault(me(),r.time_passed) and b.signal_at(r.time_passed)==S.STOP,"still pursued while stationary")
	r.local_axis=Vector2(0,1)
	r.local_fast=true
	for n in 160:
		if not b.fault(me(),r.time_passed): break
		await physics_frame
	r.local_axis=Vector2.ZERO
	r.local_fast=false
	verify(not me().down and me().p.z>=S.WHITE and not b.fault_bits,"runner cleared alarm behind line")
	await frames(22)

func witness():
	for n in 750:
		if b.fault_bits: break
		await physics_frame
	verify(b.fault_bits!=0 and not b.fault(me(),r.time_passed),"peer chase, witness waits")
	for n in 280:
		if not b.fault_bits: break
		await physics_frame
	verify(not b.fault_bits and not me().down,"peer cleared alarm")

func enter():
	g=Floor.instantiate()
	root.add_child(g)
	g.testing=true
	r=g.game
	r.room_port=29876
	r.is_local=true
	g.lan=true
	await frames(4)
	if guest:
		g.joining=true
		g.address="127.0.0.1"
		g.begin(2)
	else:
		for j in g.CHAPTERS.size():
			if g.chapter==6: break
			key(KEY_LEFT)
		verify(g.chapter==6,"00 left to 06")
		if network: g.begin(1)
		else: key(KEY_ENTER)
	var wait=0
	while not r.ready_to_play or (network and r.peers.size()<2) or not r.in_school:
		wait+=1
		if wait>21000:
			reject("entry timeout")
			return
		await physics_frame
	await frames(6)
	b=r.school
	verify(g.in_school and b and b.phase==S.WAIT,"chapter 06 ready")
	verify(g.level.from_fixed and g.level.stage and g.level.Fixed.totals.instances>4600,"fixed 3D campus "+str(g.level.Fixed.totals))
	verify(r.peers.size()==(2 if network else 1),"peer roster "+str(r.peers.size()))
	key(KEY_TAB)
	await frames(3)
	verify(g.note,"tab map opens")
	key(KEY_TAB)
	key(KEY_H)
	await frames(3)
	key(KEY_H)
	verify(not g.note,"map closes")
	if not network:
		key(KEY_M)
		AudioServer.set_bus_mute(0,true)
		verify(AudioServer.is_bus_mute(0),"silent traversal")
	r.use(S.TRACK_A)
	await frames(4)
	verify(b.phase==S.WAIT,"remote switch ignored at spawn")
	if not guest:
		await walk(0.,11.85)
		await use(S.DESK)
	await wait_phase(S.ROLL)
	await photo("broadcast")

func pa():
	await walk(14.93,.10)
	await walk(14.93,-7.45)
	if stopped: return
	await walk(18.,-7.45)
	verify(me().alt>S.UPPER-.05,"205 reached by stairs")
	await use(S.TRACK_A if b.duplicate else S.TRACK_B)
	await frames(7)
	verify(b.phase==S.REPLAY and b.marks==7,"wrong reel leaves all three answers intact")
	await use(S.TRACK_B if b.duplicate else S.TRACK_A)
	await wait_phase(S.LEAVE)
	await walk(21.07,-7.55)
	await walk(21.07,.05)

func finish():
	var side=1. if guest else -1.
	if not network: side=1.
	await stairs(side,false)
	await walk(side*3.072,.17)
	await walk(side*3.072,12.148)
	await walk(side*1.29,15.778)
	verify(b.at_gate(me()),"school gate reached")
	await wait_phase(S.DONE)
	verify(r.outcome==r.WON and b.marks==7,"all players held final bell")
	print("ROUTE exit school_t=",r.time_passed," walked_m=",walked," waypoints=",reached," sanctions=",penalties)
	if not network:
		var previous_stage=g.level.stage
		var previous=b
		if g.CHAPTERS.size()>7:
			if "--school-handoff" in OS.get_cmdline_user_args():
				key(KEY_ENTER)
				await frames(9)
				verify(not g.in_school and r.outcome==r.PLAY and r.late_floor()==4,"school dismissal advances to escape")
			g.stop_audio()
			r.shutdown()
			g.queue_free()
			await frames(6)
			g=Floor.instantiate()
			root.add_child(g)
			g.testing=true
			r=g.game
			await frames(4)
			for j in g.CHAPTERS.size():
				if g.chapter==6: break
				key(KEY_LEFT)
			key(KEY_ENTER)
			await frames(9)
			verify(g.in_school and g.level.from_fixed and me().alt<.07,"new title reloads the fixed school on ground")
		else:
			key(KEY_ENTER)
			await frames(9)
			verify(g.level.stage==previous_stage and me().alt<.07,"static campus reused, floor reset")
		verify(g.in_school and r.outcome==r.PLAY and r.school!=previous and r.school.phase==S.WAIT and r.school.marks==0 and r.school.fault_bits==0 and g.level.roster.active==0,"clean replay, no residual hunt")
		g.cotton=true
		g.apply_settings()
		await frames(3)
		verify(g.level.outfits.size()==3 and g.level.quiet,"cotton appearance mounts")
		g.cotton=false
		g.level.lighting.reduced=true
		g.quality=0
		g.apply_settings()
		await frames(3)
		verify(g.level.quiet and not g.level.env.glow_enabled,"comfort / low settings applied")
	else: await frames(43 if guest else 51)
	g.stop_audio()
	r.shutdown()
	g.queue_free()
	await frames(4)
	stopped=true
	print("SCHOOL ROUTE ",mode," checks=",checks," failures=",fails)
	quit(fails)

func main():
	var args=OS.get_cmdline_user_args()
	network="--school-host" in args or "--school-guest" in args
	guest="--school-guest" in args
	shots="--school-photos" in args
	north="--trace" in args
	mode="guest" if guest else "host" if network else "solo"
	limit=Time.get_ticks_msec()+313000
	await enter()
	if stopped: return
	var side=1. if guest else -1.
	await walk(side*2.99,12.)
	await walk(side*2.99,5.42)
	if network and not guest: await witness()
	else:
		await challenge(false)
		await walk(side*3.02,4.764)
	await walk(side*3.06,.13)
	if not guest: await roll(0,-14.93)
	if guest or not network: await roll(1,14.93)
	for j in 3400:
		if b.marks==3: break
		await physics_frame
	verify(b.marks==3,"lower reports shared")
	if not network: side=1.
	await stairs(side,true)
	if not guest:
		if not network:
			await walk(21.0,.12)
			verify(me().alt>3.2,"upper route")
			verify(b.marks==3,"second-floor penalty preserves records")
		await roll(2,side*3.07)
	await wait_phase(S.REPLAY)
	verify(b.serial(2)==b.serial(b.duplicate),"actual duplicate on board")
	if guest or not network: await pa()
	else: await wait_phase(S.LEAVE)
	await finish()

