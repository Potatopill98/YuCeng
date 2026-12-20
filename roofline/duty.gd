extends Node3D
## Local single-player scene. All movement (including the handrail and
## shuttle) uses one CharacterBody3D. Recovery is the sole reposition.
const R=preload("res://roofline/trail.gd")
var r:=R.new()
var site:=preload("res://roofline/vista.gd").new()
var rig:=preload("res://roofline/workwear.gd").new()
var input:=preload("res://airwell/controls.gd").new()
var quality:=preload("res://airwell/quality.gd").new()
var foley:=preload("res://roofline/foley.gd").new()
var display:=preload("res://roofline/prompts.gd").new()
var actor:=preload("res://office/solo_motion_adapter.gd").new()
var shell:=actor.capsule.shape as CapsuleShape3D
var duck_latch:=false
var pad_run:=false
var eye:=Camera3D.new()
var pressed:Dictionary={}
var yaw:=.0
var pitch:=-.069
var paused:=false
var done:=false
var replay:=false
var en:=false
var age:=.0
var status:=.0
var use:=false
var transfer_hint_until:=0.
var hop:=false
var grip_frames:=0
var resets:=0

var live_keys:=preload("res://office/live_hud.gd").new()

func _ready()->void:
	live_keys.mount_preview(self)
	var args:=OS.get_cmdline_user_args()
	en=args.has("--roofline-en")
	replay=args.has("--roofline-test")
	actor.platform_floor_layers=0
	add_child(actor)
	actor.set_ground_pace(R.WALK_SPEED,actor.SPRINT,R.LOW_SPEED)
	actor.spawn_at(R.START)
	actor.add_child(eye)
	eye.current=true
	eye.fov=74.
	eye.near=.035
	eye.far=221.
	eye.rotation.x=pitch
	eye.position.y=1.57
	var rhythm:=preload("res://audio/boot_clicks.gd").new()
	add_child(rhythm)
	add_child(rig)
	rig.build(eye,rhythm)
	site.build(self,rig.grain)
	site.translate(en)
	site.sync(r,R.START,Vector3.ZERO,false)
	add_child(quality)
	quality.connect_view(get_viewport(),args.has("--roofline-low"))
	add_child(foley)
	add_child(display)
	refresh_guidance()
	Input.joy_connection_changed.connect(_pad)
	if not replay and DisplayServer.get_name()!="headless":
		get_window().focus_exited.connect(_focus)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and is_instance_valid(rig.boot_sound):
		_silence()

func _silence()->void:
	foley.release()
	rig.boot_sound.stream_paused=false
	rig.boot_sound.stop()

func _focus()->void:
	if not paused and not r.finished:pause(true)

func _pad(id:int,connected:bool)->void:
	if id!=input.index or connected:return
	input.index=-1
	pad_run=false
	input.wipe()
	if input.source_pad:_focus()

func _clear()->void:
	pressed.clear()
	actor.cancel_intent()
	pad_run=false
	duck_latch=false
	input.wipe()
	use=false
	hop=false

func pause(value:bool)->void:
	if r.finished:return
	paused=value
	_clear()
	foley.mute(paused)
	rig.boot_sound.stream_paused=paused
	if not replay and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

func look(v:Vector2)->void:
	yaw=wrapf(yaw-v.x,-PI,PI)
	pitch=clampf(pitch-v.y,-1.34,1.34)
	eye.rotation=Vector3(pitch,yaw,.0)

func _input(ev:InputEvent)->void:
	if done:return
	if ev is InputEventMouseMotion:
		if not paused and not r.finished:
			var pixels:Vector2=ev.screen_relative if not ev.screen_relative.is_zero_approx() else get_viewport().get_final_transform().basis_xform(ev.relative)
			if pixels.length_squared()>2.:input.source_pad=false
			look(pixels*.0023)
		return
	if ev is InputEventJoypadMotion:
		if not paused and not r.finished:input.axis(ev.device,ev.axis,ev.axis_value)
		return
	var key:=KEY_NONE
	if ev is InputEventKey:
		if ev.echo:return
		key=ev.physical_keycode if ev.physical_keycode!=0 else ev.keycode
		if not ev.pressed:
			pressed.erase(key)
			return
		input.source_pad=false
		if not paused and not r.finished:pressed[key]=true
	elif ev is InputEventJoypadButton:
		if not input.button(ev.device,ev.button_index,ev.pressed):return
		if ev.button_index==JOY_BUTTON_LEFT_STICK:pad_run=ev.pressed and not paused
		if not ev.pressed:return
		match ev.button_index:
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
		KEY_ESCAPE:pause(not paused)
		KEY_Q,KEY_R:
			if r.finished or paused:
				done=true
				_silence()
				if key==KEY_R:get_tree().reload_current_scene()
				else:get_tree().change_scene_to_file("res://office.tscn")
		KEY_F2:
			quality.select_low(not quality.low)
			status=1.81
		KEY_F3:
			en=not en
			site.translate(en)
		KEY_F:
			if not paused and not r.finished:rig.visible_torch=not rig.visible_torch
		KEY_H:
			if not (paused or r.finished):live_keys.toggle_guide()
		KEY_B,KEY_V:
			if not paused and not r.finished:rig.shoulder=not rig.shoulder
		KEY_E:
			if not paused and not r.finished and r.recover<=.0:use=true
		KEY_SPACE:
			if not paused and not r.finished and r.recover<=.0:hop=true

func _intent()->void:
	var p:=actor.position
	var feet:=actor.is_on_floor()
	if not R.in_gallery(p):duck_latch=false
	if use:
		transfer_hint_until=0.
		hop=false
		if r.mode!=R.WALK:r.release()
		elif feet and R.in_gallery(p):
			if r.crouch and R.blocked(p):r.last_attempt=1.542
			else:duck_latch=not duck_latch
		elif not r.grab(p,feet):r.last_attempt=1.628
	elif hop:
		if r.mode!=R.WALK:
			transfer_hint_until=0.
			if not r.transfer(p):
				r.last_attempt=1.112
				if r.mode in [R.OUT,R.RETURN]:transfer_hint_until=age+1.8
			hop=false
	use=false

func _travel(dt:float,v:Vector3,stick:Vector2)->void:
	r.mark_launch(actor.position,actor.is_on_floor())
	_intent()
	var gripping:=r.mode!=R.WALK
	if gripping:
		actor.velocity=r.command(actor.position,v,dt)
		grip_frames+=1
		actor.cancel_intent()
		actor.move_and_slide()
		r.seated(actor.position,v,actor.is_on_floor())
		actor.gait.air=not actor.is_on_floor()
		actor.peak=actor.position.y
	else:
		var low:=duck_latch or pressed.has(KEY_CTRL) or pressed.has(KEY_C) or input.brace
		actor.drive(dt,stick,yaw,pitch,rig.visible_torch,pressed.has(KEY_SHIFT) or pad_run,low,hop)
		r.crouch=actor.gait.crouch>0.
	hop=false
	if r.landed(actor.position,actor.is_on_floor()):_clear()

func _visible(at:Vector3)->bool:
	if not eye.is_position_in_frustum(at):return false
	var along:=at-eye.global_position
	if along.normalized().dot(-eye.global_basis.z)<.736:return false
	var ray:=PhysicsRayQueryParameters3D.create(eye.global_position,at,1,[actor.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _row_visible()->bool:
	# Only count physical clothes, not a point in the empty bay. Test two
	# separated groups and reject silhouettes hidden by the close uniform.
	for j in [5,9,6,8]:
		var target:=Vector3(R.FAR_X,1.843,-9.391-19.08+1.282+j*2.49+.224)
		var source:=eye.global_position
		var t:float=(R.MARK.x-source.x)/(target.x-source.x)
		var through:=source.lerp(target,t)
		if through.y>1.26 and through.y<2.45 and through.z> -9.964 and through.z< -8.175:continue
		if _visible(target):return true
	return false

func _physics_process(dt:float)->void:
	if done:return
	if paused or r.finished:
		refresh_guidance()
		return
	age+=dt
	status=maxf(.0,status-dt)
	var before:=actor.position
	var turn:=input.look_vector()
	if not turn.is_zero_approx():look(turn*Vector2(2.35,1.86)*dt)
	if r.recover>0.:
		r.recover=maxf(.0,r.recover-dt)
		if r.recover<=.0:
			actor.spawn_at(R.RESPAWN[r.checkpoint])
			r.crouch=false
			resets+=1
			_clear()
			before=actor.position
	else:
		var stick:=Vector2(float(pressed.has(KEY_D))-float(pressed.has(KEY_A)),float(pressed.has(KEY_S))-float(pressed.has(KEY_W)))
		if stick.is_zero_approx():stick=input.move_vector()
		var drive:=Vector3(stick.x,.0,stick.y).limit_length().rotated(Vector3.UP,yaw)
		_travel(dt,drive,stick)
	var moved:=actor.position-before
	moved.y=.0
	rig.hanging=r.mode!=R.WALK
	rig.hold_z=r.rail_z()-R.OFFSET
	rig.compressed=r.crouch
	rig.duck_amount=actor.gait.crouch
	rig.update(dt,actor,eye,yaw,pitch,moved.length_squared()>.000001)
	var inspect:=actor.position.x>=63.2 and actor.position.x<67.1 and actor.position.z> -11.37 and actor.position.z< -7.17
	var close:=inspect and r.reveal<1.49 and _visible(R.MARK)
	var row:=inspect and r.reveal>.56 and r.reveal<2.69 and _row_visible()
	r.walk(dt,actor.position,moved.length(),actor.is_on_floor(),close,row)
	site.sync(r,actor.position,moved,rig.shoulder)
	foley.update(r,actor.position,dt,moved.length())
	if r.finished:
		_silence()
		if not replay:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	refresh_guidance()

func refresh_guidance()->void:
	display.refresh(self)
	live_keys.preview(display.title,display.detail,display.place,paused or r.finished,en,input.source_pad)
