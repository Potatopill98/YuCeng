extends Control
## Shared live HUD renderer: the office, garage and bath own the gameplay
## rules. Standalone chapters send display data drawn with their exact HUD
## canvas, font metrics, progress, reticle and input-hint primitives.
## No Input bindings, world/UI navigation or paper overlays are owned here.
const WHITE = Color("f3e8c9")
const INK = Color("25261f")
const RED = Color("ff9973")
var mono = SystemFont.new()
var scale_ui = 1.
var corner = Vector2.ZERO

var _live: Dictionary={}
var _fallback_face: SystemFont
var _fallback_heavy: SystemFont

func _ready() -> void:
	mono.font_names=["Consolas","Courier New"]
	resized.connect(queue_redraw)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func display_copy(s:String) -> String:
	return s

func _hud_font() -> Font:
	var supplied:Font=_live.get("font") as Font
	if supplied: return supplied
	if not _fallback_face:
		_fallback_face=SystemFont.new()
		_fallback_face.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	return _fallback_face

func _hud_heavy() -> Font:
	var supplied:Font=_live.get("heavy") as Font
	if supplied: return supplied
	if not _fallback_heavy:
		_fallback_heavy=SystemFont.new()
		_fallback_heavy.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_fallback_heavy.font_weight=700
	return _fallback_heavy

func _update_canvas_geometry() -> void:
	scale_ui=minf(size.x/1600.,size.y/900.)
	corner=size*.5-Vector2(800,450)*scale_ui

func sheet(at=Vector2.ZERO,angle=0.):
	draw_set_transform(corner+at*scale_ui,angle,Vector2.ONE*scale_ui)

func fitted_size(f:Font,s:String,pt:int,width:float) -> int:
	var measured:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if measured<=width: return pt
	pt=maxi(1,floori(pt*width/measured))
	while pt>1 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width: pt-=1
	return pt

