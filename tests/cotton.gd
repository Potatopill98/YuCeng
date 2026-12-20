extends "res://tests/office.gd"

func snap(key):
	for i in 5: await get_tree().process_frame
	if "--cotton-view" in g.args:
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_jpg("user://"+key+".jpg",.95)==OK,"shot "+key)

func verify(outfit):
	check(outfit.active and outfit.parts.size()>3,"costume applied")
	for piece in outfit.original:
		if piece.visible:
			check(false,"unexpected original mesh")
			return
	g.switch_cotton()
	check(not outfit.active and not outfit.parts[0].visible and outfit.original[0].visible,"original restored")
	g.switch_cotton()
	check(outfit.active and outfit.parts[0].visible and not outfit.original[0].visible,"costume restored")

func run(root):
	g=root
	r=g.game
	started=Time.get_ticks_msec()
	if "--read-prefs" in g.args:
		check(g.cotton,"saved local preference")
		get_tree().quit(errors)
		return
	if g.cotton: g.switch_cotton()
	await snap("start")
	press(KEY_C)
	check(g.cotton,"title shortcut")
	press(KEY_C)
	g.begin(3)
	for i in 5: press(KEY_DOWN)
	press(KEY_RIGHT)
	check(g.cotton and g.settings_open,"settings switch")
	await snap("settings")
	press(KEY_ESCAPE)
	g.begin(0)
	await frame()
	g.set_physics_process(false)
	check(g.level.has_meta("fixed_office") and g.keeper.has_meta("keeper_pose"),"fixed office and keeper")
	await place(1,Vector3(.1,0,6.9),0)
	g.pitch=-.046
	r.time_passed=14.
	r.noise_count=1
	r.awake_at=5.
	r.alarm_until=26.
	r.keeper_pos=Vector3(.24,0,3.32)
	r.keeper_heading=0.
	for i in 20: await frame()
	await snap("rabbit")
	check(g.keeper.visible and g.keeper.outfit.parts[0].is_visible_in_tree(),"moving keeper")
	verify(g.keeper.outfit)
	g.switch_cotton()
	await snap("original")
	g.switch_cotton()
	r.outcome=R.WON
	r.sync_progress()
	r.restart()
	await frame()
	check(r.garage and g.level.has_meta("fixed_garage"),"fixed garage")
	var w=g.level.watcher
	r.time_passed=7.
	r.traffic.phase=r.traffic.TOLL
	r.traffic.checkpoint=true
	r.sync_progress()
	w.booth=true
	w.booth_at=4.
	g.pitch=.11
	await place(1,Vector3(-11,0,-18.13),0.)
	await snap("window")
	check(w.booth and w.actor.visible,"same window appearance")
	verify(w.outfit)
	r.traffic.phase=r.traffic.LEAVING
	r.traffic.pursuit.begin(r,Vector3(-14,0,-18.9))
	r.keeper_heading=1.28
	r.time_passed+=2.
	g.pitch=-.07
	await place(1,Vector3(-11,0,-18),1.28)
	await snap("cat")
	r.traffic.pursuit.hide(r)
	r.peers[1].down=true
	r.peers[1].marked=true
	w.catch_view(g,.016)
	w.elapsed=.31
	await snap("catclose")
	check(w.scare.visible and g.face_attack,"cat catch still plays")
	verify(w.close_outfit)
	r.peers[1].down=false
	r.peers[1].marked=false
	await frame()
	r.outcome=R.WON
	r.sync_progress()
	r.restart()
	await frame()
	r.time_passed=10.
	var b=r.ritual
	var otter=g.level.reflection.cleaner
	g.pitch=0.
	await place(1,Vector3(0,0,-8.49),0.)
	check(not is_instance_valid(w.scare) or not w.scare.visible,"no camera mesh carried between floors")
	b.answer=1
	b.wiping=0
	b.revealed=true
	b.pressure=2.97
	await snap("mirror")
	# In headless tests the mirror viewport is disabled. Exercise the same
	# pose explicitly, while graphical runs must still pass via reflection.
	if DisplayServer.get_name()=="headless":
		var mirror=g.level.reflection
		check(mirror.last_threat,"mirror pressure active")
		otter.pose(g.cam.global_position,Vector3(0.,1.55,-10.),r.time_passed,b.pressure,b.stage)
	check(otter.palms[1].position.y>1.,"mirror paw approaches glass")
	if DisplayServer.get_name()!="headless":check(otter.body.visible,"cleaner visible in mirror")
	verify(otter.outfit)
	b.pressure=3.4
	await snap("paw")
	b.pressure=0.
	b.wiping=-1
	b.victim=0
	b.attack_at=9.56
	await snap("otter")
	check(g.face_attack and otter.apparition.visible,"otter catch still plays")
	verify(otter.close_outfit)
	check(r.bath and b.victim==0 and r.time_passed==10.,"visual choice does not alter round")
	b.victim=-1
	r.outcome=R.WON
	r.sync_progress()
	r.restart()
	await frame()
	check(r.rail and g.in_rail,"transfer to new station")
	r.time_passed=10.
	var service=r.service
	service.phase=service.CHECK
	for i in [-1,1]:
		await place(1,Vector3(i*22,0,14.33),0)
		g.pitch=-.035
		await snap("west" if i<0 else "east")
	g.note=true
	await snap("station-map")
	g.note=false
	service.phase=service.PRINTING
	service.stamp=8.3
	g.pitch=.02
	await place(1,Vector3(0,0,-1.41),0)
	await snap("inspector")
	var bear=g.level.clerk
	check(bear.root.visible and bear.photograph.is_visible_in_tree(),"inspector presents ticket")
	verify(bear.outfit)
	service.phase=service.REFUND
	service.stamp=5.
	await place(1,Vector3(-13.21,0,3.68),1.49)
	await snap("refund")
	check(g.level.train.outside.size()==26 and g.level.passengers.active,"platform passenger costumes")
	verify(g.level.passengers)
	service.phase=service.RUN
	service.stamp=6.8
	r.keeper_pos=Vector3(0,0,1.8)
	r.keeper_heading=0.
	await place(1,Vector3(0,0,5.1),0.)
	g.pitch=-.1
	await snap("bear")
	service.caught_at=9.55
	service.victim=0
	await snap("bearclose")
	check(g.face_attack and bear.scare.visible,"inspector catch")
	verify(bear.near_outfit)
	service.victim=-1
	service.phase=service.BOARD
	service.stamp=5.4
	await place(1,Vector3(3.56,0,-11.38),.714)
	g.level.train.turn_at=7.
	await snap("platform")
	check(g.level.train.outside[0].get_child(-1).rotation.y>1. and g.level.train.outside[0].get_child(-1).get_child(-1).visible,"waiting passengers turn in costume")
	await frame()
	r.outcome=R.WON
	r.sync_progress()
	g.level.train.end_time=1.99
	await snap("train")
	check(g.level.conductor.active and g.level.train.outside.size()==26,"same send-off and passengers")
	r.restart()
	await frame()
	check(g.in_yard and r.courtyard,"transfer to courtyard")
	r.time_passed=12.
	var yard=r.yard
	yard.rear=true
	await place(1,Vector3(0,0,-18.3),0.)
	await snap("laundry")

	g.note=true
	await snap("rear-map")
	g.note=false
	yard.rear=false
	yard.round_idx=1
	yard.frames=3
	await place(1,Vector3(0,0,8.),0.)
	await snap("cat-print")
	yard.round_idx=0
	yard.wrong=2
	yard.phase=yard.RETREAT
	yard.stamp=r.time_passed-.62
	g.pitch=-.081
	await place(1,Vector3(9,0,-10.16),PI)
	await snap("linen")
	check(g.level.soft_mask.visible and g.level.sheet_suit.active,"sheet keeps approaching in costume")
	yard.phase=yard.EXIT
	yard.target=1
	g.pitch=.196
	await place(1,Vector3(0,0,.388),0.)
	await snap("visitor")
	check(g.level.pointer.visible and g.level.visitor_suit.active,"visitor points in costume")
	verify(g.level.visitor_suit)
	r.outcome=R.WON
	r.sync_progress()
	r.restart()
	await frame()
	check(g.in_early and r.early and r.peers.size()==1,"transfer to early shift")
	r.time_passed=5.
	g.pitch=-.08
	await place(1,Vector3(-4.8,0,2.31),0.)
	r.shift.phase=r.shift.READY
	await place(1,Vector3(-17,0,4.33),0.)
	await snap("circuit")
	g.note=true
	await snap("board-map")
	g.note=false
	await place(1,Vector3(-4.8,0,2.31),0.)
	r.shift.phase=r.shift.MASKED
	r.shift.stamp=3.5
	await snap("early")
	check(g.keeper.outfit.active and g.level.display.get_shader_parameter("cotton"),"monitor and keeper use soft appearance")
	g.switch_cotton()
	await frame()
	await frame()
	await get_tree().process_frame
	await get_tree().process_frame
	check(not g.keeper.outfit.active and not g.level.display.get_shader_parameter("cotton"),"restore early shift original")
	g.switch_cotton()
	print("COTTON TESTS FAILED ",errors)
	g.set_process(false)
	r.shutdown()
	g.stop_audio()
	# Allow the final mix to release the WAV and Ogg playbacks before exit.
	await get_tree().create_timer(.4).timeout
	get_tree().quit(errors)
