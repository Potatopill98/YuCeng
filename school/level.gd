extends "res://interior.gd"

const S=preload("res://school/service.gd")
const Fixed=preload("res://school/campus.res")
const Finish=preload("res://school/campus.gdshader")
const NightSky=preload("res://school/night_sky.gdshader")
const Worker=preload("res://office/worker.gd")
const Cotton=preload("res://office/cotton.gd")
const WATCH=[Vector3(0,0,-3.908),Vector3(-9,0,-1.267),Vector3(9,S.UPPER,-1.267)]
const TINT=["e5c987","9becbf","9becbf","ffd16d","ff7964"]
const CALL=["待    机","一    /    走","二    /    走","三   准备停","木头人   停"]
var lighting=preload("res://office/lighting.gd").new()
var roster=preload("res://school/roster.gd").new()
var ambient
var rewind=preload("res://school/rewind.gd").new()
var from_fixed=false
var end_time=0.
var paint=ShaderMaterial.new()
var sky_mat=ShaderMaterial.new()
var boards=[]
var receivers=[]
var recorders=[]
var recorder_mats=[]
var stamps=[]
var watchers=[]
var outfits=[]
var batches=[]
var circuit=[]
var gate_beacon_mat
var gate_lamp
var retreat_line_mat
var current_cue=-1
var current_wave=-1
var current_phase=-1
var current_marks=-1
var last_zone=-2
var last_stop=false
var rule_id=-1
var last_quality=-1
var quiet=false
var tension=0.
var bell_sound
var dismissed=false
var siren
var beacon=[]
var alert=false
var alarm_board_role:=-1

func build(source):
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	lighting.cotton=source.lighting.cotton
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	sky_mat.shader=NightSky
	var sky=Sky.new()
	sky.sky_material=sky_mat
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.background_energy_multiplier=1.0
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a9c3cd")
	env.ambient_light_energy=.286
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.482
	env.glow_hdr_threshold=1.04
	env.fog_enabled=true
	env.fog_density=.0121
	env.fog_light_color=Color("7397a8")
	env.fog_light_energy=.146
	env.ssao_radius=.79
	env.ssao_intensity=1.93
	env.ssao_light_affect=.57
	env.adjustment_enabled=true
	env.adjustment_saturation=.895
	env.adjustment_contrast=1.052
	paint.shader=Finish
	paint.set_shader_parameter("grain",grain)
	install_fixed()
	preload("res://school/art_pass.gd").mount(stage,paint)
	var details=preload("res://school/finishes.gd")
	details.new(self,stage,"PublicAddress").assembly()
	for i in S.CIRCLES.size():
		var point:Vector3=S.CIRCLES[i]
		details.new(self,stage,"ListeningDesk"+str(i)).classroom(Vector3(point.x,point.y,0),i)
	details.new(self,stage,"TapeDeck").broadcast(Vector3(18,S.UPPER,0))
	for floor_y in [0.,S.UPPER]:
		details.new(self,stage,"HallConduit").gallery(floor_y)
	roster.mount(stage,grain)
	rewind.mount(stage)
	siren=AudioStreamPlayer.new()
	siren.stream=preload("res://audio/assets/roll_alarm.ogg").duplicate()
	siren.stream.loop=true
	add_child(siren)
	for k in 3:
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ff301d")
		lamp.omni_range=10.
		lamp.hide()
		add_child(lamp)
		beacon.append(lamp)
	retreat_line_mat=StandardMaterial3D.new()
	retreat_line_mat.albedo_color=Color("f9fcf5")
	retreat_line_mat.roughness=.52
	retreat_line_mat.emission_enabled=true
	retreat_line_mat.emission=Color("f9fcf5")
	retreat_line_mat.emission_energy_multiplier=.92
	for side in [-1.,1.]:
		var stripe=box(stage,Vector3(side*15.6,.021,S.WHITE),Vector3(23.2,.016,.202),"f9fcf5",-1,false,.89)
		stripe.material_override=retreat_line_mat
		for x in [5.,14.,22.]:
			var chalk=label(stage,Vector3(side*x,.04,S.WHITE+.63),"退  回  线",.0056,"fff4ba",true)
			chalk.rotation=Vector3(-PI*.5,PI,0.)
			chalk.visibility_range_end=22.
	displays()
	install_watch()
	ambient=sound("air",null,-23.,true)
	bell_sound=AudioStreamPlayer.new()
	bell_sound.name="AssemblyBell"
	add_child(bell_sound)
	dress(lighting.cotton)

