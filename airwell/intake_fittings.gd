extends RefCounted
## Machined parts turn as a single child of the authoritative hinge.
static func _part(parent:Node3D, mesh:Mesh, dye:Color, at:Vector3, spin:Vector3) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=dye
	paint.roughness=.41
	paint.metallic=.37
	node.material_override=paint
	node.mesh=mesh
	node.position=at
	node.rotation=spin
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func _stud(parent:Node3D, radius:float, height:float, at:Vector3, color:Color, edges:int=12) -> void:
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=edges
	mesh.rings=0
	mesh.height=height
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	_part(parent,mesh,color,at,Vector3(PI*.5,0,0))

static func wheel(node:Node3D) -> void:
	var enamel:=Color("#cb4827")
	var rim:=TorusMesh.new()
	rim.inner_radius=.196
	rim.outer_radius=.245
	rim.rings=44
	rim.ring_segments=10
	_part(node,rim,enamel,Vector3(0,0,.031),Vector3(PI*.5,0,0))
	var spoke:=BoxMesh.new()
	spoke.size=Vector3(.436,.029,.032)
	for i in 3:
		_part(node,spoke,Color("#a83822"),Vector3(0,0,.029),Vector3(0,0,PI*i/3.))
	_stud(node,.069,.073,Vector3(0,0,.051),enamel,24)
	_stud(node,.036,.051,Vector3(0,0,.096),Color("#b9a889"),6)
	_stud(node,.017,.138,Vector3(.194,.109,.108),Color("#9e8660"))
	_stud(node,.026,.093,Vector3(.194,.109,.148),Color("#2c302b"))
