extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://servicelead/level.gd")
const FIRST=Rules.START

var r:=Rules.new()
var hall:=preload("res://servicelead/hall.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://servicelead/roomtone.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=PI
var pitch:=-.147
var age:=0.0
var index:=-1
var interact:=false
var cancel:=false
var pad_down:Dictionary={}
var presses:=0
var glimpses:=0
var sunken:=ColorRect.new()
var simple:=false
var paused:=false
var english:=false
var test:=false
var hop:=false
var message_time:=0.
var owns_close:=false
var closing:=false

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	test=args.has("--sl-test")
	english=args.has("--sl-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#101619")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a9bbce")
	air.ambient_light_energy=.193
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#526b78")
		air.fog_light_energy=.113
		air.fog_density=.0171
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
	eye.rotation=Vector3(pitch,yaw,.0)
	eye.fov=74.
	eye.far=60.
	var steps:=preload("res://audio/boot_clicks.gd").new()
	add_child(steps)
	add_child(rig)
	rig.build(eye,steps)
	hall.build(self,rig,eye)
	hall.set_language(english)
	hall.sync(r,rig,actor,eye)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--sl-low"))
	add_child(sound)
	_make_ui()
	_info()
	Input.joy_connection_changed.connect(_controller)
	# Keep menu and sibling chapters on their previous window policy.
	if (DisplayServer.get_name()!="headless" or args.has("--sl-close")) and get_tree().auto_accept_quit:
		owns_close=true
		get_tree().auto_accept_quit=false
	if not test and DisplayServer.get_name()!="headless":
		get_window().focus_exited.connect(_lost_focus)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _make_ui()->void:
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(sunken)
	sunken.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sunken.color=Color(.061,.047,.039,.0)
	sunken.mouse_filter=Control.MOUSE_FILTER_IGNORE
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

func _exit_tree()->void:
	if owns_close:
		get_tree().auto_accept_quit=true
		owns_close=false

func _notification(what:int)->void:
	if what!=NOTIFICATION_WM_CLOSE_REQUEST or not is_inside_tree() or closing:return
	if not is_instance_valid(rig.boot_sound):return
	_release()
	if not owns_close:return
	closing=true
	call_deferred("_finish_close")

func _finish_close(destination:=0)->void:
	# Stop our sources, then let pending commands reach the mixer. Unlike a
	# timer this bounded tail is independent of fixed-FPS simulation speed.
	var start:=Time.get_ticks_msec()
	for voice in sound.channels:voice.stream=null
	rig.boot_sound.stream=null
	while not sound.channels.is_empty() and Time.get_ticks_msec()-start<146:
		await get_tree().process_frame
	if test:print("SL_DRAIN ms=",Time.get_ticks_msec()-start," channels=",sound.channels.size())
	if destination==1:get_tree().change_scene_to_file("res://office.tscn")
	elif destination==2:get_tree().reload_current_scene()
	else:get_tree().quit()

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
	interact=false
	cancel=false
	hop=false
	pad_down.clear()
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
	if closing:return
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
			pad_down.erase(event.button_index)
			return
		if pad_down.has(event.button_index):return
		pad_down[event.button_index]=true
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_X:key=KEY_E
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
			JOY_BUTTON_A:key=KEY_R if paused or r.finished else KEY_SPACE
			JOY_BUTTON_Y:key=KEY_F2 if paused else KEY_F
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_B
			JOY_BUTTON_LEFT_SHOULDER:
				key=KEY_F3 if paused else KEY_R
			JOY_BUTTON_BACK:key=KEY_Q
			JOY_BUTTON_B:key=KEY_Q if r.finished else KEY_ESCAPE
	else:return
	match key:
		KEY_ESCAPE:pause_game(not paused)
		KEY_Q,KEY_R:
			if key==KEY_R and not paused and not r.finished:
				cancel=true
			elif paused or r.finished:
				_release()
				closing=true
				call_deferred("_finish_close",1 if key==KEY_Q else 2)
		KEY_F1:
			simple=not simple
			_info()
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
		KEY_E:
			if not paused and not r.finished:
				interact=true
				presses+=1
		KEY_SPACE:
			if not paused and not r.finished:
				hop=true

func _move(wish:Vector2,dt:float)->void:
	var old:=actor.position
	actor.drive(dt,wish,yaw,pitch,rig.visible_torch,down.has(KEY_SHIFT),down.has(KEY_CTRL),hop,Vector3.ZERO,minf(wish.length(),1.0))
	hop=false
	eye.position.y=1.57-actor.crouch_drop()
	if r.tethered():
		var result:=r.tether(actor.position)
		if actor.position!=result:actor.position=result
	var stepped:=actor.position-old
	stepped.y=.0
	rig.update(dt,actor,eye,yaw,pitch,stepped.length_squared()>.000001)

func clear_ray(origin:Vector3,at:Vector3,exclude_player:=true)->bool:
	var query:=PhysicsRayQueryParameters3D.create(origin,at,1)
	if exclude_player:query.exclude=[actor.get_rid()]
	return eye.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func find_target()->int:
	var idx:=0 if r.state==Rules.REEL else 1
	if not r.active(idx) or actor.position.y>.16:return -1
	var sign_z:=1. if idx==0 else -1.
	var at:=Rules.REEL_AT if idx==0 else Rules.STAND
	var hand:=actor.position+Vector3.UP*1.29
	if hand.distance_to(at)>2.025 or absf(hand.x)>1.487:return -1
	if (at.z-hand.z)*sign_z<.282:return -1
	var sight:=at-eye.global_position
	var look:=-eye.global_basis.z
	var flat:=Vector3(-sin(yaw),.0,-cos(yaw))
	var body_dir:=Vector3(at.x-hand.x,.0,at.z-hand.z)
	if look.dot(sight)<.024 or flat.dot(body_dir.normalized())<.239:return -1
	# Allow the player to look at the glass directly above the receiving cradle.
	var glance:=Vector3(.0,1.663,at.z)-eye.global_position
	var score:=maxf(look.dot(sight.normalized()),look.dot(glance.normalized()))
	if score<(.662 if not rig.shoulder else .847):return -1
	if not clear_ray(hand,at) or not clear_ray(eye.global_position,at):return -1
	return idx

func in_frame()->bool:
	if actor.position.z< -10.81 or actor.position.z> -7.61 or absf(actor.position.x)>1.594:return false
	var viewport:=eye.get_viewport().get_visible_rect()
	var inset:=viewport.grow(-.062*viewport.size.y)
	for pt:Vector3 in [Rules.END_A,Rules.END_B,Rules.GLASS+Vector3(-.436,-.553,.0),Rules.GLASS+Vector3(.436,-.553,.0)]:
		var view:=pt-eye.global_position
		if not eye.is_position_in_frustum(pt) or (-eye.global_basis.z).dot(view.normalized())<.63:return false
		if not inset.has_point(eye.unproject_position(pt)):return false
		if not clear_ray(eye.global_position,pt,not rig.shoulder):return false
	glimpses+=1
	return true

func _physics_process(dt:float)->void:
	if closing:return
	if paused or r.finished:
		_info()
		return
	age+=dt
	message_time=maxf(0.,message_time-dt)
	var pan:=controls.look_vector()
	if not pan.is_zero_approx():_look(pan*Vector2(2.35,1.86)*dt)
	var direction:=Vector2(float(down.has(KEY_D))-float(down.has(KEY_A)),float(down.has(KEY_S))-float(down.has(KEY_W)))
	if direction.is_zero_approx():direction=controls.move_vector()
	_move(direction,dt)
	if actor.position.y< -1.38 or absf(actor.position.x)>6.52 or absf(actor.position.z)>20.18:
		actor.spawn_at(FIRST,true)
		actor.velocity=Vector3.ZERO
		actor.reset_physics_interpolation()
		hop=false
		r.recall()
		r.invalid_crossings+=1
		rig.update(.0,actor,eye,yaw,pitch,false)
	index=find_target()
	if cancel:r.recall()
	elif interact and actor.is_on_floor():r.touch(index,actor.position)
	interact=false
	cancel=false
	r.advance(dt,actor.position)
	hall.sync(r,rig,actor,eye)
	sound.tick(r)
	if not r.seen:r.observe(dt,in_frame())
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func tx(zh:String,en:String)->String:return en if english else zh
func _info()->void:
	var pad:=controls.source_pad
	var action:="X" if pad else "E"
	var reset:="LB" if pad else "R"
	var title:=""
	var hint:=""
	var status:=""
	if paused:
		title=tx("多出来的一段　/　暂停","EXTRA LENGTH   /   PAUSED")
		hint=tx("Esc 继续   R 重来   Q 返回   F1 提示   F2 画质   F3 语言","Esc Resume   R Restart   Q Return   F1 Hints   F2 Quality   F3 Language")
		if pad:hint=tx("B 继续   A 重来   查看键 返回   右摇杆按下 提示   Y 画质   LB 语言","B Resume   A Restart   View Return   RS Hints   Y Quality   LB Language")
	elif r.finished:
		title=tx("巡检灯已交回。","Inspection lamp returned.")
		if r.seen:title=tx("两枚铅封都没动。线多了一弯。","Neither seal moved. There was one more bend.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return") if not pad else tx("A 重来    B 返回","A Restart    B Return")
	elif not simple:
		if age<3.45:status=tx("岭川市总务处　/　人防廊","LINGCHUAN   /   SHELTER GALLERY")
		match r.state:
			Rules.REEL:
				if index==0:hint=action+tx("　取巡检灯","   Take inspection lamp")
				elif r.hint_age>1.8:hint=tx("去红色线盘取灯。","Pick up the lamp at the red reel.")
			Rules.LIFT,Rules.HAND:
				var spare:=maxf(.0,Rules.Cord.STOCK-r.wire.used)
				status=(tx("余线  %.1f 米","Line  %.1f m")%spare)+tx("     %s 收回","     %s Recall")%reset
				if r.warning>.0:
					status=tx("线长 22.52 米","Reel  22.52 m")+tx("     %s 收回","     %s Recall")%reset
					hint=tx("到灯座还差 %.1f 米。沿原路退回，绕柱子近侧。","%.1f m short at the cradle. Retrace the nearest post.")%r.closest_fault
				elif r.taut>.0:hint=tx("线绷紧了。倒回去绕开远侧。","Line taut. Retrace around the nearer side.")
				elif index==1:hint=action+tx("　交回巡检灯","   Return inspection lamp")
				elif r.hint_age<5.:hint=tx("送到对面的三角座，别绕远。","Take it to the opposite triangle. Keep the line short.")
			Rules.RETURNING:hint=tx("正在收线。","Rewinding.")
			Rules.SEATED:
				if r.phase>4.2 and actor.position.z> -11.41:hint=tx("走交班通道。","Take the staff passage.")
				elif actor.position.z< -15.94:hint=tx("跨过白线交班。","Cross the stripes to sign out.")
	if message_time>0. and not r.finished:status=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=status
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished and not simple
