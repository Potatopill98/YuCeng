extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://ajar/latch.gd")
const FIRST=Rules.START
const SPEED=Rules.SPEED
var r:=Rules.new()
var hall:=preload("res://ajar/threshold.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://ajar/foley.gd").new()
var actor:=preload("res://player/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var keyboard:=preload("res://player/local_input.gd").new()
var yaw:=0.0
var pitch:=-.111
var age:=0.0
var last_probe:=-1
var probe_timeout:=0.0
var paused:=false
var english:=false
var test:=false
var hop:=false
var sprint_pad:=false
var crouch_pad:=false
var message_time:=0.

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	test=args.has("--ajar-test")
	english=args.has("--ajar-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#0c151a")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#bfcabe")
	air.ambient_light_energy=.212
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#81a3a6")
		air.fog_light_energy=.231
		air.fog_density=.0096
		air.fog_height=.0
		air.fog_sky_affect=.53
	environment.environment=air
	add_child(environment)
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
	hall.build(self,rig,eye)
	hall.set_language(english)
	hall.sync(r,rig)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--ajar-low"))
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
	if controls.source_pad:_lost_focus()

func pause_game(yes:bool)->void:
	if r.finished:return
	paused=yes
	hop=false
	sprint_pad=false
	crouch_pad=false
	actor.cancel_intent()
	keyboard.sample_ground_keyboard(false)
	controls.wipe()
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
		if not event.pressed:return
		controls.source_pad=false
	elif event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		match event.button_index:
			JOY_BUTTON_LEFT_STICK:
				sprint_pad=event.pressed and not paused and not r.finished
				return
			JOY_BUTTON_RIGHT_STICK:
				crouch_pad=event.pressed and not paused and not r.finished
				return
		if not event.pressed:return
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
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
		KEY_F2:
			quality.select_low(not quality.low)
			message_time=2.
		KEY_F3:
			english=not english
			hall.set_language(english)
		KEY_H:
			if not (paused or r.finished):live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not r.finished:
				rig.shoulder=not rig.shoulder
		KEY_F:
			if not paused and not r.finished:rig.visible_torch=not rig.visible_torch
		KEY_SPACE:
			if not paused and not r.finished and actor.can_start_ground_jump():
				hop=true
		KEY_E:
			if not paused and not r.finished:interact()

func interact()->void:
	if not actor.is_on_floor() or hop:return
	last_probe=r.use(actor.position,true)
	probe_timeout=1.71 if last_probe==Rules.NONE else 0.
	hall.sync(r,rig)

func _move(v:Vector2,dt:float,locked:=false)->void:
	var before:=actor.position
	var crouch_intent:=float(actor.gait.crouch)>.001 if locked else (keyboard.sneak or crouch_pad)
	if locked:actor.cancel_intent()
	actor.drive(dt,Vector2.ZERO if locked else v,yaw,pitch,rig.visible_torch,not locked and (keyboard.fast or sprint_pad),crouch_intent,hop and not locked)
	hop=false
	var travelled:=actor.position-before
	travelled.y=0.
	rig.update(dt,actor,eye,yaw,pitch,travelled.length_squared()>.000001,float(actor.gait.crouch),bool(actor.gait.fast))
	r.tick(actor.position,dt,actor.is_on_floor(),travelled)

func _physics_process(dt:float)->void:
	keyboard.sample_ground_keyboard(not paused and not r.finished)
	if paused or r.finished:
		_info()
		return
	age+=dt
	message_time=maxf(0.,message_time-dt)
	var input_dir:=keyboard.axis
	if input_dir.is_zero_approx():input_dir=controls.move_vector()
	var pan:=controls.look_vector()
	if not pan.is_zero_approx():_look(pan*Vector2(2.35,1.86)*dt)
	probe_timeout=maxf(0.,probe_timeout-dt)
	_move(input_dir,dt)
	hall.sync(r,rig)
	sound.tick(r,actor.position)
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func tx(zh:String,en:String)->String:
	return en if english else zh

func _info()->void:
	var pad:=controls.source_pad
	var use:="X" if pad else "E"
	var p:=actor.position
	var choice:=r.target(p,actor.is_on_floor())
	hall.cue_placement(not paused and choice==Rules.PROP)
	var title:=""
	var hint:=""
	var h:=""
	if paused:
		title=tx("请勿闭门   /   暂停","LEAVE AJAR   /   PAUSED")
		hint=tx("Esc 继续    R 重来    Q 返回    F2 画质    F3 语言","Esc Resume    R Restart    Q Return    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续    A 重来    查看键 返回    Y 画质    LB 语言","B Resume    A Restart    View Return    Y Quality    LB Language")
	elif r.finished:
		title=tx("交班口开着。","The handover door was open.")
		hint=tx("门口没看见人。      R 重来    Q 返回","I saw no one at the door.     R Restart    Q Return")
		if pad:hint=hint.replace("R ","A ").replace("Q ","B ")
	else:
		if age<5.55:h=tx("岭川市职工宿舍   /   请勿闭门","LINGCHUAN DORMITORY    /    LEAVE AJAR")
		elif r.stop==Rules.IN_HAND:h=tx("提着木挡","CARRYING THE BLOCK")
		match choice:
			Rules.PULL:
				title=tx("%s   推门","%s   Push the door")%use if p.z>0 else tx("%s   拉开宿舍门","%s   Pull open the door")%use
				if r.stop==Rules.IN_HAND:hint=tx("木挡放在走廊这边的三道白印上。","Match the three stripes on the hall side.")
			Rules.TAKE:
				title=tx("%s   提起木挡","%s   Pick up the doorstop")%use
				hint=tx("门背后没有把手。","No handle on this side.")
			Rules.PUT_BACK:
				title=tx("把木挡带回身后那扇门","Take it back to the first door")
				hint=tx("%s   也可放回原处","%s   Return to its mark instead")%use
			Rules.SHIFT:
				title=tx("脚下是木挡的位置，稍微退开","Step clear of the three stripes")
			Rules.PROP:
				title=tx("%s   把木挡搁在三道白印上","%s   Set it on the three stripes")%use
			Rules.CLEAR:
				title=tx("门碰到你了，往旁边让一步","You're in the swing. Step to one side.")
			Rules.LIFT:
				title=tx("木挡顶住了，往交班口走","It's holding. Head for the handover door.")
				hint=tx("%s   也可取回木挡","%s   Take the block back instead")%use
			Rules.SNUG:
				hint=tx("门扇正在靠上木挡","The door is settling against the block")
			_:
				if r.seated:
					if p.z> -9.61:hint=tx("把木挡留在原地，穿过洗衣廊。","Leave it and cross the laundry hall.")
					elif p.z<Rules.FAR-1.78:hint=tx("穿过交班出口","Walk through the handover door")
				elif r.stop==Rules.IN_HAND:
					if probe_timeout>0.:hint=tx("只放在三道白印上。","Set it down only on three stripes.")
					elif p.z>0.:hint=tx("三道白印在门背后的地垫上。","The marked mat is on the hall side.")
					elif p.z< -2.459:hint=tx("原路回去，撑住第一扇门。","Go back and prop the first door open.")
					elif r.opening:hint=tx("让门拉开，靠近地垫。","Let it swing wide. Approach the mat.")
				elif not r.visited:
					if p.z>1.88:hint=tx("从宿舍穿过洗衣廊，到交班出口。","Cross the laundry hall to the handover door.")
				elif p.z<Rules.REPEAT:
					if p.z<Rules.FAR+3.37:hint=tx("桌子前面有只红提把的木挡。","A red-handled doorstop by the desk.")
					else:hint=tx("钟指着同一刻。桌上多了只杯子。","Same time. An extra cup.")
				elif p.z< -2.48:hint=tx("绕过衣柜，去交班口。","Go around the lockers to the handover door.")
				else:hint=tx("木挡还在洗衣廊另一头。","The doorstop is through the laundry hall.")
		if r.first_swing(p):
			title=tx("门快合了。","The door's swinging shut.")
			hint=""
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished
