extends "res://airwell/bridge.gd"
## Isolated development LAN's chapter scene. This is the original Airwell scene
## runner plus a bounded, authenticated-input adapter. No sockets/menu/RPC here.
const CrewRule := preload("res://airwell/floodworks_rescue.gd")
const Wet := preload("res://airwell/floodworks_more_rules.gd")
const Body := preload("res://player/solo_motion_adapter.gd")
const Worker := preload("res://player/worker.gd")
const PeerContact := preload("res://office/peer_collision.gd")
const CREW_PINS := [
	{stand=Vector3(8.68,3.90,-27.63),boom=Vector3(8.73,4.40,-29.19),
		water=Vector3(8.73,-.855,-29.20),bank=Vector3(8.73,3.96,-27.91),range=12.2,basin=0},
	{stand=Vector3(11.53,7.25,-90.85),boom=Vector3(11.53,7.80,-92.77),
		water=Vector3(11.53,-.855,-92.78),bank=Vector3(11.53,7.30,-91.38),range=14.8,basin=1},
	{stand=Vector3(6.45,10.75,-155.85),boom=Vector3(6.47,11.28,-158.17),
		water=Vector3(6.47,-.855,-158.18),bank=Vector3(6.47,10.80,-156.75),range=16.0,basin=2},
	{stand=Vector3(-3.18,0,8.92),boom=Vector3(-3.18,.78,6.95),
		water=Vector3(-3.18,-.855,6.95),bank=Vector3(-3.18,.06,8.10),range=10.,basin=3},
	{stand=Vector3(3.18,0,8.92),boom=Vector3(3.18,.78,6.95),
		water=Vector3(3.18,-.855,6.95),bank=Vector3(3.18,.06,8.10),range=10.,basin=4},
	{stand=Vector3(-3.18,0,-4.13),boom=Vector3(-3.18,.78,-6.10),
		water=Vector3(-3.18,-.855,-6.10),bank=Vector3(-3.18,.06,-4.95),range=10.,basin=5},
	{stand=Vector3(3.18,0,-4.13),boom=Vector3(3.18,.78,-6.10),
		water=Vector3(3.18,-.855,-6.10),bank=Vector3(3.18,.06,-4.95),range=10.,basin=6},
]
var liferings:Array[Node3D]=[]
var cast_age:Array[float]=[]
const BTN_SPRINT:=1
const BTN_CROUCH:=2
const BTN_BRACE:=4
const BTN_LAMP:=8
const BTN_PULL:=16
const BTN_ASCEND:=32
const ACTION_WHEEL:=3
const ACTION_LADDER:=4
var crew:=CrewRule.new()
var peer_contacts:PeerContact
var peer_bodies:Dictionary={}
var hosts:=false
var net_motion=preload("res://player/network_motion.gd").new()
var sent_sequence:=0
var confirmed_mode:=-1

func sent_motion(sequence:int) -> void:
	sent_sequence=sequence

var local_seat:=0
var roster:Array[int]=[]
var round_epoch:=0
var configured:=false
var initialized:=false
var begun:=false
var front_modal:=false
var own_lamp:bool
var own_jump:=0
var own_held:=false
var local_sequence:=0
var local_actions:Array[Dictionary]=[]
var actors:Array=[]
var states:Array[Dictionary]=[]
var figures:Array=[]
var moves:Array[Dictionary]=[]
var masks:Array[bool]=[]
var received:Array=[]
var net_frame:Dictionary={}
var phase:=0
var draw_phase:=0.0
var caption:=""
var shared_wet:=Wet.new()
var signed_anchor_aim:=SphereShape3D.new()
var loop_ropes:Array[MeshInstance3D]=[]
var bank_props:Array[Node3D]=[]

func configure_dev(is_host:bool,local_slot:int,slots:Array,epoch:int) -> bool:
	if configured or slots.is_empty() or slots.size()>4 or local_slot<0 or local_slot>3 or epoch<=0:
		return false
	for s in slots:
		if not s is int or s<0 or s>3 or s in roster: return false
		roster.append(int(s))
	if not local_slot in roster: return false
	hosts=is_host
	local_seat=local_slot
	round_epoch=epoch
	configured=true
	if is_node_ready(): _create_crew()
	return true

func _ready() -> void:
	super._ready()
	own_lamp=uniforms.beam.visible
	if configured: _create_crew()

func no_rescuer_remaining() -> bool:
	return hosts and initialized and begun and phase<2 and crew.all_down()

func _create_crew() -> void:
	if initialized: return
	initialized=true
	var pins:Array[Dictionary]=[]
	for p in CREW_PINS: pins.append(p)
	if hosts and not crew.configure(pins,roster,round_epoch):
		initialized=false
		return
	if hosts: peer_contacts=PeerContact.new()
	signed_anchor_aim.radius=.095
	for s in 4:
		masks.append(false)
		received.append(null)
		states.append(_seat_state())
		moves.append({axis=Vector2.ZERO,yaw=0.0,pitch=0.0,buttons=0,jump_serial=0,seen=-10.})
		actors.append(null)
		figures.append(null)
		if s in roster:_mount_seat(s)
	_build_pins()

func _seat_state()->Dictionary:
	return {water=Wet.new(),in_works=false,falls=0,checkpoint=0,is_down=false,was_jump=0,death_code=0,connector_gen=1}

func _mount_seat(s:int):
	masks[s]=true
	states[s]=_seat_state()
	moves[s]={axis=Vector2.ZERO,yaw=0.0,pitch=0.0,buttons=0,jump_serial=0,seen=active_time}
	var spawn:=Vector3(-1.17+.78*s,0,11.18)
	if s==local_seat:actors[s]=player
	elif hosts:
		actors[s]=Body.new()
		add_child(actors[s])
	if actors[s]!=null:actors[s].spawn_at(spawn,true)
	if hosts:peer_bodies[s]=actors[s]
	if s!=local_seat:
		var figure:=Worker.new()
		add_child(figure)
		figure.construct(uniforms,s)
		figure.position=spawn
		figures[s]=figure

