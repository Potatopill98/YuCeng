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
const BLIND:=["01-shop","04-register","06-ready","09-paper","12-close","14-before","15-moving","17-after","18-desk","19-door"]
var text_overflow:=0

func _initialize()->void:
	call_deferred("play")

func check(ok:bool,desc:String)->void:
	checks+=1
	if ok:
		print("OK ",desc)
	else:
		err+=1
		print("FAIL ",desc," pos=",g.actor.position," yaw=",g.yaw," t=",g.age," slide=",g.r.slide," plate=",g.r.plate," soaked=",g.r.soak," chair=",g.r.moved," status=",g.head.text)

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

func go(axis:int,target:float,limit:=210)->bool:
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
	if few and not id in ["14-before","18-desk","19-bend"]:return
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	var file:=proofdir.path_join(prefix+"-"+id+".png")
	if prefix=="low" and BLIND.has(id):
		var folder:=proofdir.path_join("look")
		DirAccess.make_dir_recursive_absolute(folder)
		file=folder.path_join(char(65+BLIND.find(id))+".png")
	if picture.save_png(file)!=OK:check(false,"capture "+id)
	print("IMAGE ",id," ",picture.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position)

func contact()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	min_height=minf(min_height,p.y)
	if p.x>6.01 or p.x<(-8.61 if p.z< -27.28 else -6.01) or p.z>13.66 or p.z< -31.21:away+=1
	var dd:=Vector2(p.x-trace.x,p.z-trace.z).length()
	travelled+=dd
	max_stride=maxf(max_stride,dd)
	trace=p
	sample_count+=1
	if sample_count%5==0:
		for line in [g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-44.:text_overflow+=1

func verify_plan()->void:
	await tick(3)
	var world:PhysicsDirectSpaceState3D=g.actor.get_world_3d().direct_space_state
	var req:=PhysicsPointQueryParameters3D.new()
	var collisions:=0
	var mismatch:=0
	var mask=g.r.image()
	for x in 8:
		for y in 5:
			req.position=Vector3(-5.25+1.5*x,2.2,-.75-1.5*y)
			var opaque:=false
			for hit in world.intersect_point(req):
				if hit.collider in g.shop.masks:opaque=true
			if opaque:collisions+=1
			var lit:bool=mask.get_pixel(g.r.plate*8+x,4-y).r>.5
			if opaque==lit:mismatch+=1
	check(mismatch==0,"40 physical sample points vs projected light, plate %s: %s blocked"%[g.r.plate,collisions])

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	few=args.has("--few")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	prefix="low" if args.has("--imprint-low") else "high"
	if few:prefix="check"
	proofdir=OS.get_environment("APPDATA")
	if photos and not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
		printerr("E: QA APPDATA required")
		quit(1);return
	if not args.has("--imprint-test") or change_scene_to_file("res://imprint/studio.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	await tick(11)
	trace=g.actor.position
	physics_frame.connect(contact)
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"grounded, worker hands and local eye")
	check(g.quality.low==args.has("--imprint-low"),"requested 3D quality")
	print("GEOMETRY pieces=",g.shop.box_count," batches=",g.shop.batches," colliders=",g.shop.colliders," scale=",root.scaling_3d_scale)
	await snap("01-shop")
	await verify_plan()
	await tap(KEY_E)
	check(not g.r.engaged and not g.r.ready,"remote interaction denied")
	await face(-.18,-.16)
	check(absf(g.yaw+.18)<.011 and absf(g.pitch+.16)<.01,"real look vectors")
	await face(0)
	await tap(KEY_F)
	check(g.rig.beam.visible,"flashlight works")
	await tap(KEY_F)
	await tap(KEY_B)
	check(g.rig.figure.visible and not g.rig.hands.visible,"actual third-person body")
	await snap("02-worker")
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
	check(g.english!=language and g.shop.english==g.english,"local language and signs")
	await tap(KEY_F3)
	await tap(KEY_ESCAPE)
	await tick(10)
	key(KEY_W,false)
	check(not g.paused and stuck.distance_to(g.actor.position)<.03,"resume with no stale movement")
	if alternate:
		check(await go(0,3.) and await go(2,1.16,270),"approach B while A is active")
		check(not await go(2,-1.4,54) and g.actor.position.z>.27,"sealed wall at B stops actual actor")
		check(await go(2,1.43) and await go(0,-3.),"approach A")
		check(await go(2,-1.58),"pickup is a real recess")
		await snap("03-pickup")
		check(not await go(2,-4.81,71) and g.actor.position.z> -3.4,"pickup ledge blocks shortcut")
		check(await go(2,6.05,225) and await go(0,0.),"walk back to lightbox")
	else:check(await go(2,6.05),"approach lightbox")
	await face(0,-.122)
	await snap("04-register")
	await tap(KEY_E)
	check(g.r.engaged and g.near_machine(),"easel grip in range")
	if alternate:
		key(KEY_D,true)
		await tick(35)
		key(KEY_D,false)
		var prev:float=g.r.slide
		await tick(60)
		check(prev>.3 and prev<.75 and g.r.plate==0 and g.r.engaged,"partial slide cannot open room")
		await snap("05-offset")
		await tap(KEY_S)
		check(not g.r.engaged and g.r.slide==0.,"release cancels partial slide")
		await tap(KEY_E)
	key(KEY_D,true)
	await tick(81)
	check(g.r.slide==1. and not g.r.developing,"holding at notch is not exposure")
	key(KEY_D,false)
	await tick(43)
	check(g.r.developing and g.r.plate==0,"settled and exposing with A still solid")
	await tap(KEY_ESCAPE)
	var saved:float=g.r.elapsed
	await tick(32)
	check(g.r.elapsed==saved,"exposure clock paused")
	await tap(KEY_ESCAPE)
	await tick(27)
	await snap("06-exposing")
	await tick(56)
	check(g.r.plate==1 and g.r.exposures==1,"B developed once")
	await snap("06-ready")
	await verify_plan()
	await face(0.)
	if alternate:
		await tap(KEY_E)
		key(KEY_A,true)
		await tick(65)
		key(KEY_A,false)
		await tick(132)
		check(g.r.plate==0 and g.r.exposures==2,"physical reversal restores A")
		await verify_plan()
		await tap(KEY_E)
		await tap(KEY_E)
		await tick(183)
		check(g.r.plate==1 and g.r.exposures==3,"manual alternative E E restores B")
		await verify_plan()
		check(await go(0,-3.) and await go(2,1.43),"at now-closed pickup")
		check(not await go(2,-1.0,55) and g.actor.position.z>.27,"A opening now physically sealed")
		check(await go(2,1.82),"back away")
	else:check(await go(0,3.) and await go(2,1.82),"step around enlarger")
	await snap("07-darkroom")
	check(await go(0,3.) and await go(2,-4.287),"walk inside B")
	await face(PI*.5)
	await snap("08-link")
	check(await go(0,-3.),"cross to second bay")
	await face(0)
	check(await go(2,-10.283),"enter wet room")
	await snap("09-paper")
	if alternate:
		check(await go(0,3.) and await go(2,-15.414),"approach closed mesh before proof")
		key(KEY_W,true)
		await tap(KEY_SPACE)
		await tick(70)
		key(KEY_W,false)
		check(g.actor.position.z> -16.24 and g.r.moved==0.,"no jump bypass")
		check(await go(2,-13.729),"return to tray")
	check(await go(0,-.88) and await go(2,-13.824),"developer square")
	await tap(KEY_E)
	check(g.r.ready and g.r.soak>0 and g.r.moved==0.,"lower blank paper")
	await tick(91)
	await snap("10-wet")
	check(g.r.rail==0.,"proof precedes entry")
	await tick(111)
	await snap("11-picture")
	await tap(KEY_E)
	await tick(25)
	check(g.focused and absf(g.eye.fov-42.)<.001,"inspect actual print")
	await snap("12-close")
	await tick(51)
	check(g.r.rail==1. and g.r.moved==0. and absf(g.shop.chair.position.x-1.47)<.005,"open rail, chair still on left")
	check(await go(0,3.) and not g.focused,"moving releases close view")
	await face(0,-.043)
	await snap("13-empty")
	check(await go(2,-16.273),"step to threshold")
	await snap("14-before")
	check(await go(2,-18.08),"step part way")
	var first:float=g.r.moved
	var first_x:float=g.shop.chair.position.x
	check(first>.30 and first<.69 and first_x>2.46 and first_x<3.74,"seat linked to feet")
	await tick(59)
	check(g.r.moved==first,"stop walking arrests both bodies")
	await snap("15-moving")
	check(await go(2,-16.245),"walk back through frame")
	check(g.r.moved==0. and g.shop.chair.position.x<1.49 and not g.r.latched,"retreat reverses both bodies")
	await snap("16-retreat")
	check(await go(2,-19.832),"cross studio mark")
	check(g.r.moved==1. and g.r.latched and absf(g.shop.chair.position.x-4.57)<.003 and g.shop.backdrop.position.x==4.5,"photo agrees after crossing")
	check(await go(2,-16.255) and g.r.moved==1.,"safe retreat after latch")
	await snap("17-after")
	if alternate:
		check(await go(0,4.55) and await go(2,-19.96),"visit moved seat")
		check(not await go(2,-22.114,63) and g.actor.position.z> -20.75,"real collision with red seat")
		check(await go(2,-19.61),"back away from seat")
	check(await go(0,1.44),"approach former backdrop")
	check(await go(2,-25.148),"walk through displaced backdrop")
	await face(.238)
	check(g.r.receipt==1. and g.shop.duplicate_print.position.y>1.54,"same exposure rises above the service desk")
	await snap("18-desk")
	await face(PI*.5)
	check(await go(0,-3.828),"turn inside passage")
	await face(0,.212)
	await tick(60)
	await snap("19-door")
	check(g.r.door==1. and not g.r.finished,"door opens; must still leave")
	check(await go(2,-29.46) and not g.r.finished,"continue to the actual bend behind shutter")
	await face(.756)
	await snap("19-bend")
	await face(PI*.5)
	check(await go(0,-7.506) and g.r.finished,"walk the left return and physically cross exit")
	await tick(4)
	await snap("20-exit")
	check(g.sound.hits[7]==1 and g.sound.hits[2]==1 and g.sound.hits[3]==g.r.exposures+1,"audio events fire once")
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
	check(g.r.plate==0 and not g.r.ready and g.actor.is_on_floor() and g.rig.hands.visible,"restart through normal action")
	print("IMPRINT_ROUTE pad=",pad," reverse=",alternate," ",checks," checks, ",err," failures")
	g.pause_game(true)
	g._release()
	# In --fixed-fps mode a handful of physics ticks can finish inside an audio
	# buffer. Let the real mixer retire its last playback before the test exits.
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+185
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
