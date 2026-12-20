extends "res://early_shift/booth.gd"

const Worker=preload("res://office/worker.gd")
const Cotton=preload("res://office/cotton.gd")
const PATH=[Vector3(-2.12,0,-2.4),Vector3(-5.4,0,-5.01),Vector3(5.4,0,-5.01),Vector3(0,0,-9.89),Vector3(0,0,-12.92)]
var from_fixed=false
var lighting=preload("res://office/lighting.gd").new()
var ambient
var counterfoil=preload("res://early_shift/counterfoil.gd").new()
var end_time=0.
var operators=[]
var phone_stage=preload("res://early_shift/phone_stage.gd").new()
var last_phase=-1
var last_zone=-1
var last_id=-1
var last_costume=-1
var last_signal=-1
var last_monitor=-1
var end_started=false
var paper_landed=false
var printed=false
var field_tone=0.
var last_ring=-80.
var last_wire=-1
var last_beat=-1.
var bound_annex=false
var last_camera=Vector3(10000.,0.,0.)
var last_angle=Vector3.ZERO
var last_fov=-1.
var last_window=Vector2.ZERO
var in_booth=true
var field_visible=true
var doors_visible=true
var shared_beat=Vector3.ZERO
var second_run=false
var full_form=false
var receiver=preload("res://early_shift/receiver.gd").new()
const ROUTE_C=[Vector3(5.4,0.,-5.01),Vector3(3.18,0.,-5.01),Vector3(3.18,0.,-7.23),Vector3(0.,0.,-7.23),Vector3(0.,0.,-9.89)]
const T_C=[0.,.20,.38,.72,1.]

# When leaving from the lift, dispose of the active booth while the
# renderer and audio mixer can still drain their final frames.
var handles_close=false
var closing=false

func _exit_tree():
	if handles_close:get_tree().auto_accept_quit=true

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and handles_close and not closing:
		closing=true
		_finish_close.call_deferred()

func _finish_close():
	var tree=get_tree()
	var game=get_parent()
	game.set_process(false)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.stop_audio()
	game.game.shutdown()
	tree.unload_current_scene()
	tree.create_timer(.32,true,false,true).timeout.connect(tree.quit,CONNECT_ONE_SHOT)

func build(source):
	if is_inside_tree() and get_parent()==get_tree().current_scene and get_tree().auto_accept_quit:
		handles_close=true
		get_tree().auto_accept_quit=false
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	lighting.cotton=source.lighting.cotton
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0b1110")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("acb8ab")
	env.ambient_light_energy=.137
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.36
	env.glow_hdr_threshold=1.03
	env.fog_enabled=true
	env.fog_density=.013
	env.fog_light_color=Color("87a5a0")
	env.fog_light_energy=.09
	env.ssao_radius=.82
	env.ssao_intensity=2.15
	env.ssao_light_affect=.63
	env.adjustment_enabled=true
	env.adjustment_saturation=.9
	env.adjustment_contrast=1.061
	from_fixed=load_static()
	if not from_fixed:
		stage=root3(self,Vector3.ZERO)
		stage.name="EarlyShiftBooth"
		architecture()
		fixed_batch()
	# Both the packed scene and the fallback build use the same light well.
	var neighbours=preload("res://office/residential.gd").new(stage)
	neighbours.place("workers",.5,-31,.034,-5.4)
	neighbours.place("tiled",-20.,-36.,.19,-8.)
	neighbours.place("walkup",21.,-32.,-.17,-6.1)
	movables()
	counterfoil.mount(self)
	var details=preload("res://early_shift/finishes.gd")
	details.new(self,stage,"RelayDesk").booth()
	details.new(self,stage,"TractorFeed").printer()
	details.new(self,stage,"BackOffice").field()
	for i in 2:
		var worker=Worker.new()
		add_child(worker)
		worker.construct(self,i)
		worker.name="PriorShift"+str(i+1)
		worker.number.hide()
		worker.position=PATH[0]+Vector3((i-.5)*.8,0,0)
		operators.append(worker)
	ambient=sound("air",null,-23.,true)
	receiver.build(self)
	dress(lighting.cotton)

