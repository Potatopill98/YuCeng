extends SceneTree
## Use real game scene, keyboard/mouse or gamepad events, and regular floor physics.
## No writes to the actor transform, collision, scene state or rule variables.
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
var g
var err:=0
var checks:=0
var pad:=false
var alternate:=false
var photos:=false
var no_hud:=false
var prefix:=""
var departures:=0
var few:=false
var travelled:=0.
var away:=0
var min_height:=0.
var trace:=Vector3.ZERO
var sample_count:=0
var max_stride:=0.
var proofdir:=""
const BLIND:=["entry","threshold","pull","covered","side","shelter","still","ahead","rising","wall","exit"]
var text_overflow:=0

func _initialize()->void:
	call_deferred("play")

func check(ok:bool,desc:String)->void:
	checks+=1
	if ok:
		print("OK ",desc)
	else:
		err+=1
		print("FAIL ",desc," pos=",g.actor.position," yaw=",g.yaw," t=",g.age," canopy=",g.r.canopy," fold=",g.r.wing," pulled=",g.r.count," tracks=",g.r.steps," status=",g.head.text)

func tick(n:int)->void:
	for i in n:await physics_frame

func key(k:Key,on:bool)->void:
	if pad and MAP.has(k):
		var btn:=InputEventJoypadButton.new()
		btn.device=9
		btn.button_index=MAP[k]
		btn.pressed=on
		Input.parse_input_event(btn)
	else:
		var ev:=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		ev.pressed=on
		Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(k:Key)->void:
	key(k,true)
	await tick(2)
	key(k,false)
	await tick(1)

func stick(n:Vector2)->void:
	for k in 2:
		var ev:=InputEventJoypadMotion.new()
		ev.device=9
		ev.axis=JOY_AXIS_RIGHT_X if k==0 else JOY_AXIS_RIGHT_Y
		ev.axis_value=n[k]
		Input.parse_input_event(ev)
	Input.flush_buffered_events()

func face(turn:float,tilt:=.0)->void:
	var d:=Vector2(wrapf(g.yaw-turn,-PI,PI),g.pitch-tilt)
	if d.length_squared()<.000001:return
	if pad:
		var magnitude:=d/Vector2(2.35,1.86)*60.
		var n:=ceili(magnitude.length())
		stick(magnitude.normalized()*(.24+.76*magnitude.length()/n))
		await tick(n)
		stick(Vector2.ZERO)
	else:
		var ev:=InputEventMouseMotion.new()
		ev.screen_relative=d/.0023
		ev.relative=ev.screen_relative
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	await tick(2)

func go(axis:int,target:float,limit:=283)->bool:
	var direction:=signf(target-g.actor.position[axis])
	if absf(target-g.actor.position[axis])<.079:return true
	var travel:=Vector3.ZERO
	travel[axis]=direction
	var motion:=travel.rotated(Vector3.UP,-g.yaw)
	var k:=KEY_W
	if absf(motion.x)>.77:k=KEY_D if motion.x>0 else KEY_A
	else:k=KEY_S if motion.z>0 else KEY_W
	key(k,true)
	for i in limit:
		if (target-g.actor.position[axis])*direction<.058 or g.r.finished:break
		await physics_frame
	key(k,false)
	await tick(1)
	return absf(g.actor.position[axis]-target)<.148

func snap(id:String)->void:
	if not photos:return
	if no_hud and not id in ["side","shelter","rising","exit"]:return
	if few and not id in ["covered","shelter","ahead","rising","wall"]:return
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	var file:=proofdir.path_join(prefix+"-"+id+".png")
	if BLIND.has(id):
		var folder:=proofdir.path_join("look-"+prefix)
		DirAccess.make_dir_recursive_absolute(folder)
		file=folder.path_join(char(65+BLIND.find(id))+".png")
	if picture.save_png(file)!=OK:check(false,"capture "+id)
	print("IMAGE ",id," ",picture.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position)

