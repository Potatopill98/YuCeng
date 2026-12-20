extends SceneTree
# Regression from the same title menu and interaction path as the game.
# --headless --path . --fixed-fps 60 --script res://courtyard/verify.gd

const S=preload("res://courtyard/service.gd")
var g
var r
var b
var failed=0
var checks=0
var frames=0

var initial_meshes=[]

func _initialize():
	if DisplayServer.get_name()!="headless":
		root.set_flag(Window.FLAG_NO_FOCUS,true)
		root.position=Vector2i(-16300,-16300)
	call_deferred("run")

func press(key):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=key
	g.testing=false
	g._input(ev)
	g.testing=true
	g.set_mouse()

func check(ok,title):
	checks+=1
	if not ok:
		failed+=1
		print("COURT FAIL ",title)
	else: print("OK ",title)

func tick(n=1):
	for i in n:
		frames+=1
		await physics_frame

func hike(x,z):
	var dest=Vector3(x,0,z)
	r.local_yaw=0.
	g.pitch=-.05
	for i in 660:
		if b.frames==5:r.local_sneak=b.eye(r.time_passed)>.16
		var diff=dest-r.peers[1].p
		if diff.length()<.064: break
		r.local_axis=Vector2(diff.x,diff.z).normalized()
		await tick()
	r.local_axis=Vector2.ZERO
	await tick(2)
	check(r.peers[1].p.distance_to(dest)<.123,"walk "+str(dest)+" actual "+str(r.peers[1].p))

func interact(obj):
	g._process(.016)
	await tick(2)
	check(g.focus_id==obj,"focus "+str(obj)+" at "+str(r.peers[1].p))
	press(KEY_E)
	await tick(2)

func look(at:Vector3):
	var d=at-g.cam.global_position
	r.local_yaw=atan2(-d.x,-d.z)
	g.pitch=atan2(d.y,Vector2(d.x,d.z).length())
	await tick(5)

func path_to_cloth(lane:int):
	if r.peers[1].p.z<S.SAFE_Z+.32:
		await hike(r.peers[1].p.x,S.SAFE_Z+.42)
	await hike(0,S.SAFE_Z+.42)
	await hike(S.POINTS[lane].x,S.SAFE_Z+.42)
	await hike(S.POINTS[lane].x,S.CURTAIN_Z+1.19)

func read_cloth(lane:int):
	await path_to_cloth(lane)
	if not r.local_lit:press(KEY_F)
	await look(b.sheet_point(lane))
	await tick(42)

func confirm_and_pass():
	await read_cloth(b.target)
	check(b.phase==S.CROSS and b.marked==b.target,"reel unlocks exactly one curtain")
	var x:float=S.POINTS[b.target].x
	await hike(x,-9.57)
	await look(b.POINTS[b.target])
	check(b.crossed.has(1) and (b.loop_slot&1)==1,"host body positioned through real sheet")
	
func fixture_place(id:int,p:Vector3):
	r.peers[id].p=p
	r.bodies[id].reset(r.peers[id],r.bodies[id].last_press)
	await tick(3)

func fixture_remote_walk(id:int,p:Vector3):
	for i in 260:
		var d=p-r.peers[id].p
		if d.length()<.10:break
		r.controls[id][0]=Vector2(d.x,d.z).normalized()
		r.controls[id][4]=r.time_passed
		await tick()
	r.controls[id][0]=Vector2.ZERO
	await tick(8)
	check(r.peers[id].p.distance_to(p)<.21,"fixture peer actual body drive "+str(id))