func dress(on):
	lighting.cotton=on
	receiver.dress(on)
	last_costume=-1
	last_monitor=-1
	if display:
		display.set_shader_parameter("quiet",1. if on or lighting.reduced else 0.)
		display.set_shader_parameter("cotton",on)

func sound(key,pos=null,vol=-8.,loop=false):
	if lighting.cotton and not loop:
		var cue=Cotton.CUES.get(key,"")
		if cue!="":
			key=cue
			vol=minf(-13.,vol-3.)
	# A headless run should not keep hundreds of unplayed one-shots as children.
	var player=super.sound(key,pos,vol,loop)
	if not loop and DisplayServer.get_name()=="headless": player.queue_free()
	return player

func bind_annex(hallway):
	bound_annex=true
	for sign in hallway.stage.find_children("*","Label3D",true,false):
		if "黄灯预告" in sign.text:
			sign.text="灯扫玻璃外    /    青棚挡灯"
	# Keep spill from the two doorway fixtures even when the whole annex is
	# out of view. Hall collisions, reach tests and teammates never get culled.
	for lamp in hallway.stage.find_children("*","OmniLight3D",true,false):
		if absf(lamp.position.x)<10. and lamp.position.z<4.:
			lamp.reparent(self,true)

func doorway_visible(planes,x):
	# Plane-vs-AABB on a generously padded rectangle at each open door.
	for plane in planes:
		var n=plane.normal.abs()
		if plane.distance_to(Vector3(x,1.84,2.25))>n.dot(Vector3(.53,2.3,1.87))+.10:
			return false
	return true

func scope(game):
	if not is_instance_valid(game.annex): return
	if not bound_annex: bind_annex(game.annex)
	var camera=game.cam
	var p=camera.global_position
	var forward=-camera.global_basis.z
	var size=camera.get_viewport().get_visible_rect().size
	if last_camera.distance_squared_to(p)<.012 and last_angle.dot(forward)>.9997 and absf(last_fov-camera.fov)<1. and last_window==size: return
	last_camera=p
	last_angle=forward
	last_fov=camera.fov
	last_window=size
	in_booth=absf(p.x)<6.96 and p.z<7.95
	doors_visible=true
	field_visible=true
	if in_booth:
		var planes=camera.get_frustum()
		doors_visible=doorway_visible(planes,7.36) or doorway_visible(planes,-7.36)
	# Side wings are bounded by full-height baffles; the line from these
	# recesses to either door crosses a solid wall. Leave all transition
	# corridors uncapped; movement out of either room is continuous.
	elif (absf(p.x)>13.1 and p.z<5.65) or (absf(p.x)<6.65 and p.z>11.32):
		field_visible=false
	if game.annex.visible!=doors_visible: game.annex.visible=doors_visible
	if stage.visible!=field_visible:
		stage.visible=field_visible
		apparatus.visible=field_visible
		if not field_visible:
			for actor in operators: actor.hide()
			game.keeper.hide()

func cue_track(b,t):
	# Reconstruct from host time. Never replay a burst of overdue sounds on
	# packet recovery, returning from an alcove, or a low-frame-rate catch-up.
	var fresh=last_ring!=b.ring_at or b.zone!=last_zone
	if fresh:
		last_ring=b.ring_at
		last_beat=-.01
	if b.zone>=3 or b.ring_at<0.:
		if shared_beat!=Vector3.ZERO:
			shared_beat=Vector3.ZERO
			display.set_shader_parameter("reply",shared_beat)
		return
	var now=t-b.ring_at
	var beat=Vector3(b.pulse(0,t),b.pulse(S.WEST,t),b.pulse(S.EAST,t))
	if shared_beat!=beat:
		shared_beat=beat
		display.set_shader_parameter("reply",beat)
	var delayed=S.WEST+S.EAST-b.correct()
	for j in S.BEATS[b.zone].size():
		var live=b.mark(0,j)
		var copy=b.mark(delayed,j)
		if live>last_beat and live<=now and now-live<.32:
			sound("relay",PATH[b.zone]+Vector3.UP*1.3,-14.).pitch_scale=1.38-.11*j
		if copy!=live and copy>last_beat and copy<=now and now-copy<.32:
			sound("punch",S.POINTS[delayed],-18.).pitch_scale=.64
	if b.zone>0:
		for j in S.SCANS[b.zone].size():
			var when=S.SCANS[b.zone][j].x-2.5
			if when>last_beat and when<=now and now-when<.4:
				sound("rail_glass",Vector3(6.7,1.7,-4.8),-17.).pitch_scale=.68
	last_beat=maxf(last_beat,now)

