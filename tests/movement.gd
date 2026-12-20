extends "res://tests/office.gd"

func run(root):
	g=root
	r=g.game
	started=Time.get_ticks_msec()
	if "--motion-view" in g.args:
		await gallery()
	else:
		await motion_test()
	print("MOVEMENT TESTS FAILED ",errors)
	r.shutdown()
	g.stop_audio()
	await get_tree().create_timer(.25).timeout
	get_tree().quit(errors)

func frames(n):
	for i in n: await frame()

func capture(name):
	await RenderingServer.frame_post_draw
	var target=ProjectSettings.globalize_path("user://"+name+".jpg")
	check(get_viewport().get_texture().get_image().save_jpg(target,.96)==OK,"capture "+name)

func gallery():
	press(KEY_V)
	for i in 3: press(KEY_SPACE)
	g.fitting.angle=-.87
	await frames(40)
	await capture("sneak")
	press(KEY_SPACE)
	g.fitting.actor.time=0.
	await frames(16)
	await capture("leap")
	press(KEY_ESCAPE)
	g.begin(0)
	await frames(26)
	await capture("normal")
	r.local_sneak=true
	await frames(24)
	await capture("low")
	r.local_sneak=false
	await frames(18)
	press(KEY_SPACE)
	await frames(17)
	await capture("air")

func motion_test():
	g.begin(0)
	await frames(5)
	var a=r.peers[1]
	var body=r.bodies[1]
	var origin=a.p
	check(body.is_on_floor() and not a.air,"grounded spawn")
	r.local_axis=Vector2.UP
	await frames(20)
	var walk=origin.distance_to(a.p)
	check(absf(walk-2.68/3.)<.07 and body.audible_radius(a)>0.,"walk speed and close footsteps")
	r.local_sneak=true
	r.local_fast=true
	await frames(16)
	origin=a.p
	await frames(20)
	check(absf(origin.distance_to(a.p)-1.34/3.)<.06 and a.stamina>.99,"sneak overrides sprint")
	check(a.crouch>.99 and body.capsule.shape.height<1.31 and body.audible_radius(a)==0.,"silent low capsule")
	check(g.cam.position.y<1.18,"low camera")
	r.local_fast=false
	r.local_axis=Vector2.ZERO
	var roof=StaticBody3D.new()
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(1.8,.12,1.8)
	roof.add_child(col)
	g.add_child(roof)
	roof.position=a.p+Vector3.UP*1.42
	await frames(3)
	r.local_sneak=false
	await frames(16)
	check(body.capsule.shape.height<=1.361 and a.crouch>.8,"cannot stand through a low roof")
	press(KEY_SPACE)
	await frames(18)
	check(not a.air,"no jump through a low roof")
	roof.queue_free()
	await frames(18)
	check(a.crouch==0. and g.cam.position.y>1.55,"restore full height")
	var available:float=a.stamina
	press(KEY_SPACE)
	await frames(17)
	check(a.air and a.alt>.52 and a.alt<.69 and is_equal_approx(a.stamina,available),"jump apex without stamina cost")
	check(g.cam.position.y>2.09,"airborne camera")
	press(KEY_SPACE)
	await frames(25)
	check(not a.air and a.alt<.003 and body.audible_radius(a)==10.,"land once without double jumping")
	check(r.noise_count==0,"landing never starts office encounter")
	await frames(30)
	check(body.audible_radius(a)==0.,"noise expires")
	press(KEY_TAB)
	press(KEY_SPACE)
	await frames(4)
	check(g.note and not a.air,"map blocks jump")
	press(KEY_TAB)
	r.add_player(2)
	var net=preload("res://office/wire.gd").new()
	var client=R.new()
	client.host=false
	client.local_sneak=true
	var peer={stamp=0,ack=0,id=2,notes=[]}
	check(net.accept_input(r,peer,net.input(client)),"remote input")
	await frames(16)
	check(net.accept_state(client,net.state(r,peer)) and client.peers[2].crouch>.99,"remote sneak")
	client.local_sneak=false
	client.local_jump=1
	for i in 28:
		net.accept_input(r,peer,net.input(client))
		await frame()
	check(net.accept_state(client,net.state(r,peer)) and client.peers[2].air and client.peers[2].alt>.45,"remote jump")
	for i in 58:
		net.accept_input(r,peer,net.input(client))
		await frame()
	check(not r.peers[2].air,"repeat packets never repeat jump")
	client.free()
	r.local_sneak=true
	await frames(14)
	r.outcome=R.LOST
	r.sync_progress()
	r.local_sneak=false
	r.restart()
	await frames(5)
	check(not a.air and a.crouch==0. and a.alt<.003 and a.stamina==1.,"restart clears movement")
	r.outcome=R.WON
	r.sync_progress()
	r.restart()
	await frames(4)
	press(KEY_SPACE)
	await frames(12)
	check(r.garage and not a.air,"lift prevents jumping")
	r.time_passed=4.
	await frames(8)
	press(KEY_SPACE)
	await frames(17)
	check(a.air and a.alt>.5,"garage jump")
	await frames(28)
	r.local_sneak=true
	await frames(14)
	check(a.crouch>.99 and not a.air,"garage sneak")

	r.outcome=R.WON
	r.sync_progress()
	r.restart()
	await frames(3)
	r.local_sneak=true
	await frames(20)
	check(r.bath and a.crouch>.99 and not a.air,"bath sneak")
	press(KEY_SPACE)
	await frames(25)
	check(a.air and a.alt>.45,"bath jump from sneak")
	await frames(45)
	check(not a.air and a.alt<.003 and a.crouch>.99,"bath landing returns to sneak")
