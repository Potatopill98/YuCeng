extends SceneTree
## Manual bake, never loaded by the playable scene.
const SetMaker=preload("res://servicelead/vault.gd")
var count:=0

func _initialize()->void:call_deferred("write")

func own(n:Node,top:Node)->void:
	for child in n.get_children():
		child.owner=top
		own(child,top)

func seal(parent:Node3D,bodies:Array,base:Mesh,emissive:bool)->void:
	if bodies.is_empty():return
	var packed:=PackedFloat32Array()
	packed.resize(bodies.size()*16)
	var i:=0
	for pair in bodies:
		var xform:Transform3D=pair[0]
		var tint:Color=pair[1]
		for axis in 3:
			packed[i]=xform.basis.x[axis]
			packed[i+1]=xform.basis.y[axis]
			packed[i+2]=xform.basis.z[axis]
			packed[i+3]=xform.origin[axis]
			i+=4
		for lane in 4:
			packed[i]=tint[lane]
			i+=1
	var instances:=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_colors=true
	instances.mesh=base
	instances.instance_count=bodies.size()
	var vis:=MultiMeshInstance3D.new()
	vis.multimesh=instances
	vis.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.set_meta("stock",packed)
	vis.set_meta("emissive",emissive)
	parent.add_child(vis)
	count+=1

func write()->void:
	var town:=SetMaker.new()
	var host:=Node3D.new()
	root.add_child(host)
	town.start(host,ImageTexture.create_from_image(Image.create(8,8,false,Image.FORMAT_RGBA8)))
	town.tube_mesh.radial_segments=36
	town.layout()
	# Explicit rows survive a headless/dummy graphics backend, even when a
	# MultiMesh readback does not. One GPU upload per group on scene entry.
	for parent:Node3D in town.bins:
		for idx in 2:seal(parent,town.bins[parent][idx],town.unit,idx>0)
	# Thirty-six facets on the rolling columns; ten on tiny fasteners.
	var fine:=town.tube_mesh.duplicate() as CylinderMesh
	fine.radial_segments=10
	for parent:Node3D in town.pipes:
		var fat:Array=[]
		var slim:Array=[]
		for pair in town.pipes[parent]:
			var transform0:Transform3D=pair[0]
			if transform0.basis.x.length()>=.313:fat.append(pair)
			else:slim.append(pair)
		seal(parent,fat,town.tube_mesh,false)
		seal(parent,slim,fine,false)
	
	for node:Node3D in town.windows:
		seal(node,town.windows[node],town.window_mesh,false)
		node.get_child(-1).set_meta('pane',true)
	town.site.name='LeadVault'
	for item in town.texts:item[0].set_meta("sign",[item[1],item[2],item[3]])
	own(town.site,town.site)
	town.site.set_meta("joints",town.names)
	town.site.set_meta("layout",[town.box_count,town.cylinders,count,town.colliders,town.texts.size(),town.glass_count,town.bulbs,town.ribs])
	var scene:=PackedScene.new()
	if scene.pack(town.site)!=OK:quit(1);return
	var err:=ResourceSaver.save(scene,"res://servicelead/vault.scn",ResourceSaver.FLAG_COMPRESS)
	print("SL_BAKE ",town.site.get_meta("layout")," saved ",err)
	quit(int(err!=OK))




