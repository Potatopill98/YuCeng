extends RefCounted
## Shared client preferences, independent of any active Round or room.
const PATH := "user://shift.cfg"
const DEFAULT := [2,1,false,false,.0021]

static func restore(tree:SceneTree) -> void:
	if tree.has_meta(&"shift_view"): return
	var cfg:=ConfigFile.new()
	cfg.load(PATH)
	var saved=cfg.get_value("player","office",DEFAULT)
	if not saved is Array or saved.size()!=5: saved=DEFAULT
	for i in 5:
		if typeof(saved[i])!=typeof(DEFAULT[i]): saved=DEFAULT; break
	if not tree.has_meta(&"office_prefs"):
		tree.set_meta(&"office_prefs",[clampi(saved[0],0,2),clampi(saved[1],0,3),saved[2],saved[3],clampf(saved[4],.0005,.005)])
	tree.set_meta(&"shift_view",[cfg.get_value("player","shoulder",false)==true,
		cfg.get_value("player","hints",false)==true,cfg.get_value("player","explicit",false)==true])

static func store(tree:SceneTree, prefs:Array, shoulder:bool, hints:bool, touched:bool) -> void:
	tree.set_meta(&"office_prefs",prefs.duplicate())
	tree.set_meta(&"shift_view",[shoulder,hints,touched])
	AudioServer.set_bus_mute(0,prefs[3])
	var cfg:=ConfigFile.new()
	cfg.set_value("player","office",prefs)
	cfg.set_value("player","shoulder",shoulder)
	cfg.set_value("player","hints",hints)
	cfg.set_value("player","explicit",touched)
	if cfg.save(PATH)!=OK: push_warning("无法保存值班设置")

static func adjust(p:Array,i:int,dir:int) -> void:
	match i:
		0:p[1]=posmod(p[1]+dir,4)
		1:p[2]=not p[2]
		2:p[0]=posmod(p[0]+dir,3)
		3:p[3]=not p[3]
		4:p[4]=clampf(p[4]+.0002*dir,.0005,.005)

static func fullscreen(win:Window) -> void:
	win.mode=Window.MODE_FULLSCREEN if win.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED

static func save_cotton(on:bool) -> bool:
	var pref:=ConfigFile.new()
	pref.set_value("appearance","cotton",on)
	return pref.save("user://cotton.cfg")==OK
