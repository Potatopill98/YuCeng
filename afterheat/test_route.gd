extends SceneTree
## Real input traversal. No body-position assignment, progress writes,
## forced camera pose or bypass of the bars, switches or reveal.
const C:=preload("res://afterheat/level.gd")
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_V:JOY_BUTTON_LEFT_SHOULDER,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
var g
var err:=0
var checks:=0
var pad:=false
var alternate:=false
var photos:=false
var photo_walk:=false
var frame_skip:=0
var lo:=Vector3.INF
var hi:=-Vector3.INF
var around:PackedStringArray=[]
var tailcross:=0
var recorded:=0
var material_mask:=-1
var opening_mask:=0
var material_faults:=0
var proofdir:=""
var stride:=false
var small:=false
var point:=false

var without_ui:=false
var cold:=false
var last_pos:=Vector3.ZERO
var trail:=0.
var samples:=0
var faults:=[0,0,0,0,0,0,0,0,0,0]
var crossing:=[0,0,0,0,0]
var peak_stride:=0.
var gap:=99.
var stopped:=99.
var hand_frames:=0
var hot_samples:=0
var cold_samples:=0
var view_frames:=0
var ray_samples:=0
var visible_test:=false
var started:=0
func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.position=Vector2i(-16384,-16384)
	call_deferred("play")

func check(ok:bool,desc:String)->void:
	checks+=1
	if ok: print("OK ",desc)
	else:
		err+=1
		print("FAIL ",desc," at ",g.actor.position," yaw=",g.yaw," gate=",g.index," aligned=",g.aligned," open=",g.r.height," signs=",g.head.text," / ",g.sub.text)

func tick(n:int)->void:
	for i in n:await physics_frame

func key(k:Key,on:bool)->void:
	if pad and MAP.has(k):
		var btn:=InputEventJoypadButton.new()
		btn.device=9
		btn.button_index=MAP[k]
		btn.pressed=on
		Input.parse_input_event(btn)
	else:
		var ev:=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		ev.pressed=on
		Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(k:Key)->void:
	key(k,true)
	await tick(2)
	key(k,false)
	await tick(1)

func stick(n:Vector2)->void:
	for k in 2:
		var ev:=InputEventJoypadMotion.new()
		ev.device=9
		ev.axis=JOY_AXIS_RIGHT_X if k==0 else JOY_AXIS_RIGHT_Y
		ev.axis_value=n[k]
		Input.parse_input_event(ev)
	Input.flush_buffered_events()

func face(turn:float,tilt:=.0)->void:
	var d:=Vector2(wrapf(g.yaw-turn,-PI,PI),g.pitch-tilt)
	if d.length_squared()<.000001:return
	if pad:
		var magnitude:=d/Vector2(2.35,1.86)*60.
		var n:=ceili(magnitude.length())
		stick(magnitude.normalized()*(.24+.76*magnitude.length()/n))
		await tick(n)
		stick(Vector2.ZERO)
	else:
		var ev:=InputEventMouseMotion.new()
		ev.screen_relative=d/.0023
		ev.relative=ev.screen_relative
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	await tick(2)

func go(axis:int,target:float,limit:=283)->bool:
	var direction:=signf(target-g.actor.position[axis])
	if absf(target-g.actor.position[axis])<.079:return true
	var travel:=Vector3.ZERO
	travel[axis]=direction
	var motion:=travel.rotated(Vector3.UP,-g.yaw)
	var k:=KEY_W
	if absf(motion.x)>.77:k=KEY_D if motion.x>0 else KEY_A
	else:k=KEY_S if motion.z>0 else KEY_W
	key(k,true)
	for i in limit:
		if (target-g.actor.position[axis])*direction<.058 or g.r.finished:break
		await physics_frame
	key(k,false)
	await tick(1)
	return absf(g.actor.position[axis]-target)<.148



