extends SceneTree
## Engine input playback: no position/progression/physics writes. Every gate
## uses the same body, actor, camera and controls as the standalone scene.
const C:=preload("res://closingshift/level.gd")
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_SHIFT:JOY_BUTTON_LEFT_SHOULDER,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK,KEY_F1:JOY_BUTTON_RIGHT_STICK}
var g
var err:=0
var checks:=0
var pad:=false
var trial:=false
var away:=false
var photos:=false
var match_walk:=false
var clear_hud:=false
var picked:PackedStringArray
var folder:=""
var phase:=0
var previous:=C.START
var walks:=0.
var sprint:=.0
var chase:=.0
var peak:=.0
var peakwalk:=.0
var samples:=0
var failures_at:=[0,0,0]
var respawns:=0
var lowerings:=[0,0,0,0,0,0,0,0,0,0]
var passage:=[0,0,0,0,0,0,0,0,0,0]
var kept_open:=[0,0,0]
var rear:=0
var rear_dx:=99.
var turn_frames:=0
var brake:=0
var prior_rest:=.0
var down_ticks:=0
var bad:=[0,0,0,0,0,0,0,0]
var ages:=[]
var times:=[]
var heights:=Vector2(99.,-99.)
var last_y:=[3.163,3.163,3.163,3.163,3.163,3.163,3.163,3.163,3.163,3.163]
var counters:=[0,0,0,0,0,0,0,0,0,0]
var hidden_hint_frames:=0
var proofdir:=""
var original_close:=true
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
		print("FAIL ",desc," at ",g.actor.position," yaw=",g.yaw," stage=",g.r.stage," run=",g.r.in_run," threat=",g.r.approach," rest=",g.r.rest," open=",g.r.heights," signs=",g.head.text," / ",g.sub.text)

func tick(n:int)->void:
	for i in n:await physics_frame

func key(k:Key,on:bool,old_menu:=false)->void:
	if pad and not old_menu and MAP.has(k):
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


