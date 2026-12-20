extends "res://tests/garage.gd"

const B=preload("res://bath/ritual.gd")

func run(root):
	g=root
	r=g.game
	started=Time.get_ticks_msec()
	press(KEY_RIGHT)
	press(KEY_RIGHT)
	check(g.chapter==2,"select bath")
	press(KEY_ENTER)
	await frame()
	await frame()
	check(g.in_bath and r.bath and not r.garage,"bath ready")
	if "--perf-low" in g.args:
		g.quality=0
		g.apply_settings()
		await get_tree().process_frame
		await get_tree().process_frame
		check(g.level.reflection.viewport.size==Vector2i(448,252),"low mirror size with real menu and scene")
	if "--bath-view" in g.args: await gallery()
	else: await route_test()
	g.stop_audio()
	r.shutdown()
	print("BATH TESTS FAILED ",errors)
	get_tree().quit(errors)

func gallery():
	g.set_physics_process(false)
	var b=r.ritual
	r.time_passed=10.
	await capture("bath-start",0,12,0.)
	await capture("bath-lockers",.2,9.,-1.34,-.17)
	await capture("bath-hall",8.,3.64,.59,-.13)
	await capture("bath-shower",6.,-2.,-1.31,-.13)
	await capture("bath-doors",0,-4.,PI,-.08)
	await capture("bath-sinks",2.,-4.13,.21,-.11)
	g.focus_id=B.MIRROR
	await capture("bath-glass",0,-8.49,0.)
	b.answer=1
	b.wiping=0
	b.pressure=1.15
	await capture("bath-early",0,-8.49,0.)
	b.revealed=true
	for p in [2.02,2.93,3.49]:
		b.pressure=p
		await capture("bath-mirror"+str(p),0,-8.49,0.)
	await capture("bath-side",1.4,-8.87,.83)
	b.stage=1
	b.pressure=2.17
	b.answer=2
	await capture("bath-west",-6,-8.89,0.)
	b.stage=2
	b.pressure=1.81
	b.answer=0
	await capture("bath-east",6,-8.75,0.)
	b.stage=0
	g.focus_id=-1
	b.wiping=-1
	b.pressure=0.
	b.victim=0
	b.attack_at=9.71
	await capture("bath-scare",0,-8.49,0.)
	b.stage=2
	b.victim=-1
	g.note=true
	await capture("bath-map",0,-8.49,0.)
	g.note=false
	b.stage=4
	g.level.cabinet.rotation.y=-1.89
	await capture("bath-ticket",-3.66,11.83,.24,-.2)
	r.outcome=R.WON
	r.sync_progress()
	await capture("bath-end",0,13.,PI)

func cross_to_mirrors():
	await hike(0,9.04)
	await hike(10.96,9.04)
	await hike(10.96,5.3)
	await hike(7.95,5.3)
	await hike(7.95,-7.9)
	await hike(0,-8.46)

func wipe(n):
	r.local_wipe=true
	for i in n: await frame()
	r.local_wipe=false
	await frame()
	await frame()

func push(index):
	await hike((index-1)*4.6,2.)
	r.local_yaw=PI
	await use_target(B.STALL)

func route_test():
	var b=r.ritual
	await cross_to_mirrors()
	check(g.focus_id==B.MIRROR,"mirror focus")
	r.add_player(2)
	await wipe(222)
	check(b.victim==0 and g.face_attack and not r.active(),"held too long")
	for i in 96: await frame()
	check(r.peers[1].down and not b.revealed and r.peers[1].p.z< -7.,"down near mirror")
	await place(2,r.peers[1].p+Vector3.BACK,0.)
	r.apply_action(2,r.HELP,1)
	check(r.active(),"rescued near mirror")
	await wipe(123)
	check(b.revealed and b.wiping==-1,"release after clue")
	press(KEY_R)
	for i in 58: await frame()
	check(b.pressure==0. and b.revealed,"steam preserves clue")
	await hike(0,2.)
	var wrong=(b.answer+1)%3
	await push(wrong)
	check(b.failed==(1<<wrong) and r.peers[1].down,"wrong door")
	for i in 99: await frame()
	await place(2,r.peers[1].p+Vector3.FORWARD,0.)
	r.controls[2][1]=PI
	await frame()
	await frame()
	r.apply_action(2,r.HELP,1)
	check(r.active(),"rescued at stall")
	await hike(0.,2.)
	for i in 3:
		var x=B.MIRRORS[i].x
		await hike(x,-8.4)
		await wipe(123)
		check(b.pressure>B.READ and b.revealed and b.wiping==-1,"mark "+str(i))
		if i==1: bath_packet()
		await hike(x,2.)
		await push(b.answer)
		check(b.stage==i+1 and b.failed==0,"solved "+str(i))
		if i<2:
			await hike(B.MIRRORS[i+1].x,2.)
	await hike(6.,2.)
	await hike(6.,-8.46)
	var wrong_rope=(b.stamp(2)+1)%3
	await hike(B.MIRRORS[wrong_rope].x+2.28,-8.46)
	await use_target(B.ROPE)
	check(b.released==0,"wrong valve reset")
	for j in 3:
		var i=b.stamp(2-j)
		await hike(B.MIRRORS[i].x+2.28,-8.46)
		await use_target(B.ROPE)
		check(b.released==j+1,"reverse rope "+str(j))
	await hike(7.95,-8.46)
	await hike(7.95,2.)
	await hike(7.95,5.3)
	await hike(10.96,5.3)
	await hike(10.96,9.04)
	await hike(0,9.04)
	await hike(0,11.37)
	await hike(-4,11.37)
	await use_target(B.CABINET)
	check(b.stage==4,"ticket")
	await hike(0,11.37)
	await hike(0,13.4)
	r.local_yaw=PI
	await use_target(B.GATE)
	check(r.outcome==R.WON,"bath complete")
	press(KEY_ENTER)
	await frame()
	check(g.in_rail and r.rail and r.active() and r.service.phase==r.Service.ENTRY,"transfer to rail")

func bath_packet():
	var wire=preload("res://office/wire.gd").new()
	var remote=R.new()
	remote.host=false
	var packet=wire.state(r,{stamp=0,ack=0,id=2,notes=[]})
	check(wire.accept_state(remote,packet) and remote.bath and remote.ritual.revealed and remote.ritual.stage==1 and remote.ritual.answer==r.ritual.answer,"WAN bath state")
	remote.local_wipe=true
	check(wire.accept_input(r,{stamp=0,ack=0,id=2,notes=[]},wire.input(remote)) and r.controls[2][6],"WAN wipe")
	r._left(2)
	remote.free()
