extends Node3D

const Worker=preload("res://player/worker.gd")
const Focus=preload("res://player/focus.gd")
const Layout=preload("res://mirror_show/layout.gd")
const Entry=Vector3(0,0,1.19)
enum { SEARCH, OPENING, PURSUIT, CAUGHT, ESCAPED }
var crew
var desk=preload("res://mirror_show/desk.gd").new()
var beam_power
var beam_range
var acts=preload("res://mirror_show/acts.gd").new()
var layout=Layout.new()
var hall=preload("res://mirror_show/hall.gd").new()
var sound=preload("res://mirror_show/score.gd").new()
var actor=preload("res://player/solo_motion_adapter.gd").new()
var rig=preload("res://player/uniform.gd").new()
var controls=preload("res://player/local_input.gd").new()
const PlayerView=preload("res://player/player_view.gd")
var vision=PlayerView.new()
var hud=preload("res://office/live_hud.gd").new()
var eye=Camera3D.new()
var reflection=Worker.new()
var double=Worker.new()
var face=preload("res://mirror_show/face.gd").new()
var yaw=0.
var pitch=.014
var phase=SEARCH
var clock=0.
var since=0.
var hop=false
var paused=false
var accept_quit=true
var closing=false
var history=[]
var false_star
var until=0.
var last_note=""
var focus=null
var next_tap=0.
var testing=false
var low=false
var modal=Label.new()
var program=preload("res://mirror_show/program.gd").new()
var crossing=Vector3.ZERO

func layers(root,mask):
	for piece in root.find_children("*","GeometryInstance3D",true,false):
		piece.layers=mask
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ready():
	var args=OS.get_cmdline_user_args()
	testing="--mirror-check" in args
	low="--low" in args
	var quality=desk.quality
	add_child(quality)
	quality.connect_view(get_viewport(),low)
	add_child(actor)
	actor.spawn_at(Entry,true)
	actor.add_child(eye)
	eye.current=true
	eye.cull_mask=1|2|8|64
	eye.fov=71.
	eye.position.y=1.598
	eye.rotation.x=pitch
	get_viewport().msaa_2d=Viewport.MSAA_DISABLED
	var steps=preload("res://audio/boot_clicks.gd").new()
	add_child(steps)
	add_child(rig)
	rig.build(eye,steps)
	beam_power=rig.beam.light_energy
	beam_range=rig.beam.spot_range
	layers(rig.hands,8)
	layers(rig.boots,8)
	layers(rig.figure,8)
	add_child(hall)
	hall.setup(rig.grain,low)
	layout.build(hall)
	for model in [reflection,double]:
		add_child(model)
		model.construct(rig,0)
		model.self_view=true
		model.number.hide()
		layers(model,4 if model==reflection else 16)
	face.mount(double,rig.grain)
	# Contact shadows are in the same visibility layer as their owner.
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color(0,0,0,.83),Color(0,0,0,0)])
	var tex=GradientTexture2D.new()
	tex.gradient=gradient
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,.5)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=tex
	for model in [reflection,double]:
		var patch=MeshInstance3D.new()
		patch.mesh=PlaneMesh.new()
		patch.mesh.size=Vector2(1.22,.78)
		patch.material_override=mat
		patch.position.y=.009
		patch.layers=4 if model==reflection else 16
		model.add_child(patch)
	false_star=Layout.STARS.pick_random()
	add_child(acts)
	acts.initialise()
	add_child(sound)
	hud.mount_preview(self)
	program.mount(self)
	hud.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	modal.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	modal.add_theme_font_override("font",hall.font)
	modal.add_theme_font_size_override("font_size",24)
	modal.add_theme_color_override("font_outline_color",Color("100b0b"))
	modal.add_theme_constant_override("outline_size",9)
	modal.add_theme_color_override("font_color",Color("f5ddb4"))
	modal.hide()
	desk.bind(self)
	accept_quit=get_tree().auto_accept_quit
	get_tree().auto_accept_quit=false
	if not testing:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		get_window().focus_exited.connect(func():set_pause(true))

func _exit_tree():
	stop_sound()
	get_tree().auto_accept_quit=accept_quit
	if is_instance_valid(desk.quality) and not desk.quality.low:
		desk.quality._restore()

# Exit is terminal. Stop every producer before releasing its stream, including
# scheduled 3D steps, the blackout glass and the player's own boots.
func stop_sound():
	if sound.retired:return
	desk.leaving=true
	set_process_input(false)
	set_physics_process(false)
	sound.retired=true
	_silence(true)