func sync_roster(slots:Array):
	if not initialized or not slots.has(local_seat):return
	for s in roster.duplicate():
		if slots.has(s):continue
		if hosts:lost_seat(s,false)
		peer_bodies.erase(s)
		for obj in [actors[s],figures[s]]:
			if is_instance_valid(obj):obj.queue_free()
		actors[s]=null
		figures[s]=null
		states[s]=_seat_state()
		masks[s]=false
		roster.erase(s)
	for s in slots:
		if s<0 or s>=4 or roster.has(s):continue
		if hosts and not crew.host_register_empty(s):continue
		roster.append(s)
		_mount_seat(s)
	roster.sort()

func begin_play() -> void:
	if not initialized or begun: return
	begun=true
	for s in roster:
		moves[s].seen=active_time

func anchor_count() -> int:
	return CREW_PINS.size()

func _build_pins() -> void:
	for i in CREW_PINS.size():
		var pin:Dictionary=CREW_PINS[i]
		var marker:=box(pin.stand+Vector3(.42,.29,.0),Vector3(.24,.59,.228),Color("#66765b"))
		bank_props.append(marker)
		var top:=box(pin.boom,Vector3(.16,.18,.196),Color("#837652"))
		bank_props.append(top)
		var post:=box(pin.stand+Vector3(.45,.19,.12),Vector3(.07,.38,1.03),Color("#b6a476"))
		post.rotation.x=.11
		bank_props.append(post)
		label_sign(pin.stand+Vector3(.33,.70,.09),"绞车 %02d"%(i+1),Color("#d7c494"),.0040)
		var rope:=box(Vector3.ZERO,Vector3(.026,1.0,.026),Color("#b19862"))
		rope.hide()
		loop_ropes.append(rope)
		var ring:=Node3D.new()
		add_child(ring)
		var mesh:=TorusMesh.new()
		mesh.inner_radius=.266
		mesh.outer_radius=.392
		mesh.rings=32
		mesh.ring_segments=10
		var buoy:=MeshInstance3D.new()
		buoy.mesh=mesh
		var enamel:=StandardMaterial3D.new()
		enamel.albedo_color=Color("#ec5226")
		enamel.roughness=.36
		enamel.emission_enabled=true
		enamel.emission=Color("#92250e")
		enamel.emission_energy_multiplier=.38
		buoy.material_override=enamel
		ring.add_child(buoy)
		for j in 4:
			var stripe:=box(Vector3.ZERO,Vector3(.116,.126,.137),Color("#f8e3af"),false,true)
			stripe.reparent(ring,false)
			stripe.rotation.y=j*PI*.5
			stripe.position=stripe.basis.z*.328
		liferings.append(ring)
		cast_age.append(0.)
		var base:Vector3=pin.stand+Vector3(.42,.51,0)
		var boom:Vector3=pin.boom-base
		var spar:=box(base+boom*.5,Vector3(.066,boom.length(),.066),Color("#857158"))
		spar.basis=Basis(Quaternion(Vector3.UP,boom.normalized()))
		ring.position=pin.boom+Vector3.UP*.19
		ring.rotation.x=PI*.5

func sample_local_input() -> Dictionary:
	keyboard.sample_ground_keyboard(not front_modal)
	var a:=keyboard.axis
	var buttons:=BTN_LAMP if own_lamp else 0
	if not front_modal:
		if a.is_zero_approx():a=controls.move_vector()
		if keyboard.fast or pad_sprint: buttons|=BTN_SPRINT
		if keyboard.sneak or pad_crouch: buttons|=BTN_CROUCH
		if controls.brace or Input.is_physical_key_pressed(KEY_ALT): buttons|=BTN_BRACE
		if own_held:buttons|=BTN_PULL
		if floodworks.pause_jump or Input.is_physical_key_pressed(KEY_SPACE):buttons|=BTN_ASCEND
	return {x=roundi(a.x*100.),z=roundi(a.y*100.),yaw_q=roundi(wrapf(yaw,-PI,PI)*10000.),
		pitch_q=roundi(clampf(pitch,-1.49,1.49)*10000.),buttons=buttons,jump_serial=own_jump}

func _focus_lost() -> void:
	if not configured: return
	shift.modal("pause")
	own_held=false
	local_actions.clear()
	floodworks.pursuit_audio.suspend()
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _input(event:InputEvent) -> void:
	if not configured or not initialized: return
	if shift.input(event):return
	if event is InputEventJoypadMotion:
		controls.axis(event.device,event.axis,event.axis_value)
		return
	if event is InputEventJoypadButton:
		if not controls.button(event.device,event.button_index,event.pressed):return
		match event.button_index:
			JOY_BUTTON_LEFT_STICK:pad_sprint=event.pressed
			JOY_BUTTON_RIGHT_STICK:pad_crouch=event.pressed
			JOY_BUTTON_A:
				floodworks.pause_jump=event.pressed
				if event.pressed:own_jump=(own_jump+1)&65535
			JOY_BUTTON_X:
				own_held=event.pressed
				if event.pressed:_choose_action()
			JOY_BUTTON_Y:
				if event.pressed:own_lamp=not own_lamp
			JOY_BUTTON_RIGHT_SHOULDER:
				if event.pressed:
					uniforms.shoulder=not uniforms.shoulder
					shift.remember()
		return
	if event is InputEventKey or (event is InputEventMouseMotion and event.relative.length_squared()>2.):controls.source_pad=false
	if event is InputEventMouseMotion and not front_modal:
		look(event.relative*float(shift.menu.prefs[4]))
	if not (event is InputEventKey) or event.echo: return
	var k:Key=event.physical_keycode
	if k==KEY_E: own_held=event.pressed and not front_modal
	if not event.pressed: return
	match k:
		KEY_F:
			if not front_modal: own_lamp=not own_lamp
		KEY_SPACE:
			if not front_modal: own_jump=(own_jump+1)&65535
		KEY_E:
			if not front_modal: _choose_action()

