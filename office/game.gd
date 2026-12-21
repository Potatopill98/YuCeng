extends Node3D

const L = preload("res://office/level.gd")
const R = preload("res://office/round.gd")
const RoomRoute=preload("res://office/room_route.gd")
const RoomTunnel = preload("res://office/invite_tunnel.gd")
const Garage = preload("res://garage/level.gd")
const T = preload("res://garage/traffic.gd")
const Bath=preload("res://bath/level.gd")
const B=preload("res://bath/ritual.gd")
const Station=preload("res://rail/level.gd")
const S=preload("res://rail/service.gd")
var in_yard=false
var in_early=false
var in_school=false
var in_runout=false
const ChapterPicker = preload("res://office/chapter_picker.gd")
# Legacy diagnostic projection (the formal selector uses ChapterPicker).
static var CHAPTERS: Array[String] = ChapterPicker.legacy_titles()
var annex
var in_rail=false
var chapter=0
var chapter_picker:=ChapterPicker.new()
var preview_launching:=false
var airwell_transfer:=preload("res://office/airwell_transfer.gd").new()
var _airwell_deadline_ms:=0
var _airwell_posted:=false
var in_bath=false
var stall_index=0
var select_garage: bool:
	get: return chapter==1
	set(value): chapter=1 if value else 0
var in_garage=false
var reading=-1
var face_attack=false
var impact_time=-100.
var fell=false
var shot_yaw=0.
var shot_pitch=0.
const RECORD=10
const Figure = preload("res://office/figure.gd")
const Worker = preload("res://office/worker.gd")
const PlayerView = preload("res://player/player_view.gd")
var local_keyboard = preload("res://player/local_input.gd").new()
var shoulder_view:=preload("res://player/shoulder.gd").new()
var kit = preload("res://office/kit.gd").new()
var fitting = preload("res://office/fitting.gd").new()
var level
var game
var cam
var torch
var hud
var lens
var keeper
var avatars = {}
var mode = -1
var menu = 0
var address = ""
var joining = false
var lan = false
var copied_until = 0.
var waiting = false
var paused = false
var note = false
var panel = -1
var pitch = -.033
var foot_height=0.
var in_air=false
var impact=0.
var pace = 0.
var steps = 0.
var current = Vector3.ZERO
var view_epoch = -1
var screen_time = 0.
var message = ""
var ttl = 0.
var quality = 2
var sensitivity = .0021
var muted = false
var guidance = false
var guidance_touched:=false
var settings_open = false
var option = 0
var brightness_idx = 1
var beat
var last_count = -1
var previous_result = R.PLAY
var args = OS.get_cmdline_user_args()
var testing = false
var ip = ""
var lan_ips:=[]
var focus_id = -1
var target_id = -1
var extra
var arrival = false
var pointer = Vector2.ZERO

const FIXED_OFFICE = "res://assets/office_fixed.scn"
const FIXED_GARAGE = "res://assets/garage_fixed.scn"
static var fixed_office: PackedScene
static var fixed_garage: PackedScene

var cotton=false
const Preferences=preload("res://office/preferences.gd")
const COSTUME="user://cotton.cfg"
var double_outfit
var display_case
var samples=[]

func switch_cotton():
	cotton=not cotton
	if not Preferences.save_cotton(cotton): say("美化包设置仅本次生效。")
	apply_settings()

func set_costumes():
	level.lighting.cotton=cotton
	lens.material.set_shader_parameter("cotton",cotton)
	if in_rail or in_yard or in_early or in_school or in_runout:
		level.dress(cotton)
		# The phone route hides the keeper and skips the old monitor update.
		if in_early:keeper.dress(cotton)
	elif in_bath:
		level.reflection.cleaner.dress(cotton)
	elif in_garage:
		level.watcher.dress(cotton)
	else:
		keeper.dress(cotton)
		if cotton and not double_outfit:
			double_outfit=preload("res://office/cotton.gd").new()
			double_outfit.double_mask(extra,0)
		if double_outfit: double_outfit.wear(cotton)
		level.lighting.static_key=[]
		level.lighting.apply(level,game.time_passed)
	if cotton:
		beat.volume_db=-60.
	if display_case: display_case.visible=false

func show_samples():
	var show=cotton and mode<0 and settings_open and not fitting.visible
	if show and not display_case:
		display_case=Node3D.new()
		cam.add_child(display_case)
		display_case.position=Vector3(.078,.005,-.35)
		var fill=OmniLight3D.new()
		display_case.add_child(fill)
		fill.position=Vector3(-.032,.091,.135)
		fill.omni_range=.28
		fill.light_energy=.012
		for i in 4:
			var toy=preload("res://office/cotton.gd").new()
			var doll=toy.sample(display_case,i)
			doll.scale=Vector3.ONE*.066
			samples.append([toy,doll])
	if not display_case: return
	display_case.visible=show
	if show:
		for i in 4:
			var t=screen_time+i*2.
			var doll=samples[i][1]
			doll.position=Vector3((i-1.5)*.063,-.015+.003*sin(t*2.),0)
			doll.rotation=Vector3(.04,-.145*(i-1.5)-.16+.084*sin(t),.057*cos(t*1.7))
			samples[i][0].update(t,.56)

var score=preload("res://audio/night_score.gd").new()

func _ready():
	if get_tree().has_meta(ChapterPicker.PREVIEW_RETURN):
		var previous:=int(get_tree().get_meta(ChapterPicker.PREVIEW_RETURN))
		get_tree().remove_meta(ChapterPicker.PREVIEW_RETURN)
		if not ChapterPicker.standalone_scene(previous).is_empty():
			chapter=previous
	add_child(score)
	var pref=ConfigFile.new()
	if pref.load(COSTUME)==OK: cotton=pref.get_value("appearance","cotton",false)==true
	if "--cotton" in args: cotton=true
	if "--original" in args: cotton=false
	if "--office-procedural" not in args and ResourceLoader.exists(FIXED_OFFICE):
		if fixed_office==null: fixed_office = load(FIXED_OFFICE)
		if fixed_office: level = fixed_office.instantiate()
	if not level: level = L.new()
	game = R.new()
	cam = Camera3D.new()
	torch = preload("res://player/flashlight.gd").make()
	testing = "--late-lan-test" in args or "--cotton-test" in args or "--rail-view" in args or "--rail-test" in args or "--movement-test" in args or "--bath-test" in args or "--bath-view" in args or "--office-test" in args or "--office-view" in args or "--net-test" in args or "--garage-test" in args or "--garage-view" in args
	add_child(level)
	level.build()
	game.name = "Round"
	game.level = level
	add_child(game)
	game.announced.connect(announce)
	game.interrupted.connect(on_disconnect)
	game.changed.connect(refresh)
	add_child(cam)
	cam.current = true
	cam.near = .043
	cam.far = 64.
	cam.fov = 70.
	cam.add_child(torch)
	add_child(kit)
	add_child(fitting)
	fitting.build(self)
	keeper = level.get_node_or_null("NightKeeper")
	if keeper:
		keeper.restore_pose()
		# The office is freed at the B1 transition; the shared round keeps this actor.
		keeper.reparent(self,true)
	else:
		keeper = Figure.new()
		add_child(keeper)
		keeper.construct(level)
	keeper.visible = false
	extra = make_figure(0)
	extra.position = Vector3(0,0,14.48)
	extra.visible = false
	extra.number.visible = false
	var canvas = CanvasLayer.new()
	add_child(canvas)
	lens = ColorRect.new()
	canvas.add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.material = ShaderMaterial.new()
	lens.material.shader = preload("res://lens.gdshader")
	hud = preload("res://office/ui.gd").new()
	hud.g = self
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level.sound("air",null,-22.,true)
	level.sound("ballast",L.BOARD,-21.,true)
	beat = level.sound("pulse",null,-60.,true)
	refresh_lan_ips()
	muted = AudioServer.is_bus_mute(0)
	Preferences.restore(get_tree())
	var view_pref:Array=get_tree().get_meta(&"shift_view")
	shoulder_view.enabled=view_pref[0]
	guidance=view_pref[1]
	guidance_touched=view_pref[2]
	var prefs=get_tree().get_meta("office_prefs",[2,1,false,muted,.0021])
	quality=prefs[0]
	brightness_idx=prefs[1]
	level.lighting.reduced=prefs[2]
	muted=prefs[3]
	sensitivity=prefs[4]
	apply_settings()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_camera()
	if testing:
		var suite = load("res://tests/late_lan.gd" if "--late-lan-test" in args else "res://tests/cotton.gd" if "--cotton-test" in args else "res://tests/rail.gd" if "--rail-view" in args or "--rail-test" in args else "res://tests/movement.gd" if "--movement-test" in args else "res://tests/bath.gd" if "--bath-test" in args or "--bath-view" in args else "res://tests/garage.gd" if "--garage-test" in args or "--garage-view" in args else "res://tests/office.gd").new()
		add_child(suite)
		suite.call_deferred("run",self)

