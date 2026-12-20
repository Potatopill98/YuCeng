extends SceneTree
const Hall:=preload("res://secondshift/floor.gd")
const Sfx:=preload("res://secondshift/echo.gd")
var bad:=0
var total:=0
var rows:=0
var stats:=[]
func ck(ok:bool,msg:String)->void:
	total+=1
	if not ok:
		if bad<10:print("FAIL ",msg)
		bad+=1
func _initialize()->void:call_deferred("play")
func play()->void:
	var map:=Hall.STOCK.instantiate() as StaticBody3D
	if not map:quit(2);return
	root.add_child(map)
	stats=map.get_meta("layout")
	var joints:Array=map.get_meta("joints")
	var meshes:=map.find_children("*","MultiMeshInstance3D",true,false)
	var bodies:=map.find_children("*","CollisionShape3D",true,false)
	var lamps:=map.find_children("*","OmniLight3D",true,false)
	ck(stats[3]==bodies.size() and stats[2]==meshes.size(),"geometry counts")
	ck(stats[5]==494 and stats[7]==2,"seating / grilles")
	for name0:String in joints:ck(map.find_children(name0,"Node",true,false).size()==1,"joint "+name0)
	for m:MultiMeshInstance3D in meshes:
		var mm:=m.multimesh
		var data:PackedFloat32Array=m.get_meta("stock")
		ck(data.size()==mm.instance_count*16 and mm.instance_count>0,"buffer bound")
		rows+=mm.instance_count
		for k in mm.instance_count:
			var valid:=true
			for f in 16:
				if not is_finite(data[k*16+f]):valid=false
			ck(valid,"nonfinite")
		ck(m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"fixed geometry budget")
	ck(rows==stats[0]+stats[1],"instance rows")
	for c:CollisionShape3D in bodies:ck(c.shape is BoxShape3D and not c.disabled,"solid")
	for light:OmniLight3D in lamps:ck(not light.shadow_enabled,"no map or shadow pass")
	for f:AudioStreamWAV in Sfx.BANK:
		ck(not f.stereo and f.mix_rate==22050 and f.data.size()>4000,"valid pcm")
		var peak:=0
		var d:=f.data
		for n in d.size()>>1:peak=maxi(peak,absi(d.decode_s16(n*2)))
		ck(peak>3000 and peak<=23815,"headroom")
	ck(Sfx.BANK[12].loop_end==Sfx.BANK[12].data.size()>>1,"loop")
	ck(change_scene_to_file("res://secondshift/gym.tscn")==OK,"real scene")
	map.queue_free()
	await scene_changed
	for i in 10:await physics_frame
	var g=current_scene
	if not g.get_script() or g.get("hall")==null or g.get("actor")==null:quit(3);return
	ck(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"arrived on floor")
	ck(g.hall.fit==16*rows,"upload count")
	g._release()
	print("SHIFT_ARCHIVE ",stats," lamps=",lamps.size()," checks=",total," failures=",bad)
	quit(1 if bad>0 else 0)