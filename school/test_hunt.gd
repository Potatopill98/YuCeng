extends SceneTree
# Exercise the real office scene, actor controllers, authority, wire, roster
# and rescue priority. Place fixtures at the beginning of each scenario only.
const Scene=preload("res://office.tscn")
const Wire=preload("res://office/wire.gd")
const S=preload("res://school/service.gd")
var g
var r
var b
var errors=0
func _initialize(): call_deferred("run")
func frames(n):
	for j in n: await physics_frame
func check(ok,title):
	print("OK " if ok else "FAIL ",title)
	if not ok: errors+=1
func seat(id,x,y,z):
	var a=r.peers[id]
	a.p=Vector3(x,y,z)
	r.bodies[id].reset(a,0)
	a.alt=y
	a.p.y=0.
	a.down=false
	a.grace=0.
func drive(n,host_dir,second_dir):
	r.local_axis=Vector2(0,host_dir)
	r.local_fast=true
	r.local_yaw=0.
	for j in n:
		r.controls[2]=[Vector2(0,second_dir),0.,true,false,r.time_passed,0.,false,false,0]
		await physics_frame
	r.local_axis=Vector2.ZERO
	r.controls[2][0]=Vector2.ZERO
func red():
	b.history.clear()
	b.phase=S.ROLL
	b.started=r.time_passed-5.94
	b.wave=-1
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../shots/"+tag+".jpg"),.94)
func wire(label):
	var codec=Wire.new()
	var remote=load("res://office/round.gd").new()
	remote.host=false
	var packet=codec.state(r,{id=2,stamp=0,ack=0,notes=[]})
	var ok=codec.accept_state(remote,packet)
	check(ok and remote.school.fault_bits==b.fault_bits and remote.peers[2].down==r.peers[2].down and remote.school.spots[1].distance_to(b.spots[1])<.001,label)
	remote.free()
func run():
	g=Scene.instantiate()
	root.add_child(g)
	g.testing=true
	await frames(3)
	g.chapter=6
	g.begin(0)
	await frames(6)
	r=g.game
	b=r.school
	r.add_player(2)
	r.add_player(3)
	await frames(360)
	seat(1,-3,0,5.2)
	seat(2,3,0,5.2)
	seat(3,6,0,5.2)
	red()
	await frames(3)
	await drive(6,-1,0)
	check(b.fault_bits==1 and b.spots[0].z< -2.,"one puppet starts in building")
	await drive(20,0,0)
	check(b.fault_bits==1 and g.level.siren.playing,"alarm persists after stopping")
	await drive(7,0,-1)
	check(b.fault_bits==3 and g.level.roster.active==3,"second offender has independent pursuit")
	wire("WAN encodes two active paths")
	await drive(70,1,0)
	check(r.peers[1].p.z>=S.WHITE and b.fault_bits==2 and b.signal_at(r.time_passed)==S.STOP,"P1 clear while P2 chased")
	await snap("school")
	await drive(180,0,0)
	check(r.peers[2].down and r.peers[2].p.z<6. and not r.peers[3].down,"P2 fell in place, P3 untouched")
	check(not b.fault_bits and not g.level.siren.playing,"bell resumes after last contact")
	wire("WAN encodes fallen player")
	seat(1,3.,0.,r.peers[2].p.z+1.)
	await frames(105)
	g.look_for_target()
	check(g.focus_id==r.HELP and g.target_id==2,"E prioritizes downed player")
	g.interact()
	await frames(3)
	check(not r.peers[2].down and r.peers[2].grace>2.,"rescue on host")
	seat(2,3.,3.25,.18)
	seat(1,3.,0.,.19)
	red()
	await frames(3)
	await drive(6,0,-1)
	await drive(330,0,0)
	check(r.peers[2].down and absf(r.peers[2].alt-3.25)<.12,"on upper floor after catch")
	check(not r.revivable(1,2),"no rescue through ceiling")
	seat(1,3.,3.25,.98)
	await frames(5)
	g.look_for_target()
	g.interact()
	await frames(5)
	check(not r.peers[2].down and r.peers[2].alt>3.1,"upper rescue stays upstairs")
	print("PUPPET TEST ERRORS ",errors)
	g.stop_audio()
	r.shutdown()
	g.queue_free()
	await frames(5)
	quit(errors)
