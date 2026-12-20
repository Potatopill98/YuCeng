extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://secondshift/relay.gd")
const FIRST=Rules.START
const SPEED=Rules.FOOT
var r:=Rules.new()
var hall:=preload("res://secondshift/floor.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://secondshift/echo.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var sprint_pad:=false
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=-.102
var age:=0.0
var live_input:=-1
var simple:=false
var paused:=false
var english:=false
var test:=false
var hop:=false
var message_time:=0.

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	test=args.has("--shift-test")
	english=args.has("--shift-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#0b141b")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a7b7c8")
	air.ambient_light_energy=.194
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#586f78")
		air.fog_light_energy=.184
		air.fog_density=.0169
		air.fog_height=.0
		air.fog_sky_affect=.53
	environment.environment=air
	add_child(environment)
	actor.collision_layer=1
	actor.platform_floor_layers=0
	add_child(actor)
	actor.spawn_at(FIRST,true)
	actor.add_child(eye)
	eye.position.y=1.57
	eye.current=true
	eye.rotation.x=pitch
	eye.fov=74.
	var steps:=preload("res://audio/boot_clicks.gd").new()
	add_child(steps)
	add_child(rig)
	rig.build(eye,steps)
	hall.build(self,rig)
	hall.set_language(english)
	hall.sync(r)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--shift-low"))
	add_child(sound)
	_make_ui()
	_info()
	Input.joy_connection_changed.connect(_controller)
	if not test and DisplayServer.get_name()!="headless":
		get_window().focus_exited.connect(_lost_focus)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _make_ui()->void:
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	for item in [chip,head,sub,dot]:
		canvas.add_child(item)
		item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for item in [head,sub,chip,dot]:
		item.add_theme_color_override("font_outline_color",Color("#080e0e"))
		item.add_theme_constant_override("outline_size",8)
		item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		item.add_theme_font_size_override("font_size",31 if item==head else 24)
		item.add_theme_color_override("font_color",Color("#f1e6cc") if item!=sub else Color("#d2dedb"))
		item.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	head.offset_top=-135
	head.offset_bottom=-82
	sub.offset_top=-84
	sub.offset_bottom=-31
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.text="·"
	chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	chip.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	chip.offset_left=61
	chip.offset_top=44
	chip.offset_right=705
	chip.offset_bottom=89

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and is_instance_valid(rig.boot_sound):
		_release()

func _lost_focus()->void:
	if not paused and not r.finished:pause_game(true)

func _controller(id:int,connected:bool)->void:
	if connected or id!=controls.index:return
	controls.index=-1
	controls.wipe()
	sprint_pad=false
	actor.cancel_intent()
	if controls.source_pad:_lost_focus()

func pause_game(yes:bool)->void:
	if r.finished:return
	paused=yes
	if yes:
		r.cancel(true)
		live_input=-1
	hop=false
	down.clear()
	controls.wipe()
	sprint_pad=false
	actor.cancel_intent()
	sound.hold(yes)
	if is_instance_valid(rig.boot_sound):rig.boot_sound.stream_paused=yes
	if not test and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if yes else Input.MOUSE_MODE_CAPTURED

func _look(v:Vector2)->void:
	yaw=wrapf(yaw-v.x,-PI,PI)
	pitch=clampf(pitch-v.y,-1.36,1.36)
	eye.rotation=Vector3(pitch,yaw,0)

func _release()->void:
	sound.stop()
	rig.boot_sound.stream_paused=false
	rig.boot_sound.stop()

func _input(event:InputEvent)->void:
	if event is InputEventMouseMotion:
		if not paused and not r.finished:
			var delta:Vector2=event.screen_relative if not event.screen_relative.is_zero_approx() else get_viewport().get_final_transform().basis_xform(event.relative)
			if delta.length_squared()>2.:controls.source_pad=false
			_look(delta*.0023)
		return
	if event is InputEventJoypadMotion:
		if not paused and not r.finished:controls.axis(event.device,event.axis,event.axis_value)
		return
	var key:=KEY_NONE
	if event is InputEventKey:
		if event.echo:return
		key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if not event.pressed:
			if key==KEY_E and live_input==0:end_pull()
			down.erase(key)
			return
		controls.source_pad=false
		if not paused and not r.finished:down[key]=true
	elif event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		if not event.pressed:
			if event.button_index==JOY_BUTTON_X and live_input==1:end_pull()
			return
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
			JOY_BUTTON_A:key=KEY_R if paused or r.finished else KEY_SPACE
			JOY_BUTTON_X:key=KEY_E
			JOY_BUTTON_Y:key=KEY_F2 if paused else KEY_F
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_B
			JOY_BUTTON_LEFT_SHOULDER:
				if paused:key=KEY_F3
			JOY_BUTTON_BACK:key=KEY_Q
			JOY_BUTTON_B:key=KEY_Q if r.finished else KEY_ESCAPE
	else:return
	match key:
		KEY_ESCAPE:pause_game(not paused)
		KEY_Q:
			if paused or r.finished:
				_release()
				get_tree().change_scene_to_file("res://office.tscn")
		KEY_R:
			if paused or r.finished:
				_release()
				get_tree().reload_current_scene()
		KEY_F1:simple=not simple
		KEY_F2:
			quality.select_low(not quality.low)
			message_time=2.
		KEY_F3:
			english=not english
			hall.set_language(english)
		KEY_H:
			if not (paused or r.finished):
				simple=false
				live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not r.finished:
				rig.shoulder=not rig.shoulder
		KEY_F:
			if not paused and not r.finished:rig.visible_torch=not rig.visible_torch
		KEY_SPACE:
			if not paused and not r.finished and actor.can_start_ground_jump():
				r.cancel()
				hop=true
		KEY_E:
			if not paused and not r.finished and not hop:
				if r.begin(actor.position,actor.is_on_floor()) and r.recording:
					live_input=int(event is InputEventJoypadButton)

func end_pull()->void:
	live_input=-1
	if not paused and not r.finished:r.release(actor.position,actor.is_on_floor() and not hop)

func _move(wish:Vector2,dt:float)->void:
	var previous:=actor.position
	actor.drive(dt,wish,yaw,pitch,false,down.has(KEY_SHIFT) or sprint_pad,down.has(KEY_CTRL) or controls.brace,hop,Vector3.ZERO,wish.length())
	hop=false
	var delta:=actor.position-previous
	delta.y=.0
	rig.update(dt,actor,eye,yaw,pitch,delta.length_squared()>.000001)
	eye.position.y-=actor.crouch_drop()
	if r.recording and not rig.shoulder:
		# Move the existing work glove with the actual throw. Looking around
		# still works, as do walking away to cancel or jumping off the floor.
		var press:float=r.depth[r.stage]
		rig.hands.position+=Vector3(-.073,-.049*press+.019,-.059)
		rig.hands.rotation.x+=.26-.514*press

func _sees_counter()->bool:
	if r.stamped<=.0 or r.saw_stamp or eye.global_position.z<=Rules.STAMP.z+.17:return false
	var ray:=Rules.STAMP+Vector3.BACK*.155-eye.global_position
	if ray.length_squared()>51.84 or (-eye.global_basis.z).dot(ray.normalized())<.889:return false
	var query:=PhysicsRayQueryParameters3D.create(eye.global_position,Rules.STAMP+Vector3.BACK*.354,1,[actor.get_rid()])
	return eye.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(dt:float)->void:
	if paused or r.finished:
		_info()
		return
	age+=dt
	message_time=maxf(0.,message_time-dt)
	var direction:=Vector2(float(down.has(KEY_D))-float(down.has(KEY_A)),float(down.has(KEY_S))-float(down.has(KEY_W)))
	if direction.is_zero_approx():direction=controls.move_vector()
	var pan:=controls.look_vector()
	if not pan.is_zero_approx():_look(pan*Vector2(2.35,1.86)*dt)
	_move(direction,dt)
	r.step(dt,actor.position,actor.is_on_floor())
	hall.sync(r)
	sound.tick(r)
	if r.stamped>.0 and not r.saw_stamp:r.witness(dt,_sees_counter())
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func tx(zh:String,en:String)->String:return en if english else zh
func where(to:Vector3)->String:
	var v:Vector3=(to-actor.position).rotated(Vector3.UP,-yaw)
	if absf(v.x)<absf(v.z)*.68:return tx("前方","ahead") if v.z<=0. else tx("身后","behind")
	if v.z>absf(v.x)*.37:return tx("左后方","back left") if v.x<0. else tx("右后方","back right")
	return tx("左边","left") if v.x<0. else tx("右边","right")

func _info()->void:
	var pad:=controls.source_pad
	var use:="X" if pad else "E"
	var p:=actor.position
	var title:=""
	var hint:=""
	var h:=""
	if paused:
		title=tx("替我值班   /   暂停","SECOND SHIFT   /   PAUSED")
		hint=tx("Esc 继续   R 重来   Q 返回   F1 提示   F2 画质   F3 语言","Esc Resume    R Restart    Q Return    F1 Hints    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续   A 重来   查看键 返回   右摇杆按下 提示   Y 画质   LB 语言","B Resume    A Restart    View Return    RS Hints    Y Quality    LB Language")
	elif r.finished:
		title=tx("体育馆已交班。","Gym handover complete.")
		if r.saw_stamp:title=tx("离场机的压印，和乙台同样是 %s 秒。","The exit slip matched station B: %s s.")%Rules.duration(r.stamped)
		hint=tx("R 重来    Q 返回","R Restart    Q Return")
		if pad:hint=hint.replace("R ","A ").replace("Q ","B ")
	elif not simple:
		if age<5.:h=tx("岭川市体育馆　 /　替我值班","LINGCHUAN GYM    /    SECOND SHIFT")
		if r.stage==2:
			if r.saw_stamp and p.z> -23.491:title=tx("我还没压过离场机。","I never touched that press.")
			hint=tx("走过交班口的三道白线。  /  %s","Cross the three stripes at the exit.  /  %s")%where(Rules.EXIT)
		else:
			var i:=r.stage
			var letter:=tx("甲","A") if i==0 else tx("乙","B")
			var sec:=Rules.duration(r.tape[i])
			if r.recording:
				title=tx("压杆  %s 秒","Hold  %s s")%Rules.duration(r.press_time)
				hint=tx("继续按到 2.40 秒，再松手。","Keep holding to 2.40 s, then release.")
				if r.press_time+Rules.MARGIN>=Rules.MIN_TIME:hint=tx("可以松手了。满 6 秒自动回弹。","Release now. The spring trips at 6 s.")
			elif r.held():
				if r.lift[i]<1.971:
					title=tx("两端接上了。","Both contacts engaged.")
				hint=tx("穿过抬起的%s闸。","Walk under gate %s.")%letter
			elif r.playing:
				title=tx("%s杆回放　还剩 %.1f 秒","Lever %s    %.1f s left")%[letter,maxf(.0,r.tape[i]-r.elapsed)]
				if not r.on_plate:
					hint=tx("踩上闸前有脚印的黄板。  /  %s","Stand on the yellow footprints.  /  %s")%where(Rules.weight(i))
				else:
					hint=tx("别抬脚，等它松杆。","Stay here until the lever lets go.") if i==1 else tx("踩实黄板。","Keep your weight on the plate.")
				if r.elapsed>=r.tape[i] and not r.hold_open:title=tx("回放结束","Replay ended")
			elif r.at_mark(p) and r.tape[i]>.0:
				title=tx("%s   回放%s杆  %s 秒","%s    Replay %s   /   %s s")%[use,letter,sec]
				hint=tx("回放时踩黄板，闸一开就过。","Step on the yellow plate during replay. Go as it lifts.") if i==0 else tx("踩在黄板上，等到松杆才开闸。","Stand on the plate until the lever lets go.")
			elif r.tape[i]==.0:
				if r.at_board(p):
					title=tx("按住 %s 压杆，指针到绿区就松手。","Hold %s. Release when the needle reaches green.")%use
					hint=tx("留够 2.40 秒，再去地上的回放圈。","Record at least 2.40 s, then step into the replay ring.")
				else:
					title=tx("一个人站不住两个位置。","You can’t stand in both places.") if age<4.8 else ""
					hint=tx("到%s裁判台前压下红杆。  /  %s","Find the red lever at referee desk %s.  /  %s")%[letter,where(Rules.DESK[i]+Vector3.BACK*1.34)]
			else:
				if r.failed:title=tx("没赶上。压杆时间还在。","Missed it. Your take is still here.")
				elif r.at_board(p):
					title=tx("已留 %s 秒。按住 %s 可重录。","Saved %s s. Hold %s to replace it.")%[sec,use]
				hint=tx("走进地上带回转符号的圈。  /  %s","Stand in the ring with the loop symbol.  /  %s")%where(Rules.marker(i))
			if r.notice_for>0. and not r.recording and not r.playing:
				match r.notice:
					"blank":title=tx("先去裁判台留一段。","Record a hold at the desk first.")
					"short":title=tx("时间不够，压到 2.40 秒再松。","Too short. Hold for at least 2.40 s.")
					"lost":title=tx("离开了压杆。这次没录下。","You left the lever. Take cancelled.")
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished and not simple
