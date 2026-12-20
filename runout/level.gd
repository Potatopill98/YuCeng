extends "res://runout/breach/geometry.gd"
# Stage adapter for office/game.gd. Inherit only independently tested geometry.
# Do not instantiate the prototype's world controller, camera or input.
const Rules=preload("res://runout/service.gd")
const AudioPass=preload("res://audio/breach_audio.gd")
const FoldSpan=preload("res://runout/breach/fold_span.gd")
const ArtPath="res://art/breach_pass.gd"
const StoryPrinter=preload("res://lore/receipt_printer.gd")
var exit_printer
var lighting=preload("res://office/lighting.gd").new()
var ambient
var hold:Node3D
var hold_hit:CollisionShape3D
var receipt:Label3D
var audio_pass
var art_pass
var plant
var machinery
var choreography
var fold_cut
var return_case_cut
var inspection_deck
var deck_voice:AudioStreamPlayer3D
var deck_keeper_clip:AudioStreamWAV
var deck_shear_clip:AudioStreamWAV
var deck_cue_epoch:=-1.
var deck_cue_bits:=0
var fold_warn_at:=-1.
var dread
var audio_breach=-1.
var audio_speed=0.
var sound_paused=false
var event_trace=[]
var state=0
var timer=-1.
var best=0.
var chase=-10.
var live_started=-1.
var local_flaps=[-1.,-1.,-1.,-1.,-1.]
var played_end=false
var last_pos=Vector3.ZERO

func build(source,allow_offline_cut:bool=false):
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	lighting.cotton=source.lighting.cotton
	stage=self
	var ready_art:bool=ResourceLoader.exists(ArtPath) and not "--breach-greybox" in OS.get_cmdline_user_args()
	use_pbr_art=ready_art
	use_fold_span=ready_art and allow_offline_cut
	use_return_case=ready_art and allow_offline_cut
	# A0/LAN/Internet do not load or instantiate the offline mechanism.
	if ready_art and allow_offline_cut:
		var module_path:="res://runout/breach/inspection_deck.gd"
		if ResourceLoader.exists(module_path,"Script"):
			var deck_script:=load(module_path) as Script
			if is_instance_valid(deck_script) and deck_script.can_instantiate():
				inspection_deck=deck_script.new()
	use_inspection_deck=is_instance_valid(inspection_deck)
	track.setup()
	if use_fold_span: FoldSpan.add_deck(track)
	world()
	colliders.name="BreachCollision"
	build_map()
	# A real initial boundary prevents pre-running the course before anyone
	# has examined the case. It clears at the same host time for every seat.
	hold=root3(self,Vector3(0.,0.,-12.16))
	var stop_body=StaticBody3D.new()
	hold.add_child(stop_body)
	hold_hit=CollisionShape3D.new()
	hold_hit.shape=BoxShape3D.new()
	hold_hit.shape.size=Vector3(4.96,3.6,.22)
	hold_hit.position.y=1.8
	stop_body.add_child(hold_hit)
	pbr.box(hold,Vector3.UP*1.745,Vector3(4.94,3.49,.22),"404b4c",2)
	pbr.box(hold,Vector3(0.,1.1,.135),Vector3(4.86,.16,.06),"ffa632",1,.55)
	receipt=label(self,track.at(track.total-2.1)+Vector3(-1.4,1.63,-1.8),
		"23:58    /    去向未填",.0034,"efe0ae",true)
	receipt.visible=false
	var face_point=track.at(track.total)+Vector3(.81,1.20,-.33)
	exit_printer=StoryPrinter.install(self,face_point,0.,heavy,"23:58","EvacuationReceipt")
	# The shared controller requires these ambient and pulse anchors even
	# when the authored mix owns all running beds. Keep them soundless.
	ambient=AudioStreamPlayer.new()
	ambient.name="SharedPauseAnchor"
	add_child(ambient)
	audio_pass=AudioPass.new()
	audio_pass.name="BreachSound"
	add_child(audio_pass)
	if ready_art:
		art_pass=load(ArtPath).mount(self)
		real_world=preload("res://runout/breach/real_world.gd").new()
		add_child(real_world)
		real_world.upgrade_world(self)
		real_world.install_lens(self)
		plant=preload("res://runout/plant.gd").new()
		add_child(plant)
		plant.build(self)
		plant.drive(0.)
		machinery=preload("res://runout/machinery.gd").new()
		add_child(machinery)
		machinery.build(self)
		machinery.drive(Rules.new(),0.)
		choreography=preload("res://runout/breach/choreography.gd").new()
		add_child(choreography)
		choreography.build(self)
		var details=preload("res://runout/breach/finishes.gd")
		for section in ceili(track.total/40.):
			details.new(self,self,"BackupLamps"+str(section)).circuits(self,section)
		details.new(self,self,"DispatchShutter").dispatch(self)
		details.new(self,exit_printer,"TerminalCase").terminal()
		if use_fold_span:
			fold_cut=FoldSpan.new()
			add_child(fold_cut)
			fold_cut.install(self)
		if use_return_case:
			return_case_cut=ReturnCase.new()
			add_child(return_case_cut)
			return_case_cut.attach_to(self)
		if use_inspection_deck:
			add_child(inspection_deck)
			inspection_deck.install(self)
			# Never even load these assets in the old layout (including A0).
			if not audio_pass.disabled:
				deck_keeper_clip=load("res://runout/breach/audio/inspection_keeper.tres") as AudioStreamWAV
				deck_shear_clip=load("res://runout/breach/audio/inspection_shear.tres") as AudioStreamWAV
				if is_instance_valid(deck_keeper_clip) and is_instance_valid(deck_shear_clip):
					deck_voice=audio_pass.point("InspectionSupportS218",5.9,23.,-13.2)
		dread=preload("res://runout/dread.gd").new()
		add_child(dread)
		dread.build(self)
	# Only the shared office camera has presence in this stage. The optionally
	# ported presentation modules cannot own this stage's input or simulation.
	print("BREACH STAGE ",track.total," m / ",track.spurs.size()," blind lanes / ",colliders.get_child_count()," fixed shapes")

func dress(on):
	lighting.cotton=on
	if choreography:
		choreography.plush.dress(choreography,on)
		if on and not choreography.capture_rig.is_empty():choreography.capture_rig.root.hide()
	if dread:
		audio_pass.cotton=on
		if on and dread.music:
			for p in dread.stems: p.stop()
			dread.music.stop()
			dread.cue.stop()
			dread.valve.stop()
			audio_pass.behind.stop()
			audio_pass.front.stop()
			if choreography:
				if choreography.voice_a: choreography.voice_a.stop()
				if choreography.voice_b: choreography.voice_b.stop()
				if choreography.thunder_player: choreography.thunder_player.stop()
				if choreography.siren_player: choreography.siren_player.stop()
				if choreography.heart_player: choreography.heart_player.stop()
				if choreography.scare_player: choreography.scare_player.stop()
			if real_world and real_world.lens_rect:
				real_world.lens_rect.visible=false

func sound(key,pos=null,vol=-8.,loop=false):
	if key=="pulse" and loop:
		var anchor=AudioStreamPlayer.new()
		anchor.name="SharedPulseAnchor"
		add_child(anchor)
		return anchor
	var node=super.sound(key,pos,vol,loop)
	if not loop and DisplayServer.get_name()=="headless": node.queue_free()
	return node

