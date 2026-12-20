extends SceneTree
## Use real game scene, keyboard/mouse or gamepad events, and regular floor physics.
## No writes to the actor transform, collision, scene state or rule variables.
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_SHIFT:JOY_BUTTON_LEFT_SHOULDER,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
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
var crosses:=0
var travelled:=0.
var away:=0
var min_height:=0.
var trace:=Vector3.ZERO
var sample_count:=0
var max_stride:=0.
var proofdir:=""
const R:=preload("res://secondshift/relay.gd")
var text_overflow:=0
var slowest:=0.
var tape0:=0.
var caught:=0
var min_tape:=false
var audit_lamp:=false
var gate_test:=false
var plank_low:=1e3
var low_visual:=1e3
var high_visual:=-1e3
var low_body:=1e3
var high_body:=-1e3
var guard_samples:=0
var contact_only:=0
var passed_sign:=0
var stray:=0
var min_dist:=1e3
var barrier:CollisionShape3D
func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.position=Vector2i(-16384,-16384)
	call_deferred("play")

func check(ok:bool,desc:String)->void:
	checks+=1
	if ok:
		print("OK ",desc)
	else:
		err+=1
		print("FAIL ",desc," pos=",g.actor.position," yaw=",g.yaw," t=",g.age," stage=",g.r.stage," held=",g.r.press_time," play=",g.r.playing," tape=",g.r.tape," lift=",g.r.lift," prompt=",g.head.text)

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

func capture(id:String)->void:
	if not photos:return
	await RenderingServer.frame_post_draw
	if audit_lamp and id not in ["M","N","O","P","Q"]:return
	var picture:=root.get_texture().get_image()
	if picture.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"capture "+id)
	print("FRAME ",id," ",picture.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," gate=",g.r.lift," replay=",g.r.elapsed," printed=",g.r.stamped," yaw=",g.yaw," pitch=",g.pitch)

func find_sill()->void:
	# Offline rows store three 4-float matrix rows followed by RGBA.
	# For our axis-aligned gate, the minimum corner is the Y origin
	# minus half the sum of the absolute Y terms, for every real bar.
	var door:AnimatableBody3D=g.hall.gates[1]
	barrier=door.find_children("*","CollisionShape3D",true,false)[0]
	for mesh:MultiMeshInstance3D in door.find_children("*","MultiMeshInstance3D",true,false):
		check(mesh.multimesh.mesh is BoxMesh and mesh.transform==Transform3D.IDENTITY,"gate uses packed box basis")
		var rows:PackedFloat32Array=mesh.get_meta("stock")
		for j in mesh.multimesh.instance_count:
			var o:=j*16+4
			plank_low=minf(plank_low,rows[o+3]-.5*(absf(rows[o])+absf(rows[o+1])+absf(rows[o+2])))
	check(plank_low>.0 and plank_low<.003 and not barrier.disabled,"actual bottom rail and enabled box")

