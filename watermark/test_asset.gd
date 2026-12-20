extends SceneTree
const L:=preload("res://watermark/level.gd")
const Hall:=preload("res://watermark/pumphouse.gd")
const Audio:=preload("res://watermark/resonance.gd")
var checks:=0
var errors:=0
var rows:=0
var paints:=[0,0,0,0,0]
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
	ck(stats[2]<=32 and stats[3]<=90 and stats[8]<=15 and stats[5]>=56 and stats[6]==5 and stats[7]>88,"render and collision budget")
	ck(joints.size()==9,"two surfaces, deck, four gates, dial and lever")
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
			for idx in 5:
				if absf(buf[k+15]-float([.024,.622,.935,.912,.901][idx]))<.0007:paints[idx]+=1
		ck(m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no extra shadow")
	ck(rows==stats[0]+stats[1],"row count")
	ck(paints[0]==2 and paints[1]==1 and paints[2]>=24 and paints[3]==1 and paints[4]==1,"paired surfaces, single mark, genuine indicators")
	for c:CollisionShape3D in bodies:ck(c.shape is BoxShape3D and not c.disabled,"active physical box")
	for light:OmniLight3D in lamps:ck(not light.shadow_enabled,"unshadowed")
	for f:AudioStreamWAV in Audio.BANK:
		var peak:=0
		var data:=f.data
		for n in data.size()>>1:peak=maxi(peak,absi(data.decode_s16(2*n)))
		ck(peak>5300 and peak<23400 and f.mix_rate==22050 and not f.stereo and data.size()>6800,"mono samples and headroom")
		if f.loop_mode==AudioStreamWAV.LOOP_FORWARD:
			ck(f.loop_begin==0 and f.loop_end==data.size()>>1 and absi(data.decode_s16(0)-data.decode_s16(data.size()-2))<7500,"loop seam")
	map.queue_free()
	ck(change_scene_to_file("res://watermark/service.tscn")==OK,"actual entrance")
	await scene_changed
	var g=current_scene
	for i in 13:await physics_frame
	ck(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"camera, ground, first person")
	ck(g.hall.rows==rows*16,"GPU payload")
	ck(g.hall.gates.size()==4 and g.hall.bars_set() and not g.hall.aligned(),"real locked initial state")
	ck(g.hall.site.find_children("*","SubViewport",true,false).is_empty(),"no screen copies")
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	for side in [-1.,1.]:
		for n in 49:
			var z:=-6.584+n*.274
			var p:=Vector3(L.WIDTH*side,0.,z)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.58,p-Vector3.UP*2.35))
			ck(not hit.is_empty() and absf(hit.position.y-(L.floor_west(z) if side<0. else -L.LIFT))<.002,"unbroken ramp and lowered float")
	for l in g.hall.texts:
		ck(l[0].text==l[2 if g.english else 1] and not l[0].text.is_empty(),"bilingual signs")
	g._release()
	print("WM_PLANT ",stats," marks=",paints," checks=",checks," errors=",errors)
	quit(1 if errors else 0)
