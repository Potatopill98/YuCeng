extends SceneTree
## Full movement from actual input events. Does not jump the player to
## waypoints or write the rack, door, character or campaign state.
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_SHIFT:JOY_BUTTON_LEFT_SHOULDER,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
var g
var err:=0
var checks:=0
var pad:=false
var alternate:=false
var photos:=false
var proofdir:=""
var stride:=false
var small:=false
var pilot:=false
var without_ui:=false
var last_pos:=Vector3.ZERO
var distance0:=.0
var peak_stride:=.0
var trap:=0
var held_at_arc:=0
var last_turn:=0.
var loss:=0
var flashed:=0
var overflow:=0
var min_y:=10.
var seam:=0
var samples:=0
var screen_samples:=0
var rack_samples:=0
var pinch:=0
var intrusion:=0
var window_time:=0
var aperture:=999.
var min_gap:=999.
var witness_time:=.0
const C:=preload("res://turnbay/clutch.gd")
func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.position=Vector2i(-16384,-16384)
	call_deferred("play")

func check(ok:bool,desc:String)->void:
	checks+=1
	if ok: print("OK ",desc)
	else:
		err+=1
		print("FAIL ",desc," at ",g.actor.position," yaw=",g.yaw," state=",g.r.phase," ang=",g.r.angle," door=",g.r.clearance," signs=",g.head.text," / ",g.sub.text)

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
	if pilot and id not in ["P","P2"]:return
	if small and id not in ["B","C","E","H","O","P","P2","Q"]:return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"save "+id)
	print("FRAME ",id," ",img.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," state=",g.r.phase," gate=",g.r.clearance," angle=",g.r.angle," damp=",g.r.damp," seen=",g.r.seen," yaw=",g.yaw," pitch=",g.pitch)

func scan()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	var c=g.r
	var ds:=Vector2(p.x-last_pos.x,p.z-last_pos.z).length()
	distance0+=ds
	peak_stride=maxf(peak_stride,ds)
	last_pos=p
	samples+=1
	min_y=minf(min_y,p.y)
	if p.z< -12.52 or p.z>18.42 or absf(p.x)>5.811 or (p.z>4.869 and absf(p.x)<.489):intrusion+=1
	if c.phase==C.Phase.SEALED and c.clearance==0. and c.taps>0:window_time+=1
	if c.seen and witness_time==0.:witness_time=g.age
	if absf(p.z)<3.944:
		seam+=1
		var local:Vector3=g.hall.rotor.to_local(p)
		if local.x<.929 or local.x>2.411:loss+=1
	if c.phase in [C.Phase.DRIVE,C.Phase.RETURN]:
		rack_samples+=1
		min_gap=minf(min_gap,absf(p.z)-C.SCREEN)
		if not C.clear_of_bay(p):
			held_at_arc+=1
			if last_turn!=c.angle:trap+=1
		if c.clearance!=0. or not g.hall.rotor.basis.is_equal_approx(Basis(Vector3.UP,c.angle)):trap+=1
		if not g.hall.shutters_down():trap+=1
	for i in 2:
		var screen:AnimatableBody3D=g.hall.screens[i]
		var gap:=absf(p.z-screen.position.z)
		if gap<.341:
			screen_samples+=1
			aperture=minf(aperture,screen.position.y-p.y)
			if screen.position.y-p.y<1.774:pinch+=1
		if absf(screen.position.y-c.clearance)>.00009:trap+=1
		if c.clearance>0. and (c.bolt!=1. or absf(c.angle-float(c.notch)*PI)>.00002):trap+=1
		if screen.position.y<C.TOP and g.hall.lit!=2:flashed+=1
	last_turn=c.angle
	if samples%6==0:
		for line in [g.head,g.sub,g.chip]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-66.:overflow+=1

func hit_front()->void:
	await face(.0,-.041)
	check(await go(0,-C.BAY),"approach wrong bay")
	check(not await go(2,2.841,301) and g.actor.position.z>4.027,"closed face physically denies entry")
	var p:Vector3=g.actor.position
	key(KEY_W,true)
	await tap(KEY_SPACE)
	await tap(KEY_E)
	await tick(51)
	key(KEY_W,false)
	check(g.r.phase==C.Phase.OPEN and g.actor.position.z>3.982 and g.actor.is_on_floor(),"jump / press cannot bypass rack")
	print("TURN_STOP ",p," jump reached ",g.actor.position)
	check(await go(2,8.839),"back to landing")
	check(await go(0,-3.61),"west handwheel")
	check(await go(2,-.41,52)==false and g.actor.position.z>=6.633,"wheel column solid")
	check(await go(2,C.PAD[0].z),"step back onto pad")