func _avenue():
	# Trunks, main forks and planter collision remain in campus.res.
	var leaves=ShaderMaterial.new()
	leaves.shader=preload("res://school/plane_tree.gdshader")
	leaves.set_shader_parameter("bark",preload("res://runout/breach/assets/textures/rusty_metal_02/rough.jpg"))
	for side in [-1,1]:
		for i in 3:
			var branch=MeshInstance3D.new()
			branch.mesh=preload("res://school/plane_tree.res").get_meta(&"crown")
			branch.material_override=leaves
			branch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stage.add_child(branch)
			branch.position=Vector3(side*(7.15+i*8.675),0,15.483)

func install_fixed():
	# No runtime campus generation or file writes: 43 precomputed spatial
	# batches, colliders and fixture positions, all from one fixed resource.
	stage=root3(self,Vector3.ZERO)
	stage.name="No7School"
	var tube=CylinderMesh.new()
	tube.top_radius=.5
	tube.bottom_radius=.5
	tube.height=1.
	tube.radial_segments=12
	tube.rings=0
	var sphere=SphereMesh.new()
	sphere.radial_segments=8
	sphere.rings=5
	var forms=[base_box,tube,sphere]
	preload("res://office/residential.gd").new(stage).campus()
	_avenue()
	for cell in Fixed.cells:
		if cell[0].begins_with("NightBlock"):continue
		if cell[0].begins_with("Playfield") and cell[1]==2:continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=forms[cell[1]]
		mm.instance_count=cell[2].size()/20
		mm.custom_aabb=cell[4].grow(.034)
		mm.buffer=cell[2]
		var piece=MultiMeshInstance3D.new()
		piece.name=cell[0]
		piece.multimesh=mm
		piece.material_override=paint
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end_margin=1.4
		stage.add_child(piece)
		if cell[3]: batches.append(piece)
	var body=StaticBody3D.new()
	body.name="CampusCollision"
	stage.add_child(body)
	var shapes={}
	for row in Fixed.bounds:
		if not shapes.has(row[1]):
			var unit=BoxShape3D.new()
			unit.size=row[1]
			shapes[row[1]]=unit
		var solid=CollisionShape3D.new()
		solid.shape=shapes[row[1]]
		solid.position=row[0]
		solid.rotation=row[2]
		body.add_child(solid)
	for row in Fixed.lettering:
		if row[1].is_empty(): continue
		var plaque=label(stage,row[0],row[1],row[2],row[3],row[6])
		plaque.rotation.y=row[4]
		plaque.visibility_range_end=row[5]
		plaque.visibility_range_end_margin=1.5
	for row in Fixed.fixtures:
		var fixture=light(stage,row[0],row[1],row[2],row[3])
		fixture.distance_fade_enabled=true
		fixture.distance_fade_begin=row[4]
		fixture.distance_fade_length=4.
		circuit.append(fixture)
	from_fixed=true

