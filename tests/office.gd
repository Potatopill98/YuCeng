extends Node

const L = preload("res://office/level.gd")
const R = preload("res://office/round.gd")
const STOPS = [Vector3(-16,0,0),Vector3(16,0,0),Vector3(0,0,-13)]
var g
var r
var errors = 0
var started = 0

func check(ok,detail):
	if not ok: errors+=1
	print("OK " if ok else "FAIL ",detail)

func run(root):
	g = root
	r = g.game
	started = Time.get_ticks_msec()
	if "--escape-package" in g.args: await release_escape()
	elif "--office-view" in g.args: await survey()
	elif "--net-test" in g.args: await network()
	else: await solo()
	print("OFFICE TESTS FAILED ",errors)
	r.shutdown()
	g.stop_audio()
	await get_tree().create_timer(.28).timeout
	get_tree().quit(errors)

func release_escape():
	var picker=preload("res://office/chapter_picker.gd")
	check(g.CHAPTERS.size()==9,"nine playable campaign chapters")
	if g.CHAPTERS.size()!=9:return
	check(g.CHAPTERS[8]=="09   换气层","ninth title")
	check(ResourceLoader.exists("res://runout/transfer.res"),"pack includes runout static geometry")
	check(ResourceLoader.exists(picker.standalone_scene(8),"PackedScene") and picker.floodworks_dev_available(8),"pack includes chapter nine solo and room")
	press(KEY_L)
	press(KEY_HOME)
	for i in 8:press(KEY_DOWN)
	press(KEY_ENTER)
	check(g.chapter==8,"chapter nine selected")
	press(KEY_LEFT)
	check(g.chapter==7,"chapter eight immediately precedes airwell")
	if g.chapter!=7:return
	press(KEY_ENTER)
	await get_tree().create_timer(.24).timeout
	check(r.late_floor()==4 and g.in_runout and not g.in_school,"pack instantiates runout")
	check(r.bodies.has(r.me),"pack spawned local runner")
	check(is_equal_approx(g.level.track.total,760.) and g.level.track.spurs.size()==9 and g.level.machinery!=null,"pack instantiates full chase and machinery")
	check(ResourceLoader.exists("res://school/roll_doll.res"),"pack includes school mannequin")
	check(ResourceLoader.exists("res://school/art/fixtures.res"),"pack includes school art")
	check(ResourceLoader.exists("res://lore/three_stitches.res"),"pack includes cloth clue")

func _process(_dt):
	if started and Time.get_ticks_msec()-started>(300000 if "--seven" in g.args else 225000 if "--six" in g.args else 175000 if "--bath-test" in g.args else 78000):
		print("FAIL timeout")
		get_tree().quit(1)

func frame():
	await get_tree().physics_frame

func place(id,point,yaw):
	r.bodies[id].position=point
	r.peers[id].p=point
	if id==r.me: r.local_yaw=yaw
	await frame()
	await frame()

func shot(key):
	await get_tree().create_timer(.55).timeout
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	var dest = ProjectSettings.globalize_path("res://../ExtraFloor_Dev/Office_0.5/shots/")
	if OS.has_feature("template"):
		dest = OS.get_executable_path().get_base_dir().path_join("../shots/")
	DirAccess.make_dir_recursive_absolute(dest)
	check(img.save_jpg(dest+key+".jpg",.96)==OK,"capture "+key)

# Targeting uses the last rendered camera. Physics can tick twice before the
# new camera angle is drawn after a teleport, especially on the first run.
func aim_at(point,yaw,object):
	await place(1,point,yaw)
	await RenderingServer.frame_post_draw
	await frame()
	await frame()
	check(g.focus_id==object,"camera acquired target "+str(object))
	press(KEY_E)

