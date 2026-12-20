extends SceneTree
## Convert offline sculpt arrays to native, compressed meshes. No runtime importer.
func _initialize():
	var input=OS.get_cmdline_user_args()[0]
	var sets={
		"courtyard/ironwork":["bronze","clapper"],
		"courtyard/vigil":["skull","shroud","sleeve","cuff","fingers","winding"],
		"school/plane_tree":["crown"],
		"office/residential":["walkup","tiled","stairwell","workers"]
	}
	for path in sets:
		var bundle=Resource.new()
		for key in sets[path]:
			var raw=FileAccess.open(input.path_join(key+".raw"),FileAccess.READ)
			assert(raw!=null)
			var n=raw.get_32()
			var count=raw.get_32()
			var f=raw.get_buffer(n*40).to_float32_array()
			var v=PackedVector3Array()
			var normals=PackedVector3Array()
			var colors=PackedColorArray()
			for i in range(0,f.size(),10):
				v.append(Vector3(f[i],f[i+1],f[i+2]))
				normals.append(Vector3(f[i+3],f[i+4],f[i+5]).normalized())
				colors.append(Color(f[i+6],f[i+7],f[i+8],f[i+9]))
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=v
			arrays[Mesh.ARRAY_NORMAL]=normals
			arrays[Mesh.ARRAY_COLOR]=colors
			arrays[Mesh.ARRAY_INDEX]=raw.get_buffer(count*4).to_int32_array()
			if key=="crown" or path=="office/residential":
				var uv=PackedVector2Array()
				var k=0
				for j in n:
					uv.append(Vector2(k%2,(k/2)%2))
					if key!="crown" or colors[j].a>.5:k+=1
				arrays[Mesh.ARRAY_TEX_UV]=uv
			var model=ArrayMesh.new()
			model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			model.resource_name=key
			bundle.set_meta(key,model)
		var err=ResourceSaver.save(bundle,"res://"+path+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			quit(1)
			return
	quit()

