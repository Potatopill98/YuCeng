extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://afterheat/level.gd")
const FIRST=Rules.START
const SPEED=Rules.FOOT
var r:=Rules.new()
var hall:=preload("res://afterheat/hall.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://afterheat/roomtone.gd").new()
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
var pad_lens:=false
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
	test=args.has("--ah-test")
	english=args.has("--ah-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#101619")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#aabac0")
	air.ambient_light_energy=.187
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#587775")
		air.fog_light_energy=.184
		air.fog_density=.0131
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
	hall.build(self,rig,eye)
	hall.set_language(english)
	hall.sync(r,rig)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--ah-low"))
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
		pad_lens=false
	hop=false
	queued=false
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
			if event.button_index==JOY_BUTTON_LEFT_SHOULDER:pad_lens=false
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
				if pad_lens:return
				pad_lens=true
				key=KEY_F3 if paused else KEY_V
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
		KEY_V:
			if not paused and not r.finished:r.visor(actor.position)
		KEY_H:
			if not (paused or r.finished):
				simple=false
				live_keys.toggle_guide()
		KEY_B:
			if not paused and not r.finished:
				rig.shoulder=not rig.shoulder
		KEY_F:
			if not paused and not r.finished:rig.visible_torch=not rig.visible_torch
		KEY_SPACE:
			if not paused and not r.finished and actor.can_start_ground_jump():
				hop=true
		KEY_E:
			if not paused and not r.finished and not hop:
				queued=true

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

var queued:=false
var index:=-1
var aligned:=false
var near_lift:=-1
var glimpses:=0

func _select()->void:
	index=-1
	aligned=false
	near_lift=-1
	var p:=actor.position
	for i in 5:
		var diff:Vector3=p-Rules.LEVELS[i]
		if diff.z< -1.709 or diff.z>2.621 or absf(diff.x)>1.653:continue
		if r.pressed[i]:
			if r.height[i]<Rules.TALL:near_lift=i
			continue
		index=i
		if not Rules.reach(i,p):return
		var from:=p+Vector3.UP*1.53
		var to:=Rules.target(i)
		var sight:=to-from
		if (-eye.global_basis.z).dot(sight.normalized())<.67:return
		var ray:=PhysicsRayQueryParameters3D.create(from,to+Vector3.FORWARD*.154,1,[actor.get_rid()])
		var hit:=actor.get_world_3d().direct_space_state.intersect_ray(ray)
		aligned=hit.get("collider")==hall.gates[i]
		return

func view_surface()->bool:
	var origin:=eye.global_position
	if origin.z> -12.121 or origin.z< -17.58 or origin.x< -5.139 or origin.x> -.178:return false
	for at:Vector3 in [Rules.CALL, Rules.CALL+Vector3(.0,-.519,-.085)]:
		var aim:=at-origin
		if (-eye.global_basis.z).dot(aim.normalized())<.886:return false
		var q:=PhysicsRayQueryParameters3D.create(origin,at,1)
		if not rig.shoulder:q.exclude=[actor.get_rid()]
		if not eye.get_world_3d().direct_space_state.intersect_ray(q).is_empty():return false
	glimpses+=1
	return true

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
	if queued:
		_select()
		if not hop and r.push(index,actor.position,actor.is_on_floor(),aligned):actuate=.217
		queued=false
	_move(direction,dt)
	r.advance(dt,actor.position,actor.is_on_floor())
	hall.sync(r,rig)
	_select()
	sound.tick(r)
	if r.triggered and not r.seen:r.observe(dt,r.on and view_surface())
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func tx(zh:String,en:String)->String:return en if english else zh
func _info()->void:
	var p:=actor.position
	var pad:=controls.source_pad
	var use:="X" if pad else "E"
	var view:="LB" if pad else "V"
	var title:=""
	var hint:=""
	var h:=""
	var wrong:=Rules.in_recess(p)
	if paused:
		title=tx("余温   /   暂停","AFTERHEAT   /   PAUSED")
		hint=tx("Esc 继续   R 重来   Q 返回   F1 提示   F2 画质   F3 语言","Esc Resume    R Restart    Q Return    F1 Hints    F2 Quality    F3 Language")
		if pad:hint=tx("B 继续   A 重来   查看键 返回   右摇杆按下 提示   Y 画质   LB 语言","B Resume    A Restart    View Return    RS Hints    Y Quality    LB Language")
	elif r.finished:
		title=tx("旧话局已交班。","Exchange handover complete.")
		if r.seen:title=tx("空席的应答板上，又亮了三处。","Three fresh traces on the vacant desk’s upper panel.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return") if not pad else tx("A 重来    B 返回","A Restart    B Return")
	elif not simple:
		h=tx("显温   /   %s  收起","HEAT   /   %s  STOW")%view if r.on else tx("%s   /   举起显温器","%s   /   HEAT VIEWER")%view
		if near_lift!=-1:
			hint=tx("门框亮青，便可通过。","The frame turns green when clear.")
		elif wrong>0:
			title=tx("这里只有回风机。","Only an exhaust fan.")
			hint=tx("从开着的门回去，试试另一道推杆。","Go back the way you came. Try the other bar.")
		elif index!=-1:
			if not actor.is_on_floor() or hop:hint=tx("落地再推。","Land before pressing.")
			elif not Rules.reach(index,p):hint=tx("靠近有脚印的推杆。","Approach the push bar by the footprints.")
			elif not aligned:hint=tx("面向推杆。","Face the push bar.")
			else:
				title=tx("%s   推开","%s   PUSH")%use
				if index==0:
					hint=tx("看样板上的三枚指印，再去找相同的推杆。","Check the three warm prints on the sample. Find a match.") if r.on else tx("点 %s 看样板上的余温。","Tap %s to read the sample.")%view
				else:hint=tx("找三枚指印，不是整条发热。","Look for three prints, not a heated strip.")
		elif not r.arrivals[0]:
			if not r.pressed[0]:
				title=tx("岭川市旧话局   /   余温","LINGCHUAN EXCHANGE   /   AFTERHEAT") if age<6.12 else ""
				hint=tx("点 %s 看样板推杆，记住三枚指印。","Tap %s at the sample. Remember the three warm prints.")%view if not r.on else tx("推杆上有三枚指印。走到脚印前。","Three warm prints. Step up to the bar.")
			else:hint=tx("穿过样板门。","Walk through the sample gate.")
		elif not r.arrivals[3] or p.z> -8.17:
			hint=tx("找三枚指印的推杆。整道余温通往回风间。","Follow three prints. A solid warm strip leads to a fan.") if r.on else tx("点 %s 比较推杆上的余温。","Tap %s to compare traces on the bars.")%view
		elif p.z> -14.6:
			hint=tx("前面是撤掉的总机席。","The old operator’s booth is ahead.")
		elif p.x<.652:
			if not r.on and p.z< -14.68:hint=tx("右侧青灯口继续　｜　%s 可看应答板","Green exit on the right    |    %s to inspect calls")%view
			elif r.seconds>2.896:hint=tx("走青灯下的交班口。","Take the handover door under the green light.")
		elif p.z> -19.57:hint=tx("走青灯下的交班口。","Take the handover door under the green light.")
		else:hint=tx("跨过三道白线。","Cross all three white stripes.")
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,true)
	dot.visible=not paused and not r.finished and not simple
