extends Node3D
const Rig:=preload("res://staticload/balance.gd")
const Phase:=Rig.Phase
const Spawn:=Vector3(-3,.02,11.70)
const BRAKE:=Vector3(-1.47,-Rig.DROP,-3.36)
var rig:=Rig.new()
var plant:=preload("res://staticload/hall_set.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var uniform:=preload("res://player/uniform.gd").new()
var audio:=preload("res://staticload/sound.gd").new()
var player:=preload("res://office/solo_motion_adapter.gd").new()
var pad_sprint:=false
var pad_crouch:=false
var camera:=Camera3D.new()
var hud:=Label.new()
var subtitle:=Label.new()
var english:=false
var paused:=false
var finished:=false
var hop:=false
var yaw:=0.0
var pitch:=0.0
var time:=0.0
var recovery:=0
var step_metres:=.25
var pause_controls:=false
var fake_window:=false

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	english=args.has("--staticload-en")
	fake_window=args.has("--staticload-test")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#0d1517")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#adc4c0")
	air.ambient_light_energy=.48
	environment.environment=air
	add_child(environment)
	player.platform_floor_layers=0
	camera.position.y=1.57
	camera.fov=74
	camera.current=true
	player.add_child(camera)
	add_child(player)
	player.spawn_at(Spawn,true)
	var clicks:=preload("res://audio/boot_clicks.gd").new()
	add_child(clicks)
	add_child(uniform)
	uniform.build(camera,clicks)
	plant.build(self,uniform.grain)
	plant.set_language(english)
	plant.sync(rig,0,english)
	add_child(audio)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--staticload-low"))
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	for l in [hud,subtitle]:
		overlay.add_child(l)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.add_theme_color_override("font_outline_color",Color("#071111"))
		l.add_theme_constant_override("outline_size",8)
		l.add_theme_color_override("font_color",Color("#ede4c8") if l==hud else Color("#cee0d6"))
		l.add_theme_font_size_override("font_size",31 if l==hud else 26)
	hud.offset_top=-129
	hud.offset_bottom=-76
	subtitle.offset_top=-75
	subtitle.offset_bottom=-18
	var dot:=Label.new()
	overlay.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.text="·"
	dot.add_theme_font_size_override("font_size",29)
	Input.joy_connection_changed.connect(_connection)
	if DisplayServer.get_name()!="headless" and not fake_window:
		get_window().focus_exited.connect(_unfocus)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _unfocus()->void:
	if not paused and not finished:pause_game(true)

func _connection(id:int,connected:bool)->void:
	if connected or id!=controls.index:return
	controls.index=-1
	controls.wipe()
	if controls.source_pad:_unfocus()

func pause_game(value:bool)->void:
	if finished:return
	paused=value
	hop=false
	rig.tow=false
	controls.wipe()
	pad_sprint=false
	pad_crouch=false
	player.cancel_intent()
	audio.hold(value)
	pause_controls=value
	if DisplayServer.get_name()!="headless" and not fake_window:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

func _look(delta:Vector2)->void:
	yaw=wrapf(yaw-delta.x,-PI,PI)
	pitch=clampf(pitch-delta.y,-1.36,1.36)
	camera.rotation=Vector3(pitch,yaw,0)

func _input(e:InputEvent)->void:
	if e is InputEventMouseMotion:
		if not paused and not finished:
			var raw:Vector2=e.screen_relative if not e.screen_relative.is_zero_approx() else get_viewport().get_final_transform().basis_xform(e.relative)
			if raw.length_squared()>2.0:controls.source_pad=false
			_look(raw*.0023)
		return
	if e is InputEventJoypadMotion:
		if not paused and not finished:controls.axis(e.device,e.axis,e.axis_value)
		return
	var key:=KEY_NONE
	if e is InputEventKey:
		if not e.pressed or e.echo:return
		key=e.physical_keycode if e.physical_keycode!=0 else e.keycode
		controls.source_pad=false
	elif e is InputEventJoypadButton:
		if not controls.button(e.device,e.button_index,e.pressed):return
		if e.button_index==JOY_BUTTON_LEFT_STICK:
			pad_sprint=e.pressed and not paused
			return
		if e.button_index==JOY_BUTTON_RIGHT_STICK:
			pad_crouch=e.pressed and not paused
			return
		if not e.pressed:return
		match e.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_A:key=KEY_SPACE
			JOY_BUTTON_X:key=KEY_E
			JOY_BUTTON_Y:key=KEY_F2 if paused else KEY_F
			JOY_BUTTON_BACK:key=KEY_Q
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_B
			JOY_BUTTON_LEFT_SHOULDER:
				if paused:key=KEY_F3
			JOY_BUTTON_B:
				if finished:key=KEY_Q
				elif paused:key=KEY_ESCAPE
	else:return
	match key:
		KEY_ESCAPE:pause_game(not paused)
		KEY_Q:
			if finished or paused:
				audio.shutdown()
				get_tree().change_scene_to_file("res://office.tscn")
		KEY_R:
			if paused or finished:
				audio.shutdown()
				get_tree().reload_current_scene()
		KEY_F2:quality.select_low(not quality.low)
		KEY_F3:
			english=not english
			plant.set_language(english)
			plant.sync(rig,0.0,english)
		KEY_F:
			if not paused and not finished:uniform.visible_torch=not uniform.visible_torch
		KEY_H:
			if not (paused or finished):live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not finished:uniform.shoulder=not uniform.shoulder
		KEY_SPACE:
			if not paused and not finished and not rig.tow:hop=true
		KEY_E:
			if not paused and not finished:interact()

func by_handle()->bool:
	var p:=player.position
	return absf(p.x-Rig.A)<.95 and p.z-rig.cart>=.97 and p.z-rig.cart<2.17 and absf(p.y)<.35

func aboard()->bool:
	var p:=player.position
	return absf(p.x-(Rig.B-.60))<.96 and absf(p.z)<.96 and absf(p.y)<.20 and player.is_on_floor()

func by_brake()->bool:
	return player.position.distance_to(BRAKE)<1.70 and player.position.z< -2.67

func interact()->void:
	match rig.phase:
		Phase.FEED:
			if rig.tow:rig.tow=false
			elif by_handle() and player.is_on_floor():
				rig.tow=true
				hop=false
		Phase.BOARD:
			if aboard():rig.discharge()
		Phase.WEIGH,Phase.WARN:
			if by_brake():rig.brake()
		Phase.CAUGHT:
			if absf(player.position.x-Rig.A)<2.2 and absf(player.position.z)<2.4:rig.brake()

func _on_floorbox(x:float,y:float)->bool:
	var p:=player.position
	return player.is_on_floor() and absf(p.x-x)<2.22 and absf(p.z)<2.4 and absf(p.y-y)<.15

func _move(s:Vector2,dt:float)->void:
	var transport:=Vector3.ZERO
	var hauling:=rig.tow
	if rig.tow:
		# Wheels are on rails, with reversible hand-off until the dog catches.
		# Follow the handle from the player's own position; never snap their camera to it.
		var gap:=player.position.z-rig.cart
		var old_z:=rig.cart
		rig.push(-s.y*1.65,dt)
		transport.z=(rig.cart-old_z)/dt+clampf((1.27-gap)*5.0,-1.7,1.7)
		transport.x=clampf((Rig.A-player.position.x)*6.0,-1.6,1.6)
	var before:=player.position
	var sprint:=not hauling and (pad_sprint if controls.source_pad else Input.is_key_pressed(KEY_SHIFT))
	var crouch:=not hauling and (pad_crouch if controls.source_pad else Input.is_key_pressed(KEY_CTRL))
	player.drive(dt,Vector2.ZERO if hauling else s,yaw,pitch,uniform.visible_torch,sprint,crouch,hop and not hauling,transport,s.limit_length().length())
	hop=false
	var walked:=(Vector2(player.position.x,player.position.z)-Vector2(before.x,before.z)).length()
	if player.is_on_floor():
		step_metres+=walked
		if step_metres>=1.47:
			step_metres-=1.47
			uniform.sound("step",player.global_position,-10.0)
	uniform.update(dt,player,camera,yaw,pitch,walked>.0008,float(player.gait.crouch),bool(player.gait.fast))

func recover()->void:
	# Recovery only below the pit. Never move a player to the ramp during normal travel.
	recovery+=1
	rig.tow=false
	if rig.phase>=Phase.ZERO:
		player.spawn_at(Vector3(-2.03,-Rig.DROP+.03,-4.67))
		if rig.phase==Phase.CAUGHT:rig.brake()
	elif rig.phase>=Phase.OFFLOAD:
		player.spawn_at(Vector3(Rig.B,rig.b_y()+.035,0))
	else:player.spawn_at(Spawn)

func _physics_process(dt:float)->void:
	if paused or finished:
		_info()
		return
	time+=dt
	var s:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if s.is_zero_approx():pause_controls=false
	if pause_controls:s=Vector2.ZERO
	if s.is_zero_approx():s=controls.move_vector()
	var pan:Vector2=controls.look_vector()
	if not pan.is_zero_approx():_look(Vector2(pan.x*2.35,pan.y*1.86)*dt)
	var a:=_on_floorbox(Rig.A,rig.a_y())
	var b:=_on_floorbox(Rig.B,rig.b_y())
	var previous:=rig.stroke
	rig.update(dt,b,a)
	plant.sync(rig,dt,english)
	# Couple only grounded feet; jumps still use gravity and the actual car collider.
	var delta_y:=rig.stroke-previous
	if a:player.position.y-=delta_y
	if b:player.position.y+=delta_y
	audio.follow(rig,dt)
	_move(s,dt)
	var p:=player.position
	if p.y< -5.99:recover()
	if rig.phase==Phase.LAND and p.z< -3.97 and player.is_on_floor():
		rig.mark_clear()
	if rig.phase==Phase.ZERO and p.x<.67 and p.z< -2.45:
		# The anomaly never plays behind the player or while looking at the floor.
		var bay:=Vector3(-2.0,-1.72,-2.42)-camera.global_position
		if -camera.global_basis.z.dot(bay.normalized())>.85:rig.witness()
	if rig.phase==Phase.WARN and absf(p.x-Rig.A)<2.2 and p.z> -1.03 and p.z<2.2:
		rig.step_unbraked()
	if p.x< -7.72 and absf(p.z)<2.4 and p.y<LIMIT_Y:rig.approach_exit()
	if rig.phase==Phase.SAFE and rig.exit_slide==1.0 and p.x< -11.69 and absf(p.z)<1.54 and p.y<LIMIT_Y and player.is_on_floor():
		finished=true
		uniform.boot_sound.stop()
		audio.shutdown()
		if not fake_window:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

const LIMIT_Y:=-3.0

func _txt(cn:String,en:String)->String:
	return en if english else cn

func _info()->void:
	var use:="X" if controls.source_pad else "E"
	var head:=""
	var line:=""
	if paused:
		head=_txt("检验暂停","TEST PAUSED")
		line=_txt("Esc 继续    R 重来    Q 返回    F2 画质    F3 语言","Esc Resume    R Restart    Q Return    F2 Quality    F3 Language")
		if controls.source_pad:line=_txt("B 继续   查看键 返回   Y 画质   LB 语言","B Resume   View Return   Y Quality   LB Language")
	elif finished:
		head=_txt("静载检验场  ·  已撤出","LOAD TEST   /   EVACUATED")
		var reading:=_txt("空笼复核：%03d kg","Tare: %03d kg")%roundi(rig.load_a)
		line=reading+_txt("     ·     R 重来    Q 返回","     /     R Restart    Q Return")
		if controls.source_pad:line=reading+_txt("     ·     B 返回","     /     B Return")
	else:
		match rig.phase:
			Phase.FEED:
				if rig.tow:
					head=_txt("W / S  推拉至黄线     ·     %s 松手","W / S  Push to stripe     /     %s Let go")%use
					if controls.source_pad:head=head.replace("W / S",_txt("左摇杆","Left stick"))
				elif by_handle():head=_txt("%s  握住砝码车把手","%s  Grip the cart")%use
				elif time>2.45:head=_txt("站到砝码车的黄把手后","Stand behind the yellow cart handle")
			Phase.HAUL,Phase.LOAD:
				head=_txt("甲笼试重     ·     等右侧乙笼平层","Testing A    /    Wait for B on the right")
			Phase.BOARD:
				if aboard():head=_txt("%s  拉卸车索，随乙笼下行","%s  Release weight and ride B down")%use
				else:head=_txt("进入右侧乙笼的蓝框","Stand in the blue marks inside B")
			Phase.OFFLOAD:
				head=_txt("左侧试重车卸向下层","To your left: weight rolling off A")
			Phase.RIDE:head=_txt("乙笼下行","B descending")
			Phase.LAND:
				head=_txt("出笼，向左复核甲笼空重","Step forward and check car A on the left")
			Phase.ZERO:
				head=_txt("到左侧黄线，回身查看甲笼","Turn back at the yellow stripe to check A")
			Phase.WEIGH,Phase.WARN:
				if rig.latched:head=_txt("抱闸待扣     ·     等甲笼停稳","Brake armed    /    Wait for A")
				elif by_brake():head=_txt("%s  拉下红柄抱闸","%s  Engage the red brake")%use
				elif rig.phase==Phase.WEIGH and rig.clock<1.44:head=""
				else:head=_txt("进甲笼前，先拉表旁红柄","Before boarding A, brake at the gauge")
			Phase.RUNAWAY:head=_txt("甲笼失控！","CAR A SLIPPING")
			Phase.CAUGHT:head=_txt("安全钳已咬合     ·     %s 拉绳回座","Safety catch    /    %s Pull reset cord")%use
			Phase.RESET:head=_txt("正在回座","Lowering to dock")
			Phase.SAFE:head=_txt("穿过甲笼侧门，从绿灯通道撤离","Leave through A's side gate under the green light")
	hud.text=head
	subtitle.text=line
	live_keys.preview(hud,subtitle,null,paused or finished,english,controls.source_pad,false)
