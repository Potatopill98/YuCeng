extends "res://tests/garage.gd"

const S=preload("res://rail/service.gd")
var b

func run(root):
	g=root
	r=g.game
	started=Time.get_ticks_msec()
	for i in 3: press(KEY_RIGHT)
	check(g.chapter==3,"select rail")
	press(KEY_ENTER)
	await frame()
	await frame()
	b=r.service
	check(r.rail and g.in_rail,"station ready")
	if "--rail-view" in g.args: await gallery()
	else: await route_test()
	g.stop_audio()
	r.shutdown()
	print("RAIL TESTS FAILED ",errors)
	get_tree().quit(errors)

func gallery():
	g.set_physics_process(false)
	r.time_passed=12.
	await capture("rail-start",0,16.8,0.)
	b.phase=S.CHECK
	await capture("rail-hall",0,8.,0.,-.09)
	await capture("rail-empty",-6.,3.81,1.57,-.1)
	b.phase=S.PRINTING
	b.stamp=11.3
	await capture("rail-glimpse",0,-1.86,0.)
	b.stamp=10.4
	await capture("rail-glass",0,-2.06,0.,.044)
	b.phase=S.REFUND
	b.stamp=8.
	await capture("rail-room",-6.,3.81,1.57,-.1)
	await capture("rail-crowd",-13.21,3.68,1.49)
	await capture("rail-choice",1.,-1.85,-1.43)
	g.note=true
	await capture("rail-map",1.,-1.85,0.)
	g.note=false
	b.phase=S.RUN
	b.office=0
	b.stamp=11.
	r.keeper_pos=Vector3(-13,0,-2.56)
	await capture("rail-leap",-13,.27,0.,.16)
	b.stamp=8.
	r.keeper_pos=Vector3(-11,0,.11)
	await capture("rail-hunt",-10,3.,.24)
	await capture("rail-return",-8,3.,-2.21)
	b.phase=S.REFUND
	b.victim=0
	b.caught_at=11.68
	await capture("rail-catch",-10,3.,.24)
	b.victim=-1
	b.phase=S.BOARD
	b.stamp=5.
	await capture("rail-train",3.72,-9.98,.644,-.09)
	r.time_passed+=1.77
	await capture("rail-turn",3.56,-11.38,.714)
	await capture("rail-board",.08,-11.5,0.)
	await capture("rail-car",-1.41,-15.5,-1.53)
	r.outcome=R.WON
	r.sync_progress()
	g.level.train.end_time=2.1
	await capture("rail-extra",0,-15.71,PI)
	g.level.train.end_time=3.
	await capture("rail-end",0,-15.71,PI)

func route_test():
	await hike(0,11.84)
	await use_target(S.GATE)
	check(b.phase==S.CHECK,"duplicate printed")
	await hike(0,16.8)
	for side in [-1,1]:
		await hike(3.6*side,16.8)
		await hike(3.6*side,14.4)
		await hike(10*side,14.4)
		if not b.restored():
			r.local_axis=Vector2(side,0)
			r.local_fast=true
			var limit=0.
			for i in 150:
				if i==39: press(KEY_SPACE)
				await frame()
				limit=maxf(limit,absf(r.peers[1].p.x))
			r.local_fast=false
			r.local_axis=Vector2.ZERO
			check(limit<11.7,"standing sprint, second push and jump stopped at "+str(limit))
			if errors: return
			await hike(10*side,14.4)
		r.local_sneak=true
		await hike(13*side,15)
		r.local_sneak=false
		await hike(13*side,20.66)
		await hike(22*side,20.66)
		await hike(22*side,13.)
		if side<0:
			var mask=light_solution(b)
			for i in 4:
				if mask&(1<<i):
					await hike(g.annex.point(0,6+i).x,13.)
					await use_target(6+i)
			check(b.lights==15,"paired switches")
		else:
			await hike(g.annex.point(0,10).x,13.)
			await use_target(10)
			for i in 300: await frame()
			for i in 4:
				var obj=11+b.signal_key(3-i)
				await hike(g.annex.point(0,obj).x,13.)
				await use_target(obj)
			check(b.restored(),"reverse telegram")
		await hike(22*side,20.66)
		await hike(13*side,20.66)
		await hike(13*side,15)
		check(g.annex.powered==(not b.restored()),"gate follows service")
		r.local_sneak=not b.restored()
		await hike(10*side,15)
		r.local_sneak=false
		await hike(3.6*side,14.4)
		await hike(3.6*side,16.8)
		await hike(0,16.8)
	await hike(0,-1.84)
	await use_target(S.DESK)
	check(b.phase==S.PRINTING,"printing")
	await use_target(S.DESK)
	check(b.phase==S.PRINTING,"wait for print")
	for j in 148: await frame()
	await use_target(S.DESK)
	check(b.phase==S.REFUND,"received receipt")
	await hike(0,1.)
	await hike(13.,1.)
	await hike(13.,-1.8)
	b.later=0
	await use_target(S.EAST)
	r.add_player(2)
	check(b.mistakes==1 and b.phase==S.REFUND,"first wrong ticket")
	for i in 115: await frame()
	await use_target(S.EAST)
	check(b.phase==S.RUN and not b.accepted,"second mistake pursuit")
	for i in 241:
		await frame()
		if b.victim>=0: break
	g._process(.017)
	check(g.face_attack and not r.active(),"caught by inspector")
	for i in 104: await frame()
	check(r.peers[1].down and b.phase==S.REFUND and r.peers[1].p.z<0.,"stays at ticket window")
	await place(2,r.peers[1].p+Vector3.BACK,0.)
	r.apply_action(2,r.HELP,1)
	check(r.active(),"inspector rescue")
	await hike(13.,1.)
	await hike(0,1.)
	await hike(-13.,1.)
	await hike(-13.,-1.8)
	await use_target(S.WEST)
	check(b.phase==S.RUN and b.accepted,"correct triggers chase")
	r.local_fast=true
	await hike(-7.64,3.74)
	await hike(-1.52,6.45)
	await hike(0,8.83)
	r.local_fast=false
	await use_target(S.GATE)
	check(b.phase==S.BOARD and r.awake_at<0,"seal")
	await hike(0,1.)
	await hike(3.34,1.)
	await hike(3.34,-11.55)
	await hike(0,-11.55)
	await hike(0,-15.73)
	await use_target(S.TRAIN)
	check(r.outcome==R.PLAY,"wait for team")
	var wire=preload("res://office/wire.gd").new()
	var remote=R.new()
	remote.host=false
	var packet=wire.state(r,{stamp=0,ack=0,id=2,notes=[]})
	check(wire.accept_state(remote,packet) and remote.rail and remote.service.phase==S.BOARD and remote.service.serial==b.serial and remote.service.accepted,"rail packet")
	remote.free()
	await place(2,Vector3(-.6,0,-15.7),0.)
	await use_target(S.TRAIN)
	check(r.outcome==R.WON,"all aboard")
	press(KEY_ENTER)
	await frame()
	check(r.active() and r.courtyard and g.in_yard and r.yard.phase==r.yard.READY and not r.rail,"continue to family courtyard")