func capture(id:String)->void:
	if not photos:
		if match_walk:await tick((4-((Engine.get_physics_frames()+phase)%4))%4)
		return
	await RenderingServer.frame_post_draw
	if picked.size() and not id in picked:return
	var img:=root.get_texture().get_image()
	if img.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"save "+id)
	print("CS_FRAME ",id," ",img.get_size()," draw=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tri=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," yaw=",g.yaw," pitch=",g.pitch," chase=",g.r.seconds," clockwork=",g.r.clockwork," seen=",g.r.seen," lamps=",g.hall.states)
func scan()->void:
	if not is_instance_valid(g) or g.paused:return
	var p:Vector3=g.actor.position
	var c=g.r
	var ds:=Vector2(p.x-previous.x,p.z-previous.z).length()
	if c.rest>0.:down_ticks+=1
	if c.rest==0. and prior_rest>0.:
		respawns+=1
		if p.distance_to(C.advance_point(c.stage))>.001 or down_ticks<94 or down_ticks>96:bad[1]+=1
		ages.append(down_ticks)
		down_ticks=0
	else:
		if ds>.127:bad[0]+=1
		peak=maxf(peak,ds)
		walks+=ds
		if g.run_speed==C.RUN:
			sprint=maxf(sprint,ds*60.)
			chase+=ds
		else:peakwalk=maxf(peakwalk,ds*60.)
	heights=Vector2(minf(heights.x,p.y),maxf(heights.y,p.y))
	if p.y<-.014 or p.y>.938 or p.z>5.58 or p.z< -157.7 or absf(p.x)>5.017:bad[2]+=1
	if c.in_run:
		if not g.hall.props.Porter.visible or g.hall.props.Porter.position.distance_to(c.hunter)>.057:bad[3]+=1
		if c.seconds<.23:
			rear+=1
			rear_dx=minf(rear_dx,c.hunter.z-p.z)
		if g.simple and g.chip.text=="" and g.head.text=="" and g.sub.text=="":hidden_hint_frames+=1
	elif g.hall.props.Porter.visible and c.rest<=0.:bad[3]+=1
	for i in C.N:
		var h:float=c.heights[i]
		var center:=C.latch(i)
		var near:=absf(p.z-center.z)
		if last_y[i]-h>.0001:lowerings[i]+=1
		last_y[i]=h
		if absf(h-g.hall.gates[i].position.y)>.00002:bad[4]+=1
		var flat:=Vector2(maxf(.0,absf(p.x-center.x)-C.width(i)*.5),maxf(.0,near-.1155)).length_squared()
		if flat<pow(C.RADIUS-.004,2.) and h<p.y+C.HEIGHT-C.RADIUS+sqrt(C.RADIUS*C.RADIUS-flat)-.006:
			if bad[5]<3:print("CS_COLLISION i=",i," p=",p," clearance=",h," horizontal=",sqrt(flat))
			bad[5]+=1
		if -previous.z<C.line(i) and -p.z>=C.line(i) and ds<.129:
			passage[i]+=1
			if i>0 and i%3!=0:
				if C.lane(i)*p.x>=0. or absf(p.x)<.684:bad[6]+=1
			elif i>0 and h-p.y>1.79:kept_open[i/3-1]+=1
		if c.count[i]>0:counters[i]|=1<<(c.count[i]-1)
	if samples%4==0:
		for line in [g.chip,g.head,g.sub]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-121.:bad[7]+=1
	if c.clockwork>=.54 and c.clockwork<=1.67:turn_frames+=1
	previous=p
	prior_rest=c.rest
	samples+=1

func across(x:float,limit:=114)->void:
	var dir:=signf(x-g.actor.position.x)
	if absf(x-g.actor.position.x)<.062:return
	var k:=KEY_A if dir<0. else KEY_D
	key(k,true)
	for _i in limit:
		await physics_frame
		if (x-g.actor.position.x)*dir<=.046 or g.r.rest>0.:break
	key(k,false)

func advance(s:float,limit:=416)->void:
	for _i in limit:
		if -g.actor.position.z>=s or g.r.finished or g.r.rest>0.:return
		await physics_frame
	check(false,"blocked before "+str(s))

func start_walk(reverse:=false)->void:
	if g.r.sample_done:key(KEY_SHIFT,true)
	key(KEY_S if reverse else KEY_W,true)
func stop_walk(reverse:=false)->void:
	key(KEY_S if reverse else KEY_W,false)
	key(KEY_SHIFT,false)

func basics()->void:
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"ground, first person, camera")
	check(g.quality.low==OS.get_cmdline_user_args().has("--cs-low"),"requested quality on entrance")
	await capture("A")
	if not match_walk:
		await tap(KEY_SPACE)
		await tick(11)
		check(g.actor.position.y>.322,"real jump")
		await tick(43)
		await tap(KEY_F)
		await tap(KEY_B)
		check(g.rig.figure.visible and g.rig.beam.visible,"shoulder and lamp")
		await tap(KEY_B)
		await tap(KEY_F)
		await face(-.412,.139)
		check(absf(g.yaw+.412)<.004 and absf(g.pitch-.139)<.003,"camera axes")
		await face(0.,-.079)
		await tap(KEY_ESCAPE)
		var was:float=g.age
		var en:bool=g.english
		await tap(KEY_F3)
		check(g.paused and was==g.age and g.english!=en and g.hall.english==g.english,"pause and locale")
		await tap(KEY_F3)
		await tap(KEY_ESCAPE)
		await tap(KEY_F1)
		check(g.simple and g.head.text=="" and g.sub.text=="" and g.chip.text=="","hints off")
		await tap(KEY_F1)
	if clear_hud:await tap(KEY_F1)
	start_walk()
	await advance(-2.879)
	check(not g.r.in_run and g.hall.states[0]==3. and g.run_speed==C.WALK,"first bell at walking pace")
	await capture("B")
	if trial and not match_walk:
		if pad:await tap(KEY_ESCAPE)
		else:g._lost_focus()
		var elapsed:float=g.r.clocks[0]
		await tick(22)
		check(g.paused and g.r.clocks[0]==elapsed,"focus/pause holds live demo")
		stop_walk()
		await tap(KEY_ESCAPE)
		start_walk()
	await advance(-.48)
	check(g.hall.states[0]==1. and g.r.heights[0]==C.OPEN,"one lamp before movement")
	await capture("C")
	await advance(2.345)
	check(g.r.heights[0]>.08 and g.r.heights[0]<2.34,"visible first drop")
	await capture("D")
	await tick(37)
	check(-g.actor.position.z<4.638 and g.r.heights[0]==0. and g.r.failures==0,"actual closed demo; body unharmed")
	await advance(10.177)
	stop_walk()
	await tick(7)
	check(g.r.sample_done and g.r.heights[0]==C.OPEN and g.sound.hits[4]==1 and not g.r.in_run,"automatic demo reset")
	await capture("E")

