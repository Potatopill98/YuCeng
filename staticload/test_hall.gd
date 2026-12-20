extends SceneTree
var game
var fails:=0
var count:=0
var mode:=""
var step_ticks:=0
var largest_delta:=0.0
var tracked_ticks:=0
var airborne_ticks:=0
var shots:=false
var compact:=false
var frame_size:=Vector2i()
var pad:=false
var retreat:=false
const BUTTONS:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_A:JOY_BUTTON_DPAD_LEFT,
	KEY_D:JOY_BUTTON_DPAD_RIGHT,KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_F:JOY_BUTTON_Y,KEY_ESCAPE:JOY_BUTTON_START,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_SHIFT:JOY_BUTTON_LEFT_STICK,KEY_CTRL:JOY_BUTTON_RIGHT_STICK}
const Rig:=preload("res://staticload/balance.gd")
const P=Rig.Phase
func _initialize()->void:
	call_deferred("play")

func check(ok:bool,tag:String)->void:
	count+=1
	if not ok:
		fails+=1
		print("FAIL ",tag," pos=",game.player.position," phase=",P.keys()[game.rig.phase]," t=",game.time," cart=",game.rig.cart," gates=",game.rig.gates," hud=",game.hud.text)
	else: print("OK ",tag)

func input(k:Key,on:bool)->void:
	if pad and BUTTONS.has(k):
		var ev:=InputEventJoypadButton.new()
		ev.device=7
		ev.button_index=BUTTONS[k]
		ev.pressed=on
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		return
	var e:=InputEventKey.new()
	e.pressed=on
	e.keycode=k
	e.physical_keycode=k
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func stick(v:Vector2)->void:
	for i in 2:
		var motion:=InputEventJoypadMotion.new()
		motion.device=7
		motion.axis=JOY_AXIS_RIGHT_X if i==0 else JOY_AXIS_RIGHT_Y
		motion.axis_value=v[i]
		Input.parse_input_event(motion)
	Input.flush_buffered_events()

func look(delta:Vector2)->void:
	if pad:
		var need:=delta/Vector2(2.35,1.86)*60.0
		var frames:=ceili(need.length())
		var value:=need.normalized()*(.24+.76*need.length()/frames)
		stick(value)
		await wait(frames)
		stick(Vector2.ZERO)
		return
	var e:=InputEventMouseMotion.new()
	e.relative=delta/.0023
	e.screen_relative=e.relative
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func wait(n:int)->void:
	for k in n:await physics_frame

func tap(k:Key)->void:
	input(k,true)
	await wait(2)
	input(k,false)
	await wait(1)

func walk(axis:int,target:float,limit:=390)->bool:
	var start:float=game.player.position[axis]
	var go:float=signf(target-start)
	if absf(target-start)<.09:return true
	var direction:=go*(1.0 if cos(game.yaw)>.5 else -1.0)
	var k:Key=(KEY_D if direction>0 else KEY_A) if axis==0 else (KEY_S if direction>0 else KEY_W)
	input(k,true)
	for frame in limit:
		var remaining:float=(target-game.player.position[axis])*go
		if remaining<.068 or game.finished:break
		await physics_frame
	input(k,false)
	await physics_frame
	return absf(target-game.player.position[axis])<.18

func view(name:String)->void:
	if not shots:return
	await RenderingServer.frame_post_draw
	var path:=OS.get_environment("APPDATA").path_join(mode+"-"+name+".png")
	var keep:=["01-start","06-unload","09-empty","10-drop","11-brake","12-catch","13-egress","14-slide","15-exit"] if mode=="miss" else ["11-brake","14-slide"]
	if not compact or name in keep:
		var image:=root.get_texture().get_image()
		frame_size=image.get_size()
		var error:=image.save_png(path)
		if error!=OK:check(false,"rendered "+name)
	print("SHOT ",name," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",game.player.position)

func phase(target:int,frames:int=500)->bool:
	for k in frames:
		if game.rig.phase==target:return true
		await physics_frame
	return false

func seat_trace(_dt:float=0)->void:
	if not is_instance_valid(game):return
	var r=game.rig
	if r.phase in [P.RIDE,P.RUNAWAY,P.RESET]:
		var gap:float=absf(game.player.position.y-(r.b_y() if r.phase==P.RIDE else r.a_y()))
		tracked_ticks+=1
		if not game.player.is_on_floor():airborne_ticks+=1
		largest_delta=maxf(largest_delta,gap)

