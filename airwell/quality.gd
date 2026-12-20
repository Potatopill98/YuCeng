extends Node
## Chapter-local preview setting. No process-global config or player save writes.
var frame:Viewport
var previous:Dictionary={}
var low:=false

func connect_view(v:Viewport, start_low:bool)->void:
	frame=v
	previous={
		"scale":v.scaling_3d_scale,
		"mode":v.scaling_3d_mode,
		"msaa2d":v.msaa_2d,
		"msaa3d":v.msaa_3d,
		"screen_aa":v.screen_space_aa,
		"taa":v.use_taa,
	}
	v.size_changed.connect(_on_viewport_size)
	if start_low:select_low(true)

func _on_viewport_size()->void:
	if low:frame.scaling_3d_scale=current_low_scale()

func current_low_scale()->float:
	# 0.68 per axis on desktop; protect fine wall labels on small screens.
	var height:=maxf(1.0,float(frame.size.y) if frame is Window else frame.get_visible_rect().size.y)
	return clampf(420.0/height,.68,1.0)

func select_low(status:bool)->void:
	if not is_instance_valid(frame) or status==low:return
	low=status
	if low:
		# Disable multisampling before undersampling, avoiding mismatched buffers in this Godot version.
		frame.msaa_2d=Viewport.MSAA_DISABLED
		frame.msaa_3d=Viewport.MSAA_DISABLED
		frame.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
		frame.use_taa=false
		frame.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
		frame.scaling_3d_scale=current_low_scale()
	else:
		_restore()

func _restore()->void:
	if not is_instance_valid(frame) or previous.is_empty():return
	frame.scaling_3d_scale=previous.scale
	frame.scaling_3d_mode=previous.mode
	frame.screen_space_aa=previous.screen_aa
	frame.use_taa=previous.taa
	frame.msaa_3d=previous.msaa3d
	frame.msaa_2d=previous.msaa2d

func _exit_tree()->void:
	if low:
		low=false
		_restore()