func survey():
	await shot("menu")
	press(KEY_V)
	await shot("worker")
	g.fitting.angle=2.63
	await shot("pack")
	g.fitting.angle=.32
	g.fitting.zoom=1.
	press(KEY_F)
	await shot("mask")
	g.fitting.zoom=0.
	press(KEY_SPACE)
	press(KEY_SPACE)
	g.fitting.angle=-.91
	await shot("run")
	press(KEY_ESCAPE)
	g.settings_open=true
	await shot("settings")
	g.settings_open=false
	g.joining=true
	await shot("join")
	g.joining=false
	g.begin(0)
	await shot("entry")
	press(KEY_F)
	await shot("glove")
	g.pitch=-1.46
	await shot("boots")
	g.pitch=-.033
	press(KEY_F)
	if "--quick" in g.args: return
	await aim_at(Vector3(0,0,9.75),0,R.DESK)
	await frame()
	await frame()
	check(r.reported,"desk report in survey")
	g.note=true
	await shot("map")
	g.note=false
	await aim_at(STOPS[0],PI*.5,0)
	check(g.panel==0,"survey opened A switch")
	await shot("switch")
	g.panel=-1
	r.use(0,r.code)
	await frame()
	await frame()
	check(r.noise_count==1,"keeper triggered")
	g.ttl=0
	await place(1,Vector3(-9,0,0),-PI*.5)
	g.game.local_lit=true
	r.keeper_pos=Vector3(-4.55,0,0)
	r.keeper_heading=-PI*.5
	r.wait_left=12.
	r.path.clear()
	r.alarm_until=-1.
	await get_tree().create_timer(1.95).timeout
	await shot("keeper")
	r.local_lit=false
	await shot("night")
	r.alarm_until=r.time_passed+2.6
	await shot("red")
	r.local_lit=true
	await shot("chase")
	await place(1,Vector3(-7.36,0,0),-PI*.5)
	await shot("detail")
	r.alarm_until=-1.
	await get_tree().create_timer(1.75).timeout
	g.game.local_lit=false
	await place(1,Vector3(-2,0,-1),-.7)
	await shot("crossing")
	for i in [1,2]:
		await place(1,STOPS[i],0.)
		r.use(i,r.code)
		await frame()
		await frame()
	await place(1,Vector3(1.52,0,9.58),PI-.28)
	g.ttl=0
	await shot("lift")
	g.paused=true
	await shot("pause")
	g.paused=false
	await place(1,Vector3(0,0,13.5),PI)
	r.use(R.LIFT)
	await frame()
	await frame()
	check(r.outcome==R.WON,"survey arrived at lift")
	await shot("won")

func walk(dest):
	var points = g.level.route(r.peers[1].p,dest)
	check(points.size()>0,"reachable "+str(dest))
	r.local_yaw=0.
	for pt in points:
		var goal = Vector3(pt.x,0,pt.y)
		var attempts = 0
		while goal.distance_to(r.peers[1].p)>.071:
			var d = goal-r.peers[1].p
			r.local_axis = Vector2(d.x,d.z).normalized()
			await frame()
			attempts+=1
			if attempts>50 or r.outcome==R.LOST:
				check(false,"blocked "+str(r.peers[1].p)+" toward "+str(goal))
				r.local_axis=Vector2.ZERO
				return
	r.local_axis = Vector2.ZERO
	await frame()
	check(r.peers[1].p.distance_to(dest)<.34,"walk "+str(dest))

func press(key):
	var ev = InputEventKey.new()
	ev.keycode = key
	ev.pressed = true
	g.testing = false
	g._input(ev)
	g.testing = true