func locomotion()->void:
	var origin:float=game.player.position.z
	input(KEY_W,true)
	await wait(12)
	input(KEY_W,false)
	await wait(1)
	check(absf(game.player.position.z-origin)>.49 and absf(game.player.position.z-origin)<.60,"unchanged canonical walk speed")
	origin=game.player.position.z
	input(KEY_SHIFT,true)
	input(KEY_W,true)
	await wait(12)
	input(KEY_W,false)
	input(KEY_SHIFT,false)
	await wait(1)
	check(origin-game.player.position.z>.93 and game.player.gait.stamina<.98,"sprint moves real body and drains")
	input(KEY_CTRL,true)
	await wait(15)
	check(game.player.gait.crouch>.99 and game.player.capsule.shape.height<1.30 and game.camera.position.y<1.12,"crouch lowers body collider and view")
	origin=game.player.position.z
	input(KEY_S,true)
	await wait(12)
	input(KEY_S,false)
	input(KEY_CTRL,false)
	check(game.player.position.z-origin>.20 and game.player.position.z-origin<.32,"crouch drives real motion")
	await wait(17)
	check(await walk(2,Rig.START+4.15),"return to entry before default route")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	mode="miss" if args.has("--miss") else ("early" if args.has("--early") else "normal")
	compact=args.has("--proof")
	pad=args.has("--pad")
	retreat=args.has("--retreat")
	shots=DisplayServer.get_name()!="headless" and args.has("--shots")
	var entered:=change_scene_to_file("res://staticload/hall.tscn")
	if entered!=OK:quit(7);return
	await scene_changed
	game=current_scene
	if game.get_script()==null:quit(8);return
	physics_frame.connect(seat_trace)
	await wait(9)
	check(game.player.is_on_floor() and game.camera.current and game.uniform.hands.visible,"production spawn with actual rig")
	check(game.rig.stroke==0.0 and game.rig.cart==Rig.START,"idle unloaded")
	if args.has("--locomotion"):await locomotion()
	if pad:
		await tap(KEY_ESCAPE)
		var was:bool=game.english
		await tap(KEY_F3)
		check(game.english!=was and game.controls.source_pad,"controller toggles language in pause")
		await tap(KEY_F3)
		check(game.english==was,"restore language")
		await tap(KEY_ESCAPE)
	print("ROOM: ",game.plant.box_count," boxes in ",game.plant.batches," batches, ",game.plant.colliders," collision shapes")
	await view("01-start")
	await tap(KEY_E)
	check(not game.rig.tow,"cannot grip remotely")
	await tap(KEY_SPACE)
	await wait(5)
	check(game.player.position.y>.30,"jump")
	await wait(43)
	await look(Vector2(.22,.18))
	print("LOOK ",game.camera.rotation," ",game.yaw," ",game.pitch," ",root.get_final_transform())
	check(absf(game.camera.rotation.y+.22)<.01 and absf(game.camera.rotation.x+.18)<.01,"stick moves actual view" if pad else "mouse input moves actual view")
	await look(Vector2(-.22,-.18))
	await tap(KEY_B)
	check(game.uniform.figure.visible and not game.uniform.hands.visible,"third-person body")
	await tap(KEY_B)
	await tap(KEY_F)
	check(game.uniform.beam.visible,"flashlight")
	await tap(KEY_F)
	check(await walk(2,9.12),"handle approached")
	await view("02-handle")
	await tap(KEY_E)
	check(game.rig.tow,"grip and reel")
	input(KEY_W,true)
	await wait(52)
	input(KEY_W,false)
	var z1:float=game.rig.cart
	check(z1<Rig.START-.9 and game.player.position.z-z1>1.0,"pushing actually rolls cart")
	input(KEY_S,true)
	await wait(17)
	input(KEY_S,false)
	check(game.rig.cart>z1+.25,"pull back on rails")
	await tap(KEY_E)
	check(not game.rig.tow,"let go")
	var stopped:float=game.rig.cart
	check(await walk(0,-.33),"leave cart")
	input(KEY_W,true)
	await wait(65)
	input(KEY_W,false)
	check(game.rig.cart==stopped and game.rig.phase==P.FEED,"cart held while away")
	check(await walk(0,3.0),"wrong side at unserved car")
	input(KEY_W,true)
	await wait(63)
	input(KEY_W,false)
	check(game.player.position.z>2.47 and absf(game.player.position.y)<.06,"landing barrier prevents fall while B is low")
	check(await walk(2,stopped+1.29) and await walk(0,-3),"return to same handle")
	await tap(KEY_E)
	input(KEY_W,true)
	check(await phase(P.HAUL,205),"real E re-grip then stripe handoff")
	input(KEY_W,false)
	check(not game.rig.tow,"rail catch releases player")
	await view("03-haul")
	check(await phase(P.LOAD),"weight supported before lifting")
	await wait(54)
	check(game.rig.stroke>.23 and game.rig.stroke<Rig.DROP and game.rig.load_a==240,"supported load moves both cars")
	var at:float=game.rig.stroke
	await tap(KEY_ESCAPE)
	var halted:float=game.rig.stroke
	await tap(KEY_SPACE)
	await wait(18)
	check(game.paused and game.rig.stroke==halted and halted>=at,"pause freezes linkage")
	await tap(KEY_ESCAPE)
	check(not game.hop and game.player.position.y<.03,"no buffered jump")
	await view("04-midway")
	check(await phase(P.BOARD),"B reaches deck")
	await wait(36)
	check(game.rig.gates[0]==1.0 and is_equal_approx(game.plant.car_b.position.y,0.0),"B unlocked and level")
	await tap(KEY_E)
	check(game.rig.phase==P.BOARD,"release blocked on deck")
	check(await walk(0,3.0),"to B")
	await view("05-board")
	check(await walk(2,.26),"enter B physically")
	check(game.aboard(),"body on B")
	check(await walk(0,1.835) and await walk(2,-.79) and game.aboard(),"stand at slotted release lever")
	await tap(KEY_E)
	check(game.rig.phase==P.OFFLOAD,"pull release from cabin")
	if retreat:
		input(KEY_S,true)
		await wait(60)
		input(KEY_S,false)
		check(game.player.position.z<2.19,"B doors contain a backpedalling rider")
		check(await walk(2,-.79),"leave B gate")
	else:
		await wait(7 if pad else 51)
		await look(Vector2(-1.51,.745))
		await view("06-unload")
		await look(Vector2(1.51,-.745))
	check(await phase(P.RIDE),"load fully received")
	await wait(89)
	await view("07-ride")
	check(await phase(P.LAND),"lower landing reachable")
	await wait(39)
	check(game.rig.cart==Rig.PARK and game.rig.load_b==68.0 and game.rig.load_a==0,"weight at dock and rider balanced")
	await view("08-dock")
	check(await walk(2,-5.32),"walk off B")
	check(game.rig.phase==P.ZERO,"both cars zero after leaving")
	check(await walk(0,-2.16),"to witness stripe")
	await wait(41)
	check(game.rig.phase==P.ZERO and game.rig.load_a==0 and game.rig.load_b==0,"no unseen effect behind player")
	await tap(KEY_E)
	check(game.rig.gates[2]==0 and game.rig.gates[3]==0 and not game.rig.latched and not game.rig.released,"unloaded 000 kg is not clearance")
	await look(Vector2(PI,0.0))
	await wait(10)
	check(game.rig.phase==P.WEIGH and game.rig.load_a==0,"look back starts empty weighing at zero")
	await view("09-empty")
	await wait(136)
	check(game.rig.stroke>.2 and game.rig.load_a==68.0 and game.rig.load_b==0.0,"empty A gains 68; B rises")
	await view("10-drop")
	if mode=="early":
		check(await walk(2,-4.12) and game.by_brake(),"approach red handle during travel")
		await tap(KEY_E)
		check(game.rig.latched and game.rig.phase==P.WEIGH and game.rig.gates[3]==0,"pre-arm brake without opening moving exit")
		check(await phase(P.SAFE),"pre-armed catch locks only at floor")
	else:check(await phase(P.WARN),"empty A arrives")
	await wait(45)
	await view("11-brake")
	if mode=="miss":
		check(await walk(2,-.935 if retreat else -.41),"board without brake")
		check(game.rig.phase==P.RUNAWAY,"unbraked cage rises")
		await wait(3)
		check(game.plant.rear_indicator.text==("A RISING" if game.english else "甲笼反升"),"physical plaque matches RUNAWAY")
		if retreat:
			input(KEY_S,true)
			await wait(61)
			input(KEY_S,false)
			check(game.player.position.z> -2.1,"closing door blocks retreat into pit")
			check(await walk(2,-.41),"return to centre after retreat")
		check(await phase(P.CAUGHT,200),"mechanical catch, no lethal timer")
		await wait(33)
		check(game.plant.rear_indicator.text==("CATCH ENGAGED" if game.english else "安全钳已咬合"),"physical catch cue only after engagement")
		check(game.plant.reset_indicator.text==("PULL CORD" if game.english else "拉绳回座"),"in-cage cord marks available recovery")
		await view("12-catch")
		check(game.rig.emergency and game.rig.gates[3]==0.0 and game.rig.load_b>game.rig.load_a,"exit remains locked through catch")
		await tap(KEY_E)
		check(game.rig.phase==P.RESET,"return via cable")
		await wait(3)
		check(game.plant.rear_indicator.text==("LOWERING TO DOCK" if game.english else "甲笼回座中"),"physical plaque matches RESET")
		check(await phase(P.SAFE,254),"physical return")
		await wait(3)
		check(game.plant.rear_indicator.text==("LOCKED" if game.english else "制动销已落"),"dock interlock secured")
		check(game.rig.gates[3]<1.0 and game.plant.side_indicator.text==("GATE OPENING" if game.english else "检修门开启中"),"show gate travel without claiming it is open")
		await wait(35)
		check(game.rig.gates[3]==1.0 and game.plant.side_indicator.text==("SERVICE EXIT" if game.english else "检修通道  ·  已开"),"gate open cue agrees with full clearance")
	elif mode=="normal":
		check(await walk(2,-4.08),"approach brake")
		check(game.by_brake(),"brake in reach")
		await tap(KEY_E)
		check(game.rig.latched and game.rig.phase==P.SAFE,"brake before boarding")
	await wait(42)
	check(game.rig.gates[3]==1 and game.rig.stroke==Rig.DROP and game.rig.latched,"door released at level")
	check(await walk(2,.03),"aboard A on lower landing")
	check(game.rig.load_a==136.0,"normal extra load only once rider actually boards A")
	await look(Vector2(PI*.5,0.0))
	await view("13-egress")
	check(game.rig.exit_slide==0.0 and not game.rig.released,"threshold starts closed")
	input(KEY_W,true)
	for tick in 180:
		if game.rig.exit_slide>.40:break
		await physics_frame
	input(KEY_W,false)
	await physics_frame
	check(game.rig.exit_slide>.30 and game.rig.exit_slide<.83 and not game.finished,"approach starts two sliding door leaves")
	await view("14-slide")
	input(KEY_W,true)
	for tick in 135:
		if game.finished:break
		await physics_frame
	input(KEY_W,false)
	await physics_frame
	check(game.player.position.x< -11.69 and game.finished,"walk through service doors")
	check(game.rig.exit_slide==1.0 and game.plant.leaves[0].position.z< -2.25 and game.plant.leaves[1].position.z>2.25,"leaves fully clear before completion")
	check(game.rig.load_a==68 and game.subtitle.text.contains("068 kg"),"last reading is from the abandoned plate")
	await view("15-exit")
	check(game.recovery==0,"route required no teleport or reset")
	check(game.audio.hits[3]==1 and game.audio.hits[4]>=3,"one unoccupied footstep pair plus latch sounds")
	print("RIDE samples=",tracked_ticks," max_floor_delta_m=",largest_delta," airborne_ticks=",airborne_ticks)
	check(tracked_ticks>130 and largest_delta<.05 and airborne_ticks==0,"stable physical floor contact")
	if shots:
		print("QA FRAME ",frame_size," scale_3D=",root.scaling_3d_scale," exit=",game.player.position," leaf=",game.rig.exit_slide)
	print("STATICLOAD ",mode," checks=",count," fails=",fails," pad=",pad," retreat=",retreat," game_time=",game.time," emergency=",game.rig.emergency)
	physics_frame.disconnect(seat_trace)
	if shots:
		var until:=Time.get_ticks_msec()+550
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if fails else 0)