func displays():
	for n in 2:
		for x in S.ROW:
			var indicator=label(stage,Vector3(x,n*S.UPPER+2.676,-1.752),CALL[0],.00212,TINT[0],true)
			indicator.visibility_range_end=25.
			boards.append(indicator)
	for i in 3:
		var g=S.CIRCLES[i]
		var lamp=box(self,Vector3(g.x,g.y+.745,-9.292),Vector3(1.529,.051,.029),"ffd393",-1,false,.81)
		var rmat=StandardMaterial3D.new()
		rmat.albedo_color=Color("ffbd74")
		rmat.roughness=.38
		rmat.emission_enabled=true
		rmat.emission=Color("ffbd74")
		rmat.emission_energy_multiplier=.92
		lamp.material_override=rmat
		recorder_mats.append(rmat)
		var note=label(self,Vector3(g.x,g.y+.482,-9.299),"录  音  位",.00231,"ffe2a6",true)
		note.visibility_range_end=18.
		recorders.append(lamp)
		stamps.append(note)
	for i in 2:
		var pt=S.POINTS[i+1]
		receivers.append(box(self,Vector3(pt.x,S.UPPER+1.585,-8.757),Vector3(1.236,.037,.046),"9ce4bc",-1,false,.85))
	# Suspended above the return sightline: players looking back at their
	# classmates need not read a floating meter to know the signal.
	for s in [-1,1]:
		var mount=root3(stage,Vector3(s*4.34,3.64,2.487),0.)
		box(mount,Vector3.ZERO,Vector3(2.48,.65,.115),"152628",4)
		for dy in [-.336,.336]: box(mount,Vector3(0,dy,.006),Vector3(2.55,.034,.132),"c89c5b",4)
		for dx in [-1.258,1.258]: box(mount,Vector3(dx,0,.006),Vector3(.034,.704,.132),"c89c5b",4)
		var signpost=label(mount,Vector3(0,.01,.067),CALL[0],.00328,TINT[0],true)
		signpost.visibility_range_end=36.
		boards.append(signpost)
	# South gate unlock bulkhead lantern (dim amber locked -> mint green on LEAVE).
	box(stage,Vector3(0,3.96,16.82),Vector3(.82,.22,.20),"243334",4)
	box(stage,Vector3(0,3.96,16.72),Vector3(.86,.24,.04),"c89c5b",4)
	var gate_lens=box(stage,Vector3(0,3.96,16.70),Vector3(.68,.13,.045),"d49c54",-1,false,.6)
	gate_beacon_mat=StandardMaterial3D.new()
	gate_beacon_mat.albedo_color=Color("d49c54")
	gate_beacon_mat.roughness=.32
	gate_beacon_mat.emission_enabled=true
	gate_beacon_mat.emission=Color("d49c54")
	gate_beacon_mat.emission_energy_multiplier=.55
	gate_lens.material_override=gate_beacon_mat
	gate_lamp=OmniLight3D.new()
	gate_lamp.position=Vector3(0,3.72,16.18)
	gate_lamp.light_color=Color("88f5c4")
	gate_lamp.light_energy=1.9
	gate_lamp.omni_range=7.8
	gate_lamp.hide()
	stage.add_child(gate_lamp)

func install_watch():
	for i in WATCH.size():
		var watcher=Worker.new()
		watcher.name=["DutyOffice","WestMonitor","UpperMonitor"][i]
		add_child(watcher)
		watcher.position=WATCH[i]
		watcher.construct(self,0)
		watcher.number.hide()
		watcher.beam_light.hide()
		watcher.rotation.y=PI if i==0 else -PI*.48 if i==1 else PI*.48
		watchers.append(watcher)

func dress(on):
	lighting.cotton=on
	if on and outfits.is_empty():
		for i in watchers.size():
			var coat=Cotton.new()
			coat.double_mask(watchers[i],i)
			outfits.append(coat)
	for coat in outfits: coat.wear(on)
	quiet=on or lighting.reduced
	paint.set_shader_parameter("gentle",1. if quiet else 0.)
	sky_mat.set_shader_parameter("quiet",1. if quiet else 0.)

func quality(index):
	if index==last_quality: return
	last_quality=index
	for i in circuit.size():
		var reach=Fixed.fixtures[i][4]
		circuit[i].distance_fade_begin=reach*[.59,.783,1.][index]
		circuit[i].distance_fade_length=[3.,3.5,4.][index]
	for piece in batches: piece.visibility_range_end=[14.,18.,24.][index]
	env.glow_enabled=index>0

func sound(key,pos=null,vol=-8.,loop=false):
	if lighting.cotton and not loop:
		key=Cotton.CUES.get(key,key)
		vol=minf(vol-2.,-12.)
	var player=super.sound(key,pos,vol,loop)
	if not loop and DisplayServer.get_name()=="headless": player.queue_free()
	return player

