extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://turnbay/clutch.gd")
const FIRST=Rules.START
const SPEED=Rules.FOOT
var r:=Rules.new()
var hall:=preload("res://turnbay/bay.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://turnbay/night.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var sprint_pad:=false
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=-.079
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
	test=args.has("--turn-test")
	english=args.has("--turn-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#0b141b")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a7b7c8")
	air.ambient_light_energy=.181
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#6b7160")
		air.fog_light_energy=.184
		air.fog_density=.0149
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
	quality.connect_view(get_viewport(),args.has("--turn-low"))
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
		r.let_go()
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
		if down.has(key):return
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
				r.let_go()
				hop=true
		KEY_E:
			if not paused and not r.finished and not hop and live_input<0:
				if r.press(actor.position,actor.is_on_floor()):
					live_input=int(event is InputEventJoypadButton)

func end_pull()->void:
	live_input=-1
	if not paused and not r.finished:r.let_go()

func _move(wish:Vector2,dt:float)->void:
	var previous:=actor.position
	actor.drive(dt,wish,yaw,pitch,false,down.has(KEY_SHIFT) or sprint_pad,down.has(KEY_CTRL) or controls.brace,hop,Vector3.ZERO,wish.length())
	hop=false
	var delta:=actor.position-previous
	delta.y=.0
	rig.update(dt,actor,eye,yaw,pitch,delta.length_squared()>.000001)
	eye.position.y-=actor.crouch_drop()
	if r.holding and not rig.shoulder:
		var hand_turn:=r.angle*3.
		rig.hands.position+=Vector3(-.062+.037*sin(hand_turn),.017+.036*cos(hand_turn),-.031)
		rig.hands.rotation.z-=.361*sin(hand_turn)

func looking_at_slot()->bool:
	if eye.global_position.z>=-6.43:return false
	var ray:=Rules.WINDOW-eye.global_position
	if ray.length_squared()>15.21 or (-eye.global_basis.z).dot(ray.normalized())<.879:return false
	var query:=PhysicsRayQueryParameters3D.create(eye.global_position,Rules.WINDOW+Vector3.FORWARD*.435,1,[actor.get_rid()])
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
	var locked:=false
	var docked:=false
	if r.phase in [Rules.Phase.CHECK,Rules.Phase.DRIVE,Rules.Phase.RETURN,Rules.Phase.PIN,Rules.Phase.SEALED]:
		locked=hall.shutters_down()
	if r.phase in [Rules.Phase.PIN,Rules.Phase.UNBAR,Rules.Phase.SEALED]:
		docked=hall.lined_up(r.notch)
	r.step(dt,actor.position,actor.is_on_floor(),locked,docked)
	hall.sync(r)
	sound.tick(r)
	if r.marked and not r.seen:r.witness(dt,looking_at_slot())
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

func exit_cue()->String:
	# Use the near, player-side threshold. Re-evaluate on yaw changes:
	# "left" is only correct when the operator is facing the counter.
	var bearing:=where(Vector3(Rules.BAY,.0,-6.363))
	if bearing==tx("左边","left"):return tx("向左，走青灯下的交班口。","Left, through EXIT under the green light.")
	if bearing==tx("右边","right"):return tx("向右，走青灯下的交班口。","Right, through EXIT under the green light.")
	if bearing==tx("前方","ahead"):return tx("走青灯下的交班口。","Through EXIT under the green light.")
	return tx("转身找青灯下的交班口。  /  %s","Turn to EXIT under the green light.  /  %s")%bearing

func _info()->void:
	var pad:=controls.source_pad
	var use:="X" if pad else "E"
	var p:=actor.position
	var title:=""
	var hint:=""
	var h:=""
	if paused:
		title=tx("背面库   /   暂停","REVERSE STACKS   /   PAUSED")
		hint=tx("Esc 继续   R 重来   Q 返回   F1 提示   F2 画质   F3 语言","Esc Resume    R Restart    Q Return    F1 Hints    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续   A 重来   查看键 返回   右摇杆按下 提示   Y 画质   LB 语言","B Resume    A Restart    View Return    RS Hints    Y Quality    LB Language")
	elif r.finished:
		title=tx("档案库已交班。","Archive handover complete.")
		if r.seen:title=tx("退件窗的封条没破。玻璃上有掌印。","A handprint on the glass. The seals were intact.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return") if not pad else tx("A 重来    B 返回","A Restart    B Return")
	elif not simple:
		var place:=Rules.at_pad(p)
		var north:=p.z< -5.908
		var pointing:=where(Rules.PAD[int(north)])
		if age<4.88:h=tx("岭川市档案库　 /　背面库","LINGCHUAN ARCHIVE    /    REVERSE STACKS")
		if r.phase in [Rules.Phase.CHECK,Rules.Phase.BAR]:
			title=tx("两端落网。","Both screens closing.")
			hint=tx("按住 %s，留在凹位里。","Keep holding %s in the bay.")%use
		elif r.phase==Rules.Phase.DRIVE:
			title=tx("再转 %d° 就落销。","%d° to the catch.")%ceili((1.-r.progress)*180.)
			hint=tx("按住 %s 到底，中途松手会转回。","Hold %s to the stop. Release early to wind back.")%use
		elif r.phase==Rules.Phase.RETURN:
			if not Rules.clear_of_bay(p):
				title=tx("有人压线，架子停了。","Rack stopped at the safety line.")
				hint=tx("离开红弧，退回手轮旁。","Step back past the red arc to the wheel.")
			else:
				title=tx("正在回转。","Winding back.")
				hint=tx("等手轮停稳再试。","Wait for the wheel to settle.")
		elif r.phase in [Rules.Phase.PIN,Rules.Phase.UNBAR,Rules.Phase.SEALED]:
			if r.phase==Rules.Phase.PIN:title=tx("落销。可以松手了。","Engaging pin. Release now.")
			elif r.phase==Rules.Phase.SEALED:
				hint=tx("两端仍在闭锁。","Both grilles still shut.")
			else:title=tx("等护网升到顶。","Wait for the screens to lift.")
		elif absf(p.z)<5.908:
			hint=tx("穿过架间，去背面。","Go through the stacks to the back.") if r.notch==1 else tx("穿过架间，去交班口。","Go through the stacks to handover.")
		elif place>=0:
			var can:=actor.is_on_floor() and not hop
			var aligned:bool=r.notch==(1 if place==0 else 0)
			if not can:hint=tx("落地后才能转轮。","Land before using the wheel.")
			elif aligned:
				if r.seen and north:title=tx("封条还在。","The seals are intact.")
				else:title=tx("已对正。再按住 %s 可以转回。","Aligned. Hold %s again to reverse.")%use
				hint=tx("穿过入库门，去背面。","Through STACKS to the other side.") if not north else exit_cue()
			else:
				title=tx("按住 %s 转半圈。","Hold %s for a half-turn.")%use
				hint=tx("站稳，落销后松手。","Stay in the recess until it clicks.")
		elif north and r.notch==1:
			hint=tx("到两道门中间，站进手轮前的脚印。  /  %s","Stand on the prints at the wheel between doors.  /  %s")%pointing
		elif north:
			hint=tx("穿过交班门。  /  %s","Walk through EXIT.  /  %s")%where(Vector3(Rules.BAY,0.,-Rules.SCREEN))
		elif p.x>.0:
			hint=tx("跨过交班口的三道白线。  /  %s","Cross the stripes at handover.  /  %s")%where(Rules.EXIT)
		elif r.notch==0:
			title=tx("架道偏在另一边。","The aisle is on the wrong side.") if age<5.17 else ""
			hint=tx("站进红手轮前的脚印。  /  %s","Find the footprints at the red wheel.  /  %s")%pointing
		else:hint=tx("走入库门，穿过密集架。  /  %s","Walk through STACKS.  /  %s")%where(Vector3(-Rules.BAY,.0,Rules.SCREEN))
		if r.timeout>0. and r.phase==Rules.Phase.OPEN:
			if r.message=="land":title=tx("先落地。","Land first.")
			elif r.message=="return":title=tx("没到底，手轮已转回。","Released early. Wheel reset.")
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished and not simple
