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
const R:=preload("res://coldaisle/caster.gd")
var all_brake:=false
var coasting:=false
var drift:=0
var worst:=.0
var subset:=false
var text_overflow:=0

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
		print("FAIL ",desc," pos=",g.actor.position," yaw=",g.yaw," t=",g.age," travel=",g.r.s," lane=",g.r.x," gates=",g.r.clear," alert=",g.r.bad," grip=",g.r.grip," gate=",g.r.doors," prompt=",g.head.text)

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
	if not photos or (subset and not id in ["A","B","H","I","L","N","O"]):return
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	if picture.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"capture "+id)
	print("FRAME ",id," ",picture.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," cart=",g.r.centre()," gate=",g.r.doors," replay=",g.r.replayed_turns," yaw=",g.yaw," pitch=",g.pitch)

func scan()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	min_height=minf(min_height,p.y)
	var ds:=Vector2(p.x-trace.x,p.z-trace.z).length()
	travelled+=ds
	max_stride=maxf(max_stride,ds)
	trace=p
	sample_count+=1
	if absf(p.x)>2.23 or p.z>5.29 or p.z< -35.18:away+=1
	if g.r.grip and not g.r.settling:
		var d:float=g.r.hand().distance_to(p)
		worst=maxf(worst,d)
		if d>.052:drift+=1
	for i in 2:
		if not g.r.ready(i) and -p.z>R.GATES[i]-.274:overlaps+=1
		if absf(p.z+R.GATES[i])<.611:crosses+=1
	if sample_count%6==0:
		for line in [g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-44.:text_overflow+=1

func steer(x:float)->void:
	var d:=signf(x-g.r.x)
	var k:=KEY_D if d>0. else KEY_A
	if absf(x-g.r.x)<.085:return
	key(k,true)
	for i in 155:
		if (x-g.r.x)*d<=.154:break
		await physics_frame
	key(k,false)
	await tick(16)
	check(absf(g.r.x-x)<.088,"steer to %.2f"%x)

func advance(at:float,maximum:=561)->void:
	var k:=KEY_W if at>=g.r.s else KEY_S
	var d:=1. if k==KEY_W else -1.
	key(k,true)
	for i in maximum:
		if d*(at-g.r.s)<=.018 or g.r.parked:break
		await physics_frame
	key(k,false)

func approach()->void:
	await face(0.,-.286)
	await capture("A")
	if alternate and not photos:
		await tap(KEY_E)
		check(not g.r.grip,"remote grab cannot bypass approach")
		await face(0.,0.)
		check(await go(0,1.56),"walk to the shutter unassisted")
		check(not await go(2,-11.37,241) and g.actor.position.z>-10.21,"actual grille blocks walking")
		key(KEY_W,true)
		await tap(KEY_SPACE)
		await tick(46)
		key(KEY_W,false)
		check(g.actor.position.z> -10.21 and g.r.clear==0,"no jumping under idle grille")
		check(await go(2,1.51,261) and await go(0,.0),"return around cart and reach handle")
		await face(0.,-.286)
	else:check(await go(2,1.51),"walk up behind cart")
	await tap(KEY_E)
	await tick(14)
	check(g.r.grip and not g.r.settling and g.hall.grip.visible and not g.rig.hands.visible,"take hold and join without a warp")
	await face(.0,-.452)
	await capture("B")

func adverse()->void:
	await face(.0,-.278)
	await advance(4.056 if coasting else 3.017)
	if coasting:
		var released:float=g.r.s
		await tap(KEY_E)
		await tick(95)
		check(not g.r.grip and g.r.s>released+.8 and g.r.bad,"released cart coasts into the first seam")
		check(await go(2,g.r.hand().z+.229),"walk after coasting cart")
		await tap(KEY_E)
		await tick(15)
		check(g.r.grip and not g.r.settling,"retake stopped cart")
	else:
		key(KEY_W,true)
		for i in 105:
			if g.r.bad:break
			await physics_frame
		await tick(9)
		await capture("C")
		key(KEY_W,false)
		await tick(23)
	check(g.r.clear==0 and g.r.bad and g.r.drops==1 and g.r.doors[0]<-.98 and g.hall.gates[0].position.y<.018,"one audible impact and a lowered physical grille")
	await capture("D")
	var old_s:float=g.r.s
	key(KEY_W,true)
	await tick(24)
	key(KEY_W,false)
	check(absf(g.r.s-old_s)<.001 and g.r.drops==1,"pushing against alarm cannot skip it or retrigger endlessly")
	await advance(3.213)
	await tick(43)
	check(not g.r.bad and absf(g.r.doors[0])<.002 and g.r.s+R.FORE<R.BACK[0],"normal backward input clears brass marker")
	await capture("E")

func pass_doors()->void:
	for i in 2:
		var brake:=all_brake or (alternate and i==1)
		if i==1 and subset:
			await face(-.675,-.167)
			await capture('H')
		if brake:
			await advance(R.BACK[i]-.872)
			key(KEY_SHIFT,true)
		else:await steer(R.PAD[i])
		await face(.0,-.35)
		await advance(R.SEAM[i][0]+.1)
		if i==0 or not subset:await capture("F" if i==0 else "H")
		check(g.r.clear==i and not g.r.bad and g.r.crossed[i]==1,"first stone joint, gate %d stays closed"%(i+1))
		if not photos and i==0:
			var was:float=g.r.s
			var deg:float=g.r.spin
			await tap(KEY_ESCAPE)
			await tick(9)
			check(g.paused and g.r.s==was and g.r.spin==deg and g.r.grip,"pause preserves mid-seam assembly")
			await tap(KEY_ESCAPE)
			if brake:key(KEY_SHIFT,true)
		await advance(R.SEAM[i][2]+.244)
		key(KEY_SHIFT,false)
		await tick(21)
		check(not g.r.bad and g.r.clear==i+1 and g.r.crossed[i]==7,"three separate quiet crossings, latch %d"%(i+1))
		await capture("G" if i==0 else "I")
		await advance(R.GATES[i]+1.37)
		key(KEY_SHIFT,true)
		await tick(28)
		key(KEY_SHIFT,false)
		check(g.r.ready(i) and g.hall.gates[i].position.y>2.74 and -g.actor.position.z>R.GATES[i],"body followed through opening %d"%(i+1))
		if i==0 and not photos:
			await tap(KEY_SPACE)
			await tick(4)
			check(not g.r.grip and g.actor.is_on_floor() and g.rig.hands.visible,"space disengages brake, not airborne while holding")
			await tap(KEY_E)
			await tick(11)
			check(g.r.grip,"retake between gates")

func dock()->void:
	if alternate:
		await steer(1.06)
		await advance(R.HOME-.9,135)
		check(g.r.jam>.0 and absf(g.r.x-1.06)<.089 and not g.r.parked,"wrong lateral approach stopped by guide rail")
	await steer(.0)
	await face(.0,-.252)
	if alternate:
		key(KEY_W,true)
		for j in 134:
			if g.r.misfeeds>0:break
			await physics_frame
		key(KEY_W,false)
		await tick(49)
		check(g.r.misfeeds==1 and g.r.s<R.HOME-.645,"fast roll rebounds: no restart, no body displacement")
		await capture("J")
	else:await advance(26.03)
	key(KEY_SHIFT,true)
	await advance(R.HOME+.13,351)
	key(KEY_SHIFT,false)
	await tick(3)
	check(g.r.parked and not g.r.grip and g.rig.hands.visible,"slow push locks axle; hands free")
	var spin:float=g.r.spin
	if stride:
		await face(-PI*.5,.0)
		await tick(267)
	else:
		await face(.0,-.004)
		await capture("K")
		await tick(49)
		await capture("L")
		await tick(43)
		await capture("M")
		await tick(31)
		await capture("N")
		if subset:
			check(await go(0,1.913),"step right while the detached wheel is still turning")
			await face(.698,-.316)
			var was:float=g.r.spare
			await tick(5)
			await capture("O")
			check(absf(g.r.spare-was)>.022 and absf(g.r.spin-spin)<.00001,"stationary attached tyre and moving detached tyre, same angle of view")
		await tick(154)
	check(g.r.spin==spin and g.r.replayed_turns>.31 and absf(g.r.spare-spin)<.002,"stationary trolley; sealed caster spins and stops at the same tooth")
	check(g.r.saw_turn!=stride,"handover only mentions wheel when seen")
	check(g.hall.staff.position.y>2.752,"actual exit is open even when not looking")
	if stride:await face(.0,-.174)
	if not subset:check(await go(0,1.913),"walk past dock on the right")
	await face(0.,-.11)
	if not subset:await capture("O")
	check(await go(2,R.EXIT_Z-.081,183),"walk through staff door and over hall line")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	subset=args.has("--subset")
	alternate=args.has("--reverse")
	all_brake=args.has("--clamp")
	coasting=args.has("--coast")
	stride=args.has("--stride")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	prefix="low" if args.has("--cold-low") else "high"
	no_hud=photos and args.has("--no-hud-proof")
	if no_hud:prefix="world-"+prefix
	proofdir=OS.get_environment("COLD_QA").path_join(prefix)
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	if not args.has("--cold-test") or change_scene_to_file("res://coldaisle/market.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	if no_hud:g.head.get_parent().visible=false
	await tick(23)
	trace=g.actor.position
	physics_frame.connect(scan)
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"ground, worker hands, eye")
	check(g.quality.low==args.has("--cold-low"),"requested quality")
	print("GEOMETRY ",g.hall.statistics," packed floats=",g.hall.fit," scale=",root.scaling_3d_scale)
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
		check(g.paused and g.age==a,"focus and pause stop active simulation")
		var language:bool=g.english
		await tap(KEY_F3)
		check(language!=g.english and g.hall.english==g.english,"physical signs and interface change language")
		await tap(KEY_F3)
		await tap(KEY_ESCAPE)
	await approach()
	if alternate:await adverse()
	await pass_doors()
	await dock()
	check(g.r.finished and g.r.parked,"handover completed")
	check(g.sound.hits[5]==2 and g.sound.hits[6]==int(alternate) and g.sound.hits[8]==1 and g.sound.hits[9]>0,"audio follows events, no duplicate unlock")
	if photos:
		check(g.sound.channels.size()==13 and g.sound.sound_calls>40,"actual 3D players triggered")
		for ch in g.sound.channels:check(not ch.playing and not ch.stream_paused,"end releases player "+str(ch.name))
	check(away==0 and overlaps==0 and min_height>-.08 and max_stride<.084 and crosses>25 and drift==0,"no fall, gate crossing error, frame warp or grip separation")
	check(text_overflow==0,"HUD fits active viewport")
	print("RUN metres=",travelled," age=",g.age," frames=",sample_count," maxstep=",max_stride," lowest=",min_height," overflow=",text_overflow," overlaps=",overlaps," audio=",g.sound.hits," sound_calls=",g.sound.sound_calls," crossing=",crosses," drift=",drift," worst=",worst," errors=",g.r.drops," rebound=",g.r.misfeeds," mat=",g.r.muted," hard=",g.r.hard," duplicate_turns=",g.r.replayed_turns)
	physics_frame.disconnect(scan)
	if g.r.finished:
		key(KEY_R,true)
		await scene_changed
		g=current_scene
		key(KEY_R,false)
		await tick(9)
		check(not g.r.grip and not g.r.parked and g.r.clear==0 and g.actor.is_on_floor() and g.rig.hands.visible,"restart through normal action")
	else:err+=1
	g.pause_game(true)
	g._release()
	print("COLD_ROUTE pad=",pad," reverse=",alternate," stride=",stride," clamp=",all_brake," coast=",coasting," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+134
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