func strike(i):
	if i<0 or i>=Fixed.cues.size() or DisplayServer.get_name()=="headless": return
	bell_sound.stop()
	bell_sound.stream=Fixed.cues[i]
	bell_sound.volume_db=-12.6 if quiet else -9.65
	bell_sound.pitch_scale=1.067 if lighting.cotton else 1.
	bell_sound.play()

func show_signal(sig,w):
	if sig==current_cue and w==current_wave: return
	current_cue=sig
	current_wave=w
	for board in boards:
		board.text=CALL[sig]
		board.modulate=Color(TINT[sig])
	paint.set_shader_parameter("signal_tint",Color(TINT[sig]))
	if sig==0: bell_sound.stop()
	else: strike(sig-1)

# These are local viewing instructions, not a new host state or rule.
func show_alarm_board(is_runner:bool):
	var role:=int(is_runner)
	if alarm_board_role==role: return
	alarm_board_role=role
	for board in boards:
		board.text="快退回白线" if is_runner else "警报 · 停步"
		board.modulate=Color("ff6958")

func show_records(b,active_zone:int=-1,is_stop:bool=false):
	if current_marks==b.marks and current_phase==b.phase and last_zone==active_zone and last_stop==is_stop: return
	var d=Vector3.ZERO
	for i in 3:
		var done=bool(b.marks&(1<<i))
		var ready=b.needed(i)
		var here=ready and active_zone==i
		recorders[i].visible=ready or done
		var rcol:=Color("a8f6ce") if done else Color("ffe89b") if (here and is_stop) else Color("ffda82") if here else Color("ffbd74")
		recorder_mats[i].albedo_color=rcol
		recorder_mats[i].emission=rcol
		recorder_mats[i].emission_energy_multiplier=1.0 if done else (1.9 if (here and is_stop) else 1.38 if here else .92)
		stamps[i].text="已录   "+b.serial(i) if done else ("正 在 录 音..." if (here and is_stop) else "站 定 等 红 灯" if here else "白圈内站定" if ready else "未接通")
		stamps[i].modulate=Color("a8f6ce") if done else Color("fff0b4") if here else Color("ffdb9e")
		d[i]=-1. if done else (2. if here else 1. if ready else 0.)
	for lamp in receivers: lamp.visible=b.phase==S.REPLAY
	var gate_open:bool=b.phase==S.LEAVE
	if gate_beacon_mat:
		var gcol:=Color("7df2be") if gate_open else Color("c9924c")
		gate_beacon_mat.albedo_color=gcol
		gate_beacon_mat.emission=gcol
		gate_beacon_mat.emission_energy_multiplier=2.35 if gate_open else .55
	if gate_lamp: gate_lamp.visible=gate_open
	paint.set_shader_parameter("desks",d)
	current_marks=b.marks
	current_phase=b.phase
	last_zone=active_zone
	last_stop=is_stop

func look_back(r,sig,t,dt):
	var red=sig==S.STOP
	for i in watchers.size():
		var actor=watchers[i]
		var nearest=1200.
		var point=Vector3.ZERO
		for a in r.peers.values():
			var p=a.p+Vector3.UP*a.alt
			var span=actor.position.distance_squared_to(p)
			if span<nearest:
				nearest=span
				point=p
		actor.visible=nearest<840.
		if not actor.visible: continue
		var delta=point-actor.position
		var yaw=atan2(delta.x,delta.z)
		var look=PI if i==0 else -PI*.48 if i==1 else PI*.48
		var age=t-r.late_rules().started
		# The office follows the red lamp exactly. The two monitors on the
		# gallery follow the nearest person, not each client's local camera.
		var alpha=1.-exp(-dt*(6.26 if quiet else 11.5 if red else 4.47))
		actor.rotation.y=lerp_angle(actor.rotation.y,yaw if red else look,alpha)
		actor.head_tilt=lerpf(actor.head_tilt,(.052 if quiet else .226) if red else .017,alpha)
		actor.animate(dt,self)
		if red:
			actor.turn("Head",clampf(-atan2(delta.y,maxf(.75,Vector2(delta.x,delta.z).length())),-.35,.35),clampf(angle_difference(actor.rotation.y,yaw),-.72,.72),actor.head_tilt)
		elif i==0:
			actor.turn("Head",.103,.061*sin(age*.53),.017)

