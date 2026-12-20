extends SceneTree
## Interact only through device events. No actor writes, forced poses,
## projected witnesses, scene internals, shortcuts or checkpoint calls.
const C=preload("res://returntube/level.gd")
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
		if is_instance_valid(g):print("FAIL ",desc," at=",g.actor.position," yaw=",g.yaw," pitch=",g.pitch," target=",g.index," state=",g.r.state," phase=",g.r.phase," mark=",g.r.stamped," text=",g.sub.text)
		else:print("FAIL ",desc)
func settings()->Array:
	return [root.scaling_3d_scale,root.scaling_3d_mode,root.msaa_2d,root.msaa_3d,root.screen_space_aa,root.use_taa,auto_accept_quit]
func scan()->void:
	if not is_instance_valid(g) or not g.is_inside_tree() or g.closing:return
	var p:Vector3=g.actor.position
	var item:Node3D=g.hall.capsule
	var r:C=g.r
	frames+=1
	visits[r.state]+=1
	if p.y<-.045 or absf(p.x)>7.25 or absf(p.z)>14.2 or r.invalid_crossings:faults[0]+=1
	if not r.coherent() or item.get_instance_id()!=body_id or not item.is_visible_in_tree():faults[1]+=1
	if r.state in [C.BIN,C.LINE,C.DOCK] and item.global_position.distance_to(r.cylinder)>.001:faults[2]+=1
	if not item.global_transform.is_finite() or g.hall.props.Filled.visible!=r.stamped:faults[3]+=1
	if absf(g.hall.gate.position.y-r.gate)>.0001 or (p.z< -1.021 and r.gate<1.775):faults[4]+=1
	if g.hall.props.Imprint.visible!=(r.offset>.001):faults[5]+=1
	if g.hall.uploads!=g.hall.ledger[2] or g.hall.panes!=8:faults[6]+=1
	if g.simple and not g.paused and not r.finished and g.message_time<=.0:
		no_hud+=1
		if not g.sub.text.is_empty() or g.dot.visible or not g.chip.text.is_empty():faults[7]+=1
	if p.y>seen_jump:seen_jump=p.y
	if r.gate>current_y:gate_steps+=1
	if p.z<-.71 and p.z>-2.63:frames_open+=1
	current_y=r.gate
	trail+=p.distance_to(last)
	last=p
	if r.state==C.LINE and last_state==C.LINE:
		peak=maxf(peak,item.global_position.distance_to(still)*60.)
		displacement+=item.global_position.distance_to(still)
	still=item.global_position
	last_state=r.state
	if p.z<-.45:mask|=1
	if p.z< -6.:mask|=2
	if p.z< -6. and p.x< -2.96:mask|=4
	if p.z<C.ENDZ:mask|=8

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



