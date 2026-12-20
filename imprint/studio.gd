extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://imprint/negative.gd")
const FIRST=Vector3(0,.024,11.87)
const PROOF=preload("res://imprint/developed.res")
const SPEED=3.51
var r:=Rules.new()
var shop:=preload("res://imprint/shop.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://imprint/foley.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var pencil:=ColorRect.new()
var underlay:=ColorRect.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=0.0
var age:=0.0
var stride:=.2
var paused:=false
var english:=false
var test:=false
var hop:=false
var sprint_pad:=false
var crouch_pad:=false
var focused:=false
var message_time:=0.

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	test=args.has("--imprint-test")
	english=args.has("--imprint-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#121613")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#b2c1b9")
	air.ambient_light_energy=.40
	environment.environment=air
	add_child(environment)
	add_child(actor)
	actor.spawn_at(FIRST,true)
	actor.add_child(eye)
	eye.position.y=1.57
	eye.current=true
	eye.fov=74.
	var steps:=preload("res://audio/boot_clicks.gd").new()
	add_child(steps)
	add_child(rig)
	rig.build(eye,steps)
	shop.build(self,rig.grain,PROOF)
	shop.set_language(english)
	shop.sync(r)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--imprint-low"))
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
	for item in [underlay,pencil,chip,head,sub,dot]:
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
	for bar in [underlay,pencil]:
		bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		bar.offset_left=-147
		bar.offset_top=-144
		bar.offset_bottom=-139
		bar.offset_right=147
	underlay.color=Color("#282520")
	pencil.color=Color("#eecc8b")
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
			_look(delta*(.00126 if focused else .0023))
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
			shop.set_language(english)
		KEY_H:
			if not (paused or r.finished):live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not r.finished:
				focused=false
				rig.shoulder=not rig.shoulder
		KEY_F:
			if not paused and not r.finished:rig.visible_torch=not rig.visible_torch
		KEY_SPACE:
			if not paused and not r.finished and not r.developing:
				r.cancel()
				hop=true
				focused=false
		KEY_E:
			if not paused and not r.finished:interact()

func along(p:Vector3,w:float,d:float)->bool:
	var a:=actor.position-p
	return absf(a.x)<w and a.z>.45 and a.z<d and absf(a.y)<.13 and actor.is_on_floor()

func near_machine()->bool:
	return along(Rules.TABLE,1.29,2.58)
func near_tray()->bool:
	return along(Rules.TRAY,1.40,2.57)

func interact()->void:
	if not actor.is_on_floor() or hop:return
	if near_machine():r.grab()
	elif near_tray():
		if not r.ready:r.immerse()
		elif r.soak>=Rules.WET and not rig.shoulder:focused=not focused

func _move(v:Vector2,dt:float,locked:=false)->void:
	var before:=actor.position
	var crouch_intent:=float(actor.gait.crouch)>.001 if locked else (down.has(KEY_CTRL) or crouch_pad)
	if locked:actor.cancel_intent()
	actor.drive(dt,Vector2.ZERO if locked else v,yaw,pitch,rig.visible_torch,not locked and (down.has(KEY_SHIFT) or sprint_pad),crouch_intent,hop and not locked)
	hop=false
	var advance:Vector3=actor.position-before
	advance.y=0.
	if advance.length_squared()>.000001:focused=false
	if actor.is_on_floor() and not rig.shoulder:
		stride+=advance.length()
		if stride>1.43:
			stride-=1.43
			rig.sound("step",actor.global_position,-10.0)
	rig.update(dt,actor,eye,yaw,pitch,advance.length_squared()>.000001,float(actor.gait.crouch),bool(actor.gait.fast))
	eye.fov=move_toward(eye.fov,42.0 if focused else 74.,dt*103.)

func _physics_process(dt:float)->void:
	if paused or r.finished:
		_info()
		return
	age+=dt
	message_time=maxf(0.,message_time-dt)
	var input_dir:=Vector2(float(down.has(KEY_D))-float(down.has(KEY_A)),float(down.has(KEY_S))-float(down.has(KEY_W)))
	if input_dir.is_zero_approx():input_dir=controls.move_vector()
	var pan:=controls.look_vector()
	if not pan.is_zero_approx():_look(pan*Vector2(2.35,1.86)*dt*(.55 if focused else 1.))
	if r.engaged and input_dir.y>.37:r.cancel()
	r.register(input_dir.x,dt,near_machine())
	_move(input_dir,dt,r.engaged or r.developing)
	r.advance(actor.position,dt,actor.is_on_floor())
	shop.sync(r)
	sound.tick(r,dt)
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
	var ratio:=-1.
	if paused:
		title=tx("证照室  /  暂停","ID STUDIO   /   PAUSED")
		hint=tx("Esc 继续    R 重来    Q 返回    F2 画质    F3 语言","Esc Resume    R Restart    Q Return    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续    A 重来    查看键 返回    Y 画质    LB 语言","B Resume    A Restart    View Return    Y Quality    LB Language")
	elif r.finished:
		title=tx("已从检修出口撤离","OUT THROUGH THE STAFF EXIT")
		hint=tx("相片先出来，椅子才动。    R 重来    Q 返回","The print came out before the chair moved.    R Restart    Q Return")
		if pad:hint=hint.replace("R ","A ").replace("Q ","B ")
	elif r.developing:
		title=tx("正在曝光","EXPOSING")
		ratio=r.elapsed/Rules.DURATION
	elif r.engaged:
		if r.slide==float(1-r.plate):
			if r.still>0.:
				title=tx("定影中","HOLDING STEADY")
				ratio=r.still/Rules.PAUSE
			else:title=tx("松开方向，保持对齐","Release the direction to register")
		elif r.automatic:title=tx("自动对光","INDEXING")
		else:
			var key:="D" if r.plate==0 else "A"
			var side:=tx("右","right") if r.plate==0 else tx("左","left")
			var direction:=tx("左摇杆","Left stick") if pad else key
			title=tx("%s 向%s推片，对准白缺口后松开","%s  Slide %s and release at the white notch")%[direction,side]
		hint=tx("%s 自动对光     ·     S 松手离开","%s Auto-align    /    S Let go")%use
		if pad:hint=hint.replace("S ",tx("左摇杆向后 ","Pull back "))
	elif near_machine():
		title=tx("按 %s 握片夹　·　换到 B 暗房","Press %s to grip    /    Select B · Darkroom")%use
		var keys:=tx("左摇杆","left stick") if pad else "A / D"
		hint=tx("再按 %s 自动对光，或用 %s 对位","Then %s for auto-align, or use %s")%[use,keys]
		if r.plate==1:
			title=tx("右侧 B 暗房已通","B · Darkroom open on the right")
			hint=tx("按 %s 握片夹，可换回 A 取片","Press %s to grip and restore A · Pickup")%use
	elif p.z>0.:
		if age<5.24:h=tx("岭川市证照室    /    夜班留样","LINGCHUAN ID STUDIO   /   NIGHT SAMPLE")
		if r.plate==0:
			title=tx("到前台的白框内，换上暗房底片","Stand inside the white floor frame at the lightbox")
			if p.z<3.74:title=tx("回到放大机后面的白框","Return to the white marks behind the enlarger")
		elif p.z>1.55:title=tx("从右侧的暗房入口进去","Use the darkroom entrance on the right")
	elif p.z> -7.56:
		if r.plate==0:title=tx("取片窗已关。回放大机换 B 片。","Pickup closed. Return to the enlarger for slide B.")
		elif p.z> -2.79:hint=tx("去红灯下的显影盘","Find the developer tray under the red lamps")
	elif r.ready and r.soak<Rules.WET:
		title=tx("显影中","DEVELOPING")
		ratio=r.soak/Rules.WET
	elif near_tray():
		if not r.ready:
			title=tx("%s  将相纸浸入显影盘","%s  Lower the print into developer")%use
			hint=tx("纸上还没有人。","The sheet is blank.")
		elif focused:
			hint=tx("%s  放下相片","%s  Stop inspecting")%use
		else:
			if not rig.shoulder:title=tx("%s  细看","%s  Inspect print")%use
			hint=tx("布景已对齐。从幕布左侧穿过去。","The set is aligned. Pass to the left of the backdrop.") if r.latched else tx("我还没站上那条白线。","I haven't stood on that line yet.")
	elif not r.ready:
		title=tx("到显影盘旁的黄框里","Step into the brass frame by the developer tray")
	elif not r.latched:
		if p.z> -15.95:title=tx("进照相间，站到白线脚印里","Enter the studio and stand on the white stripe")
		else:hint=tx("站到白线脚印里","Stand on the footprints at the white stripe")
	elif p.z> -22.60:title=tx("从布景左侧穿过去","Pass to the left of the backdrop")
	elif p.z> -27.14 and p.x> -2. and (absf(yaw)>.50 or r.receipt<1.):
		hint=tx("检修出口在左边","The staff exit is on the left")
	elif p.z<= -27.14:hint=tx("左转，走过亮处的门槛","Turn left and cross the lit sill")
	if message_time>0. and not r.finished:
		h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished and not focused
	pencil.visible=ratio>=0.
	underlay.visible=pencil.visible
	if pencil.visible:pencil.offset_right=-147.+294.*clampf(ratio,0.,1.)
