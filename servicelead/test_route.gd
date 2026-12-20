extends SceneTree
## Interact only through device events. No actor writes, forced poses,
## projected witnesses, scene internals, shortcuts or checkpoint calls.
const C=preload("res://servicelead/level.gd")
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_F1:JOY_BUTTON_RIGHT_STICK,KEY_F2:JOY_BUTTON_Y,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
var g
var checks:=0
var err:=0
var pad:=false
var photos:=false
var trial:=false
var away:=false
var restart:=false
var low:=false
var clean:=false
var old_settings:Array
var proof:=""
var frames:=0
var faults:=[0,0,0,0,0,0,0,0]
var visits:=[0,0,0,0,0,0]
var body_id:=0
var still:=Vector3.ZERO
var last:=Vector3.ZERO
var last_state:=-1
var displacement:=.0
var trail:=.0
var peak:=.0
var shortest:=INF
var highest:=.0
var before_target:=Vector3.ZERO
var far:=false
var route_count:=0
var scans:=0
var inputshots:=0
var frames_open:=0
var seen_jump:=.0
var gate_steps:=0
var mask:=0
var no_hud:=0
var current_y:=.0
var shadow:=.0
func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.position=Vector2i(-16384,-16384)
	call_deferred("play")
func check(ok:bool,desc:String)->void:
	checks+=1
	if ok:print("OK ",desc)
	else:
		err+=1
		if is_instance_valid(g):print("FAIL ",desc," at=",g.actor.position," yaw=",g.yaw," pitch=",g.pitch," target=",g.index," state=",g.r.state," phase=",g.r.phase," used=",g.r.wire.used," text=",g.sub.text)
		else:print("FAIL ",desc)
func settings()->Array:
	return [root.scaling_3d_scale,root.scaling_3d_mode,root.msaa_2d,root.msaa_3d,root.screen_space_aa,root.use_taa,auto_accept_quit]
func scan()->void:
	if not is_instance_valid(g) or not g.is_inside_tree() or g.closing:return
	var p:Vector3=g.actor.position
	var item:Node3D=g.hall.lantern
	var r:C=g.r
	frames+=1
	visits[r.state]+=1
	if p.y<-.045 or absf(p.x)>5.67 or p.z>11.59 or p.z< -19.47 or r.invalid_crossings:faults[0]+=1
	if not r.coherent() or item.get_instance_id()!=body_id or not item.is_visible_in_tree():faults[1]+=1
	if r.state in [C.REEL,C.SEATED] and item.global_position.distance_to(r.tip_3d())>.001:faults[2]+=1
	if not item.global_transform.is_finite() or absf(r.wire.used-g.hall.cable_metres)>.0003:faults[3]+=1
	if absf(g.hall.gate.position.y-r.gate)>.0001 or (p.z< -11.726 and r.gate<1.775):faults[4]+=1
	if r.tethered() and r.wire.tip.distance_to(Vector2(p.x,p.z))>.00023:faults[5]+=1
	if g.hall.uploads!=g.hall.ledger[2] or g.hall.panes!=1:faults[6]+=1
	if g.simple and not g.paused and not r.finished and g.message_time<=.0:
		no_hud+=1
		if not g.sub.text.is_empty() or g.dot.visible or not g.chip.text.is_empty():faults[7]+=1
	seen_jump=maxf(p.y,seen_jump)
	if r.gate>current_y:gate_steps+=1
	if p.z< -11.74 and p.z> -14.94:frames_open+=1
	current_y=r.gate
	trail+=p.distance_to(last)
	last=p
	for pt:Vector2 in C.Cord.POSTS:
		shortest=minf(shortest,pt.distance_to(Vector2(p.x,p.z)))
	highest=maxf(highest,r.wire.used)
	if r.state==C.RETURNING and last_state==C.RETURNING:
		peak=maxf(peak,item.global_position.distance_to(still)*60.)
		displacement+=item.global_position.distance_to(still)
	still=item.global_position
	last_state=r.state
	if p.z<-.45:mask|=1
	if p.z< -6.:mask|=2
	if p.z< -14.2 and p.x>2.7:mask|=4
	if p.z<C.ENDZ:mask|=8

func tick(n:int)->void:
	for i in n:await physics_frame

func key(k:Key,on:bool)->void:
	if pad and MAP.has(k):
		var btn:=InputEventJoypadButton.new()
		btn.device=9
		btn.button_index=JOY_BUTTON_LEFT_SHOULDER if k==KEY_R and is_instance_valid(g) and not g.paused and not g.r.finished else MAP[k]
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