func solo():
	press(KEY_V)
	await frame()
	check(g.fitting.visible and g.fitting.actor.rig.get_bone_count()==17,"worker rig")
	press(KEY_F)
	press(KEY_SPACE)
	await get_tree().process_frame
	await get_tree().process_frame
	check(g.fitting.actor.beam_light.visible and g.fitting.motion==1,"demo light and movement")
	press(KEY_ESCAPE)
	check(not g.fitting.visible and g.level.props.desktop.visible,"back to title")
	press(KEY_UP)
	press(KEY_UP)
	press(KEY_ENTER)
	check(g.settings_open,"settings via menu")
	press(KEY_DOWN)
	press(KEY_RIGHT)
	check(g.level.lighting.reduced,"soft alarm option")
	press(KEY_LEFT)
	press(KEY_ESCAPE)
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(g.joining,"join form opens")
	press(KEY_ESCAPE)
	press(KEY_UP)
	press(KEY_UP)
	press(KEY_ENTER)
	check(g.mode==0,"menu to solo")
	press(KEY_ESCAPE)
	var start = r.time_passed
	await frame()
	await frame()
	check(g.paused and r.time_passed==start,"pause freezes solo")
	press(KEY_ESCAPE)
	press(KEY_F)
	press(KEY_TAB)
	check(g.note and r.local_lit,"torch and map")
	await frame()
	check(g.kit.hand and not g.kit.hand.visible,"hide hand under map")
	press(KEY_TAB)
	await frame()
	r.use(R.DESK)
	await frame()
	await frame()
	check(not r.reported,"reject distant desk")
	await walk(Vector3(0,0,9.5))
	press(KEY_E)
	await frame()
	await frame()
	check(r.reported,"desk broadcast")
	await walk(STOPS[0])
	r.local_yaw=PI/2.
	await frame()
	await frame()
	await frame()
	press(KEY_E)
	check(g.panel==0,"face the switch")
	press(KEY_1 if r.code==1 else KEY_2)
	await frame()
	await frame()
	check(r.noise_count==1 and r.chosen.is_empty(),"wrong lever wakes keeper")
	var seen_alarm=false
	var saw_night=false
	for i in 700:
		if r.outcome==R.LOST: break
		if r.alarm_on() and g.level.lighting.alarm>.89: seen_alarm=true
		if not r.alarm_on() and g.level.lighting.night>.9: saw_night=true
		await frame()
	check(saw_night and seen_alarm,"lights dim before alarm")
	check(r.outcome==R.LOST,"capture and wipe")
	press(KEY_ENTER)
	await frame()
	check(r.outcome==R.PLAY and not r.reported and r.noise_count==0 and r.alarm_until<0.,"reset round")
	await walk(Vector3(0,0,9.5))
	r.use(R.DESK)
	await frame()
	for i in 3:
		if i==1:
			await walk(Vector3(-15,0,4.5))
			await walk(Vector3(-10,0,6))
			await walk(Vector3(-3,0,6))
		if i==2:
			await walk(Vector3(11,0,-3.5))
			await walk(Vector3(5.5,0,-8.5))
		await walk(STOPS[i])
		r.local_yaw = [PI/2.,-PI/2.,0.][i]
		await frame()
		g._process(.016)
		await frame()
		await frame()
		press(KEY_E)
		check(g.panel==i,"switch opened "+str(i))
		press(KEY_1 if r.code==0 else KEY_2)
		await frame()
		await frame()
		check(r.chosen.size()==i+1,"correct lamp "+str(i))
		if r.outcome!=R.PLAY: return
	await walk(Vector3(-6.5,0,-12))
	await walk(Vector3(-6.5,0,-8.5))
	await walk(Vector3(0,0,4.5))
	await walk(Vector3(0,0,13.5))
	r.local_yaw=PI
	g._process(.016)
	await frame()
	await frame()
	press(KEY_E)
	await frame()
	await frame()
	check(r.outcome==R.WON,"ride lift")
	check(not g.kit.hand.visible and not g.kit.legs.visible,"clear kit for ending")
	press(KEY_N)
	await frame()
	check(r.outcome==R.WON and is_instance_valid(g),"no station transition")
	press(KEY_ENTER)
	await frame()
	await frame()
	check(r.garage and g.in_garage and r.outcome==R.PLAY and r.peers[1].p.z>23.,"continue to B1")

