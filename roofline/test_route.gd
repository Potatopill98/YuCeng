extends SceneTree
## Walk only via Input events. No writes to bodies, switches, stages,
## transforms, clocks or camera. Screenshots always use the active player's eye.
const R=preload("res://roofline/trail.gd")
const BUTTONS:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_F2:JOY_BUTTON_Y,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
var g
var pad:=false
var low:=false
var inner:=false
var miss:=false
var reverse:=false
var unseen:=false
var glance:=false
var drop:=false
var recheck:=false
var shoulder:=false
var occupied:=0
var head_up:=.0
var eye_up:=.0
var hand_error:=.0
var max_reach:=.0
var ferry_ticks:=0
var ferry_error:=.0
var loss_events:=0
var bar_ticks:=0
var photos:=false
var control:=false
var dir:=""
var count:=0
var errs:=0
var overflow:=0
var ticks:=0
var capture:=0
var resets:=0
var below:=0
var distance:=.0
var net_frames:=0
var pose:=Vector3.ZERO
var longest:=.0
var min_y:=.0
var grip_ticks:=0
var crawl_ticks:=0
var clipping:=0
var earliest:=.0
var worst:=0

func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.position=Vector2i(-16384,-16384)
	call_deferred("play")

func check(ok:bool,message:String)->void:
	count+=1
	if ok:print("OK ",message)
	else:
		errs+=1
		print("FAIL ",message," p=",g.actor.position," rot=",g.yaw," grip=",g.r.mode," crouch=",g.r.crouch," feet=",g.actor.is_on_floor()," time=",g.age," hud=",g.display.detail.text)

func tick(n:int)->void:
	for i in n:await physics_frame

func button(k:Key,pressed:bool)->void:
	if pad and BUTTONS.has(k):
		var b:=InputEventJoypadButton.new()
		b.device=7
		b.button_index=BUTTONS[k]
		b.pressed=pressed
		Input.parse_input_event(b)
	else:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=pressed
		Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k:Key)->void:
	button(k,true)
	await tick(2)
	button(k,false)
	await tick(1)

func stick(n:Vector2)->void:
	for i in 2:
		var event:=InputEventJoypadMotion.new()
		event.device=7
		event.axis=JOY_AXIS_RIGHT_X if i==0 else JOY_AXIS_RIGHT_Y
		event.axis_value=n[i]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func face(yaw:float,pitch:=.0)->void:
	var d:=Vector2(wrapf(g.yaw-yaw,-PI,PI),g.pitch-pitch)
	if d.length_squared()<.000001:return
	if not pad:
		var e:=InputEventMouseMotion.new()
		e.screen_relative=d/.0023
		e.relative=e.screen_relative
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	else:
		var magnitude:=d/Vector2(2.35,1.86)*60.
		var frames:=ceili(magnitude.length())
		stick(magnitude.normalized()*(.24+.76*magnitude.length()/frames))
		await tick(frames)
		stick(Vector2.ZERO)
	await tick(2)

func go(axis:int,target:float,eps:=.048,max_frames:=1262)->bool:
	var direction:=signf(target-g.actor.position[axis])
	if absf(target-g.actor.position[axis])<=eps:return true
	var world:=Vector3.ZERO
	world[axis]=direction
	var motion:=world.rotated(Vector3.UP,-g.yaw)
	var k:Key=KEY_NONE
	if absf(motion.x)>.732:k=KEY_D if motion.x>0. else KEY_A
	else:k=KEY_S if motion.z>0. else KEY_W
	var stall:=0
	button(k,true)
	for j in max_frames:
		if (target-g.actor.position[axis])*direction<=eps or g.r.finished:break
		var old:float=g.actor.position[axis]
		await physics_frame
		if absf(g.actor.position[axis]-old)<.000023:
			stall+=1
			if stall>38:break
		else:stall=0
	button(k,false)
	await tick(1)
	return absf(target-g.actor.position[axis])<maxf(.14,eps+.02)

