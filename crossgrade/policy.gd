extends Node
## All changes belong to this preview, never to ProjectSettings.
var window:Viewport
var initial_scale:=1.
var initial_samples:=Viewport.MSAA_DISABLED
var low:=false
var owns:=false

func open(v:Viewport,low_tier:bool)->void:
	window=v
	initial_scale=v.scaling_3d_scale
	initial_samples=v.msaa_2d
	owns=true
	window.size_changed.connect(adapt)
	select(low_tier)

func adapt()->void:
	if not owns:return
	var mode:=RenderingServer.get_current_rendering_method()
	if mode=="gl_compatibility":return
	var height:=maxf(1.,float(window.size.y) if window is Window else window.get_visible_rect().size.y)
	var ratio:=initial_scale*clampf(420./height,.707,.785) if low else initial_scale
	# Forward+ can fail to create its canvas framebuffer if scaled while
	# multisampling 2D. FXAA, TAA, 3D samples and scale mode stay intact.
	if mode=="forward_plus" and ratio<.9999:window.msaa_2d=Viewport.MSAA_DISABLED
	if not is_equal_approx(window.scaling_3d_scale,ratio):window.scaling_3d_scale=ratio
	if not low and ratio>=.9999 and mode=="forward_plus":window.msaa_2d=initial_samples

func select(value:bool)->void:
	low=value
	adapt()

func restore()->void:
	if not owns:return
	select(false)
	window.msaa_2d=initial_samples
	owns=false
	if window.size_changed.is_connected(adapt):window.size_changed.disconnect(adapt)

func _exit_tree()->void:restore()
