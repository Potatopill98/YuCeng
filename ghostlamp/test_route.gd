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
var crosses:=0
var travelled:=0.
var away:=0
var min_height:=0.
var trace:=Vector3.ZERO
var sample_count:=0
var max_stride:=0.
var proofdir:=""
const R:=preload("res://ghostlamp/focus.gd")
const C:=preload("res://ghostlamp/chair.gd")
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
		print("FAIL ",desc," pos=",g.actor.position," yaw=",g.yaw," t=",g.age," lamp=",g.r.lx," wagon=",g.r.z," bits=",g.r.aperture," grip=",g.r.grip," gate=",g.r.handrail," prompt=",g.head.text)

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
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	if picture.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"capture "+id)
	print("FRAME ",id," ",picture.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," light=",g.r.light()," scenery=",g.r.z," bits=",g.r.aperture," lift=",g.r.height()," voltage=",g.r.voltage()," rise=",g.r.stand())

# Inspect the *rendered* right shin through the waist up to the chest, not
# a duplicate of the shader's warp. A bright horizontal slit must fail.
func joint()->void:
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var rise:float=g.r.stand()
	var worst:=.0
	var pixel:=Vector2i.ZERO
	for k in 43:
		var h:=lerpf(.038,.278+.203*rise,k/42.)
		var point:=C.world(Vector2(.735+.012*rise,h))
		var pt:=Vector2i(root.get_final_transform()*g.eye.unproject_position(point))
		if not Rect2i(Vector2i.ZERO,pic.get_size()).has_point(pt):
			check(false,"rig sensor outside frame");return
		var light:=pic.get_pixelv(pt).get_luminance()
		if light>worst:worst=light;pixel=pt
	print("RIG rise=",rise," worst=",worst," sample=",pixel)
	check(worst<.209,"unbroken shadow from shin through coat")

