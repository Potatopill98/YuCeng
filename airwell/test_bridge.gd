extends SceneTree
var room
var fails:=0
var count:=0
func _initialize() -> void:
	call_deferred("_run")
func check(passed:bool, tag:String) -> void:
	count+=1
	if not passed:
		fails+=1
		print("FAIL: ",tag,"  ",room.player.position)
func key(k:Key, down:bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.pressed=down
	Input.parse_input_event(event)
func aim(angle:float):
	var ev:=InputEventMouseMotion.new()
	ev.relative=Vector2((room.yaw-angle)/.0021,room.pitch/.0021)
	root.push_input(ev,true)
	await physics_frame

func tap(k:Key) -> void:
	key(k,true)
	await physics_frame
	await physics_frame
	key(k,false)
	await physics_frame
func wait_frames(n:int) -> void:
	for i in n: await physics_frame
func walk(x:float,z:float,brace:=false) -> bool:
	if brace: key(KEY_ALT,true)
	for axis in [0,1]:
		var left:float=(x-room.player.position.x) if axis==0 else (z-room.player.position.z)
		if absf(left)<.15: continue
		var k:Key=(KEY_D if left>0 else KEY_A) if axis==0 else (KEY_S if left>0 else KEY_W)
		key(k,true)
		for step in 830:
			var rem:float=(x-room.player.position.x) if axis==0 else (z-room.player.position.z)
			if room.finished or rem*left<=0.0 or absf(rem)<.11: break
			await physics_frame
		key(k,false)
		await physics_frame
	if brace: key(KEY_ALT,false)
	return Vector2(x,z).distance_to(Vector2(room.player.position.x,room.player.position.z))<.30
func capture(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("APPDATA").path_join(name+".png"))
	print("AIRWELL_VIEW ",name," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func check_locomotion() -> void:
	var first:float=room.player.position.z
	key(KEY_W,true)
	await wait_frames(12)
	key(KEY_W,false)
	await wait_frames(1)
	check(absf((first-room.player.position.z)*5.-2.68)<.08,"walk matches chapter bridge timing")
	first=room.player.position.z
	key(KEY_SHIFT,true)
	key(KEY_W,true)
	await wait_frames(12)
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	await wait_frames(1)
	check(first-room.player.position.z>.93 and room.player.gait.stamina<.98 and not room.bracing,"sprint spends stamina without activating brace")
	key(KEY_CTRL,true)
	await wait_frames(15)
	check(room.player.capsule.shape.height<1.30 and absf(room.camera.position.y-1.128)<.026,"crouch shortens bridge body and eye")
	key(KEY_CTRL,false)
	await wait_frames(15)
	key(KEY_ALT,true)
	key(KEY_S,true)
	await wait_frames(12)
	check(not room.bracing and not room.player.gait.fast,"Alt outside the wind zone keeps ordinary movement")
	key(KEY_S,false)
	key(KEY_ALT,false)
	await wait_frames(1)
	var available:float=room.player.gait.stamina
	await tap(KEY_SPACE)
	await wait_frames(5)
	check(room.player.position.y>.30 and is_equal_approx(room.player.gait.stamina,available),"jump uses canonical impulse without stamina cost")
	await wait_frames(44)
	check(await walk(0,11.0),"return to wind test start")

func check_landing_wind() -> void:
	var wet:=preload("res://airwell/floodworks_more_rules.gd").new()
	for span in 3:
		var zones:=wet.winds_for(span)
		for i in zones.size():
			var z:float=zones[i].x
			var at:=Vector3(wet.Survey.center_x(span,z),[wet.FLOOR_Y,wet.B2_Y,wet.C3_Y][span],z)
			var label:="span %d fan %d"%[span+1,i+1]
			wet.time+=fposmod(.65-zones[i].y-wet.time,wet.PERIOD)
			wet.end_climb(true)
			# The crew's per-seat clock is assigned, never advanced locally.
			wet.time+=.9
			check(absf(wet.wind(at))>4. and wet.dry_transport(.016,at,false,false,false)==0.,label+" protects first landing")
			wet.time+=.11
			var push:=wet.dry_transport(.016,at,false,false,false)
			check(push*wet.zone_direction(span,i)>4.,label+" clock restores signed gust")
			check(is_equal_approx(wet.dry_transport(.016,at,false,true,false),push*.085),label+" crouch")
			check(is_equal_approx(wet.dry_transport(.016,at,false,false,true),push*.033),label+" brace")
			wet.bypass=true
			var reduced:=wet.wind(at)
			check(is_equal_approx(reduced,push*(.18 if span==1 and i>=2 else 1.)),label+" B bypass scope")
			wet.bypass=false
			wet.gate=true
			check(wet.wind(at)==0.,label+" 03 stops wind")
			wet.gate=false
	wet.end_climb(true)
	wet.run_clock(1.01)
	check(wet.landing_grip==0.,"solo clock expires protection")
	wet.end_climb(true)
	wet.respawn()
	check(wet.landing_grip==0.,"rescue clears old protection")

func _run() -> void:
	room=load("res://airwell/bridge.tscn").instantiate()
	root.add_child(room)
	current_scene=room
	await wait_frames(8)
	check(room.player.is_on_floor(),"normal spawn on deck")
	check_landing_wind()
	if "--locomotion" in OS.get_cmdline_user_args():await check_locomotion()
	check(room.camera.current and room.uniforms.hands.visible,"native current camera and worker's hands")
	if DisplayServer.get_name()!="headless":
		check(room.foley.speakers.size()==2 and room.foley.speakers.all(func(s):return s.playing),"two original spatial wind loops play")
	await capture("01-arrival")
	var test=room.Flow.new()
	test.clock=1.62
	check(test.sample(11)==0 and test.sample(-2.8)==0 and test.sample(-16)==0,"protected landing decks out of gust")
	var force:float=test.sample(3.6)
	check(force>6.9 and not test.accept(1) and not test.open(),"full gust and reject wrong order")
	check(test.accept(0) and test.sample(3.6)<-6.9 and not test.accept(0),"one valve changes real gust direction once")
	check(test.accept(1) and test.open() and not test.accept(1) and test.sample(3.6)==0.,"final latch only once")
	room.flow.clock=3.77
	check(await walk(0,5.9),"step onto bridge normally while calm")
	room.flow.clock=1.36
	var valve_px:Vector2=room.camera.unproject_position(room.valve_titles[0].global_position)
	var story_px:Vector2=room.camera.unproject_position(room.story_plate.global_position)
	if DisplayServer.get_name()!="headless": check(story_px.x<valve_px.x-20.0,"story notice has separate sightline from the first valve title")
	await wait_frames(9)
	check(room.strips[0].rotation.z>.65,"first ribbon shows active unmodified gust direction")
	await capture("02-gust")
	await tap(KEY_ESCAPE)
	var paused_at:Vector3=room.player.position
	var frozen_clock:float=room.flow.clock
	await tap(KEY_SPACE)
	await wait_frames(31)
	check(not room.locked and room.player.position.is_equal_approx(paused_at) and is_equal_approx(room.flow.clock,frozen_clock),"pause freezes wind and player; space cannot queue a jump")
	await tap(KEY_ESCAPE)
	check(room.locked and not room.hop and room.player.velocity.y<.1,"resume resumes gust and does not force jump")
	await check_fall(1)
	check(room.falls==1 and room.checkpoint==0 and room.player.position.distance_to(Vector3(0,0,11))<.15,"unbraced gust drops to local checkpoint")
	room.flow.clock=1.92
	check(await walk(0,-2.78),"cross first bridge during natural calm")
	check(room.checkpoint==1 and room.falls==1,"middle checkpoint reached")
	check(await walk(-1.25,-2.78),"reach original first valve")
	await tap(KEY_E)
	check(not room.flow.valve_state[0],"back to valve does not operate it")
	await aim(2.25)
	await tap(KEY_E)
	await aim(.0)
	check(room.flow.valve_state[0] and not room.flow.open(),"actual E switches ventilation")
	await tap(KEY_ESCAPE)
	var wheel_angle:float=room.wheels[0].rotation.z
	await wait_frames(35)
	check(is_equal_approx(room.wheels[0].rotation.z,wheel_angle),"pause freezes handwheel motion")
	await tap(KEY_ESCAPE)
	var saved_clock:float=room.flow.clock
	room.flow.clock=1.25
	await wait_frames(18)
	check(room.strips[0].rotation.z<-.8,"first ribbon reverses after 01")
	room.flow.clock=saved_clock
	await capture("03-valve")
	room.flow.clock=.06
	check(await walk(0,-6.65),"step onto second bridge during calm from first valve")
	room.flow.clock=5.16
	await check_fall(2)
	check(room.falls==2 and room.checkpoint==1 and room.flow.valve_state[0] and room.player.position.distance_to(Vector3(0,0,-2.8))<.15,"second fall retains first valve and returns to middle deck")
	check(await walk(0,-4.92),"realign before second bridge")
	room.flow.clock=5.15
	key(KEY_ALT,true)
	key(KEY_W,true)
	await wait_frames(89)
	check(room.bracing and room.last_force>0 and room.last_force<.93,"protected player feels weak reversed pressure")
	key(KEY_W,false)
	key(KEY_ALT,false)
	room.flow.clock=.9
	check(await walk(room.player.position.x,-15.99,true),"brace through second bridge to terminal platform")
	check(room.checkpoint==2 and room.falls==2,"second checkpoint reached without fake teleport")
	check(await walk(0,-19.0),"pass valve without hitting it")
	check(await walk(3.94,-19.0),"can approach the service wall from the outside edge")
	key(KEY_W,true)
	await wait_frames(90)
	key(KEY_W,false)
	await physics_frame
	check(room.player.position.z > -21.85 and not room.finished,"outer edge cannot bypass locked physical barrier")
	check(await walk(3.94,-19.0),"backtrack on terminal deck")
	check(await walk(0,-19.0),"realign toward second valve")
	check(await walk(1.20,-16.0),"reach second valve")
	var forward:Vector3=room.camera.rotation
	var within:=Vector3(5.21,1.27,-18.07)
	room.camera.look_at(within)
	await capture("06-view-before-cutoff")
	check(not room.shutdown.echo.visible and room.shutdown.internal.light_energy==0.0,"side worker is not visible before power cut")
	await aim(-1.95)
	await tap(KEY_E)
	check(room.flow.open() and room.door_phase<.12,"actual second E starts shutter")
	check(room.shutdown.started and room.shutdown.moment < .14,"02 also starts nonblocking fade and figure")
	await wait_frames(69)
	check(room.door_phase==1.0 and room.door.position.y>4.18,"shutter stops fully raised")
	check(room.shutdown.echo.visible and room.shutdown.internal.light_energy>.75,"warm grille reveals a physically moving worker")
	check(room.overhead[0].light_energy<.43 and room.overhead[6].light_energy>.91,"darkens airwell but retains exit pools")
	var was_z:float=room.shutdown.echo.position.z
	await wait_frames(37)
	check(room.shutdown.echo.position.z < was_z-.75,"worker walks toward far end behind grille")
	await capture("07-worker-behind-grille")
	await aim(.0)
	room.camera.rotation=forward
	check(room.foley.env[0]<.024 and room.foley.env[1]<.024,"motor release envelopes fade when power is cut")
	if DisplayServer.get_name()!="headless":
		check(room.foley.speakers.all(func(s):return not s.playing),"both fans cut the air after fade")
	check(await walk(0,-20.8),"approach real airlock")
	await capture("04-exit")
	var ribbons_still:=true
	for frame in 365:
		ribbons_still=ribbons_still and absf(room.strips[0].rotation.z)<.001 and absf(room.strips[1].rotation.z)<.001
		await physics_frame
	check(ribbons_still,"02 leaves both ribbons vertical over the full pressure cycle")
	check(room.counter.rotation.x==0.0 and room.count_faces[0].text=="01","physical counter shows 01 before crossing")
	check(await walk(0,-22.70) and room.floodworks.active and not room.finished,"real threshold begins the return-water section")
	check(room.counter.rotation.x<.4,"panel does not teleport to revealing face")
	await wait_frames(19)
	check(room.counter.rotation.x>.32 and room.counter.rotation.x < PI-.08,"panel flip uses visible in-between motion")
	await wait_frames(23)
	check(is_equal_approx(room.counter.rotation.x,PI) and room.count_faces[1].text=="02","physical panel reveals 02 after one player passes")
	check(room.foley.cues==[1,0,0,1,1],"one distinct cue at first valve, stop valve and visible counter")
	check(not room.shutdown.echo.visible and room.shutdown.moment>=3.15,"figure does not remain visible at the exit")
	if DisplayServer.get_name()!="headless":
		var rect:Rect2=root.get_visible_rect()
		var top:Vector3=room.counter.global_position+Vector3(-.48,.18,0)
		var bottom:Vector3=room.counter.global_position+Vector3(.38,-.17,0)
		check(rect.grow(-16).has_point(room.camera.unproject_position(top)) and rect.grow(-16).has_point(room.camera.unproject_position(bottom)),"normal standing player can see full physical counter")
		await capture("05-count-two")
	check(room.floodworks.model.deaths==2,"both fan pools run a capture before checkpoint recovery")
	print("AIRWELL checks=",count," fails=",fails)
	quit(1 if fails else 0)

func check_fall(number:int) -> void:
	var wet=room.floodworks.model
	var depth:=0.
	var chased:=false
	var caught:=false
	for i in 640:
		await physics_frame
		if wet.mode==wet.Mode.SWIM:
			depth=minf(depth,room.player.position.y)
			chased=chased or wet.threat==wet.Threat.CHASE
		caught=caught or wet.mode==wet.Mode.DOWN
		if caught and wet.mode==wet.Mode.LAND:break
	check(depth< -2.75 and chased and caught and wet.deaths==number,"intake immersion, pursuit, capture %d"%number)
	await wait_frames(6)