func make_figure(slot):
	var model = Worker.new()
	add_child(model)
	model.construct(level,slot)
	return model

func menu_camera():
	level.props.title_frame(screen_time)
	cam.position = Vector3(-.126+.018*sin(screen_time*.22),1.123,1.38)
	cam.look_at(Vector3(.074,1.012,.017))
	cam.fov = 41.

func announce(text,clip,location):
	if text!="": say(text)
	if clip!="": level.sound(clip,null if location==Vector3.ZERO else location,-10.)

func say(text,duration=4.3):
	message = text
	ttl = duration

func enter_floor(bath,rail=false,extension=0):
	shoulder_view.leave(self)
	stop_audio()
	var office=level
	if in_garage and is_instance_valid(office.watcher.scare):
		office.watcher.scare.hide()
		office.watcher.scare.queue_free()
	if in_bath and is_instance_valid(office.reflection.cleaner.apparition):
		office.reflection.cleaner.apparition.hide()
		office.reflection.cleaner.apparition.queue_free()
	if in_rail and is_instance_valid(office.clerk.scare):
		office.clerk.scare.hide()
		office.clerk.scare.queue_free()
	lens.material.set_shader_parameter("fade",0.)
	lens.material.set_shader_parameter("danger",0.)
	remove_child(office)
	level=Station.new() if rail else Bath.new() if bath else null
	if extension>0:
		var paths=["","res://courtyard/level.gd","res://early_shift/level.gd","res://school/level.gd","res://runout/level.gd"]
		level=load(paths[extension]).new()
	if extension==0 and not rail and not bath and "--garage-procedural" not in args and ResourceLoader.exists(FIXED_GARAGE):
		if fixed_garage==null: fixed_garage=load(FIXED_GARAGE)
		if fixed_garage: level=fixed_garage.instantiate()
	if not level: level=Garage.new()
	game.level=level
	add_child(level)
	if extension==4:
		level.build(office,game.host and not game.online and game.internet==null)
	else:
		level.build(office)
	if rail or extension in [1,2]:
		annex=preload("res://office/annex.gd").new()
		level.add_child(annex)
		annex.make(level,extension)
	if bath or extension==1:
		preload("res://lore/coat.gd").hang(level.stage if bath else annex.stage,2 if bath else 4)
	if game.host and rail: game.service.chase.build(level.blocks)
	elif game.host and not bath and extension==0: game.traffic.pursuit.build(level.blocks)
	office.queue_free()
	in_rail=rail
	in_yard=extension==1
	in_early=extension==2
	in_school=extension==3
	in_runout=extension==4
	in_garage=not bath and not rail and extension==0
	in_bath=bath
	face_attack=false
	cam.cull_mask=5 if bath else 1048575
	beat=level.sound("pulse",null,-60.,true)
	arrival=false
	keeper.visible=false
	extra.visible=false
	cam.far=118. if (in_school or in_runout) else 85.
	cam.fov=PlayerView.FIRST_PERSON_FOV
	apply_settings()

func refresh():
	if game.in_runout and not in_runout: enter_floor(false,false,4)
	elif game.in_school and not in_school: enter_floor(false,false,3)
	elif game.courtyard and not in_yard: enter_floor(false,false,1)
	elif game.early and not in_early: enter_floor(false,false,2)
	elif game.rail and not in_rail: enter_floor(false,true)
	elif game.bath and not in_bath: enter_floor(true)
	elif game.garage and not in_garage: enter_floor(false)
	if in_bath: level.status(game.ritual)
	if in_garage: level.status(game.traffic)
	var count = game.chosen.size()
	if not in_rail and not in_garage and not in_bath and not in_yard and not in_early and not in_school and not in_runout and (count!=last_count or previous_result!=game.outcome):
		level.show_status(count,game.code,game.chosen)
		last_count = count
		arrival = count==3
		extra.visible = arrival
		panel = -1
	if previous_result!=game.outcome:
		reading=-1
		paused = false
		note = false
		settings_open = false
		previous_result = game.outcome
		if game.outcome!=R.PLAY: kit.hide_kit()
		if game.outcome!=R.PLAY and in_runout: level.update_runout(self,0.)
		if game.outcome==R.WON and (in_yard or in_early or in_school or in_runout):
			torch.visible=false
			for model in avatars.values(): model.visible=false
			if in_yard:
				cam.position=Vector3(0,1.65,2.3)
				cam.look_at(Vector3(game.yard.POINTS[game.yard.target].x,4.8,-11))
		if game.outcome==R.WON and in_rail:
			torch.visible=false
			for model in avatars.values(): model.visible=false
			level.train.depart(self,0.)
		elif game.outcome==R.WON and in_bath:
			cam.position=Vector3(-3.25,1.51,11.62)
			cam.look_at(Vector3(-4.32,1.27,10.5))
			cam.fov=49.
			torch.visible=false
			for model in avatars.values(): model.visible=false
			level.reflection.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		elif game.outcome==R.WON and not in_garage and not in_yard and not in_early and not in_school and not in_runout:
			# Return to the observation point for the final unexplained head count.
			cam.position = Vector3(.95,1.49,10.42)
			cam.look_at(Vector3(1.91,1.35,14.56))
			cam.fov = 50.
			torch.visible = false
			keeper.visible = false
			for model in avatars.values(): model.visible = false
			level.lighting.alarm = 0.
			level.lighting.apply(level,game.time_passed)
			lens.material.set_shader_parameter("danger",0.)
		elif game.outcome==R.WON and in_garage:
			cam.position=Vector3(11,1.61,-23.85)
			cam.look_at(Vector3(9.66,1.48,-27.7))
			cam.fov=55.
			torch.visible=false
			for model in avatars.values(): model.visible=false
		if game.outcome==R.PLAY:
			score.reset()
			fell=false
			face_attack=false
			lens.material.set_shader_parameter("fade",0.)
			for model in avatars.values(): model.visible = true
			game.local_yaw = 0.
			foot_height=0. 
			in_air=false
			impact=0.
			steps=0.
			game.local_sneak=false
			pitch = -.033
			current = Vector3.ZERO
			game.local_lit = false
			game.local_axis=Vector2.ZERO
			focus_id=-1
			lens.material.set_shader_parameter("danger",0.)
			ttl = 0.
			if in_runout: cam.fov=81.
		set_mouse()