func contact()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	min_height=minf(min_height,p.y)
	var ds:=Vector2(p.x-trace.x,p.z-trace.z).length()
	travelled+=ds
	max_stride=maxf(max_stride,ds)
	trace=p
	sample_count+=1
	if absf(p.x)>7.24 or p.z>9.53 or p.z< -16.77:away+=1
	if R.BACK<p.z and p.z<R.FRONT:
		if absf(p.x-R.AISLE)>1.08 or g.hall.bridge.position.y<-.0001:overlaps+=1
		crosses+=1
	if sample_count%7==0:
		for line in [g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-44.:text_overflow+=1

func chair_atlas()->void:
	var image:Image=load("res://ghostlamp/cast.res").get_image()
	var space:PhysicsDirectSpaceState3D=g.actor.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(R.HOUSE,R.HOUSE,8)
	var matches:=0
	var samples:=0
	var hits:=0
	for x in range(316,658,4):
		for y in range(0,328,4):
			var uv:=Vector2((x+.5)/image.get_width(),(y+.5)/image.get_height())
			ray.to=C.world(uv)
			var occupied:=not space.intersect_ray(ray).is_empty()
			if occupied:hits+=1
			if (image.get_pixel(x,y).r>.5)==occupied:matches+=1
			samples+=1
	check(hits>100 and matches>=samples-2,"seat profile from actual lamp: %d / %d ray samples (%d obscured)"%[matches,samples,hits])

func desk()->void:
	if alternate:
		await tap(KEY_E)
		check(not g.r.grip,"no remote access to machinery")
		await face(.0,.0)
		check(await go(0,R.AISLE),"approach wrong side first")
		check(not await go(2,2.1,134) and g.actor.position.z>R.FRONT+.31,"barrier physically stops player before the pit")
		key(KEY_W,true)
		await tap(KEY_SPACE)
		await tick(41)
		key(KEY_W,false)
		check(g.actor.position.z>R.FRONT+.31,"jump cannot skip locked rail")
		check(await go(2,5.314),"clear fence")
		check(await go(0,.0),"walk to the desk")
	else:check(await go(2,5.427),"brass corners in front of console")
	await face(.0,-.226)
	await snap("B")
	await tap(KEY_E)
	check(g.r.grip and g.r.aperture==1 and not g.r.locked,"left plate raised; right occluded at the start")
	if alternate:
		await tap(KEY_S)
		check(g.r.clamp_hits==1 and g.r.iz==1,"end stop gives feedback, no wraparound")
		await tap(KEY_A)
		await tick(44)
		check(g.r.aperture==0 and not g.r.locked,"wrong-way slide extinguishes both")
		await tap(KEY_E)
		check(not g.r.grip and g.r.ix==-1,"leave it wrong, brake remains set")
		await tap(KEY_E)
		await tap(KEY_D)
		await tick(43)
		check(g.r.aperture==1 and g.r.grip,"retake handle and undo slide")
		await tap(KEY_W)
		await tick(44)
		check(g.r.z==0. and not g.r.locked,"rolling scenery alone cannot solve")
		await tap(KEY_S)
		await tick(44)
	var p:Vector3=g.actor.position
	await face(.0,-.014)
	await tap(KEY_D)
	await tick(29)
	check(g.r.lx==R.STEP_X and g.r.aperture==2 and not g.r.locked,"right detent lights opposite stripe; first falls")
	check(g.lowered==1. and g.rig.hands.position.y<-.206 and g.rig.hands.visible,"lower hand without hiding the lamp or moving the eye at controls")
	await snap("C")
	await tick(16)
	await tap(KEY_W)
	await tick(9)
	await snap("D")
	await tick(15)
	check(g.r.aperture==3 and not g.r.locked and g.r.grip,"light passes both holes before catch")
	if alternate:
		await tap(KEY_S)
		await tick(47)
		check(not g.r.locked and g.r.aperture==2,"cancel below dwell time; no wrong release")
		await tap(KEY_W)
	for tick_i in 90:
		if g.r.locked:break
		await physics_frame
	check(g.r.locked and not g.r.grip and g.actor.position.distance_to(p)<.03,"hands released after stable double exposure")
	await snap("E")

func crossing()->void:
	await face(.0,-.224)
	check(await go(0,R.AISLE-.60 if alternate else R.AISLE),"line up with right wing")
	if alternate:
		key(KEY_W,true)
		var held_at_lift:=false
		for sample in 27:
			await physics_frame
			var z:float=g.actor.position.z
			if g.r.raise<1. and z>R.FRONT+.31 and z<R.FRONT+.48 and g.hall.bridge.position.y<-.01:held_at_lift=true
		check(held_at_lift and g.actor.position.z>R.FRONT+.31,"cannot drop onto a moving lift")
		key(KEY_W,false)
	await snap("F")
	await tick(121)
	check(g.r.ready() and g.hall.bridge.position.y==.0 and g.hall.fence.position.y< -1.5,"flush deck before the safety rail drops")
	check(g.lowered==0. and g.rig.hands.position.y>-.11,"personal lamp returns on leaving the desk")
	await snap("G")
	if alternate:
		check(await go(2,-.652),"stand on crossing")
		await tap(KEY_E)
		await tap(KEY_A)
		await tap(KEY_D)
		check(g.r.ready() and g.r.aperture==3 and not g.r.grip,"A D and E on deck cannot recall it")
		check(await go(2,5.34),"reverse crossing")
		check(await go(0,.0),"return to desk")
		await tap(KEY_E)
		await tick(35)
		check(not g.r.grip and g.r.ready(),"retaking console cannot strand anyone")
		check(await go(0,R.AISLE),"go back to wing")
	await face(.0,.005)
	if not stride:
		check(await go(2,-3.24),"approach before painted marks")
		await tick(60)
		check(not g.r.noticed and ("往前" in g.sub.text or "Ahead" in g.sub.text),"early guidance directs toward the mark, not to stop")
	check(await go(2,-7.502 if stride else -5.722),"walk under the braid to the shoe marks")
	if stride:
		check(not g.r.noticed,"uninterrupted passage does not force reveal")
		check(await go(0,-5.135),"go straight past empty seats")
		check(not g.r.noticed and g.r.voltage()==1.,"irrational shadow not claimed when unseen")
		return
	check(("停在脚印上" in g.sub.text or "Pause on the footprints" in g.sub.text),"stop prompt at the actual floor marks")
	await snap("H")
	if alternate:
		await face(PI,.0)
		await tick(66)
		check(not g.r.noticed,"back turned, no reveal")
		await face(.0,.0)
	await tick(40)
	check(g.r.noticed and g.r.stand()==.0,"stop to see the vacant chair answered")
	await tick(27)
	await snap("I")
	await tick(maxi(0,ceili((1.832-g.r.reveal)*60.)))
	check(g.r.voltage()==.0 and not g.hall.low.visible and g.hall.low.light_energy==.0 and g.r.shape()==1. and g.r.stand()==.0,"shutter fully closed; chair shadow out first")
	await snap("J")
	if no_hud:
		for j in 9:
			await tick(12)
			await joint()
		await tick(19)
	else:await tick(131)
	check(g.r.voltage()==.0 and g.r.stand()>.99 and g.r.ready() and g.r.saw_rise,"a shadow stands up after blackout, deck remains up")
	await snap("K")
	if alternate:
		check(not await go(2,-9.184,78) and g.actor.position.z> -8.15,"the empty chair itself is a real obstacle")
	check(await go(2,-7.374),"clear of low lamp, before chair")
	await face(PI*.5,-.069)
	await snap("L")
	check(await go(0,-5.15),"cross behind old trunk to transfer passage")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	stride=args.has("--stride")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	prefix="low" if args.has("--ghostlamp-low") else "high"
	no_hud=photos and args.has("--no-hud-proof")
	if no_hud:prefix="world-"+prefix
	proofdir=OS.get_environment("GHOSTLAMP_QA").path_join(prefix)
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	if not args.has("--ghostlamp-test") or change_scene_to_file("res://ghostlamp/theatre.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	if no_hud:g.head.get_parent().visible=false
	await tick(23)
	trace=g.actor.position
	physics_frame.connect(contact)
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"grounded, worker hands and active eye")
	check(g.quality.low==args.has("--ghostlamp-low"),"requested quality")
	print("GEOMETRY boxes=",g.hall.box_count," pipes=",g.hall.cylinders," batches=",g.hall.batches," colliders=",g.hall.colliders," scale=",root.scaling_3d_scale)
	await snap("A")
	chair_atlas()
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
	await desk()
	await crossing()
	await face(.0,.0)
	check(await go(2,-11.019),"approach shift exit between open jambs")
	await face(.0,-.05)
	await snap("M")
	check(await go(2,-15.421),"step over double line")
	check(g.r.finished and g.r.ready() and g.r.saw_rise!=stride,"finish through an actual open passage")
	check(g.sound.hits[5]==1 and g.sound.hits[6]==1 and g.sound.hits[9]==int(not stride),"one winch, one brake, sleeve only if seen")
	check(away==0 and overlaps==0 and min_height>-.08 and max_stride<.065 and crosses>100,"no fall, jump-through, frame transport or sliding pit entry")
	check(text_overflow==0,"HUD fits active viewport")
	print("RUN metres=",travelled," age=",g.age," samples=",sample_count," maxstep=",max_stride," lowest=",min_height," overflow=",text_overflow," overlaps=",overlaps," audio=",g.sound.hits," probes=",g.hall.rays)
	physics_frame.disconnect(contact)
	if g.r.finished:
		key(KEY_R,true)
		await scene_changed
		g=current_scene
		key(KEY_R,false)
		await tick(9)
		check(not g.r.locked and g.r.aperture==1 and not g.r.noticed and g.actor.is_on_floor() and g.rig.hands.visible,"restart through normal action")
	else:err+=1
	g.pause_game(true)
	g._release()
	print("GHOSTLAMP_ROUTE pad=",pad," reverse=",alternate," stride=",stride," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+134
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