func update_early(game,dt):
	var r=game.game
	var b=r.shift
	var t=r.time_passed
	if r.outcome==r.WON:
		finale(game,dt)
		return 0.
	if end_started:
		end_started=false
		end_time=0.
		strip.hide()
		register.hide()
		final_clock.text="23:57"
		final_census.text="夜班    登记 01    实到 02"
		printed=false
		second_run=false
		paper_landed=false
		last_phase=-1
		last_zone=-1
		last_signal=-1
		last_monitor=-1
		ambient.volume_db=-23.
	if b.phone:
		if last_id!=b.get_instance_id():
			last_id=b.get_instance_id()
			last_camera=Vector3(10000.,0.,0.)
		scope(game)
		return phone_stage.step(game,b.phone,dt)
	if last_id!=b.get_instance_id():
		receiver.clear(self)
		counterfoil.reset()
		last_id=b.get_instance_id()
		last_phase=-1
		last_zone=-1
		last_signal=-1
		last_ring=-80.
		last_camera=Vector3(10000.,0.,0.)
	scope(game)
	counterfoil.record(b,t)
	var soft=lighting.cotton or lighting.reduced
	if last_costume!=int(lighting.cotton):
		game.keeper.dress(lighting.cotton)
		last_costume=int(lighting.cotton)
	var q=int(soft)
	if q!=last_monitor:
		display.set_shader_parameter("quiet",float(q))
		last_monitor=q
	if last_phase!=b.phase or last_zone!=b.zone or last_wire!=b.wired or last_ring!=b.ring_at:
		set_circuit(b,t)
	cue_track(b,t)
	receiver.update(self,b,t,dt)
	last_phase=b.phase
	last_zone=b.zone
	last_wire=b.wired
	if not field_visible:
		field_tone=move_toward(field_tone,0.,dt*2.)
		return field_tone*.08
	var age=maxf(0.,t-b.stamp)
	var takeover=smoothstep(.0,.83,age) if b.phase==S.MASKED else 0.
	var blackout=clampf(1.-age/.74,0.,1.) if b.phase==S.LOST_SIGNAL else 0.
	var threat=maxf(takeover,blackout)
	var eta=b.scan_eta(t)
	var scan=0.
	if b.phase in [S.CROSS,S.READY,S.HOLD]:
		if b.left(t)>0. and b.left(t)<2.4:
			threat=maxf(threat,.64*(1.-b.left(t)/2.4))
		if eta<2.5:
			scan=1.-smoothstep(0.,2.50,eta)
			threat=maxf(threat,scan*(.45 if b.cover_at(b.progress(t))>=0 else .81))
	field_tone=move_toward(field_tone,threat,dt*(1.8 if soft else 3.6))
	lighting.alarm=field_tone
	env.ambient_light_energy=.228 if lighting.cotton else .128
	env.tonemap_exposure=lighting.brightness*(1.-field_tone*(.06 if soft else .185))
	display.set_shader_parameter("takeover",takeover)
	display.set_shader_parameter("walking",b.progress(t))
	display.set_shader_parameter("off",.89*blackout)
	display.set_shader_parameter("sweep",field_tone)
	var circuit=7
	if b.phase in [S.CHECKIN,S.ECHO,S.MASKED]: circuit=S.CHECK
	elif b.phase==S.READY and b.wired>b.zone:
		circuit=S.RING if b.left(t)<=0. else 5 if b.proof(t) else 6
	elif b.phase in [S.HOLD,S.CROSS]: circuit=S.RING if b.left(t)<=0. else b.correct()
	if last_signal!=circuit:
		last_signal=circuit
		for j in signal_bulbs.size():
			var active=j==circuit or (circuit==5 and j in [S.WEST,S.EAST])
			signal_bulbs[j].visible=active
			signs[j].modulate=Color(MINT if active else YELLOW)
	# Feed both physical line indicators from the same contacts as the paper
	# recorder. The desk must not reveal which extension is live in advance.
	if circuit in [5,6]:
		for j in [S.WEST,S.EAST]:
			var contact=shared_beat[j]
			signal_bulbs[j].visible=circuit==5 or contact>.05
			signal_bulbs[j].scale.y=.030+contact*(.025 if soft else .063)
	elif not is_equal_approx(signal_bulbs[S.WEST].scale.y,.041) or not is_equal_approx(signal_bulbs[S.EAST].scale.y,.041):
		for j in [S.WEST,S.EAST]: signal_bulbs[j].scale.y=.041
	var lamp=.31+.085*sin(2.28*t)
	var rate=dt*(.68 if soft else 1.37)
	marker_light.light_energy=move_toward(marker_light.light_energy,(.745+lamp) if circuit==S.CHECK else .58,rate)
	ring_light.light_energy=move_toward(ring_light.light_energy,lamp if circuit==S.RING else .047,rate)
	backlight.light_energy=move_toward(backlight.light_energy,2.33 if b.phase==S.WAITING else 1.27,dt*1.61)
	for j in lane_lamps.size():
		var aim=.075 if j<b.zone else 1.54 if j==b.zone else .63
		if j==b.zone and shared_beat.x>0.: aim+=shared_beat.x*(.15 if soft else .66)
		lane_lamps[j].light_energy=move_toward(lane_lamps[j].light_energy,aim,dt*(1.59 if soft else 3.4))
	crew(game,b,t,dt)
	return field_tone*(.18 if soft else .59)