func bump_wheel()->void:
	await tap(KEY_SPACE)
	key(KEY_E,true)
	await tick(47)
	check(g.r.phase==C.Phase.OPEN and g.r.passes==0,"held airborne E not queued")
	key(KEY_E,false)
	key(KEY_E,true)
	await tick(13)
	check(g.r.phase==C.Phase.BAR and g.r.clearance>0. and g.r.angle==0.,"partial closure never turns")
	key(KEY_E,false)
	await tick(51)
	check(g.r.phase==C.Phase.OPEN and g.r.clearance==C.TOP and g.r.bolt==1.,"tap reverses lock")
	key(KEY_E,true)
	await tick(74)
	var a:float=g.r.angle
	check(a>.226 and g.r.clearance==0.,"drive engaged after down sensors")
	key(KEY_E,false)
	await tick(18)
	check(g.r.angle<a and g.r.clearance==0.,"release winds back before opening")
	await tick(98)
	check(g.r.phase==C.Phase.OPEN and g.r.notch==0 and g.r.passes==0,"partial push reset")
	key(KEY_E,true)
	await tick(101)
	if not pad:g._lost_focus()
	else:await tap(KEY_ESCAPE)
	key(KEY_E,false)
	var hold:float=g.r.angle
	await tick(41)
	check(g.paused and g.r.angle==hold and g.r.clearance==0.,"loss of focus / pause cancels drive without moving")
	await tap(KEY_ESCAPE)
	await tick(154)
	check(g.r.notch==0 and g.r.phase==C.Phase.OPEN and g.r.passes==0,"safe after unpause")
	key(KEY_E,true)
	await tick(118)
	key(KEY_D,true)
	await tick(34)
	key(KEY_D,false)
	key(KEY_W,true)
	await tick(73)
	key(KEY_W,false)
	key(KEY_E,false)
	var gap:float=g.actor.position.z-C.SCREEN
	print("TURN_SCREEN physical gap ",gap," actor=",g.actor.position," angle=",g.r.angle," state=",g.r.phase," door=",g.r.clearance)
	check(gap>.324 and gap<.411 and g.r.clearance<.3,"forced approach blocked by moving rack's screen")
	var fixed_angle:float=g.r.angle
	await tick(43)
	check(g.r.phase==C.Phase.RETURN and g.r.angle==fixed_angle and g.r.clearance==0. and held_at_arc>43,"red arc halts return and keeps screens down")
	check("红弧" in g.sub.text or "red arc" in g.sub.text,"explicit step-away cue")
	check(await go(2,6.248),"take one step back")
	await tick(112)
	check(g.r.phase==C.Phase.OPEN and g.r.passes==0,"leaving recess physically cancelled")
	check(await go(2,C.PAD[0].z) and await go(0,C.PAD[0].x),"walk to recess to retry")
	key(KEY_E,true)
	await tick(77)
	await tap(KEY_SPACE)
	key(KEY_E,false)
	await tick(115)
	check(g.r.phase==C.Phase.OPEN and g.r.notch==0 and g.actor.is_on_floor(),"jump on pad cancels and recovers")
func untilphase(code:int,cap:=280)->bool:
	for n in cap:
		if g.r.phase==code:return true
		await physics_frame
	return g.r.phase==code

func wheel(i:int,show:bool)->void:
	var prev:int=g.r.notch
	var face0:=PI if i==1 else .0
	check(C.at_pad(g.actor.position)==i and g.actor.is_on_floor(),"standing in recess "+str(i))
	if i==0:await face(-.291,-.184)
	else:await face(0. if stride else PI,.005)
	if show:await capture("C" if i==0 else "L")
	key(KEY_E,true)
	await tick(18)
	check(g.r.phase==C.Phase.BAR and g.r.clearance<C.TOP and g.r.angle==prev*PI,"first close without motion")
	if i==0 and show:await face(-.604,.019);await capture("D")
	check(await untilphase(C.Phase.DRIVE,48),"interlock confirmed")
	check(g.hall.shutters_down() and g.r.bolt==.0,"physical sensors and pin")
	if i==1 and not stride and show:await face(PI-.383,-.008)
	await tick(63)
	check(g.r.progress>.346 and g.r.progress<.707 and g.r.clearance==0.,"moving inside shield")
	if show:await capture("E" if i==0 else "M")
	if i==1 and not stride:await face(PI,.015)
	check(await untilphase(C.Phase.PIN,146),"arrive at opposite face")
	key(KEY_E,false)
	check(g.r.clearance==0. and g.r.bolt<1. and g.r.notch!=prev,"indexed with shutters still down")
	if i==1 and show:
		check(await untilphase(C.Phase.SEALED,39),"sealed event")
		check(g.r.marked and not g.r.seen and g.r.taps==0,"cannot pre-witness")
		await tick(28)
		if show:await capture("N")
		check(g.r.taps>=2 and g.r.taps<=3 and not g.r.seen and g.r.clearance==0.,"two prints behind sealed glass")
		await tick(62)
		await capture("O")
		check(g.r.taps==5 and g.r.clearance==0. and g.hall.shutters_down() and g.r.lapped,"five separated touches before release")
		check(g.r.seen!=stride,"notice only if actually facing glass")
	check(await untilphase(C.Phase.OPEN,240),"wait for full release")
	check(g.r.clearance==C.TOP and g.hall.lit==g.r.notch and g.hall.lined_up(g.r.notch),"only lined-up permission")
	if i==1 and show:
		if not stride:await face(PI-.619,-.047)
		await capture("P")
		if not stride:
			check(g.sub.text.begins_with("向左") or g.sub.text.begins_with("Left"),"exit cue from the closed side")
			await face(PI+.662,-.047)
			check(g.sub.text.begins_with("走青灯") or g.sub.text.begins_with("Through"),"exit cue tracks eye, not fixed left")
			if small:await capture("P2")
		else:
			check(g.sub.text.begins_with("转身") or g.sub.text.begins_with("Turn"),"exit cue without a forced look")
	elif i==0 and show:
		await face(-.607,.011)
		await capture("F")
	if not stride or i==0:await face(face0,-.032)