func _silence(release:bool):
	var players=sound.get_children()
	if acts.corridor and is_instance_valid(acts.corridor.shatter):
		players.append(acts.corridor.shatter)
	if is_instance_valid(rig.boot_sound):players.append(rig.boot_sound)
	for player in players:
		player.stream_paused=false
		player.stop()
		if release:player.stream=null

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and not closing and accept_quit:
		closing=true
		stop_sound()
		# Finish mixing the last submitted buffers before destroying the scene.
		var tree=get_tree()
		tree.create_timer(.24,true,false,true).timeout.connect(tree.quit,CONNECT_ONE_SHOT)

func retry():
	if crew:return
	if acts.stage==0:
		stop_sound()
		get_tree().reload_current_scene()
		return
	set_pause(false)
	acts.enter(self,acts.stage,phase==CAUGHT)

func performing():
	return acts.ending and acts.ending.time>=0.

func set_pause(value):
	if phase==ESCAPED or desk.leaving:return
	if value and paused:return
	if value:desk.paper()
	else:desk.menu.open("")
	program.hide()
	paused=value
	hop=false
	actor.cancel_intent()
	if not crew:
		sound.hold(value)
		if acts.stage==3 and acts.corridor.shatter:acts.corridor.shatter.stream_paused=value
	rig.boot_sound.stream_paused=value
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	display()

func _input(event):
	if desk.leaving or desk.menu.consume(event):return
	if performing() and not (event is InputEventKey and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE)):return
	if event is InputEventMouseMotion and not program.visible and not paused and phase<CAUGHT and not acts.keypad:
		yaw=wrapf(yaw-event.screen_relative.x*desk.menu.prefs[4],-PI,PI)
		pitch=clampf(pitch-event.screen_relative.y*desk.menu.prefs[4],-1.36,1.36)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var key=event.keycode if event.keycode else event.physical_keycode
	if program.visible:
		if key in [KEY_ESCAPE,KEY_TAB]:program.hide()
		if key==KEY_H:
			hud.toggle_guide()
			desk.remember()
			program.queue_redraw()
		return
	if acts.keypad and not paused:
		acts.key(self,key)
		return
	if key==KEY_ESCAPE:
		set_pause(not paused)
	elif phase==CAUGHT and since>.76:
		if key in [KEY_R,KEY_ENTER]:retry()
		elif key==KEY_Q:desk.action("exit")
	elif phase!=CAUGHT:
		match key:
			KEY_SPACE:hop=true
			KEY_TAB:
				if can_read_ticket():
					hop=false
					actor.cancel_intent()
					program.show()
					display()
					program.queue_redraw()
			KEY_H:
				hud.toggle_guide()
				desk.remember()
			KEY_V:
				rig.shoulder=not rig.shoulder
				desk.remember()
			KEY_F:
				rig.visible_torch=not rig.visible_torch
				if rig.boot_sound.stream:rig.boot_sound.play()
			KEY_E:interact()

func can_read_ticket():
	return acts.stage==1 and phase==SEARCH and not (crew and crew.players[crew.me].down)

# The target alone receives the patrol sprint. The blackout is a party chase.
func endless_run(id):
	if crew and crew.players[id].down:return false
	if acts.stage==1:return phase==SEARCH and acts.patrol.chasing(id)
	return phase==PURSUIT or (acts.stage==3 and acts.corridor.dark and phase==SEARCH)

func target():
	if crew:
		if crew.players[crew.me].down:return null
		var aid=crew.rescue_target()
		if aid!=null:return aid
	if acts.stage>0:return acts.target(self)
	if phase==SEARCH:
		for x in Layout.STARS:
			if actor.position.z>hall.stars[x].at.z and Focus.reachable(actor,yaw,pitch,hall.stars[x].at,2.46):return x
	if phase in [OPENING,PURSUIT] and Focus.reachable(actor,yaw,pitch,hall.gate,2.18):return 9
	return null

func change(next):
	phase=next
	since=0.
	until=0.
	focus=null

func complete():
	change(ESCAPED)
	_silence(false)
	desk.finish()
	sound.cue("end")

func interact():
	var x=target()
	if x==null or clock<next_tap:return
	next_tap=clock+.44
	if crew:crew.use(x)
	else:perform(x)

