extends SceneTree
## Offline build for a scene made of shared box and pipe batches. Rerun only
## after editing venue.gd or the seat geometry. Dynamic parts are separate.
const Stage:=preload("res://ghostlamp/venue.gd")
func _initialize()->void:call_deferred("bake")

func bind_to(parent:Node,scene:Node)->void:
	for child in parent.get_children():
		child.owner=scene
		if child is MultiMeshInstance3D:
			child.set_meta("fullbright",child.material_override is StandardMaterial3D)
			child.material_override=null
		bind_to(child,scene)

func frozen(parent:Node3D,items:Array,mesh:Mesh,fullbright:bool)->void:
	if items.is_empty():return
	var packed:=PackedFloat32Array()
	packed.resize(items.size()*16)
	var i:=0
	for item in items:
		var t:Transform3D=item[0]
		var c:Color=item[1]
		for lane in 3:
			packed[i]=t.basis.x[lane]
			packed[i+1]=t.basis.y[lane]
			packed[i+2]=t.basis.z[lane]
			packed[i+3]=t.origin[lane]
			i+=4
		for lane in 4:
			packed[i]=c[lane]
			i+=1
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=items.size()
	var b:=MultiMeshInstance3D.new()
	b.multimesh=mm
	b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.set_meta("instances",packed)
	if fullbright:b.material_override=StandardMaterial3D.new()
	parent.add_child(b)
	count+=1

var count:=0
func bake()->void:
	var world:=Stage.new()
	var host:=Node3D.new()
	root.add_child(host)
	world.start(host,ImageTexture.create_from_image(Image.create(8,8,false,Image.FORMAT_RGBA8)))
	world.venue()
	# Dummy/headless rendering cannot read back MultiMesh.buffer. Store explicit
	# transform rows and colours so the packed resource is renderer-independent.
	for body:Node3D in world.bins:
		for n in 2:frozen(body,world.bins[body][n],world.unit,n>0)
	for body:Node3D in world.pipes:frozen(body,world.pipes[body],world.tube_mesh,false)
	world.batches=count
	world.site.name="CountyTheatre"
	for m in world.texts:
		m[0].set_meta("lettering",[m[1],m[2],m[3]])
	bind_to(world.site,world.site)
	world.site.set_meta("stats",[world.box_count,world.cylinders,world.batches,world.colliders])
	var pack:=PackedScene.new()
	if pack.pack(world.site)!=OK:quit(1);return
	var r:=ResourceSaver.save(pack,"res://ghostlamp/house.scn",ResourceSaver.FLAG_COMPRESS)
	print("HOUSE ",world.site.get_meta("stats")," fixed signs ",world.texts.size()," saved ",r)
	quit(1 if r!=OK else 0)
