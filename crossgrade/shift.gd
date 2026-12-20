extends Node3D
## Single-player development preview. No save, campaign or network writes.
const R:=preload("res://crossgrade/arc.gd")
const DESTINATION:="res://office.tscn"
var state:=R.new()
var hall:=preload("res://crossgrade/site.gd").new()
var quality:=preload("res://crossgrade/policy.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var rig:=preload("res://crossgrade/stance.gd").new()
var sound:=preload("res://crossgrade/echo.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var jump:=false
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var progress:=Label.new()
var reticle:=Label.new()
var keys:Dictionary={}
var pad_latched:Dictionary={}
var comfort:=true
var switch_view:=false
var curtain:=ColorRect.new()
var guide:=preload("res://crossgrade/guide.gd").new()
var free_time:=.0
var max_slot_error:=.0
var max_rail_error:=.0
var max_up_error:=.0
var lost_ground:=0
var paused:=false
var closed:=false
var english:=false
var no_hud:=false
var testing:=false
var yaw:=.0
var pitch:=.031
var owns:=false
var prior_quit:=true
var prior_mouse:=Input.MOUSE_MODE_VISIBLE
var spare:=""
var total_xz:=.0
var invalid:=0
var pending:=0
var focus:=-1
var soft:=false
var last_hit:=-5.
var last_word:=""

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	testing=args.has("--cross-test")
	comfort=not args.has("--cross-roll")
	english=args.has("--cross-en")
	soft=args.has("--cross-soft")
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#1d211e")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#bbc5b9")
	air.ambient_light_energy=.159
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#476269")
		air.fog_light_energy=.124
		air.fog_density=.0179
		air.fog_height=.0
		air.fog_sky_affect=.06
	var env:=WorldEnvironment.new()
	env.environment=air
	add_child(env)
	actor.name="UnderpassWorker"
	actor.collision_layer=4
	actor.collision_mask=11
	actor.platform_floor_layers=0
	actor.add_child(eye)
	add_child(actor)
	actor.spawn_at(R.START)
	eye.position=Vector3.UP*1.568
	eye.fov=74.
	eye.near=.054
	eye.far=65.
	eye.rotation.x=pitch
	eye.current=true
	add_child(sound)
	add_child(rig)
	rig.build(eye,sound)
	hall.build(self,rig.grain)
	hall.set_language(english)
	hall.soften(soft)
	hall.tick(state)
	sound.tick(state,actor.position,.0)
	add_child(quality)
	quality.open(get_viewport(),args.has("--cross-low"))
	prior_quit=get_tree().auto_accept_quit
	prior_mouse=Input.mouse_mode
	owns=true
	get_tree().auto_accept_quit=false
	overlay()
	info()
	Input.joy_connection_changed.connect(disconnect_pad)
	if not testing and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		get_window().focus_exited.connect(focus_lost)

func overlay()->void:
	var sky:=CanvasLayer.new()
	add_child(sky)
	sky.add_child(curtain)
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color=Color(.017,.025,.028,.0)
	curtain.hide()
	sky.add_child(guide)
	for t:Label in [head,sub,progress,reticle]:
		sky.add_child(t)
		t.mouse_filter=Control.MOUSE_FILTER_IGNORE
		t.add_theme_color_override("font_color",Color("#ece1c6") if t!=sub else Color("#ecf0eb"))
		t.add_theme_color_override("font_outline_color",Color("#131b20"))
		t.add_theme_constant_override("outline_size",7)
		t.add_theme_font_size_override("font_size",32 if t==head else 25)
		t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	head.offset_top=-137
	head.offset_bottom=-85
	sub.offset_top=-91
	sub.offset_bottom=-36
	progress.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	progress.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	progress.offset_left=58
	progress.offset_right=796
	progress.offset_top=41
	progress.offset_bottom=83
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.text="·"

func set_pause(value:bool)->void:
	if state.finished:return
	paused=value
	jump=false
	actor.cancel_intent()
	keys.clear()
	pad_latched.clear()
	controls.wipe()
	pending=0
	switch_view=false
	sound.paused(value)
	rig.boot_sound.stream_paused=value
	if not testing and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	veil()
	info()

func focus_lost()->void:
	if not paused and not state.finished:set_pause(true)

func disconnect_pad(device:int,present:bool)->void:
	if not present and device==controls.index:
		controls.index=-1
		pad_latched.clear()
		controls.wipe()
		if controls.source_pad:focus_lost()

func stop_voice(release:=false)->void:
	sound.stop(release)
	rig.boot_sound.stream_paused=false
	rig.boot_sound.stop()
	if release:rig.boot_sound.stream=null

func restore()->void:
	if not owns:return
	owns=false
	if is_instance_valid(quality):quality.restore()
	Input.mouse_mode=prior_mouse
	get_tree().auto_accept_quit=prior_quit
	stop_voice(true)

func _exit_tree()->void:restore()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and owns and not closed:
		handoff(-1)

func handoff(where:int)->void:
	if closed:return
	closed=true
	var scene:=get_tree()
	restore()
	if testing:print("CROSS_HANDOFF route=",where," scale=",get_viewport().scaling_3d_scale," msaa2=",get_viewport().msaa_2d," screen=",get_viewport().screen_space_aa," auto=",scene.auto_accept_quit)
	var since:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-since<151:
		await scene.process_frame
	if where<0:scene.quit()
	elif where==0:scene.reload_current_scene()
	elif scene.change_scene_to_file(DESTINATION)!=OK:
		push_error("Underpass could not enter existing office path.")
		scene.quit(4)

func look(direction:Vector2)->void:
	yaw=wrapf(yaw-direction.x,-PI,PI)
	pitch=clampf(pitch-direction.y,-1.371,1.371)
	eye.rotation=Vector3(pitch,yaw,.0)

func _input(event:InputEvent)->void:
	if closed:return
	if event is InputEventMouseMotion:
		if not paused and not state.finished and not state.active():
			var delta:Vector2=event.screen_relative if not event.screen_relative.is_zero_approx() else get_viewport().get_final_transform().basis_xform(event.relative)
			if delta.length_squared()>2.:controls.source_pad=false
			look(delta*.00231)
		return
	if event is InputEventJoypadMotion:
		if not paused and not state.finished and not state.active():controls.axis(event.device,event.axis,event.axis_value)
		return
	var key:=KEY_NONE
	if event is InputEventKey:
		if event.echo:return
		key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if not event.pressed:
			keys.erase(key)
			return
		controls.source_pad=false
		if keys.has(key):return
		if not paused and not state.finished:keys[key]=true
	elif event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		if not event.pressed:
			pad_latched.erase(event.button_index)
			return
		if pad_latched.has(event.button_index):return
		pad_latched[event.button_index]=true
		match event.button_index:
			JOY_BUTTON_START:key=KEY_ESCAPE
			JOY_BUTTON_B:key=KEY_Q if state.finished else KEY_ESCAPE
			JOY_BUTTON_BACK:
				if paused or state.finished:key=KEY_Q
			JOY_BUTTON_X:key=KEY_E
			JOY_BUTTON_LEFT_STICK:key=KEY_F4
			JOY_BUTTON_A:key=KEY_R if paused or state.finished else KEY_SPACE
			JOY_BUTTON_Y:key=KEY_F2 if paused else KEY_F
			JOY_BUTTON_LEFT_SHOULDER:
				if paused:key=KEY_F3
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_F5 if paused else KEY_B
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
	else:return
	match key:
		KEY_ESCAPE:set_pause(not paused)
		KEY_Q,KEY_R:
			if paused or state.finished:handoff(1 if key==KEY_Q else 0)
		KEY_SPACE:
			if not paused and not state.finished and not state.active():jump=true
		KEY_E:
			if not paused and not state.finished:pending=1
		KEY_F4:
			if paused:
				soft=not soft
				hall.soften(soft)
				spare=tx("柔光","REDUCED GLARE") if soft else tx("正常亮度","STANDARD LIGHT")
				info()
		KEY_F1:
			no_hud=not no_hud
			info()
		KEY_F2:
			if paused:
				quality.select(not quality.low)
				spare=tx("画质　低","QUALITY  LOW") if quality.low else tx("画质　标准","QUALITY  STANDARD")
				info()
		KEY_F3:
			if paused:
				english=not english
				hall.set_language(english)
				spare=tx("中文","ENGLISH")
				info()
		KEY_F5:
			if paused and not state.active():
				comfort=not comfort
				spare=tx("已开淡转","FADE ON") if comfort else tx("已开连续转面","ROLL ON")
				info()
		KEY_H:
			if not (paused or state.finished):
				no_hud=false
				live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not state.finished and not state.active():switch_view=not switch_view
		KEY_F:
			if not paused and not state.finished and not state.active():rig.visible_torch=not rig.visible_torch

func sight(p:Vector3)->bool:
	var y:=p-eye.global_position
	if (-eye.global_basis.z).dot(y.normalized())<.742:return false
	var box:=get_viewport().get_visible_rect()
	if not eye.is_position_in_frustum(p) or not box.grow(-box.size.y*.064).has_point(eye.unproject_position(p)):return false
	var ray:=PhysicsRayQueryParameters3D.create(eye.global_position,p,1,[actor.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func near_shutter()->bool:
	if state.face!=1 or state.active() or state.exit_age>=.0 or not actor.is_on_floor():return false
	var q:=R.local_on(1,actor.position)
	if absf(q.x-R.LATCH.x)>1.369 or q.z-R.SHUTTER_Z<.331 or q.z-R.SHUTTER_Z>2.487:return false
	if absf(q.y-R.RISE)>.022:return false
	var pos:=R.place(1,R.LATCH.x,R.RISE+R.LATCH.y,-R.LATCH.z)
	var head0:=actor.position+actor.up_direction*(1.537-actor.crouch_drop())
	var forward:Vector3=(-eye.global_basis.z).slide(actor.up_direction).normalized()
	if forward.dot(Vector3.FORWARD)<.439:return false
	if q.z-R.SHUTTER_Z>.894 and (-eye.global_basis.z).dot((pos-head0).normalized())<.38:return false
	var ray:=PhysicsRayQueryParameters3D.create(head0,pos,1,[actor.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func observe()->bool:
	if rig.shoulder or state.active() or not actor.is_on_floor():return false
	var q:=R.local_on(state.face,actor.position)
	if absf(q.z)>1.798 or absf(q.x)>2.491:return false
	for part:Vector3 in [R.HINGE+Vector3.BACK*.05,R.pin(state.pendulum),R.HINGE+Vector3.DOWN*.741,R.HINGE+Vector3.LEFT*.741]:
		if not sight(part):return false
	return true

func clear_walk()->void:
	jump=false
	actor.cancel_intent()
	pad_latched.erase(JOY_BUTTON_LEFT_STICK)
	actor.velocity=Vector3.ZERO
	actor.gait.air=not actor.is_on_floor()
	actor.peak=actor.position.dot(actor.up_direction)
	for k in [KEY_W,KEY_A,KEY_S,KEY_D]:keys.erase(k)
	controls.wipe()

func reminder(z:String,e:String)->void:
	last_hit=state.age
	last_word=tx(z,e)

func interact()->void:
	if pending==0:return
	pending=0
	if near_shutter():
		state.release_exit()
		return
	if state.touch(actor.position,actor.is_on_floor()):
		clear_walk()
		spare=""
		return
	if state.active() or state.exit_age>=.0:return
	if state.face==1 and actor.position.z< -17.:reminder("靠近卷门，面向把手再提。","Face the handle and move closer.")
	else:reminder("踩到止步条前的鞋印上。","Stand on the boot marks by the raised strip.")

func veil()->void:
	var alpha:=.0
	if comfort and state.active():alpha=smoothstep(.0,.936,state.latch)
	curtain.visible=alpha>.001
	curtain.color=Color(.018,.027,.031,alpha)
	guide.update_path(state.s,alpha,curtain.visible and not paused)

func walk(dt:float)->void:
	var previous:=actor.position
	if state.active():
		# The rail prescribes a moving tangent, never the body's position.
		# Contact, separation, supports and inward motion remain GodotPhysics.
		actor.floor_snap_length=.21
		actor.basis=R.pose(state.s)
		actor.up_direction=actor.basis.y
		var ideal:=R.foot(state.s,state.pinned_z)
		var tangent:=actor.basis.x
		var velocity:=clampf((ideal-actor.position).dot(tangent)/dt,-1.521,1.521)
		var lateral:=clampf((state.pinned_z-actor.position.z)/dt,-.041,.041)
		actor.velocity=tangent*velocity+Vector3.BACK*lateral-actor.up_direction*(R.GRAVITY*dt)
		actor.move_and_slide()
		max_slot_error=maxf(max_slot_error,absf(actor.position.z-state.pinned_z))
		max_rail_error=maxf(max_rail_error,actor.position.distance_to(ideal))
	else:
		var stick:=controls.look_vector()
		if not stick.is_zero_approx():look(stick*Vector2(2.311,1.816)*dt)
		var f:=Vector2(float(keys.has(KEY_D))-float(keys.has(KEY_A)),float(keys.has(KEY_S))-float(keys.has(KEY_W)))
		if f.is_zero_approx():f=controls.move_vector()
		actor.floor_snap_length=.055
		var low:=keys.has(KEY_CTRL) or keys.has(KEY_C) or controls.brace
		var sprint:=keys.has(KEY_SHIFT) or pad_latched.has(JOY_BUTTON_LEFT_STICK)
		actor.drive(dt,f,yaw,pitch,rig.visible_torch,sprint,low,jump)
		jump=false
		free_time+=dt
	var displacement:=actor.position-previous
	var moved:=displacement.length()
	total_xz+=moved
	rig.align(dt,actor,eye,yaw,pitch,moved>.00081,displacement,actor.gait.crouch)
	sound.tick(state,actor.position,moved if not rig.shoulder else .0)
	if state.age>.087 and not actor.is_on_floor():lost_ground+=1
	if actor.is_on_floor():
		max_up_error=maxf(max_up_error,actor.up_direction.angle_to(actor.get_floor_normal()))
	if not state.active():
		var q:=R.local_on(state.face,actor.position)
		var cross:=q.x*(-1. if state.face==0 else 1.)
		var height:=R.terrain(state.face,-q.z)
		if not q.is_finite() or absf(q.y-height)>.038 or cross<.184 or cross>R.WIDTH or absf(q.z)>24.:invalid+=1

func _physics_process(dt:float)->void:
	if paused or closed or state.finished:return
	var prior:=state.active()
	if switch_view:
		switch_view=false
		rig.shoulder=not rig.shoulder
	interact()
	state.advance(dt)
	if prior and not state.active():clear_walk()
	hall.tick(state)
	veil()
	walk(dt)
	state.confirm(actor.position,actor.is_on_floor())
	focus=2 if near_shutter() else (1 if R.in_slot(state.face,actor.position) and actor.is_on_floor() else -1)
	if not state.witnessed and not state.missed:state.observe(dt,observe())
	if state.finished:
		stop_voice()
		if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	info()

func tx(z:String,e:String)->String:return e if english else z

func info()->void:
	var pad:=controls.source_pad
	hall.set_pad(pad)
	var action:="X   " if pad else "E   "
	var a:=""
	var b:=""
	var c:=""
	if paused:
		a=tx("另一面楼梯    /    暂停","THE OTHER STAIR   /   PAUSED")
		b=tx("Esc 继续　R 重来　Q 返回　F2 画质　F3 语言　F4 柔光","Esc Resume   R Restart   Q Return   F2 Quality   F3 Language   F4 Soft light")
		if pad:b=tx("菜单 继续　A 重来　查看 返回　Y 画质　LB 语言　按左摇杆 柔光","Menu Resume   A Restart   View Return   Y Quality   LB Language   LS Soft light")
		c=spare+"   "
		if state.active():c+=tx("换面中，站稳后可切换淡转","Finish crossing before changing view mode")
		else:c+=("RB   " if pad else "F5   ")+(tx("淡转：开","Fade: on") if comfort else tx("淡转：关","Fade: off"))
	elif state.finished:
		a=tx("乙梯已通。东渡交班。","Stair B is open. Dongdu signed out.")
		if state.witnessed:a=tx("甲梯看它朝下。到了乙梯，锤头朝上了。","It hung down on A. On B it rose above the pivot.")
		b=tx("R 重来　 Q 返回","R Restart    Q Return") if not pad else tx("A 重来　 B 返回","A Restart    B Return")
	elif state.active() and (not no_hud or comfort):
		if state.phase==R.Phase.SECURE:
			a=tx("已到甲梯","On A") if state.face==0 else tx("已到乙梯","On B")
		else:
			a=tx("甲梯    →    乙梯","A    →    B") if state.direction>0. else tx("乙梯    →    甲梯","B    →    A")
			b=action+tx("中途折返","Reverse the crossing")
	elif not no_hud:
		var q:=R.local_on(state.face,actor.position)
		c=tx("东渡地道    /    甲梯","DONGDU    /    STAIR A") if state.face==0 else tx("东渡地道    /    乙梯","DONGDU    /    STAIR B")
		if state.face==0:
			if focus==1:
				a=action+tx("沿钢带换到乙梯","Use the steel band to reach B")
				b=tx("再按一次可折返。","Press again to turn back.")
			elif q.z>6.:b=tx("夜班试走。上甲梯，从乙梯出站。","Night inspection. Climb A and leave by B.")
			elif q.z< -1.375:b=tx("退到鞋印上，钢带就在右手边。","Return to the boot marks beside the steel band.")
			else:b=tx("在平台右侧找鞋印，钢带一直弯到墙上。","Find the boot marks on the right. The steel band bends onto the wall.")
		elif state.exit_age>=.0:
			b=tx("卷门升起后，走出去。","Walk out once the shutter is raised.")
		elif focus==2:b=action+tx("提起卷门","Lift the shutter")
		elif q.z< -17.:b=tx("靠近卷门，面向把手。","Face the shutter handle and step closer.")
		elif q.z< -3.76:b=tx("沿乙梯上行。","Climb stair B.")
		elif focus==1:
			a=tx("向右两步，沿乙梯上行。","Step right and climb B.")
			b=action+tx("原路换回甲梯","Cross back to A")
		else:b=tx("乙梯在卷门那头，绕过铅垂架。","Go around the plumb frame. B leads to the shutter.")
		if state.age-last_hit<1.28:b=last_word
	head.text=a
	sub.text=b
	progress.text=c
	live_keys.visible=not no_hud
	live_keys.preview(head,sub,progress,paused or state.finished,english,controls.source_pad,false)
	reticle.visible=not paused and not state.finished and not no_hud and not state.active()
