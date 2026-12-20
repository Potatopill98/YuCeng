extends CanvasLayer
## Language, handoff cues and reduced-flash feedback. No direction arrows,
## no QTE deadlines. Key hints follow the freely rotated player view.
const R=preload("res://roofline/trail.gd")
var title:=Label.new()
var detail:=Label.new()
var place:=Label.new()
var point:=Label.new()
var shade:=ColorRect.new()
var en:=false
var pad:=false

func _ready()->void:
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for line in [title,detail,place,point]:
		add_child(line)
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.add_theme_font_size_override("font_size",33 if line==title else 25)
		line.add_theme_constant_override("outline_size",9)
		line.add_theme_color_override("font_outline_color",Color("#07131b"))
		line.add_theme_color_override("font_color",Color("#ffebba") if line==title else Color("#deefeb"))
		line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top=-144
	title.offset_bottom=-84
	detail.offset_top=-86
	detail.offset_bottom=-29
	point.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	point.text="·"
	place.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	place.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	place.offset_left=59
	place.offset_top=39
	place.offset_right=819
	place.offset_bottom=96

func t(zh:String,eng:String)->String:return eng if en else zh

func guide(axis:Vector3,yaw:float)->String:
	var local:=axis.rotated(Vector3.UP,-yaw)
	if absf(local.x)>absf(local.z):
		if pad:return t("向右","Right") if local.x>0. else t("向左","Left")
		return "D" if local.x>0. else "A"
	if pad:return t("向下","Down") if local.z>0. else t("向上","Up")
	return "S" if local.z>0. else "W"

func refresh(g)->void:
	var r:R=g.r
	var p:Vector3=g.actor.position
	en=g.en
	pad=g.input.source_pad
	var interact:="X" if pad else "E"
	var leap:="A" if pad else t("空格","Space")
	var main:=""
	var help:=""
	var where:=""
	if g.paused:
		main=t("天台没有风　 /　 暂停","NO WIND ON THE ROOF   /   PAUSED")
		help=t("Esc 继续     R 重来     Q 返回     F2 画质     F3 语言","Esc Resume     R Replay     Q Return     F2 Quality     F3 Language")
		if pad:help=t("B 继续     A 重来     查看键 返回     Y 画质     LB 语言","B Resume     A Replay     View Return     Y Quality     LB Language")
	elif r.finished:
		if r.saw_close and r.saw_rows:main=t("这边的左袖先落下。对面那一排，慢了一拍。","The left sleeve dropped here. A beat later, the row across did too.")
		else:main=t("到了屋面交班口。","At the roof handover.")
		help=t("R 重来     Q 返回","R Replay     Q Return")
		if pad:help=help.replace("R ","A ").replace("Q ","B ")
	else:
		if g.age<4.51:where=t("岭川市总务处家属院   /   天台没有风","LINGCHUAN  ESTATE   /   NO WIND ON THE ROOF")
		if r.recover>0.:
			main=t("护网接住了。","Caught by the net.")
			help=t("正在回到刚才的平台。","Returning to the same landing.")
		elif r.mode!=R.WALK:
			var axis:=r.axis()*r.forward_intent()
			var onward:=guide(axis,g.yaw)
			var back:=guide(-axis,g.yaw)
			if r.edge(p) and r.already_across():
				main=t("已扣合。%s 沿轨继续","Latched. %s  Continue along the rail")%onward
				help=t("%s 换回横移把手。","%s  Take the shuttle back.")%leap
			elif r.edge(p):
				main=t("%s    换握横移把手","%s    Take the shuttle grip")%leap
				help=t("停在这里也不会滑落。","The stop holds. No need to hurry.")
			elif r.mode==R.CART:
				main=t("%s 横移到另一根轨     %s 退回","%s  Shift across     %s  Back")%[onward,back]
				help=t("移到底会扣上另一根轨。","The next rail clicks in at the far stop.")
			else:
				main=t("%s 沿轨前进     %s 后退","%s  Along the rail     %s  Back")%[onward,back]
				help=t("到平台自动松手。%s 中途松手","Auto-release on the deck. %s to let go early.")%interact
				if r.mode==R.OUT and r.checkpoint==2:help=t("到双铜环处停下，换握。","Take the shuttle at the twin bands.")
				if r.mode==R.RETURN and r.checkpoint==3:help=t("到双铜环处停下，换握。","Take the shuttle at the twin bands.")
				if r.mode in [R.OUT,R.RETURN] and g.age<g.transfer_hint_until:
					var toward:=guide(Vector3.RIGHT if r.mode==R.OUT else Vector3.LEFT,g.yaw)
					help=(t("够不到把手。%s移动到双铜环。","Grip out of reach. Move %s to the twin bands.") if pad else t("够不到把手。按 %s 到双铜环。","Grip out of reach. %s toward the twin bands."))%toward
		elif r.prompt(p,g.actor.is_on_floor())>=0:
			main=t("%s    握住横轨","%s    Grip the rail")%interact
			help=t("按一下即可。护网兜底。","Tap once. There is a catch net below.")
		elif r.net_message>0.:
			help=t("回到平台。握住横轨再走。","Back on the deck. Grip before moving.")
		elif r.crouch:
			if R.blocked(p):
				help=t("保持低身，穿过管廊。","Stay low under the pipes.")
				if r.last_attempt>0.:main=t("梁还在头顶。","Not enough headroom.")
			else:help=t("%s 起身，或继续低身。","%s  Stand, or continue low.")%interact
		elif R.in_gallery(p):
			main=t("%s    低身穿过管廊","%s    Duck under the pipes")%interact
			help=t("按一次即可，离开后自动起身。","Tap once. You stand on leaving the bay.")
		elif p.x<3.2 and p.z>-7.65:
			help=t("先去尽头的试轨。","Try the practice rail at the end.")
		elif p.x<3.2:
			help=t("到两根短柱之间，靠近铜环。","Step between the short posts, beside the bands.")
		elif p.z< -32.:
			help=t("沿内廊的成对短线走。","Follow the paired deck marks.")
		elif p.x<17.4 and p.z> -21.:
			help=t("走过水箱，去北面屋顶。","Past the tank to the north roof.")
		elif p.x<17.4:
			help=t("外轨要换握；内廊可以低身绕行。","Transfer on the outer rail, or take the low inner deck.")
		elif p.x<46. and p.z< -11.:
			help=t("从水箱和机房之间穿过，去收衣台。","Between the tank and plant room to the drying deck.")
		elif p.x<58.:
			help=t("过缆桥，到收衣台交班。","Cross the cable tray to the drying deck.")
		elif p.x>=58.:
			if r.reveal>.0 and r.reveal<3.82:help=""
			elif p.z< -11.71 or r.reveal>=3.82:help=t("走进交班口，过地上那两道线。","Through the handover, across both lines.")
			else:help=t("晾衣线旁是交班口。","Handover is beside the clothesline.")
		if r.last_attempt>0. and r.mode==R.WALK and not r.crouch and not R.in_gallery(p) and p.x<17.15:
			help=t("站在平台边的双柱间，按 %s 握轨。","Between the posts, press %s to grip.")%interact
	if g.status>0. and not r.finished:where=t("画质   /   低","QUALITY   /   LOW") if g.quality.low else t("画质   /   标准","QUALITY   /   STANDARD")
	place.text=where
	title.text=main
	detail.text=help
	point.visible=not g.paused and not r.finished
	shade.visible=r.recover>.0 or r.net_message>1.71
	shade.color=Color(.025,.046,.055,.728*smoothstep(1.71,2.046,r.net_message)*(1.-smoothstep(2.188,2.69,r.net_message)))
