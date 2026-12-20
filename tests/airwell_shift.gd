extends SceneTree
## Run headless at 60 physics ticks in a fresh isolated user directory.
var failed:=0
var checks:=0

func _initialize():
	var sandbox:=OS.get_environment("YUCENG_QA_ROOT").replace("\\","/").to_lower()
	var app:=ProjectSettings.globalize_path("user://").replace("\\","/").to_lower()
	if sandbox.is_empty() or not app.begins_with(sandbox+"/app/") or FileAccess.file_exists("user://shift.cfg"):
		printerr("Use a fresh QA profile")
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func tick(n:=4):
	for i in n:await physics_frame

func tap(k:Key):
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=k
		event.keycode=k
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await tick(2)

func enter():
	await tap(KEY_L)
	await tap(KEY_HOME)
	for i in 8:await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await tick(25)
	check(current_scene.scene_file_path=="res://airwell/bridge.tscn","title to 9")
	if not current_scene.locked:await tap(KEY_ESCAPE)
	return current_scene

func hydraulics():
	var r=load("res://airwell/floodworks_more_rules.gd").new()
	var at:=Vector3(7.2,-3.22,-42.)
	for axis in [Vector2.UP,Vector2.LEFT,Vector2.ONE,Vector2(.5,0)]:
		var v:=Vector3.ZERO
		for i in 60:v=r.swim_velocity(at,v,axis,.71,1./60.,false,false)
		print("SWIM ",axis," m/s ",v.length())
		check(absf(v.length()-3.25*2./3.*minf(1.,axis.length()))<.001,"horizontal pace")
	check(r.swim_velocity(at,Vector3.UP,Vector2.ZERO,0.,.05,false,false).y==0.,"release holds depth")
	check(r.swim_velocity(at,Vector3.ZERO,Vector2.ZERO,0.,.05,false,true).y>0.,"explicit ascent")
	r.time=1.76
	var raw:float=r.zone_pulse(1,2)
	var c:float=r.zone_pulse(2,0)
	var pad:=Vector3(11.8,7.25,-118.34)
	r.sample_bypass(.99,pad,true)
	r.sample_bypass(.2,pad,false)
	r.sample_bypass(.51,pad,true)
	check(not r.bypass,"plate requires sustained contact")
	r.sample_bypass(.71,pad,true)
	check(r.bypass and raw>.9 and is_equal_approx(r.zone_pulse(1,2),raw*.18) and r.zone_pulse(2,0)==c,"only downstream B reduced")
	var vent:=Vector3(5.,10.75,-190.60)
	check(r.blowback(vent,false,false)>4. and r.blowback(vent,true,false)==0. and r.blowback(vent,false,true)==0.,"crouch or brace")
	r.time=.7
	check(r.blowback(vent,false,false)==0.,"warning is safe")
	r.time=2.
	r.gate=true
	check(r.discharge()==0.,"exhaust disables header")

func run():
	hydraulics()
	change_scene_to_file("res://office.tscn")
	await tick(24)
	await tap(KEY_EQUAL)
	await tap(KEY_EQUAL)
	var room=await enter()
	var menu=room.shift.menu
	check(absf(menu.prefs[4]-.0025)<.00001,"sensitivity from title")
	await tap(KEY_H)
	await tap(KEY_V)
	check(room.guidance and room.uniforms.shoulder,"H and V")
	await tap(KEY_TAB)
	check(not room.locked and menu.page=="map" and menu.info.people.size()==1,"map roster")
	await tap(KEY_TAB)
	await tap(KEY_M)
	check(room.locked and AudioServer.is_bus_mute(0),"resume and mute")
	await tap(KEY_ESCAPE)
	await tap(KEY_SPACE)
	check(not room.locked and menu.page=="pause","jump blocked during pause")
	await tap(KEY_O)
	check(menu.page=="settings","settings")
	await tap(KEY_ESCAPE)
	await tap(KEY_Q)
	await tick(24)
	check(current_scene.scene_file_path=="res://office.tscn","back to title")
	room=await enter()
	check(room.guidance and room.uniforms.shoulder and room.shift.menu.prefs[3],"re-entry preferences")
	current_scene.queue_free()
	await tick(20)
	print("SHIFT checks=",checks," failed=",failed)
	quit(1 if failed else 0)
