extends "res://airwell/intake.gd"
const Flow := preload("res://airwell/flow.gd")
const LiveHud := preload("res://office/live_hud.gd")
const PlayerView := preload("res://player/player_view.gd")
var keyboard := preload("res://player/local_input.gd").new()
const WetRules := preload("res://airwell/floodworks_more_rules.gd")
const SAFE := [Vector3(0,0,11),Vector3(0,0,-2.8),Vector3(0,0,-15.9)]
var flow := Flow.new()
var controls := preload("res://airwell/controls.gd").new()
var relevant_pad_hint := false
var quality := preload("res://airwell/quality.gd").new()
var static_draw := preload("res://airwell/static_draw.gd").new()
var shutdown := preload("res://airwell/shutdown.gd").new()
var shift:=preload("res://airwell/shift.gd").new()
const Focus:=preload("res://player/focus.gd")
var guidance:=false
var guidance_touched:=false
var dressing := preload("res://airwell/dressing.gd").new()
var foley := preload("res://airwell/pressure_audio.gd").new()
var uniforms := preload("res://player/uniform.gd").new()
var sound_source := preload("res://audio/boot_clicks.gd").new()
var player: Node3D
var pad_sprint:=false
var pad_crouch:=false
var camera: Camera3D
var _ground_view := PlayerView.new()
var _view_comfort := false
var reticle: Label
var hud: Label
var live_hud: LiveHud
const Duty := preload("res://airwell/duty.gd")
var wheel_motion: Array[Tween] = [null,null]
var checkpoint := 0
var falls := 0
var finished := false
var locked := true
var pitch := 0.0
var yaw := 0.0
var hop := false
var bracing := false
var door_phase := 0.0
var flash := 0.0
var last_force := 0.0
var active_time := 0.0
var floodworks := preload("res://airwell/floodworks_pass.gd").new()

func _ready() -> void:
	local_words.set_english(OS.get_cmdline_user_args().has("--airwell-en"))
	build_intake()
	spawn()
	add_child(dressing)
	dressing.build(self)
	add_child(static_draw)
	static_draw.assemble(self)
	add_child(shutdown)
	shutdown.build(self,overhead)
	add_child(foley)
	foley.prepare()
	ui()
	add_child(quality)
	quality.connect_view(get_viewport(),OS.get_cmdline_user_args().has("--airwell-low"))
	add_child(floodworks)
	floodworks.mount(local_words.english)
	shift.bind(self,has_method("configure_dev"))
	Input.joy_connection_changed.connect(_pad_connection)
	if DisplayServer.get_name()!="headless":
		get_window().focus_exited.connect(_focus_lost)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func stamp_exit() -> void:
	var t:=create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(.26)
	t.tween_property(counter,"rotation:x",PI,.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_callback(func(): foley.hit(foley.Cue.COUNTER,counter.position,active_time)).set_delay(.18)

func spawn() -> void:
	player=preload("res://player/solo_motion_adapter.gd").new()
	player.spawn_at(SAFE[0],true)
	camera=Camera3D.new()
	camera.fov=PlayerView.FIRST_PERSON_FOV
	var prefs: Variant=get_tree().get_meta(&"office_prefs",[])
	_view_comfort=prefs is Array and prefs.size()>2 and prefs[2]==true
	camera.current=true
	player.add_child(camera)
	add_child(player)
	_ground_view.apply_body_frame(camera,player.position,pitch,yaw,player.gait,0.,active_time,_view_comfort,0.)
	add_child(sound_source)
	add_child(uniforms)
	uniforms.build(camera,sound_source,preload("res://player/flashlight.gd").make())

func ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	reticle=Label.new()
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.text="·"
	layer.add_child(reticle)
	hud=Label.new()
	hud.position=Vector2(18,18)
	hud.add_theme_font_size_override("font_size",18)
	hud.add_theme_color_override("font_outline_color",Color("#132024"))
	hud.add_theme_constant_override("outline_size",5)
	layer.add_child(hud)

	reticle.hide()
	hud.hide()
	live_hud=LiveHud.new()
	layer.add_child(live_hud)
	live_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if scene_file_path=="res://airwell/bridge.tscn": _present_solo_hud()

func _present_solo_hud(action:String="", distinct_notice:String="") -> void:
	if finished or not locked:
		shift.status()
		live_hud.present_live({})
		return
	var notice:=hud.text if action.is_empty() else distinct_notice
	if controls.source_pad and checkpoint==0 and notice==local_words.word("左摇杆移动  ·  右摇杆观察  ·  A 跳跃  ·  LB 扶稳"):
		notice=""
	Duty.show_status(self,floodworks.model,floodworks.active,action,notice)

func _input(event:InputEvent) -> void:
	if shift.input(event):return
	if locked and not finished:
		floodworks.swim_button(event)
	if event is InputEventJoypadMotion:
		if locked and not finished:
			controls.axis(event.device,event.axis,event.axis_value)
		return
	if event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		if event.button_index==JOY_BUTTON_LEFT_STICK:
			pad_sprint=event.pressed and locked and not finished
			return
		if event.button_index==JOY_BUTTON_RIGHT_STICK:
			pad_crouch=event.pressed and locked and not finished
			return
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_START: set_running(not locked)
				JOY_BUTTON_A:
					if locked and not finished and not bracing:hop=true
				JOY_BUTTON_X: interact()
				JOY_BUTTON_Y:
					if not locked:quality.select_low(not quality.low)
					elif not finished:uniforms.visible_torch=not uniforms.visible_torch
				JOY_BUTTON_LEFT_SHOULDER:
					if not locked:flip_language()
				JOY_BUTTON_RIGHT_SHOULDER:
					if locked and not finished:
						uniforms.shoulder=not uniforms.shoulder
						shift.remember()
				JOY_BUTTON_BACK:
					if not locked or finished: get_tree().change_scene_to_file("res://office.tscn")
				JOY_BUTTON_B:
					if finished: get_tree().change_scene_to_file("res://office.tscn")
					elif not locked:set_running(true)
		if not locked: controls.wipe()
		return
	if event is InputEventMouseMotion and locked and not finished:
		if event.relative.length_squared()>2.0: controls.source_pad=false
		look(event.relative*float(shift.menu.prefs[4]))
	if not (event is InputEventKey and event.pressed and not event.echo): return
	controls.source_pad=false
	match event.physical_keycode:
		KEY_F:
			if locked and not finished: uniforms.visible_torch=not uniforms.visible_torch
		KEY_SPACE:
			if locked and not finished and not bracing: hop=true
		KEY_E: interact()

func flip_language()->void:
	local_words.set_english(not local_words.english)
	floodworks.switch_language(local_words.english)
	if finished:
		hud.text=floodworks.say("换气层检修完毕  ·  已经清退  ·  %s 返回","AIRWELL SERVICED / CLEARED / %s RETURN",local_words.english) % ("B" if controls.source_pad else "Q")

func interact() -> void:
	if not locked or finished:return
	if floodworks.active or floodworks.model.mode!=WetRules.Mode.LAND:
		floodworks.interact(self)
		return
	var i:=near()
	if flow.accept(i):
		wheel_motion[i]=create_tween()
		wheel_motion[i].tween_property(wheels[i],"rotation:z",PI*.86,.52)
		state_lamps[i].albedo_color=Color("#a9cfa0")
		foley.hit(foley.Cue.REVERSE if i==0 else foley.Cue.STOP,wheels[i].position,active_time)
		if i==1:shutdown.begin()

func set_running(on:bool) -> void:
	if finished:return
	locked=on
	if not shift.online:shift.menu.open("" if on else "pause")
	floodworks.set_running(on)
	for motion in wheel_motion:
		if motion != null and motion.is_valid():
			if on: motion.play()
			else: motion.pause()
	hop=false
	bracing=false
	pad_sprint=false
	pad_crouch=false
	player.cancel_intent()
	controls.wipe()
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _focus_lost()->void:
	if locked and not finished:set_running(false)

func _pad_connection(device:int,connected:bool)->void:
	if device!=controls.index or connected:return
	controls.index=-1
	controls.wipe()
	if controls.source_pad: _focus_lost()

func look(step:Vector2)->void:
	yaw-=step.x
	pitch=clampf(pitch-step.y,-1.49,1.49)
	# For the ordinary shared view, input owns aim intent, not the camera.
	if not _ground_view.tracks_body_frame():
		camera.rotation=Vector3(pitch,yaw,0)


func present_character(dt:float, ordinary_ground:bool, input_strength:float, water_mode:int=WetRules.Mode.LAND) -> bool:
	# The chapter chooses only pose ownership. Ordinary standing/crouching in
	# first person is calculated exclusively in the same module as chapter 1.
	var shared_pose:=ordinary_ground and not uniforms.shoulder
	if shared_pose:
		_ground_view.apply_body_frame(camera,player.position,pitch,yaw,player.gait,input_strength,active_time,_view_comfort,dt)
	else:
		if _ground_view.end_body_tracking():
			camera.rotation=Vector3(pitch,yaw,0)
		PlayerView.blend_fov(camera,PlayerView.FIRST_PERSON_FOV,dt)
	uniforms.set_water_pose(water_mode,WetRules.WATER_Y)
	uniforms.update(dt,player,camera,yaw,pitch,player.moving,float(player.gait.crouch),bool(player.gait.fast),not shared_pose)
	return shared_pose


func aimed(body:CharacterBody3D,heading:float,elevation:float,i:int)->bool:
	var target:Vector3=WetRules.FINAL_SWITCH if i==2 else wheels[i].global_position
	return Focus.reachable(body,heading,elevation,target,2.12)

# Ladder geometry is chapter-owned; the same player focus rules as a valve
# decide actual visibility/reach. Use a reachable rung, not the top of the tower.
func aimed_ladder(body:CharacterBody3D, heading:float, elevation:float, law:WetRules) -> bool:
	var index:=law.ladder_at(body.global_position,heading)
	if index<0:return false
	var target:Vector3=law.ladder_top(index)+law.ladder_normal(index)*.075
	var gap:=Vector2(target.x-body.global_position.x,target.z-body.global_position.z).length()
	# The ladder is tall: looking up/down a little should still address a rung.
	target.y=minf(target.y-.05,body.global_position.y+1.40+clampf(tan(elevation),-.70,.85)*gap)
	return Focus.reachable(body,heading,elevation,target,2.12)

func near() -> int:
	for i in VENTS.size():
		if VENTS[i].distance_to(player.position)<1.65 and aimed(player,yaw,pitch,i):
			return i
	return -1

func _physics_process(dt:float) -> void:
	if finished:
		shutdown.spin_down(dt,uniforms)
		_present_solo_hud()
		return
	if not locked:
		var short_mode:=local_words.word("低" if quality.low else "原")
		var shortcuts:=local_words.word("菜单键 / B 继续  ·  查看键 返回  ·  Y 画质：" if controls.source_pad else "Esc 继续  ·  R 重试  ·  Q 返回  ·  F2 画质：")
		hud.text=shortcuts+short_mode+local_words.word("  ·  LB 语言" if controls.source_pad else "  ·  F3 语言")
		foley.pause_audio(true)
		_present_solo_hud()
		return
	foley.pause_audio(false)
	active_time+=dt
	flow.update(dt)
	shutdown.spin_down(dt,uniforms)
	foley.drive(dt,flow,not flow.valve_state[1])
	update_fans(dt)
	if flow.open() and door_phase<1.0:
		door_phase=move_toward(door_phase,1.0,dt)
		door.position.y=lerpf(1.37,4.21,smoothstep(0.0,1.0,door_phase))
	foley.reveal_return_bank(dt,door_phase)
	keyboard.sample_ground_keyboard(true)
	var step:=keyboard.axis
	if step.is_zero_approx():step=controls.move_vector()
	var pan:Vector2=controls.look_vector()
	if not pan.is_zero_approx():look(Vector2(pan.x*2.26,pan.y*1.89)*dt)
	if floodworks.active or floodworks.model.mode!=WetRules.Mode.LAND or floodworks.model.in_water(player.position):
		floodworks.step(dt,self,step,pad_crouch if controls.source_pad else keyboard.sneak,pad_sprint if controls.source_pad else keyboard.fast,Input.is_physical_key_pressed(KEY_ALT) or controls.brace)
		_present_solo_hud(floodworks.live_action,floodworks.live_notice)
		return
	bracing=(Input.is_physical_key_pressed(KEY_ALT) or controls.brace) and player.is_on_floor() and flow.exposed(player.position)
	last_force=0.0 if not flow.exposed(player.position) else flow.sample(player.position.z)*(.12 if bracing else 1.0)
	var transport:=Vector3(last_force,0,0)
	if bracing:
		transport+=Vector3(step.x,0,step.y).limit_length().rotated(Vector3.UP,yaw)*1.48
	var crouch:=pad_crouch if controls.source_pad else keyboard.sneak
	var sprint:=not bracing and (pad_sprint if controls.source_pad else keyboard.fast)
	player.drive(dt,Vector2.ZERO if bracing else step,yaw,pitch,uniforms.visible_torch,sprint,crouch,hop and not bracing,transport,step.limit_length().length())
	hop=false
	if player.is_on_floor() and absf(player.position.x)<4.01:
		if player.position.z < -13.18: checkpoint=2
		elif player.position.z > -5.13 and player.position.z < -.08: checkpoint=maxi(checkpoint,1)
	if floodworks.model.in_water(player.position):
		floodworks._enter_water(self)
		hud.text=""
		_present_solo_hud()
		return
	floodworks.intake_feedback(dt,self)
	if player.position.z < -22.46 and absf(player.position.x)<1.22 and flow.open():
		stamp_exit()
		floodworks.begin()
		hud.text=floodworks.say("回水区  ·  沿折返梯到 A 塔","RETURN WATER / FOLLOW THE SWITCHBACK",local_words.english)
		_present_solo_hud()
		return
	present_character(dt,true,step.length())
	flash=maxf(0.0,flash-dt)
	var index:=near()
	var action:=""
	if flash>0.0: hud.text=local_words.word("气流把你吹离了走台。按住 %s 扶稳。") % ("LB" if controls.source_pad else "Alt")
	elif index==1 and not flow.valve_state[0]: hud.text=local_words.word("02 无法转动：先把 01 风机换向")
	elif index>=0 and not flow.valve_state[index]:
		hud.text=local_words.word("%s 转动手轮") % ("X" if controls.source_pad else "E")
		action=(local_words.word("%s 转动手轮") % "").strip_edges()
	elif controls.source_pad and not relevant_pad_hint and checkpoint==0: hud.text=local_words.word("左摇杆移动  ·  右摇杆观察  ·  A 跳跃  ·  LB 扶稳")
	else: hud.text=""
	if checkpoint>0:relevant_pad_hint=true
	_present_solo_hud(action)
func update_fans(dt:float) -> void:
	for i in 2:
		var p:=0.0 if flow.valve_state[1] else flow.pulse(i)
		var dir:float=(1.0 if i==0 else -1.0)*(-1.0 if flow.valve_state[0] else 1.0)
		if not flow.valve_state[1]: blades[i].rotation.x+=dt*(.35+p*7.5)*dir
		var sway:=0.0 if flow.valve_state[1] else sin(flow.phase(i)*TAU/Flow.PERIOD)*.055
		strips[i].rotation.z=move_toward(strips[i].rotation.z, dir*(p*1.24+sway*p),dt*6.0)
		needle[i].rotation.z=-p*1.26
		var lamp:=fan_lamps[i]
		lamp.light_energy=lerpf(.18 if flow.open() else 1.27,4.25,p)
		lamp.light_color=Color("#ffa24f").lerp(Color("#f33819"),p)
		var u:=flow.phase(i)
		marks[i].albedo_color=Color("#c08c51") if (not flow.valve_state[1] and u>.35 and u<2.87) else Color("#668e81")
	# Mirror the actual circuit after both fan lamps have updated.
	floodworks.works.water.set_shader_parameter("intake_energy",
		Vector2(fan_lamps[0].light_energy,fan_lamps[1].light_energy))
