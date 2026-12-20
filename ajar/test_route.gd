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
var overlaps:=0
var stride:=false
var bridge:=false
var travelled:=0.
var away:=0
var min_height:=0.
var trace:=Vector3.ZERO
var sample_count:=0
var max_stride:=0.
var proofdir:=""
const Door:=preload("res://ajar/latch.gd")
var text_overflow:=0

func _initialize()->void:
	call_deferred("play")

func check(ok:bool,desc:String)->void:
	checks+=1
	if ok:
		print("OK ",desc)
	else:
		err+=1
		print("FAIL ",desc," pos=",g.actor.position," yaw=",g.yaw," t=",g.age," door=",g.r.leaf," stop=",g.r.stop," return=",g.r.screen," other=",g.r.other," prompt=",g.head.text)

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
	if bridge and not id in ["Ca","Cb","O","P"]:return
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	if picture.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"capture "+id)
	print("FRAME ",id," ",picture.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," leaf=",g.r.leaf," rear=",g.r.other," slide=",g.r.stir)

func contact()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	min_height=minf(min_height,p.y)
	if absf(p.x)>3.106 or p.z>6.72 or p.z< -23.64:away+=1
	var dd:=Vector2(p.x-trace.x,p.z-trace.z).length()
	travelled+=dd
	max_stride=maxf(max_stride,dd)
	trace=p
	sample_count+=1
	if sample_count%5==0:
		for line in [g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-44.:text_overflow+=1
	# Independently measure whether a moving body ever overlaps an upright
	# actor. Does not use the game's proposed-motion veto.
	for entry in [[g.hall.door,1.],[g.hall.screen,1.],[g.hall.twin,-1.]]:
		var local:Vector3=entry[0].to_local(p)
		var dx:float=local.x*entry[1]
		var dist:=Vector2(dx-clampf(dx,0.,1.94),local.z-clampf(local.z,-.049,.049)).length()
		if dist<.291:overlaps+=1

func check_shapes(tag:String)->void:
	await tick(2)
	var world:PhysicsDirectSpaceState3D=g.actor.get_world_3d().direct_space_state
	var query:=PhysicsPointQueryParameters3D.new()
	var mismatch:=0
	var tested:=0
	for entry in [[g.hall.door,1.],[g.hall.screen,1.],[g.hall.twin,-1.]]:
		for d in [.15,.61,1.211,1.858]:
			for offset in [-.18,-.024,.0,.024,.18]:
				var hit:=false
				query.position=entry[0].to_global(Vector3(d*entry[1],1.267,offset))
				for h in world.intersect_point(query):
					if h.collider==entry[0]:hit=true
				if hit!=(absf(offset)<.049):mismatch+=1
				tested+=1
	for body in [g.hall.wood,g.hall.copy]:
		for d in [-.264,-.18,.0,.17,.261]:
			query.position=body.to_global(Vector3(.13,.15,d))
			var hit:=false
			for h in world.intersect_point(query):
				if h.collider==body:hit=true
			if hit!=(absf(d)<.226 and body.visible):mismatch+=1
			tested+=1
	check(mismatch==0,"%s: %d points on moving leaves, stops and clear floor"%[tag,tested])

func hall_lane(x:float,forward:bool)->void:
	check(await go(0,x),"take the laundry island lane %s"%x)
	check(await go(2,-8.591 if forward else -2.253),"follow the island %s"%forward)
	check(await go(0,.0 if forward else .46),"rejoin in front of the same frame")

func repeated()->void:
	await face(.0,-.11)
	check(await go(2,-10.97),"walk to the counterpart room")
	await snap("D")
	check(g.r.closures==1 and g.r.other==0. and not g.r.finished,"release leads to second bedroom, never the exit")
	if alternate:
		await face(0.)
		check(not await go(2,-17.33,169) and g.actor.position.z>-16.343,"actual closed opposite leaf blocks player")
		await tap(KEY_SPACE)
		await tick(44)
		check(g.actor.position.z> -16.343 and g.r.other==0.,"jumping cannot bypass the far door")
	await face(.0,-.163)
	check(await go(2,-13.83) and await go(0,.63),"walk up to second setting")
	await face(-.536,-.677)
	await snap("E")
	if alternate:
		await tap(KEY_SPACE)
		await tick(8)
		await tap(KEY_E)
		check(g.r.stop==Door.ON_MARK,"cannot pick the block out of the air")
		await tick(41)
	await tap(KEY_E)
	await tick(18)
	check(g.r.stop==Door.IN_HAND and g.hall.in_hand.visible and not g.hall.wood.visible,"left hand actually carries the block")
	await snap("F")
	await check_shapes("held object")
	if alternate:
		await tap(KEY_B)
		check(g.hall.in_wrist.visible and not g.hall.in_hand.visible and g.rig.figure.visible,"wood follows visible worker wrist")
		await tap(KEY_B)
		await tap(KEY_E)
		check(g.r.stop==Door.ON_MARK and g.hall.wood.visible,"can set it back on its own mark")
		await tap(KEY_E)
	await face(PI,-.072)
	check(await go(2,-8.564),"walk back through the same gate")
	await tap(KEY_E)
	check(g.r.stop==Door.IN_HAND and not g.hall.wood.visible,"no remote prop or arbitrary drop in corridor")
	await hall_lane(1.775,false)
	await snap("G")
	if alternate:
		check(await go(2,-1.01),"stand inside the sweep")
		await tap(KEY_E)
		await tick(54)
		check(g.r.leaf>0. and g.r.leaf<Door.FULL and g.r.stalled,"player body catches opening leaf without being pushed")
		await check_shapes("stalled at the capsule")
		check(await go(2,-2.246),"back away from swing")
	else:await tap(KEY_E)
	await tick(49)
	check(g.r.leaf==Door.FULL and not g.r.stalled,"door clears pull position")
	if alternate:
		await face(PI,-.57)
		check(await go(2,-1.265) and await go(0,-.197),"stand on the painted pocket")
		await tap(KEY_E)
		check(g.r.stop==Door.IN_HAND and not g.hall.wood.visible,"placement cannot intersect the carrier")
		check(await go(0,.46) and await go(2,-2.249),"step off the three stripes")
	await face(2.583,-.86)
	await snap("H")
	await tap(KEY_E)
	await tick(19)
	check(g.r.stop==Door.IN_JAMB and g.r.seated and g.r.leaf==Door.HELD,"contact with wood, not an invisible countdown")
	await check_shapes("braced")
	await snap("I")

func exercise_return()->void:
	await tap(KEY_E)
	await face(PI,-.2)
	await tick(62)
	check(g.r.stop==Door.IN_HAND and g.r.leaf==0. and g.r.closures==2,"retrieval safely closes; player still in control")
	await check_shapes("withdrawn from the hall")
	await tap(KEY_E)
	await tick(48)
	await tap(KEY_E)
	await tick(18)
	check(g.r.seated,"replace the stop without restarting")
	check(await go(2,1.251),"revisit the original clock and desk around held stop")
	await face(.0,-.093)
	check(await go(2,-2.251) and g.r.seated and g.r.closures==2,"walk back between the solid door and the jamb")
	await hall_lane(-1.961,true)
	check(await go(2,-12.027),"return to the second room after re-propping")
	await tick(139)
	check(g.r.met and not g.r.finished,"meeting the second stop alone does not end play")
	await face(PI,-.117)
	check(await go(2,-8.58),"walk back before the final exit")
	await hall_lane(1.774,false)
	check(await go(2,-1.087),"return to the moving arc after the second catch")
	await tap(KEY_E)
	await tick(99)
	check(g.r.stalled and g.r.stop==Door.IN_HAND and g.r.leaf>0. and g.r.met and g.r.other==Door.HELD,"recovering the stop does not release the opposite door before the real click")
	await check_shapes("late swing arrest")
	check(await go(2,-2.247),"step clear and allow a real latch on the near side")
	await tick(209)
	check(g.r.other==0. and not g.r.met and not g.r.reveal,"late withdrawal also closes the far leaf, never traps anyone")
	await check_shapes("both leaves closed")
	await tap(KEY_E)
	await tick(48)
	await tap(KEY_E)
	await tick(18)
	check(g.r.seated and g.r.braces==3,"reopen both without a checkpoint")

func transit()->void:
	await face(.0,-.133)
	await hall_lane(-1.931,true)
	check(g.r.other==0. and g.r.seated,"other door stays hidden until the open sightline")
	if stride:
		check(await go(2,-14.871) and await go(0,-.48) and await go(2,-22.771),"no waiting to cross at walking speed")
	else:
		check(await go(2,-10.97),"return to the same view, now braced")
		await snap("J")
		check(await go(2,-13.731),"approach the opening leaf")
		await face(.0,-.293)
		await snap("K")
		check(await go(2,-14.596),"see the floor as the entrance opens")
		await tick(8)
		await snap("L")
		await tick(59)
		check(g.r.met and g.r.other==Door.HELD and g.r.other_stop.is_equal_approx(Door.mark(true)),"second matching block has caught the other leaf")
		await check_shapes("two stops, two leaves")
		await snap("M")
		check(await go(0,-.496) and await go(2,-16.414),"move right up to the second seam")
		await face(-.365,-.655)
		await snap("N")
		await face(.0,-.091)
		check(await go(2,-18.962) and not g.r.finished,"second physical stop may be inspected from either side")
		await snap("O")
		check(await go(2,-20.692) and not g.r.finished,"former dead end is accessible before the true exit")
		await face(.0,-.041)
		await snap("P")
		check(await go(2,-22.771),"cross the real handover threshold")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	stride=args.has("--stride")
	bridge=args.has("--bridge")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	prefix="low" if args.has("--ajar-low") else "high"
	no_hud=photos and args.has("--no-hud-proof")
	if no_hud:prefix="world-"+prefix
	if bridge:prefix="seam-"+prefix
	proofdir=OS.get_environment("AJAR_QA").path_join(prefix)
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	if not args.has("--ajar-test") or change_scene_to_file("res://ajar/dorm.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	if no_hud:g.head.get_parent().visible=false
	await tick(11)
	trace=g.actor.position
	physics_frame.connect(contact)
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"grounded, worker hands and current eye")
	check(g.quality.low==args.has("--ajar-low"),"requested quality")
	print("GEOMETRY pieces=",g.hall.box_count," rods=",g.hall.cylinders," batches=",g.hall.batches," colliders=",g.hall.colliders," scale=",root.scaling_3d_scale)
	await snap("A")
	await check_shapes("closed")
	await tap(KEY_E)
	check(g.r.pulls==0,"remote input denied")
	await face(-.186,-.123)
	check(absf(g.yaw+.186)<.015 and absf(g.pitch+.123)<.015,"real look vectors")
	await face(0,-.111)
	await tap(KEY_F)
	check(g.rig.beam.visible,"flashlight")
	await tap(KEY_F)
	await tap(KEY_B)
	check(g.rig.figure.visible and not g.rig.hands.visible,"actual worker in shoulder view")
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
	check(g.paused and stuck.is_equal_approx(g.actor.position),"pause/focus stops movement")
	var language:bool=g.english
	await tap(KEY_F3)
	check(g.english!=language and g.hall.english==g.english,"language and signs")
	await tap(KEY_F3)
	await tap(KEY_ESCAPE)
	key(KEY_W,false)
	if alternate:
		check(not await go(2,-.73,143) and g.actor.position.z>.332,"solid first door before any interaction")
		# Ask for the door while still touching the push side.
		check(g.r.target(g.actor.position,true)==Door.PULL,"handle works even at capsule contact")
	else:check(await go(2,1.451),"approach first spring door")
	await snap("B")
	await tap(KEY_E)
	await tick(48)
	check(g.r.leaf==Door.FULL and not g.r.visited and g.r.screen==0.,"only the near door opens")
	await check_shapes("full swing")
	await snap("C")
	check(await go(2,-2.249),"clear actual seam")
	if not stride and not pad:
		await face(PI,-.204)
		check(g.r.first_swing(g.actor.position) and g.r.screen==0. and g.r.closures==0 and g.sound.hits[3]==0,"warning only during the first actual unlatched swing")
		await snap("Ca")
		await tick(43)
		check(not g.r.first_swing(g.actor.position) and g.r.leaf==0. and g.r.screen>0. and g.r.closures==1 and g.sound.hits[3]==1,"audible latch and repeat release only after the closed seam")
		await snap("Cb")
		await face(0.,-.111)
	if alternate:
		await face(PI,-.113)
		await tick(59)
		check(g.r.closures==1 and g.r.screen>0.,"real click released the repeat")
		await face(0.,-.091)
	await hall_lane(-1.955,true)
	check(g.r.screen==Door.FULL and g.r.leaf==0.,"initial closure opens the way to the repeat")
	await repeated()
	if alternate:await exercise_return()
	await transit()
	check(g.r.finished and g.r.met and g.r.seated,"the two doors remain open at exit")
	check(g.sound.hits[3]==g.r.closures and g.sound.hits[1]==g.r.pulls and g.sound.hits[8]==g.r.steps and g.sound.hits[9]==1,"one latch per closure, cues agree with movements")
	check(overlaps==0,"no swept leaf intersected the player")
	check(away==0 and min_height>-.08 and max_stride<.069,"no transport or floor escape")
	check(text_overflow==0,"HUD fits active viewport")
	print("RUN metres=",travelled," age=",g.age," samples=",sample_count," maxstep=",max_stride," lowest=",min_height," overflow=",text_overflow," overlaps=",overlaps," audio=",g.sound.hits)
	physics_frame.disconnect(contact)
	if not g.r.finished:
		g._release()
		quit(1);return
	key(KEY_R,true)
	await scene_changed
	g=current_scene
	key(KEY_R,false)
	await tick(6)
	check(not g.r.visited and g.r.closures==0 and g.r.stop==Door.ON_MARK and g.r.leaf==0. and g.r.other==0. and g.actor.is_on_floor() and g.rig.hands.visible,"restart through normal action")
	if args.has("--return-menu") and DisplayServer.get_name()=="headless":
		await tap(KEY_ESCAPE)
		check(g.paused,"pause through actual normal input before returning")
		key(KEY_Q,true)
		await scene_changed
		key(KEY_Q,false)
		if current_scene.scene_file_path!="res://office.tscn":
			printerr("FAIL no office return")
			err+=1
		else:
			print("OK actual return to ",current_scene.scene_file_path)
			checks+=1
	else:
		g.pause_game(true)
		g._release()
	print("AJAR_ROUTE pad=",pad," reverse=",alternate," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+185
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