func scan()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	min_height=minf(min_height,p.y)
	var ds:=Vector2(p.x-trace.x,p.z-trace.z).length()
	travelled+=ds
	max_stride=maxf(max_stride,ds)
	trace=p
	sample_count+=1
	if absf(p.x)>8.19 or p.z>11.36 or p.z< -28.491:away+=1
	for i in 2:
		var delta:Vector3=p-R.PORT[i]
		if absf(delta.z)<.33:
			crosses+=1
			if g.hall.gates[i].position.y<p.y+1.774 or absf(delta.x)>1.252:overlaps+=1
		if absf(g.hall.gates[i].position.y-g.r.lift[i])>.00009:overlaps+=1
	if gate_test:
		if g.r.stage==1 and not g.r.caught:
			var actual:float=barrier.global_position.y-.5*barrier.shape.size.y
			var visual:float=plank_low+g.hall.gates[1].global_position.y
			var gap:float=p.z-R.PORT[1].z
			guard_samples+=1
			low_visual=minf(low_visual,visual)
			high_visual=maxf(high_visual,visual)
			low_body=minf(low_body,actual)
			high_body=maxf(high_body,actual)
			min_dist=minf(min_dist,gap)
			if g.hall.release_lamp or barrier.disabled or gap<.396 or absf(visual-actual)>.003: stray+=1
			if g.r.depth[1]>.996 and g.r.sole[1]>.996:contact_only+=1
		else:
			if not g.hall.release_lamp:stray+=1
			else:passed_sign+=1
	if g.r.stamped>0. and p.z>R.PORT[1].z:caught+=1
	if sample_count%6==0:
		for line in [g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-44.:text_overflow+=1

func closed()->void:
	await face(.0,-.096)
	await tap(KEY_E)
	check(not g.r.recording,"cannot record away from the desk")
	check(await go(0,1.68),"approach without tape")
	check(not await go(2,-1.314,156) and g.actor.position.z>.38,"solid first grille")
	key(KEY_W,true)
	await tap(KEY_SPACE)
	await tick(46)
	key(KEY_W,false)
	check(g.r.stage==0 and g.actor.position.z>.38,"jump cannot tunnel")
	check(await go(2,5.18) and await go(0,-1.52),"back to the starter position")

func get_tape(i:int)->void:
	var desk:Vector3=R.DESK[i]
	await face(0.,-.13)
	check(await go(0,desk.x) and await go(2,desk.z+1.588,325),"approach "+str(i))
	check(g.r.stage==i and g.actor.is_on_floor() and g.r.at_board(g.actor.position),"front bay")
	if alternate:
		await tap(KEY_E)
		check(g.r.tape[i]==.0 and g.r.notice=="short","tap does not become a hold")
		key(KEY_E,true)
		await tick(39)
		await tap(KEY_ESCAPE)
		key(KEY_E,false)
		await tick(11)
		await tap(KEY_ESCAPE)
		check(not g.r.recording and not g.r.playing and g.r.tape[i]==.0,"pause cancels pending press")
		key(KEY_E,true)
		await tick(7)
		await tap(KEY_SPACE)
		key(KEY_E,false)
		await tick(48)
		check(g.r.tape[i]==.0 and g.actor.is_on_floor(),"jump cancels pending press")
	await capture("B" if i==0 else "J")
	var n:=144 if min_tape else (178 if i==0 else 217)
	key(KEY_E,true)
	await tick(75)
	check(g.r.recording and g.r.depth[i]>.997 and g.hall.levers[i].rotation.x>.943 and g.hall.gates[i].position.y<.001,"physical lever and local proof only")
	check(g.hall.ready_tint[i]==.0,"do not light ready before the detent")
	await capture("C" if i==0 else "K")
	await tick(n-75)
	check(g.hall.ready_tint[i]==1.,"ready just at or after 2.40 seconds")
	var actual:float=g.r.press_time
	key(KEY_E,false)
	await tick(39)
	check(absf(actual-g.r.tape[i])<.0001 and g.r.tape[i]>=2.4 and g.r.preview>.93 and g.r.depth[i]<.001,"exact hold and mini test")
	check(g.hall.seconds[i].text==R.duration(actual) and g.hall.samples[i].position.y>1.61,"needle reads stored time")
	await capture("D" if i==0 else "L")
	if i==0:tape0=actual
	if photos and i==0:
		await face(-1.861,-.436)
		await capture("D1")
		await face(.0,-.099)
	var pos:=R.marker(i)
	check(await go(2,pos.z) and await go(0,pos.x),"walk to the ring")
	await face(.0,-.098)
	if i==1:gate_test=true
	await capture("E" if i==0 else "M")
	check(g.r.at_mark(g.actor.position),"ring in reach")
	if alternate:
		await tap(KEY_E)
		await tick(n+53)
		check(g.r.failed and not g.r.playing and g.r.stamped==.0 and g.r.lift[i]<.001,"miss without plate; no print")
		check(absf(g.r.tape[i]-actual)<.000001 and g.r.ready(g.actor.position,true),"same take reusable")
		if i==1:
			await tap(KEY_E)
			check(await go(2,R.weight(1).z),"test return spring")
			key(KEY_W,true)
			await tick(47)
			key(KEY_W,false)
			check(g.r.stage==1 and g.hall.gates[1].position.y<.77 and g.actor.position.z> -16.599,"B pilot physically blocks approach")
			await tick(n+12)
			check(g.r.failed and g.r.stamped==.0,"leaving the footplate too early is recoverable")
			check(await go(2,pos.z),"return to playback ring")

func route(i:int)->void:
	var port:Vector3=R.PORT[i]
	var pos:=R.weight(i)
	await face(.0,-.322)
	await tap(KEY_E)
	await tick(16)
	check(g.r.playing and g.r.depth[i]>.94 and g.hall.shoes[i].visible and g.r.lift[i]<=R.PILOT,"actual replay at station "+str(i))
	if alternate:
		var t:float=g.r.elapsed
		var lift:float=g.r.lift[i]
		key(KEY_ESCAPE,true)
		await tick(11)
		check(g.paused and g.r.elapsed==t and g.r.lift[i]==lift,"pause freezes replay and real grate")
		key(KEY_ESCAPE,false)
		await tap(KEY_ESCAPE)
	if photos:
		await face(.881*(1-2*i),-.093)
		await capture("F" if i==0 else "N")
		await face(.0,-.326)
	check(await go(2,pos.z),"stand on brass tread")
	await tick(14)
	check(g.r.on_plate and g.r.sole[i]>.969 and g.hall.plates[i].position.y<-.046,"tread depressed")
	if i==1:
		check(g.r.lift[1]<=R.PILOT and not g.r.caught,"B still at pilot with replay held")
		check(not g.hall.release_lamp and g.r.depth[1]>.99 and g.r.sole[1]>.99,"B contacts green but permission not granted")
	if photos:await face(.0,.327)
	await capture("G" if i==0 else "O")
	await face(-PI*.5 if stride and i==1 else .0,.013)
	for k in 452:
		if g.r.lift[i]>=R.HIGH-.01:break
		await physics_frame
	check(g.hall.gates[i].position.y>=R.HIGH-.01,"open physical gate "+str(i))
	if i==1:
		check(g.r.stamped==g.r.tape[1] and g.hall.props.Counter.text==R.duration(g.r.tape[1]) and g.actor.position.z>port.z,"actual second time on exit before arrival")
		check(g.hall.release_lamp,"B frame after release")
		await capture("P")
		await tick(58)
		check(g.r.tail>.99 and g.hall.props.Slip.visible,"printed ticket remains")
	else:await capture("H")
	check(await go(2,port.z),"in aperture")
	if not photos:
		await tick(191)
		await tap(KEY_SPACE)
		await tick(49)
		check(g.r.stage==i and g.r.lift[i]>3. and g.actor.is_on_floor(),"no pinching on expiry or jump")
	check(await go(2,port.z-2.14),"walk past opening")
	check(g.r.stage==i+1 and absf(g.r.tape[0]-tape0)<.000001,"step through, previous time preserved")
	if i==0:
		await face(.0,.157)
		check(await go(2,-4.138),"walk onto central court")
		await capture("I")
	else:
		await tick(16)
		if not stride:
			await face(.0,-.119)
			await capture("Q")
		check(g.r.saw_stamp!=stride,"only credit visible counter")
		check(await go(0,R.EXIT.x),"walk around press")
		await face(0.,-.09)
		await capture("R")
		check(await go(2,R.EXIT.z-.088),"walk through exit")
		await tick(3)
		await capture("S")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	stride=args.has("--stride")
	min_tape=args.has("--minimum")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	prefix="low" if args.has("--shift-low") else "high"
	no_hud=photos and args.has("--no-hud-proof")
	if no_hud:prefix="world-"+prefix
	if args.has("--final"):prefix="final-"+prefix
	audit_lamp=args.has("--lamp")
	if audit_lamp:prefix="lamp-"+prefix
	proofdir=OS.get_environment("SHIFT_QA").path_join(prefix)
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	var before:=Time.get_ticks_usec()
	if not args.has("--shift-test") or change_scene_to_file("res://secondshift/gym.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	print("SHIFT_TIMING scene-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	if no_hud:g.head.get_parent().visible=false
	for step in 7:
		if g.actor.is_on_floor():break
		await physics_frame
	print("SHIFT_TIMING grounded-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	await tick(23)
	trace=g.actor.position
	find_sill()
	physics_frame.connect(scan)
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"ground, hands and current eye")
	check(g.quality.low==args.has("--shift-low"),"requested quality")
	print("GEOMETRY ",g.hall.statistics," packed floats=",g.hall.fit," scale=",root.scaling_3d_scale)
	print("SHIFT_BOOT first-floor-ms=",Time.get_ticks_msec()," at-frame=",Engine.get_physics_frames())
	await capture("A")
	if not photos:
		await tap(KEY_SPACE)
		await tick(6)
		check(g.actor.position.y>.31,"real floor jump")
		await tick(42)
		await tap(KEY_B)
		await tap(KEY_F)
		check(g.rig.figure.visible and g.rig.beam.visible,"uniform and personal flashlight")
		await tap(KEY_B)
		await tap(KEY_F)
		if not pad:g._lost_focus()
		else:await tap(KEY_ESCAPE)
		var a:float=g.age
		await tick(8)
		check(g.paused and g.age==a,"pause / focus stop simulation")
		var language:bool=g.english
		await tap(KEY_F3)
		check(language!=g.english and g.hall.english==g.english,"world and HUD language")
		await tap(KEY_F3)
		await tap(KEY_ESCAPE)
		await tap(KEY_F1)
		check(g.simple and g.head.text=="" and g.sub.text=="","world-only hint toggle")
		await tap(KEY_F1)
	if alternate:await closed()
	for i in 2:
		await get_tape(i)
		await route(i)
		if g.r.stage!=i+1:break
	check(g.r.finished and g.r.stage==2,"complete")
	check(away==0 and overlaps==0 and min_height>-.08 and max_stride<.084 and crosses>12 and caught>0,"floor, threshold, stamp and continuous travel")
	check(text_overflow==0,"HUD fits")
	check(guard_samples>120 and contact_only>40 and passed_sign>41 and stray==0,"no premature B clearance")
	check(high_visual<.712 and high_body<.710 and low_body>-.003 and high_body> .70 and min_dist>.396,"M through spring return physically blocked")
	print("SHIFT_GATE_B samples=",guard_samples," both_waiting=",contact_only," allowed=",passed_sign," stray=",stray," visual=",low_visual,"..",high_visual," solid=",low_body,"..",high_body," player=",g.actor.get_child(0).shape.height," nearest=",min_dist)
	check(g.sound.hits[10]==1 and g.sound.hits[11]==1,"one exit stamp and return catch")
	if photos:
		check(g.sound.channels.size()==13 and g.sound.count>=16,"actual spatial players")
		for ch in g.sound.channels:check(not ch.playing and not ch.stream_paused,"released "+str(ch.name))
	print("RUN metres=",travelled," age=",g.age," frames=",sample_count," maxstep=",max_stride," lowest=",min_height," overflow=",text_overflow," overlaps=",overlaps," audio=",g.sound.hits," crossing=",crosses," tape=",g.r.tape," early_stamp=",caught," calls=",g.sound.count)
	physics_frame.disconnect(scan)
	if g.r.finished:
		key(KEY_R,true)
		await scene_changed
		g=current_scene
		key(KEY_R,false)
		await tick(9)
		check(g.r.stage==0 and g.r.tape[0]==.0 and g.r.stamped==.0 and g.actor.is_on_floor() and g.rig.hands.visible,"restart through normal action")
	else:err+=1
	if args.has("--exit"):
		await tap(KEY_ESCAPE)
		if not g.paused:quit(5);return
		key(KEY_Q,true)
		await scene_changed
		key(KEY_Q,false)
		await tick(14)
		var restored:bool=current_scene.scene_file_path=="res://office.tscn" and absf(root.scaling_3d_scale-1.)<.0001
		print("SHIFT_TITLE scene=",current_scene.scene_file_path," scale=",root.scaling_3d_scale," restored=",restored)
		checks+=1
		if not restored:err+=1
	else:
		g.pause_game(true)
		g._release()
	print("SHIFT_ROUTE pad=",pad," reverse=",alternate," stride=",stride," min=",min_tape," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+157
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)