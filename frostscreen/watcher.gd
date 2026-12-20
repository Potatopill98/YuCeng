extends Node3D
## Independent level scene; deliberately does not register a chapter or use game save data.
const R=preload("res://frostscreen/rules.gd")
const DESTINATION:="res://office.tscn"
var q:=R.new()
var hall:=preload("res://frostscreen/hall.gd").new()
var sound:=preload("res://frostscreen/sound.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var capsule:=actor.capsule.shape as CapsuleShape3D
var air:=Environment.new()
var light:=SpotLight3D.new()
var rig:=preload("res://player/uniform.gd").new()
var cover:=ColorRect.new()
var title:Label
var line:Label
var timer_label:Label
var mark:Label
var shell:PanelContainer
var lower:PanelContainer
var keyboard:Dictionary={}
var pad_buttons:Dictionary={}
var axes:=PackedFloat32Array()
var active_device:=-1
var from_pad:=false
var jump:=false
var action:=false
var crouch:=false
var opts_english:=false
var low:=false
var comfort:=false
var show_hints:=true
var paused:=false
var closed:=false
var equip:=.0
var eye_pitch:=.0
var yaw:=.0
var hint_age:=.0
var clear_los:=false
var target:=-1
var recoveries:=0
var root_scale:=1.
var root_msaa_2d:=Viewport.MSAA_DISABLED
var last_mouse:=Input.MOUSE_MODE_VISIBLE
var prior_quit:=true
var physics_frames:=0
var run_test:=false
var last_eye:=Vector3.ZERO
var ownership:=false
var proximity_pot:=false
var ui_nonoverlap:=true
var render_changed:=false

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	run_test=args.has("--fs-test")
	opts_english=args.has("--fs-en")
	low=args.has("--fs-low")
	comfort=args.has("--fs-gentle")
	axes.resize(JOY_AXIS_MAX)
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#121e28")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#d6d4c5")
	air.ambient_light_energy=.43
	air.tonemap_mode=Environment.TONE_MAPPER_FILMIC if RenderingServer.get_current_rendering_method()!="gl_compatibility" else Environment.TONE_MAPPER_LINEAR
	var scope:=WorldEnvironment.new()
	scope.environment=air
	add_child(scope)
	actor.name="NightTechnician"
	actor.collision_mask=1
	actor.collision_layer=1
	actor.platform_floor_layers=0
	actor.add_child(eye)
	add_child(actor)
	actor.spawn_at(R.START)
	eye.position.y=1.564
	eye.fov=69.6
	eye.near=.048
	eye.far=61.5
	eye.current=true
	light.position=Vector3(.26,-.18,-.20)
	light.light_color=Color("#f0debf")
	light.light_energy=.74
	light.spot_attenuation=1.22
	light.spot_range=14.7
	light.spot_angle=26.5
	light.spot_angle_attenuation=1.28
	light.shadow_enabled=false
	light.visible=false
	add_child(rig)
	var clicks:=preload("res://audio/boot_clicks.gd").new()
	add_child(clicks)
	rig.build(eye,clicks,light)
	if not hall.make_room(self,eye):
		push_error("Frost Screen: fixed.scn not available")
		set_physics_process(false)
		return
	hall.language(opts_english)
	hall.reduced=low or comfort
	hall.sync(q,.0,.0,false)
	add_child(sound)
	overlay()
	draw_text()
	var view:=get_viewport()
	root_scale=view.scaling_3d_scale
	root_msaa_2d=view.msaa_2d
	last_mouse=Input.mouse_mode
	prior_quit=get_tree().auto_accept_quit
	get_tree().auto_accept_quit=false
	ownership=true
	quality()
	if not run_test and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		get_window().focus_exited.connect(focus_lost)
	Input.joy_connection_changed.connect(disconnected)

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and ownership and not closed:
		release()
		call_deferred("handoff",-1)

func _exit_tree()->void:
	if ownership:release()

func release()->void:
	if not ownership:return
	if render_changed:
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			apply_render_policy(root_scale,true)
		else:
			get_viewport().scaling_3d_scale=root_scale
		render_changed=false
	Input.mouse_mode=last_mouse
	get_tree().auto_accept_quit=prior_quit
	ownership=false
	sound.stop_audio()

func focus_lost()->void:
	if not paused and not q.finished and not closed:pause(true)

func disconnected(device:int,active:bool)->void:
	if not active and device==active_device:
		pad_buttons.clear()
		axes.fill(.0)
		active_device=-1
		from_pad=false

func apply_render_policy(scale:float,restoring:bool)->void:
	var view:=get_viewport()
	# The original project enables canvas MSAA + FXAA. With Forward+ and a
	# subnative viewport, the canvas resolve cannot target a colorless pass.
	# Keep inherited AA when native, turn it off before lowering scale, and
	# restore scale before re-enabling the original canvas MSAA.
	var scaled:=scale<.9999
	var aa:=Viewport.MSAA_DISABLED if scaled and not restoring else root_msaa_2d
	if scaled and view.msaa_2d!=Viewport.MSAA_DISABLED:
		view.msaa_2d=Viewport.MSAA_DISABLED
	if not is_equal_approx(view.scaling_3d_scale,scale):
		view.scaling_3d_scale=scale
	if view.msaa_2d!=aa:
		view.msaa_2d=aa

func quality()->void:
	hall.reduced=low or comfort
	var renderer:=RenderingServer.get_current_rendering_method()
	if renderer!="gl_compatibility":
		var scale:=clampf(root_scale*(.78 if low else 1.),.25,2.)
		if renderer=="forward_plus":
			apply_render_policy(scale,false)
		else:
			get_viewport().scaling_3d_scale=scale
		render_changed=true
func pause(on:bool)->void:
	if q.finished or closed:return
	paused=on
	actor.cancel_intent()
	keyboard.clear()
	pad_buttons.clear()
	axes.fill(.0)
	jump=false
	action=false
	if DisplayServer.get_name()!="headless" and not run_test:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	sound.hold(on)
	draw_text()

func handoff(where:int)->void:
	if closed:return
	closed=true
	var scene:=get_tree()
	release()
	if run_test:
		print("FS_RELEASE where=",where," scale=",get_viewport().scaling_3d_scale," msaa_2d=",get_viewport().msaa_2d," ssaa=",get_viewport().screen_space_aa," mouse=",Input.mouse_mode," close=",scene.auto_accept_quit)
	# Let queued PCM playback stop before releasing our mixers and camera.
	var start:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<105:await scene.process_frame
	match where:
		-1:scene.quit()
		0:scene.reload_current_scene()
		_:
			var error:=scene.change_scene_to_file(DESTINATION)
			if error!=OK:
				push_error("Frost Screen could not return to office: "+str(error))
				scene.quit(3)

func lang(zh:String,en:String)->String:return en if opts_english else zh

func command(code:int)->void:
	match code:
		KEY_ESCAPE:
			if q.finished:call_deferred("handoff",1)
			else:pause(not paused)
		KEY_Q:
			if paused or q.finished:call_deferred("handoff",1)
		KEY_R:
			if paused or q.finished:call_deferred("handoff",0)
		KEY_H,KEY_F1:
			if not paused and not q.finished:
				live_keys.toggle_guide()
				show_hints=live_keys.guide_on
		KEY_B,KEY_V:
			if not paused and not q.finished:rig.shoulder=not rig.shoulder
		KEY_F2:
			low=not low
			quality()
			hint_age=1.9
		KEY_F3:
			opts_english=not opts_english
			hall.language(opts_english)
		KEY_F4:
			comfort=not comfort
			quality()
			hint_age=1.9
		KEY_F:
			if not paused and not q.finished:light.visible=not light.visible
		KEY_E:
			if not paused and not q.finished:action=true
		KEY_SPACE:
			if not paused and not q.finished:jump=true

func _input(e:InputEvent)->void:
	if closed:return
	if e is InputEventKey:
		var code:int=e.physical_keycode if e.physical_keycode!=0 else e.keycode
		if not e.pressed:
			keyboard.erase(code)
			return
		if e.echo or keyboard.has(code):return
		from_pad=false
		keyboard[code]=true
		command(code)
	elif e is InputEventMouseMotion:
		if not paused and not q.finished and not q.lock():
			var delta:Vector2=e.screen_relative if e.screen_relative.length_squared()>.01 else e.relative
			yaw-=delta.x*.0025
			eye_pitch=clampf(eye_pitch-delta.y*.0025,-1.35,1.35)
	elif e is InputEventJoypadMotion:
		if active_device<0 or e.device==active_device:
			active_device=e.device
			if absf(e.axis_value)>.18:from_pad=true
			axes[e.axis]=e.axis_value
	elif e is InputEventJoypadButton:
		if active_device>=0 and e.device!=active_device:return
		active_device=e.device
		if not e.pressed:
			pad_buttons.erase(e.button_index);return
		if pad_buttons.has(e.button_index):return
		from_pad=true
		pad_buttons[e.button_index]=true
		match e.button_index:
			JOY_BUTTON_START,JOY_BUTTON_B:command(KEY_ESCAPE)
			JOY_BUTTON_BACK:command(KEY_Q)
			JOY_BUTTON_RIGHT_STICK:command(KEY_F1)
			JOY_BUTTON_X:command(KEY_E)
			JOY_BUTTON_A:command(KEY_R if paused or q.finished else KEY_SPACE)
			JOY_BUTTON_Y:command(KEY_F2 if paused else KEY_F)
			JOY_BUTTON_RIGHT_SHOULDER:command(KEY_F3 if paused else 0)
			JOY_BUTTON_DPAD_UP:command(KEY_F4 if paused else 0)

func isdown(a:int,b:=0)->bool:
	return keyboard.has(a) or (b!=0 and keyboard.has(b))

func stick(a:int,b:int)->Vector2:
	var v:=Vector2(axes[a],axes[b])
	var n:=v.length()
	if n<.165:return Vector2.ZERO
	return v*(minf(1.,(n-.165)/.835)/n)

func occluded(from:Vector3,to:Vector3)->bool:
	var filter:=PhysicsRayQueryParameters3D.create(from,to,2)
	filter.exclude=[actor.get_rid()]
	filter.hit_from_inside=true
	return not get_world_3d().direct_space_state.intersect_ray(filter).is_empty()

func test_visibility(pos:Vector3,h:float)->bool:
	var i:=R.port(pos)
	if i<0:return false
	var p:Vector3=R.LOOKER[i]
	return not (occluded(p,pos+Vector3.UP*(h-.18)) and occluded(p,pos+Vector3.UP*h*.60))

func can_see(point:Vector3,gap:float,min_dot:float)->bool:
	var look:Vector3=point-eye.global_position
	return look.length()<gap and look.normalized().dot(-eye.global_transform.basis.z)>min_dot

func interactable()->int:
	for i in R.HANDLE.size():
		if R.near_handle(eye.global_position,i) and can_see(R.HANDLE[i],R.REACH,.773):
			return i
	return -1

func _physics_process(dt:float)->void:
	physics_frames+=1
	if paused or closed or q.finished or hall.gate==null:return
	hint_age=maxf(0.,hint_age-dt)
	var lock:=q.lock()
	var delta:=stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	if not lock:
		yaw-=delta.x*dt*2.15
		eye_pitch=clampf(eye_pitch-delta.y*dt*1.73,-1.35,1.35)
	eye.position=Vector3.ZERO
	eye.rotation=Vector3(eye_pitch,yaw,0.)
	crouch=not lock and (isdown(KEY_CTRL) or isdown(KEY_C) or pad_buttons.has(JOY_BUTTON_LEFT_SHOULDER))
	var v:=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	var keys:=Vector2(float(isdown(KEY_D,KEY_RIGHT))-float(isdown(KEY_A,KEY_LEFT)),float(isdown(KEY_S,KEY_DOWN))-float(isdown(KEY_W,KEY_UP)))
	if keys.length_squared()>.0:v=keys.limit_length()
	if lock:v=Vector2.ZERO
	if lock:actor.cancel_intent()
	var sprint:=not lock and (isdown(KEY_SHIFT) or pad_buttons.has(JOY_BUTTON_LEFT_STICK))
	actor.drive(dt,v,yaw,eye_pitch,light.visible,sprint,crouch,jump and not lock)
	jump=false
	crouch=actor.gait.crouch>0.
	eye.position.y=capsule.height-.196
	target=interactable() if not lock else -1
	if action and target>=0 and q.toggle(eye.global_position,target):equip=1.
	action=false
	equip=maxf(.0,equip-dt*1.86)
	proximity_pot=actor.position.z>R.POT.z+.40 and absf(actor.position.x-R.POT.x)<1.65 and can_see(R.POT+Vector3(-.172,-.076,.017),3.18,.899)
	clear_los=test_visibility(actor.position,capsule.height)
	q.step(dt,actor.position,clear_los,proximity_pot)
	if q.return_at>=0:
		var doorstep:Vector3=R.REST[q.return_at]
		actor.spawn_at(doorstep)
		crouch=false
		eye.position.y=capsule.height-.196
		yaw=.0
		eye_pitch=.0
		q.return_at=-1
		recoveries+=1
	rig.visible_torch=light.visible
	rig.update(dt,actor,eye,yaw,eye_pitch,actor.moving,actor.gait.crouch,actor.gait.fast,false)
	sound.consume(q.events)
	hall.sync(q,smoothstep(.0,.85,equip),Vector2(actor.velocity.x,actor.velocity.z).length(),crouch)
	draw_text()
	if q.finished:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func label(n:int,c:Color)->Label:
	var t:=Label.new()
	t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size",n)
	t.add_theme_color_override("font_color",c)
	return t

func panel(col:Color)->PanelContainer:
	var p:=PanelContainer.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var s:=StyleBoxFlat.new()
	s.bg_color=col
	s.content_margin_left=14.
	s.content_margin_right=14.
	s.content_margin_top=7.
	s.content_margin_bottom=7.
	s.set_corner_radius_all(5)
	p.add_theme_stylebox_override("panel",s)
	return p

func overlay()->void:
	var hud:=CanvasLayer.new()
	hud.layer=8
	add_child(hud)
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.color=Color(.014,.027,.031,.0)
	shell=panel(Color("#142020dd"))
	hud.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	shell.offset_left=-288.
	shell.offset_right=288.
	shell.offset_top=42.
	shell.offset_bottom=89.
	title=label(18,Color("#ebddbd"))
	shell.add_child(title)
	lower=panel(Color("#131d20d9"))
	hud.add_child(lower)
	lower.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lower.offset_left=-274.
	lower.offset_right=274.
	lower.offset_top=-108.
	lower.offset_bottom=-52.
	line=label(18,Color("#e6decc"))
	lower.add_child(line)
	mark=label(15,Color("#ebdebdc0"))
	hud.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mark.offset_left=-14.
	mark.offset_top=-12.
	mark.offset_right=14.
	mark.offset_bottom=12.
	mark.text="·"
	timer_label=label(17,Color("#d4cfaa"))
	hud.add_child(timer_label)
	timer_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	timer_label.offset_left=-264.
	timer_label.offset_right=264.
	timer_label.offset_top=-45.
	timer_label.offset_bottom=-16.

func draw_text()->void:
	var header:=""
	var body:=""
	var extra:=""
	var alpha:=q.shade()
	if paused:
		header=lang("花房关窗   /   暂停","FROST SCREEN   /   PAUSED")
		body=lang("B 继续   查看键 返回   A 重来     Y 画质   RB 语言   ↑ 柔和","B Resume   View Return   A Restart     Y Quality   RB Language   ↑ Gentle") if from_pad else lang("Esc 继续   Q 返回   R 重来     F2 画质   F3 语言   F4 柔和","Esc Resume   Q Return   R Restart     F2 Quality   F3 Language   F4 Gentle")
		alpha=.43
	elif q.finished:
		header=lang("南门已交班。","Signed out at the south door.")
		body=lang("查看键 返回   A 重来","View Return   A Restart") if from_pad else lang("Q 返回   R 重来","Q Return   R Restart")
		if q.observed:extra=lang("封着的柜里，花盆上的湿线退了一截。","The stain receded on the pot in the sealed cabinet.")
	elif q.level==R.FADE:
		header=lang("挡帘外的目光没移开。","The gaze across the glass held.")
	elif q.level==R.SHELTER:
		header=lang("已退到内侧壁龛。","Back in the inside recess.")
	elif q.level==R.SEEN:
		body=lang("霜窗贴过来了。退到实挡物后。","Close to the glass. Get behind something solid.")
	elif show_hints and target>=0 and absf(q.shut[target]-q.target[target])<.01:
		var key:="X" if from_pad else "E"
		body=key+lang(" 拉开挡帘","  Park the screen") if q.target[target]>.5 else key+lang(" 拉上挡帘","  Draw the screen")
	elif show_hints and q.time<4.75 and actor.position.z>13.:
		body=lang("夜班走内侧。","Night shift, keep inside.")
	if hint_age>.0:extra=lang("低画质","LOW QUALITY") if low else lang("标准画质","STANDARD QUALITY")
	if hint_age>.0 and comfort:extra+=lang("  /  柔和","  /  GENTLE")
	cover.color.a=alpha
	title.text=header
	line.text=body
	timer_label.text=extra
	shell.visible=not header.is_empty()
	lower.visible=not body.is_empty()
	timer_label.visible=not extra.is_empty()
	mark.visible=not paused and not q.finished and q.level<R.FADE and (target>=0 or show_hints)

	live_keys.preview(title,line,timer_label,paused or q.finished,opts_english,from_pad)
	if not paused and not q.finished:
		shell.hide()
		lower.hide()