func set_mouse():
	var free = mode<0 or paused or waiting or game.outcome!=R.PLAY or testing
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED

func stop_audio():
	score.reset()
	var mix=level.get_node_or_null("BreachSound")
	if mix: mix.stop_all()
	for node in level.get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D: node.stop()

func on_disconnect(reason):
	stop_audio()
	if testing:
		print("FAIL unexpected disconnection ",reason," ",game.internet.status if game.internet else "")
		get_tree().quit(1)
		return
	waiting = false
	if mode==2:get_tree().set_meta(&"failed_join_mode",lan)
	game.shutdown()
	get_tree().set_meta("lost_message",reason)
	get_tree().reload_current_scene.call_deferred()

func leave():
	shoulder_view.leave(self)
	stop_audio()
	game.shutdown()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()

func copy_invite():
	if game.internet and game.internet.ready and game.internet.room!="":
		DisplayServer.clipboard_set(game.internet.room)
		copied_until=screen_time+2.
		if not paused: say("房间号已复制，发给一起值班的朋友。",2.2)

func refresh_lan_ips():
	lan_ips=RoomRoute.lan_addresses()
	ip=lan_ips[0] if not lan_ips.is_empty() else "未找到内网地址"

func change_network():
	lan=not lan
	address=""
	ttl=0.

func confirm_chapter(index: int) -> void:
	if not ChapterPicker.selectable(index): return
	chapter_picker.focus=index
	chapter=index
	chapter_picker.opened=false
	menu=0
	ttl=0.

# Present a real handover card before starting the synchronous scene switch.
# A deferred call alone does not guarantee even one drawn viewport. No percent
# or cancel hint is shown: once the engine starts switching it may not process input.
func _cleared_runout()->bool:
	return in_runout and game.outcome==R.WON

func _accept_receipt():
	if not _cleared_runout():
		game.restart()
		return
	if level.receipt_shot_active() or preview_launching:return
	if game.online:
		airwell_transfer.start(game)
		return
	chapter=ChapterPicker.AIRWELL_INDEX
	begin(0)

func _transfer_crew():
	if preview_launching:return
	preview_launching=true
	var hosting:bool=game.host
	lan=game.internet==null
	var destination:String=address if lan else game.internet.next_duty
	chapter=ChapterPicker.AIRWELL_INDEX
	shoulder_view.leave(self)
	stop_audio()
	game.shutdown()
	_open_room(RoomRoute.AIRWELL,hosting,destination,airwell_transfer.take_tunnel() if hosting else null)

func _exit_tree():
	airwell_transfer.cancel()
	_clear_airwell_wait()

func _queue_airwell_card() -> void:
	_airwell_deadline_ms=Time.get_ticks_msec()+8000
	_airwell_posted=false
	hud.airwell_painted=false
	hud.airwell_loading=true
	hud.queue_redraw()
	RenderingServer.frame_post_draw.connect(_airwell_post)
	get_window().focus_exited.connect(_cancel_airwell)

func _airwell_post() -> void:
	if _airwell_deadline_ms==0 or _airwell_posted or not is_inside_tree(): return
	if not is_instance_valid(hud) or not hud.airwell_painted: return
	_airwell_posted=true
	if OS.get_environment("YUCENG_AIRWELL_TRACE")=="1":
		print("AW_TICKET posted us=",Time.get_ticks_usec()," frame=",Engine.get_process_frames())

func _clear_airwell_wait() -> void:
	_airwell_deadline_ms=0
	_airwell_posted=false
	if RenderingServer.frame_post_draw.is_connected(_airwell_post):
		RenderingServer.frame_post_draw.disconnect(_airwell_post)
	if get_window().focus_exited.is_connected(_cancel_airwell):
		get_window().focus_exited.disconnect(_cancel_airwell)

func _cancel_airwell() -> void:
	if _airwell_deadline_ms==0: return
	_clear_airwell_wait()
	preview_launching=false
	if is_instance_valid(hud):
		hud.airwell_loading=false
		hud.airwell_painted=false
		hud.queue_redraw()
	set_mouse()

func _poll_airwell_card() -> void:
	if Time.get_ticks_msec()>=_airwell_deadline_ms:
		_cancel_airwell()
		say("风井画面未就绪，已返回菜单。请重试。",4.)
		return
	if not _airwell_posted: return
	if not preview_launching or (mode>=0 and not _cleared_runout()) or chapter!=ChapterPicker.AIRWELL_INDEX or get_tree().current_scene!=self:
		_cancel_airwell()
		return
	_clear_airwell_wait()
	if OS.get_environment("YUCENG_AIRWELL_TRACE")=="1":
		print("AW_TICKET commit us=",Time.get_ticks_usec()," frame=",Engine.get_process_frames())
	_launch_solo_preview(chapter)
	# On success the old root is already out of the scene tree.
	if not preview_launching and is_inside_tree():
		hud.airwell_loading=false
		hud.airwell_painted=false
		hud.queue_redraw()
		set_mouse()

func _launch_solo_preview(index: int) -> void:
	var path:=ChapterPicker.standalone_scene(index)
	var next_scene: PackedScene
	if not path.is_empty() and ResourceLoader.exists(path,"PackedScene"):
		next_scene=ResourceLoader.load(path,"PackedScene") as PackedScene
	if next_scene==null or not next_scene.can_instantiate():
		preview_launching=false
		say("这关的试玩场景没能载入，请检查游戏文件。",4.)
		return
	var tree:=get_tree()
	tree.set_meta(ChapterPicker.PREVIEW_RETURN,index)
	if _cleared_runout():shoulder_view.leave(self)
	stop_audio()
	var err:=tree.change_scene_to_packed(next_scene)
	if err!=OK:
		tree.remove_meta(ChapterPicker.PREVIEW_RETURN)
		preview_launching=false
		say("这关的试玩场景没能打开。",4.)