func set_circuit(b,t):
	var idx=mini(2,b.zone)
	if last_zone!=b.zone:
		for j in 2: site_names[j].text=b.line(j+1)
		for j in 3: zone_strips[j].visible=j>=b.zone
		for z in [1,2]: canopies.get_child(z-1).visible=b.zone==z
	for j in 3:
		var row=stamped_rows[j]
		row.visible=j<b.zone or (j==b.zone and b.phase in [S.READY,S.CROSS,S.HOLD,S.MASKED,S.LOST_SIGNAL])
		if row.visible:
			var side=(b.route>>j)&1
			var ink=["A","B","C"][j]
			if j<b.zone: ink+="   "+S.SIGNS[side]+" "+S.LINES[j][side]+"   印"
			else: ink+="   ○ / △   待核"
			if row.text!=ink: row.text=ink
	ledger.text=S.NAMES[idx]+"    |    23:57" if b.zone<3 else "电梯    |    已关门"
	display.set_shader_parameter("sector",float(idx))
	display.set_shader_parameter("reporting",float(b.phase in [S.CROSS,S.HOLD]))
	watch_stamp.modulate=Color(MINT)
	match b.phase:
		S.CHECKIN:
			watch_stamp.text="上一班    /    待接通"
			if b.zone==0 and last_zone<0: sound("phone",S.POINTS[S.CHECK],-14.)
		S.ECHO: watch_stamp.text="来电    /    "+b.echo_line()
		S.READY:
			watch_stamp.text="线路中断" if b.wired==b.zone else "○    现场    △" if b.ring_at>=0. else "核对录带    /    右端试铃"
		S.CROSS,S.HOLD:
			watch_stamp.text=("停留    /    " if b.phase==S.HOLD else "引导中    /    ")+b.line(b.correct())
		S.MASKED:
			watch_stamp.text="替班中    /    断开此路"
			watch_stamp.modulate=Color("ffc681")
			if t-b.stamp<.8: sound("rail_glass",S.POINTS[0],-15.).pitch_scale=.71
		S.LOST_SIGNAL: watch_stamp.text="线路中断"
		S.EVAC: watch_stamp.text="引导结束"
		S.WAITING:
			watch_stamp.text="早班已到"
			if t-b.stamp<.6: sound("rail_doors",Vector3(0,1.2,-12.),-13.).pitch_scale=1.23