func journey(first:bool)->void:
	var h:=-C.BAY if first else C.BAY
	var sign0:=1. if first else -1.
	var yaw0:=.0 if first else PI
	# In the unobserved control, sidestep to the exit before looking down it.
	# Turning in place would legitimately show the still-wet palm.
	if stride and not first:await face(.0,-.087)
	else:await face(yaw0,-.087)
	check(await go(0,h),"centre handover aisle")
	if stride and not first:await face(yaw0,-.087)
	check(await go(2,sign0*6.07),"approach grille")
	if first:await capture("G")
	if alternate:
		var edge0:=.826 if first else -.826
		check(await go(0,h+edge0),"stand at outer jamb")
		key(KEY_W,true)
		await tick(31)
		key(KEY_W,false)
		check(absf(g.actor.position.z)>3.416,"near edge remains inside shroud")
		check(await go(2,sign0*6.13) and await go(0,h),"retreat from edge")
	check(await go(2,sign0*C.SCREEN),"stand under screen")
	if alternate:
		await tap(KEY_E)
		await tap(KEY_SPACE)
		await tick(78)
		check(g.r.phase==C.Phase.OPEN and g.r.clearance==C.TOP and g.actor.is_on_floor(),"under gate, jump+press no pinch")
	check(await go(2,sign0*2.68),"walk inside rotating slot")
	if first:await capture("H")
	else:await capture("Q")
	if first and photos:
		await face(.973,-.123)
		await capture("I")
		await face(yaw0,-.055)
	if alternate:
		check(await go(2,sign0*6.201),"reverse on foot")
		check(await go(2,sign0*2.027),"re-enter same slot")
	check(await go(2,-sign0*5.982,325),"through fixed opposite threshold")
	check(await go(2,-sign0*7.91),"step well clear of grilles")
	if first:
		check(g.r.reached and not g.r.home,"back chamber visited")
		await capture("J")
		check(await go(0,.0),"walk to second wheel")
		if not stride:
			await face(2.824,-.158)
			await capture("K")
	else:
		check(g.r.home and not g.r.finished,"correct return bay")
		await capture("R")
		check(await go(0,C.EXIT.x),"rejoin return corridor")
		check(await go(2,13.931),"doorway")
		await capture("S")
		check(await go(2,16.319),"physical handover line")
		await tick(7)
		await capture("T")