func update_school(g,dt):
	var r=g.game
	var b=r.late_rules()
	var t=r.time_passed
	if rule_id!=b.get_instance_id():
		rule_id=b.get_instance_id()
		current_cue=-1
		current_phase=-1
		current_marks=-1
		last_zone=-2
		last_stop=false
		current_wave=-1
		alarm_board_role=-1
		tension=0.
		dismissed=false
		roster.reset()
		rewind.reset()
		for i in watchers.size(): watchers[i].rotation.y=PI if i==0 else -PI*.48 if i==1 else PI*.48
	quality(g.quality)
	if quiet!=(lighting.cotton or lighting.reduced): dress(lighting.cotton)
	var sig=b.signal_at(t)
	var viewer=r.peers[r.me]
	show_records(b,b.sample_zone(viewer),sig==S.STOP)
	rewind.advance(self,b,t,quiet)
	var rush=b.fault_bits!=0
	if alert!=rush:
		alert=rush
		current_cue=-1
		if alert:
			bell_sound.stop()
			siren.volume_db=-21. if quiet else -13.
			if not lighting.cotton: siren.play()
		else: siren.stop()
	if not alert:
		alarm_board_role=-1
		show_signal(sig,b.bell(t))
	else:
		show_alarm_board(b.fault(viewer,t) and not viewer.down)
		siren.volume_db=-24. if quiet else -13.
		if lighting.cotton: siren.stop()
		elif not siren.playing: siren.play()
	var flicker=.52 if quiet else .55+.45*sin(6.9*t)
	var chased:bool=alert and b.fault(viewer,t)
	if retreat_line_mat:
		retreat_line_mat.emission=Color("fff0b4") if alert else Color("f9fcf5")
		retreat_line_mat.emission_energy_multiplier=(1.38 if quiet else 2.25) if alert else .92
	for j in 3:
		var lamp=beacon[j]
		lamp.visible=alert
		if not alert: continue
		if chased and j==0:
			lamp.position=b.spots[viewer.slot]+Vector3(0.,2.32,0.)
			lamp.omni_range=11.5
			lamp.light_energy=(1.15 if quiet else 3.8)*flicker
		else:
			var offset:float=(j-1.5)*9.6 if chased else (j-1)*5.8
			lamp.position=viewer.p+Vector3(offset,viewer.alt+2.38,1.02)
			lamp.omni_range=10.
			lamp.light_energy=(.91 if quiet else 3.25)*flicker
		lamp.light_color=Color("ffbf80" if lighting.cotton else "ff301d")
	if alert: paint.set_shader_parameter("signal_tint",Color("ff6353")*(.61+.59*flicker))
	if b.phase==S.LEAVE and not dismissed:
		dismissed=true
		strike(4)
	var a=viewer
	var stop=1. if sig==S.STOP else .26 if sig==3 else 0.
	roster.advance(r,b,dt,quiet,lighting.cotton)
	var mode=S.ev_kind(b.event(a,t))
	var stress=1.52 if mode==S.RUSH else 1.23 if alert else stop
	tension=move_toward(tension,stress,dt*(1.53 if quiet else 4.17))
	lighting.alarm=minf(tension,1.)*(.184 if quiet else .613)
	paint.set_shader_parameter("hush",minf(1.,tension))
	sky_mat.set_shader_parameter("tension",clampf(tension,0.,1.))
	var base_amb=.37 if lighting.cotton else (.248 if sig==S.STOP else .272 if sig==3 else .286)
	env.ambient_light_energy=base_amb
	env.tonemap_exposure=lighting.brightness*(1.-tension*(.023 if quiet else .088))
	look_back(r,sig,t,dt)
	return tension*(.105 if quiet else .413)

