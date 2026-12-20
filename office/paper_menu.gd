extends "res://office/ui.gd"
## A standalone chapter binds its own state to the original office stationery.
const Prefs:=preload("res://office/preferences.gd")
var page:=""
var row:=0
var prefs:Array
var online:=false
var english:=false
var sheet_number:=0
const RoomRoute=preload("res://office/room_route.gd")
var room_owner:Node
var hosting:=false
var badge_until:=0
var copied_until:=0

func attach_room(room:Node,as_host:bool):
	room_owner=room
	hosting=as_host
	if hosting and room.internet and not room.internet.room.is_empty():
		badge_until=Time.get_ticks_msec()+18000
		visible=true
		queue_redraw()

func confirm_copy():
	copied_until=Time.get_ticks_msec()+2300
	queue_redraw()

func _process(_dt):
	if not is_instance_valid(room_owner):return
	if page=="pause":queue_redraw()
	elif page=="" and visible and (Time.get_ticks_msec()>=badge_until or not room_owner.internet or room_owner.internet.room==""):
		visible=false

var info:Dictionary
signal selected(action:String)
signal changed

func bind(multiplayer_room:bool, number:int, cotton:bool):
	online=multiplayer_room
	sheet_number=number
	Prefs.restore(get_tree())
	prefs=get_tree().get_meta(&"office_prefs").duplicate()
	g={level={font=_hud_heavy(),lighting={}},game={online=online},mode=0,option=0,cotton=cotton,joining=false,waiting=false}
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible=false
	refresh()

func refresh():
	g.quality=prefs[0]
	g.brightness_idx=prefs[1]
	g.level.lighting.reduced=prefs[2]
	g.muted=prefs[3]
	g.sensitivity=prefs[4]
	queue_redraw()

func open(kind:String):
	page=kind
	row=0
	g.option=0
	visible=kind!=""
	queue_redraw()

func adjust(delta:int):
	if g.option==6:
		open("pause")
		return
	if g.option==5:
		if not Prefs.save_cotton(not g.cotton): return
		g.cotton=not g.cotton
	else: Prefs.adjust(prefs,g.option,delta)
	refresh()
	changed.emit()

func choose():
	if page=="won": selected.emit("exit" if row==2 or (online and not info.get("allow_next",false)) else "next")
	elif row==1: open("settings")
	else: selected.emit("resume" if row==0 else "exit")

func consume(e:InputEvent)->bool:
	if page!="" and e is InputEventJoypadButton and e.pressed:
		var k:=InputEventKey.new()
		k.pressed=true
		k.keycode={JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_A:KEY_ENTER,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(e.button_index,KEY_NONE)
		return consume(k)
	if e is InputEventKey and e.pressed and not e.echo:
		var k:Key=e.physical_keycode if e.physical_keycode else e.keycode
		if k==KEY_F11: Prefs.fullscreen(get_window());return true
		if k==KEY_M:
			prefs[3]=not prefs[3]
			refresh()
			changed.emit()
			return true
		if page=="":return false
		if page=="map":
			if k in [KEY_ESCAPE,KEY_TAB]:selected.emit("resume")
			return true
		if page=="settings":
			match k:
				KEY_ESCAPE:open("pause")
				KEY_UP,KEY_W:g.option=posmod(g.option-1,7)
				KEY_DOWN,KEY_S:g.option=posmod(g.option+1,7)
				KEY_LEFT,KEY_A:adjust(-1)
				KEY_RIGHT,KEY_D,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:adjust(1)
			queue_redraw()
			return true
		match k:
			KEY_ESCAPE:selected.emit("exit" if page=="won" else "resume")
			KEY_Q:selected.emit("exit")
			KEY_R:
				if not online and page!="won":selected.emit("retry")
			KEY_O:
				if page!="won":open("settings")
			KEY_UP,KEY_W:row=posmod(row-1,3) if page=="pause" else 2-row
			KEY_DOWN,KEY_S:row=posmod(row+1,3) if page=="pause" else 2-row
			KEY_ENTER,KEY_KP_ENTER:choose()
			KEY_F2,KEY_F3:return false
		queue_redraw()
		return true
	if page in ["pause","won","settings"] and (e is InputEventMouseMotion or e is InputEventMouseButton):
		var click:bool=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
		var pt:Vector2=to_sheet(e.position)
		if page=="settings":
			var opt:=int(option_at(pt))
			if opt>=0:
				g.option=opt
				if click:adjust(-1 if paper_point(pt).x<374 else 1)
		else:
			var idx:=int(overlay_at(pt))
			if idx>=0 and (page=="pause" or idx!=1):
				row=idx
				if click:choose()
		queue_redraw()
	# The public room badge is visible during play without opening a menu.
	return not page.is_empty()

func _draw():
	if page.is_empty():
		if hosting and is_instance_valid(room_owner) and room_owner.internet and room_owner.internet.room!="":
			_update_canvas_geometry()
			sheet()
			invite_badge(room_owner.internet.room)
		return
	if info.is_empty():return
	_update_canvas_geometry()
	sheet()
	if page=="map":
		info.atlas.draw(self,info)
		return
	bar(0,0,1600,900,Color("100e095c"))
	if page=="settings":
		settings()
		return
	var win:=page=="won"
	paper_base()
	letters(53,177,info.title if win else ("房间菜单" if online else "值班暂停"),54,INK,song)
	seal(Vector2(408,156),60,"签退" if win else "夜班",-.23,sheet_number)
	letters(54,258,info.summary,23,INK,song,0,false,423.)
	if not win and is_instance_valid(room_owner):
		var label=RoomRoute.invite_text(room_owner.internet,hosting)
		if Time.get_ticks_msec()<copied_until:label="已复制    "+room_owner.internet.room
		letters(54,303,label,21,SEAL,g.level.font,0,false,425.)
	else:letters(54,303,info.note,21,SEAL,pen,0,false,425.)
	var seconds:=int(info.elapsed)
	letters(54,360,"用时  %02d:%02d       值班人数  %d"%[seconds/60,seconds%60,info.people.size()],21,DIM,book)
	if not win:
		selection(398,"继续值班","Esc",row==0)
		selection(465,"值班设置","O",row==1)
	elif not online or info.get("allow_next",false):selection(398,info.next,"Enter",row==0)
	selection(532,"回主菜单","Q" if not win else "Esc",row==2 or (win and online and not info.get("allow_next",false)))
	letters(54,648,"联机菜单不会暂停房间" if online else ("本班回执已登记" if win else info.get("retry_hint","R  重新开始本关    F3  语言")),20,SEAL,book)
	letters(54,688,info.get("key_hint","Tab  地图     H  提示     M  静音"),19,DIM,book)
	sheet(Vector2(820,248),.027)
	bar(8,7,560,369,Color("100d0990"))
	bar(0,0,560,369,Color("d6d6be"))
	draw_texture_rect(paper_grain,Rect2(0,0,560,369),false,Color(.8,.76,.6,.16))
	letters(39,53,info.slip,25,INK,song)
	stroke(39,71,520,71,RULE,2)
	var spacing:=52 if info.lines.size()==5 else 62
	for i in info.lines.size():
		letters(39,119+i*spacing,info.lines[i],24,SEAL if i==3 else INK,pen,0,false,479.)
		stroke(39,134+i*spacing,520,134+i*spacing,RULE)
	sheet()