func _offer(op:int,anchor:int,target:int) -> void:
	if local_actions.size()>=4: return
	local_sequence=(local_sequence+1)&65535
	local_actions.append({op=op,anchor=anchor,target=target,seq=local_sequence})

func _choose_action() -> void:
	var state:Dictionary=states[local_seat]
	var mode:int=state.water.mode if hosts else int(net_frame.get("players",[{}, {}, {}, {}])[local_seat].get("mode",0))
	if mode==Wet.Mode.SWIM:
		var law:Wet=state.water if hosts else shared_wet
		if aimed_ladder(player,yaw,pitch,law):_offer(ACTION_LADDER,-1,-1)
		return
	var at:Vector3=player.position
	var rescue:=_pin_action()
	if not rescue.is_empty():
		if rescue.op>=0: _offer(rescue.op,rescue.anchor,rescue.target)
		return
	var wheel:=near()
	if wheel>=0: _offer(ACTION_WHEEL,wheel,-1)
	elif Vector2(at.x-Wet.FINAL_SWITCH.x,at.z-Wet.FINAL_SWITCH.z).length()<1.19 and aimed(player,yaw,pitch,2): _offer(ACTION_WHEEL,2,-1)

func _pin_action() -> Dictionary:
	var row:Array=crew.public_row() if hosts else net_frame.get("rescue_row",[])
	if row.size()<7+CREW_PINS.size(): return {}
	if hosts:
		if not crew.live(local_seat) or not _dry_floor(player):return {}
	else:
		# The guest's body is interpolated, not a simulated floor authority.
		# Use its existing replicated pose, never add private fields to the packet.
		var own=received[local_seat]
		if own==null or (int(own.flags)&3)!=3 or own.mode!=Wet.Mode.LAND or player.gait.air:return {}
	var at:Vector3=player.position
	for i in CREW_PINS.size():
		var pin:Dictionary=CREW_PINS[i]
		if at.distance_to(pin.stand)>.93:continue
		var linked:int=row[7+i][1]
		if linked>=0:
			if _rescue_phase(linked)==CrewRule.Casualty.ON_BANK:
				var bank:=_rescue_body(row,linked)
				if CrewRule.at_casualty(at,yaw,bank) and CrewRule.help_clear(at,bank,_clear_line):
					return {op=CrewRule.Aid.HELP,anchor=i,target=linked}
			elif row[7+i][0]==local_seat and CrewRule.at_winch(at,yaw,pin):
				return {op=-1,anchor=i,target=linked}
			continue
		if not CrewRule.at_winch(at,yaw,pin):continue
		for seat in roster:
			if _rescue_phase(seat)!=CrewRule.Casualty.ADRIFT:continue
			var pos:=_rescue_body(row,seat)
			if shared_wet.basin(pos)==pin.basin and CrewRule.rope_clear(pin,pos,_clear_line):
				return {op=CrewRule.Aid.THROW,anchor=i,target=seat}
	return {}

func _rescue_body(row:Array,seat:int) -> Vector3:
	if hosts:return crew.seats[seat].body
	var data:Array=row[seat+3]
	return Vector3(data[5],data[6],data[7])*.01

func poll_local_action() -> Dictionary:
	return {} if local_actions.is_empty() else local_actions.pop_front()

func _rescue_phase(s:int) -> int:
	if hosts: return int(crew.seats[s].phase)
	var data:Array=net_frame.get("rescue_row",[])
	return int(data[s+3][2]) if data.size()>=7 else CrewRule.Casualty.ON_DUTY

func submit_intent(slot:int,control:Dictionary) -> void:
	if not initialized or not hosts or slot<0 or slot>=4 or not masks[slot] or not crew.seats[slot].connected:
		return
	var axis=control.get("axis",null)
	var heading:float=float(control.get("yaw",0.0))
	var look_pitch:float=float(control.get("pitch",0.0))
	if not axis is Vector2 or not axis.is_finite() or not is_finite(heading) or not is_finite(look_pitch):
		return
	moves[slot]={axis=axis.limit_length(),yaw=wrapf(heading,-PI,PI),pitch=clampf(look_pitch,-1.49,1.49),
		seq=int(control.get("seq",0)),buttons=int(control.get("buttons",0))&63,jump_serial=int(control.get("jump_serial",0))&65535,seen=active_time}

func _apply_local() -> void:
	var c:=sample_local_input()
	submit_intent(local_seat,{axis=Vector2(c.x,c.z)*.01,yaw=float(c.yaw_q)*.0001,pitch=float(c.pitch_q)*.0001,buttons=c.buttons,jump_serial=c.jump_serial})
	while not local_actions.is_empty():
		var next:=poll_local_action()
		submit_action(local_seat,next.op,next.anchor,next.target,next.seq)

func submit_action(slot:int,op:int,anchor:int,target:int,seq:int) -> int:
	if not initialized or not begun or not hosts or slot<0 or slot>=4 or actors[slot]==null or not crew.live(slot):
		return CrewRule.Reply.WRONG_SEAT
	var actor:CharacterBody3D=actors[slot]
	var st:=states[slot]
	if op==ACTION_LADDER:
		if not aimed_ladder(actor,moves[slot].yaw,moves[slot].pitch,st.water):return CrewRule.Reply.REACH
		if not st.water.latch_ladder(actor.position,float(moves[slot].yaw)): return CrewRule.Reply.REACH
		_drop_peer_contact(slot)
		return CrewRule.Reply.OK
	if op==ACTION_WHEEL:
		if anchor<0 or anchor>2 or not aimed(actor,moves[slot].yaw,moves[slot].pitch,anchor):return CrewRule.Reply.REACH
		if anchor==2 and st.in_works:
			if st.water.release_gate(actor.position,_dry_floor(actor)):
				shared_wet.gate=true
				return CrewRule.Reply.OK
			return CrewRule.Reply.REACH
		if anchor<0 or anchor>=VENTS.size(): return CrewRule.Reply.INVALID
		if not _dry_floor(actor) or actor.position.distance_to(VENTS[anchor])>1.65: return CrewRule.Reply.REACH
		if not flow.accept(anchor): return CrewRule.Reply.INVALID
		wheel_motion[anchor]=create_tween()
		wheel_motion[anchor].tween_property(wheels[anchor],"rotation:z",PI*.86,.52)
		state_lamps[anchor].albedo_color=Color("#a9cfa0")
		foley.hit(foley.Cue.REVERSE if anchor==0 else foley.Cue.STOP,wheels[anchor].position,active_time)
		if anchor==1:shutdown.begin()
		return CrewRule.Reply.OK
	return crew.action(slot,op,anchor,target,seq,round_epoch,_clear_line)