func network():
	r.room_port=32812 if "--seven" in g.args else 32811 if "--six" in g.args else 32719 if "--exercise" in g.args else 29451
	r.is_local=true
	var internet="--wan" in g.args
	g.lan=not internet
	var host = "--host" in g.args
	var total = 4 if "--four" in g.args else 2
	if not host:
		g.joining=true
		g.address=FileAccess.get_file_as_string("user://lc-qa-room.txt").strip_edges() if internet else "127.0.0.1"
	g.begin(1 if host else 2)
	if internet:
		r.internet.force_relay="--relay" in g.args
		while not r.ready_to_play: await frame()
		if host:
			var file=FileAccess.open("user://lc-qa-room.txt",FileAccess.WRITE)
			file.store_string(r.internet.room)
			file.close()
			print("ROOM READY")
		else: print("WAN path ",r.internet.path)

	while not r.ready_to_play or r.peers.size()<total: await frame()
	check(r.peers.size()==total,"room size "+str(total))
	if internet and not host:
		if "--relay" in g.args: check(r.internet.path=="中继","forced relay")
		print("WAN room joined")
	await frame()
	await frame()
	for model in g.avatars.values():
		check(model.find_children("*","StaticBody3D",true,false).is_empty(),"avatar cannot push players")
	var mate = 0
	for id in r.peers:
		if r.peers[id].slot==1: mate=id
	if "--exercise" in g.args:
		if r.me==mate:
			r.local_sneak=true
			await get_tree().create_timer(.72).timeout
			r.local_sneak=false
			await get_tree().create_timer(.32).timeout
			press(KEY_SPACE)
			await get_tree().create_timer(.98).timeout
		elif host:
			var low=false
			var high=false
			while not r.reported and r.peers.has(mate):
				var a=r.peers[mate]
				low=low or a.crouch>.9
				high=high or (a.air and a.alt>.45)
				if low and high and not a.air: break
				await frame()
			check(low and high and not r.peers[mate].air,"remote crouch, jump and landing")
	if not host:
		if r.me==mate:
			g.pitch=.29
			r.local_axis=Vector2(0,-1)
			r.local_lit=true
			while r.peers[mate].p.z>(10.63 if internet else 9.69): await frame()
			r.local_axis=Vector2.ZERO
			# A low-latency guest stops short of the desk. Let any queued
			# movement settle, then walk the remaining distance if needed.
			if internet and not r.near(mate,R.DESK):
				await get_tree().create_timer(.60).timeout
				if not r.near(mate,R.DESK) and r.peers[mate].p.z>9.69:
					r.local_axis=Vector2(0,-1)
					while not r.near(mate,R.DESK) and r.peers[mate].p.z>9.69:await frame()
					r.local_axis=Vector2.ZERO
			while not r.near(mate,R.DESK): await frame()
			r.use(R.DESK)
		var last = 0
		var saw_down = false
		var saw_alarm = false
		while r.outcome==R.PLAY:
			if r.peers[mate].down: saw_down=true
			if r.alarm_on(): saw_alarm=true
			if r.active() and r.chosen.size()>last and r.chosen.size()<3 and r.near(mate,R.DESK) and r.me==mate:
				last = r.chosen.size()
				r.use(R.DESK)
			await frame()
		if internet: print("WAN measured latency ",roundi(r.internet.rtt_ms)," ms")
		check(saw_down,"client saw down")
		check(saw_alarm,"client saw alarm")
		check(r.outcome==R.WON and r.chosen.size()==3,"client left office")
		while r.outcome!=R.PLAY: await frame()
		check(r.chosen.is_empty(),"client reset")
		check(r.garage and g.in_garage,"client changed floor")
		while not r.near(mate,0): await frame()
		if r.me==mate: r.use(0)
		while r.traffic.phase!=R.Traffic.TOLL: await frame()
		check(g.level.phase==1,"client pump")
		if r.me==mate:
			while r.traffic.phase==R.Traffic.TOLL: await frame()
			r.local_lit=true
			r.local_yaw=1.28
			g.pitch=0.
		while r.outcome==R.PLAY: await frame()
		check(r.outcome==R.WON and r.traffic.phase==R.Traffic.CLEAR,"team receipt")
		while not r.bath: await frame()
		check(g.in_bath and not r.garage,"client at bath")
		if r.me==mate:
			r.local_yaw=0.
			g.pitch=0.
			r.local_wipe=true
		while not r.ritual.revealed: await frame()
		r.local_wipe=false
		check(r.ritual.wiping==r.peers[mate].slot,"client sees wipe")
		while r.outcome!=R.WON: await frame()
		check(r.ritual.stage==4,"team has ticket")
		while not r.rail: await frame()
		check(g.in_rail and not r.bath,"team entered station")
		var b=r.service
		while b.phase!=b.REFUND: await frame()
		if r.me==mate:
			r.local_lit=false
			r.local_sneak=true
			while not r.near(mate,b.WEST+b.later) or r.peers[mate].marked: await frame()
			r.use(b.WEST+b.later)
			await frame()
			r.local_sneak=false
		while b.phase!=b.RUN: await frame()
		check(b.accepted and b.target==r.peers[mate].slot,"client sees pursuit")
		while r.outcome!=R.WON: await frame()
		check(b.phase==b.BOARD,"team caught train")
		if "--six" in g.args or "--seven" in g.args: await last_two_floors(false,total,mate,internet)
		await get_tree().create_timer(.25).timeout
	else:
		while not r.reported: await frame()
		check(absf(r.peers[mate].pitch-.29)<.001 and g.avatars[mate].rig.get_bone_count()==17,"remote pose and pitch")
		check(r.peers[mate].lit and r.near(mate,R.DESK),"remote input + lamp report")
		await place(1,Vector3(0,0,10.5),PI*.5)
		r.peers[mate].grace=0.
		r.noise_count=1
		r.awake_at=r.time_passed-.98
		r.alarm_until=r.time_passed+1.5
		r.keeper_pos=r.peers[mate].p
		r.wait_left=2.
		r.sync_progress()
		await get_tree().create_timer(.82 if internet else .32).timeout
		check(r.peers[mate].down,"host capture")
		r.keeper_pos=R.PATROL[0]
		check(not r.rescue_ready(mate),"cannot skip the grab animation")
		while r.peers[mate].down and not r.rescue_ready(mate):await frame()
		var facing:Vector3=r.peers[mate].p-r.peers[1].p
		r.local_yaw=atan2(-facing.x,-facing.z)
		await frame()
		r.use(R.HELP,mate)
		await frame()
		await frame()
		check(not r.peers[mate].down,"host revive")
		for i in 3:
			while not r.reported and r.outcome==R.PLAY: await frame()
			await place(1,STOPS[i],0)
			r.use(i,r.code)
			await frame()
			await frame()
			check(r.chosen.size()==i+1,"team lamp "+str(i))
		r.local_lit=true
		await place(1,STOPS[0],PI*.5)
		r.use(6)
		await frame()
		await frame()
		check(r.carbon==1,"copied archive")
		r.local_lit=false
		await place(1,Vector3(0,0,13.5),PI)
		r.use(R.LIFT)
		await frame()
		await frame()
		check(r.outcome==R.PLAY,"wait for everyone")
		for id in r.peers:
			if id!=1: await place(id,Vector3(.33*r.peers[id].slot,0,13.65),0)
		r.use(R.LIFT)
		await get_tree().create_timer(1.25 if internet else .36).timeout
		check(r.outcome==R.WON,"team left office")
		r.restart()
		while r.time_passed<R.Traffic.OPEN_AT+.25: await frame()
		check(r.garage and g.in_garage,"host changed floor")
		for i in 3:
			var pos=g.Garage.FILES[i][0]
			await place(1,Vector3(pos.x,0,pos.z+1.25),0)
			r.use(6+i)
			await frame()
			await frame()
		check(r.copies()==2,"garage carbon pages")
		await place(1,Vector3(0,0,23.1),0.)
		await place(mate,Vector3(20,0,8.5),0)
		while r.traffic.phase!=R.Traffic.TOLL: await frame()
		check(true,"remote activated pump")
		await place(1,Vector3(-11,0,-18),0)
		await place(mate,Vector3(-11.4,0,-17.9),0)
		r.use(R.DESK)
		await frame()
		await frame()
		check(r.awake_at>=0,"booth pursuit started")
		# First eligible contact is 0.38 s after spawn, then continuous light.
		for i in 60:await frame()
		check(r.awake_at>=0 and r.alarm_until>=0,"short illumination cannot end pursuit")
		var deadline=r.time_passed+r.traffic.pursuit.HOLD+1.
		while r.awake_at>=0 and r.time_passed<deadline:await frame()
		check(r.awake_at<0 and r.peers[mate].lit and not r.peers[1].down and not r.peers[mate].down,"teammate repelled pursuer at booth")
		while r.traffic.phase!=R.Traffic.CLEAR: await frame()
		await place(1,Vector3(11,0,-26.5),0)
		r.use(R.LIFT)
		await frame()
		await frame()
		check(r.outcome==R.PLAY,"garage waits for team")
		for id in r.peers:
			if id!=1: await place(id,Vector3(11+.42*r.peers[id].slot,0,-26.5),0)
		r.use(R.LIFT)
		await frame()
		await frame()
		check(r.outcome==R.WON,"all staff departed")
		await get_tree().create_timer(1.25 if internet else .41).timeout
		r.restart()
		var b=r.ritual
		await place(mate,Vector3(0,0,-8.6),0.)
		while not b.revealed or b.wiping!=-1: await frame()
		check(b.pressure>b.READ and b.pressure<b.LIMIT,"remote player stopped safely")
		await place(1,Vector3(2.28,0,-8.6),0.)
		r.use(b.ROPE)
		for i in 57: await frame()
		check(b.revealed and b.pressure==0.,"teammate steam")
		for i in 3:
			if i:
				await place(1,Vector3(b.MIRRORS[i].x,0,-8.6),0.)
				r.local_wipe=true
				while not b.revealed: await frame()
				r.local_wipe=false
			await place(1,Vector3((b.answer-1)*4.6,0,2.),PI)
			r.use(b.STALL,b.answer)
			for j in 56: await frame()
			check(b.stage==i+1,"team door "+str(i))
		for j in 3:
			var i=b.stamp(2-j)
			await place(1,Vector3(b.MIRRORS[i].x+2.28,0,-8.6),0.)
			r.use(b.ROPE,i)
			await frame()
			await frame()
		check(b.released==3,"reverse drain")
		r.local_lit=true
		await place(1,Vector3(-4,0,11.43),0.)
		r.use(b.CABINET)
		await frame()
		await place(1,Vector3(0,0,13.7),PI)
		r.use(b.GATE)
		await frame()
		await frame()
		check(r.outcome==R.PLAY,"bath waits for staff")
		for id in r.peers:
			if id!=1: await place(id,Vector3(.42*r.peers[id].slot,0,13.65),0)
		r.use(b.GATE)
		await frame()
		await frame()
		check(r.outcome==R.WON,"team left bath")
		await get_tree().create_timer(1.26 if internet else .41).timeout
		r.restart()
		var s=r.service
		await place(1,Vector3(0,0,11.86),0.)
		r.use(s.GATE)
		await frame()
		await substation_test(s)
		await place(1,Vector3(0,0,-1.85),0.)
		r.use(s.DESK)
		for i in 154: await frame()
		r.use(s.DESK)
		await frame()
		await place(mate,Vector3(-13 if s.later==0 else 13,0,-1.85),0.)
		while s.phase!=s.RUN: await frame()
		check(s.accepted and s.target==r.peers[mate].slot,"remote refund")
		await get_tree().create_timer(1.28 if internet else .65).timeout
		await place(1,Vector3(0,0,8.66),PI)
		r.use(s.GATE)
		for i in 375: await frame()
		check(s.phase==s.BOARD,"remote rescue")
		await place(1,Vector3(0,0,-15.45),0.)
		r.use(s.TRAIN)
		await frame()
		await frame()
		check(r.outcome==R.PLAY,"train waits for all")
		for id in r.peers:
			if id!=1: await place(id,Vector3(.36*r.peers[id].slot,0,-15.57),0.)
		r.use(s.TRAIN)
		await frame()
		await frame()
		check(r.outcome==R.WON,"team boarded")
		if "--six" in g.args or "--seven" in g.args:
			await get_tree().create_timer(3.).timeout
			r.restart()
			await last_two_floors(true,total,mate,internet)
		await get_tree().create_timer(3.8 if internet else .72).timeout
		check(r.peers.size()==1,"clean disconnection")