func letters(x,y,s,pt,c=INK,f=null,align=0.,shade=false,max_width=0.):
	s=display_copy(s)
	if f==null: f=_hud_font()
	if max_width>0: pt=fitted_size(f,s,pt,max_width)
	var offset=0. if align==0. else f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align
	var p=Vector2(roundf(x-offset),roundf(y))
	if shade:
		draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color(0,0,0,.66*c.a))
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func bar(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func stroke(x,y,u,v,c,w=1.):
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func text_on_screen(x,y,s,pt=21,c=WHITE,align=.5,f=null):
	letters(x,y,s,pt,c,f,align,true)

# Keep the prompt below the reticle. It never changes the use range or the
# hold-to-wipe rule, and is only drawn while the gameplay target is active.
func draw_live_prompt(action_text:String,hotkey:String,mirror:bool=false) -> void:
	var action:=display_copy(action_text)
	if action.is_empty(): return
	var y:=589 if mirror else 535
	var w:float=_hud_font().get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+73.
	var left:=roundf(800.-w*.5)
	bar(left,y-32,w,44,Color("0e1515d5"))
	bar(left+8,y-25,31,30,WHITE)
	letters(left+23,y-3,hotkey,22,INK,mono,.5)
	letters(left+51,y-2,action,22,WHITE,_hud_font())


func draw_live_pressure(fill:float,limit:float,warning:bool) -> void:
	draw_arc(Vector2(800,450),19,-PI*.5,TAU*fill/limit-PI*.5,44,RED if warning else WHITE,2.,true)

func draw_live_checks(labels:Array,count:int,accent:Color) -> void:
	for i in labels.size():
		var x = 52+i*41
		draw_circle(Vector2(x,55),12,Color("16140ea6"))
		draw_arc(Vector2(x,55),12,0,TAU,32,Color(WHITE,.6),1.35,true)
		if i<count:
			stroke(x-8,63,x+8,47,RED,2.5)
		else: text_on_screen(x,61,labels[i],18,accent if i==count else Color(WHITE,.62),.5,mono)

func draw_live_objective(task:String,headline:Font) -> void:
	text_on_screen(39,102,task,23,WHITE,0,headline)

func draw_live_crouch(caption:String="潜行") -> void:
	text_on_screen(40,155,caption,21,Color("dcf3d6"),0)

func draw_live_stamina(stamina:float,accent:Color) -> void:
	bar(41,119,160,3,Color("12120c93"))
	bar(41,119,160*stamina,3,accent)

func draw_live_reticle() -> void:
	draw_circle(Vector2(800,450),2.9,Color(0,0,0,.65))
	draw_circle(Vector2(800,450),1.7,WHITE)

func draw_live_notice(value:String,headline:Font) -> void:
	letters(800,770,value,23,WHITE,headline,.5,true,1480.)

func draw_live_controls(keys:String,alpha:float,max_width:float=0.) -> void:
	if max_width>0.:
		letters(800,845,keys,21,Color(WHITE,alpha),null,.5,true,max_width)
	else:
		text_on_screen(800,845,keys,21,Color(WHITE,alpha))

## Data-only entry point for a chapter without the office's title and
## round objects. Optional keys are documented next to the staged candidate.
## A chapter supplies only the real action and key it has already selected.
## No action or map key is invented here.
func present_live(state:Dictionary) -> void:
	if state==_live: return
	_live=state.duplicate(true)
	queue_redraw()

func _draw() -> void:
	if _live.is_empty(): return
	_update_canvas_geometry()
	sheet()
	var heading:=String(_live.get("heading",""))
	if not heading.is_empty():
		text_on_screen(40,60,heading,22,_live.get("heading_color",Color("a8e4d4")),0.,_hud_heavy())
	var accent:Color=WHITE.lerp(RED,clampf(float(_live.get("alarm",0.)),0.,1.))
	var labels:Array=_live.get("progress_labels",[])
	if not labels.is_empty():
		draw_live_checks(labels,int(_live.get("progress_done",0)),accent)
	var gauge:Vector2=_live.get("hold",Vector2.ZERO)
	if gauge.y>0:
		draw_live_pressure(gauge.x,gauge.y,bool(_live.get("hold_warning",false)))
	var objective:=String(_live.get("objective",""))
	if not objective.is_empty():
		draw_live_objective(objective,_hud_heavy())
	if bool(_live.get("crouched",false)):
		draw_live_crouch(String(_live.get("crouch_text","潜行")))
	var energy:=float(_live.get("stamina",1.))
	if energy<.98:
		draw_live_stamina(clampf(energy,0.,1.),accent)
	if bool(_live.get("reticle",false)):
		draw_live_reticle()
		var hotkey:=String(_live.get("action_key",""))
		if not hotkey.is_empty():
			draw_live_prompt(String(_live.get("action","")),hotkey,bool(_live.get("prompt_low",false)))
	var notice:=String(_live.get("notice",""))
	if not notice.is_empty():
		draw_live_notice(notice,_hud_heavy())
	var controls:=String(_live.get("controls",""))
	if not controls.is_empty():
		draw_live_controls(controls,clampf(float(_live.get("controls_alpha",1.)),0.,1.),1480.)

# Shared control strip. Only the round scenes have a map.
static func control_line(on:bool,en:bool,has_map:=false,extra:="",view_key:="V") -> String:
	var keys:=["WASD  Move","Shift  Run","Ctrl  Sneak","Space  Jump","E  Use","F  Torch",view_key+"  View"] if en else ["WASD  移动","Shift  奔跑","Ctrl  潜行","空格  跳跃","E  互动","F  手电",view_key+"  视角"]
	if has_map: keys.append("Tab  Map" if en else "Tab  地图")
	if extra!="":keys.append(extra)
	keys.append(("H  Hide hints" if on else "H  Show hints") if en else ("H  关闭提示" if on else "H  开启提示"))
	keys.append("Esc  Menu" if en else "Esc  菜单")
	return "     ".join(keys)

var guide_on:=false
var guide_touched:=false
var preview_age:=0.
func toggle_guide() -> void:
	guide_touched=true
	guide_on=not guide_on

func mount_preview(room:Node) -> void:
	var layer:=CanvasLayer.new()
	room.add_child(layer)
	layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# Chapters retain ownership of context, pause, inspection and ending copy.
func preview(title:Label,detail:Label,status:Label,modal:bool,en:bool,pad:bool,visor:=false) -> void:
	for line in [title,detail,status]:
		if line!=null:line.self_modulate.a=1. if modal else 0.
	if modal:
		present_live({})
		return
	preview_age+=get_physics_process_delta_time()
	var alpha:=1. if guide_on else (0. if guide_touched else clampf(9.-preview_age,0.,1.))
	var keys:=""
	if alpha>0. and not pad:
		keys=control_line(guide_on,en,false,("V  Viewer" if en else "V  显温器") if visor else "","B" if visor else "V")
	var tip:=detail.text
	# Keep interaction, timed and hazard feedback available with help off.
	var context:=not tip.is_empty() and (tip.contains("E ") or tip.contains("E　") or tip.contains("按") or tip.contains("秒") or tip.contains("!") or tip.contains("！"))
	present_live({"heading":status.text if status!=null else "","objective":title.text,
		"notice":tip if guide_on or pad or context or alpha>0. else "",
		"controls":keys,"controls_alpha":alpha})