func lost_seat(slot:int,temporary:bool) -> void:
	if not initialized or not hosts or slot<0 or slot>=4 or not crew.seated(slot):return
	moves[slot].axis=Vector2.ZERO
	moves[slot].buttons=0
	moves[slot].seen=-10.0
	crew.connected(slot,false,temporary)
	_drop_peer_contact(slot)
	if not temporary: masks[slot]=false

func _dry_floor(actor) -> bool:
	# Use Motion's authored-floor result as well as Godot's raw flag.
	# A capsule head (or a climb/swim pose) is not a safe bank or valve ledge.
	return actor.is_on_floor() and not actor.gait.air

func _already_extracted(actor) -> bool:
	return shared_wet.gate and shared_wet.gate_age>=1.34 and actor.position.z<Wet.FINAL_EXIT_Z and _dry_floor(actor)

func _drop_peer_contact(slot:int) -> void:
	if peer_contacts!=null and peer_bodies.has(slot):
		peer_contacts.remove_member(slot,peer_bodies[slot])

func _prepare_peer_contacts() -> void:
	var eligible:Dictionary={}
	for s in roster:
		var actor=peer_bodies.get(s)
		if not is_instance_valid(actor) or not crew.live(s): continue
		var row:=states[s]
		if phase>=2 or row.is_down or row.water.mode in [Wet.Mode.CLIMB,Wet.Mode.DOWN]: continue
		# Entering the actual finished area must not seal its throat for the rest.
		# Crossing back re-arms valid contact on the next step.
		if _already_extracted(actor): continue
		eligible[s]=row
	peer_contacts.prepare(peer_bodies,eligible)

func _record_peer_contacts() -> void:
	# A scripted reset, extraction or ladder move that suspended contact must
	# remain an arrival next step; don't replace its last pose with the warp.
	var ordinary:Dictionary={}
	for s in peer_bodies:
		var actor:CharacterBody3D=peer_bodies[s]
		if is_instance_valid(actor) and actor.collision_layer&PeerContact.PEER_LAYER: ordinary[s]=actor
	peer_contacts.record_motion(ordinary)

func _clear_line(a:Vector3,b:Vector3) -> bool:
	var excluded:Array[RID]=[]
	for actor in actors:
		if is_instance_valid(actor):excluded.push_back(actor.get_rid())
	var q:=PhysicsRayQueryParameters3D.create(a,b,1,excluded)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _wet(x:int,p:Vector3) -> bool:
	return shared_wet.basin(p)==x and absf(p.y-Wet.WATER_Y)<.24

func _sweep(_slot:int,p:Vector3,q:Vector3,_lifting:bool) -> Vector3:
	if p.distance_squared_to(q)<.000001: return p
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=signed_anchor_aim
	query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.17)
	query.motion=q-p
	query.collision_mask=1
	var excluded:Array[RID]=[]
	for actor in actors:
		if is_instance_valid(actor):excluded.push_back(actor.get_rid())
	query.exclude=excluded
	var fraction:=get_world_3d().direct_space_state.cast_motion(query)
	return p.lerp(q,clampf(fraction[0],.0,1.0)) if fraction.size()==2 else p

func _advance_old(dt:float) -> void:
	flow.update(dt)
	shutdown.spin_down(dt,uniforms)
	foley.drive(dt,flow,not flow.valve_state[1])
	update_fans(dt)
	if flow.open() and door_phase<1.0:
		door_phase=move_toward(door_phase,1.0,dt)
		door.position.y=lerpf(1.37,4.21,smoothstep(0.0,1.0,door_phase))
	foley.reveal_return_bank(dt,door_phase)

func _old_step(slot:int,dt:float,actor,cmd:Dictionary,jump:bool) -> void:
	var row:=states[slot]
	var axis:Vector2=cmd.axis
	var brace:bool=bool(cmd.buttons&BTN_BRACE) and _dry_floor(actor) and flow.exposed(actor.position)
	var push:float=0.0 if not flow.exposed(actor.position) else flow.sample(actor.position.z)*(.12 if brace else 1.0)
	var applied:=Vector3(push,0,0)
	if brace: applied+=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,float(cmd.yaw))*1.48
	actor.drive(dt,Vector2.ZERO if brace else axis,cmd.yaw,cmd.pitch,bool(cmd.buttons&BTN_LAMP),
		bool(cmd.buttons&BTN_SPRINT) and not brace,bool(cmd.buttons&BTN_CROUCH),jump and not brace,applied,axis.length())
	if not hosts:return
	if _dry_floor(actor) and absf(actor.position.x)<4.01:
		if actor.position.z < -13.18: row.checkpoint=2
		elif actor.position.z > -5.13 and actor.position.z < -.08: row.checkpoint=maxi(int(row.checkpoint),1)
	# Also recognize a seat already on a downstream span after a recovery.
	if flow.open() and ((actor.position.z< -22.46 and absf(actor.position.x)<1.22) or row.water.bridge(actor.position)):
		row.in_works=true
		if phase==0:
			phase=1
			stamp_exit()

