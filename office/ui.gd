extends "res://office/live_hud.gd"

const L = preload("res://office/level.gd")
const R = preload("res://office/round.gd")
const GaragePursuit = preload("res://garage/pursuit.gd")
const Lore = preload("res://lore/slips.gd")
const Picker = preload("res://office/chapter_picker.gd")
const DIM = Color("464334")
const SEAL = Color("892516")
const RULE = Color("6e695388")
const MENU = ["单人值班","创建房间","加入房间","值班设置","退出游戏"]
const HINT = ["独自进入","公网 · 最多 4 人","输入房间号","画面、声音与操作",""]
const FORM_WIDTH = 438.
const OPTION_HELP = [
	"太暗时，先试试「明亮」。",
	"柔和：减缓灯光变化，避免骤暗。",
	"卡顿时选「流畅」。按 G 可切换画质。",
	"游戏中按 M 切换静音。",
	"数值越大，转身越快。按 - 或 = 调整。",
	"仅改变本机的外观和声光，不改玩法。",
	"设置即时生效，按 Esc 返回。",
]
const ORIGIN = Vector2(93,81)
const TILT = -.027
var g
var book = SystemFont.new()
var song = SystemFont.new()
var pen = SystemFont.new()
static var paper_grain: ImageTexture

var last_display: Array=[]
var draw_passes:=0
var airwell_loading:=false
var airwell_painted:=false
var force_redraw:=false
var last_task_text: String=""
var last_task_rows:=PackedStringArray()

func refresh_display():
	if g==null: return
	if force_redraw:
		queue_redraw()
		return
	var next:=display_state()
	next.append(g.cotton)
	if g.game.internet and not g.game.host: next.append(g.game.internet.notice)
	if next!=last_display:
		last_display=next
		queue_redraw()

func display_state() -> Array:
	var r=g.game
	var showing_message: String=gameplay_message(r) if g.ttl>0 else ""
	if g.fitting.visible:
		return ["fit",g.fitting.motion,g.fitting.lit,exit_preview(g.pointer)]
	if g.settings_open:
		return ["settings",g.brightness_idx,g.level.lighting.reduced,g.quality,g.muted,int(round(g.sensitivity*10000)),g.option]
	if g.mode<0:
		if g.chapter_picker.opened:
			return ["chapter_picker",g.chapter_picker.focus,g.chapter_picker.hit(paper_point(g.pointer))]
		return ["title",g.lan,g.joining,g.menu,g.chapter,chapter_at(g.pointer),network_at(g.pointer),
			cotton_at(g.pointer),enter_preview(g.pointer),join_at(g.pointer) if g.joining else -1,
			g.address if g.joining else "",g.joining and cursor_visible(),showing_message]
	if g.waiting or not r.ready_to_play:
		if r.internet: return ["wait_public",r.host,r.internet.status,int(g.screen_time*2)%3]
		return ["wait_lan",g.address,r.connect_wait<7.5]
	if r.in_runout and r.outcome==R.LOST: return ["capture",int(g.screen_time*30.)]
	if g.face_attack and not g.paused: return ["closeup"]
	if r.early and r.outcome==R.WON and g.level.end_time<3.8: return ["final_departure"]
	if r.rail and r.outcome==R.WON and g.level.train.end_time<2.64: return ["train_departure"]
	if r.in_runout and r.outcome==R.WON and g.level.receipt_shot_active(): return ["runout_receipt"]
	if g.paused or r.outcome!=R.PLAY:
		if r.outcome!=R.PLAY:
			return ["end",r.late_floor(),r.rail,r.bath,r.outcome,r.garage,r.host,int(r.time_passed),r.peers.size(),r.garage and r.traffic.checkpoint,Lore.proof(r),overlay_at(g.pointer),r.online,r.phone_handoff_notice()]
		var route: Array=[]
		if r.internet:
			route=[r.internet.room,r.internet.limited_host,copy_at(g.pointer),g.copied_until>g.screen_time,r.internet.path,
				0 if r.host else roundi(r.internet.rtt_ms),r.internet.diagnostics()]
		return ["pause",r.online,r.host,r.peers.size(),g.ip,g.address,g.task_text(),route,Lore.proof(r),overlay_at(g.pointer)]
	if g.reading>=0: return ["record",g.reading]
	# The map has moving teammate/vehicle markers, so keep a bounded refresh
	# clock while it is open. Ordinary input remains at the original rate.
	if g.note: return ["map",r.garage,int(g.screen_time*30.)]
	if r.garage and not r.traffic.checkpoint and r.time_passed<3.6:
		return ["lift",roundi(128.*(1.-smoothstep(0.,.68,r.time_passed)))]
	if r.late_floor()>0: return ["late",int(g.screen_time*24.),g.focus_id,g.message,g.task_text()]
	if r.rail or r.bath or (r.garage and r.awake_at>=0):
		return ["dynamic",Engine.get_process_frames()]
	var a=r.peers[r.me]
	var badge: Array=[]
	if r.online:
		for player in r.peers.values():
			badge.append(int(player.slot)*2+int(player.down))
	var code: String=g.prompt() if g.focus_id>=0 and not a.down and g.panel<0 else ""
	var hint:=0
	if not a.down and g.panel<0 and (g.guidance or (not g.guidance_touched and r.time_passed<9. and r.noise_count==0)):
		hint=128 if g.guidance else roundi(128.*clampf(9.-r.time_passed,0.,1.))
	var alert:=0 if r.garage else roundi(g.level.lighting.alarm*128.)
	var warn: bool=r.garage and not a.down and r.traffic.warning(a.p)
	var invite: String=r.internet.room if r.internet and r.host and r.noise_count==0 else ""
	return ["live",a.crouch>.35,r.bath,r.garage,warn,alert,g.task_text(),r.chosen.size(),a.down,r.rescue_ready(r.me),g.panel,code,hint,
		-1 if a.stamina>=.98 else roundi(a.stamina*160.),r.online,r.me,badge,invite,showing_message]


func _ready():
	super._ready()
	book.font_names=["FangSong","SimSun","Microsoft YaHei"]
	song.font_names=["SimSun","STSong","Microsoft YaHei"]
	song.font_weight=800
	pen.font_names=["KaiTi","STKaiti","Microsoft YaHei"]
	if not paper_grain: paper_grain=load("res://assets/office_paper_grain.res")

func to_sheet(pt):
	return (pt-size*.5)/minf(size.x/1600.,size.y/900.)+Vector2(800,450)

func paper_point(pt):
	return (pt-ORIGIN).rotated(-TILT)

func row_at(pt,start,count,dy):
	var p = paper_point(pt)
	if not Rect2(37,start,456,count*dy).has_point(p): return -1
	return floori((p.y-start)/dy)

func menu_at(pt): return row_at(pt,296,5,66)
func chapter_at(pt): return Rect2(48,255,444,40).has_point(paper_point(pt))
func option_at(pt): return row_at(pt,225,7,58)
func cotton_at(pt): return Rect2(1060,808,248,54).has_point(pt)
func network_at(pt): return Rect2(42,630,452,44).has_point(paper_point(pt))
func copy_at(pt): return Rect2(46,308,441,62).has_point(paper_point(pt))
func join_at(pt): return row_at(pt,416,2,70)
func overlay_at(pt): return row_at(pt,398,3,67)