func snap(tag:String)->void:
	if not photos:return
	if recheck and not tag in ["F","G","I","J","K","L","M","P"]:return
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	if picture.save_png(dir.path_join(tag+".png"))!=OK:check(false,"cannot write "+tag)
	capture+=1
	var draw:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	worst=maxi(worst,draw)
	print("FRAME ",tag," ",picture.get_size()," draws=",draw," tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," p=",g.actor.position," eyes=",g.eye.position," gear=",g.r.mode," show=",g.r.reveal)

func measure()->void:
	if not is_instance_valid(g):return
	ticks+=1
	var p:Vector3=g.actor.position
	var hop:=p-pose
	var drift:=Vector2(hop.x,hop.z).length()
	if g.resets!=resets:resets=g.resets
	else:
		distance+=drift
		longest=maxf(longest,drift)
	pose=p
	min_y=minf(min_y,p.y)
	if p.y<-.40:below+=1
	if p.y<-.95 and g.actor.is_on_floor():net_frames+=1
	if g.r.mode!=R.WALK:
		grip_ticks+=1
		if g.site.grips[0].visible==g.rig.shoulder:clipping+=1
	if p.z< -43.2 and p.x>R.HATCH.x and p.x<R.HATCH.y:
		if not g.r.crouch or g.shell.height>1.291 or g.eye.position.y>1.33:clipping+=1
		else:crawl_ticks+=1
	if shoulder and g.rig.shoulder and g.rig.figure.visible:
		var skel:Skeleton3D=g.rig.figure.rig
		var map:Dictionary=g.rig.figure.bones
		if p.z< -43.2 and p.x>R.HATCH.x and p.x<R.HATCH.y:
			var head:Vector3=(skel.global_transform*skel.get_bone_global_pose(map["Head"])).origin
			head_up=maxf(head_up,head.y)
			eye_up=maxf(eye_up,g.eye.global_position.y)
		if g.r.mode!=R.WALK:
			bar_ticks+=1
			if p.y<-.20:occupied+=1
			if g.r.mode==R.CART:ferry_ticks+=1
			if occupied==21 and OS.get_cmdline_user_args().has("--trace-rig"):
				for key in ["Chest","ArmL","ElbowL","WristL","ArmR","ElbowR","WristR"]:
					var bone:int=map[key]
					print("BONE ",key," world=",(skel.global_transform*skel.get_bone_global_pose(bone)).origin-p," offset=",skel.get_bone_rest(bone).origin)
			for key in ["WristL","WristR"]:
				var wrist:Vector3=(skel.global_transform*skel.get_bone_global_pose(map[key])).origin
				var err:=Vector2(wrist.y-R.GRAB_Y,wrist.z-(g.r.rail_z()-R.OFFSET))
				max_reach=maxf(max_reach,err.length())
				if p.y<-.20:hand_error=maxf(hand_error,err.length())
				if g.r.mode==R.CART:ferry_error=maxf(ferry_error,err.length())
				if not err.is_finite() or err.length()>.091:loss_events+=1
	if ticks%7==1:
		for line in [g.display.title,g.display.detail,g.display.place]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-58.:overflow+=1

func pause_test()->void:
	if pad:await tap(KEY_ESCAPE)
	else:g._focus()
	var before:float=g.age
	var p:Vector3=g.actor.position
	await tick(7)
	check(g.paused and is_equal_approx(before,g.age) and g.actor.position==p,"pause freezes time, translation and shuttle")
	var lang:bool=g.en
	await tap(KEY_F3)
	check(g.en!=lang and g.site.language==g.en,"bilingual labels and prompts")
	await tap(KEY_F3)
	await tap(KEY_F2)
	check(g.quality.low!=low,"quality toggle while paused")
	await tap(KEY_F2)
	await tap(KEY_ESCAPE)
	check(not g.paused and g.quality.low==low,"resume with original view")

func bench()->void:
	await tap(KEY_E)
	check(g.r.mode==R.WALK,"cannot grasp from the entry door")
	await tap(KEY_SPACE)
	await tick(6)
	check(g.actor.position.y>.33 and not g.actor.is_on_floor(),"real jump")
	await tick(43)
	await tap(KEY_B)
	await tap(KEY_F)
	check(g.rig.figure.visible and g.rig.beam.visible,"shoulder body and personal torch")
	await tap(KEY_F)
	await tap(KEY_B)
	await face(-.372,-.227)
	check(absf(g.yaw+.372)<.012 and absf(g.pitch+.227)<.012,"free view")
	await face(.0,-.09)
	await pause_test()

func drop_at(x:float,expected:int)->void:
	var dock:Vector3=R.RESPAWN[expected]
	check(await go(0,x),"over catch net")
	await tap(KEY_E)
	await tick(28)
	check(g.r.recover>0. and g.actor.is_on_floor() and absf(g.actor.position.y-R.NET_Y)<.015,"net collision before reset")
	await snap("N"+str(expected))
	await tick(47)
	check(g.r.mode==R.WALK and g.r.recover<=.0 and dock.distance_to(g.actor.position)<.063 and g.actor.is_on_floor(),"recover on the same side")
	check(g.r.checkpoint==expected,"correct checkpoint index")
	await tap(KEY_E)
	check(g.r.mode!=R.WALK,"can grip again after a miss")

func miss_on_foot(which:int)->void:
	var key:=KEY_W if which%2==0 else KEY_S
	button(key,true)
	for j in 72:
		await tick(1)
		if g.r.recover>0.:break
	button(key,false)
	check(g.r.mode==R.WALK and g.r.recover>.0 and g.actor.is_on_floor() and absf(g.actor.position.y-R.NET_Y)<.015,"walk from dock "+str(which)+" reaches its physical net")
	await tick(52)
	check(g.r.checkpoint==which and g.actor.position.distance_to(R.RESPAWN[which])<.066,"walk from dock "+str(which)+" returns to same side")

func practice()->void:
	await face(.0,-.116)
	check(await go(2,R.Z0),"reach short practice bay")
	await face(-PI*.5,-.167)
	await snap("B")
	check(await go(0,2.11),"between practice posts")
	if drop:
		# No E at all, keep walking. The actual floor must give way.
		button(KEY_W,true)
		await tick(41)
		button(KEY_W,false)
		check(g.r.mode==R.WALK and g.r.recover>.0 and g.actor.is_on_floor() and absf(g.actor.position.y-R.NET_Y)<.015,"unassisted walk reaches the physical practice net")
		var hold:float=g.r.recover
		await pause_test()
		check(g.r.recover>0. and absf(g.r.recover-hold)<.116,"recovery clock held by pause")
		await tick(55)
		check(g.r.rescue_count==1 and g.actor.position.distance_to(R.RESPAWN[0])<.067,"return to practice without forced progress")
	await tap(KEY_E)
	check(g.r.mode==R.LESSON and g.site.grips[0].visible,"hands secured")
	if shoulder:await tap(KEY_B)
	if miss:await drop_at(5.58,0)
	check(await go(0,6.53),"clear first lip")
	await face(.0,-.399)
	await snap("C")
	check(g.r.mode==R.LESSON and g.actor.position.y<-.18 and not g.actor.is_on_floor(),"hang from rail, feet above open mesh")
	var p:Vector3=g.actor.position
	await tick(37)
	check(g.actor.position.distance_to(p)<.005,"no auto-slide")
	if reverse:
		check(await go(0,1.927) and g.r.mode==R.WALK,"back out of practice")
		await tap(KEY_E)
		check(g.r.mode==R.LESSON,"grip after backing out")
	await face(-PI*.5,-.103)
	check(await go(0,13.115) and g.r.mode==R.WALK and g.actor.is_on_floor(),"clean release on second roof")
	if drop:
		check(await go(0,11.112),"return to short span on foot")
		await miss_on_foot(1)
		check(await go(0,13.115),"back to second roof")
	await face(.0,-.103)
	check(await go(2,-23.59),"pass the aerial and water tank")
	check(await go(0,13.49),"centre")
	await face(-.526,-.109)
	await snap("D")

func transverse(out:bool)->void:
	check(g.r.edge(g.actor.position),"mechanical transfer stop")
	await tap(KEY_SPACE)
	check(g.r.mode==R.CART,"intentional grip change")
	check(g.r.forward_intent()==(1. if out else -1.),"transfer guidance follows actual approach")
	await face(.0,-.406)
	check(await go(2,(R.Z1+R.Z2)*.5),"shuttle under input")
	var anchor:Vector3=g.actor.position
	await tick(32)
	check(g.actor.position.distance_to(anchor)<.006 and absf(g.site.cart.position.z+R.OFFSET-anchor.z)<.004,"hold at midpoint, actual trolley and hands aligned")
	if reverse and out:
		await pause_test()
		check(await go(2,R.Z1,.0004) and g.r.mode==R.OUT,"abort shuttle at original rail")
		await tap(KEY_SPACE)
	if out:await snap("F")
	check(await go(2,R.Z2 if out else R.Z1,.0004) and g.r.mode==(R.RETURN if out else R.OUT),"other rail physically latched")
	if g.r.already_across():
		check(g.display.title.text.contains("Latched") if g.en else g.display.title.text.contains("扣合"),"arrival prompts onward movement, not a second compulsory handoff")

func outside()->void:
	await face(.0,-.12)
	check(await go(2,R.Z1),"align at outer posts")
	await face(-PI*.5,-.129)
	check(await go(0,16.1),"step to metal ring")
	if drop:await miss_on_foot(2)
	await tap(KEY_E)
	check(g.r.mode==R.OUT,"grip outer")
	if miss:await drop_at(19.842,2)
	check(await go(0,21.88),"exposed span")
	await tap(KEY_SPACE)
	check(g.r.mode==R.OUT,"no remote transfer")
	await snap("E")
	check(await go(0,R.SLOT,.001),"first rail hard stop")
	await transverse(true)
	if reverse:
		await transverse(false)
		await transverse(true)
	await face(-PI*.5,-.144)
	check(await go(0,30.182),"long side above the void")
	await snap("G")
	check(await go(0,36.372) and g.r.mode==R.WALK and g.actor.is_on_floor(),"second physical landing")
	if drop:await miss_on_foot(3)
	if reverse:
		await tap(KEY_E)
		check(g.r.mode==R.RETURN and g.r.checkpoint==3,"reverse mount")
		if miss:await drop_at(32.218,3)
		check(await go(0,R.SLOT,.001),"return to far stop")
		await transverse(false)
		check(await go(0,15.956) and g.r.mode==R.WALK,"fully reverse to first side")
		await tap(KEY_E)
		check(await go(0,R.SLOT,.001),"replay main crossing")
		await transverse(true)
		check(await go(0,36.552),"return to landing")
	check(await go(0,40.914),"rejoin after crossing")
	check(g.r.outer and not g.r.inner,"outer route, no crawler")

func inside()->void:
	await face(.0,-.085)
	check(await go(2,-37.745),"protected approach")
	await snap("E")
	check(await go(2,R.HALL_Z),"turn onto pipe gallery")
	await face(-PI*.5,-.111)
	check(not await go(0,20.6) and g.actor.position.x<R.HATCH.x and g.actor.position.x>R.HATCH.x-.395,"real low beam blocks upright body")
	await tap(KEY_E)
	await tick(13)
	check(g.r.crouch and g.eye.position.y<1.12 and is_equal_approx(g.shell.height,1.29),"actual crouch")
	check(await go(0,23.114),"crawl below the steel")
	await tap(KEY_E)
	await tap(KEY_SPACE)
	check(g.r.crouch and g.actor.is_on_floor(),"cannot stand or jump through the roof")
	await snap("F")
	if reverse:
		check(await go(0,15.034) and not g.r.crouch,"back out and stand")
		check(await go(0,17.493),"walk to beam again")
		await tap(KEY_E)
	check(await go(0,38.66) and not g.r.crouch and is_equal_approx(g.shell.height,1.76),"exit duct upright")
	await face(PI,-.127)
	await snap("G")
	check(await go(2,-27.124),"safe deck joins laundry")
	check(await go(0,40.915),"clear tank")
	check(g.r.inner and not g.r.outer and g.r.slides==0,"no shuttle dependency")

func lookout()->void:
	await face(PI,-.107)
	check(await go(2,-8.703),"tank and machine-room passage")
	await face(-PI*.5,-.084)
	check(await go(0,50.482),"cable tray")
	if shoulder:
		print("BODY grip=",occupied," head=",head_up," eye=",eye_up," wrist=",hand_error," settled=",bar_ticks," worst=",max_reach," cart_ticks=",ferry_ticks," cart_worst=",ferry_error," loss=",loss_events)
		check(occupied>90 and hand_error<.092 and loss_events==0,"third person wrists within glove reach")
		if not inner:check(ferry_ticks>70 and ferry_error<.092,"both wrists follow the moving shuttle")
		if inner:check(head_up>.5 and head_up<1.29 and eye_up<1.27,"third person head and eye under beam")
		await tap(KEY_B)
	await snap("H")
	check(await go(0,62.964),"reach clothesline deck")
	if unseen:
		await face(.0,-.132)
		check(not g.r.saw_close and not g.r.saw_rows,"no evidence when walking past")
	else:
		await face(-PI*.5-.034,.032)
		check(await go(0,63.743),"enter viewing zone")
		await snap("I")
		if glance:
			await tick(13)
			await face(.0,.02)
			await tick(256)
			await face(-PI*.5-.034,.032)
			await tick(22)
			check(g.r.reveal>3.7 and not g.r.saw_rows,"a late return cannot invent the order of motion")
		else:
			await tick(69)
			await snap("J")
			check(g.r.saw_close and not g.r.saw_rows,"near cuff down with opposite sleeves still raised")
			await tick(105)
			await snap("K")
			check(g.r.reveal>2.7 and g.r.saw_close and g.r.saw_rows,"near sleeve first, opposite row second")
		check(is_equal_approx(g.site.near_coat.get_shader_parameter("drop"),1.) and is_equal_approx(g.site.far_coats.get_shader_parameter("drop"),1.),"both shader binds released")
		await face(-PI*.5,.0)
		check(await go(0,66.756),"inspect the real stitching")
		await face(-PI*.5+.18,.056)
		await snap("L")
		await face(-PI*.5,.0)
		check(await go(0,63.038),"return from clothesline")
		await face(.0,-.063)
	await snap("M")
	check(await go(2,-14.762) and not g.r.finished,"one stripe does not end the scene")
	check(await go(2,-15.259) and g.r.finished,"cross both floor marks, no lever")
	check(g.foley.hits[8]==int(not unseen) and g.foley.hits[9]==int(not unseen),"evidence-dependent cloth cues")
	check(g.foley.hits[10]==g.r.rescue_count,"one catch per impact")
	var seen:=not unseen and not glance
	var accurate:bool=g.display.title.text.contains("sleeve") if g.en else g.display.title.text.contains("左袖")
	check(g.r.saw_rows==seen and accurate==seen,"case wording matches witnessed scene")
	await snap("P")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	low=args.has("--roofline-low")
	inner=args.has("--inner")
	miss=args.has("--miss")
	reverse=args.has("--reverse")
	unseen=args.has("--unseen")
	glance=args.has("--glance")
	drop=args.has("--drop")
	recheck=args.has("--recheck")
	shoulder=args.has("--shoulder")
	photos=args.has("--photos") and DisplayServer.get_name()!="headless"
	control=args.has("--control")
	dir=OS.get_environment("ROOFLINE_QA").path_join(("low" if low else "standard")+("-inner" if inner else "-outer"))
	if photos:
		if not dir.replace("\\","/").to_lower().begins_with("e:/godotprojects/backroom_chapter09_qa/roofline-"):quit(2);return
		DirAccess.make_dir_recursive_absolute(dir)
	if not args.has("--roofline-test") or change_scene_to_file("res://roofline/rooftop.tscn")!=OK:quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	await tick(13)
	pose=g.actor.position
	physics_frame.connect(measure)
	print("ENTRY layout=",g.site.parts," scale=",root.scaling_3d_scale," display=",DisplayServer.get_name()," rate=",Engine.physics_ticks_per_second," shader=",RenderingServer.get_current_rendering_method())
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible and g.quality.low==low,"entry, controlled worker and selected tier")
	await snap("A")
	if not photos or control:await bench()
	await practice()
	if inner:await inside()
	else:await outside()
	await lookout()
	check(overflow==0 and clipping==0,"HUD fits and no head clipping")
	check(grip_ticks>106 and ((crawl_ticks>404)==inner),"physically occupied routes")
	var expected:=int(drop)*(2 if inner else 4)+(3 if reverse and miss and not inner else (2 if miss and not inner else int(miss)))
	check(g.resets==expected and (net_frames>0)==(expected>0),"only intended resets")
	check(longest<.077 and (min_y>-.246 if expected==0 else min_y> -1.121),"no non-recovery shortcuts")
	physics_frame.disconnect(measure)
	print("STATS metres=",distance," sec=",g.age," frames=",ticks," worst_step=",longest," minY=",min_y," held=",grip_ticks," crawl=",crawl_ticks," net=",net_frames," resets=",g.resets," badLabel=",overflow," clip=",clipping," sounds=",g.foley.hits," photos=",capture," draws_max=",worst)
	if g.r.finished:
		button(KEY_R,true)
		await scene_changed
		g=current_scene
		button(KEY_R,false)
		await tick(12)
		check(g.actor.is_on_floor() and g.r.reveal==.0 and g.r.rescue_count==0 and g.rig.hands.visible and not g.r.finished,"normal replay")
	g.pause(true)
	g._silence()
	print("ROOFLINE_ROUTE pad=",pad," inner=",inner," miss=",miss," reverse=",reverse," aside=",unseen," glance=",glance," drop=",drop," ",count," checks, ",errs," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+129
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if errs else 0)