func _new_step(slot:int,dt:float,actor,cmd:Dictionary,jump:bool) -> void:
	var row:=states[slot]
	var water=row.water
	var axis:Vector2=cmd.axis
	# One clock drives actual wind for every seat and all visible strips.
	# Wet exposure, threats, and climb timing remain private per avatar.
	water.time=shared_wet.time
	water.bypass=shared_wet.bypass
	water.gate=shared_wet.gate
	water.gate_age=shared_wet.gate_age
	if water.mode==Wet.Mode.LAND and water.in_water(actor.position):
		water.begin_wet(actor.position,cmd.yaw)
		actor.velocity=Vector3(actor.velocity.x*.58,clampf(actor.velocity.y,-3.4,.8),actor.velocity.z*.58)
		actor.cancel_intent()
	if water.mode==Wet.Mode.SWIM:
		actor.velocity=water.swim_velocity(actor.position,actor.velocity,axis,cmd.yaw,dt,bool(cmd.buttons&BTN_CROUCH),bool(cmd.buttons&BTN_ASCEND))
		actor.move_and_slide()
		actor.water_pose(cmd.yaw,cmd.pitch,bool(cmd.buttons&BTN_LAMP),axis.length_squared()>.04)
		if not hosts:return
		water.advance_threat(dt,actor.position)
		if water.mode==Wet.Mode.DOWN:
			if crew.drown(slot,water.current_basin,actor.position,_wet):
				row.is_down=true
				row.death_code=1
				row.falls+=1
			elif not crew.live(slot): row.is_down=true
			_drop_peer_contact(slot)
	elif water.mode==Wet.Mode.CLIMB:
		var next:Vector3=water.climb_goal(dt)
		actor.move_and_collide(next-actor.position)
		actor.velocity=Vector3.ZERO
		actor.water_pose(cmd.yaw,cmd.pitch,bool(cmd.buttons&BTN_LAMP),false)
		if water.climb_clear(actor.position):
			water.end_climb(true)
			actor.cancel_intent()
		elif water.climb_timeout():
			water.end_climb(false)
	elif water.mode==Wet.Mode.LAND:
		var brace:bool=bool(cmd.buttons&BTN_BRACE) and water.bridge(actor.position) and _dry_floor(actor)
		var force:=Vector3(water.dry_transport(dt,actor.position,bool(cmd.buttons&BTN_SPRINT) and axis.length_squared()>.10 and _dry_floor(actor) and actor.gait.stamina>.015,bool(cmd.buttons&BTN_CROUCH) or actor.gait.crouch>.43,brace),0,0)
		if hosts:
			water.sample_bypass(dt,actor.position,_dry_floor(actor))
			if water.bypass:shared_wet.bypass=true
		force.z=water.blowback(actor.position,bool(cmd.buttons&BTN_CROUCH) or actor.gait.crouch>.43,brace)
		if brace: force+=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,float(cmd.yaw))*1.48
		actor.drive(dt,Vector2.ZERO if brace else axis,cmd.yaw,cmd.pitch,bool(cmd.buttons&BTN_LAMP),
			bool(cmd.buttons&BTN_SPRINT) and not brace,bool(cmd.buttons&BTN_CROUCH),jump and not brace,force,axis.length())
		if not hosts:return
		water.at_safe_platform(actor.position,_dry_floor(actor))
		if actor.position.y< -6.0:
			# Out-of-world correction is not a free water death resurrection.
			_drop_peer_contact(slot)
			actor.spawn_at(water.recovery(),false)

