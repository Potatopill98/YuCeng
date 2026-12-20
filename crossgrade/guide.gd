extends Control
## Reduced-motion transfer diagram. Fixed geometry and a single slow marker.
const R:=preload("res://crossgrade/arc.gd")
var distance:=-1000.
const CYAN:=Color("#91c7c3")
const HONEY:=Color("#e7bc7f")
const LINE:=Color("#56686c")
const BONE:=Color("#ebdfc2")

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func update_path(q:float,tint:float,show_path:bool)->void:
	visible=show_path
	if not show_path:return
	modulate.a=tint
	var place:=snappedf(q,.012)
	if distance!=place:
		distance=place
		queue_redraw()

func trace(q:float)->Vector2:
	var point:=R.foot(q,.0)
	return Vector2(point.x-1.632,1.562-point.y)*53.

func _draw()->void:
	var v:=trace(-R.LIMIT)
	for i in range(1,73):
		var q:=lerpf(-R.LIMIT,R.ARC+R.LIMIT,i/72.)
		var p:=trace(q)
		draw_line(v,p,LINE,7.,true)
		v=p
	for i in 17:
		var q:=R.ARC*i/16.
		var up:=R.pose(q).y
		var p:=trace(q)
		var skew:=Vector2(-up.x,up.y)
		draw_line(p+skew*8.,p+skew*(22. if i%4==0 else 14.),LINE,2.,true)
	for i in 2:
		var p:=trace(R.ARC+R.DOCK if i else -R.DOCK)
		var color0:=HONEY if i else CYAN
		draw_circle(p,10.,color0,true,-1.,true)
		draw_string(ThemeDB.fallback_font,p+Vector2(27.,11.) if i else p+Vector2(-48.,11.),"B" if i else "A",HORIZONTAL_ALIGNMENT_LEFT,-1.,31,color0)
	var m:=trace(distance)
	draw_circle(m,15.,BONE,false,3.,true)
	draw_circle(m,6.5,BONE,true,-1.,true)