func capture(tag:String)->void:
	if tag in ["08_before","11_after"]:print("SL_PAIR ",tag," pos=",g.actor.position," angles=",g.eye.rotation," seals=",g.hall.case_points[0],",",g.hall.case_points[-1]," right=",g.hall.case_points[36])
	if not photos:return
	if OS.get_cmdline_user_args().has("--spot") and tag not in ["02b_long_B","13_corner"]:return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_jpg(proof.path_join(tag+".jpg"),.958)!=OK:
		err+=1
		printerr("shot failed ",tag)
		return
	inputshots+=1
	print("SL_SHOT ",tag," size=",pic.get_size()," p=",g.actor.position," yaw=",g.yaw," pitch=",g.pitch," state=",g.r.state," phase=",g.r.phase," used=",g.r.wire.used," low=",g.quality.low," draw=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tri=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func begin_record()->void:
	body_id=g.hall.lantern.get_instance_id()
	last=g.actor.position
	still=g.hall.lantern.global_position
	last_state=g.r.state
	physics_frame.connect(scan)

func reset_test(label:String)->void:
	physics_frame.disconnect(scan)
	var old:WeakRef=weakref(g.hall.lantern)
	var bank:WeakRef=weakref(g.sound)
	key(KEY_R,true)
	await scene_changed
	g=current_scene
	key(KEY_R,false)
	await tick(16)
	check(old.get_ref()==null and bank.get_ref()==null,label+" frees lamp and bank")
	check(g.r.state==C.REEL and g.r.wire.used==.0 and g.r.pickups==0 and g.r.extension==.0 and g.r.gate==0. and not g.r.seen_single and g.hall.site.find_children("Lamp","Node3D",true,false).size()==1 and g.actor.position.distance_to(C.START)<.018,label+" restores one lamp and closed route")
	check(g.quality.low==low and g.hall.uploads==g.hall.ledger[2],label+" launch quality and one upload per group")
	begin_record()

func poke(k:Key,n:int)->void:
	key(k,true)
	await tick(n)
	key(k,false)
	await tick(3)

func basics()->void:
	await capture("00_entrance")
	check(g.actor.is_on_floor() and g.r.state==C.REEL and g.eye.current and g.r.coherent() and g.index==0,"floor, current eye and reachable red reel")
	await tap(KEY_B)
	await tick(4)
	check(g.rig.shoulder and g.rig.figure.visible,"shoulder body")
	await tap(KEY_B)
	await tap(KEY_F)
	await tick(4)
	check(not g.rig.shoulder and g.rig.hands.visible and g.rig.beam.visible,"torch and hands")
	await tap(KEY_F)
	await tap(KEY_SPACE)
	await tick(11)
	await tap(KEY_E)
	check(g.r.state==C.REEL and g.actor.position.y>.22 and seen_jump>.38,"jump and no airborne lift")
	await tick(38)
	await face(.0,-.086)
	await tap(KEY_E)
	check(g.r.state==C.REEL and g.index==-1,"cannot take from behind")
	await capture("01_hall")
	await tap(KEY_ESCAPE)
	var age:float=g.age
	await tap(KEY_F2)
	check(g.paused and g.quality.low!=low,"paused quality")
	await tap(KEY_F2)
	await tap(KEY_F3)
	check(g.quality.low==low and g.age==age and not g.hall.texts.is_empty() and g.hall.texts[0][0].text==g.hall.texts[0][2 if g.english else 1],"language and frozen time")
	await tap(KEY_F3)
	await tap(KEY_ESCAPE)
	await face(PI,-.167)
	check(not g.paused and g.index==0 and g.controls.source_pad==pad,"resume and current input")

func take()->void:
	await face(PI,-.123)
	check(g.index==0,"at reel")
	var old:int=g.presses
	key(KEY_E,true)
	await tick(10)
	key(KEY_E,true)
	await tick(16)
	key(KEY_E,false)
	await tick(1)
	check(g.r.state==C.HAND and g.r.coherent() and g.presses==old+1 and g.hall.props.Glove.visible,"held/repeated use lifts one lamp")
	await face(.0,-.072)

func stop_check()->void:
	key(KEY_W,true)
	await tick(7)
	if pad:Input.joy_connection_changed.emit(9,false)
	else:g._lost_focus()
	await tick(3)
	var pos:Vector3=g.actor.position
	var cost:float=g.r.wire.used
	var phase:float=g.r.phase
	var n:int=g.hall.lead_writes
	await tick(29)
	check(g.paused and g.actor.position==pos and g.r.phase==phase and g.r.wire.used==cost and g.hall.lead_writes==n,"lost focus or pad disconnect freezes reel")
	key(KEY_W,false)
	await tap(KEY_ESCAPE)
	await tick(18)
	check(not g.paused and g.actor.position.distance_to(pos)<.008 and g.controls.move_vector()==Vector2.ZERO,"released holds do not run on")
	check(g.hall.lead_writes==n and g.hall.sample_writes==1,"no fresh cable uploads when still")

func lane(x:float,z:float)->void:
	var side:=await go(0,x)
	var target:=await go(2,z)
	check(side and target,"lane %.2f, %.2f"%[x,z])

func adverse()->void:
	await take()
	await stop_check()
	# Deliberately take the long side of both columns. Try the forward
	# direction repeatedly, then walk back without a reset or a teleport.
	await lane(3.847,.061)
	await go(0,-3.858)
	await go(2,-10.11,224)
	check(g.r.bumps>0 and g.r.wire.used>22.511 and g.r.state==C.HAND and g.r.taut>.0,"double outside consumes all stock; explicit limit")
	var tip:Vector3=g.actor.position
	print("SL_WRAP before ",g.r.wire.nodes," pulls=",g.r.wire.pulls," peeled=",g.r.wire.slackened)
	await poke(KEY_W,36)
	await tap(KEY_E)
	check(g.actor.position.distance_to(tip)<.002 and g.r.seats==0 and g.r.coherent(),"holding forward cannot ratchet slack")
	await face(-2.801,-.187)
	await capture("02_limit")
	await face(.0,-.095)
	await go(2,.02)
	await lane(3.848,9.2)
	await go(0,.0)
	print("SL_WRAP after ",g.r.wire.nodes," pulls=",g.r.wire.pulls," peeled=",g.r.wire.slackened)
	check(g.r.wire.nodes.size()==1 and g.r.wire.slackened>5 and g.r.wire.used<2.,"physical backtrack unwraps both")
	await lane(-1.288,.053)
	await go(0,-3.872)
	await go(2,-8.61)
	if OS.get_cmdline_user_args().has("--spot"):
		await go(0,-1.437)
		await face(2.873,-.184)
	else:await face(-2.811,-.231)
	await capture("02b_long_B")
	await face(.0,-.072)
	await go(0,-.379)
	await go(2,-9.421)
	await face(-.226,.044)
	await tick(3)
	if clean:await tap(KEY_F1)
	var refused:int=g.r.refusals
	await tap(KEY_E)
	check(g.r.refusals==refused+1 and g.r.warning>3. and g.r.closest_fault>.5 and g.r.gate==.0,"outside B short even within reach")
	await capture("02c_short_B")
	if clean:await tap(KEY_F1)
	print("SL_REFUSAL B=",g.r.closest_fault," pose=",g.actor.position," paid=",g.r.wire.used)
	await tap(KEY_B)
	await tap(KEY_E)
	check(g.r.state==C.HAND and g.r.seats==0,"shoulder cannot extend reach")
	await tap(KEY_B)
	await face(.0,-.095)
	await go(2,-8.089)
	await go(0,-3.832)
	await go(2,.0)
	check(g.r.wire.nodes.size()<4 and g.r.state==C.HAND,"no second post after reverse")
	await go(0,-1.39)
	await go(2,9.26)
	await go(0,.0)
	await lane(3.833,.061)
	await face(2.736,-.192)
	await capture("02d_long_A")
	await face(.0,-.081)
	await go(0,1.282)
	await go(2,-8.32)
	await go(0,.378)
	await go(2,-9.493)
	await face(.231,.028)
	if clean:await tap(KEY_F1)
	await tap(KEY_E)
	check(g.r.refusals>refused+1 and g.r.closest_fault>.5 and g.r.state==C.HAND,"outside A short within reach")
	await capture("02e_short_A")
	if clean:await tap(KEY_F1)
	print("SL_REFUSAL A=",g.r.closest_fault," pose=",g.actor.position," paid=",g.r.wire.used)
	await tap(KEY_R)
	await tick(13)
	check(g.r.state==C.RETURNING and g.r.drops==1 and g.r.wire.used<20.,"recall releases one lamp")
	await tap(KEY_E)
	await tap(KEY_R)
	await tap(KEY_ESCAPE)
	var metres:float=g.r.wire.used
	await tick(28)
	check(g.r.wire.used==metres and g.r.drops==1 and g.r.seats==0,"pickup/recall spam and pause in rewind")
	await tap(KEY_ESCAPE)
	await tick(129)
	check(g.r.state==C.REEL and g.r.wire.used==0. and g.r.wire.nodes.size()==1 and g.hall.line.visible_instance_count==0,"back to a single drum")
	await tap(KEY_E)
	check(g.r.state==C.REEL and g.index==-1,"cannot retake remotely at stand")
	await face(.0,-.093)
	await go(0,3.763)
	await go(2,-13.86,83)
	check(g.actor.position.z> -11.398 and g.r.gate==.0,"grille is a real solid")
	await go(2,-8.417)
	await lane(1.44,.0)
	await lane(-1.38,9.319)
	await go(0,.0)
	if restart:
		await take()
		await lane(-1.397,.051)
		await tap(KEY_ESCAPE)
		await reset_test("mid-carry")
		if clean:await tap(KEY_F1)

func route()->void:
	await take()
	await capture("03_carry")
	await go(0,-1.172)
	await go(2,1.438)
	# From the ordinary body camera, expose a real wrap on the dark
	# waist strip. No detached debug view or material override.
	await face(-2.37,-.284)
	await capture("04_roller")
	await face(.0,-.085)
	await go(2,.091)
	if trial:await stop_check()
	await go(0,1.322)
	await go(2,-6.213)
	await face(2.169,-.237)
	await capture("05_other")
	await face(.0,-.068)
	await go(2,-8.028)
	var x:=.0
	var z:=-9.254
	var turn:=.0
	if far:
		x=-.881 if pad else .917
		z=-10.37 if pad else -9.871
		turn=-.958 if pad else .653
	await go(0,x)
	await go(2,z)
	await face(turn,.104)
	await tick(23)
	check(g.index==1 and g.r.state==C.HAND and g.r.wire.dock_cost()<22.233,"short side reaches keyed cradle")
	print("SL_APPROACH pose=",g.actor.position," used=",g.r.wire.used," true=",g.r.wire.dock_cost()," seen=",g.r.seen_single," frustum=",g.glimpses)
	if not far and not away:check(g.r.seen_single and not g.r.seen,"sighted both seals before")
	var a:PackedVector3Array=g.hall.case_points.duplicate()
	var pose:Transform3D=g.eye.global_transform
	await capture("08_before")
	await tap(KEY_E)
	await tick(23)
	check(g.r.state==C.SEATED and g.r.wire.tip.distance_to(C.Cord.KEY)<.0001 and g.r.extension==.0 and g.r.seats==1,"lamp clamped before anomaly")
	await capture("09_locked")
	if away:await face(PI,-.11)
	await tap(KEY_R)
	await tap(KEY_E)
	await tick(96)
	check(g.r.extension>.0 and g.r.extension<1. and g.r.seats==1 and g.r.state==C.SEATED,"one progressive bend; reset/submit cannot duplicate")
	await capture("10_stretch")
	await tick(114)
	check(g.r.extension==1. and g.r.gate==C.CLEARANCE,"sample and staff door settled")
	var b:PackedVector3Array=g.hall.case_points
	check(a[0]==b[0] and a[-1]==b[-1] and a[12]==b[12] and b[36].y<a[36].y-.54 and g.hall.offcut.visible_instance_count==48,"fixed seals, fixed first bow, second falls 54cm")
	if away:check(not g.r.seen,"looking away is not testimony")
	elif not far:check(g.r.seen and g.r.seen_single and g.eye.global_transform.is_equal_approx(pose),"unchanged eye, both stages witnessed")
	await capture("11_after")
	var writes:int=g.hall.sample_writes+g.hall.lead_writes
	await tick(31)
	check(g.hall.sample_writes+g.hall.lead_writes==writes,"stationary line and case stay frozen")
	await face(.0,-.068)
	await go(0,3.752)
	await capture("12_service")
	await go(2,-15.38)
	await face(PI*.5,-.1)
	await capture("13_corner")
	await face(.0,-.071)
	await go(0,.0)
	await go(2,-18.373)
	await tick(5)
	check(g.r.finished and g.r.coherent() and mask==15 and gate_steps>61 and frames_open>21,"actual play through gate and rear turn")
	check(g.sound.hits[C.CLAMP]==1 and g.sound.hits[C.SEEP]==1 and g.sound.hits[C.GRILLE]==1 and g.sound.hits[C.TAKE]==g.r.pickups,"one docking and echo")
	var silent:=true
	for speaker in g.sound.channels:
		if speaker.playing or speaker.stream_paused:silent=false
	check(silent and not g.rig.boot_sound.playing,"no live voices at handover")
	if clean:check(no_hud>412,"no objective overlay needed")
	check(faults.max()==0 and shortest>2.187 and highest<=22.52001,"per-step body, contact clearance, line identity and display")
	print("SL_STATS frames=",frames," states=",visits," walk=",snappedf(trail,.01)," nearest=",shortest," used=",highest," faults=",faults," witness=",g.r.seen," shots=",inputshots," dispatch=",g.sound.hits," mixes=",g.sound.count," gate=",gate_steps," clean=",no_hud," views=",g.glimpses," checks=",checks," failures=",err)
	await capture("14_done")
	await reset_test("completed")

func exit_menu()->void:
	physics_frame.disconnect(scan)
	await tap(KEY_ESCAPE)
	check(g.paused,"menu leave requires pause")
	var old:WeakRef=weakref(g.hall.lantern)
	var bank:WeakRef=weakref(g.sound)
	key(KEY_Q,true)
	await scene_changed
	key(KEY_Q,false)
	await tick(19)
	check(old.get_ref()==null and bank.get_ref()==null,"exit frees carrier and audio")
	check(current_scene.scene_file_path=="res://office.tscn" and settings()==old_settings and current_scene.mode<0 and not current_scene.joining and not current_scene.settings_open,"original title and viewport restored")
	print("SL_OLD title=",current_scene.scene_file_path," settings=",settings()," default=",old_settings)
	var start:=Time.get_ticks_msec()
	var drawn:=0
	while Time.get_ticks_msec()-start<3560 or drawn<57:
		await process_frame
		if DisplayServer.get_name()=="headless":OS.delay_msec(2)
		drawn+=1
	print("SL_SETTLE ms=",Time.get_ticks_msec()-start," drawn=",drawn)
	pad=false
	await tap(KEY_ESCAPE)
	await tick(3)
	check(current_scene.menu==4 and current_scene.mode<0,"Esc selects menu quit")
	print("SL_RETURN checks=",checks," failures=",err)
	if err:quit(5);return
	key(KEY_ENTER,true)
	print("SL_ESC_ENTER issued")
	await tick(32)
	printerr("menu did not quit")
	quit(6)

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	photos=args.has("--shots")
	trial=args.has("--trial")
	away=args.has("--away")
	far=args.has("--far")
	low=args.has("--sl-low")
	restart=args.has("--retry")
	clean=args.has("--clean")
	proof=OS.get_environment("SL_QA")
	if photos and not proof.replace("\\","/").to_lower().begins_with("e:/"):quit(1);return
	old_settings=settings()
	if not args.has("--sl-test") or change_scene_to_file("res://servicelead/preview.tscn")!=OK:quit(2);return
	await scene_changed
	g=current_scene
	await tick(16)
	print("SL_INPUT display=",DisplayServer.get_name()," task=",args," engine=",Engine.get_version_info().string," physics=",Engine.physics_ticks_per_second," render=",RenderingServer.get_current_rendering_method()," low=",g.quality.low," window=",root.size," scale=",root.scaling_3d_scale," device=",RenderingServer.get_video_adapter_name())
	begin_record()
	if args.has("--close-now"):
		await take()
		await lane(-1.372,.0)
		await tap(KEY_R)
		await tick(9)
		check(g.r.state==C.RETURNING and g.owns_close and not auto_accept_quit,"active rewind before close")
		if err:quit(4);return
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		await tick(2)
		var discarded:bool=g.closing and not g.rig.boot_sound.playing
		for ch in g.sound.channels:
			if ch.playing or ch.stream!=null:discarded=false
		check(discarded,"window close drains and releases")
		print("SL_CLOSE checks=",checks," failures=",err)
		if err:quit(7)
		return
	if clean:await tap(KEY_F1)
	await basics()
	if err:quit(3);return
	if trial:await adverse()
	await route()
	if err:quit(4);return
	print("SL_ROUTE pad=",pad," trial=",trial," retry=",restart," away=",away," checks=",checks," failures=",err)
	if args.has("--exit"):
		await exit_menu()
		return
	physics_frame.disconnect(scan)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not g.owns_close:quit()

func _finalize()->void:print("SL_FINALIZE")