func _physics_process(dt:float) -> void:
	if not initialized or not begun: return
	active_time+=dt
	if not front_modal:
		var pan:=controls.look_vector()
		if not pan.is_zero_approx():look(Vector2(pan.x*2.26,pan.y*1.89)*dt)
	if hosts:
		_apply_local()
		_advance_old(dt)
		shared_wet.run_clock(dt)
		# Resolve every authored rescue placement before enabling paired contacts;
		# the result does not depend on who happens to move first in the roster.
		for s in roster:
			var actor=actors[s]
			var row:=states[s]
			if actor!=null and row.is_down and crew.live(s):
				_drop_peer_contact(s)
				actor.spawn_at(crew.seats[s].body,true)
				row.water.respawn()
				row.is_down=false
		_prepare_peer_contacts()
		for s in roster:
			var actor=actors[s]
			var row:=states[s]
			var present:bool=crew.seats[s].connected and crew.seats[s].present
			if not present or actor==null: continue
			var cmd:=moves[s].duplicate()
			if active_time-float(cmd.seen)>.38:
				cmd.axis=Vector2.ZERO
				cmd.buttons&=BTN_LAMP
			var jump:bool=int(cmd.jump_serial)!=int(row.was_jump)
			row.was_jump=cmd.jump_serial
			row.motion_ack=cmd.get("seq",0)
			if not row.is_down:
				if row.in_works or row.water.mode!=Wet.Mode.LAND or row.water.in_water(actor.position): _new_step(s,dt,actor,cmd,jump)
				else: _old_step(s,dt,actor,cmd,jump)
				if _already_extracted(actor): _drop_peer_contact(s)
			crew.host_sample(s,actor.position,float(cmd.yaw),_dry_floor(actor),bool(cmd.buttons&BTN_PULL))
		_record_peer_contacts()
		crew.host_tick(dt,_clear_line,_wet,_sweep)
		for s in roster:
			if states[s].is_down and is_instance_valid(actors[s]):
				actors[s].position=crew.seats[s].body
		var reached:=0
		var required:=0
		for s in roster:
			if not bool(crew.seats[s].present and crew.seats[s].connected): continue
			required+=1
			if crew.live(s) and _already_extracted(actors[s]): reached+=1
		if required>=1 and required==roster.size() and reached==required and not crew.all_down():phase=2
		for s in roster: _draw_host(s,dt)
		_draw_ropes(crew.public_row())
		var visual=states[local_seat].water
		visual.time=shared_wet.time
		visual.bypass=shared_wet.bypass
		visual.gate=shared_wet.gate
		visual.gate_age=shared_wet.gate_age
		var own=states[local_seat]
		var audible:bool=phase<2 and not front_modal and not own.is_down and crew.live(local_seat)
		audible=audible and (visual.mode==Wet.Mode.SWIM or visual.mode==Wet.Mode.CLIMB)
		floodworks.pursuit_audio.drive(dt,audible,visual.mode==Wet.Mode.SWIM and visual.threat==Wet.Threat.CHASE,
			visual.monster,camera.global_position)
		floodworks.works.feedback(dt,visual,player.position,camera.global_position)
	else:
		net_motion.advance(dt)
		var transport=get_parent().get("internet")
		net_motion.monitor(self,transport.path if transport else preload("res://office/lan_stream.gd").label(multiplayer.multiplayer_peer))
		var sidecar:Array=net_frame.get("rescue_row",[])
		_draw_ropes(sidecar)
		var flags:int=int(net_frame.get("world_flags",0))
		var shutter_level:=clampf(float(net_frame.get("old_door_pct",255 if phase>0 else 0))/255.0,.0,1.0)
		var gate_level:=clampf(float(net_frame.get("exit_gate_pct",0))/255.0,.0,1.0)
		flow.clock=float(net_frame.get("flow_clock",flow.clock))
		for i in 2:
			if (flags&(1<<i))!=0 and not flow.valve_state[i]:
				wheel_motion[i]=create_tween()
				wheel_motion[i].tween_property(wheels[i],"rotation:z",PI*.86,.52)
				state_lamps[i].albedo_color=Color("#a9cfa0")
				if i==1: shutdown.begin()
		flow.valve_state[0]=bool(flags&1)
		flow.valve_state[1]=bool(flags&2)
		update_fans(dt)
		shutdown.spin_down(dt,uniforms)
		door.position.y=lerpf(1.37,4.21,smoothstep(.0,1.0,shutter_level))
		if not net_frame.is_empty():
			foley.drive_guest(dt,float(net_frame.get("flow_clock",0.0)),flow.valve_state[1],shutter_level)
		shared_wet.bypass=bool(flags&4)
		shared_wet.gate=gate_level>0.0
		shared_wet.gate_age=gate_level*1.35
		if net_frame.has("wind_clock"):
			shared_wet.time=float(net_frame.wind_clock)
		else:
			shared_wet.run_clock(dt)
		if received[local_seat] is Dictionary:
			var local:Dictionary=received[local_seat]
			shared_wet.mode=clampi(int(local.get("mode",0)),Wet.Mode.LAND,Wet.Mode.DOWN)
			var cp:=int(local.get("checkpoint",255))
			shared_wet.checkpoint=cp if cp<6 else -1
			shared_wet.furthest=maxi(shared_wet.furthest,shared_wet.checkpoint)
			shared_wet.current_basin=shared_wet.basin(player.position)
			shared_wet.pocket_index=shared_wet.cover(player.position)
			shared_wet.threat=clampi(int(local.get("wet_threat",0)),Wet.Threat.CLEAR,Wet.Threat.CHASE)
			var pursuer=local.get("pursuer",null)
			if pursuer is Vector3 and pursuer.is_finite():shared_wet.monster=pursuer
		for s in roster:_draw_guest(s,dt)
		sent_sequence=0
		floodworks.pursuit_audio.tick_guest(dt,Time.get_ticks_msec(),phase<2 and not front_modal,camera.global_position)
		floodworks.works.feedback(dt,shared_wet,player.position,camera.global_position)
	if phase>=2:
		hud.text="同队撤离"
	elif front_modal:
		hud.text="菜单已开 · 房间不会暂停"
	elif phase==0 and not flow.valve_state[0]:
		hud.text="沿正桥找 01 换向轮 · 按 E"
	elif phase==0 and not flow.valve_state[1]:
		hud.text="01 已换向 · 沿正桥找 02 停机轮 · 按 E"
	elif phase==0:
		hud.text="风机已停 · 从正桥尽头的人员清退口进厂区"
	else:
		hud.text="检修组 · E 手轮 / 攀梯 / 岸边绞车"

	_show_crew(states[local_seat].water if hosts else shared_wet,dt)

var contact_age:=-1.0

func _show_crew(law:Wet,dt:float) -> void:
	# Cosmetic contact only. A rescue or a round end remains host-owned.
	var contact=floodworks.capture_contact
	if law.mode==Wet.Mode.DOWN and phase<2:
		if contact_age<0.0:
			contact.begin(camera,player.global_position,law.monster,yaw,_view_comfort)
			contact_age=0.
		contact_age+=dt
		if contact_age<Wet.DOWN_DURATION:
			contact.pose(contact_age,camera,player.global_position,uniforms.hands,uniforms.shoulder)
		elif contact.active:
			contact.clear()
	else:
		if contact.active: contact.clear()
		contact_age=-1.
	if phase>=2 or front_modal:
		shift.status()
		live_hud.present_live({})
		return
	var inside:bool=states[local_seat].in_works if hosts else (law.checkpoint>=0 or player.position.z< -22.46)
	var action:=""
	var tip:=""
	var en:bool=local_words.english
	var i:=near()
	match law.mode:
		Wet.Mode.DOWN:
			tip="Waiting for your crew" if en else "等待队友用绞车救援"
		Wet.Mode.CLIMB:
			tip="Climbing" if en else "正在攀梯"
		Wet.Mode.SWIM:
			if aimed_ladder(player,yaw,pitch,law):action="Climb out" if en else "抓梯上岸"
			if law.pocket_index>=0:tip="Under cover" if en else "护格挡住了它"
			elif law.threat==Wet.Threat.CHASE:tip="It is closing" if en else "它正在逼近"
			elif law.feed_at(player.position)>=0 and action=="":
				tip=("Dive along arrows" if en else "下潜顺流游向梯灯") if player.position.y>Wet.FLOW_DEPTH else ("Surface at ladder" if en else "接近梯灯时上浮")
			elif law.threat==Wet.Threat.WARNING:tip="Movement below" if en else "水下有动静"
		Wet.Mode.LAND:
			if i>=0 and not flow.valve_state[i] and (i==0 or flow.valve_state[0]):
				action="Turn wheel" if en else "转动手轮"
			elif law.switch_available(player.position,not hosts or _dry_floor(player)) and aimed(player,yaw,pitch,2):
				action="Open exhaust" if en else "打开泄压轮"
			else:
				var rescue:Dictionary=_pin_action()
				if not rescue.is_empty():
					if rescue.op==CrewRule.Aid.HELP:action="Help up" if en else "扶起队友"
					elif rescue.op==CrewRule.Aid.THROW:action="Throw ring and hold to reel" if en else "抛救生圈，按住收绳"
					else:action="Hold to reel in" if en else "按住绞车收绳"
				elif law.gate and player.position.z<Wet.FINAL_EXIT_Z:
					tip="Waiting for everyone" if en else "等待队友撤离"
	Duty.show_status(self,law,inside,action,tip)

