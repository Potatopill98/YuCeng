extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://coldaisle/caster.gd")
const FIRST=Rules.START
const SPEED=Rules.FOOT
var r:=Rules.new()
var hall:=preload("res://coldaisle/shop.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://coldaisle/foley.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var sprint_pad:=false
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=-.264
var age:=0.0
var probe_timeout:=0.0
var paused:=false
var english:=false
var test:=false
var hop:=false
var message_time:=0.

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	test=args.has("--cold-test")
	english=args.has("--cold-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#0b141b")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a8c2d1")
	air.ambient_light_energy=.173
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#647380")
		air.fog_light_energy=.231
		air.fog_density=.0081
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
	quality.connect_view(get_viewport(),args.has("--cold-low"))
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
			down.erase(key)
			return
		controls.source_pad=false
		if not paused and not r.finished:down[key]=true
	elif event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		if event.button_index==JOY_BUTTON_LEFT_STICK:sprint_pad=event.pressed and not paused and not r.finished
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
				if r.grip:r.let_go()
				else:hop=true
		KEY_E:
			if not paused and not r.finished:interact()

func interact()->void:
	if hop:return
	if r.grip:
		r.let_go()
		return
	if not r.can_grab(actor.position,actor.is_on_floor(),-eye.global_basis.z):
		probe_timeout=1.64
		return
	r.grab(down.has(KEY_W) or down.has(KEY_S) or down.has(KEY_A) or down.has(KEY_D) or controls.move_vector().length()>.21)
	probe_timeout=.0

func _move(wish:Vector2,dt:float,following:bool)->void:
	var before:=actor.position
	if following:
		# Transport follows the real grip at its original cap.
		var gap:=r.hand()-actor.position
		gap.y=.0
		actor.drive(dt,Vector2.ZERO,yaw,pitch,false,false,false,hop,(gap/dt).limit_length(4.78))
	else:
		actor.drive(dt,wish,yaw,pitch,false,down.has(KEY_SHIFT) or sprint_pad,down.has(KEY_CTRL) or controls.brace,hop,Vector3.ZERO,wish.length())
	hop=false
	var travelled:=actor.position-before
	travelled.y=.0
	if r.grip:
		r.linked(actor.position)
		if not r.settling and (r.hand()-actor.position).length()>.23:r.let_go()
	rig.update(dt,actor,eye,yaw,pitch,travelled.length_squared()>.000001)
	eye.position.y-=actor.crouch_drop()
	if hall.grip.visible:rig.hands.hide()
	r.observe(actor.position,eye.global_position,-eye.global_basis.z,actor.is_on_floor(),travelled.length())

func _physics_process(dt:float)->void:
	if paused or r.finished:
		_info()
		return
	age+=dt
	message_time=maxf(0.,message_time-dt)
	probe_timeout=maxf(0.,probe_timeout-dt)
	var direction:=Vector2(float(down.has(KEY_D))-float(down.has(KEY_A)),float(down.has(KEY_S))-float(down.has(KEY_W)))
	if direction.is_zero_approx():direction=controls.move_vector()
	var pan:=controls.look_vector()
	if not pan.is_zero_approx():_look(pan*Vector2(2.35,1.86)*dt)
	var following:=r.grip
	r.advance(dt,direction,down.has(KEY_SHIFT) or controls.brace,actor.position)
	hall.sync(r,not rig.shoulder)
	_move(direction,dt,following)
	sound.tick(r,actor.position)
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func tx(zh:String,en:String)->String:return en if english else zh

func _info()->void:
	var pad:=controls.source_pad
	var use:="X" if pad else "E"
	var slow:="LB" if pad else "Shift"
	var p:=actor.position
	var title:=""
	var hint:=""
	var h:=""
	if paused:
		title=tx("最后一辆车   /   暂停","LAST CART   /   PAUSED")
		hint=tx("Esc 继续    R 重来    Q 返回    F2 画质    F3 语言","Esc Resume    R Restart    Q Return    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续    A 重来    查看键 返回    Y 画质    LB 语言","B Resume    A Restart    View Return    Y Quality    LB Language")
	elif r.finished:
		title=tx("交班口到了。","At the handover.")
		if r.saw_turn:title=tx("车早就停了。柜里那只轮子还在转。","The cart stopped. The loose wheel kept turning.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return")
		if pad:hint=hint.replace("R ","A ").replace("Q ","B ")
	else:
		if age<4.16:h=tx("岭川副食　夜班收货口    /    最后一辆车","LINGCHUAN GOODS IN    /    LAST CART")
		if r.parked:
			if r.cabinet<1.84:title=tx("车轮已卡住。","Axle locked.")
			if p.z> -31.1:hint=tx("从右手边的交班口出去。","Leave through the staff door on the right.")
		elif r.grip:
			if r.held_at_entry:
				hint=tx("先松开方向，再推车。","Release movement, then push.")
			elif r.bad:
				title=tx("车轮撞响了。","The wheel caught.")
				hint=tx("向后拉，前轮退过双黄线。","Roll back across both brass strips.") if pad else tx("按 S 往回拉，前轮退过双黄线。","Pull back with S until the front wheels clear both strips.")
			elif r.clear==2:
				if r.bounced>.0 or r.strike>.28:title=tx("太快了，车被弹了回来。","Too fast. The buffer kicked back.")
				elif absf(r.x)>Rules.GAP:title=tx("对正中间的车槽。","Line up with the centre cradle.")
				hint=tx("按住 %s 捏刹，慢推到头。","Hold %s to brake. Push slowly all the way in.")%slow
			else:
				if r.s<2.93:title=tx("前后推拉　左右移车","Up/down push or pull. Left/right steer.") if pad else tx("W / S 推拉　A / D 横移","W / S Push or pull     A / D Steer")
				if r.near_pad:hint=tx("沿灰垫走。     %s 松手","Stay on the mat.     %s Let go")%use
				else:hint=tx("走灰垫，或在石缝前按住 %s 捏刹。    %s 松手","Use the mat or hold %s to brake before the seams.    %s Let go")%[slow,use]
		elif r.can_grab(p,actor.is_on_floor(),-eye.global_basis.z):
			title=tx("%s    握住车把","%s    Take the handle")%use
			hint=tx("空车推回冷柜尽头。别让右前轮撞响。","Return the empty cart. Keep the front right wheel quiet.")
		elif r.v>.048:
			hint=tx("松了手，车还会滑一段。","It rolls on when you let go.")
		elif p.z< -r.s+.874 or probe_timeout>.0 or p.distance_to(r.hand())>3.21:
			hint=tx("回到绿把手后面，面向车头。","Stand behind the green handle. Face the cart.")
		else:
			hint=tx("把最后一辆空车推回冷柜尽头。","Return the last empty cart past the cold cases.")
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished
