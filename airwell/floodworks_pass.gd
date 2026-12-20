extends Node3D
## A native extension of the existing scene, not a second game or room.
const Rules := preload("res://airwell/floodworks_more_rules.gd")
const Layout := preload("res://airwell/floodworks_more_layout.gd")
var model := Rules.new()
var works := Layout.new()
var pursuit_audio := preload("res://airwell/water_pursuit_audio.gd").new()
var capture_contact := preload("res://airwell/water_capture_contact.gd").new()
var active:=false
var reached:=false
# Presentation only; these strings are produced by the original accepted-action branches.
var live_action:=""
var live_notice:=""
var pause_jump:=false
var keyboard_rise:=false
var slide_warned:=false
var last_warning:=-1
var last_death:=-1
var recovered_at:=-100.0
var joined_at:=-100.0
var bridge_started:=-1.0
var bridge_seconds:=0.0
var clock_in:=[-1.0,-1.0,-1.0]
var span_seconds:=[0.0,0.0,0.0]

func mount(english:bool) -> void:
	add_child(works)
	works.build()
	works.localize(english)
	add_child(pursuit_audio)

func begin() -> void:
	active=true
	joined_at=model.time

func say(zh:String,en:String, english:bool) -> String:
	return en if english else zh

func switch_language(english:bool) -> void:
	works.localize(english)

func set_running(on:bool) -> void:
	pause_jump=false
	keyboard_rise=false
	works.pause_audio(not on)
	works.pause_terminal_audio(not on)
	capture_contact.pause(not on)
	if not on:pursuit_audio.suspend()

func swim_button(event:InputEvent) -> void:
	if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A:
		pause_jump=event.pressed
	if event is InputEventKey and event.physical_keycode==KEY_SPACE and not event.echo:
		keyboard_rise=event.pressed

func interact(room) -> void:
	if room.aimed(room.player,room.yaw,room.pitch,2) and model.release_gate(room.player.position,room.player.is_on_floor()):
		room.player.cancel_intent()
		works.cue_at(Rules.FINAL_SWITCH,2)
		return
	if room.aimed_ladder(room.player,room.yaw,room.pitch,model) and model.latch_ladder(room.player.position,room.yaw):
		room.player.cancel_intent()
		works.cue_at(room.player.position,2)

