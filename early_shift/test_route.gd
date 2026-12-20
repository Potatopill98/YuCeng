extends SceneTree
# Headless regression. Select chapter 05 via the actual title, advance normal
# physics with movement inputs (no position writes), and interact by E.
const S=preload("res://early_shift/service.gd")
const Floor=preload("res://office.tscn")
var g
var r
var b
var checks=0
var fails=0
var straight=false
var carbon=false
var snap=false
var limit=0

func _initialize():
	main.call_deferred()

func _process(_dt):
	if limit>0 and Time.get_ticks_msec()>limit:
		printerr("FAIL watchdog")
		return true
	return false

func verify(ok,msg):
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL ",msg)
	else: print("OK ",msg)

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	g.testing=false
	g._input(event)
	g.testing=true

func frames(n):
	for i in n: await physics_frame

func approach(obj,touch=true):
	var dest=S.POINTS[obj]
	dest.y=0.
	dest.z+=-1.39 if obj==S.EXIT else 1.36
	r.local_yaw=0.
	g.pitch=-.18
	for k in 360:
		var d=dest-r.peers[1].p
		if d.length()<.061: break
		r.local_axis=Vector2(d.x,d.z).normalized()
		await physics_frame
	r.local_axis=Vector2.ZERO
	r.local_yaw=PI if obj==S.EXIT else 0.
	await frames(5)
	verify(dest.distance_to(r.peers[1].p)<.13,"walk "+str(obj)+" -> "+str(r.peers[1].p))
	verify(g.focus_id==obj,"target "+str(obj)+" got "+str(g.focus_id))
	if touch:
		press(KEY_E)
		await frames(2)

func shot(tag):
	if not snap: return
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var path=OS.get_environment("EARLY_QA").path_join(tag+".jpg")
	if not path.replace("\\","/").to_lower().begins_with("e:/godotprojects/yuceng_12_work/qa/shift/"): return
	verify(img.save_jpg(path,.92)==OK,"shot "+tag)

func walk_to(x,z):
	var dest=Vector3(x,0,z)
	r.local_yaw=0.
	for k in 1150:
		var diff=dest-r.peers[1].p
		if diff.length()<.065: break
		r.local_axis=Vector2(diff.x,diff.z).normalized()
		await physics_frame
	r.local_axis=Vector2.ZERO
	await frames(3)
	verify(r.peers[1].p.distance_to(dest)<.12,"walk hall "+str(dest)+" actual "+str(r.peers[1].p))

func go_board(s,reverse):
	var path=[Vector2(s*10,2.26),Vector2(s*10,7.78),Vector2(s*16.98,7.78),Vector2(s*16.98,3.14)]
	if b.zone==2:
		path=[Vector2(s*10,2.26),Vector2(s*9,2.26),Vector2(s*9,13.11),Vector2(0,13.11)]
	if reverse:
		path.reverse()
		path.append(Vector2(4.8,2.11))
	for pt in path: await walk_to(pt.x,pt.y)

func ready_page():
	await approach(S.CHECK)
	verify(b.phase==S.ECHO,"incoming")
	await frames(164)
	verify(b.phase==S.ECHO,"no early stamp")
	await frames(23)
	verify(b.phase==S.READY,"paper opened")
	verify("待核" in g.level.stamped_rows[b.zone].text,"paper never gives away the live line")
	if b.zone==b.wired:
		await approach(S.RING)
		verify(b.ring_at<0,"no bypass")
		var side=1 if b.zone==1 else -1
		await go_board(side,false)
		verify(g.annex.visible and not g.level.stage.visible and not g.level.apparatus.visible,"side room cull; controls remain interactive")
		await shot("exchange_"+str(b.zone))
		for i in 9:
			var obj=6+9*b.zone+i
			var at=g.annex.point(2,obj)
			var d=at-g.cam.position
			r.local_yaw=atan2(-d.x,-d.z)
			g.pitch=asin(d.normalized().y)
			await frames(6)
			if b.wired>b.zone: break
			verify(g.focus_id==obj,"tile "+str(obj)+" got "+str(g.focus_id))
			var presses=(4-((b.turns>>(2*i))&3))%4
			for j in presses:
				if b.wired==b.zone:
					press(KEY_E)
					await frames(3)
		verify(b.wired>b.zone,"lit output")
		await go_board(side,true)
		verify(g.level.stage.visible and g.level.apparatus.visible,"booth restored on foot")

