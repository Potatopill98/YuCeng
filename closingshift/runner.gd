extends Node3D
## Self-contained single-player entrance. Does not register chapters or touch saves.
const Rules=preload("res://closingshift/level.gd")
const FIRST=Rules.START

var r:=Rules.new()
var hall:=preload("res://closingshift/hall.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var sound:=preload("res://closingshift/roomtone.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var dot:=Label.new()
var chip:=Label.new()
var down:Dictionary={}
var yaw:=0.0
var pitch:=-.079
var age:=0.0
var buildup:=0.
var run_speed:=0.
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
	test=args.has("--cs-test")
	english=args.has("--cs-en")
	var environment:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#101619")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#aabac0")
	air.ambient_light_energy=.173
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#5f736e")
		air.fog_light_energy=.113
		air.fog_density=.0247
		air.fog_height=.0
		air.fog_sky_affect=.53
	environment.environment=air
	add_child(environment)
	actor.collision_layer=1
	actor.platform_floor_layers=0
	add_child(actor)
	actor.set_ground_pace(Rules.WALK,Rules.RUN)
	actor.spawn_at(FIRST,true)
	actor.add_child(eye)
	eye.position.y=1.57
	eye.current=true
	eye.rotation.x=pitch
	eye.fov=74.
	eye.far=60.
	var steps:=preload("res://audio/boot_clicks.gd").new()
	add_child(steps)
	add_child(rig)
	rig.build(eye,steps)
	hall.build(self,rig,eye)
	hall.set_language(english)
	hall.sync(r)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--cs-low"))
	add_child(sound)
	_make_ui()
	_info()
	Input.joy_connection_changed.connect(_controller)
	# Keep menu and sibling chapters on their previous window policy.
	if DisplayServer.get_name()!="headless" and get_tree().auto_accept_quit:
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

func _finish_close()->void:
	# Stop our sources, then let pending commands reach the mixer. Unlike a
	# timer this bounded tail is independent of fixed-FPS simulation speed.
	var start:=Time.get_ticks_msec()
	for voice in sound.channels:voice.stream=null
	rig.boot_sound.stream=null
	while Time.get_ticks_msec()-start<139:
		await get_tree().process_frame
	if test:print("CS_DRAIN ms=",Time.get_ticks_msec()-start," channels=",sound.channels.size())
	get_tree().quit()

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
	actor.cancel_intent()
	hop=false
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
			return
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
			JOY_BUTTON_A:key=KEY_R if paused or r.finished else KEY_SPACE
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
			if not paused and not r.finished:
				hop=true

func _move(wish:Vector2,dt:float)->void:
	var previous:=actor.position
	actor.drive(dt,wish,yaw,pitch,rig.visible_torch,down.has(KEY_SHIFT) or controls.brace,down.has(KEY_CTRL),hop,Vector3.ZERO,minf(wish.length(),1.0))
	hop=false
	eye.position.y=1.57-actor.crouch_drop()
	run_speed=Rules.RUN if actor.gait.fast else lerpf(Rules.WALK,actor.SNEAK,actor.gait.crouch)
	var delta:=actor.position-previous
	delta.y=.0
	buildup=move_toward(buildup,1. if actor.gait.fast and delta.length()>dt*3.6 else .0,dt*2.377)
	eye.fov=74.+(1.731 if quality.low else 4.086)*smoothstep(.0,1.,buildup)
	rig.update(dt,actor,eye,yaw,pitch,delta.length_squared()>.000001)

func view_surface()->bool:
	var origin:=eye.global_position
	if origin.z> -144.09 or origin.z< -151.58:return false
	# Both the isolated mainspring and the moving paw must be visible.
	for at:Vector3 in [Rules.CAT+Vector3(.27,.12,.08),Rules.CAT+Vector3(-1.067,-.176,.089)]:
		var aim:=at-origin
		if (-eye.global_basis.z).dot(aim.normalized())<.77 or not eye.is_position_in_frustum(at):return false
		var q:=PhysicsRayQueryParameters3D.create(origin,at,1)
		if not rig.shoulder:q.exclude=[actor.get_rid()]
		if not eye.get_world_3d().direct_space_state.intersect_ray(q).is_empty():return false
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
	if r.rest>0.:hop=false
	_move(direction if r.rest==0. else Vector2.ZERO,dt)
	var previous_stage:=r.stage
	r.advance(dt,actor.position)
	if r.stage>previous_stage: actor.gait.stamina=1.0
	if r.in_run:
		# Meet the figure if you double back into its trail. A wall between
		# two lanes stops contact, even at point-blank separation.
		var pos:=Vector3(actor.position.x,0.,actor.position.z)
		if pos.distance_to(r.hunter)<.566 and r.approach>.56:
			var up:=Vector3.UP*1.23
			var ray:=PhysicsRayQueryParameters3D.create(pos+up,r.hunter+up,1,[actor.get_rid()])
			if actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():r.caught(pos)
	if r.respawn:
		r.respawn=false
		actor.spawn_at(Rules.advance_point(r.stage),true)
		actor.velocity=Vector3.ZERO
		actor.reset_physics_interpolation()
		down.clear()
		controls.wipe()
		hop=false
		rig.update(.0,actor,eye,yaw,pitch,false)
	hall.sync(r)
	sound.tick(r,actor.position,actor.is_on_floor())
	if r.clockwork>=0. and r.clockwork<=4.22 and not r.seen:r.observe(dt,view_surface())
	if r.finished:
		_release()
		if not test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_info()

func tx(zh:String,en:String)->String:return en if english else zh
func _info()->void:
	var p:=actor.position
	var pad:=controls.source_pad
	var sprint:="LB" if pad else "Shift"
	var title:=""
	var hint:=""
	var h:=""
	var cover:=smoothstep(.0,.43,1.568-r.rest)*smoothstep(.0,.35,r.rest)
	sunken.color.a=.68*cover
	if paused:
		title=tx("闭馆铃   /   暂停","CLOSING BELL   /   PAUSED")
		hint=tx("Esc 继续   R 重来   Q 返回   F1 提示   F2 画质   F3 语言","Esc Resume   R Restart   Q Return   F1 Hints   F2 Quality   F3 Language")
		if pad:hint=tx("B 继续   A 重来   查看键 返回   右摇杆按下 提示   Y 画质   LB 语言","B Resume   A Restart   View Return   RS Hints   Y Quality   LB Language")
	elif r.finished:
		title=tx("地下商场已交班。","Mall handover complete.")
		if r.seen:title=tx("发条还在盘里。它却在招手。","The spring stayed on the tray. It still beckoned.")
		hint=tx("R 重来    Q 返回","R Restart    Q Return") if not pad else tx("A 重来    B 返回","A Restart    B Return")
	elif r.rest>0.:
		title=tx("被赶上了。","Caught.")
		hint=tx("从这一段的红线前重来。","Retrying this aisle only.")
	elif not simple:
		if not r.sample_done:
			h=tx("岭川市地下商场   /   闭馆铃","LINGCHUAN MALL   /   CLOSING BELL")
			hint=tx("试铃。三格熄灭，卷闸落下。","Test bell. Three lights go out, then the shutter drops.")
		elif r.stage>0 and -p.z<Rules.line(3*r.stage)+.797:
			h=tx("卷闸暂时停住了。","Shutter held.")
			hint=tx("跨过双白线。","Step past both white lines.")
		elif r.stage==3:
			if r.clockwork>4.831:hint=tx("过交班口的三道白线。","Cross the three stripes at handover.")
		elif not r.in_run:
			h=tx("越过红线开始。","Cross the red stripes to start.") if r.stage==0 else tx("已过双白线。下一条红线前可歇脚。","Past the twin lines. Rest until the next red stripes.")
			if r.stage==0 or -p.z>Rules.line(3*r.stage)+3.35:
				hint=tx("长按 %s 冲刺。避开落闸，跑过双白线。","Hold %s to sprint. Avoid the shutters. Pass the twin lines.")%sprint
		elif r.seconds<1.587 and not (down.has(KEY_SHIFT) or controls.brace):
			h=tx("长按 %s 冲刺","Hold %s to sprint")%sprint
	if message_time>0. and not r.finished:h=tx("画质  /  低","QUALITY  /  LOW") if quality.low else tx("画质  /  标准","QUALITY  /  STANDARD")
	head.text=title
	sub.text=hint
	chip.text=h
	live_keys.preview(head,sub,chip,paused or r.finished,english,controls.source_pad,false)
	dot.visible=not paused and not r.finished and not simple and r.rest<=0.
