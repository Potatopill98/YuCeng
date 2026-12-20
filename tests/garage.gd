extends "res://tests/office.gd"

const T=preload("res://garage/traffic.gd")

func run(root):
	g=root
	r=g.game
	started=Time.get_ticks_msec()
	press(KEY_RIGHT)
	check(g.select_garage,"menu selects B1")
	press(KEY_ENTER)
	await frame()
	await frame()
	check(g.in_garage and r.garage and g.level.phase==T.DRAIN,"garage ready")
	if "--garage-view" in g.args: await gallery()
	else: await route_test()
	g.stop_audio()
	r.shutdown()
	print("GARAGE TESTS FAILED ",errors)
	get_tree().quit(errors)

func capture(key,x,z,yaw,pitch=-.06):
	g.pitch=pitch
	await place(1,Vector3(x,0,z),yaw)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	check(img.save_jpg("res://.godot/"+key+".jpg",.95)==OK,"captured "+key)

func gallery():
	g.set_physics_process(false)
	r.time_passed=1.6
	await capture("elevator",0,24,0)
	r.time_passed=5.
	r.traffic.speed=6.65
	r.traffic.position=Vector3(-6,0,15)
	r.traffic.footprints=0.
	await capture("entry",0,24,0)
	await capture("car",1,18.8,1.04,-.16)
	r.traffic.position=Vector3(-19,0,15)
	await capture("ghost-far",1,18.8,1.33,-.09)
	r.traffic.position=Vector3(-8,0,15)
	await capture("ghost-mid",1,18.8,1.19,-.09)
	r.traffic.cart_at=3.5
	r.traffic.position=Vector3(-1,0,15)
	await capture("ghost-near",1,18.8,.83,-.16)
	r.traffic.position=Vector3(3,0,15)
	await capture("ghost-side",1,18.8,0.,-.2)
	r.traffic.position=Vector3(8,0,15)
	await capture("ghost-back",1,18.8,-.85,-.16)
	await capture("pump",17,11.8,-.51)
	await capture("shutter",-13,-1,.2)
	await capture("road",18,4.8,1.31,-.23)
	await capture("booth",-9,-14,.36)
	r.traffic.phase=T.TOLL
	r.traffic.checkpoint=true
	r.sync_progress()
	g.level.watcher.booth=true
	g.level.watcher.booth_at=r.time_passed-1.2
	await capture("window",-11,-18.13,0.,.11)
	r.traffic.phase=T.LEAVING
	r.traffic.pursuit.begin(r,Vector3(-14,0,-18.9))
	r.keeper_heading=1.28
	r.time_passed+=2.
	await capture("chase",-11,-18,1.28,-.06)
	r.traffic.pursuit.hide(r)
	r.peers[1].down=true
	r.peers[1].marked=true
	g.level.watcher.catch_view(g,.016)
	g.level.watcher.elapsed=.19
	await capture("face",-11,-18,1.28)
	r.peers[1].down=false
	r.peers[1].marked=false
	g.reading=2
	await capture("record",-12.4,-18.4,0.)
	g.reading=-1
	r.traffic.phase=T.CLEAR
	g.level.status(r.traffic)
	g.level.set_openings(1.5)
	await capture("exit",7,-16,-.35)
	r.outcome=R.WON
	r.sync_progress()
	await capture("receipt",11,-26.5,0.)
	r.outcome=R.PLAY
	r.sync_progress()
	g.note=true
	await capture("plan",0,20,0)

func hike(x,z):
	var dest=Vector3(x,0,z)
	var limit=ceil(dest.distance_to(r.peers[1].p)*32)+95
	r.local_yaw=0.
	for i in limit:
		var d=dest-r.peers[1].p
		if d.length()<.07: break
		r.local_axis=Vector2(d.x,d.z).normalized()
		await frame()
		if r.outcome!=R.PLAY: break
	r.local_axis=Vector2.ZERO
	await frame()
	check(r.peers[1].p.distance_to(dest)<.14,"walk to "+str(dest)+" reached "+str(r.peers[1].p))
	if errors>0: get_tree().quit(1)

func use_target(object):
	g._process(.016)
	await frame()
	await frame()
	check(g.focus_id==object,"focus "+str(object))
	press(KEY_E)
	await frame()
	await frame()

func shine(interrupt:=false):
	check(r.awake_at>=0,"pursuer active")
	if interrupt:
		for i in 100:
			var aim=r.keeper_pos-r.peers[1].p
			r.local_yaw=atan2(-aim.x,-aim.z)
			r.local_lit=true
			await frame()
			if r.alarm_until>=0. and r.time_passed-r.alarm_until>=.86:break
		check(r.alarm_until>=0. and r.awake_at>=0.,"original exposure is insufficient")
		r.local_lit=false
		for i in 3:await frame()
		check(r.alarm_until<0. and r.awake_at>=0.,"beam interruption resets timer")
	var contact:float=-1.
	for i in 165:
		var d=r.keeper_pos-r.peers[1].p
		r.local_yaw=atan2(-d.x,-d.z)
		r.local_lit=true
		await frame()
		if r.awake_at<0: break
		if r.alarm_until>=0.:contact=r.alarm_until
	var exposure:float=r.time_passed-contact
	check(contact>=0. and exposure>=1.56 and exposure<1.61,"continuous beam lasts 1.56 seconds: %.3f"%exposure)
	check(r.awake_at<0 and not r.peers[1].down,"flashlight repels pursuer")
	r.local_lit=false
	r.local_yaw=0.

