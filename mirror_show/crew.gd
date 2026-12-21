extends Node
## The host owns every capsule, use decision and pursuit. Clients predict only
## their own locomotion. Reliable scene changes fence late motion packets.
const Motion=preload("res://player/solo_motion_adapter.gd")
const Focus=preload("res://player/focus.gd")
var contacts=preload("res://office/peer_collision.gd").new()
var room
var g
var me
var players={}
var models={}
var bodies={}
var revision=0
var seq=0
var jumps=0
var net_motion=preload("res://player/network_motion.gd").new()
var next_input=0.
var next_frame=0.
var retry_at=0.
var recovery_until=0.
var monster=[]
var closeup
var mask=preload("res://mirror_show/face.gd").new()

func mount():
	me=multiplayer.get_unique_id()
	revision=room.epoch*1000
	for id in room.members:_mount_member(id)
	closeup=g.Worker.new()
	g.eye.add_child(closeup)
	closeup.construct(g.rig,0)
	closeup.self_view=true
	closeup.number.hide()
	mask.mount(closeup,g.rig.grain)
	g.layers(closeup,8)
	reset_positions()

func reset_positions():
	closeup.hide()
	monster=[]
	retry_at=0.
	recovery_until=0.
	net_motion.reset()
	next_input=0.
	jumps=0
	for id in room.members:_spawn_member(id)
	if room.host:contacts.prepare(bodies,players)

func _mount_member(id):
	if id==me:
		bodies[id]=g.actor
		return
	var model=g.Worker.new()
	g.add_child(model)
	model.construct(g.rig,room.members.find(id))
	model.self_view=true
	g.layers(model,1)
	models[id]=model
	if room.host:
		bodies[id]=Motion.new()
		g.add_child(bodies[id])

func _spawn_member(id):
	var start=g.Entry if g.acts.stage==0 else g.layout.center(g.layout.start)
	var slot=room.members.find(id)
	var p=start+Vector3(.88*(slot%2)-.44,0,-.88*(slot/2))
	players[id]={p=p,yaw=0.,pitch=0.,lit=false,down=false,fast=false,air=false,crouch=0.,
		seq=0,axis=Vector2.ZERO,jump=0,hop=false,stamp=-1.,sneak=false,hit=-1.,safe=0.,use_at=0.}
	if bodies.has(id):bodies[id].spawn_at(p,true)
	if models.has(id):models[id].position=p

func sync_roster():
	for id in players.keys():
		if id in room.members:continue
		if bodies.has(id):
			contacts.remove_member(id,bodies[id])
			bodies[id].queue_free()
			bodies.erase(id)
		if models.has(id):
			models[id].queue_free()
			models.erase(id)
		players.erase(id)
	for id in room.members:
		if players.has(id):continue
		_mount_member(id)
		_spawn_member(id)
		players[id].safe=g.clock+3.5
	if room.host:
		contacts.prepare(bodies,players)
		if players.values().all(func(p):return p.down) and retry_at==0.:retry_at=g.clock+2.5

# Do not address gameplay RPCs to peers that have only completed transport setup.
func publish(method:Callable,args:Array):
	for id in room.members:
		if id!=me:rpc_id.callv([id,method.get_method()]+args)
	method.callv(args)

func progress():
	var down=[]
	for id in players:
		if players[id].down:down.append(id)
	var dark=g.acts.stage==3 and g.acts.corridor.dark
	return {rev=revision,act=g.acts.stage,seats=g.acts.seats,down=down,phase=g.phase,
		dark=dark,turning=g.acts.corridor.turning if dark else -1.,pos=g.double.position,
		crossing=g.crossing}

func catch_up(state):
	revision=state.rev
	g.acts.seats=state.seats
	if state.act!=0:g.acts.enter(g,state.act,true)
	reset_positions()
	if state.act==0 and state.phase in [g.OPENING,g.PURSUIT]:
		open_star(g.false_star,state.crossing)
	if state.dark:
		power_cut(revision,state.pos.z)
		g.acts.corridor.turning=state.turning
	if state.phase==g.PURSUIT:
		g.double.show()
		g.layers(g.double,1)
		g.change(g.PURSUIT)
	g.double.position=state.pos
	for id in state.down:
		if players.has(id):players[id].down=true