# Deliberately staged legacy all-floor fixture. The host's curtain gate still
# sees each individual body's contiguous front-to-rear motion; no permission
# fields are written by this script. The dedicated ENet replay moves normally.
func curtain_network_fixture(yard):
	while yard.phase==yard.READY:
		var take=yard.frames
		for i in 124:
			if yard.frames!=take:break
			var goal=yard.pose(r.time_passed)
			r.local_sneak=goal.y>.5
			await place(1,Vector3(goal.x,0,goal.z),0.)
		check(yard.frames>take,"host silhouette developed")
		if yard.frames==take:return
	r.local_sneak=false
	var center=yard.sheet_point(yard.target)
	check(yard.marked==yard.target and yard.phase==yard.CROSS,"reel opened courtyard exit")
	var verified=false
	for i in 24:
		var z=lerpf(center.z+1.38,-9.56,float(i+1)/24.)
		for id in r.peers:
			var p=Vector3(center.x+.23*r.peers[id].slot,0,z)
			r.bodies[id].position=p
			r.peers[id].p=p
		await frame()
		# Opening the door immediately consumes the per-player proof.
		# Capture the predicate before the guest's request clears it.
		if yard.arrived(r):
			verified=true
			break
	check(verified,"all staged test bodies have real host crossing proof before courtyard door")
	for i in 4: await frame()
	r.local_lit=false