func _enter_invited_chapter(tag:String):
	var prepared
	if lan:
		# The connected ENet peer is already on the right server. Preserve it.
		prepared=multiplayer.multiplayer_peer
		game.online=false
	else:
		prepared=RoomTunnel.new()
		if prepared.take_invitation(game.internet)!=OK:
			on_disconnect("无法准备本机联机端口，请返回重试。")
			return
	game.shutdown()
	mode=-1
	waiting=false
	_open_room(tag,false,address,prepared)

func _open_room(tag:String,as_host:bool,destination:String,prepared=null):
	var entry=RoomRoute.ROOMS[tag]
	chapter=ChapterPicker.Catalog.index_of(entry.number)
	var tree=get_tree()
	tree.set_meta(entry.meta,{chapter=entry.number,host=as_host,local=lan,address=destination,prepared=prepared})
	tree.set_meta(ChapterPicker.PREVIEW_RETURN,chapter)
	if tree.change_scene_to_file(entry.scene)==OK:
		preview_launching=true
		stop_audio()
	else:
		if prepared:prepared.close()
		tree.remove_meta(entry.meta)
		tree.remove_meta(ChapterPicker.PREVIEW_RETURN)
		preview_launching=false
		say("无法进入房间，请重试。")

func begin(choice):
	if choice==4:
		stop_audio()
		get_tree().quit()
		return
	if choice==3:
		settings_open=true
		option=0
		return
	if choice==2 and not joining:
		joining = true
		ttl = 0.
		return
	if choice==2 and not lan and not R.Internet.valid(address,8):
		say("请填写 8 位房间号，区分大小写。")
		return
	if choice==2 and lan and (not address.is_valid_ip_address() or ":" in address):
		say("请填写房主的局域网 IPv4 地址。")
		return
	if choice==1:
		if lan:refresh_lan_ips()
		var tag=RoomRoute.for_host(chapter)
		if tag in RoomRoute.ROOMS:
			_open_room(tag,true,address)
			return
	if choice==1 and ChapterPicker.host_route(chapter)==ChapterPicker.HostRoute.UNAVAILABLE:
		say("第 %d 关的联机尚未开放，请选择第 1–10 关创建房间。" % ChapterPicker.Catalog.number_at(chapter),4.)
		return
	if choice==0:
		match ChapterPicker.solo_route(chapter):
			ChapterPicker.SoloRoute.AIRWELL, ChapterPicker.SoloRoute.MIRROR, ChapterPicker.SoloRoute.DEVELOPMENT_PREVIEW:
				if not preview_launching:
					preview_launching=true
					if chapter==ChapterPicker.AIRWELL_INDEX and DisplayServer.get_name()!="headless":
						_queue_airwell_card()
					else:
						_launch_solo_preview.call_deferred(chapter)
				return
			ChapterPicker.SoloRoute.UNAVAILABLE:
				say("这关暂未开放，请从关卡列表重新选择。",4.)
				return
	game.garage=select_garage and choice!=2
	game.bath=chapter==2 and choice!=2
	game.rail=chapter==3 and choice!=2
	game.set_late_floor(chapter-3 if chapter>3 and choice!=2 else 0,true)
	var err = game.start(choice,address,not lan)
	if err!=OK:
		say("请检查地址和局域网端口。" if lan else "无法连接房间服务，请检查网络。")
		return
	if not in_rail and not in_garage and not in_bath and not in_yard and not in_early and not in_school and not in_runout: level.props.desktop.visible = false
	if display_case: display_case.hide()
	if choice==2 and not lan:game.internet.discover_chapter=true
	mode = choice
	waiting = mode==2 or game.internet!=null
	joining = false
	ttl = 0.
	cam.fov = 72.
	set_mouse()
	if waiting: return
	if mode==1: say("局域网  "+ip+"    Esc 查看地址",10.)
	elif not in_rail and not in_garage and not in_bath and not in_yard and not in_early and not in_school and not in_runout: level.sound("phone",L.BOARD,-6.)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and mode>=0 and not testing and game.active():
		paused = true
		reading=-1
		panel = -1
		note = false
		set_mouse()

func apply_settings():
	set_costumes()
	level.env.ssao_enabled=quality>0
	for lamp in level.shadow_lamps: lamp.shadow_enabled=quality==2
	# Godot 4.7 #120470: screen AA + scaled 3D + 2D MSAA breaks the resolve pass.
	# Keep FXAA and HUD resolution; restore the project's MSAA only after native scale.
	var view=get_viewport()
	if quality<2: view.msaa_2d=Viewport.MSAA_DISABLED
	view.scaling_3d_scale=[.74,.86,1.][quality]
	if quality==2: view.msaa_2d=ProjectSettings.get_setting_with_override("rendering/anti_aliasing/quality/msaa_2d")
	level.lighting.brightness = [.82,1.,1.27,1.55][brightness_idx]
	if mode<0 and not in_rail and not in_garage and not in_bath and not in_yard and not in_early and not in_school and not in_runout: level.lighting.apply(level,0.)
	save_preferences()

func save_preferences():
	Preferences.store(get_tree(),[quality,brightness_idx,level.lighting.reduced,muted,sensitivity],shoulder_view.enabled,guidance,guidance_touched)

func adjust(i,dir):
	if i==5: switch_cotton(); return
	if i==6: settings_open=false; return
	var p=[quality,brightness_idx,level.lighting.reduced,muted,sensitivity]
	Preferences.adjust(p,i,dir)
	quality=p[0]
	brightness_idx=p[1]
	level.lighting.reduced=p[2]
	muted=p[3]
	sensitivity=p[4]
	apply_settings()