func step(dt):
	if g.phase==g.ESCAPED or g.desk.leaving:return
	if g.performing():
		g.step(dt,Vector2.ZERO,false,false)
		return
	var mine=players[me]
	var sent=false
	var active=not (mine.down or g.paused or g.acts.keypad or g.program.visible or g.performing())
	g.controls.sample_ground_keyboard(active)
	if not active:g.hop=false
	if g.program.visible:g.program.queue_redraw()
	if room.host:
		if retry_at>0. and g.clock>=retry_at:
			publish(stage,[revision+1,g.acts.stage])
			return
		contacts.prepare(bodies,players)
		mine.lit=g.rig.visible_torch and not mine.down
		mine.yaw=g.yaw
		mine.pitch=g.pitch
		for id in models:
			var row=players[id]
			var ready=not row.down and g.clock-row.stamp<.35 and not g.performing()
			var free_run=ready and g.endless_run(id)
			if free_run:bodies[id].gait.stamina=1.
			bodies[id].drive(dt,row.axis if ready else Vector2.ZERO,row.yaw,row.pitch,row.lit,
				ready and row.fast,row.down or (ready and row.sneak),ready and row.hop)
			if free_run:bodies[id].gait.stamina=1.
			row.hop=false
	else:
		net_motion.advance(dt)
		net_motion.monitor(self,room.internet.path if room.internet else preload("res://office/lan_stream.gd").label(multiplayer.multiplayer_peer))
		if net_motion.needs_anchor():g.actor.spawn_at(net_motion.anchor())
		if not mine.down and not net_motion.stalled and not net_motion.missing_echo():
			var blockers={}
			for id in models:
				var row=players[id]
				if not row.down:blockers[id]=[row.p,row.crouch]
			net_motion.obstacles(g.actor,me,blockers)
			net_motion.adjust(g.actor,dt)
		if net_motion.stalled or net_motion.missing_echo():
			g.controls.sample_ground_keyboard(false)
			g.hop=false
		if g.hop:jumps+=1
		if g.clock>=next_input or g.hop:
			next_input=g.clock+.032
			seq+=1
			sent=true
			intent.rpc_id(1,revision,seq,g.controls.axis,g.yaw,g.pitch,g.rig.visible_torch,g.controls.fast,g.controls.sneak,jumps)
	g.step(dt,g.controls.axis,g.controls.fast,g.controls.sneak or mine.down)
	if room.host:
		contacts.record_motion(bodies)
		var rows=[]
		for id in bodies:
			var body=bodies[id]
			var row=players[id]
			row.p=body.position
			row.crouch=body.gait.crouch
			row.air=body.gait.air
			rows.append([id,row.p,row.yaw,row.pitch,row.lit,body.gait.fast,row.crouch,row.air,row.seq])
		if g.clock>=next_frame:
			next_frame=g.clock+.049
			var patrol=g.acts.patrol.snapshot() if g.acts.stage==1 else []
			for peer in models:
				frame.rpc_id(peer,revision,rows,g.phase,g.double.position,g.double.rotation.y,g.clock,patrol)
	elif sent:net_motion.remember(seq,g.actor.position)
	for id in models:
		var model=models[id]
		var row=players[id]
		model.position=row.p if room.host else net_motion.sample(id,row.p)
		model.rotation.y=lerp_angle(model.rotation.y,row.yaw+PI,minf(1.,dt*20.))
		model.held_lit=row.lit and not row.down
		model.beam_light.visible=model.held_lit
		model.animate(dt,g.rig,row.down,bodies[id].gait.fast if room.host else row.fast,row.pitch,row.crouch,row.air)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func intent(rev:int,num:int,axis:Vector2,yaw:float,pitch:float,lit:bool,fast:bool,sneak:bool,jump:int):
	var id=multiplayer.get_remote_sender_id()
	if not room.host or not room.running or rev!=revision or not players.has(id):return
	var row=players[id]
	if num<=row.seq or not axis.is_finite() or not is_finite(yaw) or not is_finite(pitch):return
	row.seq=num
	row.stamp=g.clock
	row.axis=axis.limit_length()
	row.yaw=wrapf(yaw,-PI,PI)
	row.pitch=clampf(pitch,-1.36,1.36)
	row.lit=lit and not row.down
	row.fast=fast
	row.sneak=sneak
	row.hop=row.hop or jump>row.jump
	row.jump=jump