# Stage positions on the host only. All switch/phone requests still cross
# the room transport and the real elevator commits its two relocations.
func phone_round(host,mate,p):
	if host:
		await place(mate,p.FRONT_LANDING,PI)
		while p.phase!=p.CALL:await frame()
		check(p.occupant==r.peers[mate].slot,"remote boarded and switched off")
		await place(1,Vector3(1.29,0,1.83),0.)
		r.use(p.SAY_GO)
		await place(mate,p.FIELD_WAIT,PI)
		while p.phase!=p.WARNING:await frame()
		await place(1,Vector3(-1.29,0,1.83),0.)
		r.use(p.SAY_STOP)
		while p.phase!=p.CLEAR:await frame()
		await place(1,Vector3(1.29,0,1.83),0.)
		r.use(p.SAY_GO)
		await place(mate,p.MARK_FEET,PI)
		while p.phase!=p.BROKEN:await frame()
		check(p.completed==1,"remote confirmed line")
		await place(1,Vector3(4.52,0,1.86),0.)
		r.use(p.PLUG)
		await frame()
		await frame()
		check(p.phase==p.REPAIRED,"host reconnected the field phone")
		await place(1,Vector3(1.29,0,1.83),0.)
		r.use(p.SAY_GO)
		await place(mate,p.FIELD_START,PI)
		while p.phase!=p.RETURN_READY:await frame()
		r.use(p.SAY_GO)
		while p.phase!=p.SIGNING:await frame()
		await place(1,Vector3(-.41,0,4.86),PI)
		for id in r.peers:
			if id!=1 and id!=mate:await place(id,Vector3(r.peers[id].slot,0,4.76),PI)
		r.use(p.SIGN)
	elif r.me==mate:
		while not r.near(mate,p.BOARD_LIFT):await frame()
		r.use(p.BOARD_LIFT)
		while p.phase!=p.SWITCH:await frame()
		check(p.occupant==r.peers[mate].slot,"remote elevator seat")
		r.local_axis=Vector2(-.9,.44)
		while not r.near(mate,p.LIGHT_SWITCH):await frame()
		r.local_axis=Vector2.ZERO
		r.use(p.LIGHT_SWITCH)
		while p.phase!=p.PASS or not r.near(mate,p.CHECKPOINT):await frame()
		r.use(p.CHECKPOINT)
	while r.outcome!=R.WON:await frame()
	check(p.phase==p.SIGNED and p.repaired,"telephone receipt replicated")
	if host:await get_tree().create_timer(.65).timeout

