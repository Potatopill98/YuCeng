extends Node
## The original project enables canvas MSAA and FXAA together.
## Set the chapter-local native/low pair without modifying project.godot.
var frame:Viewport
var native_scale:=1.
var native_msaa:=Viewport.MSAA_DISABLED
var applying:=false
var low:=false
var restore_count:=0

func open(v:Viewport,enter_low:bool)->void:
	frame=v
	native_scale=frame.scaling_3d_scale
	native_msaa=frame.msaa_2d
	v.size_changed.connect(_resized)
	select(enter_low)

func calc()->float:
	var y:=maxf(1.,float(frame.size.y) if frame is Window else frame.get_visible_rect().size.y)
	return clampf(native_scale*clampf(421./y,.711,.78),.25,2.)

func _resized()->void:
	if low:_apply(calc(),false)

func select(yes:bool)->void:
	low=yes
	if low:_apply(calc(),false)
	else:_apply(native_scale,true)

func _apply(want:float,restoring:bool)->void:
	if not is_instance_valid(frame):return
	var method:=RenderingServer.get_current_rendering_method()
	if method=="gl_compatibility":return
	if method=="forward_plus" and want<.9999 and frame.msaa_2d!=Viewport.MSAA_DISABLED:
		frame.msaa_2d=Viewport.MSAA_DISABLED
	if not is_equal_approx(frame.scaling_3d_scale,want):
		frame.scaling_3d_scale=want
	# Restore native scale first. FXAA, TAA and 3D MSAA are not changed.
	if method=="forward_plus":
		var aa:=Viewport.MSAA_DISABLED if want<.9999 and not restoring else native_msaa
		if frame.msaa_2d!=aa:frame.msaa_2d=aa
	applying=not restoring

func restore()->void:
	if not applying:return
	_apply(native_scale,true)
	restore_count+=1

func _exit_tree()->void:restore()
