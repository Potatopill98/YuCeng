extends SceneTree
# Dev-only offscreen camera scouting. Navigation is verified separately in test_route.
const Floor=preload("res://office.tscn")
var g
var r
var out="res://../qa/school/"
var photos=0
var fails=0

func _initialize(): go.call_deferred()

func step(n):
	for i in n: await process_frame

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g.testing=false
	g._input(e)
	g.testing=true

func shot(tag):
	await step(5)
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	if frame and not frame.is_empty() and frame.save_jpg(out+tag+".jpg",.932)==OK:
		print("PHOTO ",tag," ",frame.get_size()," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		photos+=1
	else: fails+=1

func lookout(from,to,tag):
	g.cam.position=from
	g.cam.look_at(to)
	await shot(tag)

func go():
	out=ProjectSettings.globalize_path("res://").path_join("../qa/school/").simplify_path()+"/"
	g=Floor.instantiate()
	root.add_child(g)
	g.testing=true
	r=g.game
	await step(4)
	for j in g.CHAPTERS.size():
		if g.chapter==6: break
		key(KEY_LEFT)
	key(KEY_ENTER)
	await step(9)
	if not g.in_school or not r.school:
		printerr("not in school")
		quit(1)
		return
	await shot("entrance")
	key(KEY_TAB)
	await shot("plan")
	key(KEY_TAB)
	g.set_physics_process(false)
	g.set_process(false)
	g.kit.hide_kit()
	g.hud.hide()
	var b=r.school
	b.phase=b.ROLL
	b.started=0.
	r.time_passed=1.5
	g.level.update_school(g,.6)
	await lookout(Vector3(0,1.62,13.86),Vector3(0,3.39,0),"campus")
	await lookout(Vector3(-14.87,1.602,-2.84),Vector3(-18,1.02,-7.81),"room101")
	await lookout(Vector3(-15.49,1.60,-6.47),Vector3(-18.36,.745,-8.59),"white_circle")
	await lookout(Vector3(-26.95,1.6,.42),Vector3(-26.95,4.23,-8.38),"stairs")
	r.time_passed=6.28
	g.level.update_school(g,.54)
	await lookout(Vector3(-20.89,1.624,.02),Vector3(-4.9,1.9,-1.),"hall")
	g.hud.show()
	g.hud.queue_redraw()
	await shot("red_example")
	g.hud.hide()
	await lookout(Vector3(.65,1.578,1.602),Vector3(0,1.52,-3.87),"guard")
	await lookout(Vector3(20.21,4.81,.31),Vector3(8.,4.55,.52),"upper")
	b.marks=7
	b.phase=b.REPLAY
	g.level.update_school(g,.42)
	await lookout(Vector3(17.88,4.84,-5.53),Vector3(18,4.35,-9.12),"pa")
	await lookout(Vector3(16.91,4.87,-6.72),Vector3(18.,4.728,-8.92),"controls")
	await lookout(Vector3(1.63,4.82,.38),Vector3(0,1.29,16.88),"ground")
	g.stop_audio()
	r.shutdown()
	g.queue_free()
	await step(4)
	print("SCHOOL VISUALS ",photos," failures=",fails)
	quit(fails)

