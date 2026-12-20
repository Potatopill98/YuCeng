extends SceneTree
const L:=preload("res://closingshift/level.gd")
const Hall:=preload("res://closingshift/hall.gd")
const Audio:=preload("res://closingshift/roomtone.gd")
var checks:=0
var errors:=0
var rows:=0
var slots:=[0,0,0,0,0,0,0,0,0,0]
var borders:=[0,0,0,0,0,0,0,0,0,0]
var slab_count:=0
func slot(a:float)->int:
	if a<.599 or a>=.756:return -1
	return clampi(roundi((a-.605)/.016),0,9)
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
	ck(stats[3]==bodies.size() and stats[2]==meshes.size() and stats[9]==lamps.size(),"packed inventory")
	ck(stats[2]<=45 and stats[3]<=216 and stats[9]<=19 and stats[5]<=256 and stats[6]>=20 and stats[7]>=20 and stats[8]>=20,"render and collision budget")
	ck(joints.size()==16,"ten shutters, porter, legs, cat, arm, sign")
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
			var raw:=buf[k+15]
			var cls:=slot(raw)
			ck(cls==slot(roundf(raw*255.)/255.) and cls==slot(floorf(raw*255.)/255.),"compact material tag")
			if cls>=0:
				var red:=buf[k+12]
				if red<.1:borders[cls]+=1
				else:
					var at:=roundi((red-.21)/.295)
					ck(at>=0 and at<3,"lamp sequence")
					slots[cls]|=1<<at
		ck(m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no extra shadow")
	ck(rows==stats[0]+stats[1]+stats[5],"row count")
	for i in 10:
		ck(slots[i]==7 and borders[i]==2,"3 separate segments + 2 side bars")
	for c:CollisionShape3D in bodies:
		ck(c.shape is BoxShape3D and not c.disabled,"active physical box")
		if absf(c.position.y+.183)<.00001 and is_equal_approx(c.shape.size.y,.366):
			slab_count+=1
			ck(is_equal_approx(c.shape.size.x,5.48) and c.shape.size.z<=5.69,"compact floor")
	ck(slab_count==64,"continuous slabs")
	for light:OmniLight3D in lamps:ck(not light.shadow_enabled,"unshadowed")
	for f:AudioStreamWAV in Audio.BANK:
		var peak:=0
		var data:=f.data
		for n in data.size()>>1:peak=maxi(peak,absi(data.decode_s16(2*n)))
		ck(peak>5300 and peak<23400 and f.mix_rate==22050 and not f.stereo and data.size()>6800,"mono samples and headroom")
		if f.loop_mode==AudioStreamWAV.LOOP_FORWARD:
			ck(f.loop_begin==0 and f.loop_end==data.size()>>1 and absi(data.decode_s16(0)-data.decode_s16(data.size()-2))<7500,"loop seam")
	map.queue_free()
	ck(change_scene_to_file("res://closingshift/mall.tscn")==OK,"actual entrance")
	await scene_changed
	var g=current_scene
	for i in 13:await physics_frame
	ck(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"camera, ground, first person")
	ck(g.hall.rows==rows*16,"GPU payload")
	ck(g.hall.gates.size()==10 and not g.hall.props.Porter.visible,"ten shutters; no threat at spawn")
	ck(g.find_children("*","SubViewport",true,false).is_empty(),"no screen copies")
	ck(g.hall.uploads==1 and g.hall.states[3]==4. and g.hall.states[6]==4. and g.hall.states[9]==4.,"initial indicators")
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	for i in 10:
		var pos:=L.latch(i)
		ck(is_equal_approx(g.hall.gates[i].position.y,L.OPEN),"parked gate")
		for u:float in [-.431,-.21,.0,.21,.431]:
			var p:=pos+Vector3(L.width(i)*u,L.OPEN+.157,.22)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.FORWARD*.42))
			ck(hit.get("collider")==g.hall.gates[i],"actual gate transform")
			var feet:=Vector3(p.x,1.747,p.z)
			ck(space.intersect_ray(PhysicsRayQueryParameters3D.create(feet,feet+Vector3.FORWARD*.45)).is_empty(),"original clear opening")
	for x:float in [-2.68,-.008,.0,.008,2.68]:
		for k in 932:
			var p:=Vector3(x,.0,4.861-k*.174)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.064,p-Vector3.UP*.39))
			ck(hit.has("position") and absf(hit.position.y)<.001 and hit.normal.y>.999,"continuous floor "+str(p))
	var seams:=[9.,55.,101.,147.,-1.,4.,152.5]
	for layer:float in [9.,55.,101.]:
		for cell in range(1,9):seams.append(layer+46.*cell/9.)
	for a:float in seams:
		for dx:float in [-2.89,-.002,.0,.002,2.89]:
			for dz:float in [-.049,-.001,.0,.001,.049]:
				var p:=Vector3(dx,.04,-a+dz)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*.08))
				ck(hit.has("position") and absf(hit.position.y)<.0001 and hit.normal.y>.999,"floor seams "+str(p)+" "+str(hit))
	for i in 2:
		g.hall.set_language(bool(i))
		for sig in g.hall.texts:ck(sig[0].text==sig[i+1] and not sig[0].text.is_empty(),"bilingual signs")
	g._release()
	print("CS_STOCK ",stats," slots=",slots," borders=",borders," slabs=",slab_count," checks=",checks," errors=",errors)
	quit(1 if errors else 0)