func route_test():
	var fx=g.level.effects
	var pos=fx.car.position
	fx.sedan.update(fx.car,pos+Vector3.RIGHT*23.,0.)
	check(not fx.sedan.shell.visible,"distant shell invisible")
	fx.sedan.update(fx.car,pos+Vector3.RIGHT*12.,0.)
	var middle=fx.sedan.mat.get_shader_parameter("presence")
	fx.sedan.update(fx.car,pos+Vector3.RIGHT*2.,0.)
	var nearest=fx.sedan.mat.get_shader_parameter("presence")
	check(fx.sedan.shell.visible and nearest<1. and nearest>middle and middle>0.,"shell fades in but stays translucent")
	r.use(0)
	await frame()
	await frame()
	check(r.traffic.phase==T.DRAIN,"remote pump rejected")
	await place(1,Vector3(-3.25,0,19.4),0.)
	await use_target(g.RECORD)
	check(g.reading==0,"read maintenance log")
	press(KEY_E)
	check(g.reading<0,"put away log")
	await place(1,Vector3(0,0,15),0)
	for i in 660:
		await frame()
		if r.outcome==R.LOST: break
	check(r.outcome==R.LOST and r.traffic.horn_at>0,"horn then collision")
	press(KEY_ENTER)
	await frame()
	check(r.peers[1].p.z>23,"retry at lift")
	while r.time_passed<10.: await frame()
	var probe={lit=true,down=false,p=Vector3(4,0,12),pitch=0.,yaw=0.}
	r.keeper_pos=Vector3(4,0,8)
	check(not r.traffic.pursuit.illuminated(r,probe),"column blocks light")
	probe.p.x=1.
	r.keeper_pos.x=1.
	check(r.traffic.pursuit.illuminated(r,probe),"open beam reaches face")
	await hike(0,11.6)
	await hike(18.65,11.6)
	await hike(18.65,8.6)
	await hike(20,8.6)
	await use_target(0)
	check(r.traffic.phase==T.TOLL,"pump")
	await shine(true)
	await hike(18.7,8.6)
	await hike(18.7,3.65)
	await hike(1.8,3.65)
	await shine()
	await hike(-14,3.65)
	await hike(-14,-8)
	check(r.traffic.checkpoint,"through shutter")
	await hike(-14,-17.7)
	await hike(-11,-17.7)
	await use_target(R.DESK)
	check(r.traffic.phase==T.LEAVING,"barrier")
	await shine()
	await hike(10.95,-17.7)
	for i in 2700:
		if r.traffic.phase==T.CLEAR: break
		await frame()
	check(r.traffic.phase==T.CLEAR,"exit unlocked")
	await hike(11,-26.5)
	await use_target(R.LIFT)
	check(r.outcome==R.WON,"receipt")
	r.outcome=R.LOST
	r.traffic.checkpoint=false
	r.sync_progress()
	press(KEY_ENTER)
	await frame()
	check(r.traffic.phase==T.DRAIN and not r.traffic.checkpoint,"clean replay")
	r.traffic.checkpoint=true
	r.outcome=R.LOST
	r.sync_progress()
	r.restart()
	check(r.traffic.phase==T.TOLL and r.peers[1].p.z< -7,"checkpoint retry")
	await place(1,Vector3(-11,0,-17.7),0.)
	r.use(R.DESK)
	var saw_capture=false
	for i in 520:
		await frame()
		if g.face_attack: saw_capture=true
		if r.outcome==R.LOST: break
	check(r.outcome==R.LOST and r.peers[1].get("marked",false),"unlit player caught")
	g._process(.016)
	check(saw_capture,"close encounter before result")
	r.restart()
	check_wire()
	r.outcome=R.WON
	r.sync_progress()
	press(KEY_ENTER)
	await frame()
	check(g.in_bath and r.bath,"continue to bath")

func check_wire():
	var wire=preload("res://office/wire.gd").new()
	r.add_player(2)
	var remote=R.new()
	remote.host=false
	r.traffic.position=Vector3(22,0,1)
	r.peers[1].down=true
	r.peers[1].marked=true
	var packet=wire.state(r,{stamp=0,ack=0,id=2,notes=[]})
	check(wire.accept_state(remote,packet) and remote.garage and remote.traffic.phase==T.TOLL and remote.traffic.checkpoint and remote.traffic.position.is_equal_approx(r.traffic.position),"internet packet roundtrip")
	check(remote.peers[1].down and remote.peers[1].marked,"WAN capture cause")
	var peer={stamp=0,ack=0,id=2,notes=[]}
	wire.queue_action(0,-1)
	check(wire.accept_input(r,peer,wire.input(remote)) and r.action_queue.back()==[2,0,-1],"WAN pump command")
	remote.free()
