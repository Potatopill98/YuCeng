extends RefCounted
const Sculpture=preload("res://courtyard/vigil.res")
var textile=ShaderMaterial.new()

func _init(fill:=.15):
	textile.shader=preload("res://courtyard/winding.gdshader")
	textile.set_shader_parameter("wear",preload("res://runout/breach/assets/textures/rusty_metal_02/rough.jpg"))
	textile.set_shader_parameter("stain",preload("res://runout/breach/assets/textures/dirty_concrete/diff.jpg"))
	textile.set_shader_parameter("fill",fill)

func piece(parent:Node3D,key:String,at:=Vector3.ZERO)->MeshInstance3D:
	var part=MeshInstance3D.new()
	part.name=key
	part.mesh=Sculpture.get_meta(key)
	part.material_override=textile
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin=.26
	parent.add_child(part)
	part.position=at
	return part