func contact()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	min_height=minf(min_height,p.y)
	if p.x>4.22 or p.x<(-10.69 if p.z< -29.84 else -4.24) or p.z>13.11 or p.z< -33.606:away+=1
	var dd:=Vector2(p.x-trace.x,p.z-trace.z).length()
	travelled+=dd
	max_stride=maxf(max_stride,dd)
	trace=p
	sample_count+=1
	if sample_count%5==0:
		for line in [g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-44.:text_overflow+=1

func verify_route()->void:
	await tick(3)
	var world:PhysicsDirectSpaceState3D=g.actor.get_world_3d().direct_space_state
	var mask:=PhysicsPointQueryParameters3D.new()
	var mismatches:=0
	var points:=0
	for lane in 3:
		var mid:Vector3=g.Rules.BRIDGE[lane]
		var open:bool=g.r.open(lane)
		for step in [-1.,0.,1.]:
			var dx:float=step*(1.88 if lane==2 else 1.37)
			for z in [-4.218,4.218]:
				mask.position=mid+Vector3(dx,1.12,z)
				var hit_gate:=false
				for hit in world.intersect_point(mask):
					if hit.collider==g.arcade.grilles[lane]:hit_gate=true
				if hit_gate==open:mismatches+=1
				points+=1
			for z in [-3.76,-1.78,0.,1.78,3.76]:
				mask.position=mid+Vector3(dx,-.055,z)
				var hit_board:=false
				for hit in world.intersect_point(mask):
					if hit.collider==g.arcade.plates[lane]:hit_board=true
				if hit_board!=open:mismatches+=1
				points+=1
	check(mismatches==0,"%s physics probes for grilles and slabs vs actual shelter (%s)"%[points,g.r.opening])

func wait_lock()->void:
	for i in 197:
		if g.r.station==-1:break
		await physics_frame
	await tick(3)

func jam_gate(z:float)->void:
	key(KEY_W,true)
	await tap(KEY_SPACE)
	await tick(59)
	key(KEY_W,false)
	await tick(5)
	check(g.actor.is_on_floor() and g.actor.position.z>z+.24 and g.actor.position.z<z+.39,"closed channel physically stops walk and jump")

func walk_booth()->void:
	check(await go(0,-1.98) and await go(2,4.98),"approach night desk handle")
	await tap(KEY_E)
	check(g.r.station==-1 and g.r.open(0),"same detent does not throw transfer")
	check(await go(0,-.79) and await go(2,1.38) and await go(0,-1.98),"round the handle")
	check(await go(2,-9.29) and g.r.saw_booth,"walk to a real optional night desk")
	await face(0,-.115)
	await snap("booth")
	check(not await go(2,-12.97,66) and g.actor.position.z> -11.28,"no shortcut out of the night desk")
	await face(0)
	check(await go(2,1.56) and await go(0,-.81) and await go(2,4.966),"unhindered recovery and return")
	
func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	few=args.has("--few")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	prefix="low" if args.has("--wallrain-low") else "high"
	if args.has("--proof-b"):prefix="final-"+prefix
	if args.has("--proof-c"):prefix="read-"+prefix
	no_hud=photos and args.has("--no-hud-proof")
	if no_hud:prefix="world-"+prefix
	if few:prefix="check"
	proofdir=OS.get_environment("APPDATA")
	if photos and not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
		printerr("E: QA APPDATA required")
		quit(1);return
	if not args.has("--wallrain-test") or change_scene_to_file("res://wallrain/street.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	if no_hud:g.head.get_parent().visible=false
	await tick(11)
	trace=g.actor.position
	physics_frame.connect(contact)
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"grounded, worker hands and local eye")
	check(g.quality.low==args.has("--wallrain-low"),"requested 3D quality")
	print("GEOMETRY pieces=",g.arcade.box_count," pipes=",g.arcade.cylinders," batches=",g.arcade.batches," colliders=",g.arcade.colliders," scale=",root.scaling_3d_scale)
	await snap("entry")
	await verify_route()
	await tap(KEY_E)
	check(g.r.count==0,"remote interaction denied")
	await face(-.18,-.16)
	check(absf(g.yaw+.18)<.011 and absf(g.pitch+.16)<.01,"real look vectors")
	await face(0)
	await tap(KEY_F)
	check(g.rig.beam.visible,"flashlight works")
	await tap(KEY_F)
	await tap(KEY_B)
	check(g.rig.figure.visible and not g.rig.hands.visible,"actual third-person body")
	await snap("worker")
	await tap(KEY_B)
	await tap(KEY_SPACE)
	await tick(7)
	check(g.actor.position.y>.434,"jump")
	await tick(48)
	key(KEY_W,true)
	await tick(6)
	if not pad:g._lost_focus()
	if pad:await tap(KEY_ESCAPE)
	var stuck:Vector3=g.actor.position
	await tick(14)
	check(g.paused and stuck.is_equal_approx(g.actor.position),"paused stops movement")
	var language:bool=g.english
	await tap(KEY_F3)
	check(g.english!=language and g.arcade.english==g.english,"local language and signs")
	await tap(KEY_F3)
	await tap(KEY_ESCAPE)
	await tick(10)
	key(KEY_W,false)
	check(not g.paused and stuck.distance_to(g.actor.position)<.03,"resume with no stale movement")
	var value:bool=g.quality.low
	if pad:
		await tap(KEY_ESCAPE)
		await tap(KEY_F)
		check(g.quality.low!=value,"toggle quality")
		await tap(KEY_F)
		await tap(KEY_ESCAPE)
	else:
		await tap(KEY_F2)
		check(g.quality.low!=value,"toggle quality")
		await tap(KEY_F2)
	check(g.quality.low==value,"restore requested viewport")
	await face(0,-.243)
	check(await go(2,10.228),"stand at paired shallow surfaces")
	await snap("threshold")
	check(await go(0,1.98) and await go(2,8.285),"step directly into harmless rainfall")
	var exposed:float=g.r.mute
	var foot:int=g.r.solo_steps
	check(await go(0,-1.966) and g.r.solo_steps>foot+4 and g.r.mute<exposed*.28,"rain and footsteps change from wet to dry")
	await face(-1.584,-.732)
	await snap("self")
	await face(0)
	if alternate:
		check(await go(0,.837) and await go(2,1.3) and await go(0,1.979),"inspect wet inner walk")
		await jam_gate(0.)
		check(await go(2,1.36) and await go(0,-.83) and await go(2,4.937),"recover to the handles")
		await walk_booth()
	check(await go(2,5.182) and await go(0,1.968),"right pull rod")
	await face(0,-.101)
	await snap("pull")
	await tap(KEY_E)
	check(g.r.station==1,"grab the physical trolley latch")
	await tick(66)
	var prev:float=g.r.canopy
	check(prev>.01 and prev<.75 and not g.r.open(0) and not g.r.open(1),"both grilles locked in transit")
	await tap(KEY_ESCAPE)
	await tick(26)
	check(g.r.canopy==prev,"carriage obeys pause")
	await tap(KEY_ESCAPE)
	await tick(18)
	await snap("moving")
	await wait_lock()
	check(g.r.open(1) and not g.r.open(0),"covered right walk is now flush and stable")
	await verify_route()
	await snap("covered")
	await face(0)
	if alternate:
		check(await go(0,-1.98),"back to left handle")
		await tap(KEY_E)
		await wait_lock()
		check(g.r.open(0) and not g.r.open(1),"reopened the night desk")
		await verify_route()
		await walk_booth()
		check(await go(0,1.98),"return to second handle")
		await tap(KEY_E)
		await wait_lock()
		check(g.r.open(1) and g.r.count==3,"can repeatedly change the dry path")
		await verify_route()
		check(await go(0,-.84) and await go(2,1.38) and await go(0,-1.98),"test the formerly dry lane")
		await jam_gate(0.)
		check(await go(2,1.439),"back off the grille")
	else:check(await go(2,1.437),"walk straight from the pull box without hitting the rod")
	check(await go(0,1.958) and await go(2,-4.766),"inside actual dry area")
	await face(.942,-.141)
	await snap("bridge")
	await face(0)
	check(await go(2,-11.998),"leave bridge into inner street")
	await snap("street")
	if alternate:
		check(await go(0,.107) and await go(2,-17.642),"inspection at the wet lane")
		await jam_gate(-19.)
		check(await go(2,-14.076),"reset position by walking")
	check(await go(2,-14.052) and await go(0,1.905),"at second hinge")
	await face(.174,-.125)
	check(g.arcade.spill.clip==Vector3.ONE,"seam jets land on fixed points in open water")
	await snap("side")
	await tap(KEY_E)
	await tick(40)
	check(g.r.station==2 and g.r.wing>0. and g.r.wing<1. and not g.r.open(2),"canopy folds toward a wall, entry stays closed")
	await snap("fold")
	await wait_lock()
	check(g.r.open(2) and g.r.steps==0,"hinge seats without firing the phantom before a player arrives")
	await verify_route()
	check(g.arcade.spill.clip.x<.4 and g.arcade.spill.clip.y<.5 and g.arcade.spill.clip.z<.5,"all three filaments physically caught at the hinged panel")
	await snap("shelter")
	if alternate:
		await tap(KEY_E)
		await wait_lock()
		check(not g.r.open(2) and g.r.wing==0.,"reopen wall rain")
		await verify_route()
		await tap(KEY_E)
		await wait_lock()
		check(g.r.open(2) and g.r.wing==1.,"secure lateral shelter again")
		await verify_route()
	await face(0,-.186)
	check(await go(2,-16.554) and await go(0,.378) and await go(2,-17.573),"clear the hinge handle by walking straight, then approach print zone")
	var avoid_wall:=args.has("--stride") and args.has("--look-away")
	if args.has("--stride"):
		if avoid_wall:await face(0,-1.20)
		check(await go(2,-30.856),"uninterrupted walk to final junction")
		check(g.r.steps==g.Rules.PHANTOM_LIMIT,"all wall prints formed before turn at ordinary full speed")
		await snap("rush")
	else:
		var own:int=g.r.solo_steps
		await tick(22)
		var early:int=g.r.steps
		await snap("still")
		await tick(100)
		check(g.r.solo_steps==own and g.r.steps==7 and g.r.steps>early and g.r.stopped_steps>=4,"standing still: only the second trail advances")
		await snap("ahead")
		if alternate:
			check(await go(2,-14.037) and await go(0,1.914),"return to hinge safely after the first reveal")
			await tap(KEY_E)
			await wait_lock()
			check(g.r.steps==7 and g.r.wing==0.,"water returns; no duplicate heel events")
			await tap(KEY_E)
			await wait_lock()
			check(await go(0,.453) and await go(2,-17.92) and g.r.steps==7,"second crossing without retriggering trail")
		check(await go(2,-22.539),"second activation point")
		await tick(92)
		check(g.r.steps>=13,"prints stride away from stationary player")
		await face(0,-.453)
		await snap("far")
		await face(0,-.069)
		check(await go(2,-29.889),"cross side wash on real floor")
		await tick(30)
		await snap("rising")
		await tick(84)
		check(g.r.steps==g.Rules.PHANTOM_LIMIT,"shoe tread reaches sealed wall")
		await face(0,-.058)
		await snap("wall")
	check(await go(2,-31.686),"arrive at junction without auto-ending")
	if alternate:
		check(not await go(2,-34.031,75) and not g.r.finished,"sealed wall cannot skip actual exit")
		check(await go(2,-31.682),"back off and turn")
	await face(PI*.5,-1.20 if avoid_wall else 0.0)
	check(g.sub.text=="左边通往交班出口。" or g.sub.text=="Service exit to the left.","junction keeps direction while turning away from prints")
	await snap("exit")
	check(await go(0,-8.488) and g.r.finished,"physically cross the side threshold")
	await tick(5)
	await snap("clear")
	check(g.saw_wall_print!=avoid_wall,"central wall sight recorded only if visible")
	check(("墙面留下了鞋印" in g.sub.text or "Shoeprints on the wall" in g.sub.text)!=avoid_wall,"ending does not report an unobserved mark")
	check(g.r.latch_events==g.r.count,"each completed mechanical cycle locks once")
	check(g.arcade.drizzle.other.visible_instance_count==22 and g.arcade.drizzle.own.instance_count==26,"bounded matching marks on actual scene")
	check(g.sound.hits[3]==g.r.count and g.sound.hits[6]==g.r.count and g.sound.hits[7]+g.sound.hits[8]==g.r.solo_steps and g.sound.hits[9]==22,"physical handle and actual boot events")
	check(g.arcade.drizzle.faint==g.quality.low and g.arcade.drizzle.detail[0].visible!=g.quality.low,"low rain budget and restored detail")
	print("FOOTFALL own=",g.r.solo_steps," other=",g.r.steps," stopped=",g.r.stopped_steps," latches=",g.r.count)
	check(away==0 and min_height>-.08 and max_stride<.07,"no out of room or invisible transport")
	check(text_overflow==0,"HUD fits active viewport")
	print("RUN metres=",travelled," age=",g.age," ticks=",sample_count," peak step=",max_stride," lowest=",min_height," text overflow=",text_overflow)
	physics_frame.disconnect(contact)
	if not g.r.finished:
		g._release()
		quit(1)
		return
	key(KEY_R,true)
	await scene_changed
	g=current_scene
	key(KEY_R,false)
	await tick(6)
	check(g.r.open(0) and not g.r.open(1) and not g.r.open(2) and g.r.count==0 and g.r.solo_steps==0 and g.r.steps==0 and g.actor.is_on_floor() and g.rig.hands.visible,"restart through normal action")
	print("WALLRAIN_ROUTE pad=",pad," reverse=",alternate," ",checks," checks, ",err," failures")
	g.pause_game(true)
	g._release()
	# In --fixed-fps mode a handful of physics ticks can finish inside an audio
	# buffer. Let the real mixer retire its last playback before the test exits.
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+185
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
