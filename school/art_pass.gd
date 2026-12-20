extends RefCounted

# Offline additions for 岭川七中. Art is immutable and shared; no dynamic
# shadow casters, collision, timers, viewports or generated texture work.
static func mount(stage:Node3D,paint:ShaderMaterial):
	if stage.has_node("SchoolPress"): return
	var press=MeshInstance3D.new()
	press.name="SchoolPress"
	press.mesh=load("res://school/art/fixtures.res")
	press.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.set_shader_parameter("floor_contact",load("res://school/art/occlusion.res"))
	stage.add_child(press)
