extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://watermark/level.gd")
const FIRST=Rules.START
const SPEED=Rules.FOOT
var r:=Rules.new()
var hall:=preload("res://watermark/pumphouse.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://watermark/resonance.gd").new()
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
var pad_e:=false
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
	test=args.has("--wm-test")
	english=args.has("--wm-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#0b141b")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a7b7c8")
	air.ambient_light_energy=.187
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#65837f")
		air.fog_light_energy=.184
		air.fog_density=.0112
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
	hall.sync(r,age)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--wm-low"))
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
		pad_e=false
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
		if down.has(key):return
		if not paused and not r.finished:down[key]=true
	elif event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		if not event.pressed:
			if event.button_index==JOY_BUTTON_X:pad_e=false
			return
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
			JOY_BUTTON_A:key=KEY_R if paused or r.finished else KEY_SPACE
			JOY_BUTTON_X:
				if pad_e:return
				pad_e=true
				key=KEY_E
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
				hop=true
		KEY_E:
			if not paused and not r.finished and not hop:
				if r.press(actor.position,actor.is_on_floor()):actuate=.217

var actuate:=0.
func _move(wish:Vector2,dt:float)->void:
	var previous:=actor.position
	actor.drive(dt,wish,yaw,pitch,false,down.has(KEY_SHIFT) or sprint_pad,down.has(KEY_CTRL) or controls.brace,hop,Vector3.ZERO,wish.length())
	hop=false
	var delta:=actor.position-previous
	delta.y=.0
	rig.update(dt,actor,eye,yaw,pitch,delta.length_squared()>.000001)
	eye.position.y-=actor.crouch_drop()
	actuate=maxf(0.,actuate-dt)
	if actuate>0. and not rig.shoulder:
		var shift:=sin(PI*actuate/.217)
		rig.hands.position+=Vector3(-.062*shift,.031*shift,-.052*shift)
		rig.hands.rotation.z-=.129*shift