func apply_authored_doors(rule,clock,authority=true,fold_clock=-1.):
	state=rule.phase
	if plant: plant.drive(rule.front)
	if machinery: machinery.drive(rule,clock)
	if choreography and rule.phase==Rules.WAIT and not choreography.fired.is_empty():
		choreography.reset_round()
	var elapsed=rule.age(clock)
	var locked=elapsed<.34
	if hold_hit.disabled==locked: hold_hit.set_deferred("disabled",not locked)
	hold.position.y=3.9*smoothstep(0.,.34,elapsed)
	hold.visible=elapsed<.34
	for i in flaps.size():
		var gate=flaps[i]
		var t=rule.flap_at[i]
		if gate.has("fold"):
			if fold_cut: fold_cut.drive(t,maxf(clock,fold_clock),authority)
			continue
		if gate.has("return_case"):
			if return_case_cut: return_case_cut.drive(t,maxf(clock,fold_clock),authority)
			continue
		if gate.has("inspection_deck"):
			if inspection_deck: inspection_deck.drive(t,clock,authority)
			continue
		var f=0. if t<0. else smoothstep(0.,.63,maxf(0.,clock-t))
		gate.pivot.rotation.y=gate.side*1.54*f

func update_runout(g,dt):
	var r=g.game
	var rule=r.runout
	if not rule or not r.peers.has(r.me): return 0.
	var a=r.peers[r.me]
	if not r.host:
		var clock:float=r.time_passed
		# LAN reliable progress can update the geometry row ahead of the
		# regular motion clock (the old .524m proof mismatch). No guest
		# collision owns the room.
		if (use_fold_span or use_return_case) and r.internet==null:
			clock=maxf(clock,r.runout_received_clock)
		apply_authored_doors(rule,r.time_passed,false,clock)
	state=rule.phase
	timer=rule.age(r.time_passed)
	if live_started!=rule.opened:
		live_started=rule.opened
		best=0.
	best=maxf(best,track.nearest(a.p).x)
	env.ambient_light_energy=.55*lighting.brightness
	chase=rule.chase
	pane.visible=state==Rules.WAIT
	receipt.visible=rule.finished(a)
	exit_printer.set_checked(receipt.visible,lighting.reduced or lighting.cotton,
		rule.end_at>=0. and r.time_passed-rule.end_at>1.0)
	sync_receipt_ink()
	hunter.visible=state in [Rules.FLEE,Rules.LOST] and timer>=Rules.APPEAR and rule.in_party(a) and not rule.finished(a)
	# Replicated host positions, at most a few frames of smoothing for guests.
	hunter.position=rule.hunter if r.host or state!=Rules.FLEE else hunter.position.lerp(rule.hunter,minf(1.,dt*28.))
	hunter.rotation.y=rule.yaw
	if lighting.reduced or lighting.cotton: hunter.rotation.z=0.
	else: hunter.rotation.z=sin(timer*13.)*.041 if hunter.visible else 0.
	for i in chips.size():
		var shard=chips[i]
		shard.visible=state!=Rules.WAIT and timer>=0. and timer<.64 and not lighting.reduced
		if shard.visible:
			var k=float(i)
			shard.position=Vector3((fmod(k*1.19,1.)-.5)*5.*timer,
				1.9+float(i%4)*.24+1.8*timer-5.*timer*timer,
				.6+(1.8+fmod(k*.87,1.)*2.)*timer)
			shard.rotation=Vector3(2.9,3.6,1.7)*timer
	var close_gap:float=rule.hunter.distance_to(a.p+Vector3.UP*a.alt) if hunter.visible else 30.
	if choreography:
		var here_d:float=track.nearest(a.p).x
		choreography.drive(rule,r.time_passed,here_d,a.p+Vector3.UP*a.alt,close_gap,dt,g.cam)
		if state==Rules.FLEE and rule.in_party(a) and not rule.finished(a) and not lighting.reduced and not lighting.cotton:
			# Intense proximity footstep tremor when 047 closes within 12 m + structural trauma shake.
			var prox:float=(1.-smoothstep(2.2,12.0,close_gap))*.34*absf(sin(r.time_passed*13.0))
			var mag:float=choreography.trauma*choreography.trauma+prox
			if mag>.002 and g.cam:
				g.cam.rotate_object_local(Vector3.BACK,sin(r.time_passed*37.)*.038*mag)
				g.cam.rotate_object_local(Vector3.RIGHT,cos(r.time_passed*29.)*.022*mag)
				g.cam.position.y+=sin(r.time_passed*43.)*.028*mag
			if g.cam and absf(choreography.fov_kick)>.02:
				var base_fov:float=91. if a.fast else 81.
				g.cam.fov=lerpf(g.cam.fov,clampf(base_fov+choreography.fov_kick,78.,97.),minf(1.,dt*10.))
	if dread: dread.tick(g,rule,a,dt)
	if state!=Rules.FLEE or not hunter.visible: return 0.
	var intensity=1.-smoothstep(2.,17.,close_gap)
	return intensity*(.28 if lighting.cotton or lighting.reduced else .84)

