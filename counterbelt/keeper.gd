extends Node3D
## Single-player development preview. No save, campaign or network writes.
const R:=preload("res://counterbelt/rules.gd")
const DESTINATION:="res://office.tscn"
var state:=R.new()
var hall:=preload("res://counterbelt/hall.gd").new()
var quality:=preload("res://counterbelt/policy.gd").new()
var controls:=preload("res://airwell/controls.gd").new()
var rig:=preload("res://player/uniform.gd").new()
var sound:=preload("res://counterbelt/roomtone.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var eye:=Camera3D.new()
var head:=Label.new()
var sub:=Label.new()
var progress:=Label.new()
var reticle:=Label.new()
var button_state:Dictionary={}
var keys:Dictionary={}
var pad_latched:Dictionary={}
var tap_use:=false
var hop:=false
var paused:=false
var closed:=false
var english:=false
var no_hud:=false
var testing:=false
var yaw:=.0
var pitch:=-.123
var owns:=false
var prior_quit:=true
var prior_mouse:=Input.MOUSE_MODE_VISIBLE
var air_carry:=.0
var body_lane:=-1
var box_lane:=-1
var changes:=0
var attaches:=0
var closest:=99.
var screen_age:=.0
var spare:=""
var total_xz:=.0
var invalid:=0
var span_peak:=.0

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	testing=args.has("--cb-test")
	english=args.has("--cb-en")
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#15232d")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#a5bbc7")
	air.ambient_light_energy=.191
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#51727f")
		air.fog_light_energy=.124
		air.fog_density=.021
		air.fog_height=.0
		air.fog_sky_affect=.06
	var env:=WorldEnvironment.new()
	env.environment=air
	add_child(env)
	actor.name="DockWorker"
	actor.collision_layer=4
	actor.collision_mask=11
	actor.floor_snap_length=.203
	actor.platform_floor_layers=0
	actor.floor_constant_speed=true
	actor.add_child(eye)
	add_child(actor)
	actor.spawn_at(R.START,true)
	eye.position=Vector3.UP*1.568
	eye.fov=74.
	eye.near=.054
	eye.far=57.
	eye.rotation.x=pitch
	eye.current=true
	add_child(sound)
	add_child(rig)
	rig.build(eye,sound)
	hall.build(self,rig.grain)
	hall.set_language(english)
	hall.tick(state)
	add_child(quality)
	quality.open(get_viewport(),args.has("--cb-low"))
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
	keys.clear()
	pad_latched.clear()
	controls.wipe()
	tap_use=false
	hop=false
	sound.paused(value)
	rig.boot_sound.stream_paused=value
	if not testing and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	info()

func focus_lost()->void:
	if not paused and not state.finished:set_pause(true)

func disconnect_pad(device:int,present:bool)->void:
	if not present and device==controls.index:
		controls.index=-1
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
	if testing:print("CB_HANDOFF route=",where," scale=",get_viewport().scaling_3d_scale," msaa2=",get_viewport().msaa_2d," screen=",get_viewport().screen_space_aa," auto=",scene.auto_accept_quit)
	var since:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-since<145:
		await scene.process_frame
	if where<0:scene.quit()
	elif where==0:scene.reload_current_scene()
	elif scene.change_scene_to_file(DESTINATION)!=OK:
		push_error("Counter Belt could not enter existing office path.")
		scene.quit(4)

func look(direction:Vector2)->void:
	yaw=wrapf(yaw-direction.x,-PI,PI)
	pitch=clampf(pitch-direction.y,-1.371,1.371)
	eye.rotation=Vector3(pitch,yaw,.0)

func _input(event:InputEvent)->void:
	if closed:return
	if event is InputEventMouseMotion:
		if not paused and not state.finished:
			var delta:Vector2=event.screen_relative if not event.screen_relative.is_zero_approx() else get_viewport().get_final_transform().basis_xform(event.relative)
			if delta.length_squared()>2.:controls.source_pad=false
			look(delta*.00231)
		return
	if event is InputEventJoypadMotion:
		if not paused and not state.finished:controls.axis(event.device,event.axis,event.axis_value)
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
			JOY_BUTTON_BACK:key=KEY_Q
			JOY_BUTTON_X:key=KEY_E
			JOY_BUTTON_A:key=KEY_R if paused or state.finished else KEY_SPACE
			JOY_BUTTON_Y:key=KEY_F2 if paused else KEY_F
			JOY_BUTTON_LEFT_SHOULDER:
				if paused:key=KEY_F3
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_B
			JOY_BUTTON_RIGHT_STICK:key=KEY_F1
	else:return
	match key:
		KEY_ESCAPE:set_pause(not paused)
		KEY_Q,KEY_R:
			if paused or state.finished:handoff(1 if key==KEY_Q else 0)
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
		KEY_E:
			if not paused and not state.finished:
				tap_use=true
				attaches+=1
		KEY_SPACE:
			if not paused and not state.finished and actor.can_start_ground_jump():hop=true
		KEY_H:
			if not (paused or state.finished):
				no_hud=false
				live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not state.finished:rig.shoulder=not rig.shoulder
		KEY_F:
			if not paused and not state.finished:rig.visible_torch=not rig.visible_torch

func clear_line(a:Vector3,b:Vector3,mask:=1)->bool:
	var rays:=PhysicsRayQueryParameters3D.create(a,b,mask,[actor.get_rid(),hall.cart.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(rays).is_empty()

func facing_case()->bool:
	if state.mode!=R.FREE or actor.position.y>.164:return false
	var p:=actor.position
	var pos:=hall.cart.position+Vector3.UP*.531
	if p.distance_to(hall.cart.position)>R.APPROACH:return false
	var arm:=p+Vector3.UP*.848
	var sight:=(pos-eye.global_position).normalized()
	var straight:=Vector3(-sin(yaw),.0,-cos(yaw))
	var flat:=(hall.cart.position-p).normalized()
	if straight.dot(flat)<.309 or (-eye.global_basis.z).dot(sight)<.624:return false
	return clear_line(arm,pos,9) and clear_line(eye.global_position,pos,9)

func watch_scales()->bool:
	var p:=actor.position
	if p.z < -14.99 or p.z > -12.226 or p.x< -1.37 or p.x>3.26:return false
	var rect:=get_viewport().get_visible_rect()
	var inside:=rect.grow(-rect.size.y*.054)
	for pt:Vector3 in [R.EMPTY_A+Vector3(.596,.527,.0),R.EMPTY_B+Vector3(-.585,.527,.0), R.EMPTY_A-Vector3(.428,.38,.0),R.EMPTY_B+Vector3(.417,-.38,.0)]:
		var v:=pt-eye.global_position
		if (-eye.global_basis.z).dot(v.normalized())<.71 or not eye.is_position_in_frustum(pt):return false
		if not inside.has_point(eye.unproject_position(pt)):return false
		if not clear_line(eye.global_position,pt):return false
	changes+=1
	return true

func walk(dt:float)->void:
	var stick:=controls.look_vector()
	if not stick.is_zero_approx():look(stick*Vector2(2.311,1.816)*dt)
	var f:=Vector2(float(keys.has(KEY_D))-float(keys.has(KEY_A)),float(keys.has(KEY_S))-float(keys.has(KEY_W)))
	if f.is_zero_approx():f=controls.move_vector()
	var foot:=actor.is_on_floor()
	var k:=R.lane(actor.position) if foot else -1
	body_lane=k
	if k>=0:state.feet_ride[k]+=1
	if foot:air_carry=R.rate(k)
	air_carry=move_toward(air_carry,.0,dt*2.118) if not foot else air_carry
	var prev:=actor.position
	actor.drive(dt,f,yaw,pitch,rig.visible_torch,keys.has(KEY_SHIFT),keys.has(KEY_CTRL),hop,Vector3(0.,0.,R.rate(k) if foot else air_carry),minf(f.length(),1.0))
	hop=false
	eye.position.y=1.568-actor.crouch_drop()
	var distance:=actor.position-prev
	total_xz+=Vector2(distance.x,distance.z).length()
	rig.update(dt,actor,eye,yaw,pitch,f.length_squared()>.001 and distance.length_squared()>.00007)
	if actor.position.y<-.215 or absf(actor.position.x)>6.15 or absf(actor.position.z+6.51)>17.1:
		# Measure unexpected geometry escape rather than granting a bypass.
		invalid+=1

func baggage(dt:float)->void:
	var cart:=hall.cart
	var p:=actor.position
	if state.mode==R.PARKED:
		var lock_t:=smoothstep(.0,.354,state.parked_age)
		var toward:=R.CATCH-Vector3(cart.position.x,.0,cart.position.z)
		if toward.length_squared()>.000006:
			cart.velocity=Vector3(toward.x,-.981,toward.z)*minf(lock_t*24.,1./dt)
			cart.velocity.y=-.868
			cart.move_and_slide()
		return
	var slot:=R.lane(cart.position)
	box_lane=slot
	if slot>=0:state.loads_ride[slot]+=1
	var intent:=state.apply(cart.position,p)
	cart.velocity=Vector3(intent.x,-.87,intent.y)
	var prev:=cart.position
	cart.move_and_slide()
	if slot==1 and cart.position.z>R.HEAD-.451 and absf(cart.position.z-prev.z)<.001:state.obstruct(cart.position)
	closest=minf(closest,actor.position.distance_to(cart.position))
	if state.mode==R.GRIPPED:
		var ab:=Vector2(p.x-cart.position.x,p.z-cart.position.z).length()
		span_peak=maxf(span_peak,ab)
		state.drop_far(p,cart.position,clear_line(p+Vector3.UP*.719,cart.position+Vector3.UP*.441,9))
	if state.mode==R.FREE:state.buckle(cart.position)
	if cart.position.y<-.075 or absf(cart.position.x)>5.934 or cart.position.z<R.TAIL-.38 or cart.position.z>10.142:invalid+=1

func _physics_process(dt:float)->void:
	if paused or closed or state.finished:return
	screen_age+=dt
	walk(dt)
	if tap_use:
		if state.mode==R.GRIPPED:state.let_go(hall.cart.position)
		elif facing_case():state.grab(actor.position,hall.cart.position)
		tap_use=false
	baggage(dt)
	state.advance(dt,actor.position)
	hall.tick(state)
	sound.tick(state)
	if not state.both_seen:state.observe(dt,watch_scales())
	if state.finished:
		stop_voice()
		if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	info()

func tx(z:String,e:String)->String:return e if english else z
func info()->void:
	var pad:=controls.source_pad
	var key:="X" if pad else "E"
	var a:=""
	var b:=""
	var c:=""
	if paused:
		a=tx("逆行带　/　暂停","COUNTER BELTS   /   PAUSED")
		b=tx("Esc 继续　R 重来　Q 返回　F2 画质　F3 语言","Esc Resume   R Restart   Q Return   F2 Quality   F3 Language")
		if pad:b=tx("菜单键 继续　A 重来　查看键 返回　Y 画质　LB 语言","Menu Resume   A Restart   View Return   Y Quality   LB Language")
		c=spare
	elif state.finished:
		a=tx("行包已经交接。","The luggage was handed over.")
		if state.both_seen:a=tx("两架秤都空着。只有甲秤垂了下去。","Both scales were empty. Only Scale A sank.")
		b=tx("R 重来　 Q 返回","R Restart    Q Return") if not pad else tx("A 重来　 B 返回","A Restart    B Return")
	elif not no_hud:
		if screen_age<3.61:c=tx("岭川市　/　东河渡口","LINGCHUAN   /   EAST RIVER FERRY")
		if state.mode==R.GRIPPED:
			b=tx("%s 放手　两条带子反着走","%s Let go   The belts move in opposite directions")%key
		elif state.mode==R.FREE:
			if state.alert>.0:b=tx("把手松开了，可绕过去重新拉。","Handle released. Go around and take it again.")
			elif facing_case():b=tx("%s 拉行李箱","%s Take the suitcase handle")%key
			elif screen_age<9.43:b=tx("把行李箱送到对面的行包检修位。","Move the suitcase to baggage intake at the far end.")
		elif state.parked_age>4.86:b=tx("从右侧职工通道交班。","Sign out through the right passage.")
	head.text=a
	sub.text=b
	progress.text=c
	live_keys.visible=not no_hud
	live_keys.preview(head,sub,progress,paused or state.finished,english,controls.source_pad,false)
	reticle.visible=not paused and not state.finished and not no_hud