func last_two_floors(host,total,mate,internet):
	while not g.in_yard or not r.courtyard or r.outcome!=R.PLAY: await frame()
	check(r.peers.size()==total,"same room after train")
	if internet and "--cut-invite" in g.args:
		for ch in r.internet.sockets: ch.tcp.disconnect_from_host()
		await frame()
		await frame()
		check(r.internet.room=="" and r.internet.problem=="" and r.peers.size()==total,"invite service lost, gameplay retained")
	var yard=r.yard
	if host:
		for lap in 2:
			await curtain_network_fixture(yard)
			if lap==0:
				while not yard.rear: await frame()
				await basement_test(yard)
			while (yard.phase!=yard.EXIT if lap==1 else yard.round_idx<=lap): await frame()
			check(yard.round_idx==1,"guest solved courtyard curtain "+str(lap+1))
		for i in 48: await frame()
		check(r.outcome==R.PLAY,"courtyard requires both")
		r.use(yard.target)
		while r.outcome!=R.WON: await frame()
		await get_tree().create_timer(1.25 if internet else .40).timeout
		r.restart()
	elif r.me==mate:
		for lap in 2:
			# Existing long integration harness uses staged body positions.
			# Separate Chapter 5 ENet playtest uses original steering end-to-end.
			while yard.round_idx<lap or yard.phase!=yard.CROSS or not r.near(r.me,yard.target) or not r.peers.values().all(func(p):return yard.gate_zone(p.p,yard.target) and bool(yard.loop_slot&(1<<p.slot))):
				await frame()
			r.use(yard.target)
			while (yard.phase!=yard.EXIT if lap==1 else yard.round_idx<=lap): await frame()
			check(yard.round_idx==1,"courtyard phase received")
	while not r.early or not g.in_early or r.outcome!=R.PLAY: await frame()
	check(r.peers.size()==total and r.active(),"same room and roster after early shift transition")
	var shift=r.shift
	if shift.phone:
		await phone_round(host,mate,shift.phone)
		if "--seven" in g.args:
			if host:r.restart()
			while not r.in_school or not g.in_school or r.outcome!=R.PLAY:await frame()
			check(r.active() and r.peers.size()==total,"phone receipt to school")
			if host:await get_tree().create_timer(.55).timeout
		return
	if host:
		var at=shift.POINTS[shift.CHECK]
		await place(mate,Vector3(at.x,0,at.z+1.3),0.)
		while shift.phase!=shift.ECHO: await frame()
		check(shift.phase==shift.ECHO,"guest started early shift")
		await get_tree().create_timer(.38).timeout
	else:
		if r.me==mate:
			while not r.near(r.me,shift.CHECK): await frame()
			r.use(shift.CHECK)
		while shift.phase!=shift.ECHO: await frame()
		check(shift.phase==shift.ECHO,"early shift receipt replicated")

	if "--six" not in g.args and "--seven" not in g.args: return
	if host:
		for z in 3:
			if z>0:
				var desk=shift.POINTS[shift.CHECK]
				await place(1,Vector3(desk.x,0,desk.z+1.3),0.)
				r.use(shift.CHECK)
			while shift.phase!=shift.READY: await frame()
			await patch_test(shift)
			var tel=shift.POINTS[shift.RING]
			await place(1,Vector3(tel.x,0,tel.z+1.3),0.)
			r.use(shift.RING)
			while not shift.safe(r.time_passed): await frame()
			var number=shift.correct()
			await place(1,Vector3(shift.POINTS[number].x,0,1.8),0.)
			r.use(number)
			while shift.zone==z: await frame()
			check(shift.zone==z+1,"escort "+str(z+1))
		while shift.phase!=shift.WAITING: await frame()
		for id in r.peers: await place(id,Vector3(.45*r.peers[id].slot,0,4.86),PI)
		r.use(shift.EXIT)
	while r.outcome!=R.WON: await frame()
	check(shift.phase==shift.SIGNED and r.peers.size()==total,"all six signed")
	check(r.copies()==3,"alternate ending across six floors")
	await get_tree().create_timer(4.1).timeout
	check(g.level.paper_landed,"final receipt")
	if "--seven" not in g.args: return
	if host: r.restart()
	while not r.in_school or not g.in_school or r.outcome!=R.PLAY: await frame()
	check(r.active() and r.peers.size()==total,"same room and roster after sixth-floor receipt")
	check(r.school.pack().size()==r.school.SIZE,"school state initialized after transition")