func capture(id:String)->void:
	if not photos:
		if photo_walk:await tick((4-((Engine.get_physics_frames()+frame_skip)%4))%4)
		return
	await RenderingServer.frame_post_draw
	if point and id!="P":return
	if small and id not in ["M","N","O2","P","Q","R"]:return
	var img:=root.get_texture().get_image()
	if img.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"save "+id)
	print("AH_FRAME ",id," ",img.get_size()," draw=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tri=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," pos=",g.actor.position," yaw=",g.yaw," pitch=",g.pitch," heat=",g.r.mix_level," t=",g.r.seconds," flags=",g.r.pads," seen=",g.r.seen)

func scan()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	var c=g.r
	var ds:=Vector2(p.x-last_pos.x,p.z-last_pos.z).length()
	peak_stride=maxf(peak_stride,ds)
	trail+=ds
	last_pos=p
	samples+=1
	lo=lo.min(p)
	hi=hi.max(p)
	var bad:bool=p.z>23.1 or p.z< -24.03 or absf(p.x)>6.711 or p.y<-.014 or p.y>.931
	if absf(p.x+1.218)<.013 and absf(p.z+3.239863)<.014:
		var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.161,p-Vector3.UP*.326,1,[g.actor.get_rid()])
		var hit:Dictionary=g.actor.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.has("position") and absf(hit.position.y)<.0002 and hit.normal.y>.999 and g.actor.is_on_floor():recorded+=1
		print("AH_WALKMARK ",samples," frame=",Engine.get_physics_frames()," pos=",p," floor=",g.actor.is_on_floor()," v=",g.actor.velocity," real=",g.actor.get_real_velocity()," n=",g.actor.get_floor_normal()," ray=",hit.get("position")," up=",hit.get("normal")," gate=",g.index," yaw=",g.yaw," pitch=",g.pitch," ds=",ds)
	around.append(str("AH_TRACE ",samples," frame=",Engine.get_physics_frames()," pos=",p," floor=",g.actor.is_on_floor()," v=",g.actor.velocity," real=",g.actor.get_real_velocity()," n=",g.actor.get_floor_normal()," gate=",g.index," charge=",g.r.clicks," yaw=",g.yaw," pitch=",g.pitch," ds=",ds))
	if around.size()>4:around.remove_at(0)
	if bad:
		faults[0]+=1
		for line in around:print(line)
		tailcross=4
	elif tailcross>0:
		print(around[-1])
		tailcross-=1
	if c.on and c.mix_level>.96:hot_samples+=1
	if not c.on and c.mix_level<.01:cold_samples+=1
	if c.triggered and c.seconds<2.215:hand_frames+=1
	if c.triggered and c.taps==3 and c.mix_level>.96:view_frames+=1
	if c.seen and (not c.seen_low or c.taps!=3 or stride or cold):faults[1]+=1
	var open_mask:=0
	for i in 5:
		var d:Vector3=p-C.LEVELS[i]
		var clearance:float=c.height[i]
		if clearance==C.TALL:open_mask|=1<<i
		elif clearance>.2:opening_mask|=1<<i
		if absf(clearance-g.hall.gates[i].position.y)>.00004:faults[2]+=1
		if g.hall.state[i]!=float(clearance==C.TALL):faults[3]+=1
		if absf(d.x)<C.WIDTH:
			if absf(d.z)<.312:
				crossing[i]+=1
				gap=minf(gap,clearance-p.y)
				if clearance-p.y<1.771:faults[4]+=1
			if clearance==.0 and d.z>.0 and i==0:stopped=minf(stopped,d.z)
		if samples%8==0:
			var o:Vector3=C.LEVELS[i]+Vector3(.0,.683,.396)
			var q:=PhysicsRayQueryParameters3D.create(o,o+Vector3.FORWARD*.79,1,[g.actor.get_rid()])
			var hit=g.actor.get_world_3d().direct_space_state.intersect_ray(q)
			if clearance<.645 and hit.get("collider")!=g.hall.gates[i]:faults[5]+=1
			if clearance>.766 and not hit.is_empty():faults[5]+=1
			ray_samples+=1
	if open_mask!=material_mask:
		material_mask=open_mask
		var channels:Vector4=g.hall.shader.get_shader_parameter("gates")
		var last:float=g.hall.shader.get_shader_parameter("last_gate")
		for i in 5:
			if bool(open_mask&(1<<i))!=bool(last if i==4 else channels[i]):material_faults+=1
		print("AH_INDICATORS mask=",open_mask," active=",channels," fifth=",last," aperture=",g.r.height)
	if samples%4==0:
		for line in [g.head,g.sub,g.chip]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-126.:faults[6]+=1
	for i in 3:
		if absf(g.hall.pads[i].position.z-(-19.178-.091*c.pads[i]))>.00004:faults[7]+=1
		if absf(g.hall.flags[i].rotation.x+PI*.5*(1.-c.pads[i]))>.00017:faults[8]+=1
	if g.hall.finder.visible!=(not g.rig.shoulder and c.mix_level>.01):faults[9]+=1