func watching_mark()->bool:
	# Both a geometrically unobstructed sightline and a physical viewing arc
	# are required. The wet wall can be passed without looking at it.
	var p:=eye.global_position
	if p.z<6.86 or p.z>14.466 or p.x<1.659:return false
	var aim:=Rules.DRY
	aim.y=.378+r.moisture*1.978
	var line:=aim-p
	if line.length_squared()>66.257 or (-eye.global_basis.z).dot(line.normalized())<.894:return false
	var ray:=PhysicsRayQueryParameters3D.create(p,aim,1,[actor.get_rid()])
	return eye.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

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
	var bars:=false
	var docked:=false
	if r.phase in [Rules.Phase.FLOW,Rules.Phase.TRIM,Rules.Phase.PROVE,Rules.Phase.DRAIN]:
		bars=hall.bars_set()
	if r.phase in [Rules.Phase.PROVE,Rules.Phase.OPENING]:
		docked=hall.aligned()
	r.step(dt,actor.position,actor.is_on_floor(),bars,docked)
	hall.sync(r,age)
	sound.tick(r)
	if r.marked and not r.seen and r.moisture<1.:r.witness(dt,watching_mark())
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
	var active:=Rules.near(p) and Rules.safe(p) and actor.is_on_floor() and not hop
	if paused:
		title=tx("旧水位   /   暂停","OLD WATERLINE   /   PAUSED")
		hint=tx("Esc 继续   R 重来   Q 返回   F1 提示   F2 画质   F3 语言","Esc Resume    R Restart    Q Return    F1 Hints    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续   A 重来   查看键 返回   右摇杆按下 提示   Y 画质   LB 语言","B Resume    A Restart    View Return    RS Hints    Y Quality    LB Language")
	elif r.finished:
		title=tx("干区已交班。","Dry room handover complete.")
		if r.seen:title=tx("泵停了。旧水痕还在往上爬。","The pump was off. The old waterline kept rising.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return") if not pad else tx("A 重来    B 返回","A Restart    B Return")
	elif not simple:
		var there:=where(Rules.DESK)
		if age<4.88:h=tx("岭川市调水站   /   旧水位","LINGCHUAN TRANSFER   /   OLD WATERLINE")
		if r.held:
			title=tx("有人踩在黄线上，泵停了。","Pump interlock: the yellow mat is occupied.")
			hint=tx("离开斜纹区，回到转水台。  /  %s","Step off the stripes and return to the control.   /   %s")%there
		elif r.phase==Rules.Phase.OPEN:
			if p.x>1.68 and p.z>6.66:
				if p.x>8.45:hint=tx("跨过交班口的三道白线。","Cross the three handover stripes.")
				elif p.z<9.191:hint=tx("前往干区。","Continue to the dry room.")
				elif r.marked and r.moisture<1.:hint=""
				else:hint=tx("走青灯下的交班口。  /  %s","Exit beneath the green light.  /  %s")%where(Vector3(9.33,0.,11.54))
			elif p.z< -6.65:
				hint=tx("走二池浮台，回抄表间。  /  %s","Cross FLOAT 02 to the meter room.  /  %s")%where(Vector3(Rules.WIDTH,0.,-5.121))
			elif p.z<6.66:
				hint=tx("顺坡走到对岸。  /  %s","Follow the ramp to the far landing.  /  %s")%where(Vector3(-Rules.WIDTH,.0,-7.58)) if p.x<0. else tx("过浮台，进抄表间。  /  %s","Cross to the meter room.  /  %s")%where(Vector3(Rules.WIDTH,0.,8.153))
			else:
				if active:title=tx("已接平。再点 %s 可复位。","Docked. Tap %s again to reset.")%use
				if r.message=="back" and r.timer>0.:title=tx("有人上道，闸门已抬回。","Gate reopened: mat occupied.")
				hint=tx("走一池的下坡道。  /  %s","Take RAMP 01.  /  %s")%where(Vector3(-Rules.WIDTH,0.,5.991))
		elif r.phase in [Rules.Phase.TRIM,Rules.Phase.PROVE,Rules.Phase.OPENING]:
			title=tx("停泵。两岸接平中。","Pump off. Docking the float.")
			hint=tx("门框转青，再走一池下坡道。","When the frame turns green, take RAMP 01.")
		elif r.phase in [Rules.Phase.CLOSING,Rules.Phase.DRAIN]:
			title=tx("回水复位。","Returning water to the first basin.")
			hint=tx("留在台旁，等表归零。","Stand by the control until the dial resets.")
		elif r.phase==Rules.Phase.FLOW:
			h=tx("停泵带  /  85 — 102","STOP BAND  /  85 – 102")
			if active:
				if r.band():
					title=tx("%d　 /　现在点 %s 停泵","%d   /   Tap %s now to stop")%[r.dial(),use]
					hint=tx("浮台会自己接平。","The float will level itself.")
				else:
					title=tx("表针   %03d","DIAL   %03d")%r.dial()
					hint=tx("指到 85—102 时，再点 %s。","Tap %s again at 85–102.")%use if r.dial()<85 else tx("等表针回到青段，再点 %s。","Wait for the return, then tap %s in the band.")%use
			else:hint=tx("回转水台才能停泵。  /  %s","Return to the control to stop.  /  %s")%there
		elif active:
			if r.phase==Rules.Phase.PAUSED:
				title=tx("停在 %d。点 %s 续泵。","Stopped at %d. Tap %s to resume.")%[r.dial(),use]
				hint=tx("水量保留，等表针进青段。","No water lost. Wait for the green band.")
			else:
				title=tx("点 %s 启泵，给二池送水。","Tap %s to fill basin 02.")%use
				hint=tx("表针进青段，再点一次停泵。","Tap again when the needle reaches the green band.")
		elif Rules.near(p) and not actor.is_on_floor():
			hint=tx("落地后操作转水台。","Land first to use the control.")
		else:
			title=tx("一池的检修道淹了。","The first walkway is flooded.") if age<5.75 else ""
			if Rules.on_mat(p) and p.z<7.93:title=tx("离开斜纹区才能操作。","Step off the stripes to operate.")
			hint=tx("去转水台前的白脚印。  /  %s","Stand on the white prints at the control.  /  %s")%there
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished and not simple
