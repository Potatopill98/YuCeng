extends SceneTree
const L:=preload("res://afterheat/level.gd")
const Hall:=preload("res://afterheat/hall.gd")
const Audio:=preload("res://afterheat/roomtone.gd")
var checks:=0
var errors:=0
var rows:=0
var paints:=[0,0,0,0,0]
var edge_tags:=[0,0,0,0,0]
var sensor_faces:=[0,0,0,0,0]
var lamps_enabled:=[0,0,0,0,0]
var slab_count:=0
var classes:=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]

func grade(a:float)->int:
	if a>.637 and a<.69:return 0 if a<.663 else 1
	if a>.704 and a<.746:return 2 if a<.718 else (3 if a<.733 else 4)
	if absf(a-.8)<.003:return 15
	if a>.773 and a<.843:return 5 if a<.788 else (6 if a<.801 else (7 if a<.814 else (8 if a<.828 else 9)))
	if a>.913 and a<.92:return 10
	if a>=.925:return 11 if a<.936 else (12 if a<.957 else (13 if a<.979 else 14))
	return -1

func ck(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if errors<12:print("FAIL ",what)
	errors+=1
func _initialize()->void:call_deferred("run")
func run()->void:
	var map:=Hall.STOCK.instantiate() as StaticBody3D
	if not map:quit(2);return
	root.add_child(map)
	var stats:Array=map.get_meta("layout")
	var joints:Array=map.get_meta("joints")
	var meshes:=map.find_children("*","MultiMeshInstance3D",true,false)
	var bodies:=map.find_children("*","CollisionShape3D",true,false)
	var lamps:=map.find_children("*","OmniLight3D",true,false)
	ck(stats[3]==bodies.size() and stats[2]==meshes.size() and stats[8]==lamps.size(),"packed inventory")
	ck(stats[2]<=32 and stats[3]<=90 and stats[8]<=15 and stats[5]==12 and stats[6]==5 and stats[7]==32,"render and collision budget")
	ck(joints.size()==18,"five gates, five bars, three pads/flags, receiver, viewer")
	for tag:String in joints:ck(map.find_children(tag,"Node",true,false).size()==1,"joint "+tag)
	for m:MultiMeshInstance3D in meshes:
		var mm:=m.multimesh
		var buf:PackedFloat32Array=m.get_meta("stock")
		ck(buf.size()==mm.instance_count*16 and mm.instance_count>0,"instance rows")
		rows+=mm.instance_count
		for i in mm.instance_count:
			var valid:=true
			for lane in 16:
				if not is_finite(buf[i*16+lane]):valid=false
			ck(valid,"finite")
			var k:=16*i
			var dim:=Vector3(buf[k],buf[k+4],buf[k+8]).length()
			ck(dim>.001 and dim<49.,"sane transform")
			# Count everything a shader branch will actually light, not just
			# the known-good numeric tags. Round to 8-bit as a stricter case.
			var raw:=buf[k+15]
			var a:=roundf(raw*255.)/255.
			var cls:=grade(raw)
			if cls>=0:classes[cls]+=1
			ck(cls==grade(a) and cls==grade(floorf(raw*255.)/255.),"actual and compact tag "+str(raw))
			if a>.637 and a<.69:sensor_faces[0 if a<.663 else 1]+=1
			if a>.704 and a<.746:sensor_faces[2 if a<.718 else (3 if a<.733 else 4)]+=1
			if a>.773 and a<.843 and absf(a-.800)>=.003:
				lamps_enabled[0 if a<.788 else (1 if a<.801 else (2 if a<.814 else (3 if a<.828 else 4)))]+=1
			for idx in 5:
				if absf(buf[k+15]-float([.646,.681,.71,.725,.74][idx]))<.0007:paints[idx]+=1
				if absf(buf[k+15]-(.782+.013*idx))<.0005:edge_tags[idx]+=1
		ck(m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no extra shadow")
	ck(rows==stats[0]+stats[1],"row count")
	ck(paints==[4,2,1,1,1],"sample, three pad signatures, two strips, three individual active keys")
	ck(classes.slice(0,15)==[4,2,1,1,1,2,2,2,2,2,10,12,0,5,18],"all dynamic, lamp and viewer ranges")
	ck(sensor_faces==paints,"only real contacts glow: "+str(sensor_faces))
	ck(lamps_enabled==edge_tags,"only doorpost strips glow: "+str(lamps_enabled))
	ck(edge_tags==[2,2,2,2,2],"two strips per shutter, distinct from stock .800")
	for c:CollisionShape3D in bodies:
		ck(c.shape is BoxShape3D and not c.disabled,"active physical box")
		if absf(c.position.y+.19)<.00001 and is_equal_approx(c.shape.size.y,.38):
			slab_count+=1
			ck(is_equal_approx(c.shape.size.x,4.51) and c.shape.size.z<6.79,"compact contact box")
	ck(slab_count==21,"same top, bounded cells")
	for light:OmniLight3D in lamps:ck(not light.shadow_enabled,"unshadowed")
	for f:AudioStreamWAV in Audio.BANK:
		var peak:=0
		var data:=f.data
		for n in data.size()>>1:peak=maxi(peak,absi(data.decode_s16(2*n)))
		ck(peak>5300 and peak<23400 and f.mix_rate==22050 and not f.stereo and data.size()>6800,"mono samples and headroom")
		if f.loop_mode==AudioStreamWAV.LOOP_FORWARD:
			ck(f.loop_begin==0 and f.loop_end==data.size()>>1 and absi(data.decode_s16(0)-data.decode_s16(data.size()-2))<7500,"loop seam")
	map.queue_free()
	ck(change_scene_to_file("res://afterheat/switch.tscn")==OK,"actual entrance")
	await scene_changed
	var g=current_scene
	for i in 13:await physics_frame
	ck(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"camera, ground, first person")
	ck(g.hall.rows==rows*16,"GPU payload")
	ck(g.hall.gates.size()==5 and g.hall.bars.size()==5,"apertures")
	ck(g.find_children("*","SubViewport",true,false).is_empty(),"no screen copies")
	ck(g.hall.finder.get_parent()==g.eye and not g.hall.finder.visible,"thermal tool stowed")
	ck(g.hall.flags.size()==3 and g.hall.pads.size()==3,"surface keys with flags")
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	for i in 5:
		var start:Vector3=L.LEVELS[i]
		for h:float in [.165,1.217,1.733,2.438]:
			for k in 7:
				var p:=start+Vector3((k-3)*.329,h,.873)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.FORWARD*1.71))
				ck(hit.get("collider")==g.hall.gates[i],"physical shutter coverage")
		var handle:Vector3=L.target(i)
		var q:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(handle+Vector3.BACK*.593,handle+Vector3.FORWARD*.397))
		ck(q.get("collider")==g.hall.gates[i] and absf(q.position.z-handle.z)<.026,"actual handle target")
	for x:float in [-2.68,2.68]:
		for k in 132:
			var p:=Vector3(x,0.,19.-k*.269)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.064,p-Vector3.UP*.39))
			if hit.is_empty():ck(false,"no ground");continue
			ck(absf(hit.position.y)<.012,"continuous floor")
	for i in 6:
		for j in 2:
			for dx:float in [-.042,-.001,.0,.001,.042]:
				for dz:float in [-.042,-.001,.0,.001,.042]:
					var p:=Vector3(4.51*(j-.5)+dx,.049,-.503+47.492/7.*(2.5-i)+dz)
					var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*.169))
					ck(hit.has("position") and absf(hit.position.y)<.0001 and hit.normal.y>.999,"floor junction "+str(p))
	for i in 2:
		g.hall.set_language(bool(i))
		for sig in g.hall.texts:ck(sig[0].text==sig[i+1] and not sig[0].text.is_empty(),"bilingual signs")
	g._release()
	print("AH_STOCK ",stats," tags=",paints," heated=",sensor_faces," indicators=",lamps_enabled," classes=",classes," checks=",checks," errors=",errors)
	quit(1 if errors else 0)