func chapter_picker_input(ev: InputEvent) -> bool:
	if ev is InputEventMouseMotion:
		pointer=hud.to_sheet(ev.position)
		return true
	if ev is InputEventMouseButton:
		if ev.pressed:
			pointer=hud.to_sheet(ev.position)
			if ev.button_index==MOUSE_BUTTON_LEFT:
				var item:=chapter_picker.hit(hud.paper_point(pointer))
				match item:
					ChapterPicker.Hit.PREV: chapter_picker.turn(-1)
					ChapterPicker.Hit.NEXT_PAGE: chapter_picker.turn(1)
					ChapterPicker.Hit.EXIT: chapter_picker.opened=false
					ChapterPicker.Hit.SELECT: confirm_chapter(chapter_picker.focus)
					_:
						if item>=0: confirm_chapter(item)
			elif ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				chapter_picker.turn(-1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		return true
	if not ev is InputEventKey or ev.keycode==KEY_F11: return false
	if not ev.pressed or ev.echo: return true
	match ev.keycode:
		KEY_ESCAPE,KEY_L: chapter_picker.opened=false
		KEY_UP,KEY_W: chapter_picker.move(-1)
		KEY_DOWN,KEY_S: chapter_picker.move(1)
		KEY_LEFT,KEY_PAGEUP,KEY_A: chapter_picker.turn(-1)
		KEY_RIGHT,KEY_PAGEDOWN,KEY_D: chapter_picker.turn(1)
		KEY_HOME: chapter_picker.focus=ChapterPicker.VISIBLE_INDICES[0]
		KEY_END: chapter_picker.focus=ChapterPicker.VISIBLE_INDICES[-1]
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: confirm_chapter(chapter_picker.focus)
	return true

func _input(ev):
	if _airwell_deadline_ms>0:
		if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode==KEY_ESCAPE or ev.physical_keycode==KEY_ESCAPE):
			_cancel_airwell()
			get_viewport().set_input_as_handled()
		return
	if not hud or testing or preview_launching: return
	if airwell_transfer.active:
		if not airwell_transfer.sent_at and ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE:
			airwell_transfer.cancel()
		return
	if in_early and game.outcome==R.WON and level.end_time<3.8:
		if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE: leave()
		return
	if waiting:
		if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE: leave()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT and hud.join_at(hud.to_sheet(ev.position))==1: leave()
		return
	if fitting.visible:
		fitting.handle(self,ev)
		return
	if chapter_picker.opened and chapter_picker_input(ev): return
	if ev is InputEventMouseMotion:
		pointer = hud.to_sheet(ev.position)
		if settings_open:
			var opt = hud.option_at(pointer)
			if opt>=0: option = opt
		elif mode<0 and not joining:
			var idx = hud.menu_at(pointer)
			if idx>=0 and menu!=idx:
				menu = idx
				level.sound("punch",null,-29.).pitch_scale=2.48
		elif game.active() and not (paused or note or panel>=0 or reading>=0):
			game.local_yaw -= ev.relative.x*sensitivity
			pitch = clampf(pitch-ev.relative.y*sensitivity,-1.49,1.49)
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		var pt = hud.to_sheet(ev.position)
		if settings_open:
			var i = hud.option_at(pt)
			if i>=0: adjust(i,-1 if hud.paper_point(pt).x<374 else 1)
		elif mode<0:
			if not joining and hud.cotton_at(pt):
				switch_cotton()
				return
			if not joining and hud.chapter_at(pt):
				chapter_picker.open(chapter)
				return
			if hud.network_at(pt):
				change_network()
				return
			if joining:
				var i = hud.join_at(pt)
				if i==0: begin(2)
				elif i==1: joining=false
			else:
				if hud.enter_preview(pt):
					fitting.toggle(self)
					return
				var idx = hud.menu_at(pt)
				if idx>=0: begin(idx)
		elif paused or game.outcome!=R.PLAY:
			if paused and game.internet and hud.copy_at(pt):
				copy_invite()
				return
			var row = hud.overlay_at(pt)
			if row==0:
				if paused:
					paused=false
					set_mouse()
				elif game.host and not (in_runout and game.outcome==R.LOST): _accept_receipt()
			elif row==1 and paused:
				option=0
				settings_open=true
			elif row==2: leave()
		elif not paused: set_mouse()
	if not ev is InputEventKey or not ev.pressed or ev.echo: return
	var k = ev.keycode
	var enter = k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if k==KEY_F11:
		Preferences.fullscreen(get_window())
	if mode<0 and not settings_open and not joining and k==KEY_C:
		switch_cotton()
		return
	if mode<0 and not settings_open and k==KEY_TAB:
		change_network()
		return
	if joining:
		if k==KEY_ESCAPE: joining=false
		elif enter: begin(2)
		elif k==KEY_BACKSPACE: address=address.left(-1)
		elif k==KEY_V and ev.ctrl_pressed:
			var paste=DisplayServer.clipboard_get().strip_edges()
			if (lan and paste.is_valid_ip_address() and not ":" in paste) or (not lan and R.Internet.valid(paste,8)):
				address=paste
				ttl=0.
			else: say("剪贴板内容与当前联机方式不符。")
		elif not lan and ev.unicode>0 and char(ev.unicode) in R.Internet.SAFE and address.length()<8:
			address+=char(ev.unicode)
			ttl=0.
		elif lan and ev.unicode>0 and char(ev.unicode) in "0123456789." and address.length()<15:
			address += char(ev.unicode)
		return
	if k==KEY_G: adjust(2,1)
	if k==KEY_M: adjust(3,1)
	if k in [KEY_MINUS,KEY_EQUAL,KEY_KP_ADD,KEY_KP_SUBTRACT]:
		adjust(4,1 if k in [KEY_EQUAL,KEY_KP_ADD] else -1)
	if settings_open:
		if k==KEY_ESCAPE: settings_open=false
		elif k in [KEY_UP,KEY_W]: option=(option+6)%7
		elif k in [KEY_DOWN,KEY_S]: option=(option+1)%7
		elif k in [KEY_LEFT,KEY_A]: adjust(option,-1)
		elif enter or k in [KEY_RIGHT,KEY_D]: adjust(option,1)
		return
	if mode<0:
		if k==KEY_V: fitting.toggle(self)
		elif k==KEY_L: chapter_picker.open(chapter)
		# Fast keyboard selection stays within chapters that have a playable route.
		elif k in [KEY_LEFT,KEY_RIGHT]:
			chapter=ChapterPicker.menu_step(chapter,1 if k==KEY_RIGHT else -1,true)
		elif k in [KEY_UP,KEY_W]: menu=(menu+4)%5
		elif k in [KEY_DOWN,KEY_S]: menu=(menu+1)%5
		elif enter: begin(menu)
		elif k==KEY_ESCAPE: menu=4
		return
	if game.internet and k==KEY_C and ev.ctrl_pressed:
		copy_invite()
		return
	if game.outcome!=R.PLAY:
		if k in [KEY_ESCAPE,KEY_Q]: leave()
		elif enter and game.host and not (in_runout and game.outcome==R.LOST): _accept_receipt()
		return
	if reading>=0:
		if k in [KEY_E,KEY_ESCAPE,KEY_TAB]: reading=-1
		return
	if k==KEY_ESCAPE:
		if note: note=false
		elif panel>=0: panel=-1
		else: paused = not paused
		set_mouse()
		return
	if paused:
		if k==KEY_Q: leave()
		elif k==KEY_O: settings_open=true
		return
	if k==KEY_TAB:
		note = not note
		if note: kit.hide_kit()
		panel = -1
		return
	if not game.active() or note: return
	if panel>=0:
		if k in [KEY_1,KEY_2,KEY_LEFT,KEY_RIGHT,KEY_KP_1,KEY_KP_2]:
			game.use(panel,0 if k in [KEY_1,KEY_LEFT,KEY_KP_1] else 1)
			panel = -1
		elif k==KEY_E: panel=-1
		return
	if k==KEY_R and in_bath and game.ritual.stage<3 and (game.near(game.me,B.MIRROR) or game.near(game.me,B.ROPE)):
		game.use(B.ROPE,1)
	if k==KEY_V:
		shoulder_view.enabled=not shoulder_view.enabled
		save_preferences()
		return
	if k==KEY_SPACE:
		game.local_jump=(game.local_jump+1)&65535
		return
	if k==KEY_E: interact()
	if k==KEY_Q and in_yard and game.online: game.use(4)
	if k==KEY_Q and in_garage and game.online: game.use(T.ALERT,0)
	if k==KEY_F:
		game.local_lit = not game.local_lit
		level.sound("punch",null,-21).pitch_scale = 2.
	if k==KEY_H:
		guidance_touched=true
		guidance=not guidance
		save_preferences()