func wait_retry(leg:int,turn:bool)->void:
	var n:=respawns
	for _i in 218:
		if g.r.rest>0.:break
		await physics_frame
	stop_walk(turn)
	check(g.r.rest>0. and g.r.stage==leg and not g.r.in_run,"local capture "+str(leg))
	if turn:await face(.0,-.079)
	for _i in 119:
		if respawns>n:break
		await physics_frame
	check(respawns==n+1 and g.r.stage==leg and g.actor.position.distance_to(C.advance_point(leg))<.01,"short retry before same red line")
	for i in 3:
		var gate:=leg*3+1+i
		check(g.r.clocks[gate]<0. and g.r.heights[gate]==C.OPEN and g.r.secured[i]==(i<leg),"exact previous progress")
	await tick(17)
	check(not g.r.in_run and g.r.rest==0. and not g.hall.props.Porter.visible,"release and no lingering pursuer")
	failures_at[leg]+=1

func wrong(leg:int)->void:
	var base:float=C.BEGIN[leg]
	if leg==0:
		await across(C.lane(1))
		await face(PI,-.047)
		start_walk(true)
		await advance(base+5.73)
		check(g.r.in_run and g.r.hunter.z>g.actor.position.z+3. and g.sound.rear.z>g.actor.position.z,"silhouette and footfalls behind")
		await capture("F")
		await advance(base+12.459)
		for _i in 101:
			if g.r.approach<3.12 or g.r.rest>0.:break
			await physics_frame
		await capture("G")
		check(-g.actor.position.z<base+12.678 and g.r.heights[1]>=.0 and g.r.heights[1]<1.489 and g.r.in_run,"first shutter blocks wrong lane")
		await wait_retry(leg,true)
	if leg==1:
		await across(C.lane(5))
		start_walk()
		await advance(base+17.15)
		await capture("L")
		await advance(base+23.775)
		await capture("M")
		await advance(base+26.167)
		await tick(14)
		check(g.r.in_run and g.r.heights[5]<1.493 and -g.actor.position.z<base+26.361,"dummy shortcut ends at locked stock room")
		await wait_retry(leg,false)
	if leg==2:
		start_walk()
		await advance(base+.577)
		stop_walk()
		await tick(23)
		check(g.r.in_run and g.r.approach>2. and g.r.approach<4.8,"refusing to move, pressure approaches")
		await wait_retry(leg,false)

func section(leg:int)->void:
	var base:float=C.BEGIN[leg]
	if trial:await wrong(leg)
	check(g.r.stage==leg and not g.r.in_run,"safe before leg "+str(leg))
	start_walk()
	await advance(base+.527)
	var lead:float=g.r.approach
	await advance(base+1.239)
	var i:=leg*3+1
	check(g.hall.states[i]==3. and g.hall.states[i+1]<0. and g.hall.states[i+2]==4.,"fork 1 armed by crossing, no clock on refuge")
	await across(-C.lane(i))
	await advance(base+5.187)
	await capture(["H","K","O"][leg])
	check(C.lane(i)*g.actor.position.x< -4.926 and g.r.in_run and g.r.approach>lead,"first kiosk and speed margin")
	await advance(base+9.649)
	if leg==0:await capture("I")
	await advance(base+16.344)
	check(g.r.heights[i]==0. and g.hall.states[i+1]>=2.,"opposite lane at fixed position, second fork armed")
	await across(-C.lane(i+1))
	await advance(base+21.667)
	if leg==1:await capture("N")
	if leg==2:await capture("P")
	check(C.lane(i+1)*g.actor.position.x< -4.83 and g.r.in_run,"second kiosk clear")
	await advance(base+32.242)
	check(g.r.heights[i+1]==0. and g.r.heights[i+2]>=2.39,"wrong side shut, refuge still open")
	await across(.0)
	await advance(base+35.179)
	if leg==0:await capture("J")
	if leg==0 and trial:
		await advance(base+39.192)
		stop_walk()
		await tick(27)
		check(g.r.in_run and g.r.heights[3]>2.38 and g.r.approach>1.12,"standing under actual doorway, still open")
		start_walk()
	await advance(base+39.849)
	stop_walk()
	check(g.r.stage==leg+1 and not g.r.in_run and g.r.secured[leg],"secured leg "+str(leg))
	times.append(snappedf(g.r.seconds,.001))
	if trial and leg==0:
		var count:int=g.r.safety_ticks
		key(KEY_S,true)
		await tick(9)
		key(KEY_S,false)
		var h:float=g.r.heights[3]
		await tap(KEY_B)
		await tick(7)
		await capture("J2")
		await tap(KEY_B)
		await tick(5)
		check(g.r.safety_ticks>count and g.r.heights[3]==h and h>2.153,"occupied moving door comes to a real stop")
		brake=g.r.safety_ticks-count
		key(KEY_S,true)
		await tick(24)
		key(KEY_S,false)
		await tick(25)
		check(g.r.heights[3]>=2.38 and -g.actor.position.z<base+38.2,"walk-back stays recoverable")
		await tap(KEY_B)
		await face(.0,-.339)
		start_walk()
		await advance(base+40.197)
		await capture("J3")
		stop_walk()
		check(g.rig.figure.visible and -g.actor.position.z>base+40.14 and g.r.stage==leg+1,"standing fully beyond both lines")
		await tap(KEY_B)
		await face(.0,-.079)
	start_walk()
	await advance(base+41.09)
	stop_walk()
	await tick(58)
	check(g.r.heights[i+2]==0. and g.r.stage==leg+1 and not g.r.in_run,"sealed behind runner and pressure released")

