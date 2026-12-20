extends RefCounted
## 空座席. Only the host (or solo game) sees bodies, chooses a target and
## catches it. Clients animate the same worker from the existing pose stream.
enum { ROAM, NOTICE, CHASE, SEARCH }
const SIGHT=14.
const NOTICE_TIME=.8
const COOLDOWN=15.
const SWEEP=2.8
var mode=ROAM
var target_id=0
var age=0.
var cooldown=0.
var budget=0.
var last_seen=Vector3.ZERO
var sweep_yaw=0.
var stops=[]
var stop_index=0
var dwell=0.
var scan_in=0.

func chasing(id):
	return mode==CHASE and target_id==id

func audio_state():
	return mode

func snapshot():
	return [mode,target_id,age]

func receive(data):
	mode=data[0]
	target_id=data[1]
	age=data[2]

func _change(state,id=0):
	mode=state
	target_id=id
	age=0.

func reset(g):
	_change(ROAM)
	cooldown=0.
	budget=0.
	dwell=0.
	scan_in=0.
	stop_index=0
	stops.clear()
	var w=g.double
	w.beam_light.hide()
	w.number.hide()
	# The same shuffled row numbers exist on every peer. Change only the
	# worker's existing uniform tint, never the real player roster or ID.
	var active=g.acts.stage==1
	var slot=g.acts.code[0]%g.crew.room.members.size() if active and g.crew else 0
	for part in w.rig.get_children():
		if not part is MeshInstance3D:continue
		for surface in part.mesh.get_surface_count():
			var mat=part.get_surface_override_material(surface)
			if mat is ShaderMaterial and mat.shader==g.Worker.SURFACE and mat.get_shader_parameter("finish")==1:
				mat.set_shader_parameter("tint",g.Worker.TINTS[slot])
	if not active:return
	w.number.text="P"+str(slot+1)
	w.visible=true
	g.layers(w,1)
	w.position=g.layout.center(g.layout.width*g.layout.depth/2)
	w.last_pos=w.position
	# Visit every booth. Never route to a hidden player's current cell.
	var ids=g.acts.stations.keys()
	for i in ids.size():
		stops.append(ids[(i+g.acts.code[1])%ids.size()])
	cooldown=3.

func _body(g,id):
	return g.crew.bodies[id] if g.crew else g.actor

func _eligible(g,id):
	if not g.crew:return true
	var row=g.crew.players[id]
	return not row.down and g.clock>=row.safe and g.clock>=g.crew.recovery_until

func _ground(body):
	return Vector3(body.position.x,0.,body.position.z)

func _visible(g,body):
	var d=_ground(body)-g.double.position
	if d.length_squared()>SIGHT*SIGHT:return false
	if d.length_squared()>.01 and g.double.basis.z.dot(d.normalized())<.46:return false
	# The gameplay wall layer includes mirror panels. Reflections and
	# other players cannot mark someone as spotted.
	return g.can_touch(body)

func _spot(g):
	var closest=INF
	var chosen=0
	var ids=g.crew.room.members if g.crew else [1]
	for id in ids:
		if not _eligible(g,id):continue
		var body=_body(g,id)
		if not _visible(g,body):continue
		var d=g.double.position.distance_squared_to(_ground(body))
		if d<closest:
			closest=d
			chosen=id
	if chosen:
		last_seen=_ground(_body(g,chosen))
		_change(NOTICE,chosen)
		budget=randf_range(12.,18.)

func _turn(w,point,rate,dt):
	var delta=point-w.position
	if delta.length_squared()>.0001:
		w.rotation.y=lerp_angle(w.rotation.y,atan2(delta.x,delta.z),minf(1.,rate*dt))

func _walk(g,goal,speed,dt):
	var next=g.layout.next_point(g.double.position,goal)
	_turn(g.double,next,13.,dt)
	g.double.position=g.double.position.move_toward(next,dt*speed)

func _patrol(g,dt):
	if dwell>0.:
		dwell-=dt
		_turn(g.double,g.acts.stations[stops[stop_index]].at,4.,dt)
		if dwell<=0.:stop_index=(stop_index+1)%stops.size()
	else:
		var goal=g.layout.center(stops[stop_index])
		_walk(g,goal,g.actor.walk_speed*.8,dt)
		if g.double.position.distance_to(goal)<.08:dwell=1.35
	if cooldown<=0. and scan_in<=0.:
		scan_in=.08
		_spot(g)

func _release():
	_change(ROAM)
	cooldown=COOLDOWN
	dwell=0.
	stop_index=(stop_index+1)%stops.size()

func _hunt(g,dt):
	if not _eligible(g,target_id):
		_release()
		return
	var victim=_body(g,target_id)
	var seen=_visible(g,victim)
	if seen:last_seen=_ground(victim)
	if mode==NOTICE:
		_turn(g.double,last_seen,5.,dt)
		if age>=NOTICE_TIME:_change(CHASE,target_id)
		return
	budget-=dt
	if budget<=0.:
		_release()
		return
	if mode==SEARCH:
		if seen:_change(CHASE,target_id)
		elif age>=SWEEP:_release()
		else:g.double.rotation.y=sweep_yaw+1.63*sin(TAU*age/SWEEP)
		return
	_walk(g,last_seen,victim.sprint_speed*.95,dt)
	if g.double.position.distance_to(_ground(victim))<.93 and g.can_touch(victim):
		_release()
		g.acts.catch_victim(g,victim)
	elif not seen and g.double.position.distance_to(last_seen)<.09:
		sweep_yaw=g.double.rotation.y
		_change(SEARCH,target_id)

func _pose(g,dt):
	var w=g.double
	var masked=mode==ROAM
	var reveal=smoothstep(.14,NOTICE_TIME,age) if mode==NOTICE else 1.
	if masked:
		if g.face.revealed:g.face.conceal()
		w.head_tilt=.045*sin(2.1*age)
	else:
		w.head_tilt=.24*reveal
		g.face.reveal(reveal,.68*reveal)
	w.number.visible=masked and g.crew!=null
	w.held_lit=masked or (mode==NOTICE and age<.52)
	w.beam_light.visible=w.held_lit
	w.animate(dt,g.rig,false,mode==CHASE,.095*sin(2.*age) if masked else 0.)

func update(g,dt):
	if g.crew and not g.crew.room.host:
		g.crew.follow_double(dt)
	# The witness sees the same 0.78 s beat as the victim's close-up,
	# timed from the reliable injury event rather than a second trigger.
	if g.crew and g.clock<g.crew.recovery_until-1.47:
		var t=g.clock-(g.crew.recovery_until-2.25)
		g.double.held_lit=false
		g.double.beam_light.hide()
		g.double.number.hide()
		g.double.head_tilt=.21+.2*sin(PI*t/.78)
		g.face.reveal(1.,.83)
		g.double.animate(dt,g.rig,false,false,-.39*smoothstep(0.,.45,t))
		return
	if not g.crew or g.crew.room.host:
		age+=dt
		cooldown=maxf(0.,cooldown-dt)
		scan_in-=dt
		if mode==ROAM:_patrol(g,dt)
		else:_hunt(g,dt)
	if g.phase==g.SEARCH:_pose(g,dt)
