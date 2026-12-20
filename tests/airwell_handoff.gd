extends SceneTree
## Run in a fresh QA profile. Position the test crew at the authored last metre
## of the runout. Leave the victory predicate, receipt, input and transition live.
var checks:=0
var failures:=0
var args:=OS.get_cmdline_user_args()

func _initialize():
	var sandbox:=OS.get_environment("YUCENG_QA_ROOT").replace("\\","/").to_lower()
	var app:=ProjectSettings.globalize_path("user://").replace("\\","/").to_lower()
	if sandbox.is_empty() or not app.begins_with(sandbox+"/app/") or FileAccess.file_exists("user://shift.cfg"):
		printerr("Use an isolated fresh profile")
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,detail:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)
	else:print("PASS ",detail)
	return ok

func tap(k:Key):
	for down in [true,false]:
		var ev:=InputEventKey.new()
		ev.pressed=down
		ev.keycode=k
		ev.physical_keycode=k
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame

func ticks(n):
	for i in n:await physics_frame

func snap(label):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_environment("YUCENG_QA_ROOT")+"/shots/"+label+".jpg",.94)

func run():
	var picker=load("res://office/chapter_picker.gd")
	var catalog=picker.Catalog
	check(picker.VISIBLE_COUNT==29 and catalog.count()==29,"29 active entries")
	var ids:=[]
	for index in picker.VISIBLE_INDICES:
		ids.append(catalog.number_at(index))
		var path:String=catalog.scene_at(index)
		check(ResourceLoader.exists(path,"PackedScene") and load(path).can_instantiate(),"load "+str(catalog.number_at(index))+" "+path)
	check(ids==range(1,11)+range(12,31),"unique authored IDs")
	check(picker.menu_step(7,1)==8 and picker.menu_step(8,1)==catalog.index_of(10) and picker.menu_step(catalog.index_of(10),1)==catalog.index_of(12),"8 to 9 to 10 to 12")
	var mirror=catalog.index_of(10)
	check(picker.host_route(mirror)==picker.HostRoute.MIRROR and ResourceLoader.exists(picker.MIRROR_ROOM,"PackedScene") and picker.standalone_scene(mirror)=="res://mirror_show/show.tscn","chapter 10 modes")
	check(picker.standalone_scene(8)=="res://airwell/bridge.tscn" and picker.floodworks_dev_available(8),"chapter 9 modes")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await ticks(24)
	await tap(KEY_L)
	await tap(KEY_HOME)
	for i in 7:await tap(KEY_DOWN)
	await ticks(5)
	await snap("list")
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await ticks(35)
	var g=current_scene
	if not check(g.in_runout and g.game.host and not g.game.online,"entered 8 solo"):quit(3);return
	var r=g.game
	var law=r.runout
	var a=r.peers[r.me]
	var track=g.level.track
	law.phase=law.FLEE
	law.opened=r.time_passed
	law.admitted=1<<a.slot
	law.owners[a.slot]={peer=r.me,body=r.bodies[r.me].get_instance_id()}
	a.p=track.at(track.total-.25)
	r.bodies[r.me].position=a.p
	law.simulate(r,1./60.)
	r.sync_progress()
	if not check(r.outcome==r.WON and law.safe==law.admitted,"exit sensor awarded receipt"):quit(4);return
	await ticks(312)
	await snap("receipt")
	if args.has("--click"):
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=true
		mouse.position=g.hud.size*.5+Vector2(-513.,52.)*minf(g.hud.size.x/1600.,g.hud.size.y/900.)
		check(g.hud.overlay_at(g.hud.to_sheet(mouse.position))==0,"click hits Continue")
		root.push_input(mouse,true)
		mouse.pressed=false
		root.push_input(mouse,true)
	else:await tap(KEY_ENTER)
	for i in 180:
		if current_scene!=null and current_scene.scene_file_path=="res://airwell/bridge.tscn":break
		await process_frame
	await ticks(22)
	if not check(current_scene!=null and current_scene.scene_file_path=="res://airwell/bridge.tscn","8 receipt to 9"):quit(5);return
	var room=current_scene
	if not room.locked:await tap(KEY_ESCAPE)
	check(room.shift.menu.sheet_number==9 and not room.flow.open(),"fresh duty sheet 09")
	await snap("airwell")
	await tap(KEY_ESCAPE)
	await tap(KEY_Q)
	await ticks(22)
	check(current_scene.scene_file_path=="res://office.tscn" and current_scene.chapter==8,"return selection on 9")
	await tap(KEY_RIGHT)
	check(current_scene.chapter==catalog.index_of(10),"next selection 10")
	current_scene.queue_free()
	await ticks(24)
	print("HANDOFF checks=",checks," failures=",failures)
	quit(failures)
