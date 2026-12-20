extends RefCounted
const Paper:=preload("res://office/paper_menu.gd")
const Prefs:=preload("res://office/preferences.gd")
const Atlas:=preload("res://airwell/atlas.gd")
const Picker:=preload("res://office/chapter_picker.gd")
const Swimmer:=preload("res://airwell/water_entity.gd")
var menu:=Paper.new()
var room
var online:=false
var exposure:=1.
var recorded:=false

func bind(scene,crew:bool):
	room=scene
	online=crew
	var layer:=CanvasLayer.new()
	layer.layer=12
	room.add_child(layer)
	layer.add_child(menu)
	menu.bind(online,Picker.AIRWELL_NUMBER,Swimmer.uses_cotton())
	var view:Array=room.get_tree().get_meta(&"shift_view")
	room.uniforms.shoulder=view[0]
	room.guidance=view[1]
	room.guidance_touched=view[2]
	menu.selected.connect(_action)
	menu.changed.connect(apply)
	exposure=room.get_world_3d().environment.tonemap_exposure
	if OS.get_cmdline_user_args().has("--airwell-low"):menu.prefs[0]=0
	apply(false)

func remember():
	Prefs.store(room.get_tree(),menu.prefs,room.uniforms.shoulder,room.guidance,room.guidance_touched)

func apply(write:=true):
	if write:remember()
	var p:=menu.prefs
	var works=room.floodworks.works
	var comfort:bool=p[2]
	room._view_comfort=comfort
	room.quality.select_low(p[0]==0)
	if p[0]!=0:
		var vp:Viewport=room.get_viewport()
		vp.msaa_2d=Viewport.MSAA_DISABLED
		vp.scaling_3d_scale=.86 if p[0]==1 else 1.
		if p[0]==2:vp.msaa_2d=ProjectSettings.get_setting_with_override("rendering/anti_aliasing/quality/msaa_2d")
	var env:Environment=room.get_world_3d().environment
	env.tonemap_exposure=exposure*[.82,1.,1.27,1.55][p[1]]
	AudioServer.set_bus_mute(0,p[3])
	if works.lure.cotton!=menu.g.cotton:
		works.lure.queue_free()
		works.lure=Swimmer.new()
		works.add_child(works.lure)
		var contact=room.floodworks.capture_contact
		if is_instance_valid(contact.arm):contact.arm.queue_free()
		room.floodworks.capture_contact=preload("res://airwell/water_capture_contact.gd").new()
	works.sump.quiet=comfort
	works.lure.mix.soft=comfort
	works.lure.quiet=comfort
	if not online and not room.locked:works.pause_audio(true)

func status():
	var won:bool=room.phase==2 if online else room.finished
	if won and not recorded:
		recorded=true
		var cfg:=ConfigFile.new()
		cfg.load("user://clearances.cfg")
		cfg.set_value("shift","airwell",true)
		if cfg.save("user://clearances.cfg")!=OK:push_warning("回执写入失败")
		menu.open("won")
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if menu.page=="":return
	var people:Array=[]
	var wet=room.floodworks.model
	if online:
		wet=room.states[room.local_seat].water if room.hosts else room.shared_wet
		for s in room.roster:
			if room.hosts:
				if not room.masks[s]:continue
				people.append({slot=s,mine=s==room.local_seat,p=room.actors[s].position,yaw=room.moves[s].yaw,down=room.states[s].is_down})
			else:
				var st=room.received[s]
				if st!=null and int(st.flags)&1:people.append({slot=s,mine=s==room.local_seat,p=st.p,yaw=st.yaw_q*.0001,down=st.mode==3})
	else:
		people.append({slot=0,mine=true,p=room.player.position,yaw=room.yaw,down=wet.mode==3})
	var count:=int(room.flow.valve_state[0])+int(room.flow.valve_state[1])+int(wet.gate)
	var lines:Array=["01   进风换向","02   停机并通过清退口","03   三塔尽头泄压"]
	for i in 3:lines[i]+="     /  "+("已签" if count>i else "待办")
	lines.append("见证人一栏，墨还没干。" if won else "旧班批注    别回应水下的敲击。")
	var goal:String=["进风换向","关闭风机","沿三塔走向泄压轮","离开清退门"][count] if room.guidance else "风机回执   %d / 3"%count
	menu.info={title="清退回执",allow_next=online and room.hosts and won,atlas=Atlas,people=people,wet=wet,marks=room.VENTS+[wet.FINAL_SWITCH],
		count=count,elapsed=room.active_time,pos=room.player.position,guided=room.guidance,online=online,
		summary="三处已签，回水管廊已清退。" if won else goal,note="清退后，水下又敲了一声。" if won else "房间仍在运行，请留意队友。" if online else "已暂停。交接单随本班保留。",
		slip="换气层   /   夜班设备交接单",lines=lines,next="继续 · 镜中加演"}
	menu.queue_redraw()

func modal(kind:String):
	if online:
		room.front_modal=kind!=""
		room.own_held=false
		room.controls.wipe()
		room.pad_sprint=false
		room.pad_crouch=false
		room.floodworks.pause_jump=false
		room.local_actions.clear()
		if room.front_modal:room.floodworks.pursuit_audio.suspend()
		if DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if room.front_modal else Input.MOUSE_MODE_CAPTURED
	else:room.set_running(kind=="")
	menu.open(kind)
	status()

func _action(action:String):
	match action:
		"resume":modal("")
		"retry":room.get_tree().reload_current_scene()
		"next":
			if online:
				if room.hosts:room.get_parent().continue_mirror()
				return
			var target:=Picker.Catalog.index_of(Picker.MIRROR_NUMBER)
			var tree:SceneTree=room.get_tree()
			if target<0:return
			tree.set_meta(Picker.PREVIEW_RETURN,target)
			if tree.change_scene_to_file(Picker.standalone_scene(target))!=OK:
				tree.set_meta(Picker.PREVIEW_RETURN,Picker.AIRWELL_INDEX)
				push_warning("镜中加演场景未加载")
		"exit":
			if online:room.get_parent()._leave()
			else:room.get_tree().change_scene_to_file("res://office.tscn")

func input(e:InputEvent)->bool:
	if e is InputEventJoypadButton and e.pressed:
		if menu.page=="pause":
			match e.button_index:
				JOY_BUTTON_BACK:_action("exit");return true
				JOY_BUTTON_Y:menu.prefs[0]=2 if room.quality.low else 0;menu.refresh();apply();return true
				JOY_BUTTON_LEFT_SHOULDER:room.flip_language();return true
		if menu.page=="" and e.button_index==JOY_BUTTON_START:
			modal("pause")
			return true
	if menu.consume(e):return true
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_TAB:modal("map");return true
			KEY_ESCAPE:modal("pause");return true
			KEY_G:
				Prefs.adjust(menu.prefs,2,1)
				menu.refresh()
				apply()
				return true
			KEY_MINUS,KEY_EQUAL,KEY_KP_ADD,KEY_KP_SUBTRACT:
				Prefs.adjust(menu.prefs,4,1 if e.physical_keycode in [KEY_EQUAL,KEY_KP_ADD] else -1)
				menu.refresh()
				apply()
				return true
			KEY_F2:
				menu.prefs[0]=2 if room.quality.low else 0
				menu.refresh()
				apply()
				return true
			KEY_F3:room.flip_language();return true
			KEY_H:
				room.guidance_touched=true
				room.guidance=not room.guidance
				remember()
				return true
			KEY_B,KEY_V:
				room.uniforms.shoulder=not room.uniforms.shoulder
				remember()
				return true
	return false
