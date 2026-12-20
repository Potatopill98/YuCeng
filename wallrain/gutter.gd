extends RefCounted
## Three visible filaments start on the actual broken seam, strike the water
## in persistent places, and are intercepted by the same moving sheet as rain.
## Two fixed draws for all paths and splash droplets. No water simulation.
const STREAMS=preload("res://wallrain/runnel.gdshader")
const SPRAY=preload("res://wallrain/crown.gdshader")
const HINGE_X:=2.569
const HINGE_Y:=2.892
const WIDTH:=2.737
const ORIGIN:=[Vector3(4.071,2.315,-19.834),Vector3(4.071,2.315,-21.88),Vector3(4.071,1.716,-23.413)]
const HIT:=[Vector3(-1.254,-.107,-21.613),Vector3(.403,-.107,-24.436),Vector3(-1.541,-.107,-25.621)]
const N:=48
var streams:=ShaderMaterial.new()
var spray:=ShaderMaterial.new()
var clip:=Vector3.ONE
var prev:=-1.
var impact:Array[Vector3]=[]

func point(i:int,t:float)->Vector3:
	var origin:Vector3=ORIGIN[i]
	var dst:Vector3=HIT[i]
	return origin+(dst-origin)*Vector3(t,t*t,t)

func intercept(i:int,angle:float)->float:
	# First crossing of the parabolic thread with the finite hinged screen.
	var start:Vector3=ORIGIN[i]
	var extent:Vector3=start-HIT[i]
	var a:=extent.y*cos(angle)
	var b:=-extent.x*sin(angle)
	var c:=(start.x-HINGE_X)*sin(angle)+(HINGE_Y-start.y)*cos(angle)
	var disc:=b*b-4.*a*c
	if disc<=.0:return 1.
	var t:=2.*c/(-b+sqrt(disc))
	if t<0. or t>=1.:return 1.
	var p:=point(i,t)
	if Vector2(HINGE_X-p.x,HINGE_Y-p.y).length()>WIDTH:return 1.
	return t

func build(s,parent:Node3D)->void:
	streams.shader=STREAMS
	spray.shader=SPRAY
	var positions:=PackedVector3Array()
	var dirs:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var vcolors:=PackedColorArray()
	var order:=PackedInt32Array()
	for i in 3:
		impact.append(HIT[i])
		for n in N+1:
			var f:=float(n)/N
			var index:=positions.size()
			for side in 2:
				positions.append(point(i,f))
				dirs.append((point(i,f+.0001)-point(i,f-.0001)).normalized())
				uvs.append(Vector2(f,float(side)))
				vcolors.append(Color(i*.5,.0,.0))
			if n<N:
				order.append_array(PackedInt32Array([index,index+1,index+2,index+2,index+1,index+3]))
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=dirs
	data[Mesh.ARRAY_TEX_UV]=uvs
	data[Mesh.ARRAY_COLOR]=vcolors
	data[Mesh.ARRAY_INDEX]=order
	var water:=ArrayMesh.new()
	water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var filaments:=MeshInstance3D.new()
	filaments.mesh=water
	filaments.material_override=streams
	filaments.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	filaments.extra_cull_margin=.31
	parent.add_child(filaments)
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=QuadMesh.new()
	m.use_custom_data=true
	m.instance_count=3*48
	var rng:=RandomNumberGenerator.new()
	rng.seed=309
	for i in m.instance_count:
		m.set_instance_transform(i,Transform3D.IDENTITY)
		m.set_instance_custom_data(i,Color(i%3,rng.randf(),rng.randf(),rng.randf()))
	var spray_node:MultiMeshInstance3D=s.batch(parent,m,spray)
	spray_node.custom_aabb=AABB(Vector3(-2.481,-.311,-26.231),Vector3(7.321,3.182,7.142))

func sync(clock:float,angle:float)->void:
	if angle!=prev:
		prev=angle
		for i in 3:
			clip[i]=intercept(i,angle)
			impact[i]=point(i,clip[i])
			spray.set_shader_parameter("point_"+str(i),impact[i])
		streams.set_shader_parameter("limit",clip)
	streams.set_shader_parameter("clock",clock)
	spray.set_shader_parameter("clock",clock)