func reveal()->void:
	if away:
		await face(PI)
		start_walk(true)
		await advance(148.455)
		stop_walk(true)
		await tick(303)
		check(not g.r.saw_before and not g.r.seen and g.glimpses==0,"unseen ending not credited")
		await face(0.,-.071)
	else:
		start_walk()
		await advance(148.073)
		stop_walk()
		await tick(3)
		check(g.r.clockwork>0. and g.r.clockwork<.44 and g.r.saw_before and not g.r.seen,"spring out before the cat moves")
		await capture("R")
		await tick(49)
		check(g.r.twist>.117 and g.r.twist<.813 and g.r.sign_angle==0.,"turning while still closed")
		await capture("S")
		await tick(56)
		check(g.r.twist==1. and g.r.sign_angle>0. and g.r.sign_angle<1.,"shop sign begins turning")
		await capture("T")
		await tick(31)
		check(g.r.sign_angle==1. and g.r.paw>.501 and g.r.seen,"real sightline, open plate, first wave")
		await capture("U")
		await tick(65)
		check(g.r.paw>.501 and g.sound.hits[12]==2,"second wave and two porcelain ticks")
		await tick(47)
		check(g.r.paw<.001 and g.r.twist==1.,"ends once")
	await across(3.218)
	start_walk()
	await advance(149.28)
	await capture("V")
	await advance(155.91)
	stop_walk()
	await tick(3)
	check(g.r.finished and g.r.stage==3 and g.r.seen==(not away),"exit independent of optional story")
	await capture("W")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	trial=args.has("--challenge")
	away=args.has("--away")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	match_walk=photos or args.has("--match")
	clear_hud=args.has("--clear")
	folder="low"
	for arg in args:
		if arg.begins_with("--phase="):phase=int(arg.get_slice("=",1))
		if arg.begins_with("--pick="):picked=arg.get_slice("=",1).split(",",false)
		if arg.begins_with("--set="):folder=arg.get_slice("=",1).validate_filename()
	proofdir=OS.get_environment("CS_QA").path_join(folder)
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	original_close=auto_accept_quit
	if not args.has("--cs-test") or change_scene_to_file("res://closingshift/mall.tscn")!=OK:quit(2);return
	await scene_changed
	g=current_scene
	await tick(12)
	print("CS_TEST display=",DisplayServer.get_name()," engine=",Engine.get_version_info().string," physics=",Engine.physics_ticks_per_second," render=",RenderingServer.get_current_rendering_method()," low=",g.quality.low," scale=",root.scaling_3d_scale," pad=",pad," trial=",trial," away=",away," language=",g.english," device=",RenderingServer.get_video_adapter_name())
	previous=g.actor.position
	physics_frame.connect(scan)
	await basics()
	if err>0:quit(3);return
	for leg in 3:
		await section(leg)
		if err>0:quit(4);return
	await reveal()
	physics_frame.disconnect(scan)
	check(g.r.threshold_events==3 and g.r.failures==(3 if trial else 0),"exactly three releases, no unplanned deaths")
	check(respawns==g.r.failures and (not trial or failures_at==[1,1,1]),"only failed section reloaded")
	check(sprint>7.36 and sprint<7.39 and peakwalk<3.99 and chase>105.,"shared sprint pace and finite chase reserve")
	check(rear>24 and rear_dx>4.3,"approach from behind on every launch")
	check(kept_open.min()>=1 and passage.min()>=1,"actual crossing at all 10 doors")
	check(lowerings.min()>16 and (trial or counters.min()>=7),"animated movement and warning phases")
	check(g.sound.hits.slice(0,8).min()>=1 and g.sound.hits[8]==respawns and g.sound.hits.slice(9).min()>=1 and g.sound.hits[12]==2 and g.sound.hits[9]==3,"all sounds dispatched and no repeated release")
	check(bad.max()==0,"frame checks: speed, retry, bounds, pursuer, mesh, body, lane, UI")
	if clear_hud:check(hidden_hint_frames>1000,"no route HUD required")
	if trial:check(brake>=16,"physical brake sustained")
	print("CS_STATS samples=",samples," distance=",snappedf(walks,.001)," sprint_m=",snappedf(chase,.001)," sprint_mps=",snappedf(sprint,.001)," walk_mps=",snappedf(peakwalk,.001)," seconds=",times," max_ds=",peak," retry_ticks=",ages," brakes=",brake," height=",heights," no_ui=",hidden_hint_frames," turn=",turn_frames," glimpses=",g.glimpses," faults=",bad)
	print("CS_MECH crossing=",passage," retained=",kept_open," lowers=",lowerings," lights=",counters," rear=",rear," gap=",rear_dx," sound=",g.sound.hits," voices=",g.sound.count," uploads=",g.hall.uploads)
	key(KEY_R,true)
	await scene_changed
	g=current_scene
	key(KEY_R,false)
	await tick(15)
	check(g.r.stage==0 and not g.r.in_run and not g.r.finished and g.r.failures==0 and g.actor.position.distance_to(C.START)<.01 and g.hall.states[0]==-1.,"restart restores original entry")
	if args.has("--exit"):
		await tap(KEY_ESCAPE)
		if not g.paused:quit(5);return
		key(KEY_Q,true)
		await scene_changed
		key(KEY_Q,false)
		await tick(18)
		var restored:bool=current_scene.scene_file_path=="res://office.tscn" and absf(root.scaling_3d_scale-1.)<.0001 and auto_accept_quit==original_close
		print("CS_TITLE scene=",current_scene.scene_file_path," scale=",root.scaling_3d_scale," default_close=",auto_accept_quit," restored=",restored)
		checks+=1
		if not restored:err+=1
		if not restored or current_scene.mode>=0 or current_scene.joining or current_scene.settings_open:
			print("FAIL office not in original main menu")
			quit(6)
			return
		# Exercise the old office's own stop_audio() and menu action. Do not
		# quit the tree directly while the old room is still playing loops.
		# Let the old office load before using its menu. A rapid exit in two
		# early offscreen shader runs hung after scene-tree finalization.
		if DisplayServer.get_name()!="headless":
			var settle:=Time.get_ticks_msec()
			var frames:=0
			while Time.get_ticks_msec()-settle<3550 or frames<55:
				await process_frame
				frames+=1
			print("CS_STABLE old office before exit, ms=",Time.get_ticks_msec()-settle," draw ticks=",frames)
		# The old office menu handles keyboard only, including after a pad run.
		key(KEY_ESCAPE,true,true)
		await tick(2)
		key(KEY_ESCAPE,false,true)
		await tick(3)
		if current_scene.menu!=4 or current_scene.mode>=0:
			print("FAIL Esc does not select the old office quit row")
			quit(7)
			return
		checks+=1
		print("CS_MENU quit row=",current_scene.menu," selected by Esc, confirming via Enter")
		print("CS_ROUTE pad=",pad," trial=",trial," away=",away," ",checks," checks, ",err," failures")
		if err>0:quit(1);return
		key(KEY_ENTER,true)
		print("CS_MENU confirmation sent")
		await tick(31)
		printerr("FAIL menu quit did not exit")
		quit(8)
		return
	else:
		g.pause_game(true)
		g._release()
	print("CS_ROUTE pad=",pad," trial=",trial," away=",away," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+156
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)

func _finalize()->void:
	print("CS_FINALIZE: scene tree finalizing")