func waitfor(prop:Callable,limit:=490)->bool:
	for i in limit:
		if prop.call():return true
		await physics_frame
	return prop.call()

func basics()->void:
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"grounded, equipped, camera")
	check(g.quality.low==OS.get_cmdline_user_args().has("--ah-low"),"quality on arrival")
	await capture("A")
	if not photo_walk:
		await tap(KEY_SPACE)
		await tick(8)
		check(g.actor.position.y>.278,"jump")
		await tick(44)
		await tap(KEY_F)
		await tap(KEY_B)
		check(g.rig.figure.visible and g.rig.beam.visible,"camera shoulder, lamp")
		await tap(KEY_B)
		await tap(KEY_F)
		await face(-.49,.174)
		check(absf(g.yaw+.49)<.004 and absf(g.pitch-.174)<.003,"camera axes")
		await face(0.,-.099)
		await tap(KEY_ESCAPE)
		var old:float=g.age
		var en:bool=g.english
		await tap(KEY_F3)
		check(g.paused and g.age==old and g.english!=en and g.hall.english==g.english,"pause and locale")
		await tap(KEY_F3)
		await tap(KEY_ESCAPE)
		await tap(KEY_F1)
		check(g.simple and g.head.text=="" and g.sub.text=="" and g.chip.text=="","hints off")
		await tap(KEY_F1)
	await tap(KEY_E)
	check(g.r.openings==0 and not g.r.on,"no remote opening")
	check(await go(2,16.642),"approach sample")
	await face(.0,-.179)
	await capture("B")
	if not cold:
		key(KEY_V,true)
		await tick(15)
		check(g.r.on and g.r.turned==1 and g.r.mix_level==1. and g.hall.finder.visible,"hold scan once")
		key(KEY_V,false)
		await capture("C")
		if alternate:
			await tap(KEY_B)
			check(g.rig.figure.visible and not g.hall.finder.visible and g.r.on,"visor doesn't replace shoulder")
			await tap(KEY_B)
			await tap(KEY_V)
			await tick(13)
			check(not g.r.on and not g.hall.finder.visible,"restore normal")
			await tap(KEY_V)
	if alternate:
		check(not await go(2,14.82,44) and g.actor.position.z>15.51,"real closed door")
		key(KEY_W,true)
		await tap(KEY_SPACE)
		key(KEY_E,true)
		await tick(47)
		key(KEY_W,false)
		check(g.r.openings==0 and g.actor.position.z>15.35,"jump, hold E not queued")
		key(KEY_E,false)
		check(await go(2,16.349),"back to sample")
		await face(PI)
		await tap(KEY_E)
		check(g.r.openings==0 and not g.aligned,"cannot press behind")
		await face(.0,-.141)
	await open_door(0)
	check(await go(2,9.053),"walk to first comparison")
	if photo_walk:
		await face(.0,-.071)
		await tap(KEY_V)
		await tick(16)
		await capture("D")
		await tap(KEY_V)
		await tick(15)
		await capture("E")

func open_door(i:int)->void:
	check(g.index==i and g.aligned and g.actor.is_on_floor(),"at physical bar "+str(i))
	key(KEY_E,true)
	await tick(5)
	check(g.r.pressed[i] and g.r.clicks[i]>.64 and g.r.height[i]==0.,"pressed before opening "+str(i))
	if alternate and i==0:
		if pad:await tap(KEY_ESCAPE)
		else:g._lost_focus()
		var old:float=g.r.clocks[i]
		await tick(24)
		check(g.paused and g.r.clocks[i]==old,"focus freezes door")
		key(KEY_E,false)
		await tap(KEY_ESCAPE)
	else:key(KEY_E,false)
	await tick(21)
	check(g.r.height[i]>.31 and g.r.height[i]<2.21 and g.hall.state[i]==0.,"partly open, no false green")
	if i==2:await capture("J")
	await tick(55)
	check(g.r.height[i]==C.TALL and g.hall.state[i]==1. and g.sound.hits[2]==g.r.openings,"one press one lift")
	await tap(KEY_E)
	check(g.sound.hits[2]==g.r.openings,"no retrigger")