func receipt_shot_active() -> bool:
	return is_instance_valid(exit_printer) and exit_printer.telling

func sync_receipt_ink():
	# Do not show the wide wall lettering ahead of the diegetic stamp.
	var ink=1. if exit_printer.legend.visible else 0.
	if receipt.modulate.a==ink: return
	receipt.modulate.a=ink
	receipt.outline_modulate.a=ink

func show_final_record(g,dt):
	sync_receipt_ink()
	if not receipt_shot_active(): return
	# Victory already owns input. Briefly see the in-world evidence before
	# the ledger draws; existing Enter/Escape actions remain available.
	var delta:Vector3=exit_printer.global_position-g.cam.global_position
	if delta.length_squared()<.015: return
	var towards:=Basis.looking_at(delta.normalized(),Vector3.UP)
	var speed=9. if lighting.reduced or lighting.cotton else 13.
	g.cam.basis=g.cam.basis.orthonormalized().slerp(towards,1.-exp(-speed*dt))
	g.lens.material.set_shader_parameter("danger",0.)

func audio_paused(on):
	if not audio_pass or audio_pass.disabled or sound_paused==on: return
	sound_paused=on
	for p in audio_pass.get_children():
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D: p.stream_paused=on
	audio_pass.set_process(not on)

func reset_mix(at):
	for p in audio_pass.get_children():
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D: p.stop()
	audio_pass.section=-1
	audio_pass.elapsed=0.
	audio_pass.next_ray=0.
	audio_pass.hush=0.
	audio_pass.armed=false
	audio_pass.chase_id=0
	audio_pass.heel_id=0
	audio_pass.next_heel=0.
	audio_pass.next_chase=0.
	audio_pass.occluded=false
	audio_pass.wall_occlusion=0.
	audio_pass.reset_fold_foley()
	fold_warn_at=-1.
	deck_cue_epoch=-1.
	deck_cue_bits=0
	if return_case_cut: return_case_cut.reset_round()
	if choreography: choreography.reset_round()
	audio_pass.enter_section(0)
	audio_breach=-1.
	played_end=false
	local_flaps=[-1.,-1.,-1.,-1.,-1.]
	audio_speed=0.
	last_pos=at
	if audio_pass.trace: event_trace.append(["reset",at])