func _exit_tree() -> void:
	if peer_contacts!=null: peer_contacts.clear(peer_bodies)

func _draw_host(s:int,dt:float) -> void:
	var actor:CharacterBody3D=actors[s]
	if not is_instance_valid(actor): return
	var st:=states[s]
	var p:Vector3=crew.seats[s].body if st.is_down else actor.position
	var body:Node3D=figures[s]
	if s==local_seat:
		uniforms.visible_torch=own_lamp
		present_character(dt,st.water.mode==Wet.Mode.LAND,1.0 if actor.moving else 0.0,st.water.mode)
	elif is_instance_valid(body):
		body.visible=masks[s]
		body.position=p
		body.rotation.y=float(moves[s].yaw)+PI
		body.beam_light.visible=bool(moves[s].buttons&BTN_LAMP) and not st.is_down
		body.set_water_pose(st.water.mode,Wet.WATER_Y)
		body.animate(dt,uniforms,bool(st.is_down),bool(actor.gait.fast),float(moves[s].pitch),float(actor.gait.crouch),not _dry_floor(actor))

# Reuse the host's intake/bridge/swim movement on a private water state.
# The rescue rope, ladders, valve outcomes and attacks stay authoritative.
func _predict_guest(st:Dictionary,dt:float) -> bool:
	var row:Dictionary=states[local_seat]
	var water:Wet=row.water
	var mode:=int(st.mode)
	if phase>=2 or mode not in [Wet.Mode.LAND,Wet.Mode.SWIM] or (int(st.flags)&3)!=3 or net_motion.stalled:
		net_motion.reset_local()
		confirmed_mode=-1
		row.was_jump=own_jump
		return false
	if mode!=confirmed_mode:
		if mode!=Wet.Mode.SWIM or water.mode!=Wet.Mode.SWIM:
			net_motion.reset_local()
		confirmed_mode=mode
	net_motion.confirm(int(net_frame.get("ack",0)),st.p,mode==Wet.Mode.SWIM)
	if net_motion.missing_echo():
		net_motion.clear_contacts()
		net_motion.remember(sent_sequence,st.p)
		return false
	if net_motion.needs_anchor():
		player.spawn_at(net_motion.anchor(),false)
		player.velocity=st.get("v",Vector3.ZERO)
		water.mode=mode
		water.entry_age=0. if mode==Wet.Mode.SWIM and player.position.y>Wet.FLOAT_Y-.4 else 1.
		water.slippage=0.
		row.was_jump=own_jump
	var blockers:Dictionary={}
	for seat in roster:
		if seat==local_seat:continue
		var other=received[seat]
		if (int(other.flags)&3)!=3 or other.mode in [Wet.Mode.CLIMB,Wet.Mode.DOWN]:continue
		if shared_wet.gate and other.p.z<Wet.FINAL_EXIT_Z:continue
		blockers[seat]=[other.p,float(other.crouch_pct)/255.]
	net_motion.obstacles(player,local_seat,blockers)
	net_motion.adjust(player,dt)
	var input:=sample_local_input()
	var cmd:={axis=Vector2(input.x,input.z).limit_length(100.)*.01,yaw=yaw,pitch=pitch,buttons=int(input.buttons)}
	var jump:bool=own_jump!=row.was_jump
	row.was_jump=own_jump
	row.in_works=int(st.get("checkpoint",255))<6 or player.position.z< -22.46
	if row.in_works or water.mode==Wet.Mode.SWIM or water.in_water(player.position):
		_new_step(local_seat,dt,player,cmd,jump)
	else:_old_step(local_seat,dt,player,cmd,jump)
	net_motion.remember(sent_sequence,player.position)
	return true

func _draw_guest(s:int,dt:float) -> void:
	if received[s]==null: return
	var st:Dictionary=received[s]
	var p:Vector3=st.p
	var figure:Node3D=figures[s]
	var velocity:Vector3=st.get("v",Vector3.ZERO)
	var speed:=Vector2(velocity.x,velocity.z).length()
	var air:bool=st.mode!=Wet.Mode.LAND or absf(velocity.y)>.2
	var fast:bool=st.mode==Wet.Mode.LAND and speed>3.8 and st.crouch_pct<60
	if s==local_seat:
		if _predict_guest(st,dt):
			uniforms.visible_torch=own_lamp
			var pose:int=states[s].water.mode
			present_character(dt,pose==Wet.Mode.LAND,1.0 if player.moving else 0.0,pose)
			return
		player.position=p if player.position.distance_to(p)>1.55 else player.position.lerp(p,1.0-exp(-16.0*dt))
		uniforms.visible_torch=own_lamp
		player.gait.air=air
		player.gait.fast=fast
		player.gait.crouch=float(st.crouch_pct)/255.0
		player.moving=speed>.12
		present_character(dt,st.mode==Wet.Mode.LAND,1.0 if player.moving else 0.0,st.mode)
	elif is_instance_valid(figure):
		figure.visible=bool(int(st.flags)&1)
		figure.position=net_motion.sample(s,p)
		figure.rotation.y=lerp_angle(figure.rotation.y,float(st.yaw_q)*.0001+PI,1.0-exp(-11.0*dt))
		figure.beam_light.visible=bool(int(st.flags)&4) and st.mode!=Wet.Mode.DOWN
		figure.set_water_pose(st.mode,Wet.WATER_Y)
		figure.animate(dt,uniforms,int(st.mode)==Wet.Mode.DOWN,fast,float(st.pitch_q)*.0001,float(st.crouch_pct)/255.0,air)