func along(i,f):
	if i!=2: return PATH[i].lerp(PATH[i+1],f)
	# Walk around B's rail, then between the rear row of desks. A straight
	# segment cut through both the partition and the first monitor in 0.11.
	for k in 4:
		if f<=T_C[k+1]:
			return ROUTE_C[k].lerp(ROUTE_C[k+1],inverse_lerp(T_C[k],T_C[k+1],f))
	return PATH[3]

func crew(game,b,t,dt):
	var age=maxf(0.,t-b.stamp)
	var leaving=b.zone>=3
	var i=mini(b.zone,2)
	var ratio=b.progress(t)
	var pos=along(i,ratio)
	var aim=along(i,minf(1.,ratio+.03))-along(i,maxf(0.,ratio-.03))
	var yaw=atan2(aim.x,aim.z)
	var shut=0.
	if leaving:
		var passage=clampf(age/1.81,0.,1.) if b.phase==S.EVAC else 1.
		pos=PATH[3].lerp(PATH[4],passage)
		yaw=PI
		shut=smoothstep(1.79,2.95,age) if b.phase==S.EVAC else 1.
	for j in 2:
		var a=operators[j]
		lift_leaf[j].position.x=(j*2.-1.)*lerpf(1.96,.692,shut)
		a.visible=shut<.989
		if not a.visible: continue
		a.position=pos+Vector3((j-.5)*.815,0,.093*j)
		var watch=(b.phase in [S.ECHO,S.MASKED,S.HOLD] and j==1) or (b.phase==S.READY and b.left(t)>0.)
		a.rotation.y=lerp_angle(a.rotation.y,0. if watch else yaw,minf(1.,dt*6.7))
		a.head_tilt=.32 if b.phase==S.MASKED and j else -.18*shared_beat.x
		a.animate(dt,self,false,false,0.,.42 if b.phase==S.HOLD and b.cover_at(ratio)>=0 else 0.)
		if j==1 and (b.phase==S.EVAC or (b.phase==S.CHECKIN and b.zone>0)):
			counterfoil.acknowledge(a,age,b.phase==S.EVAC)
		if b.phase==S.READY and b.left(t)>0. and j==0:
			a.turn("ArmR",-.53,-.14,-.20)
			a.turn("ElbowR",-1.2)
			a.lens_mat.set_shader_parameter("powered",shared_beat.x*(.5 if lighting.reduced or lighting.cotton else 1.))
	# The original keeper owns the only search light. It swings toward the
	# field during each sweep and recedes to the empty seat afterward.
	var lamp=game.keeper
	lamp.visible=not leaving
	if leaving: return
	var away=smoothstep(0.,S.LURE,t-b.ring_at)*smoothstep(.0,.92,b.left(t))
	var panel=PATH[i+1]+Vector3(-.55,0,-.57)
	var goal=panel.lerp(Vector3(7.62,0,-5.67),away)
	goal.z+=sin(away*PI)*.94
	var watch=0.
	var look=0.
	for window in S.SCANS[i]:
		var relative=t-b.ring_at
		if relative<window.x-2.50 or relative>window.y+1.72: continue
		watch=smoothstep(window.x-2.50,window.x,relative)*(1.-smoothstep(window.y,window.y+1.72,relative))
		look=smoothstep(window.x,window.y,relative)
	goal=goal.lerp(Vector3(3.38-look*5.2,0,-2.71),watch)
	lamp.position=goal
	lamp.rotation.y=lerp_angle(lamp.rotation.y,lerpf(1.42 if away>.71 else -.15,2.31+look*1.67,watch),minf(1.,dt*4.7))
	lamp.animate(dt,self,lighting.alarm,true)

