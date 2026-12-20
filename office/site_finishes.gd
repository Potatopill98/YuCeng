extends RefCounted
## Static hardware, local to its owning fixture. One batch per primitive shape.
## No world registration, physics, input or logic callbacks.
const Surface = preload("res://office/site_surface.gdshader")
const Wear = preload("res://runout/breach/assets/textures/rusty_metal_02/rough.jpg")
const INK := "202929"
const BRASS := "be9457"
const EDGE := "697875"
const PAPER := "d8c599"
const PAINT := "355752"
const OXIDE := "803e2c"
const METAL := Color(.38,.63,0)
const ENAMEL := Color(.33,.18,0)
const MATTE := Color(.74,.0,0)
const INLAY := Color(.45,.25,.28)

var anchor: Node3D
var parts := {}
var pose := Transform3D.IDENTITY
var paint := ShaderMaterial.new()
var cube := BoxMesh.new()
var rail := CylinderMesh.new()
var dome := SphereMesh.new()
var casting: Mesh

func _init(site, parent:Node3D, title:String):
	anchor=Node3D.new()
	anchor.name=title
	parent.add_child(anchor)
	paint.shader=Surface
	paint.set_shader_parameter("wear",Wear)
	rail.radial_segments=16
	rail.rings=1
	dome.radial_segments=16
	dome.rings=9
	# Keep the profile of the original office's bakelite mouldings.
	var props=preload("res://office/props.gd").new()
	props.g=site
	var sample=props.mould(anchor,Vector3.ZERO,Vector3.ONE,INK,.074)
	casting=sample.mesh
	sample.free()

# Instanced wire, brackets and screws occupy only a handful of pixels.
# Keep more sides for the foreground water flanges and full-size pipe sleeves.
func fine_hardware():
	rail.radial_segments=8
	rail.rings=0

func origin(p:Vector3, yaw:=0.0):
	pose=Transform3D(Basis(Vector3.UP,yaw),p)

func part(mesh:Mesh, at:Vector3, dim:Vector3, tint:String, surface:Color, orient:Basis):
	if not parts.has(mesh):parts[mesh]=[]
	parts[mesh].append([pose * Transform3D(orient.scaled_local(dim),at), Color(tint).srgb_to_linear(),surface])

func box(at:Vector3,dim:Vector3,tint:=INK,surface:=ENAMEL,rot:=Vector3.ZERO,rounded:=false):
	part(casting if rounded else cube,at,dim,tint,surface,Basis.from_euler(rot))

func oval(at:Vector3,dim:Vector3,tint:String,surface:=ENAMEL,rot:=Vector3.ZERO):
	part(dome,at,dim,tint,surface,Basis.from_euler(rot))

func rod(a:Vector3,b:Vector3,r:float,tint:=EDGE,surface:=METAL):
	var d:=b-a
	if d.length_squared()<0.0000001:return
	part(rail,(a+b)*.5,Vector3(r*2.,d.length()*.5,r*2.),tint,surface,Basis(Quaternion(Vector3.UP,d.normalized())))

func cable(points:Array,r:float,tint:=INK,surface:=ENAMEL):
	for i in range(1,points.size()):rod(points[i-1],points[i],r,tint,surface)

func bolt(p:Vector3,r:=.013):
	rod(p,p+Vector3.BACK*r*.6,r,BRASS)
	box(p+Vector3.BACK*r*.64,Vector3(r*1.27,r*.21,.0015),INK,MATTE,Vector3(0,0,.48))

func binder(p:Vector3,w:float,h:float,d:float,tint:String):
	box(p,Vector3(w-.012,h,d-.01),PAPER,MATTE)
	for s in [-1,1]:
		box(p+Vector3.UP*h*.5*s,Vector3(w,.008,d),tint,MATTE)
	box(p+Vector3.BACK*d*.5,Vector3(w,h+.004,.014),tint,MATTE,Vector3.ZERO,true)
	box(p+Vector3(0,0,d*.5+.008),Vector3(w*.56,h*.57,.003),PAPER,MATTE)
	for s in [-1,1]:
		box(p+Vector3(w*.38*s,0,d*.5+.008),Vector3(.012,h,.003),BRASS,METAL)

func bake(distance:=17.0):
	for mesh in parts:
		var rows:Array=parts[mesh]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_color(i,rows[i][1])
			mm.set_instance_custom_data(i,rows[i][2])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=paint
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=distance
		node.visibility_range_end_margin=1.
		anchor.add_child(node)
	parts.clear()