func capture(tag:String)->void:
	if tag in ["02_empty_pair","11_echo"]:print("RT_PAIR ",tag," pos=",g.actor.position," angles=",g.eye.rotation)
	if not photos:return
	if OS.get_cmdline_user_args().has("--spot") and not tag in ["02_empty_pair","08_night_bridge","09_locked","10_paper","11_echo","13_open"]:return
	if not tag in ["00_entrance","01_station","02_empty_pair","03_blank_tray","04_wrong_match","04_wrong_bridge","04_wrong_down","04_wrong_arrived","06_stamp_match","06_stamp_press","06_stamp_bridge","06_stamp_arrived","07_solid_grip","08_night_match","08_night_bridge","09_locked","10_paper","11_echo","13_open","14_service","15_handover","16_done"]:return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_jpg(proof.path_join(tag+".jpg"),.941)!=OK:
		err+=1
		printerr("shot failed ",tag)
		return
	inputshots+=1
	print("RT_SHOT ",tag," size=",pic.get_size()," p=",g.actor.position," yaw=",g.yaw," pitch=",g.pitch," state=",g.r.state," phase=",g.r.phase," t=",g.r.slot_age," low=",g.quality.low," draw=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tri=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func begin_record()->void:
	body_id=g.hall.capsule.get_instance_id()
	last=g.actor.position
	still=g.hall.capsule.global_position
	last_state=g.r.state
	physics_frame.connect(scan)

func reset_test(label:String)->void:
	physics_frame.disconnect(scan)
	var old:WeakRef=weakref(g.hall.capsule)
	var bank:WeakRef=weakref(g.sound)
	key(KEY_R,true)
	await scene_changed
	g=current_scene
	key(KEY_R,false)
	await tick(16)
	check(old.get_ref()==null and bank.get_ref()==null,label+" frees carrier and bank")
	check(g.r.state==C.BIN and g.r.stamped==false and g.r.sends==0 and g.r.offset==0. and g.r.gate==0. and not g.r.seen_blank and g.hall.site.find_children("Carrier","Node3D",true,false).size()==1 and g.actor.position.distance_to(C.START)<.018,label+" restores one empty carrier and closed route")
	check(g.quality.low==low and g.hall.uploads==g.hall.ledger[2],label+" launch quality and one upload per group")
	begin_record()

func poke(k:Key,n:int)->void:
	key(k,true)
	await tick(n)
	key(k,false)
	await tick(3)

func basics()->void:
	await capture("00_entrance")
	check(g.actor.is_on_floor() and g.r.state==C.BIN and g.eye.current and g.r.coherent(),"floor, camera, one object")
	await tap(KEY_E)
	check(g.r.state==C.BIN and g.index==-1,"no remote pickup")
	await tap(KEY_B)
	await tick(4)
	check(g.rig.shoulder and g.rig.figure.visible,"shoulder body")
	await tap(KEY_B)
	await tap(KEY_F)
	await tick(4)
	check(not g.rig.shoulder and g.rig.hands.visible and g.rig.beam.visible,"torch and hands")
	await tap(KEY_F)
	await tap(KEY_SPACE)
	await tick(52)
	check(seen_jump>.52 and g.actor.is_on_floor(),"jump and land")
	await face(.579,-.229)
	check(absf(g.yaw-.579)<.023 and absf(g.pitch+.229)<.023,"mouse or right stick")
	await face(.0,-.071)
	await tap(KEY_ESCAPE)
	var english0:bool=g.english
	var old:Vector3=g.actor.position
	await tap(KEY_F3)
	check(g.paused and g.english!=english0 and g.hall.texts.size()==11,"language and signs")
	await tap(KEY_F3)
	if not photos:
		await tap(KEY_F2)
		check(g.quality.low!=low,"toggle quality")
		await tap(KEY_F2)
	await poke(KEY_W,17)
	check(g.paused and g.actor.position==old and g.english==english0 and g.quality.low==low,"pause suppresses movement")
	await tap(KEY_ESCAPE)
	if clean:await tap(KEY_F1)
	check(not g.paused and g.simple==clean,"resume")
	await go(2,2.183)
	await face(.0,-.163)
	await capture("01_station")
	if trial:
		await go(0,5.732)
		await face(.0,-.016)
		await poke(KEY_W,61)
		check(g.actor.position.z>-.361 and g.actor.position.z<.104 and not g.r.finished,"closed gate physically blocks")
		await tap(KEY_SPACE)
		await poke(KEY_W,54)
		check(g.actor.position.z>-.362,"no gate bypass by jumping")
		await go(2,1.627)
		await go(0,2.799)
		await go(0,3.265)
		await face(.0,-.061)
		await tick(20)
		check(g.r.seen_blank and not g.hall.props.Imprint.visible and not g.r.seen,"empty slot seen before, no premature confirmation")
		await capture("02_empty_pair")
		await go(0,.0)
	else:
		await go(2,1.628)
	await face(PI-.041,.0)
	await tap(KEY_E)
	check(g.r.state==C.BIN and not g.r.pickups,"back to tray ignored")
	await face(.0,-.37)
	if OS.get_cmdline_user_args().has("--detour"):
		await face(.0,-.064)
		await poke(KEY_W,28)
		check(g.index==0 and g.actor.position.z>.752 and g.actor.position.z<.891,"straight approach still reaches the tray")
		await go(2,1.629)
		await face(.0,-.37)

func pickup(tag:String,record:=true)->void:
	await face(.0,-.366)
	await go(0,.0)
	await go(2,1.624)
	await tick(4)
	check(g.index==0 and g.r.state==C.BIN,tag+" in reach")
	if record:await capture(tag+"_tray")
	var old:int=g.r.pickups
	await poke(KEY_E,23)
	check(g.r.state==C.HAND and g.r.pickups==old+1 and g.r.sends==old,tag+" one edge one lift")
	if record:await capture(tag+"_grip")

func send(i:int,tag:String,record:=true)->void:
	await face(.0,-.063)
	await go(0,C.TARGETS[i].x)
	await tick(3)
	check(g.index==i and g.r.state==C.HAND,tag+" addressed")
	if record:await capture(tag+"_match")
	var n:int=g.r.sends
	await tap(KEY_E)
	await tick(25)
	check(g.r.state==C.LINE and g.r.sends==n+1 and g.r.route==i,tag+" transfer")
	if record:await capture(tag+"_lift")
	if i==2 and not g.r.stamped and trial:
		var old:=Vector3(g.hall.capsule.global_position)
		var live:Array[AudioStreamPlayer3D]=[]
		for speaker:AudioStreamPlayer3D in g.sound.channels:
			if speaker.playing:live.append(speaker)
		await tap(KEY_ESCAPE)
		var stop:Vector3=g.hall.capsule.global_position
		var time:float=g.r.phase
		await tap(KEY_E)
		await poke(KEY_W,19)
		var muted:bool=g.sound.channels.is_empty() or (live.size()>0 and g.sound.channels[C.MOTOR].stream_paused and g.sound.channels[C.PASS].stream_paused)
		var held:=0
		for speaker:AudioStreamPlayer3D in live:
			if speaker.stream_paused:held+=1
		for speaker:AudioStreamPlayer3D in g.sound.channels:
			if speaker.playing and not speaker.stream_paused:muted=false
		print("RT_PAUSE state=",g.paused," bank=",g.sound.channels.size()," previously_live=",live.size()," held=",held," must_hold=",muted," clock=",g.r.phase-time," ds=",g.hall.capsule.global_position.distance_to(stop)," delta=",stop.distance_to(old))
		check(g.paused and muted and g.r.phase==time and g.hall.capsule.global_position==stop and stop.distance_to(old)<.08,"pause holds in-flight carrier and active motors; no unpaused audio")
		await tap(KEY_ESCAPE)
	if i==2 and g.r.correct:
		if not away:
			await go(0,3.265)
			# Track the moving carrier with the same mouse/stick path as a
			# player; no camera edit or viewpoint in the playable script.
			await face(.543,.371)
		else:
			await face(-PI*.938,.0)
	elif i==1:
		await face(.0,.388)
		await tick(18)
		if record:await capture(tag+"_press")
		await face(-.329,.358)
	else:await face(.418,.332)
	var limit:=0
	while g.r.state==C.LINE and g.r.phase<1.602 and limit<135:
		await physics_frame
		limit+=1
	if record:await capture(tag+"_bridge")
	if not g.r.correct:
		await face(.0,-.092)
		await go(0,.0)
	else:
		if not away:await face(.0,-.061)
	if record:
		while g.r.state==C.LINE and g.r.phase<2.629 and limit<221:
			await physics_frame
			limit+=1
		await capture(tag+"_down")
	for j in 202:
		if g.r.state!=C.LINE:break
		await physics_frame
	check(g.r.coherent() and g.r.sends==n+1 and g.r.state==(C.DOCK if g.r.correct else C.BIN),tag+" single destination")
	if not g.r.correct:await face(.0,-.352)
	if record:await capture(tag+"_arrived")

func route()->void:
	if trial:
		await pickup("03_blank")
		await send(2,"04_wrong")
		check(g.r.returns==1 and not g.r.stamped and g.r.cylinder==C.TRAY and g.r.gate==0.,"wrong feed physically returned unchanged")
		if restart:
			await pickup("retry",false)
			await go(0,C.A.x)
			await face(.0,-.08)
			await tap(KEY_E)
			await tick(26)
			await tap(KEY_ESCAPE)
			check(g.r.state==C.LINE and g.paused,"restart during stamp path")
			await reset_test("mid-pass")
			if clean:await tap(KEY_F1)
			await face(.0,-.061)
			await go(2,1.63)
			await go(0,3.278)
			await tick(21)
			await go(0,.0)
	await pickup("05_retake",false)
	if OS.get_cmdline_user_args().has("--detour"):
		await face(.0,-.083)
		await go(0,5.261)
		await go(2,12.329)
		await tap(KEY_E)
		await tap(KEY_B)
		await tick(16)
		check(g.r.state==C.HAND and g.hall.capsule.global_position.distance_to(g.actor.position)<1.37 and g.rig.figure.visible and g.index==-1,"off-route cargo still on the actor")
		await tap(KEY_B)
		await face(.0,-.065)
		await go(2,1.601)
		await go(0,.0)
		check(g.r.state==C.HAND and g.r.coherent() and g.hall.capsule.global_position.distance_to(g.eye.global_position)<.338,"returning in first person retains cargo")
	await send(1,"06_stamp")
	check(g.r.stamped and g.r.bites==1 and g.r.state==C.BIN and g.hall.props.Filled.visible,"stamp changed on same can")
	if restart:
		await pickup("repeat",false)
		await send(1,"repeat",false)
		check(g.r.stamped and g.r.bites==2 and g.r.state==C.BIN,"repeat stamp also recoverable")
	await pickup("07_solid")
	await send(2,"08_night")
	check(g.r.state==C.DOCK and g.r.offset<.01 and g.r.cylinder==C.READER,"dock before echo")
	await tick(38)
	await capture("09_locked")
	await tick(52)
	await capture("10_paper")
	await tick(91)
	check(g.r.offset==1. and g.r.gate==C.CLEARANCE and g.hall.props.Imprint.visible,"slot and gate fully moved")
	if away:check(not g.r.seen,"looking away has no witness")
	elif trial:check(g.r.seen and g.r.seen_blank,"same pair witnessed before and after")
	await capture("11_echo")
	if photos and OS.get_cmdline_user_args().has("--compare"):
		await tap(KEY_F2)
		await tick(12)
		await capture("12_other_quality")
		await tap(KEY_F2)
		await tick(12)
	await tap(KEY_E)
	check(g.r.state==C.DOCK and g.index==-1,"paper cannot be taken")
	await face(.0,-.071)
	await go(0,5.741)
	await capture("13_open")
	await go(2,-7.616)
	await face(PI*.5,-.1)
	await capture("14_service")
	await face(.0,-.068)
	await go(0,-4.026)
	await capture("15_handover")
	await go(2,-12.1)
	await tick(7)
	check(g.r.finished and g.r.coherent() and mask==15 and gate_steps>59 and frames_open>20,"physical passage, rear corner, finish")
	check(g.sound.hits.min()>0 and g.sound.hits[C.RATCHET]==1 and g.sound.hits[C.SLOT]==1 and g.sound.hits[C.SHOE]==1 and g.sound.hits[C.INJECT]==g.r.sends,"one dispatch per action")
	var silent:=true
	for speaker in g.sound.channels:
		if speaker.playing or speaker.stream_paused:silent=false
	check(silent and not g.rig.boot_sound.playing,"no live voices after turn-in")
	if clean:check(no_hud>680,"no hints required")
	check(faults.max()==0 and visits.min()>0 and peak<2.68,"per-frame state, body, mesh, speed and HUD")
	print("RT_STATS frames=",frames," states=",visits," length=",snappedf(trail,.01)," carrier=",snappedf(displacement,.001)," speed=",snappedf(peak,.001)," faults=",faults," witness=",g.r.seen," shots=",inputshots," dispatch=",g.sound.hits," mixes=",g.sound.count," gate=",gate_steps," clean=",no_hud," views=",g.glimpses)
	await capture("16_done")
	await reset_test("completed")

func exit_menu()->void:
	physics_frame.disconnect(scan)
	await tap(KEY_ESCAPE)
	check(g.paused,"menu leave requires pause")
	var old:WeakRef=weakref(g.hall.capsule)
	var bank:WeakRef=weakref(g.sound)
	key(KEY_Q,true)
	await scene_changed
	key(KEY_Q,false)
	await tick(19)
	check(old.get_ref()==null and bank.get_ref()==null,"exit frees carrier and audio")
	check(current_scene.scene_file_path=="res://office.tscn" and settings()==old_settings and current_scene.mode<0 and not current_scene.joining and not current_scene.settings_open,"original title and viewport restored")
	print("RT_OLD title=",current_scene.scene_file_path," settings=",settings()," default=",old_settings)
	var start:=Time.get_ticks_msec()
	var drawn:=0
	while Time.get_ticks_msec()-start<3560 or drawn<57:
		await process_frame
		if DisplayServer.get_name()=="headless":OS.delay_msec(2)
		drawn+=1
	print("RT_SETTLE ms=",Time.get_ticks_msec()-start," drawn=",drawn)
	pad=false
	await tap(KEY_ESCAPE)
	await tick(3)
	check(current_scene.menu==4 and current_scene.mode<0,"Esc selects menu quit")
	print("RT_RETURN checks=",checks," failures=",err)
	if err:quit(5);return
	key(KEY_ENTER,true)
	print("RT_ESC_ENTER issued")
	await tick(32)
	printerr("menu did not quit")
	quit(6)

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	photos=args.has("--shots")
	trial=args.has("--trial")
	away=args.has("--away")
	low=args.has("--rt-low")
	restart=args.has("--retry")
	clean=args.has("--clean")
	proof=OS.get_environment("RT_QA")
	if photos and not proof.replace("\\","/").to_lower().begins_with("e:/"):quit(1);return
	old_settings=settings()
	if not args.has("--rt-test") or change_scene_to_file("res://returntube/preview.tscn")!=OK:quit(2);return
	await scene_changed
	g=current_scene
	await tick(16)
	print("RT_INPUT display=",DisplayServer.get_name()," task=",args," engine=",Engine.get_version_info().string," physics=",Engine.physics_ticks_per_second," render=",RenderingServer.get_current_rendering_method()," low=",g.quality.low," window=",root.size," scale=",root.scaling_3d_scale," device=",RenderingServer.get_video_adapter_name())
	begin_record()
	if args.has("--close-now"):
		await face(.0,-.375)
		await go(2,1.624)
		await pickup("close",false)
		await face(.0,-.081)
		await go(0,1.426)
		await tap(KEY_E)
		await tick(32)
		check(g.r.state==C.LINE and g.owns_close and not auto_accept_quit,"active transfer before close")
		if err:quit(4);return
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		await tick(2)
		var discarded:bool=g.closing and not g.rig.boot_sound.playing
		for ch in g.sound.channels:
			if ch.playing or ch.stream!=null:discarded=false
		check(discarded,"window close drains and releases")
		print("RT_CLOSE checks=",checks," failures=",err)
		if err:quit(7)
		return
	await basics()
	if err:quit(3);return
	await route()
	if err:quit(4);return
	print("RT_ROUTE pad=",pad," trial=",trial," retry=",restart," away=",away," checks=",checks," failures=",err)
	if args.has("--exit"):
		await exit_menu()
		return
	physics_frame.disconnect(scan)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not g.owns_close:quit()

func _finalize()->void:print("RT_FINALIZE")