func step(dt:float, room, axis:Vector2, crouch:bool, sprint:bool, brace_button:bool) -> void:
	live_action=""
	live_notice=""
	if reached:
		return
	model.run_clock(dt)
	var actor:CharacterBody3D=room.player
	if model.mode==Rules.Mode.LAND and model.in_water(actor.position):
		_enter_water(room)
	# Climbing or a wet capture may return LAND inside this tick. Preserve
	# that last authored frame before handing the view back to the player.
	var started_on_land:=model.mode==Rules.Mode.LAND
	var at:=actor.position
	var key:String="X" if room.controls.source_pad else "E"
	var low:String="RS" if room.controls.source_pad else "Ctrl"
	var english:bool=room.local_words.english
	var line:=""
	room.bracing=false
	room.last_force=0.0
	match model.mode:
		Rules.Mode.LAND:
			var section:=model.where(at)
			if section>=0 and clock_in[section]<0.0:
				clock_in[section]=model.time
				if section==0: bridge_started=model.time
			var supported:=actor.is_on_floor()
			model.sample_bypass(dt,at,supported)
			room.bracing=brace_button and supported and model.bridge(at)
			var wants_sprint:bool=sprint and axis.length_squared()>.10 and room.player.gait.stamina>.015
			var transport:=Vector3(model.dry_transport(dt,at,wants_sprint and supported,crouch or room.player.gait.crouch>.43,room.bracing),0,0)
			transport.z=model.blowback(at,crouch or actor.gait.crouch>.43,room.bracing)
			room.last_force=transport.x
			if room.bracing:
				transport+=Vector3(axis.x,0,axis.y).limit_length().rotated(Vector3.UP,room.yaw)*1.48
			var launch:bool=room.hop and not room.bracing
			room.player.drive(dt,Vector2.ZERO if room.bracing else axis,room.yaw,room.pitch,room.uniforms.visible_torch,sprint and not room.bracing,crouch,launch,transport,axis.limit_length().length())
			if model.slippage>.28:
				if not slide_warned:
					slide_warned=true
					works.cue_at(actor.position,1)
				line=say("脚底打滑，松开冲刺！","SLIPPING / RELEASE SPRINT",english)
			else:
				slide_warned=false
			if model.in_water(actor.position):
				_enter_water(room)
				line=say("抓住浅色梯档","FIND THE PALE RUNGS",english)
			elif actor.position.y < -6.0:
				room.player.spawn_at(model.recovery())
				recovered_at=model.time
			else:
				model.at_safe_platform(actor.position,actor.is_on_floor())
				if model.checkpoint>=1 and model.checkpoint%2==1:
					var slot:=int((model.checkpoint-1)/2.0)
					if clock_in[slot]>=0.0 and span_seconds[slot]<=0.0:
						span_seconds[slot]=model.time-clock_in[slot]
				if model.can_leave(actor.position,actor.is_on_floor()):
					# Match the normal final frame updates before setting finished. Do not
					# pause a physical latch tail along with wind/ambient on completion.
					works.apply_terminal_pose(model,room.camera.global_position)
					reached=true
					bridge_seconds=span_seconds[0]
					room.finished=true
					works.pause_audio(true)
					if DisplayServer.get_name()!="headless":
						Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
					room.hud.text=say("换气层检修完毕  ·  已经清退  ·  %s 返回","AIRWELL SERVICED / CLEARED / %s RETURN",english) % ("B" if room.controls.source_pad else "Q")
					return
		Rules.Mode.SWIM:
			actor.velocity=model.swim_velocity(actor.position,actor.velocity,axis,room.yaw,dt,crouch,keyboard_rise or pause_jump)
			actor.move_and_slide()
			room.player.water_pose(room.yaw,room.pitch,room.uniforms.visible_torch,axis.length_squared()>.04)
			model.advance_threat(dt,actor.position)
			if model.alerts!=last_warning and model.threat==Rules.Threat.WARNING:
				last_warning=model.alerts
				works.cue_at(actor.position,0)
			if model.mode==Rules.Mode.DOWN:
				last_death=model.deaths
				works.cue_at(actor.position,3)
				var prefs:Variant=get_tree().get_meta(&"office_prefs",[])
				var comfort:bool=prefs is Array and prefs.size()>2 and prefs[2]==true
				capture_contact.begin(room.camera,actor.global_position,model.monster,room.yaw,comfort)
				line=say("水鬼抓住了你","THE THING IN THE WATER CAUGHT YOU",english)
			elif room.aimed_ladder(actor,room.yaw,room.pitch,model):
				live_action=say("抓梯上岸","Climb out",english)
				line=say("%s 抓梯上岸","%s CLIMB OUT",english) % key
				if model.threat==Rules.Threat.CHASE:
					line+=say("  ·  它正在逼近","  /  IT IS CLOSING",english)
					live_notice=say("它正在逼近","It is closing",english)
			elif model.feed_at(actor.position)>=0 and model.threat!=Rules.Threat.CHASE:
				line=say("潜入青色箭道，顺流游向梯口","DIVE AND FOLLOW THE ARROWS",english)
				if actor.position.y<model.FLOW_DEPTH:line=say("接近梯灯时上浮","SURFACE BY THE RUNG LIGHTS",english)
			elif model.pocket_index>=0:
				line=say("护格挡住了它  ·  看好下一道梯档","THE INTAKE CAGE BLOCKS IT / FIND THE NEXT LADDER",english)
			elif model.threat==Rules.Threat.CHASE:
				line=say("有东西在追你  ·  找梯口","SOMETHING IS FOLLOWING / FIND A LADDER",english)
			elif model.threat==Rules.Threat.WARNING:
				line=say("水下有动静  ·  先确认退路","MOVEMENT BELOW / PICK A WAY OUT",english)
			else:
				line=say("游向浅色梯档  ·  面向梯口按 %s","SWIM TO THE PALE RUNGS / FACE LADDER + %s",english) % key
		Rules.Mode.CLIMB:
			var target:Vector3=model.climb_goal(dt)
			actor.move_and_collide(target-actor.position)
			actor.velocity=Vector3.ZERO
			room.player.water_pose(room.yaw,room.pitch,room.uniforms.visible_torch,false)
			if model.climb_clear(actor.position):
				model.end_climb(true)
				room.player.cancel_intent()
			elif model.climb_timeout():
				model.end_climb(false)
			line=say("攀梯中  ·  抓紧横档","CLIMBING / HOLD THE RUNGS",english)
		Rules.Mode.DOWN:
			actor.velocity=Vector3.ZERO
			line=say("水鬼抓住了你  ·  回到最近的安全台","CAUGHT UNDERWATER / BACK TO LAST SAFE PLATFORM",english)
			if model.complete_down(dt):
				room.player.spawn_at(model.recovery() if active else room.SAFE[room.checkpoint])
				model.respawn()
				recovered_at=model.time
	room.hop=false
	var normal_view:bool=room.present_character(dt,started_on_land and model.mode==Rules.Mode.LAND,axis.length(),model.mode)
	if model.mode==Rules.Mode.DOWN and not room.uniforms.shoulder and not capture_contact.reduced:
		var v:Vector3=room.camera.rotation
		# The arm reaches the flashlight before the original pitch/roll settles.
		var low_at:=smoothstep(.12,.55,model.down_at)
		room.camera.rotation=Vector3(lerpf(v.x,-.50,low_at),v.y,.48*sin(low_at*PI*.50))
		room.camera.position.y-=.40*low_at
	elif not normal_view and room.camera.rotation.z!=0.0:
		room.camera.rotation=Vector3(room.pitch,room.yaw,0)
	if model.mode==Rules.Mode.DOWN:
		capture_contact.pose(model.down_at,room.camera,actor.global_position,room.uniforms.hands,room.uniforms.shoulder)
	elif capture_contact.active:
		capture_contact.clear()
	var own_wet_lane:=model.mode==Rules.Mode.SWIM or model.mode==Rules.Mode.CLIMB
	pursuit_audio.drive(dt,own_wet_lane,model.mode==Rules.Mode.SWIM and model.threat==Rules.Threat.CHASE,
		model.monster,room.camera.global_position)
	if active:
		works.feedback(dt,model,actor.position,room.camera.global_position)
	else:
		intake_feedback(dt,room)
		room.hud.text=line
		return
	if not line.is_empty():
		room.hud.text=line
	elif model.time-recovered_at<1.8:
		room.hud.text=say("已回安全台  ·  原换向、停机仍有效","SAFE PLATFORM / VALVES STILL SET",english)
	elif model.switch_available(actor.position,actor.is_on_floor()) and room.aimed(actor,room.yaw,room.pitch,2):
		live_action=say("打开泄压轮","Open the exhaust",english)
		room.hud.text=say("%s 打开泄压轮  ·  再穿过清退门","%s OPEN THE EXHAUST / THEN EXIT",english) % key
	elif model.gate:
		room.hud.text=say("正在泄压  ·  从清退门离开","EXHAUST OPEN / USE CLEARANCE DOOR",english)
	elif model.in_shelter(actor.position):
		room.hud.text=say("旁通已开  ·  出口风力减弱","BYPASS OPEN / REDUCED WIND",english) if model.bypass else say("旁通减压  ·  站在黄板上等绿灯","STAND ON YELLOW / WAIT FOR GREEN",english)
	elif model.bridge(actor.position) or model.checkpoint in [0,2,4]:
		room.hud.text=say("阵风  ·  按住 %s 蹲行","GUST / HOLD %s TO CROUCH",english) % low if absf(model.wind(actor.position))>.45 and not (crouch or room.bracing) else ""
	elif model.checkpoint==1:
		room.hud.text=say("B 塔  ·  上折返梯  ·  第二桥","TOWER B / STAIRS TO SECOND WALKWAY",english)
	elif model.checkpoint==3:
		room.hud.text=say("C 塔  ·  上折返梯  ·  第三桥","TOWER C / STAIRS TO THIRD WALKWAY",english)
	elif model.checkpoint==5:
		room.hud.text=say("找到 03 泄压轮  ·  清退门在正前方","LOOK FOR EXHAUST 03 / DOOR AHEAD",english)
	elif model.checkpoint<0:
		room.hud.text=say("沿折返梯到 A 塔  ·  穿过回水区","TAKE THE SWITCHBACK TO TOWER A",english)
	else:
		room.hud.text=""

# Do not advance downstream fan clocks or play the tower soundscape here.
func intake_feedback(dt:float,room) -> void:
	var eye:Vector3=room.camera.global_position
	var at:Vector3=room.player.position
	works.lure.observe(dt,model,at,eye)
	works.sump.observe(dt,model,eye,works.lure.cotton)
	works.water.set_shader_parameter("swimmer",at)
	works.water.set_shader_parameter("shift_clock",room.active_time)

func _enter_water(room) -> void:
	model.begin_wet(room.player.position,room.yaw)
	room.player.velocity=Vector3(room.player.velocity.x*.58,clampf(room.player.velocity.y,-3.4,.8),room.player.velocity.z*.58)
	room.falls+=1
	room.hop=false
	room.player.cancel_intent()
	room.player.water_pose(room.yaw,room.pitch,room.uniforms.visible_torch,false)
	works.cue_at(room.player.position,0)