func interact():
	if focus_id>=0: kit.use_time=.41
	if focus_id<0:
		say("走近目标，对准后按 E。按 Tab 查看平面图。",2.)
	elif focus_id==R.HELP: game.use(R.HELP,target_id)
	elif in_rail or in_yard or in_early or in_school or in_runout: game.use(focus_id)
	elif in_bath:
		if focus_id!=B.MIRROR: game.use(focus_id,stall_index)
	elif focus_id>=RECORD:
		if in_garage: game.use(6+focus_id-RECORD)
		reading=focus_id-RECORD
		level.sound("print",null,-16.)
	elif in_garage: game.use(focus_id)
	elif focus_id>=R.DESK:
		if focus_id==R.LIFT and game.chosen.size()!=3: say("电梯没电，先完成三次关灯。")
		else: game.use(focus_id)
	elif focus_id==0 and game.chosen.size()==3:
		if game.local_lit: game.use(6)
		else: say("纸上有压痕，斜着照才看得清。")
	elif focus_id!=game.chosen.size(): say("灯位顺序不符。"+task_text())
	elif not game.reported: say("需先在总台按 E 通报本区灯位。")
	else: panel=focus_id

func task_text():
	if in_yard or in_early or in_school or in_runout: return game.late_rules().task(game.time_passed,guidance)
	if in_rail: return game.service.task(game.time_passed,guidance)
	if in_bath:
		var b=game.ritual
		if b.stage==4: return "全员到更衣室南侧的 04 换乘门集合"
		if b.stage==3:
			if b.released==3: return "钥匙松了    /    047"
			if guidance: return "最后开的隔间先排，按 E 拉 "+B.MARKS[b.stamp(2-b.released)]+" 绳"
			return "排汽    %d / 3    最后一间先排    /    Tab 查记录"%b.released
		if not guidance: return "镜面有了印记" if b.revealed else "洗面池    /    已开 %d 间"%b.stage
		if b.revealed: return "记住镜中符号，推开对应的隔间门"
		return "去北侧"+B.NAMES[b.stage]+"亮灯的镜子前，按住 E 擦镜"
	if in_garage:
		if not guidance and game.traffic.phase!=T.CLEAR:
			return ["04 区积水","尚有一辆车未缴费","出口正在抬杆"][game.traffic.phase]
		match game.traffic.phase:
			T.DRAIN: return "去东侧 03 洗车间启动排水泵"
			T.TOLL: return "去北侧收费亭放行" if game.traffic.checkpoint else "跟随湿轮印，穿过西侧 04 门"
			T.LEAVING: return "站在黄线外，等空车离场"
			T.CLEAR: return "穿过北侧横道，到职工通道集合"
	var count = game.chosen.size()
	if count==3: return "回到总台南侧的电梯"
	if guidance_touched and not guidance:return "灯位回执    %d / 3"%count
	if not game.reported: return ("到值班总台按 E 报灯位" if game.online else "到值班总台按 E 抄录灯位") if count==0 else "请队友或自己回总台按 E 报灯位"
	if not guidance: return "灯位回执    %d / 3"%count
	return L.LETTERS[count]+"  "+L.SECTORS[count]+"    关掉 "+L.MARKS[game.code]+" 灯"

func prompt():
	if focus_id==R.HELP: return "扶起 P%d"%(game.peers[target_id].slot+1) if game.peers.has(target_id) else "扶起队友"
	if in_yard or in_early or in_school or in_runout: return game.late_rules().prompt(focus_id)
	if in_rail: return game.service.prompt(focus_id)
	if in_bath:
		match focus_id:
			B.MIRROR: return "按住擦镜     R  拉绳放蒸汽"
			B.ROPE: return "拉下蒸汽绳"+("    "+B.MARKS[stall_index] if game.ritual.stage==3 else "")
			B.STALL: return "推门    "+B.MARKS[stall_index]
			B.CABINET: return "打开 047 号柜"
			B.GATE: return "前往换乘通道"
		return ""
	if in_garage and focus_id!=R.HELP:
		if focus_id>=RECORD: return "阅读"+Garage.FILES[focus_id-RECORD][1]
		match focus_id:
			0: return "启动排水泵"
			R.DESK: return "升闸放行"
			R.LIFT: return "进入职工通道"
		return ""
	match focus_id:
		R.HELP: return "扶起队友"
		R.DESK: return "通报灯位" if game.online else "抄录灯位"
		R.LIFT: return "乘电梯离开" if game.chosen.size()==3 else "检查电梯"
	if focus_id==0 and game.chosen.size()==3: return "核对复写联" if not game.carbon&1 else "已抄录复写联"
	if focus_id>=0: return "查看 "+L.LETTERS[focus_id]+" 区灯控"
	return ""

func look_for_target():
	focus_id = -1
	if not game.active(): return
	# The prompt follows the same capsule as the camera. Round.apply_action
	# independently repeats the reach checks against host positions.
	var view=game.peers[game.me] if game.motion_view.is_empty() else game.motion_view
	var here=view.p
	if in_runout:
		focus_id=game.runout.focus(here,cam,level.track)
		return
	for id in game.peers:
		if game.revivable(game.me,id,view):
			focus_id = R.HELP
			target_id = id
			return
	if in_school:
		focus_id=game.school.focus(here,cam)
		return
	if in_early or in_yard or in_rail:
		var b=game.service if in_rail else game.late_rules()
		focus_id=annex.focus(b,here,cam)
		if focus_id>=0: return
	if in_early:
		focus_id=game.shift.focus(here,cam)
		return
	if in_yard:
		focus_id=game.yard.sheet_focus(here,cam.position,-cam.global_basis.z)
		if focus_id>=0: return
		var closest=INF
		for obj in game.yard.POINTS.size():
			if not game.yard.near(here,obj): continue
			var offset=game.yard.POINTS[obj]-cam.position
			if offset.length_squared()<closest and (obj==3 or -cam.global_basis.z.dot(offset.normalized())>.27):
				closest=offset.length_squared()
				focus_id=obj
		return
	if in_rail:
		for obj in S.POINTS.size():
			if not game.service.near(here,obj): continue
			var offset=S.POINTS[obj]-cam.position
			if obj in [S.GATE,S.TRAIN] or -cam.global_basis.z.dot(offset.normalized())>.41: focus_id=obj
		return
	if in_bath:
		var b=game.ritual
		var best=.64
		for obj in [B.MIRROR,B.ROPE,B.STALL,B.CABINET,B.GATE]:
			for i in (3 if obj==B.STALL or (obj==B.ROPE and b.stage==3) else 1):
				if not b.near(here,obj,i): continue
				var score=-cam.global_basis.z.dot((b.point(obj,i)-cam.position).normalized())
				if score>best:
					best=score
					focus_id=obj
					stall_index=i
		return
	if in_garage:
		for i in Garage.FILES.size():
			var offset=Garage.FILES[i][0]-cam.position
			if offset.length()<1.84 and offset.z<0 and -cam.global_basis.z.dot(offset.normalized())>.88:
				focus_id=RECORD+i
				return
		for i in [0,R.DESK,R.LIFT]:
			if not game.near_position(here,i): continue
			var point=T.PUMP if i==0 else (T.BOOTH if i==R.DESK else T.EXIT)
			if i==R.LIFT or -cam.global_basis.z.dot((point-cam.position).normalized())>.28: focus_id=i
		return
	for i in range(5):
		if not game.near_position(here,i): continue
		if i==R.DESK and game.chosen.size()==3: continue
		var point = L.LIFT if i==R.LIFT else (L.BOARD if i==R.DESK else L.PANELS[i])
		if preload("res://player/focus.gd").faces(cam.position,-cam.global_basis.z,point): focus_id=i

