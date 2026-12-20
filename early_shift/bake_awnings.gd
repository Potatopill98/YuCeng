extends SceneTree

# Offline, renderer-independent bake. One indexed rigid object and one
# luminous trim per rig, no lights, colliders, viewports or run-time meshing.
const TARGET="res://early_shift/awnings.scn"
var metal=SurfaceTool.new()
var emit=SurfaceTool.new()
var unit=BoxMesh.new().get_mesh_arrays()
var boxes=0

func _initialize():
	var rig=Node3D.new()
	rig.name="遮棚"
	for z in [1,2]:
		metal.begin(Mesh.PRIMITIVE_TRIANGLES)
		emit.begin(Mesh.PRIMITIVE_TRIANGLES)
		if z==1:
			awning(Vector3(-.105,2.16,-5.1),4.48,1.60,1)
		else:
			awning(Vector3(3.30,2.21,-6.14),2.27,3.13,1)
			awning(Vector3(.59,2.22,-7.72),2.89,2.30,2)
		var m=MeshInstance3D.new()
		m.name="B" if z==1 else "C"
		var mesh=ArrayMesh.new()
		for builder in [metal,emit]:
			var mat=StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo=true
			mat.vertex_color_is_srgb=true
			mat.roughness=.79
			if builder==emit:
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			builder.set_material(mat)
			builder.index()
			builder.commit(mesh)
			builder.clear()
		m.mesh=mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(m)
		m.owner=rig
	var scene=PackedScene.new()
	if scene.pack(rig)!=OK or ResourceSaver.save(scene,TARGET,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	rig.free()
	var check=load(TARGET).instantiate()
	var valid=check.get_child_count()==2
	for node in check.get_children():
		valid=valid and node.mesh.get_surface_count()==2 and node.mesh.get_aabb().size.y>.8
	print("SHELTERS baked ",boxes," components / 2 packed meshes / no lights ; verified=",valid)
	check.free()
	quit(0 if valid else 1)

func panel(center,scale,color,glow=false,tilt=0.):
	var s=emit if glow else metal
	var orient=Basis(Vector3.RIGHT,tilt)
	var ink=Color(color)
	for k in unit[Mesh.ARRAY_INDEX]:
		s.set_color(ink)
		s.set_normal(orient*unit[Mesh.ARRAY_NORMAL][k])
		s.add_vertex(center+orient*(unit[Mesh.ARRAY_VERTEX][k]*scale))
	boxes+=1

func awning(origin,w,d,n):
	# Accordion zinc, jade enamel lower rail, frayed edge, station tally.
	var count=ceili(d/.159)
	for i in count:
		var at=origin+Vector3(0.,.06+(i%2)*.018,-.5*d+(i+.5)*d/count)
		panel(at,Vector3(w,.043,d/count+.019),"466c62" if i%2 else "25514d",false,.08 if i%2 else -.08)
	for s in [-1.,1.]:
		panel(origin+Vector3(w*.49*s,.04,0.),Vector3(.063,.127,d+.14),"47362b")
		for a in [-1.,1.]:
			panel(origin+Vector3(w*.47*s,.744,d*.43*a),Vector3(.027,1.47,.027),"97733d")
			panel(origin+Vector3(w*.47*s,.128,d*.43*a),Vector3(.106,.088,.11),"b39359")
	var lip=origin+Vector3(0.,0.,d*.5)
	panel(lip,Vector3(w+.08,.225,.072),"284340")
	panel(lip+Vector3(0.,.085,.045),Vector3(w,.015,.015),"a18858")
	panel(lip+Vector3(0.,-.083,.046),Vector3(w-.096,.032,.021),"90edce",true)
	for side in [-1.,1.]:
		var edge=lip+Vector3(side*(w*.5-.116),-.347,-.026)
		panel(edge,Vector3(.154,.592,.047),"204844")
		for j in 3:
			panel(edge+Vector3(0.,-.201+j*.189,.032),Vector3(.116,.055,.017),"76bd9c",true)
	# The witness remains visible behind narrow alternating louvers.
	for j in 4:
		panel(lip+Vector3(0.,-.176-.103*j,-.046),Vector3(w-.265,.049,.074),"477669" if j%2 else "245651",false,-.35)
	for k in n:
		panel(lip+Vector3((k-(n-1)*.5)*.080,.017,.045),Vector3(.037,.097,.021),"ffca73",true)