func fork(j:int)->void:
	var target:=2+j
	var false_idx:=1+j*3
	var z:float=C.LEVELS[target].z
	var bad:float=C.LEVELS[false_idx].x
	var ok:float=C.LEVELS[target].x
	await face(0.,-.087)
	if j==1:
		check(await go(0,.0) and await go(2,z+4.754),"second comparison")
		await capture("K")
	if alternate or (photo_walk and j==0):
		check(await go(0,bad) and await go(2,z+1.315),"approach false bar")
		await face(.0,-.16)
		if j==0:await capture("F")
		await open_door(false_idx)
		check(await go(2,z-2.726),"enter actual exhaust bay")
		check(g.r.arrivals[false_idx] and g.r.rejected[j] and g.sound.hits[5]==1+j,"correct fan feedback")
		if j==0:await capture("G")
		if alternate:
			check(not await go(2,z-7.,91) and g.actor.position.z>z-6.114,"solid fan wall")
			await tap(KEY_E)
			check(not g.r.arrivals[target] and not g.r.finished,"no bypass")
			check(await go(2,z-2.77),"approach back")
			await face(PI)
			check(await go(0,bad*.462),"stand by divider")
			await face(-signf(bad)*-.5*PI)
			await tap(KEY_E)
			check(not g.r.pressed[target],"no activation across wall")
			await face(PI)
			check(await go(0,bad),"ready to return")
		await face(PI,-.012)
		if j==0:await capture("H")
		check(await go(2,z+3.598),"exit through same door")
		await face(.0,-.089)
		check(C.in_recess(g.actor.position)==-1 and not g.r.arrivals[target],"back to choice, no reset")
	check(await go(0,ok) and await go(2,z+1.42),"approach correct bar")
	await face(.0,-.151)
	await capture("I" if j==0 else "L")
	await open_door(target)
	if j==0:
		await face(.0,-.067)
		check(await go(2,-3.286),"pass A through to B")
		if alternate:
			check(await go(2,6.421) and await go(2,-3.284),"backtrack freely")
		check(g.r.arrivals[2] and not g.r.triggered,"A not ending")
	else:
		await face(.0,.038)
		check(await go(2,-12.873),"walk down final bank")
		check(g.r.arrivals[3] and not g.r.triggered,"no remote reveal")

func finale()->void:
	if not cold:
		await tap(KEY_V)
		await tick(14)
	if stride:await face(PI,-.017)
	else:await face(.0,.033)
	check(await go(2,-15.104),"witness position")
	check(g.r.triggered and g.r.taps==0 and g.r.mix_level==0.,"initial state ordinary")
	await capture("M")
	if not cold:
		await tap(KEY_V)
		await tick(11)
	check(await waitfor(func():return g.r.seconds>=.411),"before first click")
	await capture("N")
	check(await waitfor(func():return g.r.seconds>=.846),"first physical call")
	check(g.r.taps==1 and g.r.pads[0]==1. and g.r.pads[1]==.0,"first pressed only")
	await capture("O")
	if alternate:
		await tap(KEY_ESCAPE)
		var old:float=g.r.seconds
		await tick(25)
		check(g.paused and old==g.r.seconds,"pause freezes call")
		await tap(KEY_ESCAPE)
	if photo_walk:await tap(KEY_V)
	check(await waitfor(func():return g.r.seconds>=1.429),"second physical call")
	check(g.r.taps==2 and g.r.pads[1]==1. and g.r.pads[2]==0.,"second normal flags")
	await capture("O2")
	if photo_walk:await tap(KEY_V)
	check(await waitfor(func():return g.r.seconds>=2.53),"third physical call")
	check(g.r.pads==[1.,1.,1.] and g.r.seen==(not stride and not cold),"no unseen receipt")
	await capture("P")
	if photo_walk:
		await tap(KEY_V)
		await tick(15)
		await capture("Q")
	if alternate:
		check(not await go(2,-18.1,82) and g.actor.position.z> -17.23,"locked booth")
		key(KEY_W,true)
		await tap(KEY_SPACE)
		await tick(48)
		key(KEY_W,false)
		check(g.actor.position.z> -17.228 and g.actor.is_on_floor(),"no jumping over rail")
		check(await go(2,-12.91) and await go(2,-15.33),"walk back and forth")
		check(g.r.taps==3 and g.sound.hits[10]==1,"single receiver cue")
	check(await go(2,-16.12),"approach turning hall")
	await face(-.996,-.043)
	await capture("R")
	await face(-PI*.5,-.035)
	check(await go(0,3.633),"follow handover")
	await face(.0,-.073)
	await capture("S")
	check(await go(2,-20.315),"see three marks")
	await capture("T")
	check(not g.r.finished and await go(2,-22.206),"walk over all stripes")
	await tick(7)
	await capture("U")
func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	stride=args.has("--stride")
	cold=args.has("--cold")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	photo_walk=photos or args.has("--match")
	for arg in args:
		if arg.begins_with("--phase="):frame_skip=int(arg.get_slice("=",1))
	small=args.has("--tight")
	point=args.has("--check-p")
	without_ui=photos and args.has("--clear")
	proofdir=OS.get_environment("AH_QA").path_join("clean" if point else ("clear" if without_ui else ("tight" if small else "low")))
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	var before:=Time.get_ticks_usec()
	if not args.has("--ah-test") or change_scene_to_file("res://afterheat/switch.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	print("AH_TIMING scene-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	if without_ui:g.head.get_parent().visible=false
	for step in 11:
		if g.actor.is_on_floor():break
		await physics_frame
	print("AH_TIMING grounded-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	await tick(20)
	last_pos=g.actor.position
	physics_frame.connect(scan)
	print("AH_GEOMETRY ",g.hall.ledger," rows=",g.hall.rows," scale=",root.scaling_3d_scale)
	await basics()
	if err<3:await fork(0)
	if err<5:await fork(1)
	if err<7:await finale()
	check(g.r.finished and g.r.seen==(not cold and not stride) and g.r.triggered,"reached native outcome")
	check(g.r.openings==(5 if alternate else (4 if photo_walk else 3)),"real route door count")
	check(g.sound.hits[6]==1 and g.sound.hits[7]==1 and g.sound.hits[8]==1 and g.sound.hits[9]==1 and g.sound.hits[10]==1,"no repeated call")
	check(material_faults==0 and material_mask==opening_mask and material_mask==(31 if alternate else (15 if photo_walk else 13)),"actual gate material channels")
	if photo_walk and not alternate:check(recorded==1,"former dip: exact footprint, normal, grounded")
	check(hand_frames>119 and ray_samples>670 and peak_stride<.062 and gap>1.784,"sampled actual route")
	check(crossing[0]>5 and crossing[2]>5 and crossing[3]>5 and faults.max()==0,"no bounds, locks, false indicator, occlusion or HUD faults")
	if not cold:check(hot_samples>84 and cold_samples>16 and view_frames>8 and g.r.turned>2,"both viewing modes")
	if alternate:check(crossing.min()>9 and stopped>.328 and stopped<.56,"wrong bays, blocked door, retried")
	if photos:
		check(g.sound.channels.size()==12 and g.sound.count>=23,"12 spatial channels")
		for ch in g.sound.channels:check(not ch.playing and not ch.stream_paused,"stopped "+str(ch.name))
	print("AH_BOUNDS lo=",lo," hi=",hi," phase=",frame_skip)
	print("AH_TRAVEL metres=",trail," age=",g.age," samples=",samples," max=",peak_stride," faults=",faults," opening=",gap," contact=",stopped," cross=",crossing," reads=",g.glimpses," on=",hot_samples," off=",cold_samples," shifts=",g.r.turned," ticks=",hand_frames," calls=",view_frames," rays=",ray_samples," sfx=",g.sound.hits," started=",g.sound.count)
	physics_frame.disconnect(scan)
	if g.r.finished:
		key(KEY_R,true)
		await scene_changed
		g=current_scene
		key(KEY_R,false)
		await tick(12)
		check(not g.r.triggered and not g.r.on and g.r.openings==0 and g.r.taps==0 and g.actor.is_on_floor() and g.rig.hands.visible,"real restart")
	else:err+=1
	if args.has("--exit"):
		await tap(KEY_ESCAPE)
		if not g.paused:quit(5);return
		key(KEY_Q,true)
		await scene_changed
		key(KEY_Q,false)
		await tick(18)
		var restored:bool=current_scene.scene_file_path=="res://office.tscn" and absf(root.scaling_3d_scale-1.)<.0001
		print("AH_TITLE scene=",current_scene.scene_file_path," scale=",root.scaling_3d_scale," restored=",restored)
		checks+=1
		if not restored:err+=1
	else:
		g.pause_game(true)
		g._release()
	print("AH_ROUTE pad=",pad," reverse=",alternate," stride=",stride," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+156
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)