# Fit against the actual Windows font/fallback. The cotton wording may be
# wider than the original; never measure the old copy or clip a key prompt.
func display_copy(s:String) -> String:
	if not g.cotton: return s
	return s.replace("玻璃上的那张脸，贴到了你脸上。","贴窗猫扑过来，给了你一个拥抱。").replace("值夜人","值夜兔").replace("贴窗人","贴窗猫").replace("红灯亮时","暖灯亮时").replace("镜子里，有人","镜子里，泡泡獭").replace("它缩回暗处了。","贴窗猫跑回去休息了。").replace("全员缺勤","稍事休息")

func _hud_font() -> Font:
	return g.level.font

# Chinese instructions often include a room number, a key and two actions.
# Keep full-size text on two lines. Shape only on a changed paused task, not
# when the RTT, mouse hover or copy badge refreshes the room menu.
func task_rows(text:String) -> PackedStringArray:
	var shown:=display_copy(text).replace("    /    ","：")
	if shown==last_task_text and not last_task_rows.is_empty(): return last_task_rows
	last_task_text=shown
	last_task_rows=PackedStringArray([shown])
	var wide:=song.get_string_size(shown,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
	if wide>FORM_WIDTH:
		var para:=TextParagraph.new()
		para.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		para.add_string(shown,song,22,"zh_CN")
		para.width=minf(FORM_WIDTH,ceilf(wide*.56))
		if para.get_line_count()>2: para.width=FORM_WIDTH
		if para.get_line_count()>1:
			var cut:=para.get_line_range(0).y
			# Prefer a sentence or clause break, when both halves still fit.
			var best:=shown.length()
			for i in range(1,shown.length()):
				if not shown[i-1] in "。，；：": continue
				var distance:=absi(2*i-shown.length())
				if distance>=best: continue
				if fitted_size(song,shown.left(i).strip_edges(),22,FORM_WIDTH)<22: continue
				if fitted_size(song,shown.substr(i).strip_edges(),22,FORM_WIDTH)<22: continue
				cut=i
				best=distance
			last_task_rows=PackedStringArray([shown.left(cut).strip_edges(),shown.substr(cut).strip_edges()])
	return last_task_rows

func seal(center,r,word,angle,chapter_override:=-1):
	var ink = Color("9c2419cb")
	draw_arc(center,r,0.,TAU,86,ink,3.4,true)
	draw_arc(center,r-5.,0.,TAU,86,ink,1.4,true)
	var phrase = "岭川市总务处"
	for i in phrase.length():
		var a = angle+(i-2.5)*.49
		var p = center+Vector2(0,-r*.65).rotated(a)
		sheet(ORIGIN+p.rotated(TILT),TILT+a)
		letters(0,5,phrase[i],18,ink,song,.5)
	sheet(ORIGIN+center.rotated(TILT),TILT+angle)
	letters(0,10,word,26,ink,song,.5)
	# A guest's menu selection is not necessarily the host's current floor.
	var number:int=chapter_override if chapter_override>=0 else (Picker.Catalog.number_at(g.chapter) if g.mode<0 or g.waiting else Lore.chapter(g.game)+1)
	var unknown:bool=g.joining or (g.waiting and not g.game.host)
	letters(0,32,"— · · —" if unknown else "— %02d —"%number,16,ink,mono,.5)
	sheet(ORIGIN,TILT)

func paper_base():
	sheet(ORIGIN+Vector2(-8,6),.014)
	bar(7,3,531,749,Color("00000090"))
	bar(-5,0,533,748,Color("84663d"))
	bar(-1,3,525,741,Color("b49b6b"))
	sheet(ORIGIN,TILT)
	bar(6,11,530,739,Color("140d0495"))
	bar(0,0,530,742,Color("ebdeba"))
	draw_texture_rect(paper_grain,Rect2(0,0,530,742),false,Color(.8,.74,.58,.124))
	for i in range(14):
		var y=24+53*i
		draw_circle(Vector2(14,y),5.3,Color("f6ebd2"))
		draw_circle(Vector2(14,y-1),4.8,Color("574936"))
		draw_arc(Vector2(14,y-1),4.5,PI,TAU,16,INK,1.6,true)
	stroke(29,3,29,738,Color("887b5562"))
	# Folds and two oxidised staples on the perforated edge.
	for y in [252,501]:
		stroke(0,y,529,y+3,Color("6c5c4028"))
		stroke(0,y+2,529,y+5,Color("ffffee4a"),2)
	for y in [73,656]:
		bar(9,y+2,10,30,Color("1a120956"))
		bar(10,y,6,31,Color("635844"))
		bar(11,y,2,30,Color("c7be9e"))
	letters(50,53,"岭 川 市 总 务 处",21,SEAL,song)
	letters(493,53,"值字 第 047 号",20,SEAL,book,1.)
	bar(49,66,444,2.3,SEAL)
	bar(49,71,444,1,SEAL)

func ticket_top():
	paper_base()
	letters(51,196,"余 层",113,INK,song)
	letters(56,231,"THE EXTRA FLOOR",22,DIM,mono)
	seal(Vector2(410,162),65,"夜班",-.24)
	bar(49,254,444,1.5,INK)
	if g.joining or (g.waiting and not g.game.host):
		letters(54,283,("输入房主地址，自动跟随房主关卡" if g.lan else "输入房间号，自动跟随房主关卡"),21,INK,song)
	elif g.waiting:
		letters(54,283,Picker.menu_title(g.chapter),22,INK,song)
	else:
		var hover:bool=chapter_at(g.pointer)
		if hover: bar(48,255,444,40,Color("a138221a"))
		letters(54,283,Picker.menu_title(g.chapter),22,INK,song,0,false,282.)
		bar(347,258,145,32,SEAL if hover else Color("4d4030"))
		letters(411,282,"选择关卡",20,WHITE,g.level.font,.5)
		letters(482,281,"L",18,WHITE,mono,1.)
	bar(49,296,444,1.6,INK)

func row_focus(y,height):
	bar(50,y+2,442,height-4,Color("9b331116"))
	bar(49,y+2,4,height-4,SEAL)

func selection(y,label,detail,on):
	var color = SEAL if on else INK
	if on: row_focus(y,65)
	draw_rect(Rect2(64,y+22,19,19),color,false,1.6,true)
	if on:
		draw_polyline(PackedVector2Array([Vector2(59,y+28),Vector2(71,y+41),Vector2(86,y+21),Vector2(98,y+10)]),SEAL,4.2,true)
		stroke(106,y+51,236,y+48,Color("a7371bb4"),2.3)
		stroke(124,y+53,223,y+49,Color("a7371b77"),1.6)
	var extra:float=g.level.font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x if detail!="" else 0.
	letters(111,y+43,label,28,color,song,0,false,351.-extra)
	letters(477,y+41,detail,20,DIM,g.level.font,1.)
	stroke(50,y+65,492,y+65,RULE)

func cursor_visible() -> bool:
	return g.address.length()<(15 if g.lan else 8) and fmod(g.screen_time,1.)<.55

func join_field():
	# Underscores are valid invite characters, so never use one for a caret.
	var typed:int=g.address.length()
	if g.lan:
		letters(54,337,"房主也需用局域网建房，填同网 IPv4",22,INK,song)
		letters(58,389,g.address,32,SEAL,mono)
		if cursor_visible(): bar(60+mono.get_string_size(g.address,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x,362,2,31,SEAL)
		bar(53,403,432,1.4,INK)
	else:
		letters(54,337,"输入房间号，区分大小写",23,INK,song)
		letters(484,336,"%d / 8"%typed,21,SEAL,mono,1.)
		for i in 8:
			var x:=54+55*i
			var active:=i==typed
			bar(x,352,46,50,Color("9b331124") if active else Color("644b2420"))
			bar(x,401,46,2 if active else 1,SEAL if active else RULE)
			if i<typed: letters(x+23,388,g.address[i],34,SEAL,mono,.5)
			elif active and cursor_visible(): bar(x+22,362,2,30,SEAL)

func title():
	ticket_top()
	if g.joining:
		join_field()
		selection(416,"加入房间","Enter",join_at(g.pointer)!=1)
		selection(486,"返回","Esc",join_at(g.pointer)==1)
		letters(54,596,"Ctrl + V  粘贴地址" if g.lan else "Ctrl + V  粘贴房间号",20,DIM,g.level.font)
		letters(484,596,"Backspace  删除",19,DIM,g.level.font,1.)
	else:
		var hints: Array=HINT.duplicate()
		hints[0]="第 %d 关 · 独自进入" % Picker.Catalog.number_at(g.chapter)
		hints[1]="局域网 · 2–4 人" if g.lan else "公网 · 2–4 人"
		hints[2]="输入房主地址" if g.lan else "输入房间号"
		if g.chapter==5:
			hints[1]="同版 · 局域网" if g.lan else "公网仍是旧版"
		match Picker.solo_route(g.chapter):
			Picker.SoloRoute.AIRWELL,Picker.SoloRoute.MIRROR:
				hints[0]="第 %d 关 · 独自进入" % Picker.Catalog.number_at(g.chapter)
			Picker.SoloRoute.DEVELOPMENT_PREVIEW:
				hints[0]="第 %d 关 · 开发试玩" % Picker.Catalog.number_at(g.chapter)
				hints[1]="此关暂不联机"
		var rows: Array=MENU
		hints[2]="输入地址 · 跟随房主" if g.lan else "输入房间号 · 跟随房主"
		for i in 5: selection(296+i*66,rows[i],hints[i],i==g.menu)
	if network_at(g.pointer): bar(47,632,444,40,Color("a138221a"))
	letters(52,661,"局域网  /  IP 地址" if g.lan else "公网联机  /  房间号",22,SEAL,song)
	letters(484,660,"Tab  切换联机方式",19,DIM,g.level.font,1)
	if g.ttl>0:
		bar(49,678,444,45,Color("9b331119"))
		letters(54,708,g.message,21,SEAL,g.level.font,0,false,434.)
	else:
		letters(52,708,"Enter  加入    Esc  返回" if g.joining else "↑ ↓  选择    Enter  确认",19,DIM,g.level.font)
		letters(490,708,"F11  全屏",19,DIM,g.level.font,1)
	sheet()
	if not g.joining:
		bar(1060,808,248,54,Color("356a60") if g.cotton else Color("191b17db"))
		if cotton_at(g.pointer): draw_rect(Rect2(1060,808,248,54),WHITE,false,2.)
		letters(1184,844,"C   棉花包  ·  "+("开启" if g.cotton else "关闭"),21,WHITE,g.level.font,.5)
		bar(1326,808,180,54,SEAL if enter_preview(g.pointer) else Color("191b17db"))
		letters(1416,844,"V   查看工装",21,WHITE,g.level.font,.5)
	letters(1591,845,str(ProjectSettings.get_setting("application/config/version"))+"  R12",16,Color(WHITE,.65),mono,1,true)

func picker_button(bounds: Rect2, word: String, active: bool, hovered: bool) -> void:
	draw_rect(bounds,SEAL if hovered and active else (Color("534631") if active else Color("51452925")))
	letters(bounds.get_center().x,bounds.get_center().y+7,word,19,WHITE if active else DIM,g.level.font,.5,false,bounds.size.x-10)

func chapter_sheet() -> void:
	paper_base()
	var p = g.chapter_picker
	var page: int = p.page()
	var entries: Array[int] = p.page_entries()
	var hit: int = p.hit(paper_point(g.pointer))
	letters(52,155,"选择关卡",60,INK,song)
	letters(53,188,"1–10 单人/联机   12–30 试玩",20,DIM,g.level.font,0,false,FORM_WIDTH)
	picker_button(Picker.PREVIOUS,"‹  上一页",page>0,hit==Picker.Hit.PREV)
	picker_button(Picker.NEXT,"下一页  ›",page<Picker.PAGE_COUNT-1,hit==Picker.Hit.NEXT_PAGE)
	letters(271,230,"第 %d / %d 页" % [page+1,Picker.PAGE_COUNT],22,INK,g.level.font,.5)
	var numbers:=PackedStringArray()
	for index in entries: numbers.append("%02d" % Picker.Catalog.number_at(index))
	letters(271,249,"  ".join(numbers),15,DIM,mono,.5,false,214.)
	for i in entries.size():
		var index:=entries[i]
		var y:=Picker.FIRST_ROW+i*Picker.ROW_HEIGHT
		var focused: bool=index==p.focus
		if focused: row_focus(y,Picker.ROW_HEIGHT)
		elif hit==index: bar(50,y+2,442,Picker.ROW_HEIGHT-4,Color("4d403018"))
		letters(63,y+36,"%02d" % Picker.Catalog.number_at(index),23,SEAL if focused else DIM,mono)
		letters(111,y+36,Picker.TITLES[index],28,SEAL if focused else INK,song,0,false,260.)
		var available:=Picker.selectable(index)
		letters(478,y+35,Picker.access_label(index),20,INK if available else DIM,g.level.font,1.)
		stroke(50,y+Picker.ROW_HEIGHT,492,y+Picker.ROW_HEIGHT,RULE)
	picker_button(Picker.BACK,"Esc  返回",true,hit==Picker.Hit.EXIT)
	var ready:=Picker.selectable(p.focus)
	if not ready: letters(52,621,"这一关暂未开放。",18,SEAL,g.level.font)
	elif Picker.solo_route(p.focus)==Picker.SoloRoute.DEVELOPMENT_PREVIEW:
		letters(52,621,"开发试玩仅限单人，暂不能开房。",18,SEAL,g.level.font)
	picker_button(Picker.CONFIRM,"Enter  选定" if ready else "未开放",ready,hit==Picker.Hit.SELECT)
	letters(52,710,"↑ ↓ 移动    ← → 翻页    选定后回主菜单",19,DIM,g.level.font,0,false,FORM_WIDTH)
	sheet()

func enter_preview(p): return Rect2(1326,808,180,54).has_point(p)
func exit_preview(p): return Rect2(68,793,183,58).has_point(p)

func fitting_sheet():
	var a=g.fitting
	sheet(ORIGIN,TILT)
	bar(5,7,422,413,Color("100d0966"))
	bar(0,0,422,413,Color("ded2af"))
	draw_texture_rect(paper_grain,Rect2(0,0,422,413),false,Color(.61,.49,.32,.19))
	letters(32,46,"岭川市总务处       /     夜班",20,DIM,book)
	bar(31,63,360,2,INK)
	letters(31,122,"检修员工装",42,INK,song)
	letters(34,162,"LC   /   00  -  04",21,SEAL,mono)
	seal(Vector2(337,122),45,"配发",.14)
	for i in 4:
		var y=199+i*50
		bar(31,y-10,360,1,RULE)
		letters(33,y+23,["拖动  /  ← →","滚轮","空格","F"][i],21,DIM,book)
		letters(386,y+23,["转身","查看细节","动作    "+["站立","行走","奔跑","潜行","跳跃"][a.motion],"手电    "+("开" if a.lit else "关")][i],22,INK,song,1.)
	sheet()
	bar(68,793,183,58,SEAL if exit_preview(g.pointer) else Color("191b17db"))
	letters(159,831,"Esc   返回",24,WHITE,song,.5)

func settings():
	paper_base()
	letters(52,172,"值班设置",59,INK,song)
	letters(53,205,"↑ ↓  选择项目      ← →  调整数值",20,DIM,g.level.font)
	bar(49,223,444,1.5,INK)
	var keys=["画面亮度","追逐灯光","画质","声音","鼠标灵敏度","棉花包","返回"]
	var vals=[["偏暗","标准","明亮","更亮"][g.brightness_idx],"柔和" if g.level.lighting.reduced else "标准",["流畅","均衡","高"][g.quality],"关闭" if g.muted else "开启",str(roundi(g.sensitivity*10000)),"开启" if g.cotton else "关闭","Esc"]
	for i in keys.size():
		var y=225+i*58
		if i==g.option: row_focus(y,58)
		elif i==5 and g.cotton: bar(50,y+2,442,54,Color("50857929"))
		var c=SEAL if i==g.option else INK
		letters(59,y+43,keys[i],26,c,song)
		if i!=6:
			letters(297,y+43,"‹",32,c,mono)
			letters(459,y+43,"›",32,c,mono)
		letters(386,y+42,vals[i],24,c,g.level.font,.5)
		stroke(50,y+58,492,y+58,RULE)
	letters(52,669,OPTION_HELP[g.option],21,SEAL,g.level.font,0,false,FORM_WIDTH)
	letters(52,710,"Esc  返回" if not g.game.online else "Esc  返回    联机不会暂停",19,DIM,g.level.font)
	letters(490,710,"F11  全屏",19,DIM,g.level.font,1.)
	sheet()
	if g.cotton and g.mode<0:
		for i in 4:
			var x=744+i*216
			bar(x-92,678,184,52,Color("1f3531ed"))
			letters(x,713,["值夜兔","贴窗猫","泡泡獭","验票熊"][i],25,WHITE,song,.5)

func overlay(r):
	paper_base()
	var fail = r.outcome==R.LOST
	var win = r.outcome==R.WON
	var hovered:int=overlay_at(g.pointer)
	var title_text = "值班暂停" if not r.online else "房间菜单"
	if fail: title_text="全员缺勤"
	if win: title_text="疏散回执" if r.in_runout else "放学回执" if r.in_school else "早班已到" if r.early else "散场回执" if r.courtyard else "末班回执" if r.rail else "换乘凭证" if r.bath else "查无此层"
	if r.garage and (fail or win): title_text="离场凭条" if win else "车道事故"
	var taken=r.garage and fail and r.peers.has(r.me) and r.peers[r.me].get("marked",false)
	if taken: title_text="核验失败"
	letters(50,177,title_text,60,INK,song)
	seal(Vector2(408,156),60,"签退" if win else ("缺勤" if fail else "夜班"),-.23)
	if fail or win:
		if fail and (r.bath or r.rail or r.courtyard or r.in_school or r.early):
			letters(53,266,"这一班没人能站起来了。",24,INK,pen,0,false,FORM_WIDTH)
			var hint="听到第三声就停。被追后要跑回操场白线。" if r.in_school else "重新集合，从本关开头再来一次。"
			letters(53,311,hint,21,SEAL,pen,0,false,FORM_WIDTH)
		elif taken:
			letters(53,266,"玻璃上的那张脸，贴到了你脸上。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"按 F 开灯，照住它的脸直到它退去。",23,SEAL,pen,0,false,FORM_WIDTH)
		elif r.in_runout:
			letters(53,266,"观察舱：样本未离位。" if win else "下一道门前，它追上了。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"出口登记 23:58。经办人：未到。" if win else "别把每条亮着的廊道当成出口。",24,SEAL,pen,0,false,FORM_WIDTH)
		elif r.in_school:
			letters(53,266,"离校登记已归档。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"门外，又响起一声「到」。",24,SEAL,pen,0,false,FORM_WIDTH)
		elif r.early:
			if r.copies()==3:
				letters(53,266,"复写联齐了。夜班缺勤记录已撤销。",22,INK,pen,0,false,FORM_WIDTH)
				letters(53,311,"玻璃外的人下班了。又印出一张名册。",24,SEAL,pen,0,false,FORM_WIDTH)
			else:
				letters(53,266,"早班登记  01      实到  00",24,INK,pen,0,false,FORM_WIDTH)
				letters(53,311,"打印机吐出一张没填完的值日生名册。",22,SEAL,pen,0,false,FORM_WIDTH)
		elif r.courtyard:
			letters(53,266,"放映结束。值班员清点了空椅子。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"底片上的人，比进院的多一个。",24,SEAL,pen,0,false,FORM_WIDTH)
		elif r.rail:
			letters(53,266,"退票成功。车外那人还拿着它。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"下一站     总务处家属院",24,SEAL,pen,0,false,FORM_WIDTH)
		elif r.bath:
			letters(53,266,"车票只印了一张。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"镜子里，有人也把车票收进了口袋。",24,SEAL,pen,0,false,FORM_WIDTH)
		elif r.garage:
			letters(53,266,"车牌号      无       乘员      壹名" if win else "倒车声停了，地上又多了两道水痕。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"登记身份      夜班检修员" if win else "看柱子上的光，等车过去再走。",24,SEAL,pen,0,false,FORM_WIDTH)
		else:
			letters(53,266,"电梯门合上时，里面又多了一个人。" if win else "开关声把它引了过来。",24,INK,pen,0,false,FORM_WIDTH)
			letters(53,311,"考勤簿上没有你的名字。" if win else "下次关灯后走侧路，别跑。",24,SEAL,pen,0,false,FORM_WIDTH)
		if win: letters(53,344,"复写联    %d / 3"%r.copies(),18,SEAL,book)
		letters(53,374,"时长   %02d:%02d        值班人数    %d" % [int(r.time_passed/60),int(r.time_passed)%60,r.peers.size()],22,INK,book)
		var next="下楼 · 负一层没有车" if win and not r.garage else "再次值班"
		if win and r.garage: next="继续 · 职工浴室"
		if win and r.bath: next="继续 · 末班回执"
		if win and r.rail: next="继续 · 借影场"
		if win and r.courtyard: next="继续 · 早班已到（公网旧版）" if r.internet else "继续 · 早班已到"
		if win and r.early: next="继续 · 铃停以后"
		if win and r.in_school: next="继续 · 样本离位"
		if win and r.in_runout:
			next="全队继续 · 换气层" if r.online else "继续 · 换气层"
			if g.airwell_transfer.message!="":next=g.airwell_transfer.message
		if r.garage and fail and r.traffic.checkpoint: next="从 04 区重试"
		if r.host:
			var phone_gate:String=r.phone_handoff_notice()
			if phone_gate.is_empty():
				if win and r.in_runout and g.airwell_transfer.active:
					letters(54,441,next,21,SEAL,song,0,false,FORM_WIDTH)
				else:selection(398,next,"Enter",hovered!=2)
			else:
				letters(54,441,phone_gate,22,SEAL,song,0,false,FORM_WIDTH)
				stroke(50,463,492,463,RULE)
		else:
			# Guests cannot restart or choose the next chapter.
			letters(54,441,"等待房主继续" if win else "等待房主重试",25,DIM,song)
			stroke(50,463,492,463,RULE)
		if win and r.in_runout and g.airwell_transfer.active:
			if not g.airwell_transfer.sent_at:letters(54,571,"Esc   取消建房",22,INK,song)
		else:selection(532,"回主菜单","Esc · 解散房间" if r.host and r.online else "Esc",hovered==2)
		if r.online:
			var note:="离开后，其他队员仍可继续。" if not r.host else "房主退出后，所有队员将断开连接。"
			letters(53,663,note,21,SEAL,pen,0,false,FORM_WIDTH)
	else:
		var rows:=task_rows(g.task_text())
		for i in rows.size():
			letters(53,249 if rows.size()==1 else 236+i*27,rows[i],22,INK,song,0,false,FORM_WIDTH)
		letters(53,296,"联机时，打开菜单不会暂停游戏。" if r.online else "已暂停，按 Esc 继续。",21,SEAL,pen)
		if r.internet:
			if r.internet.room=="":
				letters(53,348,"房间号服务断开，当前队伍可继续",20,SEAL,book)
			else:
				var copied=g.copied_until>g.screen_time
				if copy_at(g.pointer): bar(48,311,435,52,Color("ad452a1e"))
				letters(53,348,"房间号",21,INK,song)
				letters(135,350,r.internet.room,32,SEAL,mono)
				letters(482,346,"已复制" if copied else "Ctrl + C  复制",19,SEAL,g.level.font,1)
			var route:="当前仅同网可加入" if r.internet.limited_host else "房主"
			if not r.host:
				var estimate:String="往返约 %d ms"%roundi(r.internet.rtt_ms) if r.internet.rtt_ms>0 else "正在测量延迟"
				route=r.internet.path+"   "+estimate if r.internet.notice=="" else r.internet.notice
			var warning:bool=not r.host and not r.internet.notice.is_empty()
			letters(53,384,"公网联机   %d / 4 人   "%r.peers.size()+route,19,SEAL if warning else DIM,g.level.font,0,false,FORM_WIDTH)
			letters(53,622,r.internet.diagnostics(),18,DIM,g.level.font,0,false,FORM_WIDTH)
		elif r.online:
			letters(53,347,("房主地址  "+g.ip if r.host else "已连接  "+g.address)+"     %d / 4 人"%r.peers.size(),20,INK,g.level.font,0,false,FORM_WIDTH)
			if r.host and g.lan_ips.size()>1:
				letters(53,381,"另一网卡  "+g.lan_ips[1]+"    选同一网络",18,SEAL,g.level.font,0,false,FORM_WIDTH)
			elif not r.host:
				letters(53,381,r.LanStream.label(r.multiplayer.multiplayer_peer),18,DIM,g.level.font)
		selection(398,"继续值班","Esc",hovered<=0)
		selection(465,"值班设置","O 键",hovered==1)
		selection(532,"回主菜单","Q · 解散房间" if r.host and r.online else "Q",hovered==2)
		letters(51,658,"Tab 地图   F 手电   H 提示   E 互动",19,DIM,g.level.font,0,false,FORM_WIDTH)
		letters(51,698,"Shift 奔跑   Ctrl 潜行   空格 跳跃   M 静音",19,DIM,g.level.font,0,false,FORM_WIDTH)
	sheet()
	if r.outcome!=R.LOST: Lore.draw_slip(self,r)

func floorplan(r):
	if r.in_runout: r.runout.map(self,g); return
	if r.in_school: r.school.map(self,g); return
	if r.early: r.shift.map(self,g); return
	if r.courtyard:
		if r.yard.inside(): g.annex.rear_map(self,g,r.yard)
		else: courtyard_map(r)
		return
	map_paper("03   岭川地铁   末班车复核单" if r.rail else "02   职工浴室   清洁班交接图" if r.bath else "B1   内部停车场   疏散图" if r.garage else "留灯办公室   照明线路图")
	var center = Vector2(614,443 if r.bath else 477)
	var scale_m = 9.7 if r.rail else 7.9 if r.garage else 15.
	if r.garage:
		for lane in [15,1,-13,-23]:
			bar(389,center.y+lane*scale_m-16,450,32,Color("ba632c36"))
			for i in 17: bar(394+i*26,center.y+lane*scale_m,13,1.6,SEAL)
		for turn in [Vector2(25,8),Vector2(-24,-6),Vector2(25,-18)]:
			bar(center.x+turn.x*scale_m-16,center.y+turn.y*scale_m-40,32,80,Color("ba632c36"))
	for i in 19: bar(344+i*30,252,1,450,Color("8769421a"))
	for i in 16: bar(344,252+i*30,540,1,Color("8769421a"))
	for b in g.level.blocks:
		draw_rect(Rect2(center+b.position*scale_m,b.size*scale_m),Color(INK,.79))
	var labels = ["A","B","C","总台","电梯"]
	if r.garage:
		var points=[R.Traffic.PUMP,Vector3(-14,0,-6),R.Traffic.BOOTH,R.Traffic.EXIT,Vector3(0,0,24)]
		var active=[0,2 if r.traffic.checkpoint else 1,3,3][r.traffic.phase]
		for i in points.size():
			var point=center+Vector2(points[i].x,points[i].z)*scale_m
			bar(point.x-33,point.y-14,66,28,SEAL if g.guidance and i==active else INK)
			letters(point.x,point.y+6,["排水泵","04 门","收费亭","侧门","电梯"][i],17,WHITE,g.level.heavy,.5)
	if r.bath:
		var b=r.ritual
		for i in 8:
			var p=b.point(b.STALL,i-3) if i in [3,4,5] else (b.MIRRORS[i] if i<3 else (b.LOCKER if i==6 else b.EXIT))
			var point=center+Vector2(p.x,p.z)*scale_m
			var here=i==b.stage if i<3 else (i==6 and b.stage==3 or i==7 and b.stage==4)
			bar(point.x-30,point.y-13,60,26,SEAL if g.guidance and here else INK)
			letters(point.x,point.y+6,["中镜","西镜","东镜","○","△","×","047","换乘"][i],17,WHITE,g.level.heavy,.5)
	if r.rail:
		var b=r.service
		for i in b.POINTS.size():
			var p=b.POINTS[i]
			var point=center+Vector2(p.x,p.z)*scale_m
			var active=[0,1,1,-1,0,4][b.phase] if g.guidance else -2
			bar(point.x-38,point.y-14,76,28,SEAL if i==active or (active==-1 and i in [2,3]) else INK)
			letters(point.x,point.y+6,["南闸","04 复核","西 ○","东 △","列车"][i],17,WHITE,g.level.heavy,.5)
		for side in [-1,1]:
			var at=center+Vector2(22*side,13)*scale_m
			bar(at.x-42,at.y-15,84,30,INK)
			letters(at.x,at.y+6,"牵引" if side<0 else "电报",17,WHITE,song,.5)
	for i in (0 if r.garage or r.bath or r.rail else 5):
		var p = (L.PANELS+[L.BOARD,L.LIFT])[i]
		var point = center+Vector2(p.x,p.z)*scale_m
		var here = i==r.chosen.size() and r.reported if i<3 else (i==4 if r.chosen.size()==3 else not r.reported and i==3)
		bar(point.x-26,point.y-15,52,30,SEAL if g.guidance and here else INK)
		letters(point.x,point.y+7,labels[i],18,WHITE,g.level.heavy,.5)
		if g.guidance and here: draw_arc(point,32,.3,TAU+.45,48,SEAL,2.1,true)
		elif i<r.chosen.size(): stroke(point.x-29,point.y+18,point.x+29,point.y-18,SEAL,3)
	for id in r.peers:
		var a = r.peers[id]
		var pt = center+Vector2(a.p.x,a.p.z)*scale_m
		var color = SEAL if a.down else (Color("00795b") if id==r.me else Color("336285"))
		var yaw = r.local_yaw if id==r.me else a.yaw
		draw_circle(pt,8,WHITE)
		draw_circle(pt,6.2,color)
		draw_line(pt,pt+Vector2(-sin(yaw),-cos(yaw))*17,color,3.5,true)
		letters(pt.x+10,pt.y+18,"P"+str(a.slot+1),15,INK,mono)
	stroke(928,235,928,711,RULE)
	letters(961,268,"夜班须知",29,SEAL,song)
	var lines=["按 A、B、C 顺序关灯。","总台显示应关的灯位。","", "开关声会引来值夜人。","红灯亮时，留意它的脚步。","潜行轻步，落地声会引它来。","","回南侧电梯，按 E 离开。"]
	if r.online:
		lines[2]="换区前，到总台按 E 报灯位。"
		lines[6]="靠近并对准队友，按 E 扶起。"
		lines[7]="全员站好，在南侧电梯集合。"
	if r.garage:
		lines=["橙色区域为车道。","喇叭响起，立即横向避让。","三声敲击，贴窗人会来。","按 F 用手电持续照它的脸。","东侧开泵，西侧过 04 门。","北侧收费亭按 E 放行。","车过再走，侧门内集合。","Q 报车位，E 扶起队友。" if r.online else "通过 04 门后可就近重试。"]
	if r.bath:
		lines=["从两侧绕过更衣柜。","北墙亮灯处，按住 E 擦镜。","看清符号就松手。","听见敲玻璃，立刻松手。","镜前按 R 放蒸汽能逼退它。","回头找同符号的隔间。","三班交接完，取 047 的车票。","全员从更衣室南门离开。"]
		if r.ritual.stage==3:
			lines[3]="按相反顺序拉镜旁的绳。"
			lines[4]="记录    "+r.ritual.log_text()
		if r.ritual.revealed: lines[5]="本次交接    "+r.ritual.MARKS[r.ritual.answer]+"    推开同符号的门。"
	if not g.guidance and not r.rail:
		if r.bath:
			var logbook=r.ritual
			lines=["洗面池登记    /    先开先记","开门顺序   "+logbook.log_text(),"排汽时倒着来，最后一间先排。","敲击声响起，立即松手。","镜灯和拉绳在同一面墙上。","047 柜背面曾夹过复写纸。","开柜时请打手电。",""]
			if logbook.revealed: lines[7]="镜中抄录    "+logbook.MARKS[logbook.answer]
		elif r.garage:
			lines=["人行横道上有喇叭声。","贴窗人怕手电的强光。","空车也要交费。","","复写存根    /    三页散落"]
			for j in 3: lines.append(("已读    " if r.carbon&(2<<j) else "缺页    ")+g.Garage.FILES[j][1])
		else:
			# Keep revive instructions visible in co-op. Once the final light
			# is out, the next-zone reminder is the slot we can reclaim.
			if not r.online or r.chosen.size()==3:
				lines[2 if r.online else 6]="全灭后，带手电回 A 查副本。"
			if r.reported and r.chosen.size()<3: lines[1]="抄录    "+L.LETTERS[r.chosen.size()]+" 区    "+L.MARKS[r.code]
	if r.rail:
		var b=r.service
		lines=["闸机打票，04 窗口取复核条。","只退后印的一张。","退票后立刻赶回南闸封窗。","北站台集合，上车后按 E。","","乘务日记    四月十二日","下班时有四十六个人。","机器每天都多印一张。"]
		if not g.guidance:
			lines=["检修登记    /    04 线","西线    "+("已送电" if b.lights==15 else "牵引故障"),"东线    "+("已收报" if b.heard==4 else "未收回电"),"西、东班组可独立值班。","","乘务日记    四月十二日","下班时有四十六个人。","机器每天都多印一张。"]
		if b.phase>=b.REFUND:
			lines[0]="047   /   复核记录     23:57"
			lines[1]="先印    %d         后印    %d"%[b.serial[1-b.later],b.serial[b.later]]
			lines[2]="西窗  ○  %d      东窗  △  %d"%b.serial
			lines[3]="熄灯走齿孔，重影蹲下揭。" if g.guidance else "听见改口，仍退后印票。"
			lines[7]="今天，多印的票上有我的照片。"
	for i in lines.size(): letters(961,318+41*i,lines[i],20,INK,book,0,false,330.)
	var legend:="上北下南。绿色是你。"
	if r.online and r.peers.has(r.me):
		legend="上北下南。你是 P%d。"%(r.peers[r.me].slot+1)
	letters(961,689,legend,22,SEAL,pen)
	if not (r.bath or r.rail or r.garage): letters(961,719,Lore.margin(0),19,SEAL,pen)
	bar(309,733,980,1,INK)
	letters(310,771,g.task_text(),20,INK,song)
	letters(1290,771,"Tab 收起",20,INK,book,1)

func interaction_prompt(mirror:bool):
	draw_live_prompt(g.prompt(),"E",mirror)

func invite_badge(room:String):
	# Fixed-width room codes: distinguish 1/l, 0/O and the legal "_" and "-".
	bar(594,23,412,43,Color("101715d5"))
	letters(611,52,"房间号",20,WHITE,g.level.font)
	letters(763,54,room,27,Color("b7f1d5"),mono,.5)
	letters(991,52,"Ctrl + C  复制",19,WHITE,g.level.font,1.)

func gameplay_message(r) -> String:
	# The initial host announcement also contains the whole room code. Keep
	# it in exactly one place and never show an expired code on a stale toast.
	if r.internet and r.host and g.message.begins_with("房间号   "):
		if r.internet.room=="": return "房间号暂不可用，当前队伍可继续。"
		if r.noise_count==0: return "队友在「加入房间」里按 Ctrl + V 粘贴房间号。"
		return "房间号   "+r.internet.room+"      Ctrl + C 复制给队友"
	return g.message

func record_sheet():
	var file=g.Garage.FILES[g.reading]
	paper_base()
	letters(51,169,file[1],57,INK,song)
	seal(Vector2(412,160),59,"留存",-.19)
	letters(54,229,"地下车场    /    B1     夜班记录",21,DIM,book)
	for i in 5:
		stroke(51,312+i*60,488,312+i*60,RULE)
		letters(57,303+i*60,file[i+2],25,INK if i<3 else SEAL,pen)
	letters(55,653,"E  收起      阅读期间车道仍在通行",20,SEAL,book)
	sheet()

# Airwell only. Existing fonts, paper, ink and canvas; no new 3D or shader.
func _airwell_card() -> void:
	var english:=OS.get_cmdline_user_args().has("--airwell-en")
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO,size),Color("101b1e"))
	sheet(Vector2(338,272),-.014)
	bar(5,10,930,366,Color("00000060"))
	bar(0,0,930,366,Color("ebdeba"))
	draw_texture_rect(paper_grain,Rect2(0,0,930,366),false,Color(.8,.74,.58,.124))
	for i in 7:
		draw_circle(Vector2(20,33+i*50),6,Color("263635"))
	stroke(38,0,38,366,Color("887b5562"))
	letters(68,52,"LINGCHUAN / NIGHT SHIFT" if english else "岭 川 市 总 务 处   ·   夜 班 交 接",24,SEAL,song)
	letters(885,52,"NO. 047" if english else "值字 第 047 号",22,SEAL,book,1.)
	stroke(67,69,888,69,SEAL,2.)
	stroke(67,75,888,75,SEAL)
	letters(65,180,"%02d"%Picker.AIRWELL_NUMBER,103,SEAL,mono)
	stroke(216,99,216,195,RULE,2.)
	letters(251,133,"AIRWELL" if english else "换 气 层",39,INK,song)
	letters(251,184,"Entering the duty shaft…" if english else "正在进入值守风井…",33,INK,song,0,false,609.)
	stroke(67,222,888,222,RULE)
	letters(68,274,"Wait for the strips to hang before crossing." if english else "先看试风带，等它垂下再过。",30,INK,pen,0,false,795.)
	letters(68,324,"Brace against gusts: hold Alt or LB." if english else "遇到阵风，按住 Alt 或手柄 LB 扶稳。",26,DIM,g.level.font,0,false,795.)
	sheet()
	airwell_painted=true

func _draw():
	if g==null: return
	_update_canvas_geometry()
	if airwell_loading:
		_airwell_card()
		return
	sheet()
	var r=g.game
	if g.fitting.visible: fitting_sheet(); return
	if g.settings_open: settings(); return
	if g.mode<0:
		if g.chapter_picker.opened: chapter_sheet()
		else: title()
		return
	if g.waiting or not r.ready_to_play:
		ticket_top()
		if r.internet:
			letters(54,354,"创建公网房间" if r.host else "加入公网房间",31,INK,song)
			letters(54,425,r.internet.status+".".repeat(1+int(g.screen_time*2)%3),22,SEAL,g.level.font,0,false,FORM_WIDTH)
			selection(486,"取消","Esc",true)
			var path_hint:="使用专属中继，全队需配置同一节点。" if r.internet.regional else "优先同网直连，必要时尝试公网中继。"
			letters(54,600,"建好后按 Ctrl + C 复制房间号。" if r.host else path_hint,20,DIM,g.level.font)
			letters(54,643,"房间号只发给认识的队友。",20,DIM,g.level.font)
			if r.host: letters(54,681,"请邀请至少一位队友（最多 4 人）。",20,DIM,g.level.font)
			sheet()
		else:
			letters(54,354,"加入局域网房间",31,INK,song)
			letters(54,425,"正在连接   "+g.address,22,SEAL,g.level.font,0,false,FORM_WIDTH)
			selection(486,"取消","Esc",true)
			var hint:="正在尝试 TCP 备用线路，请稍候。" if r.connect_wait<7.5 else "优先 UDP 直连，无响应时尝试 TCP。"
			letters(54,603,hint,19,DIM,g.level.font,0,false,FORM_WIDTH)
			letters(54,646,"无法互通时，请全队改用公网房间号。",19,DIM,g.level.font,0,false,FORM_WIDTH)
			sheet()
		return
	if r.in_runout and r.outcome==R.LOST:
		var age=r.time_passed-r.runout.end_at
		if age>1.23:
			var fade=smoothstep(1.23,1.6,age)
			text_on_screen(800,416,"封  舱  失  败",42,Color(WHITE,fade),.5,g.level.heavy)
			text_on_screen(800,478,"全员退回复核舱    /    %.1f"%maxf(0.,3.15-age),23,Color(WHITE,fade))
		return
	if g.face_attack and not g.paused: return
	if not g.paused and r.outcome==R.PLAY and r.peers.has(r.me) and r.peers[r.me].down:
		if not r.rescue_ready(r.me): return
	if r.early and r.outcome==R.WON and g.level.end_time<3.8: return
	if r.rail and r.outcome==R.WON and g.level.train.end_time<2.64: return
	if r.in_runout and r.outcome==R.WON and g.level.receipt_shot_active(): return
	if g.paused or r.outcome!=R.PLAY: overlay(r); return
	if g.reading>=0: record_sheet(); return
	if g.note: floorplan(r); return
	if r.garage and not r.traffic.checkpoint and r.time_passed<3.6:
		bar(0,0,1600,900,Color(.012,.016,.014,1.-smoothstep(.0,.68,r.time_passed)))
		return
	var a = r.peers[r.me]
	var count = r.chosen.size()
	var alert = g.level.lighting.alarm
	var accent = WHITE.lerp(RED,alert)
	if r.garage:
		text_on_screen(40,60,"01    /    负一层没有车",22,Color("a8e4d4"),0,g.level.heavy)
		if r.awake_at>=0 and not a.down:
			var locked=r.alarm_until>=0
			var rel=(r.keeper_pos-a.p).rotated(Vector3.UP,-r.local_yaw)
			var side="身后" if rel.z>absf(rel.x) else ("前方" if -rel.z>absf(rel.x) else ("左侧" if rel.x<0 else "右侧"))
			text_on_screen(800,245,"别移开光束" if locked else "贴窗人 · "+side+"    "+("照住它的脸" if r.local_lit else "F 开灯照脸"),23,RED)
			if locked:
				bar(700,260,200,3,INK)
				bar(700,260,200*clampf((r.time_passed-r.alarm_until)/GaragePursuit.HOLD,0.,1.),3,WHITE)
		if r.traffic.warning(a.p) and not a.down:
			bar(615,164,370,46,Color("321505db"))
			text_on_screen(800,195,"来车    /    立即离开车道",23,RED)
	if r.bath:
		var b=r.ritual
		text_on_screen(40,60,"02    /    职工浴室      %d / 3"%mini(3,b.stage),22,Color("a8e4d4"),0,g.level.heavy)
		if b.wiping==a.slot:
			var warning=b.pressure>=b.PALM
			draw_live_pressure(b.pressure,b.LIMIT,warning)
			if b.revealed: text_on_screen(800,622,"快松手！    R  放蒸汽" if warning else "看清了就松手",26,RED if warning else WHITE)
	if r.early: r.shift.hud(self,g)
	if r.in_runout: r.runout.hud(self,g)
	if r.in_school and not a.down: r.school.hud(self,g)
	if r.courtyard: text_on_screen(40,60,"04    /    借影场",22,Color("fbd291"),0,g.level.heavy)
	if r.rail:
		var b=r.service
		text_on_screen(40,60,"03    /    末班回执",22,Color("fbd291"),0,g.level.heavy)
		g.level.imprint.hud(self,g)
		if b.phase==b.RUN:
			text_on_screen(800,211,"复核员已离窗     /     南闸封窗" if r.time_passed-b.stamp>b.WINDUP else "复核员正在翻窗",25,RED)
			var delta=b.POINTS[b.GATE]-a.p
			var rel=delta.rotated(Vector3.UP,-r.local_yaw)
			var arrow=Vector2(rel.x,rel.z).normalized()
			var tip=Vector2(800,450)+arrow*112.
			for s in ([-1,1] if g.guidance else []): draw_line(tip,tip-arrow.rotated(s*.62)*17.,WHITE,3.5,true)
	if not (r.garage or r.bath or r.rail or r.late_floor()>0):
		draw_live_checks(L.LETTERS,count,accent)
	if not r.in_runout and not a.down: draw_live_objective(g.task_text(),g.level.heavy)
	if a.crouch>.35 and not a.down:
		draw_live_crouch()
	if a.stamina<.98:
		draw_live_stamina(a.stamina,accent)
	if r.internet and r.host and r.noise_count==0 and r.internet.room!="":
		invite_badge(r.internet.room)
	if r.internet and not r.host and r.internet.notice!="":
		text_on_screen(1550,184,r.internet.notice,20,RED,1,book)
	if r.online:
		var row=0
		for id in r.peers:
			var player=r.peers[id]
			var s = "P%d   "%(player.slot+1)+("倒地" if player.down else "在岗")
			if id==r.me: s="你  ·  "+s
			text_on_screen(1550,62+row*28,s,20,RED if player.down else WHITE,1,g.level.font)
			row+=1
	if a.down:
		if not r.rescue_ready(r.me) or not r.peers.values().any(func(p): return not p.down): return
		text_on_screen(800,519,"你已倒地。队友靠近并对准你后，按 E 即可扶起。",26,RED)
	elif g.panel>=0:
		bar(544,783,512,54,Color("12120bd6"))
		text_on_screen(800,820,"1   圆形         2   三角         Esc   取消",23,WHITE,.5,g.level.heavy)
	else:
		draw_live_reticle()
		if g.focus_id>=0 and not (r.bath and r.ritual.wiping==a.slot):
			interaction_prompt(r.bath and g.focus_id==r.ritual.MIRROR)
	if g.ttl>0 and g.panel<0:
		draw_live_notice(gameplay_message(r),g.level.heavy)
	if not a.down and g.panel<0 and (g.guidance or (not g.guidance_touched and r.time_passed<9. and r.noise_count==0)):
		var alpha = 1. if g.guidance else clampf(9.-r.time_passed,0.,1.)
		draw_live_controls(control_line(g.guidance,false,true),alpha,1480.)

func courtyard_map(r):
	map_paper("04   借影场   放映座次图")
	var y=r.yard
	var origin=Vector2(575,442)
	var sc=12.6
	# Courtyard footprint, north apartment blocks, and central square.
	bar(315,222,520,456,Color("d8d1ba"))
	bar(329,232,492,68,Color("b7b097"))
	letters(575,256,"北  侧  家  属  楼    （ 三 道 门 廊 ）",18,INK,song,.5)
	bar(336,304,478,348,Color("e2dbc4"))
	# Cloth curtain hanging line (CURTAIN_Z = -7.53) and white safety retreat line (SAFE_Z = -5.18).
	var cz=origin.y+y.CURTAIN_Z*sc
	var sz=origin.y+y.SAFE_Z*sc
	for k in 3:
		var bx=origin.x+y.POINTS[k].x*sc
		bar(bx-32,296,64,56,Color("8d8773"))
		bar(bx-24,cz-3,48,6,Color("f7f2df"))
		bar(bx-46,274,92,26,INK)
		letters(bx,293,y.MARKS[k],15,WHITE,g.level.heavy,.5)
	bar(342,sz-1.5,466,3,SEAL)
	letters(796,sz-7,"退避线",15,SEAL,song,1.)
	for side in [-1,1]:
		for row in range(1,6):
			bar(origin.x+side*8.66*sc-33,origin.y+(-3.+row*2.48)*sc,66,10,Color("65584b"))
	bar(origin.x-112,cz+7,224,5,SEAL)
	letters(origin.x,cz+31,"银   幕",17,SEAL,song,.5)
	# Central copper bell.
	var bell=origin+Vector2(y.POINTS[3].x,y.POINTS[3].z)*sc
	bar(bell.x-42,bell.y-15,84,30,Color("244a45"))
	letters(bell.x,bell.y+6,"须知",16,WHITE,g.level.heavy,.5)
	# South entrance fence.
	bar(336,648,478,8,Color("5c594b"))
	letters(575,642,"南  侧  院  门",16,DIM,book,.5)
	# Live player positions with heading arrows.
	for id in r.peers:
		var a=r.peers[id]
		var at=origin+Vector2(a.p.x,a.p.z)*sc
		var yaw=r.local_yaw if id==r.me else a.yaw
		var tint=Color("185742") if id==r.me and not a.down else SEAL
		draw_circle(at,8.5,WHITE)
		draw_circle(at,6.4,tint)
		draw_line(at,at+Vector2(-sin(yaw),-cos(yaw))*15.,tint,3.,true)
		letters(at.x+10,at.y+15,"P"+str(a.slot+1),15,INK,mono)
	# Right-hand archival shift log & instructions (matching Ch 1 standard).
	stroke(860,222,860,676,RULE)
	letters(884,256,"交接守则",24,SEAL,song)
	letters(884,296,"1. 在座椅之间对齐银幕白边。",19,INK,book)
	letters(906,326,"往前缩小，后退放大。",19,INK,book)
	letters(884,364,"2. 看见眼睛睁开，按住 Ctrl",19,INK,book)
	letters(906,394,"等快门响过再站起来。",19,INK,book)
	letters(884,432,"3. 亮布下全员通行。",19,INK,book)
	letters(906,462,"误碰暗布，快退到白线外。",19,INK,book)
	stroke(884,492,1284,492,RULE)
	letters(884,528,"放映记录",22,SEAL,song)
	letters(884,564,"已显影    %d / 5"%y.frames,21,INK,mono)
	letters(884,600,"047 钥匙已得 · 刻「%s」"%y.spare_mark() if y.delivered else "第一卷结束后去洗印室",18,DIM,book)
	letters(1286,658,Lore.margin(4),18,SEAL,pen,1.)
	bar(309,696,980,1,INK)
	letters(309,734,g.task_text(),21,INK,song,0,false,760.)
	letters(1290,734,"Tab  收起交接图",19,SEAL,book,1.)

func map_paper(caption:String):
	bar(-1800,-1200,5000,3400,Color(.013,.019,.012,.65))
	bar(277,125,1074,681,Color("100f0aa7"))
	bar(263,109,1074,681,Color("e6dfc8"))
	draw_texture_rect(paper_grain,Rect2(263,109,1074,681),false,Color(.8,.76,.6,.11))
	for i in 20:
		draw_circle(Vector2(277,130+i*33),4.9,Color("615943"))
	letters(309,181,caption,34,INK,song,0,false,648.)
	letters(1290,179,"岭川市总务处     夜班专用",22,SEAL,book,1.)
	bar(309,198,980,2,SEAL)
	bar(309,203,980,1,SEAL)