func _physics_process(dt):
	if mode<0 or (paused and not game.online): return
	if in_garage and game.outcome==R.PLAY: level.set_openings(dt)
	if not testing:
		game.local_sneak=false
		local_keyboard.sample_ground_keyboard(game.active() and not (paused or note or panel>=0 or reading>=0), in_runout)
		game.local_sneak=local_keyboard.sneak
		game.local_axis=local_keyboard.axis
		game.local_fast=local_keyboard.fast
		game.local_wipe=in_bath and game.active() and not (paused or note) and focus_id==B.MIRROR and Input.is_physical_key_pressed(KEY_E)
	game.local_pitch=pitch
	if in_rail and game.service: annex.sync_gate(game.service)
	game.simulate(dt)
	if waiting and mode==2:
		var tag=game.internet.pending_chapter if game.internet else game.lan_route
		if tag in RoomRoute.ROOMS:
			_enter_invited_chapter(tag)
			return
	game.predict_local(dt)
	if not game.ready_to_play: return
	if game.online and _cleared_runout() and airwell_transfer.tick(game,dt):
		_transfer_crew()
		return
	if in_runout: level.update_breach_audio(self,dt)
	if waiting:
		waiting = false
		set_mouse()
		if game.host:
			var hint="仅同网   " if game.internet.limited_host else "房间号   "
			say(hint+game.internet.room+"      Ctrl + C 复制给队友",12.)
		else:
			say("已加入值班组。按 Tab 查看平面图。")
	look_for_target()

func _process(dt):
	if _airwell_deadline_ms>0:
		_poll_airwell_card()
		return
	if not hud: return
	if game.internet and game.ready_to_play: game.internet.record_frame()
	screen_time+=dt
	ttl-=dt
	hud.refresh_display()
	show_samples()
	if mode<0:
		if get_tree().has_meta("lost_message"):
			if get_tree().has_meta(&"failed_join_mode"):
				lan=get_tree().get_meta(&"failed_join_mode")
				get_tree().remove_meta(&"failed_join_mode")
			say(get_tree().get_meta("lost_message"),10.)
			get_tree().remove_meta("lost_message")
		if fitting.visible: fitting.update(self,dt)
		else: menu_camera()
		return
	if not game.ready_to_play: return
	score.update(self,dt)
	if shoulder_view.enabled and game.outcome!=R.PLAY:shoulder_view.restore(self)
	if in_runout and game.outcome==R.LOST:
		level.capture_scene(self,dt)
		return
	if in_runout and game.outcome==R.WON: level.show_final_record(self,dt)
	if in_school and game.outcome!=R.PLAY: level.siren.stop()
	var own=game.peers.get(game.me)
	if own and game.outcome==R.PLAY and fell!=own.down:
		fell=own.down
		if fell:
			note=false
			panel=-1
			reading=-1
			shot_yaw=game.local_yaw
			shot_pitch=pitch
			impact_time=own.get("fell_at",game.time_passed)
			kit.hide_kit()
			torch.visible=false
		else:
			lens.material.set_shader_parameter("fade",0.)
			cam.fov=72.
	if in_rail: annex.update_rail(game.service,game.time_passed)
	elif in_yard: annex.update_yard(game.yard)
	elif in_early: annex.update_exchange(game.shift,game.time_passed,cotton or level.lighting.reduced)
	if in_yard or in_early or in_school or in_runout:
		level.ambient.stream_paused=game.outcome!=R.PLAY or (paused and not game.online)
		if in_runout: level.audio_paused(paused and not game.online)
		if in_school:
			level.siren.stream_paused=paused and not game.online
			if game.outcome!=R.PLAY: level.siren.stop()
		if game.outcome==R.WON and in_early: level.update_early(self,dt)
	if in_rail:
		var b=game.service
		var quiet=game.outcome!=R.PLAY or (paused and not game.online)
		for sound in [level.ambient,level.whisper,level.alarm]: sound.stream_paused=quiet
		if game.outcome==R.WON:
			level.train.depart(self,dt)
			return
		var age=game.time_passed-b.caught_at if b.victim==game.peers[game.me].slot else -1.
		face_attack=level.clerk.caught(level,cam,age)
		if face_attack:
			shoulder_view.restore(self)
			kit.hide_kit()
			torch.visible=false
			note=false
			level.update_rail(self,dt)
			lens.material.set_shader_parameter("danger",.91)
			lens.material.set_shader_parameter("fade",smoothstep(.54,.94,age))
			return
		lens.material.set_shader_parameter("fade",1.-smoothstep(1.25,1.76,age) if age>=1.25 else 0.)
		if not fell and age>=1.25 and age<1.36:
			game.local_yaw=0.
			pitch=-.04
	if in_bath:
		var b=game.ritual
		level.pause_loops(game.outcome!=R.PLAY or (paused and not game.online))
		var age=game.time_passed-b.attack_at if b.victim==game.peers[game.me].slot else -1.
		face_attack=level.reflection.cleaner.scare(level,cam,age,level.lighting.reduced)
		if level.reflection.cloth: level.reflection.cloth.visible=false
		if face_attack:
			shoulder_view.restore(self)
			if paused and not game.online: return
			kit.hide_kit()
			note=false
			torch.visible=false
			level.update_bath(self,dt)
			lens.material.set_shader_parameter("danger",.82)
			lens.material.set_shader_parameter("fade",smoothstep(.55,.96,age))
			return
		lens.material.set_shader_parameter("fade",1.-smoothstep(1.13,1.66,age) if age>=1.13 else 0.)
		if not fell and age>1.13 and age<1.23:
			game.local_yaw=0.
			pitch=-.033
	if in_garage:
		var quiet=game.outcome!=R.PLAY or (paused and not game.online)
		level.effects.motor.stream_paused=quiet
		level.watcher.breath.stream_paused=quiet
		face_attack=level.watcher.catch_view(self,dt)
		if face_attack:
			shoulder_view.restore(self)
			beat.volume_db=-60
			return
	if game.outcome!=R.PLAY or (paused and not game.online):
		beat.volume_db = -60
		return
	var st = game.peers[game.me]
	if st.down:
		panel=-1
		reading=-1
	var predicted=not game.motion_view.is_empty() and not st.down
	if predicted:st=game.motion_view
	var dist = current.distance_to(st.p)
	var remote_view=game.internet if not game.host else null
	var reset_view:bool=remote_view!=null and view_epoch!=remote_view.wire.epoch
	if reset_view:
		view_epoch=remote_view.wire.epoch
		current=st.p
		foot_height=st.alt
	elif predicted:current=st.p
	elif remote_view:
		current=remote_view.follow_confirmed(current,st.p,dt,st,in_runout)
	elif dist>1. or game.host: current=st.p
	else: current=current.lerp(st.p,1.-exp(-dt*35.))
	var air=st.air and not st.down
	impact=PlayerView.landing_impact(impact,in_air,air,st.down,dt)
	if air!=in_air:
		in_air=air
		steps=0.
		if not st.down:
			if not in_runout: level.sound("step2" if air else "step3",null,-22 if air else -10).pitch_scale=.97 if air else .68
	foot_height=st.alt if game.host or predicted else lerpf(foot_height,st.alt,1.-exp(-dt*29.))
	if PlayerView.has_ground_stride(dist,st.down,air,game.local_axis.length()):
		var walked=PlayerView.ground_stride_distance(dist,st.fast,in_runout,dt)
		steps+=walked*(1.+.23*st.crouch)
		pace+=walked*PlayerView.GROUND_PACE_PER_METRE
		if steps>1.26:
			steps=0.
			if not in_runout: level.sound("step"+str(randi()%4),null,-11 if st.fast else -18.-14.*st.crouch).pitch_scale = .84
	var comfort=in_runout and level.lighting.reduced
	var eye=PlayerView.apply_playing_frame(cam,current,foot_height,pitch,game.local_yaw,st,air,impact,
		pace,screen_time,in_runout,comfort,dt)
	torch.visible = game.local_lit and not st.down
	kit.update(self,st,dt)
	shoulder_view.present(self,st,dt)
	if st.down: fall_view(st,eye)
	if arrival:
		extra.animate(dt,level)
		extra.head_tilt = .28
		if Vector2(current.x,current.z-14.48).length()<3.9:
			arrival = false
			extra.visible = false
			level.sound("print",L.LIFT,-8.)
			say("登记人数已满。请多出来的那位留下。",3.5)
	for id in avatars.keys():
		if not game.peers.has(id):
			avatars[id].queue_free()
			avatars.erase(id)
	for id in game.peers:
		if id==game.me: continue
		var state = game.peers[id]
		if not avatars.has(id):
			avatars[id] = make_figure(state.slot)
			avatars[id].position = state.p
		var model = avatars[id]
		if reset_view:
			model.position=state.p+Vector3.UP*state.alt
		elif not game.host and game.net_motion.streams.has(id):
			model.position=game.net_motion.sample(id,state.p+Vector3.UP*state.alt)
		elif remote_view:
			var flat=Vector3(model.position.x,0.,model.position.z)
			model.position=remote_view.follow_confirmed(flat,state.p,dt,state,in_runout)+Vector3.UP*lerpf(model.position.y,state.alt,minf(dt*18.,1.))
		else:
			model.position = model.position.lerp(state.p+Vector3.UP*state.alt,minf(dt*18,1.))
		model.rotation.y = lerp_angle(model.rotation.y,state.yaw+PI,minf(dt*16,1.))
		model.beam_light.visible = state.lit
		model.number.text = "P%d" % (state.slot+1)+("  /  倒地" if state.down else "")
		model.animate(dt,level,state.down,state.fast,state.pitch,state.crouch,state.air)
	if in_yard or in_early or in_school or in_runout:
		var risk=level.update_runout(self,dt) if in_runout else level.update_school(self,dt) if in_school else level.update_courtyard(self,dt) if in_yard else level.update_early(self,dt)
		score.risk=risk
		beat.volume_db=-60. if cotton or in_runout else -60.+float(risk)*36.
		lens.material.set_shader_parameter("danger",risk)
		return
	if in_rail:
		var danger=level.update_rail(self,dt)
		score.risk=danger
		lens.material.set_shader_parameter("danger",danger)
		return
	if in_bath:
		var dread=level.update_bath(self,dt)
		beat.volume_db=-60. if cotton else -56.+dread*44.
		lens.material.set_shader_parameter("danger",dread*.54)
		if game.ritual.wiping==st.slot: kit.use_time=.23+.11*sin(game.time_passed*11.)
		level.reflection.rub(self,dt)
		return
	if in_garage:
		var risk=level.update_scene(game,dt,current)
		score.risk=risk
		beat.volume_db=-60. if cotton else -52.+risk*38.
		lens.material.set_shader_parameter("danger",1. if st.down else risk*.55)
		return
	level.lighting.update(level,game,dt)
	keeper.visible = game.noise_count>0
	var danger = 0.
	if keeper.visible:
		if keeper.position.distance_to(game.keeper_pos)>1.5: keeper.position=game.keeper_pos
		keeper.position = keeper.position.lerp(game.keeper_pos,minf(dt*23,1.))
		keeper.rotation.y = lerp_angle(keeper.rotation.y,game.keeper_heading,minf(dt*18,1.))
		keeper.animate(dt,level,level.lighting.alarm)
		danger = clampf(1.-keeper.position.distance_to(current)/10.,0.,1.)
	beat.volume_db = -34.+danger*23. if danger>.1 and not cotton else -60.
	lens.material.set_shader_parameter("danger",1. if st.down else danger*.43)
