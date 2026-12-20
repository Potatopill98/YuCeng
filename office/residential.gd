extends RefCounted
## Authored elevations, no navigation, collision, real-time lamps or transparency.
const Block=preload("res://office/residential.res")
var group=Node3D.new()
var mat=ShaderMaterial.new()

func _init(parent:Node3D,night:=1.):
	group.name="Residential"
	parent.add_child(group)
	mat.shader=preload("res://office/facade.gdshader")
	mat.set_shader_parameter("render_coat",preload("res://runout/breach/assets/textures/dirty_concrete/diff.jpg"))
	mat.set_shader_parameter("grime",preload("res://runout/breach/assets/textures/rusty_metal_02/rough.jpg"))
	mat.set_shader_parameter("night",night)

func place(key:String,x:float,z:float,yaw:float,y:=0.):
	var building=MeshInstance3D.new()
	building.mesh=Block.get_meta(key)
	building.material_override=mat
	building.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(building)
	building.position=Vector3(x,y,z)
	building.rotation.y=yaw

func courtyard():
	place("tiled",-21,-31,.07)
	place("workers",0,-38,0.)
	place("walkup",22,-28,-.06)
	place("stairwell",38,-17,-PI*.5)
	place("walkup",31,1,-PI*.5)
	place("tiled",35,22,-PI*.5)
	place("workers",17,31,PI)
	place("stairwell",2,40,PI)
	place("walkup",-15,30,PI)
	place("tiled",-34,22,PI*.5)
	place("workers",-30,2,PI*.5)
	place("walkup",-38,-18,PI*.5)

func campus():
	place("walkup",-2,36,PI+.063)
	place("tiled",-24,40,PI-.06)
	place("workers",24,31,PI-.085)
	place("stairwell",12,51,PI-.07)
	place("stairwell",-13,60,PI)
	place("walkup",-44,19,PI*.5)
	place("stairwell",-37,1,PI*.5)
	place("tiled",42,12,-PI*.5)
	place("workers",38,-8,-PI*.5)
	place("workers",1,-32,0.)
	place("walkup",24,-29,0.)
	place("stairwell",-18,-38,0.)