func update_breach_audio(g,dt):
	var r=g.game
	if audio_pass.disabled or sound_paused or not r.peers.has(r.me): return
	audio_pass.cotton=lighting.cotton
	var b=r.runout
	var a=r.peers[r.me]
	var position=a.p+Vector3.UP*a.alt
	var now=r.time_passed
	var elapsed=b.age(now)
	if b.phase==Rules.WAIT:
		if audio_breach>=0.: reset_mix(position)
	elif audio_breach!=b.opened:
		audio_breach=b.opened
		last_pos=position
		if elapsed<1.3:
			var origin=subject.global_position+Vector3.UP*2.
			audio_pass.arm(origin)
			if audio_pass.trace: event_trace.append(["breach",b.opened,origin])
	for i in flaps.size():
		var t=b.flap_at[i]
		if flaps[i].has("fold"):
			var receipt_clock:float=maxf(now,r.runout_received_clock) if not r.host and r.internet==null else now
			_fold_cues(i,t,receipt_clock)
			continue
		if flaps[i].has("return_case"):
			var receipt_clock:float=maxf(now,r.runout_received_clock) if not r.host and r.internet==null else now
			if return_case_cut: return_case_cut.cues(t,receipt_clock)
			continue
		if flaps[i].has("inspection_deck") and is_instance_valid(deck_voice):
			if b.phase==Rules.FLEE and b.in_party(a) and not b.finished(a):
				_inspection_cues(t,now)
			continue
		if t<0. or local_flaps[i]>=0. or now-t<.561: continue
		local_flaps[i]=t
		if now-t<1.35:
			var origin=flaps[i].pivot.global_position+Vector3.UP*1.5
			audio_pass.door_slam(origin,i)
			if audio_pass.trace: event_trace.append(["gate",i,t,origin])
	var here:Vector3=track.nearest(a.p)
	var at:=here.x
	if machinery:
		machinery.cues(b,at,now)
		# Only change our existing heel bus cap; music, rear cues and ambient
		# samples all keep their old assets, mix and timing.
		var quiet:bool=b.phase==Rules.FLEE and b.in_party(a) and not b.finished(a) and Rules.damping_lane(track,a.p,here,a.air)
		if audio_pass.self_heel:
			var target:float=-26. if quiet else -14.
			audio_pass.self_heel.max_db=move_toward(audio_pass.self_heel.max_db,target,dt*108.)
	var zone=track.audio_band(at)
	var moved=Vector2(position.x-last_pos.x,position.z-last_pos.z).length()
	last_pos=position
	var ground=minf(8.,moved/maxf(dt,.001))
	if not r.host:
		# Remote motion updates arrive at 20 Hz; average over the packet
		# cadence rather than stamping alternately dead and above 8 m/s.
		audio_speed=lerpf(audio_speed,minf(29.,moved/maxf(dt,.001)),minf(1.,dt*15.))
		ground=minf(8.,audio_speed)
	if a.air or a.down or r.outcome!=r.PLAY or b.trapped(a,now) or moved>1.5: ground=0.
	var danger=b.phase==Rules.FLEE and b.in_party(a) and not b.finished(a) and elapsed>=Rules.APPEAR
	var finish=b.phase in [Rules.WON,Rules.LOST] or b.finished(a)
	if not played_end and finish:
		played_end=true
		audio_pass.end_mix(position,b.finished(a))
		if audio_pass.trace: event_trace.append(["exit" if b.finished(a) else "caught",now,position])
	if not played_end:
		var dotted:float=FoldSpan.routed_gap(track,at,position,b.chase,b.hunter) if use_fold_span and FoldSpan.is_local(at) else -1.
		audio_pass.update_mix(dt,zone,position,b.hunter,position.distance_to(b.hunter),ground,danger,ground,dotted)

func _inspection_cues(at:float,clock:float) -> void:
	if at<0. or clock<at:return
	if deck_cue_epoch!=at:
		deck_cue_epoch=at
		deck_cue_bits=0
	var age:=clock-at
	# The first source is the actual left moving keeper, not the safe
	# right boundary or an instruction to run toward a sound.
	if (deck_cue_bits&1)==0:
		if inspection_deck.released or age>.35:
			deck_cue_bits|=1
		else:
			var keeper:Node3D=inspection_deck.tell[0]
			if absf(keeper.rotation.z)>.12:
				deck_cue_bits|=1
				audio_pass.one(deck_voice,deck_keeper_clip,keeper.global_position,-25. if lighting.reduced else -21.3,1.)
				if audio_pass.trace: event_trace.append(["inspection-keeper",2,at,keeper.global_position])
	# A progressed clock alone cannot play the impact. The support must
	# actually be down, and a late observation cannot replay both stages.
	var seat:StaticBody3D=inspection_deck.support
	if (deck_cue_bits&2)==0 and inspection_deck.released and seat.collision_layer==0:
		deck_cue_bits|=2
		if age<inspection_deck.RELEASE+.30:
			var first:Node3D=inspection_deck.leaves[0]
			var second:Node3D=inspection_deck.leaves[1]
			var origin:=first.global_position.lerp(second.global_position,.5)
			audio_pass.one(deck_voice,deck_shear_clip,origin,-20.9 if lighting.reduced else -15.6,1.)
			if audio_pass.trace: event_trace.append(["inspection-shear",2,at,origin])

