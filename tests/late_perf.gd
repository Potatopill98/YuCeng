extends SceneTree

# Diagnostics only: initialized via the real menu/room entry, then place a
# stable camera at deterministic points. GPU time measures the root viewport;
# report display intervals separately, including work outside rendering.
var g
var r
var view_rid: RID
var saved={}
var capture_dir=""

func _initialize():
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	root.position=Vector2i(-16300,-16300)
	call_deferred("run")

func q(values:Array,ratio:float):
	values.sort()
	return values[clampi(ceili(ratio*values.size())-1,0,values.size()-1)]

func frames(n:int):
	for i in n: await process_frame

func sample(tag:String, at:Vector3, angle:float):
	var a=r.peers[r.me]
	a.p=at
	a.yaw=angle
	r.local_yaw=angle
	r.bodies[r.me].reset(a,r.bodies[r.me].last_press)
	g.current=at
	await frames(40)
	var gpu=[]
	var cpu=[]
	var dt=[]
	var draws=[]
	var triangles=[]
	var available=RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	var prims=RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	var visible=RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var shadow=RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	for i in 101:
		var old=Time.get_ticks_usec()
		await process_frame
		if i==0: continue
		dt.append((Time.get_ticks_usec()-old)*.001)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view_rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view_rid))
		draws.append(RenderingServer.viewport_get_render_info(view_rid,visible,available)+RenderingServer.viewport_get_render_info(view_rid,shadow,available))
		triangles.append(RenderingServer.viewport_get_render_info(view_rid,visible,prims)+RenderingServer.viewport_get_render_info(view_rid,shadow,prims))
	if not capture_dir.is_empty() and g.quality==2 and not saved.has(tag):
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		if image:
			var file=capture_dir.path_join(("05" if r.early else "04")+"-"+tag.replace(" ","_")+".jpg")
			print("SHOT ", file, " status ",image.save_jpg(file,.93))
		saved[tag]=true
	print("PERF ",JSON.stringify({"location":tag,"quality":g.quality,"gpu_p50":q(gpu,.50),"gpu_p95":q(gpu,.95),"render_cpu_p95":q(cpu,.95),"interval_p95":q(dt,.95),"draw_p50":q(draws,.50),"primitive_p50":q(triangles,.50)}))

func run():
	var args=OS.get_cmdline_user_args()
	if "--capture" in args:
		capture_dir=ProjectSettings.globalize_path("res://../qa/render")
		DirAccess.make_dir_recursive_absolute(capture_dir)
	if DisplayServer.get_name()=="headless": push_error("Use a real renderer"); quit(2); return
	g=load("res://office.tscn").instantiate()
	root.add_child(g)
	await frames(4)
	r=g.game
	g.testing=true
	g.chapter=5 if "--early" in args else 4
	g.begin(0)
	await frames(8)
	if not r.ready_to_play or r.late_floor()==0: push_error("No level"); quit(3); return
	g.set_physics_process(false)
	r.set_physics_process(false)
	view_rid=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view_rid,true)
	print("ADAPTER ",RenderingServer.get_video_adapter_name()," ",root.get_visible_rect().size)
	var b=r.late_rules()
	for quality in [2,1,0,2]:
		g.quality=quality
		g.apply_settings()
		await sample("entry",r.spawn_point(0),0.)
		await sample("forward action",Vector3(b.POINTS[0].x,0.,b.POINTS[0].z+1.55),0.)
		if r.early: await sample("printer",Vector3(b.POINTS[4].x,0.,b.POINTS[4].z-1.55),PI)
		else: await sample("courtyard center",Vector3(0.,0.,4.7),0.)
	g.stop_audio()
	r.shutdown()
	quit()
