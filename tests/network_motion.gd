extends SceneTree
## Run headless at 60 physics ticks. Synthetic input/snapshot delay, not a WAN measurement.
const Net=preload("res://player/network_motion.gd")
const Round=preload("res://office/round.gd")
const DT=1./60.
var failures=0
var checks=0

func _initialize():
	run.call_deferred()

func check(ok,description):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",description)

func solid(at,size):
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.add_child(shape)
	body.position=at
	root.add_child(body)

func run():
	solid(Vector3(0,-.1,0),Vector3(70,.2,70))
	solid(Vector3(0,1,-12),Vector3(30,2,.1))
	var session=Net.new()
	session.snapshot(0.)
	session.confirm(0,Vector3.ZERO)
	session.anchor()
	session.remember(0xffffffff,Vector3.ZERO)
	session.remember(1,Vector3.RIGHT)
	session.confirm(0xffffffff,Vector3(.1,0,0))
	session.confirm(1,Vector3(1.1,0,0))
	check(session.saved.is_empty() and session.last_ack==1,"ack wrap")
	session.remember(2,Vector3.ZERO)
	session.confirm(2,Vector3(6,0,0))
	check(session.needs_anchor() and session.anchor().x==6,"authoritative reposition")
	session.advance(.55)
	check(session.stalled and session.saved.is_empty(),"silence stops prediction")
	session.snapshot(.6)
	session.confirm(1,Vector3.ONE)
	check(not session.stalled and session.anchor()==Vector3.ONE,"fresh state after outage")
	for i in 300:
		session.remember(i+1,Vector3.ZERO)
	check(session.saved.size()==Net.MAX_SAVED,"bounded input history")
	session.advance(1.4)
	check(session.stalled and not session.synced,"outage clears history")
	session.snapshot(2.)
	session.confirm(0,Vector3.ZERO)
	session.anchor()
	for i in 90:
		session.advance(DT)
		session.snapshot(2.+float(i)*DT)
		session.remember(i+1,Vector3.ZERO)
	check(session.missing_echo(),"one-way input stall")
	session.confirm(90,Vector3.RIGHT)
	check(session.needs_anchor() and session.anchor()==Vector3.RIGHT and not session.missing_echo(),"re-anchor on restored input")
	session.reset()
	for i in 30:
		session.advance(.05)
		session.snapshot(i*.05)
		session.push(7,Vector3(i*.1,0,0))
		var x=session.sample(7,Vector3.ZERO).x
		check(x<=i*.1+.001 and x>=maxf(0.,i*.1-.31),"no overshoot")
	session.push(7,Vector3(12,0,0),true)
	check(session.sample(7,Vector3.ZERO).x==12,"teleport clears buffer")
	for latency in [80,150,250]:
		for loss in [0,1,3]:
			await exercise(latency,loss)
	print("NETWORK MOTION checks=",checks," failures=",failures)
	quit(failures)

func exercise(latency,loss):
	var host=Round.new()
	var guest=Round.new()
	root.add_child(host)
	root.add_child(guest)
	guest.online=true
	guest.host=false
	guest.ready_to_play=true
	guest.me=2
	guest.level=guest
	host.add_player(2)
	host.bodies[2].reset({p=Vector3.ZERO},0)
	host.peers[2].p=Vector3.ZERO
	host.set_late_floor(4)
	guest.set_late_floor(4)
	var upstream=roundi(latency*.03)
	var downstream=roundi(latency*.06)-upstream
	var inputs=[]
	var frames=[]
	var arrived=0
	var dropped=0
	var peak=0.
	var jumped=false
	var slid=false
	var first=-1
	var wall=false
	var touched=false
	var rng=RandomNumberGenerator.new()
	rng.seed=1219+latency+loss
	guest.receive({2:host.peers[2].duplicate()},Vector3.ZERO,0.,0.,0.,0.)
	for i in 415:
		await physics_frame
		guest.net_motion.advance(DT)
		host.time_passed+=DT
		guest.local_axis=Vector2.UP if i>=20 and i<162 else Vector2.DOWN if i>=188 and i<245 else Vector2.ZERO
		guest.local_fast=true
		guest.local_sneak=i>=84 and i<125
		if i==40:guest.local_jump+=1
		guest.sent_sequence=0
		if i%2==0:
			guest.sent_sequence=i+1
			var cmd=[guest.local_axis,0.,true,false,0.,0.,false,guest.local_sneak,guest.local_jump,i+1]
			if rng.randi_range(0,99)>=loss:inputs.append([i+upstream+rng.randi_range(-1,1),cmd])
			else:dropped+=1
		while not inputs.is_empty() and inputs[0][0]<=i:
			var cmd=inputs.pop_front()[1]
			cmd[4]=host.time_passed
			host.controls[2]=cmd
		host.move_player(2,DT)
		if i%3==0:
			if rng.randi_range(0,99)>=loss:
				frames.append([i+downstream+rng.randi_range(-1,1),host.peers[2].duplicate(),host.time_passed])
			else:dropped+=1
		while not frames.is_empty() and frames[0][0]<=i:
			var row=frames.pop_front()
			guest.receive({2:row[1]},Vector3.ZERO,0.,row[2],0.,0.)
			arrived+=1
		guest.predict_local(DT)
		var p=guest.predicted_body.position
		if i>=20 and first<0 and absf(p.z)>.035:first=i-20
		peak=maxf(peak,guest.net_motion.error_m)
		jumped=jumped or p.y>.38
		slid=slid or (guest.predicted_state.crouch>.9 and guest.predicted_body.escape_speed>6.)
		wall=wall or p.z< -11.7
		touched=touched or p.z< -11.5
	var diff=guest.predicted_body.position.distance_to(host.bodies[2].position)
	print("RTT ",latency," loss% ",loss," dropped ",dropped," frames ",arrived," first ",first," peak ",peak," end ",diff," hard ",guest.net_motion.resets)
	check(first>=0 and first<=2,"immediate movement")
	check(jumped and slid,"jump / slide")
	check(not wall and touched,"solid wall")
	check(diff<.08,"converged after release")
	check(guest.net_motion.resets==0,"no hard correction on ordinary motion")
	guest.peers[1]=host.peers[2].duplicate()
	guest.peers[1].slot=1
	guest.peers[1].p=guest.predicted_state.p+Vector3.LEFT
	guest.local_axis=Vector2.LEFT
	for i in 12:
		await physics_frame
		guest.predict_local(DT)
	check(guest.predicted_body.position.x>-.41,"upright teammate blocks prediction")
	guest.peers[1].down=true
	for i in 10:
		await physics_frame
		guest.predict_local(DT)
	check(guest.predicted_body.position.x<-.66,"downed teammate no longer blocks")
	guest.peers[2].down=true
	guest.predict_local(DT)
	check(guest.motion_view.is_empty() and guest.net_motion.saved.is_empty(),"no stale motion after capture")
	guest.net_motion.reset()
	guest.queue_free()
	host.queue_free()
	await process_frame