@rpc("authority","call_remote","unreliable_ordered",2)
func frame(rev:int,rows:Array,phase:int,pos:Vector3,angle:float,server_time:float,patrol:Array):
	if rev!=revision or not room.running or g.performing():return
	net_motion.snapshot(server_time)
	if g.acts.stage==1:
		g.acts.patrol.receive(patrol)
	if phase==g.PURSUIT or g.acts.stage==1:
		monster=[pos,angle]
		net_motion.push(-1,pos)
	for data in rows:
		var id=data[0]
		if not players.has(id):continue
		var row=players[id]
		row.p=data[1]
		if id==me:
			net_motion.confirm(data[8],row.p)
			continue
		net_motion.push(id,row.p,row.down)
		row.yaw=data[2]
		row.pitch=data[3]
		row.lit=data[4]
		row.fast=data[5]
		row.crouch=data[6]
		row.air=data[7]

func follow_double(dt):
	if monster.is_empty():return
	g.double.position=net_motion.sample(-1,monster[0])
	g.double.rotation.y=lerp_angle(g.double.rotation.y,monster[1],minf(1.,dt*23.))
	if g.acts.stage==1:return # The patrol owns its light, face and gait.
	g.double.head_tilt=.055*sin(1.7*g.since)+.145
	g.face.reveal(1.,.19+.51*smoothstep(.3,2.2,g.since))
	g.double.animate(dt,g.rig,false,g.acts.stage==3)

func prey():
	if g.clock<recovery_until:return null
	var best=INF
	var victim
	var p=g.double.position
	for id in bodies:
		var row=players[id]
		if row.down or row.safe>g.clock:continue
		var q=bodies[id].position
		var route=g.layout.paths.get_id_path(g.layout.index_at(p),g.layout.index_at(q))
		var cost=route.size()*g.layout.UNIT+p.distance_to(q)
		if not route.is_empty() and cost<best:
			victim=bodies[id]
			best=cost
	return victim

func has_down():
	for row in players.values():
		if row.down:return true
	return false

func catch_peer(victim):
	publish(injury,[bodies.find_key(victim),true])

@rpc("authority","call_local","reliable")
func injury(id:int,down:bool):
	var row=players[id]
	row.down=down
	if id==me:net_motion.reset_local()
	row.hit=g.clock
	row.lit=false
	row.safe=g.clock+3.5
	if down:
		recovery_until=g.clock+2.25
		g.sound.cue("grab")
		if id==me:
			g.program.hide()
			g.acts.keypad=false
			g.acts.input=""
			g.until=0.
			g.hop=false
			g.rig.visible_torch=false
			g.actor.cancel_intent()
			mask.costume(g.desk.cotton)
		for other in players.values():
			if not other.down:return
		retry_at=g.clock+2.5
	else:
		closeup.hide()
		g.rig.boom.last=Vector3.INF
		g.sound.cue("end")
		g.acts.cue(g,"已扶起，快走！",2.)

func down_view(dt):
	var row=players[me]
	if not row.down:return
	g.rig.visible_torch=false
	var t=g.clock-row.hit
	g.rig.kit.hide_kit()
	g.rig.figure.hide()
	g.rig.beam.hide()
	g.eye.position=Vector3.UP*lerpf(1.52,.42,smoothstep(.42,1.16,t))
	g.eye.rotation=Vector3(g.pitch,g.yaw,.14*smoothstep(.47,1.16,t))
	closeup.visible=t<.78
	if closeup.visible:
		closeup.position=Vector3(0,-1.55,-lerpf(1.,.47,smoothstep(0.,.34,t)))
		mask.reveal(1.,smoothstep(.1,.63,t))
		closeup.animate(dt,g.rig)

func rescue_target():
	for id in models:
		if players[id].down and g.clock-players[id].hit>=1.1 and Focus.reachable(g.actor,g.yaw,g.pitch,models[id].position+Vector3.UP*.55,2.48):
			return str(id)
	return null

func use(x,pin=""):
	var aid=x is String
	if g.acts.stage==1 and not aid and x==-1 and pin=="":
		g.acts.interact(g,x)
		return
	if aid:x=int(x)
	if room.host:resolve(me,x,pin,aid,g.yaw,g.pitch)
	else:request.rpc_id(1,revision,x,pin,aid,g.yaw,g.pitch)

