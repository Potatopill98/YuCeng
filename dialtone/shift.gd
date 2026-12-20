extends Node3D
## Single-player development preview. No save, campaign or network writes.
const R:=preload("res://dialtone/filter.gd")
const DESTINATION:="res://office.tscn"
var state:=R.new()
var hall:=preload("res://dialtone/site.gd").new()
var quality:=preload("res://dialtone/policy.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var sound:=preload("res://dialtone/acoustics.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var progress:=Label.new()
var reticle:=Label.new()
var keys:Dictionary={}
var pad_latched:Dictionary={}
var hop:=false
var paused:=false
var closed:=false
var english:=false
var no_hud:=false
var testing:=false
var yaw:=.0
var pitch:=-.106
var owns:=false
var prior_quit:=true
var prior_mouse:=Input.MOUSE_MODE_VISIBLE
var spare:=""
var total_xz:=.0
var invalid:=0
var pending:=0
var focus:=-1
var soft:=false
var last_hit:=-5.
var last_word:=""

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	testing=args.has("--dial-test")
	english=args.has("--dial-en")
	soft=args.has("--dial-soft")
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#1d211e")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#bbc5b9")
	air.ambient_light_energy=.172
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#66706b")
		air.fog_light_energy=.124
		air.fog_density=.0236
		air.fog_height=.0
		air.fog_sky_affect=.06
	var env:=WorldEnvironment.new()
	env.environment=air
	add_child(env)
	actor.name="ClinicWorker"
	actor.collision_layer=4
	actor.collision_mask=11
	actor.floor_snap_length=.203
	actor.platform_floor_layers=0
	actor.floor_constant_speed=true
	actor.add_child(eye)
	add_child(actor)
	actor.spawn_at(R.START,true)
	eye.position=Vector3.UP*1.568
	eye.fov=74.
	eye.near=.054
	eye.far=65.
	eye.rotation.x=pitch
	eye.current=true
	add_child(sound)
	add_child(rig)
	rig.build(eye,sound)
	hall.build(self,rig.grain)
	hall.set_language(english)
	hall.soften(soft)
	hall.tick(state)
	sound.tick(state)
	add_child(quality)
	quality.open(get_viewport(),args.has("--dial-low"))
	prior_quit=get_tree().auto_accept_quit
	prior_mouse=Input.mouse_mode
	owns=true
	get_tree().auto_accept_quit=false
	overlay()
	info()
	Input.joy_connection_changed.connect(disconnect_pad)
	if not testing and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		get_window().focus_exited.connect(focus_lost)

func overlay()->void:
	var sky:=CanvasLayer.new()
	add_child(sky)
	for t:Label in [head,sub,progress,reticle]:
		sky.add_child(t)
		t.mouse_filter=Control.MOUSE_FILTER_IGNORE
		t.add_theme_color_override("font_color",Color("#ece1c6") if t!=sub else Color("#ecf0eb"))
		t.add_theme_color_override("font_outline_color",Color("#131b20"))
		t.add_theme_constant_override("outline_size",7)
		t.add_theme_font_size_override("font_size",32 if t==head else 25)
		t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	head.offset_top=-137
	head.offset_bottom=-85
	sub.offset_top=-91
	sub.offset_bottom=-36
	progress.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	progress.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	progress.offset_left=58
	progress.offset_right=796
	progress.offset_top=41
	progress.offset_bottom=83
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.text="·"

func set_pause(value:bool)->void:
	if state.finished:return
	paused=value
	keys.clear()
	pad_latched.clear()
	controls.wipe()
	hop=false
	pending=0
	sound.paused(value)
	rig.boot_sound.stream_paused=value
	if not testing and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	info()

func focus_lost()->void:
	if not paused and not state.finished:set_pause(true)

func disconnect_pad(device:int,present:bool)->void:
	if not present and device==controls.index:
		controls.index=-1
		controls.wipe()
		if controls.source_pad:focus_lost()

func stop_voice(release:=false)->void:
	sound.stop(release)
	rig.boot_sound.stream_paused=false
	rig.boot_sound.stop()
	if release:rig.boot_sound.stream=null

func restore()->void:
	if not owns:return
	owns=false
	if is_instance_valid(quality):quality.restore()
	Input.mouse_mode=prior_mouse
	get_tree().auto_accept_quit=prior_quit
	stop_voice(true)

func _exit_tree()->void:restore()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and owns and not closed:
		handoff(-1)

func handoff(where:int)->void:
	if closed:return
	closed=true
	var scene:=get_tree()
	restore()
	if testing:print("DIAL_HANDOFF route=",where," scale=",get_viewport().scaling_3d_scale," msaa2=",get_viewport().msaa_2d," screen=",get_viewport().screen_space_aa," auto=",scene.auto_accept_quit)
	var since:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-since<151:
		await scene.process_frame
	if where<0:scene.quit()
	elif where==0:scene.reload_current_scene()
	elif scene.change_scene_to_file(DESTINATION)!=OK:
		push_error("Clinic could not enter existing office path.")
		scene.quit(4)

func look(direction:Vector2)->void:
	yaw=wrapf(yaw-direction.x,-PI,PI)
	pitch=clampf(pitch-direction.y,-1.371,1.371)
	eye.rotation=Vector3(pitch,yaw,.0)

func _input(event:InputEvent)->void:
	if closed:return
	if event is InputEventMouseMotion:
		if not paused and not state.finished:
			var delta:Vector2=event.screen_relative if not event.screen_relative.is_zero_approx() else get_viewport().get_final_transform().basis_xform(event.relative)
			if delta.length_squared()>2.:controls.source_pad=false
			look(delta*.00231)
		return
	if event is InputEventJoypadMotion:
		if not paused and not state.finished:controls.axis(event.device,event.axis,event.axis_value)
		return
	var key:=KEY_NONE
	if event is InputEventKey:
		if event.echo:return
		key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if not event.pressed:
			keys.erase(key)
			return
		controls.source_pad=false
		if keys.has(key):return
		if not paused and not state.finished:keys[key]=true
	elif event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		if not event.pressed:
			pad_latched.erase(event.button_index)
			return
		if pad_latched.has(event.button_index):return
		pad_latched[event.button_index]=true
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_B:key=KEY_Q if state.finished else KEY_ESCAPE
			JOY_BUTTON_BACK:
				if paused or state.finished:key=KEY_Q
			JOY_BUTTON_X:key=KEY_E
			JOY_BUTTON_LEFT_STICK:key=KEY_F4
			JOY_BUTTON_A:key=KEY_R if paused or state.finished else KEY_SPACE
			JOY_BUTTON_Y:key=KEY_F2 if paused else KEY_F
			JOY_BUTTON_LEFT_SHOULDER:
				key=KEY_F3 if paused else KEY_Q
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_B
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
	else:return
	match key:
		KEY_ESCAPE:set_pause(not paused)
		KEY_Q,KEY_R:
			if paused or state.finished:handoff(1 if key==KEY_Q else 0)
			elif key==KEY_Q:pending=-1
		KEY_E:
			if not paused and not state.finished:pending=1
		KEY_F4:
			if paused:
				soft=not soft
				hall.soften(soft)
				spare=tx("柔光","REDUCED GLARE") if soft else tx("正常亮度","STANDARD LIGHT")
				info()
		KEY_F1:
			no_hud=not no_hud
			info()
		KEY_F2:
			if paused:
				quality.select(not quality.low)
				spare=tx("画质　低","QUALITY  LOW") if quality.low else tx("画质　标准","QUALITY  STANDARD")
				info()
		KEY_F3:
			if paused:
				english=not english
				hall.set_language(english)
				spare=tx("中文","ENGLISH")
				info()
		KEY_SPACE:
			if not paused and not state.finished and actor.can_start_ground_jump():hop=true
		KEY_H:
			if not (paused or state.finished):
				no_hud=false
				live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not state.finished:rig.shoulder=not rig.shoulder
		KEY_F:
			if not paused and not state.finished:rig.visible_torch=not rig.visible_torch

func sight(p:Vector3)->bool:
	var y:=p-eye.global_position
	if (-eye.global_basis.z).dot(y.normalized())<.742:return false
	var box:=get_viewport().get_visible_rect()
	if not eye.is_position_in_frustum(p) or not box.grow(-box.size.y*.064).has_point(eye.unproject_position(p)):return false
	var ray:=PhysicsRayQueryParameters3D.create(eye.global_position,p,1,[actor.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func can_touch(i:int)->bool:
	if i<0 or i>2 or not actor.is_on_floor():return false
	var target:Vector3=R.Rx[i] if i<2 else R.MID
	var p:=actor.position
	var dz:=p.z-target.z
	if absf(p.x-target.x)>1.563 or dz<.43 or dz>2.736:return false
	var source:=p+Vector3.UP*1.572
	var front:=target+Vector3.BACK*.238
	if (front-source).normalized().dot(-eye.global_basis.z)<.743:return false
	var ray:=PhysicsRayQueryParameters3D.create(source,front,1,[actor.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func nearby()->int:
	if state.isolated:return -1
	if state.trapped:return 2 if can_touch(2) else -1
	for i in 2:
		if can_touch(i):return i
	return -1

func witness()->bool:
	var p:=actor.position
	if rig.shoulder or absf(p.x-R.MID.x)>1.352 or p.z-R.MID.z<1.061 or p.z-R.MID.z>3.249 or not actor.is_on_floor():return false
	for q:Vector3 in [R.STOP+Vector3(-.424,.474,.29),R.STOP+Vector3(.421,-.389,.497),R.FLAG+Vector3(-.452,.557,.243),R.FLAG+Vector3(.393,.557,.243),R.SOCKET+Vector3(.171,.066,.103),R.PLUG+Vector3(.078,-.195,.213)]:
		if not sight(q):return false
	return true

func use_control()->void:
	var delta:=pending
	pending=0
	if delta==0:return
	focus=nearby()
	if focus>=0 and focus<2:
		var before:int=state.dial[focus]
		state.step(focus,delta)
		if state.dial[focus]==before:
			last_hit=state.age
			last_word=tx("已到尽头，换方向。","End stop. Turn the other way.")
	elif focus==2 and delta==1:
		state.disconnect_pair()
	elif not actor.is_on_floor():
		last_hit=state.age
		last_word=tx("落地后再操作。","Land first.")

func walk(dt:float)->void:
	var stick:=controls.look_vector()
	if not stick.is_zero_approx():look(stick*Vector2(2.311,1.816)*dt)
	var f:=Vector2(float(keys.has(KEY_D))-float(keys.has(KEY_A)),float(keys.has(KEY_S))-float(keys.has(KEY_W)))
	if f.is_zero_approx():f=controls.move_vector()
	var prev:=actor.position
	actor.drive(dt,f,yaw,pitch,rig.visible_torch,keys.has(KEY_SHIFT),keys.has(KEY_CTRL),hop,Vector3.ZERO,minf(f.length(),1.0))
	hop=false
	eye.position.y=1.568-actor.crouch_drop()
	var distance:=actor.position-prev
	total_xz+=Vector2(distance.x,distance.z).length()
	rig.update(dt,actor,eye,yaw,pitch,f.length_squared()>.001 and distance.length_squared()>.00007)
	if actor.position.y<-.025 or absf(actor.position.x)>9.98 or actor.position.z>10.34 or actor.position.z< -26.74:
		invalid+=1

func _physics_process(dt:float)->void:
	if paused or closed or state.finished:return
	use_control()
	state.advance(dt,actor.position)
	hall.tick(state)
	if not state.finished:walk(dt)
	focus=nearby()
	sound.tick(state)
	if not state.both_seen and state.isolated:state.observe(dt,witness())
	if state.finished:
		stop_voice()
		if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	info()

func tx(z:String,e:String)->String:return e if english else z

func info()->void:
	var pad:=controls.source_pad
	var a:=""
	var b:=""
	var c:=""
	if paused:
		a=tx("回读    /    暂停","READBACK   /   PAUSED")
		b=tx("Esc 继续　R 重来　Q 返回　F2 画质　F3 语言　F4 柔光","Esc Resume   R Restart   Q Return   F2 Quality   F3 Language   F4 Soft light")
		if pad:b=tx("菜单 继续　A 重来　查看 返回　Y 画质　LB 语言　按左摇杆 柔光","Menu Resume   A Restart   View Return   Y Quality   LB Language   LS Soft light")
		c=spare
	elif state.finished:
		a=tx("两路已停送。西间交班。","Both sends stopped. West booth signed out.")
		if state.both_seen:a=tx("插头还在外面。「请跟读」翻起来了。","Still unplugged. The REPEAT card turned up.")
		b=tx("R 重来　 Q 返回","R Restart    Q Return") if not pad else tx("A 重来　 B 返回","A Restart    B Return")
	elif not no_hud:
		var p:=actor.position
		if state.age<4.642:c=tx("岭川市    /    旧语训中心","LINGCHUAN   /   OLD VOICE LAB")
		if not state.trapped:
			if state.age>=4.642:c=tx("校音    ","Isolate    ")+str(int(state.seat[0]==R.LOCK)+int(state.seat[1]==R.LOCK))+" / 2"
			if focus>=0:
				var z:=focus
				var goal:=tx("甲台    断音强、连音弱","A   Bursts high, band low") if z==0 else tx("乙台    连音强、断音弱","B   Band high, bursts low")
				a=goal
				b=tx("Q 向左　E 向右　两根针都要进粗线","Q Left    E Right    Both needles inside the bold marks")
				if pad:b=tx("LB 向左　X 向右　两根针都要进粗线","LB Left    X Right    Both needles inside the bold marks")
				if state.ready(z):b=tx("保持不动，等牌子升起。","Leave the dial still until the tab rises.")
				if state.seat[z]==R.LOCK:
					a=tx("这台已分清。","This receiver is clear.")
					b=tx("沿西廊去另一头的乙台。","Take the west aisle to B at the far end.") if z==0 else tx("回到来时的甲台。","Return to A by the entrance.")
			elif p.z>1.495:
				b=tx("两路声音串了。先走近甲台，看表针就能调。","Two signals overlap. Approach A. Use the needles, no sound needed.")
			elif p.x>2.31:
				b=tx("东廊是监听席。乙台在尽头左侧。","East monitoring aisle. B is on the left at the far end.") if p.z> -13.584 else tx("乙台在两廊之间。原路可回。","B is between the aisles. You can walk back.")
			elif p.z< -14.041 and p.x< -2.72:
				b=tx("两台都分清，西间才开门。乙台靠中间。","Isolate both sets to open the booth. B is in the middle.")
			else:
				b=tx("两台都要调准。甲在入口，乙在另一头。","Isolate both sets. A at the entrance, B at the far end.")
		elif not state.isolated:
			if focus==2:b=tx("E    拉下发送闸","E    Cut both sends") if not pad else tx("X    拉下发送闸","X    Cut both sends")
			elif p.z> -18.193:b=tx("两台已分清。进入西练习室。","Both clear. Enter the west booth.")
			else:b=tx("离室前，拉下双路发送闸。","Cut both sends before leaving.")
		elif state.off_age>4.191 and (p.x< -6.881 or state.off_age>8.311):b=tx("从西间左侧出口交班。","Leave by the exit on the left.")
		if state.age-last_hit<1.011:b=last_word
	head.text=a
	sub.text=b
	progress.text=c
	live_keys.visible=not no_hud
	live_keys.preview(head,sub,progress,paused or state.finished,english,controls.source_pad,false)
	reticle.visible=not paused and not state.finished and not no_hud and not state.isolated
