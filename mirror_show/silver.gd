extends Node
# One reflection bounce. Main view sees layers 1, 2 (silver) and 8 (hands).
# Reflections see the set, body (4) or understudy (16), plus local-only
# performance layers assigned to individual panes. Never add a second bounce.
var illusions=preload("res://mirror_show/illusions.gd").new()
const SIZE=Vector2(3.06,2.72)
const MAX_VIEWS=5
var panes=[]
var slots=[]
var capacity=MAX_VIEWS

func configure(low):
	capacity=3 if low else MAX_VIEWS
	for i in MAX_VIEWS:
		var view=SubViewport.new()
		view.size=Vector2i(288,256) if low else Vector2i(540,480)
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view.positional_shadow_atlas_size=0
		view.msaa_2d=Viewport.MSAA_DISABLED
		add_child(view)
		var cam=Camera3D.new()
		view.add_child(cam)
		cam.current=true
		slots.append([view,cam])

func add_pane(parent,grain,star):
	var pane=MeshInstance3D.new()
	pane.mesh=QuadMesh.new()
	pane.mesh.size=SIZE
	pane.position.y=1.495
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.layers=2
	parent.add_child(pane)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://mirror_show/glass.gdshader")
	mat.set_shader_parameter("grain",grain)
	pane.material_override=mat
	# Opaque backing visible in other mirrors. Never sample a render target
	# that is being written, even for two facing panes.
	var backing=MeshInstance3D.new()
	backing.mesh=pane.mesh
	backing.position=pane.position
	backing.layers=32
	backing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backing.material_override=mat.duplicate()
	parent.add_child(backing)
	var item={"node":pane,"back":backing,"mat":mat,"star":star,"live":false,"rank":0.}
	panes.append(item)
	return item

func update(eye,impostor):
	var origin=eye.global_position
	var forward=-eye.global_basis.z
	var candidates=[]
	for p in panes:
		if p.live:
			p.mat.set_shader_parameter("live",false)
			p.live=false
		if not p.node.visible:continue
		var delta=p.node.global_position-origin
		var range2=delta.length_squared()
		if range2>210. or delta.dot(forward)<-1.9:continue
		var d=absf(delta.dot(p.node.global_basis.z))
		if d<.036:continue
		var facing=delta.normalized().dot(forward)
		if facing<.36 and range2>11.:continue
		p.rank=(.24+maxf(facing,0.))*d/(.66+range2)**1.5
		if p.star and facing>.6 and range2<12.:p.rank+=2.
		candidates.append(p)
	candidates.sort_custom(func(a,b):return a.rank>b.rank)
	for i in MAX_VIEWS:
		var view=slots[i][0]
		if i>=mini(capacity,candidates.size()):
			view.render_target_update_mode=SubViewport.UPDATE_DISABLED
			continue
		var p=candidates[i]
		var center=p.node.global_position
		var n=p.node.global_basis.z
		if n.dot(origin-center)<0.:
			p.node.rotation.y+=PI
			n=-n
		var depth=(origin-center).dot(n)
		var cam=slots[i][1]
		cam.cull_mask=1|32|(16 if p==impostor else illusions.body_mask(p))
		cam.global_transform=Transform3D(Basis.looking_at(n,Vector3.UP),origin-n*2.*depth)
		var local=cam.to_local(center)
		# Off-axis frustum: the pane itself is the near clipping rectangle.
		var scale_near=(depth+.033)/depth
		cam.set_frustum(SIZE.y*scale_near,Vector2(local.x,local.y)*scale_near,depth+.033,depth+32.)
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		p.mat.set_shader_parameter("view",view.get_texture())
		p.mat.set_shader_parameter("live",true)
		p.live=true