func perform(x):
	if acts.stage>0:
		acts.interact(self,x)
		return
	if x==9:
		acts.enter(self,1)
		return
	if x!=false_star:
		sound.cue("tap")
		last_note="只有玻璃。它的动作和你完全一致。"
		until=clock+2.25
		return
	change(OPENING)
	sound.cue("crack")
	history.clear()
	layout.unlock(x)
	var plane=hall.stars[x].at
	crossing=Vector3(clampf(double.position.x,plane.x-1.,plane.x+1.),0.,2.*plane.z-double.position.z)
	crossing.z=clampf(crossing.z,plane.z-2.36,plane.z-.48)

func pose(model,frame,dt):
	model.position=frame.p
	model.rotation.y=frame.yaw+PI
	model.held_lit=frame.lit
	model.animate(dt,rig,false,frame.fast,frame.pitch,frame.crouch,frame.air)

func mimic(dt):
	var st=actor.gait
	var frame={"p":actor.position,"yaw":yaw,"pitch":pitch,"lit":rig.visible_torch,
		"fast":st.fast,"crouch":st.crouch,"air":st.air,"t":clock}
	pose(reflection,frame,dt)
	if acts.stage>0 and phase!=CAUGHT:acts.update(self,dt)
	if phase==ESCAPED or (phase==SEARCH and acts.stage>0):return
	var star=hall.stars[false_star] if acts.stage==0 else null
	if phase==SEARCH:
		history.append(frame)
		while history.size()>1 and history[1].t<clock-.64:history.pop_front()
		var echo=history[0].duplicate()
		# A second tell if the player stands perfectly still in front of it.
		var near=actor.position.distance_to(star.at-Vector3.UP*1.47)<3.3
		double.head_tilt=.46*maxf(.0,sin(clock*2.6)) if near else 0.
		if near and echo.p.distance_to(actor.position)<.04:
			echo.pitch+=.31*maxf(0.,sin(clock*2.6))
			echo.yaw+=.23*sin(clock*2.6)
		pose(double,echo,dt)
		return
	if phase==OPENING:
		star.pane.mat.set_shader_parameter("split",smoothstep(0.,.4,since))
		if since<.42:return
		if star.pane.node.visible:
			star.pane.node.hide()
			star.pane.back.hide()
			star.body.collision_layer=0
			layers(double,1)
		var side=-1. if crossing.x<star.at.x else 1.
		var trail=star.at+Vector3(.77*side,-1.47,1.42)
		double.position=crossing.lerp(trail,smoothstep(.42,1.87,since))
		var turn=smoothstep(1.43,2.12,since)
		double.rotation.y=PI*turn
		# Hide the transition in profile, as the understudy turns to face you.
		face.reveal(smoothstep(.42,.74,turn),.32*smoothstep(.65,1.,turn))
		double.head_tilt=.54*(1.-smoothstep(.42,1.91,since))
		double.held_lit=false
		double.animate(dt,rig)
		if since>=2.18:change(PURSUIT)
		return
	if phase==PURSUIT:
		if crew and not crew.room.host:crew.follow_double(dt)
		else:acts.pursuit(self,dt)
	if phase==CAUGHT:
		double.head_tilt=.19*(1.-smoothstep(.0,.3,since))
		face.reveal(1.,.51+.49*smoothstep(.12,.59,since))
		double.position=Vector3(0,-1.546,-lerpf(.98,.472,smoothstep(.0,.34,since)))
		double.rotation=Vector3(.0,0.,.044*sin(2.6*since))
		double.animate(dt,rig)

