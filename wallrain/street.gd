extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://wallrain/runoff.gd")
const FIRST=Rules.START
const SPEED=Rules.SPEED
var r:=Rules.new()
var arcade:=preload("res://wallrain/arcade.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://wallrain/foley.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=-.111
var age:=0.0
var saw_wall_print:=false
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
	test=args.has("--wallrain-test")
	english=args.has("--wallrain-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#122328")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a8c1c5")
	air.ambient_light_energy=.24
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#81a3a6")
		air.fog_light_energy=.231
		air.fog_density=.0153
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
	arcade.build(self,rig.grain)
	arcade.set_language(english)
	arcade.sync(r)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--wallrain-low"))
	arcade.drizzle.quality(quality.low)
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
	down.clear()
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
		if not event.pressed:
			down.erase(key)
			return
		controls.source_pad=false
		if not paused and not r.finished:down[key]=true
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
			arcade.drizzle.quality(quality.low)
			message_time=2.
		KEY_F3:
			english=not english
			arcade.set_language(english)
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
	if not actor.is_on_floor() or hop or r.station!=-1:return
	last_probe=r.control(actor.position,true)
	if last_probe<0:return
	if not r.pull(actor.position,true):probe_timeout=1.83
	else:probe_timeout=0.

func _move(v:Vector2,dt:float,locked:=false)->void:
	var before:=actor.position
	var crouch_intent:=float(actor.gait.crouch)>.001 if locked else (down.has(KEY_CTRL) or crouch_pad)
	if locked:actor.cancel_intent()
	actor.drive(dt,Vector2.ZERO if locked else v,yaw,pitch,rig.visible_torch,not locked and (down.has(KEY_SHIFT) or sprint_pad),crouch_intent,hop and not locked)
	hop=false
	var travelled:=actor.position-before
	travelled.y=0.
	rig.update(dt,actor,eye,yaw,pitch,travelled.length_squared()>.000001,float(actor.gait.crouch),bool(actor.gait.fast))
	r.tick(actor.position,dt,actor.is_on_floor(),travelled)

func _physics_process(dt:float)->void:
	if paused or r.finished:
		_info()
		return
	age+=dt
	message_time=maxf(0.,message_time-dt)
	var input_dir:=Vector2(float(down.has(KEY_D))-float(down.has(KEY_A)),float(down.has(KEY_S))-float(down.has(KEY_W)))
	if input_dir.is_zero_approx():input_dir=controls.move_vector()
	var pan:=controls.look_vector()
	if not pan.is_zero_approx():_look(pan*Vector2(2.35,1.86)*dt)
	probe_timeout=maxf(0.,probe_timeout-dt)
	_move(input_dir,dt)
	arcade.sync(r)
	_check_wall_print()
	sound.tick(r,actor.position,dt)
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func _check_wall_print()->void:
	if saw_wall_print or not r.open(2) or r.steps<=18 or actor.position.z > -27.0:return
	# A record of a mark available in the player's central view, not of who made it.
	var mark:=r.boot(18)
	var from:=eye.global_position
	var delta:=mark-from
	if delta.length_squared()>36.0 or -eye.global_basis.z.dot(delta.normalized())<.87:return
	var query:=PhysicsRayQueryParameters3D.create(from,mark)
	query.exclude=[actor.get_rid()]
	saw_wall_print=get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func tx(zh:String,en:String)->String:
	return en if english else zh

func _info()->void:
	var pad:=controls.source_pad
	var use:="X" if pad else "E"
	var p:=actor.position
	var dock:=r.control(p,actor.is_on_floor())
	var title:=""
	var hint:=""
	var h:=""
	if paused:
		title=tx("雨廊  /  暂停","ARCADE   /   PAUSED")
		hint=tx("Esc 继续    R 重来    Q 返回    F2 画质    F3 语言","Esc Resume    R Restart    Q Return    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续    A 重来    查看键 返回    Y 画质    LB 语言","B Resume    A Restart    View Return    Y Quality    LB Language")
	elif r.finished:
		title=tx("穿过了家属院后巷","THROUGH THE BACK LANE")
		var record:=tx("墙面留下了鞋印。","Shoeprints on the wall.") if saw_wall_print else tx("已走过交班口。","Service threshold crossed.")
		hint=record+tx("      R 重来    Q 返回","     R Restart    Q Return")
		if pad:hint=hint.replace("R ","A ").replace("Q ","B ")
	elif r.station!=-1:
		if r.station==2:
			hint=tx("棚沿正转向墙面","Turning the eave toward the wall") if r.lowered else tx("棚沿正收回屋顶","Folding the eave back up")
		else:hint=tx("棚板移过去，干的那边就能走。","The sheltered board lifts clear of the water.")
	elif dock!=-1:
		if dock==2:
			if r.open(2):
				title=tx("后巷已通","The back lane is open")
				hint=tx("%s  可把棚板收回屋顶","%s  Fold back to the roof")%use
			else:
				title=tx("%s  翻下棚板，挡住墙缝的雨","%s  Lower the eave against the wall rain")%use
				hint=tx("头顶没漏。","The roof is dry.")
		elif dock==r.side:
			if dock==0:
				title=tx("左侧值班窗已通","The night desk is open on the left")
				hint=tx("去右把手，把棚移到内街","Use the right handle to cover the inner walk")
			else:
				title=tx("走右侧干道，去内街","Take the dry walk on the right")
				if probe_timeout>.0:hint=tx("要走左边，拉左把手。","Use the left handle to cover the desk.")
		else:
			title=tx("%s  把雨棚移到内街","%s  Slide the canopy to the inner walk")%use if dock==1 else tx("%s  把雨棚移回值班窗","%s  Slide the canopy back to the night desk")%use
	elif p.z>0.:
		if age<5.61:h=tx("岭川市家属院    /    过雨廊","LINGCHUAN HOUSING   /   THE ARCADE")
		if r.side==0:
			if p.z>=6.1:title=tx("穿过雨廊，从内街回去","Cross the arcade to the inner walk")
			elif p.z<2.91:hint=tx("回到右侧地框，拉把手遮住内街","Pull the handle in the right-hand box to shelter the inner walk")
			else:hint=tx("移棚把手在右边黄框里","Use the handle inside the right floor marking")
		elif p.x<.6:hint=tx("内街在右边","Inner walk on the right")
	elif p.z> -11.65 and p.x<0.:
		if p.z< -7.13:hint=tx("交班走内街。原路回去，拉右把手。","Return and pull the right handle for the inner walk.")
	elif p.z> -19. and p.z< -9.61 and not r.open(2):
		if p.z> -16.269:hint=tx("墙缝在下雨。去右边的翻棚把手。","Rain from the wall. Find the folding handle on the right.")
		else:hint=tx("回到右侧黄框，翻下棚板。","Return to the right floor marking to lower the eave.")
	elif p.z< -17.1 and p.z> -20.5 and r.steps>0 and r.stopped_steps>=2:
		hint=tx("我停了。","I stopped.")
	elif p.z< -29.831 and p.x> -4.28:
		hint=tx("左边通往交班出口。","Service exit to the left.")
	if message_time>0. and not r.finished:
		h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished
