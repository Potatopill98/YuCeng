extends SceneTree
## Re-open stored geometry and mono samples, not the offline generators. A
## headless MultiMesh has no reliable GPU buffer readback. Check its stored
## payload and UV2 weights instead. Optional --pixels reads existing frames.
const F=preload("res://roofline/foley.gd")
var counted:=0
var failed:=0

func verify(ok:bool,what:String)->void:
	counted+=1
	if not ok:
		failed+=1
		print("FAIL ",what)

func geometry()->void:
	var root3d:=preload("res://roofline/ward.scn").instantiate()
	var info:Array=root3d.get_meta("layout")
	var items:=root3d.find_children("*","MultiMeshInstance3D",true,false)
	verify(items.size()==info[2]+2,"two extra garment batches")
	var xyz:=0
	var coats:=0
	var faces:=0
	for vis:MultiMeshInstance3D in items:
		var pack:=vis.multimesh
		var n:=pack.instance_count
		verify(n>0 and pack.mesh!=null and vis.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"meshes loaded, no forced shadows")
		if vis.has_meta("stock"):
			var payload:PackedFloat32Array=vis.get_meta("stock")
			var valid:=true
			for value in payload:
				if not is_finite(value):
					valid=false
					break
			verify(valid and pack.use_colors and payload.size()==16*n,"finite transforms and colours")
			xyz+=payload.size()
		else:
			var poses:Array=vis.get_meta("coats")
			verify(poses.size()==n and (n==1 if vis.name=="Near" else n==42),"near and distant garments present")
			var geo:=pack.mesh.surface_get_arrays(0)
			var points:PackedVector3Array=geo[Mesh.ARRAY_VERTEX]
			var uv:PackedVector2Array=geo[Mesh.ARRAY_TEX_UV2]
			var topology:PackedInt32Array=geo[Mesh.ARRAY_INDEX]
			var moving:=0
			var valid:=points.size()==uv.size() and topology.size()%3==0
			for j in points.size():
				if not points[j].is_finite() or uv[j].x not in [0.,1.]:valid=false
				if uv[j].x>.5:moving+=1
			for j in topology:
				if j<0 or j>=points.size():valid=false
			verify(valid and moving>60 and moving<points.size()/2,"indexed pattern and sleeve weights")
			coats+=n
			faces+=n*(topology.size()/3)
	verify(xyz==16*(info[0]+info[1]) and faces==info[6] and coats==info[5],"stored instance and face totals")
	var hits:=root3d.find_children("*","CollisionShape3D",true,false)
	verify(hits.size()==info[3],"complete collision inventory")
	for item:CollisionShape3D in hits:
		var s:=item.shape
		if s is BoxShape3D:
			verify(s.size.is_finite() and minf(s.size.x,minf(s.size.y,s.size.z))>.0,"solid box")
		elif s is CylinderShape3D:verify(s.height>.0 and s.radius>.0,"solid tank")
		else:verify(false,"unexpected collider")
	var signs:=root3d.find_children("*","Label3D",true,false)
	verify(signs.size()==info[4],"all sign faces counted")
	for label:Label3D in signs:
		var pair:Array=label.get_meta("sign")
		verify(pair.size()==3 and pair[2]>.0 and not pair[0].is_empty() and not pair[1].is_empty(),"both sign languages")
	print("GEOMETRY payload=",xyz," batches=",items.size()," contacts=",hits.size()," garments=",coats," garment_faces=",faces," signs=",signs.size())
	root3d.free()

func sound()->void:
	var samples:=0
	var maximum:=0
	var seam:=0
	for j in F.FILES.size():
		var clip:AudioStreamWAV=F.FILES[j]
		verify(clip.mix_rate==22050 and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS,"mono sample format")
		var bytes:=clip.data
		var n:=bytes.size()/2
		var peak:=0
		for i in n:peak=maxi(peak,absi(bytes.decode_s16(2*i)))
		var jump:=absi(bytes.decode_s16(0)-bytes.decode_s16((n-1)*2))
		if j==0:
			seam=jump
			verify(clip.loop_end==n and clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and seam<3500,"continuous motor loop")
		else:verify(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and jump<4,"one-shot fades")
		verify(peak>5800 and peak<32000,"non-empty with headroom")
		samples+=n
		maximum=maxi(peak,maximum)
	print("AUDIO mono=",F.FILES.size()," samples=",samples," peak_abs=",maximum," loop_jump=",seam)

func changed(a:Image,b:Image,rect:Rect2i)->int:
	var n:=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if maxf(absf(d.r),maxf(absf(d.g),absf(d.b)))>=.241:n+=1
	return n

func pixels()->void:
	var stash:=OS.get_environment("ROOFLINE_QA").path_join("low-outer")
	var rgb:Array[Image]=[]
	for k in ["I","J","K"]:
		var img:=Image.load_from_file(stash.path_join(k+".png"))
		if img==null or img.get_size()!=Vector2i(820,540):
			verify(false,"missing 820x540 control frame")
			return
		rgb.append(img)
	# Fixed native-image regions: lower near cuff, first-row silhouettes
	# to its right, and interiors of the linen and meter control surfaces.
	var front:=Rect2i(366,241,33,59)
	var back:=Rect2i(405,252,349,50)
	var fixed:=Rect2i(493,207,48,39)
	var meter:=Rect2i(137,272,70,26)
	for j in 2:
		var a:=rgb[j]
		var b:=rgb[j+1]
		var near:=changed(a,b,front)
		var far:=changed(a,b,back)
		var towel:=changed(a,b,fixed)
		var gauge:=changed(a,b,meter)
		print("PIXELS ",["I/J","J/K"][j]," near=",near," opposite=",far," towel=",towel," gauge=",gauge)
		if j==0:verify(near>350 and far<27,"left sleeve only at first")
		else:verify(near<12 and far>350,"separate visible motion of opposite sleeves")
		verify(gauge<10 and towel<12,"fixed cup readout and linen")

func _initialize()->void:
	geometry()
	sound()
	if OS.get_cmdline_user_args().has("--pixels"):pixels()
	print("ROOFLINE_ARCHIVE ",counted," checks, ",failed," failures")
	quit(int(failed>0))