@rpc("any_peer","reliable")
func request(rev:int,x:int,pin:String,aid:bool,yaw:float,pitch:float):
	if room.host and room.running and rev==revision:
		resolve(multiplayer.get_remote_sender_id(),x,pin,aid,yaw,pitch)

func resolve(id,x,pin,aid,yaw,pitch):
	if not players.has(id) or g.phase==g.ESCAPED or g.performing():return
	if not is_finite(yaw) or not is_finite(pitch) or absf(pitch)>1.37:return
	var row=players[id]
	if row.down or g.clock<row.use_at:return
	row.use_at=g.clock+.18
	var actor=bodies[id]
	if aid:
		if players.has(x) and players[x].down and g.clock-players[x].hit>=1.1 and Focus.reachable(actor,yaw,pitch,bodies[x].position+Vector3.UP*.55,2.6):
			publish(injury,[x,false])
		return
	var a=g.acts
	if a.stage==0 and x in g.Layout.STARS:
		var star=g.hall.stars[x].at
		if g.phase==g.SEARCH and actor.position.z>star.z and Focus.reachable(actor,yaw,pitch,star,2.6):
			if x==g.false_star:publish(open_star,[x,Vector3(actor.position.x,0,2.*star.z-actor.position.z)])
			elif id==me:g.perform(x)
			else:glass.rpc_id(id,x)
		return
	if a.stage==1 and a.stations.has(x):
		if Focus.reachable(actor,yaw,pitch,a.stations[x].at,2.42) and not a.seats.has(a.code.find(a.stations[x].value)):
			publish(register_seat,[x])
		return
	if x!=(9 if a.stage==0 else -1) or not Focus.reachable(actor,yaw,pitch,g.hall.gate,2.36):return
	if has_down():g.acts.cue(g,"先扶起倒地的队友。");return
	match a.stage:
		0:
			if g.phase not in [g.OPENING,g.PURSUIT]:return
		1:
			if a.seats.size()!=4 or pin!="%d%d%d%d"%a.code:return
		3:
			if g.phase!=g.PURSUIT:return
		4:
			publish(curtain,[])
			return
	publish(stage,[revision+1,a.stage+1])

@rpc("authority","reliable")
func glass(x:int):
	if g.phase==g.SEARCH and g.acts.stage==0:g.perform(x)

@rpc("authority","call_local","reliable")
func open_star(x:int,crossing:Vector3):
	g.program.hide()
	g.perform(x)
	g.crossing=crossing

@rpc("authority","call_local","reliable")
func register_seat(cell:int):
	g.acts.interact(g,cell)

@rpc("authority","call_local","reliable")
func stage(rev:int,number:int):
	if rev<=revision:return
	revision=rev
	g.program.hide()
	g.acts.enter(g,number)
	reset_positions()

@rpc("authority","call_local","reliable")
func curtain():
	if g.paused:g.set_pause(false)
	g.program.hide()
	for m in models.values():m.hide()
	g.acts.ending.start(g)

func check_dark():
	if not room.host:return
	var rear=-INF
	var cut=false
	for body in bodies.values():
		rear=maxf(rear,body.position.z)
		cut=cut or g.acts.corridor.should_cut(g,body.position.z)
	if cut:publish(power_cut,[revision+1,clampf(rear+4.12,-5.23,1.)])

@rpc("authority","call_local","reliable")
func power_cut(rev:int,spawn_z:float):
	revision=rev
	for row in players.values():row.lit=false
	g.program.hide()
	g.acts.corridor.blackout(g)
	g.double.position=Vector3(-.13,0.,spawn_z)

func any_light():
	for row in players.values():
		if row.lit and not row.down:return true
	return false

func check_turn():
	if room.host and (any_light() or g.acts.corridor.blackout_time>4.):publish(turn,[])

@rpc("authority","call_local","reliable")
func turn():
	g.acts.corridor.turning=0.
	# A teammate can still be against the entrance when the leader trips
	# the breaker. Give them a short start after the turning animation.
	if room.host:
		for id in bodies:
			if bodies[id].position.distance_to(g.double.position)<3.2:
				players[id].safe=maxf(players[id].safe,g.clock+3.4)
	g.acts.cue(g,"快跑！" if g.rig.visible_torch else "F  开手电，快跑！",2.1)
