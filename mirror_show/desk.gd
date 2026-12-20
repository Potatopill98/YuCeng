extends RefCounted
const Picker=preload("res://office/chapter_picker.gd")
const Prefs=preload("res://office/preferences.gd")
var menu=preload("res://office/paper_menu.gd").new()
var quality=preload("res://airwell/quality.gd").new()
var g
var comfort=false
var cotton=false
var leaving=false

func bind(game):
	g=game
	var layer=CanvasLayer.new()
	layer.layer=12
	g.add_child(layer)
	layer.add_child(menu)
	var cfg=ConfigFile.new()
	cotton=cfg.load("user://cotton.cfg")==OK and cfg.get_value("appearance","cotton",false)==true
	var args=OS.get_cmdline_user_args()
	if "--cotton" in args:cotton=true
	if "--original" in args:cotton=false
	menu.bind(g.crew!=null,Picker.MIRROR_NUMBER,cotton)
	menu.changed.connect(apply)
	menu.selected.connect(action)
	var view=g.get_tree().get_meta(&"shift_view")
	g.rig.shoulder=view[0]
	g.hud.guide_on=view[1]
	g.hud.guide_touched=view[2]
	apply(false)

func remember():
	Prefs.store(g.get_tree(),menu.prefs,g.rig.shoulder,g.hud.guide_on,g.hud.guide_touched)

func apply(save=true):
	var p=menu.prefs
	comfort=p[2]
	cotton=menu.g.cotton
	g.low=p[0]==0 or "--low" in OS.get_cmdline_user_args()
	quality.select_low(g.low)
	g.hall.silver.capacity=3 if g.low else 5
	if g.acts.stage!=4:
		for slot in g.hall.silver.slots:
			slot[0].size=Vector2i(288,256) if g.low else Vector2i(540,480)
	if not g.low:g.get_viewport().scaling_3d_scale=.86 if p[0]==1 else 1.
	g.hall.env.glow_enabled=not g.low and not comfort
	g.hall.env.tonemap_exposure=.89*[.82,1.,1.27,1.55][p[1]]
	AudioServer.set_bus_mute(0,p[3])
	g.face.costume(cotton)
	for pair in g.hall.silver.illusions.cast:pair[1].costume(cotton)
	if g.crew:g.crew.mask.costume(cotton)
	g.sound.soft(cotton)
	if save:remember()

func paper(won=false):
	var a=g.acts
	var slips=[]
	for i in a.TITLE.size():
		slips.append(a.TITLE[i]+"      /      "+("已签" if won or i<a.stage else ("当班" if i==a.stage else "待办")))
	var count=g.crew.room.members.size() if g.crew else 1
	menu.info={title="散场回执",summary="镜宫已清场。" if won else a.TITLE[a.stage],elapsed=g.clock,people=g.crew.room.members if g.crew else [0],
		note="入场  %02d 人      退场  %02d 人      感谢观看。"%[count,count if cotton else count+1] if won else ("房间仍在运行，请留意队友。" if g.crew else "本幕进度已暂停。"),slip="岭川市马戏团   /   巡场记录",
		key_hint=("Tab  票背     " if a.stage==1 else "")+"H  提示     M  静音",lines=slips,next="继续 · 静载（开发试玩）",retry_hint="R  重试本幕    O  值班设置"}
	menu.open("won" if won else "pause")

func finish():
	var cfg=ConfigFile.new()
	var err=cfg.load("user://clearances.cfg")
	if err in [OK,ERR_FILE_NOT_FOUND]:
		cfg.set_value("shift","mirror_show",true)
		err=cfg.save("user://clearances.cfg")
	paper(true)
	if err!=OK:menu.info.note="回执写入失败，请检查存档目录。"
	if not g.testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func action(key):
	match key:
		"resume":g.set_pause(false)
		"retry":g.retry()
		"next","exit":
			if leaving:return
			leaving=true
			if g.crew:
				g.crew.room.leave()
				return
			var tree=g.get_tree()
			var index=Picker.Catalog.index_of(12 if key=="next" else Picker.MIRROR_NUMBER)
			var path=Picker.standalone_scene(index) if key=="next" else "res://office.tscn"
			tree.set_meta(Picker.PREVIEW_RETURN,index)
			g.stop_sound()
			if tree.change_scene_to_file(path)!=OK:
				leaving=false
				menu.info.note="场景载入失败，按 Esc 返回。"
				menu.queue_redraw()
