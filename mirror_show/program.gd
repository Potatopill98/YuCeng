extends Control
## Only the four marks already written by the party are available here.
const INK=Color("302422")
const RED=Color("903527")
const TEAL=Color("1e5c58")
const STOCK=Color("ead6ab")
var game
var font=SystemFont.new()

func mount(g):
	game=g
	g.hud.add_child(self)
	hide()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names=["Microsoft YaHei","SimHei"]
	font.font_weight=650

func words(p,s,pt,color=INK):
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func _draw():
	if not visible or game.acts.stage!=1:return
	var a=game.acts
	var scale_ui=minf(size.x/1100.,size.y/690.)
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.46))
	draw_set_transform(size*.5-Vector2(383,174)*scale_ui,0.,Vector2.ONE*scale_ui)
	draw_rect(Rect2(6,9,766,348),Color(0,0,0,.36))
	draw_rect(Rect2(0,0,766,348),STOCK)
	for inset in [12.,18.]:draw_rect(Rect2(inset,inset,766-2*inset,348-2*inset),RED,false,2.)
	draw_dashed_line(Vector2(599,16),Vector2(599,332),RED,1.8,7.)
	for y in [0.,348.]:draw_circle(Vector2(599,y),9.,INK)
	words(Vector2(53,69),"岭 川 市 马 戏 团     /     夜 场 存 根",24,RED)
	draw_line(Vector2(54,90),Vector2(557,90),RED,2.)
	for i in 4:
		var x=53+i*130
		words(Vector2(x+24,133),a.ROWS[i]+" 排",21)
		draw_rect(Rect2(x,152,111,86),Color("aa8763"),false,1.5)
		if a.seats.has(i):
			words(Vector2(x+40,216),str(a.seats[i]),54,TEAL)
		else:draw_line(Vector2(x+41,196),Vector2(x+70,196),Color("aa8763"),2.)
	words(Vector2(54,292),"凭四排座号验票，依次输入甲、乙、丙、丁。",21)
	words(Vector2(636,79),"空座席",23,RED)
	draw_circle(Vector2(674,173),55.,TEAL,false,3.,true)
	draw_circle(Vector2(674,173),49.,TEAL,false,1.,true)
	words(Vector2(640,184),"%d / 4"%a.seats.size(),30,TEAL)
	words(Vector2(624,292),"Tab 收起",22)