func wing_button(f,obj):
	var p=g.annex.point(f,obj)
	await place(1,Vector3(p.x,0,p.z+(-1.4 if obj==15 and f==1 else 1.55)),0)
	check(r.near(1,obj),"host in reach "+str(obj))
	r.use(obj)
	await frame()
	await frame()

func light_solution(b):
	for mask in 16:
		var v=b.lights
		for i in 4:
			if mask&(1<<i): v^=b.CHANGE[i]
		if v==15: return mask
	return -1

func substation_test(b):
	await frame()
	var mask=light_solution(b)
	for i in 4:
		if mask&(1<<i): await wing_button(0,6+i)
	await wing_button(0,10)
	while r.time_passed-b.playback<4.9: await frame()
	for i in 4: await wing_button(0,11+b.signal_key(3-i))
	check(b.restored(),"both substations online")

func basement_test(b):
	r.local_lit=true
	g.pitch=-.08
	for obj in [6,7,8]:
		var v=g.annex.point(1,obj)
		await place(1,Vector3(v.x,0,v.z+1.55),0.)
		for j in 70: await frame()
	check(b.found==7,"all photoluminescent tags")
	await wing_button(1,6+b.offset)
	await wing_button(1,11)
	r.local_lit=false
	check(b.done(),"rear room complete")
	await wing_button(1,15)

func patch_test(b):
	for i in 9:
		var count=(4-((b.turns>>(i*2))&3))%4
		for j in count:
			if b.wired==b.zone: await wing_button(2,6+9*b.zone+i)
	check(b.wired>b.zone,"patch circuit restored")