func finale(game,dt):
	if not end_started:
		receiver.clear(self)
		end_started=true
		full_form=game.game.copies()==3
		receipt_head.text="夜班缺勤记录" if full_form else "早班登记    01"
		receipt_count.text="已 撤 销" if full_form else "实       到    00"
		receipt_note.text="复写联齐    /    交班有效" if full_form else "请夜班人员暂勿离岗。"
		register_note.text="值日签退    01" if full_form else "未到    01"
		stage.show()
		apparatus.show()
		if is_instance_valid(game.annex): game.annex.hide()
		if phone_stage.extras!=null and is_instance_valid(phone_stage.extras):
			if phone_stage.cable_card: phone_stage.cable_card.hide()
		end_time=0.
		game.keeper.visible=false
		for a in operators: a.visible=false
		for j in 2: lift_leaf[j].position.x=(j*2.-1.)*.692
		for m in game.avatars.values(): m.visible=false
		game.kit.hide_kit()
		game.torch.visible=false
		game.lens.material.set_shader_parameter("danger",0.)
		lighting.alarm=0.
		env.tonemap_exposure=lighting.brightness
		backlight.light_energy=2.38
		ambient.stream_paused=true
		final_clock.text="23:57"
		final_census.text="夜班    登记 01    实到 02"
	if end_time>4.: return
	end_time+=maxf(0.,dt)
	var t=end_time
	counterfoil.deliver(self,t,full_form)
	if not printed and t>=.78:
		printed=true
		final_clock.text="23:58"
		final_census.text="复写联    03    已销缺" if full_form else "早班    登记 01    实到 00"
		sound("print",null,-12.).pitch_scale=.86
	strip.visible=t>.96
	var feed=smoothstep(.96,1.90,t)
	var fall=clampf((t-1.92)/.81,0.,1.)
	var drop=fall*fall
	strip.scale.y=maxf(.003,feed)
	strip.position=Vector3(-.411+.033*sin(fall*TAU),1.16-.218*feed-.926*drop,5.969-.224*fall)
	strip.rotation.x=lerpf(-.093,-PI*.5,drop)
	strip.rotation.z=.052*sin(fall*TAU)
	if not paper_landed and fall>=1.:
		paper_landed=true
		sound("rail_rip",null,-24.).pitch_scale=1.72
	# Tilt back just enough for a second document to slide next to the first.
	# Keeping it in the printer left the school hook outside the last shot.
	if t>=2.04 and not second_run:
		second_run=true
		register.show()
		sound("print",null,-19.).pitch_scale=1.23
	var feed_b=smoothstep(2.04,2.47,t)
	var fall_b=clampf((t-2.48)/.68,0.,1.)
	var drift=smoothstep(0.,1.,fall_b)
	register.scale=Vector3(.886,maxf(.003,.89*feed_b),1.)
	register.position=Vector3(-.411+.491*drift,1.158-.142*feed_b-.984*fall_b*fall_b,5.966-.207*fall_b)
	register.rotation.x=lerpf(-.08,-PI*.5,fall_b)
	register.rotation.z=-.091*sin(fall_b*TAU)-.048*drift
	var tilt=smoothstep(1.25,2.97,t)
	var wide=smoothstep(2.61,3.25,t)
	game.cam.fov=lerpf(44.,37.,tilt)+3.9*wide
	game.cam.position=Vector3(.071,1.507,4.678).lerp(Vector3(-.399+.224*wide,.87,5.24),tilt)
	game.cam.look_at(Vector3(.212,1.309,6.145).lerp(Vector3(-.411+.224*wide,.017,5.751),tilt))
