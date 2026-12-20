extends RefCounted

# Mesh resources are shared. Materials belong to the living actor or to its
# camera close-up, so a catch cannot freeze a second actor mid-animation.
static func material(grain):
	var m=ShaderMaterial.new()
	m.shader=preload("res://office/uniform.gdshader")
	m.set_shader_parameter("grain",grain)
	return m

static func attach(parent,bundle,key,mat):
	var part=MeshInstance3D.new()
	part.name=key
	part.mesh=bundle.get_meta(key)
	part.material_override=mat
	part.extra_cull_margin=.13
	parent.add_child(part)
	return part