func verify_rules():
	var r0=S.new()
	var copy=S.new()
	var n=0
	var bad=0
	for x in 4:
		for y in 4:
			if x==y:continue
			for z in 4:
				if z in [x,y]:continue
				r0.clothes=[x,y,z,6-x-y-z]
				for lap in 2:
					for door in 3:
						r0.round_idx=lap
						r0.frames=2 if lap==0 else 5
						r0.found=7
						r0.delivered=lap==1
						r0.target=door
						r0.phase=S.CROSS
						r0.marked=door
						r0.loop_slot=(lap+1)*4+door
						var packet=r0.pack()
						if not S.valid(packet):bad+=1
						copy.unpack(packet)
						if packet.size()!=16 or copy.loop_slot!=r0.loop_slot or copy.marked!=r0.marked or copy.clothes!=r0.clothes:bad+=1
						n+=1
	check(n==144 and bad==0,"144 decks/doors/rounds recover truthful masks on the same 16 fields")
	var p=r0.pack()
	p[10]=16
	check(not S.valid(p),"fifth external crossing bit is refused")
	p=r0.pack()
	p[0]=S.RETREAT
	p[4]=r0.target
	check(not S.valid(p),"blind ghost in confirmed same lane cannot coexist with passed mask")
	p[8]=-1;p[10]=0
	check(S.valid(p),"blind entry at the actually correct sheet remains a valid failed state")
	p=r0.pack()
	p[0]=S.READY;p[15]=1;p[1]=1;p[8]=-1;p[10]=6
	check(not S.valid(p),"room opener cannot decode outdoor mask")
	for i in 3:
		var x:float=S.POINTS[i].x
		var z:float=S.CURTAIN_Z
		check(S.physical_cut(Vector3(x,0,z+.1),Vector3(x,0,z-.1),0.)==i,"central grounded collision at "+str(i))
		check(S.physical_cut(Vector3(x+1.6,0,z+.1),Vector3(x+1.6,0,z-.1),0.)==-1,"flank between fence columns not accepted")
		check(S.physical_cut(Vector3(x,0,z+.1),Vector3(x,0,z-.1),3.3)==-1,"no high snap above the cloth")
		check(S.physical_cut(Vector3(x,0,z+.8),Vector3(x,0,z-.8),0.)==-1,"teleport/run reset cannot be mistaken for crossing")
	print("YARD CURTAIN RULES PASS masks=144 size=16")
	
func verify_peer_authority():
	await confirm_and_pass()
	var x:float=S.POINTS[b.target].x
	r.add_player(2)
	await fixture_place(2,Vector3(x+.63,0,S.CURTAIN_Z+.65))
	await interact(b.target)
	check(not b.rear and b.crossed.has(1) and not b.crossed.has(2),"waiting peer cannot ride first body to basement")
	await fixture_remote_walk(2,Vector3(x+.63,0,-9.62))
	check(b.crossed.has(2) and b.loop_slot==3,"actual simulation gives second body own credit")
	r._left(2)
	await tick(4)
	r.add_player(3)
	await fixture_place(3,Vector3(x+.57,0,-9.47))
	check(r.peers[3].slot==1 and not b.crossed.has(2) and not b.crossed.has(3) and b.loop_slot==1,"new id in same numerical seat does not inherit crossing")
	await interact(b.target)
	check(not b.rear,"mere location behind curtain cannot redeem a replaced peer")
	await fixture_place(3,Vector3(x+.57,0,S.CURTAIN_Z+.63))
	await fixture_remote_walk(3,Vector3(x+.57,0,-9.47))
	r.knock_down(r.peers[3],"")
	await tick(104)
	check(r.peers[3].down and not b.crossed.has(3),"down teammate loses entry until back up and through")
	var p:Vector3=r.peers[3].p
	await look(p+Vector3.UP)
	r.apply_action(1,r.HELP,3)
	await tick(5)
	check(not r.peers[3].down and not b.crossed.has(3),"original rescue works but is not cloth proof")
	await fixture_remote_walk(3,Vector3(x+.57,0,S.CURTAIN_Z+.51))
	await fixture_remote_walk(3,Vector3(x+.57,0,-9.45))
	check(b.crossed.has(3) and b.loop_slot==3,"rescued second body legitimately re-crosses")
	r._left(3)
	await tick(5)
	check(b.loop_slot==1 and not b.crossed.has(3),"leaving clears only that peer")
	print("YARD CURTAIN PEER AUTHORITY replaced_slot rescued_reentry")

func mesh_ids():
	var ids=[]
	for m in g.level.stage.find_children("*","MeshInstance3D",true,false):
		ids.append(m.get_instance_id())
	return ids

