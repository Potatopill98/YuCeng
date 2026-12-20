extends SceneTree
## Confirm every instance payload survives packing even with the dummy renderer.
func _initialize()->void:
	var main:=preload("res://ghostlamp/house.scn").instantiate()
	var stats:Array=main.get_meta("stats")
	var expected:int=16*(stats[0]+stats[1])
	var batches:=main.find_children("*","MultiMeshInstance3D",true,false)
	var sum:=0
	var ok:bool=batches.size()==stats[2] and expected>0
	for m in batches:
		var b:MultiMesh=m.multimesh
		var data:PackedFloat32Array=m.get_meta("instances")
		print("archive ",b.instance_count," packed=",data.size()," color=",b.use_colors)
		ok=ok and b.use_colors and data.size()==b.instance_count*16
		for n in data:
			if not is_finite(n):ok=false
		sum+=data.size()
	main.free()
	print("GHOSTLAMP_ARCHIVE ",sum," / ",expected," floats, ",batches.size()," batches")
	quit(0 if ok and sum==expected else 1)
