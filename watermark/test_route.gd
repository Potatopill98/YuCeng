extends SceneTree
## Real input traversal. No body-position assignment, progress writes,
## forced camera pose or bypass of the pump, gate or interlock logic.
const C:=preload("res://watermark/level.gd")
const MAP:={KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,
	KEY_SPACE:JOY_BUTTON_A,KEY_E:JOY_BUTTON_X,KEY_ESCAPE:JOY_BUTTON_START,KEY_F:JOY_BUTTON_Y,KEY_B:JOY_BUTTON_RIGHT_SHOULDER,
	KEY_SHIFT:JOY_BUTTON_LEFT_SHOULDER,KEY_F3:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_A,KEY_Q:JOY_BUTTON_BACK}
var g
var err:=0
var checks:=0
var pad:=false
var alternate:=false
var photos:=false
var proofdir:=""
var stride:=false
var small:=false

var without_ui:=false
var last_pos:=Vector3.ZERO
var last_level:=0.
var distance0:=0.
var peak_stride:=0.
var lowest:=10.
var highest:=-10.
var samples:=0
var faults:=[0,0,0,0,0,0,0,0,0,0]
var goal_sample:=0
var mat_sample:=0
var float_sample:=0
var ramp_sample:=0
var wet_sample:=0
var contact:=99.
var ramp_error:=0.
var float_error:=0.
var min_clear:=99.
var first_seen:=-1.
var band_tick:=0
var max_band:=0
var dry_trace:=0
var script_start:=0
var skip_shots:=false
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
		print("FAIL ",desc," at ",g.actor.position," yaw=",g.yaw," state=",g.r.phase," dial=",g.r.level," door=",g.r.clearance," signs=",g.head.text," / ",g.sub.text)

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
	if not photos or skip_shots:return
	if small and id not in ["H0","H","K","Q","R","S","U"]:return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(proofdir.path_join(id+".png"))!=OK:check(false,"save "+id)
	print("WM_FRAME ",id," ",img.get_size()," draw=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tri=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," position=",g.actor.position," phase=",g.r.phase," level=",g.r.level," gate=",g.r.clearance," mark=",g.r.moisture," seen=",g.r.seen," yaw=",g.yaw," pitch=",g.pitch)
func scan()->void:
	if not is_instance_valid(g):return
	var p:Vector3=g.actor.position
	var c=g.r
	var ds:=Vector2(p.x-last_pos.x,p.z-last_pos.z).length()
	distance0+=ds
	peak_stride=maxf(peak_stride,ds)
	last_pos=p
	samples+=1
	lowest=minf(lowest,p.y)
	highest=maxf(highest,p.y)
	if p.z< -13.1 or p.z>18.92 or p.x< -8.96 or p.x>14.72 or p.y< -1.443:faults[0]+=1
	if absf(c.west()+c.east()+2.*C.FREEBOARD+C.LIFT)>.000001:faults[1]+=1
	if c.level!=last_level:
		goal_sample+=1
		if c.clearance>.0 or not C.safe(p) or not g.hall.bars_set():faults[2]+=1
	if c.held:mat_sample+=1
	if absf(g.hall.pontoon.position.y-c.height())>.00002 or absf(g.hall.props.Pool1.position.y-c.west())>.00002 or absf(g.hall.props.Pool2.position.y-c.east())>.00002:faults[3]+=1
	if absf(p.z)<6.28:
		var gap:=absf(absf(p.x)-C.WIDTH)
		if gap>.898 or c.clearance<C.CLEAR-.0001:faults[4]+=1
		if g.actor.is_on_floor():
			if p.x<0.:
				ramp_sample+=1
				ramp_error=maxf(ramp_error,absf(C.floor_west(p.z)-p.y))
				if p.y<=c.west()+.58:faults[5]+=1
			else:
				float_sample+=1
				float_error=maxf(float_error,absf(p.y-c.height()))
				if p.y<=c.east()+.284:faults[5]+=1
	if c.clearance==0. and p.x<0.:contact=minf(contact,p.z-C.EDGE)
	if absf(absf(p.z)-C.EDGE)<.298:
		dry_trace+=1
		min_clear=minf(min_clear,c.clearance-p.y)
		if c.clearance-p.y<1.771:faults[6]+=1
	if c.clearance>0. and (c.level!=1. or absf(g.hall.pontoon.position.y)>.001):faults[7]+=1
	if g.hall.lamp_state.x!=float(c.phase==C.Phase.OPEN):faults[8]+=1
	if c.phase==C.Phase.FLOW and c.band():
		band_tick+=1
		max_band=maxi(band_tick,max_band)
	else:band_tick=0
	if c.marked and c.moisture>.01 and c.moisture<.99:wet_sample+=1
	if first_seen<0. and c.seen:first_seen=g.age
	if samples%4==0:
		for line in [g.head,g.sub,g.chip]:
			if line.get_combined_minimum_size().x>root.get_visible_rect().size.x-126.:faults[9]+=1
	last_level=c.level

func waitfor(prop:Callable,limit:=490)->bool:
	for i in limit:
		if prop.call():return true
		await physics_frame
	return prop.call()

func first_walk()->void:
	check(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"grounded, physical avatar, camera")
	check(g.quality.low==OS.get_cmdline_user_args().has("--wm-low"),"quality on arrival")
	check(g.hall.bars_set() and not g.hall.aligned(),"two inaccessible pools")
	await capture("A")
	if not photos:
		await tap(KEY_SPACE)
		await tick(7)
		check(g.actor.position.y>.294,"real jump")
		await tick(43)
		await tap(KEY_F)
		await tap(KEY_B)
		check(g.rig.figure.visible and g.rig.beam.visible,"shoulder coat and flashlight")
		await tap(KEY_B)
		await tap(KEY_F)
		await face(-.482,.193)
		check(absf(g.yaw+.482)<.003 and absf(g.pitch-.193)<.003,"both view axes")
		await face(0.,-.101)
		await tap(KEY_ESCAPE)
		var start:float=g.age
		var lang:bool=g.english
		await tap(KEY_F3)
		check(g.paused and g.age==start and g.english!=lang and g.english==g.hall.english,"pause, frozen clock, bilingual")
		await tap(KEY_F3)
		await tap(KEY_ESCAPE)
		await tap(KEY_F1)
		check(g.simple and g.head.text=="" and g.sub.text=="","hidden hints")
		await tap(KEY_F1)
	check(await go(2,10.621),"read the crossing")
	await face(-.389,-.177)
	await capture("B")
	await face(.0,-.079)
	if alternate:
		check(not await go(2,5.416,135) and g.actor.position.z>6.917,"solid first barrier")
		key(KEY_W,true)
		await tap(KEY_SPACE)
		await tap(KEY_E)
		await tick(47)
		key(KEY_W,false)
		check(g.r.level==0. and g.actor.position.z>6.917 and g.actor.is_on_floor(),"cannot jump or start on wet edge")
		check(await go(2,7.636) and await go(0,-3.092),"return to dry apron")
		check(C.near(g.actor.position) and C.on_mat(g.actor.position),"desk in reach but on mat")
		await tap(KEY_E)
		check(g.r.phase==C.Phase.IDLE and g.r.pulses==0,"mat interlock overrides reach")
		check(await go(2,C.DESK.z),"off the dry mat")
	else:
		check(await go(2,C.DESK.z),"control aisle")
		if photos:
			# Approach the blocked ramp before the first stroke; the second
			# walk returns to this very spot, with the same mouse motion.
			check(await go(0,-C.WIDTH+.112),"ramp witness point")
			await face(0.,-.184)
			await capture("H0")
	check(await go(0,C.DESK.x),"stand on pump prints")
	check(C.near(g.actor.position) and C.safe(g.actor.position),"pump available")
	await face(.0,-.166)
	await capture("C")

func misuse()->void:
	await tap(KEY_SPACE)
	key(KEY_E,true)
	await tick(49)
	check(g.r.phase==C.Phase.IDLE and g.r.pulses==0,"held E after jumping not queued")
	key(KEY_E,false)
	key(KEY_E,true)
	await tick(43)
	check(g.r.phase==C.Phase.FLOW and g.r.level>.149 and g.r.pulses==1,"one click, no key repeat")
	key(KEY_E,false)
	await tap(KEY_E)
	var h:float=g.r.level
	await tick(28)
	check(g.r.phase==C.Phase.PAUSED and g.r.level==h and g.r.corrections==1 and h<.845,"early stop retained volume")
	await tap(KEY_E)
	await tick(17)
	if pad:await tap(KEY_ESCAPE)
	else:g._lost_focus()
	h=g.r.level
	var old:float=g.age
	await tick(26)
	check(g.paused and h==g.r.level and old==g.age,"focus loss / pause suspends travel")
	await tap(KEY_ESCAPE)
	check(g.r.level>h and g.r.phase==C.Phase.FLOW,"resume pump, no reset")
	check(await go(2,7.597) and await go(0,-3.098),"press on dry approach")
	h=g.r.level
	key(KEY_W,true)
	await tick(29)
	key(KEY_W,false)
	await tap(KEY_E)
	await tick(36)
	check(g.r.held and g.r.level==h and g.r.corrections==1 and g.actor.position.z>6.924,"approach blocks bank, cannot manipulate pump")
	check("黄线" in g.head.text or "yellow" in g.head.text,"visible mat reason")
	check(await go(2,C.DESK.z) and await go(0,C.DESK.x),"walk clear")
	check(g.r.level>h and g.r.phase==C.Phase.FLOW,"movement resumes after retreat")
	check(await waitfor(func():return g.r.level>1.053),"missed complete band safely")
	await tap(KEY_E)
	check(g.r.phase==C.Phase.PAUSED and g.r.level>1.046 and g.r.corrections==2,"late stop reversible")
	await tap(KEY_E)
	check(await waitfor(func():return g.r.direction<0. and g.r.dial()<=96),"return on bypass")
	await tap(KEY_E)
	check(g.r.phase==C.Phase.TRIM and g.r.reverse_count>0,"reverse stop accepted")
	check(await waitfor(func():return g.r.phase==C.Phase.OPEN),"first safe dock")
	check(g.hall.aligned() and g.r.clearance==C.CLEAR,"actual level on both edges")
	check(await go(2,7.654) and await go(0,-2.594),"get close while remaining safe")
	await tap(KEY_E)
	check(g.r.phase==C.Phase.CLOSING,"from safe side, gate starts")
	check(await go(0,-3.106),"step into striped sector")
	await tick(52)
	check(g.r.phase==C.Phase.OPEN and g.r.level==1. and g.r.restarts==0,"automatic reopen without draining")
	check(await go(2,C.DESK.z) and await go(0,C.DESK.x),"clear apron for reset")
	await tap(KEY_E)
	check(await waitfor(func():return g.r.phase==C.Phase.DRAIN),"closed and returning")
	check(g.hall.bars_set() and g.r.clearance==0.,"reset behind closed gates")
	check(await waitfor(func():return g.r.phase==C.Phase.IDLE),"return to dry controls")
	check(g.r.restarts==1 and g.r.level==0. and not g.r.marked,"physical inventory preserved")

func transfer()->void:
	await tap(KEY_E)
	check(g.r.phase==C.Phase.FLOW,"tap to transfer")
	if photos:
		await face(.674,-.24)
		await tick(36)
		await capture("D")
		await face(-.869,-.19)
		await tick(94)
		await capture("E")
		await face(0.,-.167)
	check(await waitfor(func():return g.r.dial()>=91),"entered indexed band")
	check(g.r.band() and g.hall.lamp_state.y==1. and g.r.clearance==0.,"physical tick and cabinet indicator")
	await capture("F")
	await tap(KEY_E)
	check(g.r.phase==C.Phase.TRIM and g.r.clearance==0.,"tap to stop inside band")
	check(await waitfor(func():return g.r.phase==C.Phase.PROVE),"settled before doors")
	check(g.hall.aligned() and g.hall.bars_set() and g.r.level==1. and g.r.clearance==0.,"height and locks confirmed")
	await face(.691,-.176)
	await capture("G")
	check(await waitfor(func():return g.r.phase==C.Phase.OPEN),"raising all gates")
	check(g.hall.lamp_state.x==1. and not g.r.pumping(),"threshold clear while pump off")
	await face(0.,-.184)
	check(await go(0,-C.WIDTH),"approach drained ramp")
	await capture("H")

func cross()->void:
	await face(0.,-.213)
	check(await go(2,4.36),"boots follow the slope")
	await capture("I")
	check(await go(2,.0),"walk along drained trough")
	check(g.r.on_ramp and g.actor.position.y< -1.3 and g.actor.is_on_floor(),"below old water, above new water")
	await face(-.816,-.051)
	await capture("J")
	await face(0.,-.032)
	if alternate:
		check(await go(0,-C.WIDTH+.813),"approach rail on foot")
		key(KEY_D,true)
		await tap(KEY_SPACE)
		await tap(KEY_E)
		await tick(53)
		key(KEY_D,false)
		check(absf(g.actor.position.x+C.WIDTH)<.904 and g.r.phase==C.Phase.OPEN,"guard prevents side jump; no remote motor")
		check(await go(0,-C.WIDTH),"back to ramp centre")
		check(await go(2,8.727),"physically retreat over ramp")
		check(not g.r.reached and not g.r.inside,"cannot treat return as handover")
		check(await go(2,0.),"back inside")
	check(await go(2,-8.781),"cross to north landing")
	check(g.r.reached and absf(g.actor.position.y)<.015 and not g.r.boarded,"level gallery")
	await capture("K")
	await face(-PI*.5,-.084)
	check(await go(0,.0),"follow curb")
	await capture("L")
	check(await go(0,C.WIDTH),"reach second opening")
	await face(PI,-.127)
	await capture("M")
	check(await go(2,-1.094),"step onto floating deck")
	check(g.r.boarded and g.actor.is_on_floor() and absf(g.actor.position.y)<.004,"pontoon walked")
	await capture("N")
	if alternate:
		await tap(KEY_E)
		check(g.r.phase==C.Phase.OPEN and g.r.level==1. and g.r.clearance==C.CLEAR,"occupied deck blocks pump")
		check(await go(2,-8.82),"step back off floating deck")
		check(await go(0,-C.WIDTH),"cross back on solid gallery")
		check(await go(2,8.664,387),"walk all the way to the start")
		check(not g.r.marked and not g.r.finished and not g.r.inside,"no reveal on west apron")
		check(await go(2,-8.82,388),"actual second lap")
		check(await go(0,C.WIDTH),"rejoin pontoon")
		check(await go(2,5.48),"second floating traversal")
	else:check(await go(2,5.48),"approach opposite door")
	await capture("O")
	if stride:await face(0.,.07)
	else:await face(PI,-.062)
	check(await go(2,7.941),"dry room door")
	check(g.r.inside and not g.r.marked and g.r.moisture==0.,"old line low before threshold")
	await capture("P")
	check(await go(2,8.77),"cross wet-mark trigger")
	await tick(4)
	check(g.r.marked and g.r.moisture<.12 and not g.r.pumping(),"dry gauge and no machinery")
	await capture("Q")
	if alternate:
		await tap(KEY_ESCAPE)
		var stain:float=g.r.moisture
		await tick(32)
		check(g.paused and g.r.moisture==stain,"pause freezes wall")
		await tap(KEY_ESCAPE)
	await tick(58)
	await capture("R")
	check(g.r.moisture>.335 and g.r.moisture<.761,"rising wall event")
	await tick(88)
	await capture("S")
	check(g.r.moisture==1. and g.r.seen!=stride and g.r.drips==4,"fixed gauge, four timing cues, seen if looking")
	if alternate:
		check(await go(2,5.921) and await go(2,9.033),"walk both ways through dry threshold")
		check(g.r.drips==4 and g.sound.hits[6]==1,"cannot repeat wall cue")
	check(await go(2,11.54),"approach fixed reference")
	if not stride:
		await face(PI,.018)
		await capture("T")
	await face(-PI*.5,-.072)
	check(await go(0,6.713),"turn toward exit")
	await capture("U")
	check(await go(0,10.107),"enter handover hall")
	await capture("V")
	check(await go(0,13.56),"cross three white stripes")
	await tick(9)
	await capture("W")

func play()->void:
	var args:=OS.get_cmdline_user_args()
	pad=args.has("--pad")
	alternate=args.has("--reverse")
	stride=args.has("--stride")
	photos=args.has("--shots") and DisplayServer.get_name()!="headless"
	small=args.has("--tight")
	without_ui=photos and args.has("--clear")
	proofdir=OS.get_environment("WM_QA").path_join("clear" if without_ui else ("tight" if small else "low"))
	if photos:
		if not proofdir.replace("\\","/").to_lower().begins_with("e:/"):
			printerr("E: QA output required");quit(1);return
		DirAccess.make_dir_recursive_absolute(proofdir)
	var before:=Time.get_ticks_usec()
	if not args.has("--wm-test") or change_scene_to_file("res://watermark/service.tscn")!=OK:
		quit(2);return
	await scene_changed
	g=current_scene
	if g.get_script()==null:quit(3);return
	print("WM_TIMING scene-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	if without_ui:g.head.get_parent().visible=false
	for step in 11:
		if g.actor.is_on_floor():break
		await physics_frame
	print("WM_TIMING grounded-us=",Time.get_ticks_usec()-before," engine-ms=",Time.get_ticks_msec())
	await tick(20)
	last_pos=g.actor.position
	physics_frame.connect(scan)
	print("WM_GEOMETRY ",g.hall.ledger," rows=",g.hall.rows," scale=",root.scaling_3d_scale)
	await first_walk()
	if alternate and err<3:await misuse()
	if err<5:await transfer()
	if err<7:await cross()
	check(g.r.finished and g.r.seen!=stride and g.r.inside and g.r.level==1.,"finish correctly")
	check(g.sound.hits[3]==2 and g.sound.hits[4]==2 and g.sound.hits[6]==1,"event not repeated")
	check(goal_sample>=227 and wet_sample>91 and dry_trace>27 and float_sample>155 and ramp_sample>155,"sample counts")
	if alternate:check(mat_sample>39 and max_band>=124 and contact>=.336 and contact<.37,"pressure, wide band, real gate contact")
	check(ramp_error<.022 and float_error<.003 and peak_stride<.061 and min_clear>1.80,"no steps, launch or pinch")
	check(lowest> -1.374 and lowest< -1.343 and faults.max()==0,"bounded route, both lamps and HUD")
	check(g.hall.lock_checks>799 and g.hall.lock_faults==0 and g.hall.level_checks>120 and g.hall.level_faults==0,"four lock and four alignment rays")
	if photos:
		check(g.sound.channels.size()==12 and g.sound.count>=11,"live spatial channels")
		for ch in g.sound.channels:check(not ch.playing and not ch.stream_paused,"stopped "+str(ch.name))
	print("WM_TRAVEL metres=",distance0," age=",g.age," samples=",samples," max=",peak_stride," min_y=",lowest," max_y=",highest," faults=",faults," aperture=",min_clear," mat=",mat_sample," contact=",contact," transit=",dry_trace," ramp=",ramp_sample," float=",float_sample," stain=",wet_sample," sight=",first_seen," moving=",goal_sample," band=",max_band," rng=",ramp_error,",",float_error," locks=",g.hall.lock_checks,",",g.hall.lock_faults," aligned=",g.hall.level_checks,",",g.hall.level_faults," sfx=",g.sound.hits," started=",g.sound.count)
	physics_frame.disconnect(scan)
	if g.r.finished:
		key(KEY_R,true)
		await scene_changed
		g=current_scene
		key(KEY_R,false)
		await tick(12)
		check(g.r.level==0. and not g.r.marked and g.r.drips==0 and g.actor.is_on_floor() and g.rig.hands.visible,"real restart")
	else:err+=1
	if args.has("--exit"):
		await tap(KEY_ESCAPE)
		if not g.paused:quit(5);return
		key(KEY_Q,true)
		await scene_changed
		key(KEY_Q,false)
		await tick(18)
		var restored:bool=current_scene.scene_file_path=="res://office.tscn" and absf(root.scaling_3d_scale-1.)<.0001
		print("WM_TITLE scene=",current_scene.scene_file_path," scale=",root.scaling_3d_scale," restored=",restored)
		checks+=1
		if not restored:err+=1
	else:
		g.pause_game(true)
		g._release()
	print("WM_ROUTE pad=",pad," reverse=",alternate," stride=",stride," ",checks," checks, ",err," failures")
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+156
		while Time.get_ticks_msec()<until:await process_frame
	quit(1 if err else 0)