func run():
	var start=Time.get_ticks_msec()
	g=load("res://office.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.testing=true
	r=g.game
	await tick(2)
	press(KEY_L)
	for i in 4:press(KEY_DOWN)
	press(KEY_ENTER)
	check(g.chapter==4,"select 04 from menu")
	var stamp=Time.get_ticks_msec()
	press(KEY_ENTER)
	var loaded=Time.get_ticks_msec()-stamp
	await tick(4)
	b=r.yard
	# Optional starting deals only; every move, trigger and entry below
	# still comes from the normal physics/interaction path.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--yard-layout="):
			var deal=clampi(arg.get_slice("=",1).to_int(),0,5)
			b.target=deal%3
			b.order=1 if deal<3 else 2
			b.clothes=[3,1,0,2] if deal<3 else [1,0,3,2]
			print("YARD OPENING DEAL ",deal)
	check(g.in_yard and r.courtyard and r.active(),"courtyard starts")
	check(g.level.pieces>3000 and g.level.batches==29,"bake loaded")
	check(g.level.clips.size()==4 and g.level.clips[0].get_length()>14.,"score and foley")
	print("YARD_INIT_MS ",loaded)
	await route()
	r.shutdown()
	g.stop_audio()
	print("COURT RESULT checks=",checks," failed=",failed," physics=",frames," elapsed_ms=",Time.get_ticks_msec()-start)
	quit(failed)

func expose(index):
	var p=b.pose(r.time_passed)
	await hike(p.x,p.z)
	if p.y:
		await tick(64)
		check(b.frames==index,"wrong posture does not count")
	r.local_sneak=p.y>0
	await tick(77)
	check(b.frames==index+1 and S.valid(b.pack()),"print %s complete"%index)
	r.local_sneak=false

func route():
	verify_rules()
	await hike(0,6.)
	await expose(0)
	await expose(1)
	await hike(0,-4.76)
	var wrong=(b.target+1)%3
	await path_to_cloth(wrong)
	await hike(S.POINTS[wrong].x,S.CURTAIN_Z-.38)
	check(b.phase==S.RETREAT and b.wrong==wrong,"wrong cloth wakes widow")
	await hike(S.POINTS[wrong].x,S.SAFE_Z+.47)
	check(b.phase==S.CROSS and b.frames==2 and not r.peers[1].down,"escaped and kept print")
	await verify_peer_authority()
	await look(b.POINTS[b.target])
	await interact(b.target)
	check(b.rear and S.valid(b.pack()),"entered darkroom")
	if not b.rear:return
	# Follow clear aisles to the west coat, then return it on foot.
	b.clothes=[0,1,2,3]
	if not r.local_lit: press(KEY_F)
	await hike(-12,-15.55)
	await hike(-12,-19.55)
	await look(g.annex.point(1,6))
	await tick(73)
	check(b.inspected(0),"reflective badge")
	await interact(6)
	check(b.carrier==0,"coat taken")
	await hike(-12,-15.55)
	await hike(-.645,-15.55)
	await hike(-.645,-21.32)
	await look(g.annex.point(1,11))
	await interact(11)
	check(b.delivered,"key from jacket")
	await hike(0,-15.55)
	await look(g.annex.point(1,15))
	await interact(15)
	check(not b.rear and b.round_idx==1 and b.frames==2,"second reel")
	if b.rear:return
	await hike(0,6.)
	await expose(2)
	await tick(560)
	check(r.peers[1].down,"standing through shutter gets caught")
	await tick(136)
	r.restart()
	await tick(8)
	b=r.yard
	check(b.frames==3 and b.delivered and b.phase==b.READY and r.active(),"solo checkpoint restores print and key")
	await expose(3)
	await hike(0,2.9)
	r.local_sneak=true
	await tick(560)
	check(not r.peers[1].down and b.frames==4,"ducking through shutter")
	r.local_sneak=false
	for i in 600:
		if b.frames==5:break
		var goal=b.pose(r.time_passed+.05)
		r.local_axis=Vector2(clampf((goal.x-r.peers[1].p.x)*6.,-1,1),0)
		await tick()
	r.local_axis=Vector2.ZERO
	check(b.frames==5 and b.phase==b.CROSS,"tracked moving silhouette")
	if b.frames<5:return
	await confirm_and_pass()
	await interact(b.target)
	await tick(36)
	check(b.phase==b.EXIT and S.valid(b.pack()),"final key")
	await interact(b.target)
	check(r.outcome==r.WON,"full victory")
	r.restart()
	await tick(8)
	check(r.early and g.in_early,"handoff to six")
