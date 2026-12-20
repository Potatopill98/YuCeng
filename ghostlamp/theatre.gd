extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://ghostlamp/focus.gd")
const FIRST=Rules.START
const SPEED=Rules.SPEED
var r:=Rules.new()
var hall:=preload("res://ghostlamp/lamps.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://ghostlamp/foley.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=-.039
var verify_optics:=true
var age:=0.0
var probe_timeout:=0.0
var paused:=false
var english:=false
var test:=false
var hop:=false
var sprint_pad:=false
var crouch_pad:=false
var message_time:=0.
var lowered:=0.

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	test=args.has("--ghostlamp-test")
	english=args.has("--ghostlamp-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#180f10")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#c2b2aa")
	air.ambient_light_energy=.205
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#7e7877")
		air.fog_light_energy=.231
		air.fog_density=.0069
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
	hall.build(self,rig)
	hall.set_language(english)
	hall.sync(r)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--ghostlamp-low"))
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
				if r.grip:r.release()
				else:hop=true
		KEY_E:
			if not paused and not r.finished:interact()

func interact()->void:
	if hop:return
	if not r.access(actor.position,actor.is_on_floor()):
		probe_timeout=1.61
		return
	r.use(actor.position,actor.is_on_floor(),down.has(KEY_W) or down.has(KEY_S) or down.has(KEY_A) or down.has(KEY_D) or controls.move_vector().length()>.438)
	probe_timeout=.0

func _move(v:Vector2,dt:float,locked:=false)->void:
	var before:=actor.position
	var crouch_intent:=float(actor.gait.crouch)>.001 if locked else (down.has(KEY_CTRL) or crouch_pad)
	if locked:actor.cancel_intent()
	actor.drive(dt,Vector2.ZERO if locked else v,yaw,pitch,rig.visible_torch,not locked and (down.has(KEY_SHIFT) or sprint_pad),crouch_intent,hop and not locked)
	hop=false
	var travelled:=actor.position-before
	travelled.y=0.
	rig.update(dt,actor,eye,yaw,pitch,travelled.length_squared()>.000001,float(actor.gait.crouch),bool(actor.gait.fast))
	# Let the rail markings show physically; keep the personal beam and
	# head independent so that facing the labels still lights the desk.
	var at_panel:=absf(actor.position.x)<1.23 and actor.position.z>Rules.FRONT and actor.position.z<5.962 and eye.global_basis.z.z>.52
	lowered=move_toward(lowered,1. if at_panel else 0.,dt*5.09)
	if not rig.shoulder and lowered>0.:
		var weight:=smoothstep(.0,1.,lowered)
		rig.hands.position+=Vector3(.066,-.137,0.)*weight
		rig.hands.rotation.x-=.24*weight
	r.monitor(actor.position,dt,actor.is_on_floor(),travelled,-eye.global_basis.z)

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
	var adjusting:=r.grip
	r.act(input_dir,dt)
	var changing:=r.turning
	r.slide(dt)
	hall.position_track(r)
	# Godot's broadphase adopts a newly created / moved body's transform at
	# the next physics sync. Recheck once then cache, never latch a stale read.
	if age>.038:
		r.register(hall.sample(verify_optics),dt)
		verify_optics=changing
	_move(input_dir,dt,adjusting or r.grip)
	hall.sync(r)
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
	var title:=""
	var hint:=""
	var h:=""
	if paused:
		title=tx("空场灯   /   暂停","HOUSE EMPTY   /   PAUSED")
		hint=tx("Esc 继续    R 重来    Q 返回    F2 画质    F3 语言","Esc Resume    R Restart    Q Return    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续    A 重来    查看键 返回    Y 画质    LB 语言","B Resume    A Restart    View Return    Y Quality    LB Language")
	elif r.finished:
		title=tx("灯灭了。椅子一直空着。" if r.saw_rise else "交班口到了。","Lights out. The chair stayed empty." if r.saw_rise else "At the handover.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return")
		if pad:hint=hint.replace("R ","A ").replace("Q ","B ")
	else:
		if age<4.32:h=tx("岭川市工人剧场    /    空场灯","LINGCHUAN THEATRE    /    HOUSE EMPTY")
		if r.locked:
			if not r.ready():
				title=tx("两道脚标亮了。","Both foot marks are lit.")
				hint=tx("等右边的换景桥升平，栏杆落下。","Wait for the right bridge to rise and its rail to drop.")
			elif p.z>Rules.FRONT-.164:
				hint=tx("走右边的换景桥，到幕后。","Cross the bridge on the right to the wings.")
			elif p.z>Rules.BACK:
				if p.z< -2.62:hint=tx("往前，地灯旁有一双脚印。","Ahead: footprints beside the floor lamp.")
			elif p.x>1.5 and p.z> -9.9:
				if not r.noticed:
					# Match the original painted pair on the floor by the practical.
					var at_marks:=Vector2(p.x,p.z).distance_to(Vector2(4.845,-5.798))<.62
					hint=tx("停在脚印上，望向空椅。","Pause on the footprints and face the empty chair.") if at_marks else tx("地灯旁的脚印，可以站过去看。","You can look from the footprints beside the floor lamp.")
				elif r.reveal>4.41:hint=tx("交班口在左侧。","Handover is on the left.")
			else:
				hint=tx("穿过衣架旁的交班口。","Through the shift exit beyond the costume rack.")
		elif r.grip:
			title=tx("A / D 左右移灯      W / S 前后推景","A / D  Slide lamp     W / S  Roll set")
			if pad:title=tx("左右移灯      上下推景","Left / right  Slide lamp     Up / down  Roll set")
			if r.backoff>.0:hint=tx("到轨道头了。反向拉回。","End of track. Try the other direction.")
			elif r.aperture==3:hint=tx("让两道光稳住。","Let both beams settle.")
			else:
				var lit:=tx("两道都被挡住了","Both marks blocked") if r.aperture==0 else (tx("左边一道透光","Left mark lit") if r.seen(0) else tx("右边两道透光","Right mark lit"))
				hint=lit+tx("    /    %s 松手","    /    %s Let go")%use
		elif r.access(p,actor.is_on_floor()):
			title=tx("%s    握住移灯台","%s    Grip the lighting desk")%use
			hint=tx("让两道光同时穿过布景，落在脚标上。","Get light through both gaps onto the foot marks.")
		elif p.x>3.26 or probe_timeout>0.:
			hint=tx("先回台前的黄框，调整移灯台。","Work the desk inside its brass corners first.")
		else:
			hint=tx("台下两道脚标，只亮了一边。" if r.aperture else "两道脚标都被挡住了。","Only one foot mark lit." if r.aperture else "Both foot marks blocked.")
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished
