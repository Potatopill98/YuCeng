extends RefCounted

const R=preload("res://bath/ritual.gd")
const Cleaner=preload("res://bath/cleaner.gd")
const Worker=preload("res://office/worker.gd")
const PANE_SIZE=Vector2(4.14,1.516)
const MIRROR_RES=[Vector2i(448,252),Vector2i(960,540),Vector2i(1280,720)]
const LOW_PERIOD_US=33333
var mirror_due_us=0
var mirror_was_live=false
var mirror_dirty=true
var last_threat=false
var last_pose_us=0

# Broadly keep a 30 Hz reflected scene without dropping the main frame, UI,
# physical state, or mirror-clue updates, and never catch up in a burst.
func mirror_update(draw_live:bool, low:bool, now:int, urgent:bool=false) -> int:
	if not draw_live:
		mirror_was_live=false
		return SubViewport.UPDATE_DISABLED
	var first=not mirror_was_live
	mirror_was_live=true
	if not low:
		return SubViewport.UPDATE_ALWAYS
	if not (urgent or first) and now<mirror_due_us:
		return SubViewport.UPDATE_DISABLED
	if urgent or first: mirror_due_us=now+LOW_PERIOD_US
	else: mirror_due_us=maxi(now+LOW_PERIOD_US/2,mirror_due_us+LOW_PERIOD_US)
	return SubViewport.UPDATE_ONCE
var panes=[]
var viewport
var reflected
var cleaner=Cleaner.new()
var worker
var cloth
var reach=0.
var prepared=false
var quality=-1
var last=-1

func build(g):
	viewport=SubViewport.new()
	g.add_child(viewport)
	viewport.name="Silver"
	viewport.size=Vector2i(960,540)
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.world_3d=g.get_world_3d()
	reflected=Camera3D.new()
	viewport.add_child(reflected)
	reflected.rotation.y=PI
	reflected.cull_mask=3
	reflected.far=52.
	reflected.current=true
	for center in R.MIRRORS:
		var pane=MeshInstance3D.new()
		g.add_child(pane)
		pane.mesh=QuadMesh.new()
		pane.mesh.size=PANE_SIZE
		pane.layers=4
		pane.position=center
		pane.cast_shadow=0
		var finish=ShaderMaterial.new()
		pane.material_override=finish
		finish.shader=preload("res://bath/glass.gdshader")
		finish.set_shader_parameter("grain",g.grain)
		finish.set_shader_parameter("reflection",viewport.get_texture())
		panes.append(finish)
	cleaner.build(g)

func make_cloth(g,cam):
	cloth=g.root3(cam,Vector3.ZERO)
	# Damp folded towel and the back of the left glove.
	g.box(cloth,Vector3.ZERO,Vector3(.223,.205,.018),"a5997d")
	for j in 11:
		var fold=g.box(cloth,Vector3((j-5)*.021,sin(1.2*j)*.004,.002*sin(j*2.)),Vector3(.022,.212+.006*cos(j),.021),"a5997d")
		fold.rotation.z=.016*sin(j)
		for y in [-.073,-.085]: g.box(cloth,Vector3((j-5)*.021,y+sin(j*1.2)*.004,.012+.002*sin(j*2.)),Vector3(.022,.006,.004),"74513b")
	var glove="242927"
	g.oval(cloth,Vector3(-.011,-.028,.036),Vector3(.119,.135,.068),glove)
	for j in 4:
		var x=-.055+j*.027
		var digit=g.oval(cloth,Vector3(x,.036,.03),Vector3(.029,.115-.012*absf(j-2),.034),glove)
		digit.rotation.z=-.095*(j-1)
		g.oval(cloth,Vector3(x,.018,.047),Vector3(.021,.012,.006),"958668")
	g.oval(cloth,Vector3(.046,-.019,.036),Vector3(.037,.104,.04),glove).rotation.z=-.57
	var wrist=Vector3(-.019,-.069,.04)
	var end=Vector3(-.123,-.344,.187)
	g.beam(cloth,wrist,end,.053,"b58a25",0)
	g.beam(cloth,wrist,wrist.lerp(end,.22),.056,glove,0)
	g.beam(cloth,wrist.lerp(end,.22),wrist.lerp(end,.28),.055,"ced5bf",0)
	cleaner.layer(cloth,4)
	cloth.scale=Vector3.ONE*.42
	cloth.visible=false

func rub(game,dt):
	if not cloth: return
	var r=game.game
	var b=r.ritual
	var wiping=b.wiping==r.peers[r.me].slot
	var phase=b.pressure*2.84
	var count=clampf(phase,0.,5.)
	reach=move_toward(reach,1. if wiping else 0.,dt*7.)
	cloth.visible=reach>.01 and not game.note
	if not cloth.visible: return
	var sweep=-cos(PI*count)
	var h=lerpf(-.075,.084,count/5.)-.407*smoothstep(4.38,5.54,phase)
	cloth.position=Vector3(-.048+.118*sweep,h-.29*(1.-reach),-.24)
	cloth.rotation=Vector3(.09,-.07,-.22-.26*sweep)

func prepare(g,game):
	game.cam.cull_mask=5
	# First-person geometry must never be rendered inside the glass.
	if game.kit.hand:
		cleaner.layer(game.kit.hand,4)
		cleaner.layer(game.kit.legs,4)
		make_cloth(g,game.cam)
		worker=Worker.new()
		g.add_child(worker)
		worker.construct(g,game.game.peers[game.game.me].slot)
		worker.number.visible=false
		worker.demo=0
		cleaner.layer(worker,2)
		prepared=true

# The three panes are world-aligned XY quads. Reject a complete pane only;
# a camera pressed into its centre can see it without seeing any of its corners.
# The safety margin keeps grazing views live. This never gates the simulation.
func pane_in_view(cam: Camera3D, center: Vector3) -> bool:
	const HALF_SIZE = PANE_SIZE * .5
	for plane in cam.get_frustum():
		var radius := absf(plane.normal.x)*HALF_SIZE.x + absf(plane.normal.y)*HALF_SIZE.y
		if plane.distance_to(center)>radius+.16:
			return false
	return true

func update(g,game,b,t,dt):
	if not prepared: prepare(g,game)
	if quality!=game.quality:
		quality=game.quality
		viewport.size=MIRROR_RES[quality]
		mirror_dirty=true
	var eye=game.cam.position
	var index=mini(2,b.stage)
	var center=R.MIRRORS[index]
	var depth=eye.z-center.z
	var d=maxf(.33,depth)
	var sight=-game.cam.basis.z
	var visible=b.stage<3 and depth>=-.05 and d<17. and (sight.dot((center-eye).normalized())>-.05 or d<2.6)
	var age=t-b.attack_at
	var attacked=b.victim==game.game.peers[game.game.me].slot and age>=0. and age<=1.13
	if last!=index:
		mirror_dirty=true
		for m in panes: m.set_shader_parameter("live",false)
		last=index
	var pane=panes[index]
	var draw_live=visible and not attacked and DisplayServer.get_name()!="headless" and pane_in_view(game.cam,center)
	var threat_now=b.pressure>.14
	var now=Time.get_ticks_usec()
	var refresh=mirror_update(draw_live,quality==0,now,mirror_dirty or threat_now!=last_threat)
	if refresh==SubViewport.UPDATE_ONCE or viewport.render_target_update_mode!=refresh: viewport.render_target_update_mode=refresh
	if refresh!=SubViewport.UPDATE_DISABLED: mirror_dirty=false
	last_threat=threat_now
	# Wet-glass symbol and cloth remain live on the main view even between capture frames.
	pane.set_shader_parameter("live",draw_live)
	pane.set_shader_parameter("cotton",game.cotton)
	if not visible or attacked:
		cleaner.body.visible=false
		pane.set_shader_parameter("wipe",0.)
		pane.set_shader_parameter("clue",0.)
		return 0.
	# Mirrored eye behind z=-10. Clip everything up to the silver surface.
	# Off-axis UVs in glass.gdshader keep parallax correct while looking sideways.
	if refresh!=SubViewport.UPDATE_DISABLED:
		reflected.position=Vector3(eye.x,eye.y,center.z-d)
		reflected.near=d+.012
		var extent=maxf(.29,maxf(.92,(absf(eye.x-center.x)+2.16)*.5625)/d)
		reflected.fov=rad_to_deg(2.*atan(extent))
		pane.set_shader_parameter("eye",reflected.position)
		pane.set_shader_parameter("extent",Vector2(3.555556,2.)*extent)
	pane.set_shader_parameter("wipe",b.pressure)
	pane.set_shader_parameter("time",t)
	pane.set_shader_parameter("sign_id",b.answer)
	pane.set_shader_parameter("clue",smoothstep(R.READ-.09,R.READ,b.pressure))
	pane.set_shader_parameter("west",index==1)
	pane.set_shader_parameter("frost",1.-smoothstep(.03,.89,t-b.steam_at))
	# On the last pane it reaches the glass even if the player stops in time.
	var threat=b.pressure
	if index==2: threat=maxf(threat,3.14*smoothstep(1.23,1.76,b.pressure))
	if refresh!=SubViewport.UPDATE_DISABLED:
		var pose_dt=dt if quality>0 or last_pose_us==0 else clampf((now-last_pose_us)*.000001,dt,.067)
		last_pose_us=now
		if worker:
			var state=game.game.peers[game.game.me]
			worker.position=game.current+Vector3.UP*game.foot_height
			worker.rotation.y=game.game.local_yaw+PI
			worker.animate(pose_dt,g,false,state.fast,game.pitch,state.crouch,state.air)
			worker.visible=threat<2.49
		cleaner.body.visible=threat_now
		if cleaner.body.visible: cleaner.pose(eye,center,t,threat,b.stage)
	return b.pressure/R.LIMIT