func inspect_logic():
	var rejects=0
	for route in range(1,7):
		var x=S.new()
		x.route=route
		for z in 3:
			x.zone=z
			var expected=S.WEST if ((route>>z)&1)==0 else S.EAST
			if x.correct()!=expected: rejects+=1
			x.ring_at=70.
			for j in x.BEATS[z].size():
				if x.mark(expected,j)!=x.mark(0,j): rejects+=1
				if not is_equal_approx(x.mark(x.WEST+x.EAST-expected,j)-x.mark(0,j),0. if j<z else 3.): rejects+=1
			var direct_at=0.
			for i in 150:
				if x.safe(x.ring_at+i*.1):
					direct_at=i*.1
					break
			if direct_at==0.: rejects+=1
			if z>0 and x.uninterrupted(74.,0.): rejects+=1
			if z==2 and not x.uninterrupted(73.1,0.): rejects+=1 # fast, via second canopy
			if z==2 and not x.exposed(70.,91.,0.,true): rejects+=1
			if x.exposed(70.+direct_at,70.+direct_at+x.travel(),0.,true): rejects+=1
			if (x.echo_line()==x.line(expected))!=(z==1): rejects+=1
			for state in [S.CHECKIN,S.ECHO,S.READY,S.CROSS,S.HOLD,S.MASKED,S.LOST_SIGNAL]:
				x.phase=state
				var arr=x.pack()
				var remote=S.new()
				remote.unpack(arr)
				if not S.valid(arr) or remote.pack()!=arr: rejects+=1
				for i in arr.size():
					var poisoned=arr.duplicate()
					poisoned[i]=NAN
					if S.valid(poisoned): rejects+=1
		for state in [S.EVAC,S.WAITING,S.SIGNED]:
			x.zone=3
			x.phase=state
			if not S.valid(x.pack()): rejects+=1
	verify(rejects==0,"all six stamp sequences, 144 valid packs and 1386 NaNs")
	verify(not S.valid([]) and not S.valid([99,0.,1,0.,0.,0.,0,-1]) and not S.valid([S.CROSS,3,1,0.,0.,0.,0,-1]) and not S.valid([S.EVAC,2,1,0.,0.,0.,0,-1]),"malformed snapshots refused")

func live_number():
	# Resolve only from the visible tap data, not the stored route.
	for line in [b.WEST,b.EAST]:
		var aligned=true
		for k in b.BEATS[b.zone].size():
			if b.mark(line,k)!=b.mark(0,k): aligned=false
		if aligned: return line
	return -1

func wait_until(at):
	for i in 1890:
		if r.time_passed>=at or r.outcome!=r.PLAY: return
		await physics_frame
	verify(false,"wait timed out")

func wait_phase(wanted):
	var cap=r.time_passed+20.
	for i in 1210:
		if b.phase==wanted or r.time_passed>=cap: break
		await physics_frame
	verify(b.phase==wanted,"phase "+str(wanted)+" got "+str(b.phase)+" t="+str(r.time_passed))

func playback(z):
	await approach(S.RING)
	verify(b.ring_at>=0. and b.phase==S.READY,"trial recording")
	if b.ring_at<0.: return
	var start=b.ring_at
	var input=live_number()
	await approach(input,false)
	if straight:
		for i in 900:
			if b.safe(r.time_passed): break
			await physics_frame
		verify(b.safe(r.time_passed),"uninterrupted window "+str(z))
	else:
		await wait_until(start+(4.95 if z==0 else 3.10))
	verify(b.proof(r.time_passed),"field witness returned")
	await shot("tape"+str(z))
	press(KEY_E)
	await frames(3)
	verify(b.phase==S.CROSS,"telephone dispatch")
	if b.phase!=S.CROSS: return
	if straight or z==0: return
	if z==1:
		await wait_phase(S.LOST_SIGNAL)
		verify(b.zone==1 and b.wired==2 and b.walked==0.,"exposure only resets current call")
		await wait_phase(S.READY)
		await approach(S.RING)
		start=b.ring_at
		await approach(input,false)
		await wait_until(start+3.15)
		press(KEY_E)
		await frames(3)
		verify(b.phase==S.CROSS,"_retry after scan")
	for k in S.COVERS[z].size():
		var window=S.SCANS[z][k]
		var stop=[[],[.48],[.274,.652]][z][k]
		for i in 800:
			if b.phase!=S.CROSS or b.progress(r.time_passed)>=stop: break
			await physics_frame
		press(KEY_E)
		await frames(3)
		var locked=b.progress(r.time_passed)
		verify(b.phase==S.HOLD and b.cover_at(locked)==k,"hold in canopy "+str(k+1)+" p="+str(locked))
		if b.phase!=S.HOLD: return
		await wait_until(start+window.x+.34)
		verify(b.scan_eta(r.time_passed)==0. and b.patrol(r.time_passed)==2,"lamp moving")
		press(KEY_E)
		await frames(3)
		verify(b.phase==S.HOLD and is_equal_approx(locked,b.progress(r.time_passed)),"rejected while swept; same progress")
		await shot("cover_"+str(z)+"_"+str(k))
		await wait_until(start+window.y+.16)
		if z==2 and k==1:
			await wait_until(start+S.CLEAR_FOR[z]+.52)
			verify(b.phase==S.HOLD and is_equal_approx(locked,b.progress(r.time_passed)),"holds indefinitely when empty dial expires")
			press(KEY_E)
			await frames(3)
			verify(b.phase==S.HOLD,"expired lure denied")
			await approach(S.RING)
			verify(b.ring_at>start and b.phase==S.HOLD,"a teammate or solo operator can re-ring")
			await approach(input,false)
			await wait_until(b.ring_at+2.85)
		press(KEY_E)
		await frames(2)
		verify(b.phase==S.CROSS and b.progress(r.time_passed)>=locked,"resume, no rewind")

func main():
	limit=Time.get_ticks_msec()+170000
	snap="--early-photos" in OS.get_cmdline_user_args()
	straight="--shift-straight" in OS.get_cmdline_user_args()
	carbon="--shift-carbon" in OS.get_cmdline_user_args()
	inspect_logic()
	g=Floor.instantiate()
	root.add_child(g)
	g.testing=true
	r=g.game
	await frames(3)
	for k in 5: press(KEY_RIGHT)
	verify(g.chapter==5,"menu 00 right x5 -> 05")
	press(KEY_ENTER)
	await frames(9)
	b=r.shift
	verify(g.in_early and r.early and b!=null and b.phase==S.CHECKIN,"entry")
	if not b:
		quit(1)
		return
	if carbon: r.carbon=31 # fixture only: route itself uses movement and actual E
	verify(g.level.from_fixed,"static asset loaded")
	var count=g.level.find_children("*","MultiMeshInstance3D",true,false).size()
	verify(count>10,"static repeated meshes batched: "+str(count))
	verify(g.level.canopies.get_child_count()==2 and g.level.canopies.get_child(0).mesh.get_surface_count()==2,"fixed canopies")
	verify(not g.annex.visible and g.level.stage.visible,"front view hides annex")
	await shot("start")
	press(KEY_TAB)
	await frames(4)
	verify(g.note,"map")
	await shot("plan")
	press(KEY_TAB)
	r.use(S.EXIT)
	await frames(2)
	verify(r.outcome==r.PLAY,"exit locked")
	for zone in 3:
		await ready_page()
		if zone==0 and not straight:
			await approach(S.WEST)
			verify(b.phase==S.READY and b.mistakes==0,"no answer before trial pulse")
			await approach(S.RING)
			await wait_until(b.ring_at+4.62)
			var fake=S.WEST+S.EAST-live_number()
			await approach(fake)
			verify(b.phase==S.MASKED and r.peers.size()==1,"replay only replaces monitor")
			await frames(60)
			await approach(S.CHECK,false)
			await shot("intrusion")
			press(KEY_E)
			await frames(3)
			verify(b.phase==S.READY and b.taken==-1,"reset monitor")
		await playback(zone)
		await wait_phase(S.CHECKIN if zone<2 else S.EVAC)
		verify(b.zone==zone+1,"completed sector "+str(zone))
		if b.zone!=zone+1:
			break
	await wait_phase(S.WAITING)
	if b.phase==S.WAITING:
		await approach(S.EXIT)
		verify(r.outcome==r.WON and b.phase==S.SIGNED,"final signature")
		await frames(74)
		verify(g.level.printed and g.level.final_clock.text=="23:58","time advances")
		await shot("clock")
		await frames(122)
		verify(g.level.paper_landed and g.level.second_run,"paper lands; school form feeds")
		verify(g.level.full_form==carbon and (("撤" in g.level.receipt_count.text) if carbon else ("00" in g.level.receipt_count.text)),"carbon receipt "+str(carbon))
		await shot("receipt")
		await frames(51)
		verify(g.level.end_time>=3.8 and g.level.register.visible,"new register")
		verify(g.level.find_children("*","MultiMeshInstance3D",true,false).size()==count,"no stage recreation")
		await shot("transfer")
		if "--shift-next" in OS.get_cmdline_user_args():
			press(KEY_ENTER)
			await frames(10)
			verify(g.in_school and r.in_school and r.outcome==r.PLAY,"new transfer")
	g.stop_audio()
	r.shutdown()
	g.queue_free()
	await frames(4)
	print("EARLY SHIFT ROUTE: ",checks," checks; ",fails," failures")
	quit(fails)