func can_touch(victim):
	var ray=PhysicsRayQueryParameters3D.create(double.position+Vector3.UP,victim.position+Vector3.UP,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(dt):
	if crew:
		if crew.room.running and not crew.room.stopped:crew.step(dt)
		return
	if desk.leaving or paused or phase==ESCAPED or acts.keypad or program.visible:
		display()
		return
	controls.sample_ground_keyboard(phase!=CAUGHT)
	step(dt,controls.axis,controls.fast,controls.sneak)

func step(dt,axis,fast,sneak):
	if desk.leaving or phase==ESCAPED or (not crew and (paused or acts.keypad or program.visible)):
		display()
		return
	clock+=dt
	since+=dt
	if performing():
		acts.ending.update(self,dt)
		hall.silver.update(eye,null)
		display()
		return
	if phase!=CAUGHT:
		var free_sprint=endless_run(crew.me if crew else 1)
		if free_sprint:actor.gait.stamina=1.
		actor.drive(dt,axis,yaw,pitch,rig.visible_torch,fast,sneak,hop)
		if free_sprint:actor.gait.stamina=1.
		hop=false
		var st=actor.gait
		var shared_pose=not rig.shoulder
		if shared_pose:
			vision.apply_body_frame(eye,actor.position,pitch,yaw,st,axis.length(),clock,desk.comfort,dt)
		else:
			vision.end_body_tracking()
			PlayerView.blend_fov(eye,PlayerView.FIRST_PERSON_FOV,dt)
		rig.update(dt,actor,eye,yaw,pitch,actor.moving,st.crouch,st.fast,not shared_pose)
		if crew:crew.down_view(dt)
		focus=target()
	mimic(dt)
	if acts.stage==3 and phase==PURSUIT:acts.corridor.splinter(self)
	hall.silver.illusions.tick(self,dt)
	var danger=phase==PURSUIT or phase==CAUGHT or (acts.stage==1 and endless_run(crew.me if crew else 1))
	sound.mix(dt,danger,double.global_position,double.global_position.distance_to(actor.position),acts.patrol.audio_state() if acts.stage==1 else 0)
	hall.silver.update(eye,hall.stars[false_star].pane if acts.stage==0 and phase in [SEARCH,OPENING] else null)
	if phase==OPENING:
		for light in hall.lamps:
			light.light_color=light.light_color.lerp(Color("ffc480" if desk.cotton or desk.comfort else "ff4940"),minf(1.,dt*2.2))
	display()

func display():
	if paused or phase==ESCAPED or performing() or program.visible:
		modal.hide()
		hud.present_live({})
		return
	var done=phase==ESCAPED or (phase==CAUGHT and since>.76)
	modal.visible=paused or done or acts.keypad
	if acts.keypad and not paused:
		hud.present_live({})
		modal.text="验 票    /    按甲乙丙丁排列座号\n\n"+acts.ticket()+"\n\n"+acts.input.rpad(4,"_")+"\n\n数字键输入      退格删改      Enter 确认      Esc 返回"
		if clock<until:modal.text+="\n"+last_note
		return
	if modal.visible:
		hud.present_live({})
		modal.text=("演出中断了" if desk.cotton else "它穿着你的工装离开了")+"\n\nR  重试本幕      Q  回主菜单"
		return
	if phase==CAUGHT:
		hud.present_live({})
		return
	var objective=""
	var help=hud.guide_on
	var alpha=1. if help else (0. if hud.guide_touched else clampf(9.-(clock if acts.stage==0 else acts.elapsed),0.,1.))
	var tip=last_note if until>clock else ""
	if acts.stage>0:
		objective=acts.objective()
		if help and tip.is_empty():tip=acts.brief()
		if acts.stage==1 and endless_run(crew.me if crew else 1):
			tip="甩开它！   Shift  持续奔跑" if help else ""
	elif phase==SEARCH:
		objective="找到慢半拍的倒影"
		if tip.is_empty() and (help or clock<8.):tip="三面星镜里，有一个在学你。试试侧移或开关手电。"
	else:
		objective="穿过镜廊，找到绿色出口"
		if phase==OPENING:tip="快穿过去！" if actor.position.z>hall.stars[false_star].at.z else "它在你身后！"
		elif help:tip="它跟出来了，别停下。"
	if crew:
		if crew.players[crew.me].down:
			objective="已倒地，等待队友救援" if crew.retry_at==0. else "全员倒地，即将重试本幕"
			tip="队友靠近并面向你按 E 扶起"
		elif crew.has_down():tip="有队友倒地，靠近并面向他按 E 扶起"
	hud.present_live({"heading":acts.TITLE[acts.stage],"objective":objective,"notice":tip,
		"alarm":1. if endless_run(crew.me if crew else 1) else 0.,"crouched":actor.gait.crouch>.5,
		"stamina":actor.gait.stamina,"reticle":true,"action_key":"E" if focus!=null else "",
		"prompt_low":true,"action":"扶起队友" if focus is String else (acts.label(focus) if acts.stage>0 else ("下一幕" if focus==9 else "推镜面")),"controls":hud.control_line(help,false,false,"Tab  票背" if can_read_ticket() else "") if alpha>0 else "",
		"controls_alpha":alpha})