func _draw_ropes(row:Array) -> void:
	if row.size()<7+CREW_PINS.size(): return
	for i in loop_ropes.size():
		var rope:=loop_ropes[i]
		var ring:=liferings[i]
		var at:int=int(row[7+i][1])
		if at<0 or at>=4 or int(row[3+at][2]) in [CrewRule.Casualty.ON_BANK,CrewRule.Casualty.ON_DUTY]:
			rope.hide()
			cast_age[i]=0.
			ring.position=CREW_PINS[i].boom+Vector3.UP*.19
			ring.rotation.x=PI*.5
			continue
		var b:Vector3=Vector3(row[3+at][5],row[3+at][6],row[3+at][7])*.01+Vector3.UP*.16
		var center:Vector3=CREW_PINS[i].boom
		if int(row[3+at][2])==CrewRule.Casualty.THROWN:
			cast_age[i]=minf(1.,cast_age[i]+get_physics_process_delta_time()/CrewRule.THROW_SECONDS)
		else:
			cast_age[i]=1.
		var t:=cast_age[i]
		b=center.lerp(b,t)+Vector3.UP*(4.8*t*(1.-t))
		ring.rotation.x=(1.-t)*PI*.5
		ring.position=b
		var v:=b-center
		if v.length_squared()<.001:
			rope.hide()
			continue
		var yaxis:=v.normalized()
		var xaxis:=yaxis.cross(Vector3.RIGHT if absf(yaxis.z)>.84 else Vector3.FORWARD).normalized()
		rope.transform=Transform3D(Basis(xaxis,v,xaxis.cross(yaxis)),(center+b)*.50)
		rope.show()

func collect_frame(tick:int) -> Dictionary:
	if not initialized or not hosts: return {}
	var out:=[]
	for s in 4:
		var actor=actors[s]
		var present:bool=masks[s]
		var live:bool=bool(crew.seats[s].connected) and present
		var st:=states[s]
		var p:Vector3=Vector3.ZERO if actor==null else actor.position
		var v:Vector3=Vector3.ZERO if actor==null else actor.velocity
		if st.is_down:
			p=crew.seats[s].body
			v=Vector3.ZERO
		var flags:=int(present)+2*int(live)+4*int(bool(moves[s].buttons&BTN_LAMP) and present)
		out.append({motion_ack=st.get("motion_ack",0),flags=flags,mode=Wet.Mode.DOWN if st.is_down else int(st.water.mode),
			wet_threat=int(st.water.threat),pursuer=st.water.monster,
			grip_cs=roundi(st.water.landing_grip*100.) if not st.is_down and st.water.mode==Wet.Mode.LAND else 0,
			checkpoint=int(st.water.checkpoint) if st.in_works and int(st.water.checkpoint)>=0 else 255,
			crouch_pct=0 if actor==null else roundi(float(actor.gait.crouch)*255.0),incarnation=int(crew.seats[s].generation)+1,
			death_event=int(st.falls),death_cause=int(st.death_code),p=p,v=v,
			yaw_q=roundi(float(moves[s].yaw)*10000.),pitch_q=roundi(float(moves[s].pitch)*10000.)})
	return {tick=tick,epoch=round_epoch,players=out,rescue_row=crew.public_row(),phase=phase,
		world_flags=int(flow.valve_state[0])+2*int(flow.valve_state[1])+4*int(shared_wet.bypass),
		old_door_pct=roundi(clampf(door_phase,.0,1.0)*255.0),exit_gate_pct=roundi(clampf(shared_wet.gate_age/1.35,.0,1.0)*255.0),
		flow_clock=flow.clock,wind_clock=shared_wet.time}

func apply_frame(frame:Dictionary,_local_slot:int) -> void:
	if hosts or not initialized or int(frame.get("epoch",round_epoch))!=round_epoch or _local_slot!=local_seat: return
	var rows:Array=frame.get("players",[])
	if rows.size()!=4: return
	for i in 4:
		if not rows[i] is Dictionary or not rows[i].get("p") is Vector3 or not rows[i].p.is_finite():return
	net_motion.snapshot(float(frame.get("tick",0))/Engine.physics_ticks_per_second)
	for i in 4:
		if i!=local_seat and i in roster:
			net_motion.push(i,rows[i].p,received[i]==null or received[i].mode!=rows[i].mode)
		received[i]=rows[i]
	net_frame=frame.duplicate()
	if not net_frame.has("rescue_row") and frame.get("rescue",null) is Array:
		net_frame.rescue_row=frame.rescue
	phase=int(frame.get("phase",0))
	var own:Dictionary=rows[local_seat]
	# Rebuild the local deadline from the same snapshot as wind_clock.
	# This also covers lost CLIMB frames and rejoining on the landing.
	var predicted:Wet=states[local_seat].water
	predicted.time=float(frame.get("wind_clock",shared_wet.time))
	predicted.landing_grip=float(own.get("grip_cs",0))*.01
	var local_mode:=int(own.get("mode",Wet.Mode.LAND))
	var entitled:=phase<2 and (int(own.get("flags",0))&3)==3
	entitled=entitled and (local_mode==Wet.Mode.SWIM or local_mode==Wet.Mode.CLIMB)
	var being_chased:=local_mode==Wet.Mode.SWIM and int(own.get("wet_threat",Wet.Threat.CLEAR))==Wet.Threat.CHASE
	floodworks.pursuit_audio.note_guest_frame(int(frame.get("tick",-1)),Time.get_ticks_msec(),entitled,
		being_chased,own.get("pursuer",null),front_modal)