func _fold_cues(index:int,at:float,clock:float) -> void:
	if not fold_cut or at<0.: return
	var u:=clock-at
	if u<0.: return
	if fold_warn_at!=at:
		fold_warn_at=at
		# A joining or trailing listener does not replay the warning on top
		# of a finished impact. The wall pose remains a persistent cue.
		if u<.39:
			audio_pass.one(audio_pass.gate,audio_pass.get_clip("screed"),fold_cut.warning_at(),-19. if lighting.reduced else -15.,.83)
			if audio_pass.trace: event_trace.append(["fold-warning",index,at,fold_cut.warning_at()])
	if local_flaps[index]!=at and u>=FoldSpan.IMPACT:
		local_flaps[index]=at
		if u<FoldSpan.IMPACT+.64:
			audio_pass.one(audio_pass.gate,audio_pass.get_clip("ram"),fold_cut.impact_at(),-19. if lighting.reduced else -12.,.82)
			if audio_pass.trace: event_trace.append(["fold-impact",index,at,fold_cut.impact_at()])
# Every seat watches the same 047 close in, even after reaching the exit.
# The replicated hunter stays on the path. The shot only moves the render nodes.
func capture_scene(g,dt):
	var r=g.game
	var b=r.runout
	var age=maxf(0.,r.time_passed-b.end_at)
	var soft=lighting.reduced or lighting.cotton
	var actor=null
	var distance=INF
	for a in r.peers.values():
		var d=(a.p+Vector3.UP*a.alt).distance_to(b.hunter)
		if a.get("marked",false):
			actor=a
			break
		if b.in_party(a) and not b.finished(a) and d<distance:
			distance=d
			actor=a
	if actor==null: return
	var base=actor.p+Vector3.UP*actor.alt
	var dir=b.hunter-base
	dir.y=0.
	dir=dir.normalized() if dir.length()>.08 else Vector3.FORWARD
	var grab=smoothstep(.0,.71 if soft else .49,age)
	var fall=smoothstep(.42,1.12,age)
	var reach=2.06 if lighting.cotton else 2.13
	hunter.visible=true
	hunter.position=base+dir*lerpf(2.86,reach,grab)
	hunter.rotation=Vector3(.0 if lighting.cotton else .12*grab,atan2(-dir.x,-dir.z),.1*grab)
	if dread:
		dread.animate_clamps(age+5.,lighting.cotton)
		dread.mandible.rotation.x=.68*grab
		dread.spec.visible=true
		dread.spec.position=hunter.position+Vector3.UP*2.24-dir*1.23
		dread.spec.light_energy=2.9 if soft else 4.5
		dread.spec.light_color=Color("ffcf8e" if lighting.cotton else "f83f26")
	for model in g.avatars.values(): model.hide()
	g.cam.position=base+Vector3.UP*lerpf(1.59+.46*grab,.57,fall)
	g.cam.look_at(hunter.position+Vector3.UP*(1.96 if lighting.cotton else 2.94)+dir*(-.29 if lighting.cotton else -1.28))
	g.cam.rotate_object_local(Vector3.BACK,fall*(.088 if soft else .56))
	g.cam.fov=lerpf(80.,70. if soft else 63.,grab)
	g.lens.material.set_shader_parameter("danger",.17 if soft else .88)
	g.lens.material.set_shader_parameter("fade",smoothstep(.79,1.28,age))