func boot()->void:
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"body camera grounded")
	check(g.quality.low==OS.get_cmdline_user_args().has("--turn-low"),"quality entry")
	await capture("A")
	if not photos:
		await tap(KEY_SPACE)
		await tick(6)
		check(g.actor.position.y>.316,"jump")
		await tick(47)
		await tap(KEY_F)
		await tap(KEY_B)
		check(g.rig.figure.visible and g.rig.beam.visible,"third-person clothing and flashlight")
		await tap(KEY_F)
		await tap(KEY_B)
		await face(-.482,.193)
		check(absf(g.yaw+.482)<.003 and absf(g.pitch-.193)<.003,"look in both axes")
		await face(0.,-.068)
		await tap(KEY_ESCAPE)
		var tick0:float=g.age
		var is_en:bool=g.english
		await tap(KEY_F3)
		check(g.paused and g.age==tick0 and g.english!=is_en and g.english==g.hall.english,"pause and language")
		await tap(KEY_F3)
		await tap(KEY_ESCAPE)
		await tap(KEY_F1)
		check(g.simple and g.head.text=="" and g.sub.text=="","reduced HUD")
		await tap(KEY_F1)
	if alternate:await hit_front()
	else:
		check(await go(0,-3.61),"front aisle")
		check(await go(2,10.197),"see rotor")
		await face(-.292,-.226)
		await capture("B")
		await face(.0,-.067)
		check(await go(2,7.90),"stand at A")
	if alternate:await bump_wheel()

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	stride=args.has("--stride")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	pilot=args.has("--pilots")
	small=pilot or args.has("--tight")
	without_ui=photos and args.has("--clear")
	proofdir=OS.get_environment("TURN_QA").path_join("clear" if without_ui else ("pilots" if pilot else ("tight" if small else "low")))
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	var before:=Time.get_ticks_usec()
	if not args.has("--turn-test") or change_scene_to_file("res://turnbay/vault.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	print("TURN_TIMING scene-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	if without_ui:g.head.get_parent().visible=false
	for step in 9:
		if g.actor.is_on_floor():break
		await physics_frame
	print("TURN_TIMING grounded-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	await tick(21)
	last_pos=g.actor.position
	physics_frame.connect(scan)
	print("TURN_GEOMETRY ",g.hall.ledger," uploaded=",g.hall.rows," scale=",root.scaling_3d_scale)
	await boot()
	await wheel(0,true)
	if alternate:
		await wheel(0,false)
		check(g.r.passes==2 and g.r.notch==0 and not g.r.marked,"wrong way round does not leak ending")
		await wheel(0,false)
	await journey(true)
	if err<8:await wheel(1,true)
	if alternate and err<8:
		await wheel(1,false)
		check(g.r.passes==5 and g.r.notch==1 and g.r.marked,"reverse back deck")
		await face(.0,-.09)
		check(await go(0,-C.BAY) and await go(2,6.478),"physical return all the way to front")
		check(not g.r.home and not g.r.finished,"no phantom finish after retreat")
		check(await go(2,-7.905) and await go(0,.0),"physical return to reverse station")
		await wheel(1,false)
	if err<8:await journey(false)
	check(g.r.finished and g.r.notch==0 and g.r.passes==(6 if alternate else 2),"finish with correct turns")
	check(g.r.seen!=stride and (not g.r.seen or witness_time>0.),"optional visual branch")
	check(g.sound.hits[6]==3 and g.sound.hits[7]==2 and g.sound.hits[8]==1,"five finger cues not duplicated")
	check(rack_samples>263 and screen_samples>37 and seam>171 and window_time>99,"actual sealed and passage coverage")
	check(trap==0 and loss==0 and intrusion==0 and pinch==0 and flashed==0 and aperture>1.778,"no obstruction, early signal or hidden jump")
	check(g.hall.lock_checks>=1100 and g.hall.lock_faults==0 and g.hall.index_checks>43 and g.hall.index_faults==0,"four real lock rays and alignment rays")
	check(min_y>-.11 and peak_stride<.064,"floor / no teleport")
	check(overflow==0,"HUD width")
	if photos:
		check(g.sound.channels.size()==11 and g.sound.count>21,"active real 3D channels")
		for ch in g.sound.channels:check(not ch.playing and not ch.stream_paused,"stopped "+str(ch.name))
	print("TURN_TRAVEL metres=",distance0," age=",g.age," samples=",samples," max=",peak_stride," min_y=",min_y," blocks=",trap,",",loss,",",intrusion,",",pinch,",",flashed,",",overflow," aperture=",aperture," stopped_at_arc=",held_at_arc," closest=",min_gap," locksamples=",screen_samples," sleeve=",seam," spinframes=",rack_samples," print_sealed=",window_time," witness=",witness_time," lock_rays=",g.hall.lock_checks," index_rays=",g.hall.index_checks," audio=",g.sound.hits," played=",g.sound.count)
	physics_frame.disconnect(scan)
	if g.r.finished:
		key(KEY_R,true)
		await scene_changed
		g=current_scene
		key(KEY_R,false)
		await tick(9)
		check(g.r.notch==0 and not g.r.marked and g.r.taps==0 and g.actor.is_on_floor() and g.rig.hands.visible,"real restart")
	else:err+=1
	if args.has("--exit"):
		await tap(KEY_ESCAPE)
		if not g.paused:quit(5);return
		key(KEY_Q,true)
		await scene_changed
		key(KEY_Q,false)
		await tick(19)
		var restored:bool=current_scene.scene_file_path=="res://office.tscn" and absf(root.scaling_3d_scale-1.)<.0001
		print("TURN_TITLE scene=",current_scene.scene_file_path," scale=",root.scaling_3d_scale," restored=",restored)
		checks+=1
		if not restored:err+=1
	else:
		g.pause_game(true)
		g._release()
	print("TURN_ROUTE pad=",pad," reverse=",alternate," stride=",stride," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+157
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