# First person fall. The camera tracks the threat, buckles, lands on its
# side, then opens back up at the downed player's actual elevation.
func fall_view(st,eye):
	var elapsed=maxf(0.,game.time_passed-impact_time)
	var soft=cotton or level.lighting.reduced
	var delay=1.17 if in_rail else 1.04 if in_bath else .67 if in_garage and st.get("marked",false) else .16
	var t=maxf(0.,elapsed-delay)
	var hit=smoothstep(0.,.22,t)
	var sink=smoothstep(.06,.55,t)
	var bounce=sin(clampf((t-.55)*PI/.21,0.,PI))
	var look=smoothstep(.0,.26,elapsed)*(1.-smoothstep(.64,.99,t))
	var target=Vector3.ZERO
	var seen=false
	if in_school:
		target=game.school.spots[st.slot]+Vector3.UP*1.51
		seen=true
	elif not (in_rail or in_yard or in_early or in_garage or in_bath):
		target=game.keeper_pos+Vector3.UP*1.85
		seen=true
	elif in_garage and not st.get("marked",false):
		target=game.traffic.position+Vector3.UP*1.06
		seen=true
	var yaw=shot_yaw
	var tilt=shot_pitch
	if seen and not soft:
		var v=target-(current+Vector3.UP*eye)
		if v.length()>.01:
			yaw=lerp_angle(yaw,atan2(-v.x,-v.z),look)
			tilt=lerpf(tilt,asin(clampf(v.normalized().y,-1.,1.)),look)
	cam.position.y=lerpf(eye,foot_height+.49,sink)+bounce*.073
	var settle=smoothstep(.58,1.04,t)
	cam.rotation=Vector3(lerpf(tilt-.27*sink,pitch,settle),lerp_angle(yaw,game.local_yaw,settle),
		(-.5*sink+.073*hit+.081*bounce)*(.33 if soft else 1.))
	cam.fov=72.+(2. if soft else 13.)*hit*(1.-settle)
	var blink=smoothstep(.29,.54,t)*(1.-smoothstep(.63,1.04,t))
	lens.material.set_shader_parameter("fade",blink*(.35 if soft else .91))
