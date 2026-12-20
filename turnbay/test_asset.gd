extends SceneTree
const Hall:=preload("res://turnbay/bay.gd")
const Sfx:=preload("res://turnbay/night.gd")
var bad:=0
var total:=0
var rows:=0
var stats:=[]
var pilots:=[[-1,-1],[-1,-1]]
func probe_pilot(mesh:MultiMeshInstance3D,buf:PackedFloat32Array,k:int)->void:
	# Check actual packed local colour code at the wheel rim, then convert
	# to a world-side channel. The far console is mounted backwards.
	var x:=buf[k+3]
	var y:=buf[k+7]
	var z:=buf[k+11]
	if absf(absf(x)-.504)>.0003 or absf(y-.769)>.0003 or absf(z-.439)>.0003:return
	var p:=mesh.to_global(Vector3(x,y,z))
	var i:=int(p.z<0.)
	var d:=int(x>0.)
	var channel:=int(buf[k+15]>.918)
	ck(pilots[i][d]==-1,"duplicate pilot")
	ck(absf(buf[k+15]-(.908 if channel==0 else .928))<.0003,"pilot grade")
	pilots[i][d]=channel
	for n in 2:
		var green:=channel==1-n
		var correct:=bool((d==1-i) if n==0 else d==i)
		ck(green==correct,"wheel %d dot %d at notch %d"%[i,d,n])
		print("TURN_PILOT end=",i," local_side=",d," notch=",n," world=",p," grade=",buf[k+15]," green=",green," expected=",correct)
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
	ck(stats[5]>=720 and stats[6]==2 and stats[7]==4,"files and two actuators / four gates")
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
			probe_pilot(m,data,k*16)
		ck(m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"fixed geometry budget")
	ck(rows==stats[0]+stats[1],"instance rows")
	ck(pilots==[[0,1],[1,0]],"opposite-view pilots")
	for c:CollisionShape3D in bodies:ck(c.shape is BoxShape3D and not c.disabled,"solid")
	for light:OmniLight3D in lamps:ck(not light.shadow_enabled,"no map or shadow pass")
	for f:AudioStreamWAV in Sfx.BANK:
		ck(not f.stereo and f.mix_rate==22050 and f.data.size()>4000,"valid pcm")
		var peak:=0
		var d:=f.data
		for n in d.size()>>1:peak=maxi(peak,absi(d.decode_s16(n*2)))
		ck(peak>3000 and peak<=23815,"headroom")
	ck(Sfx.BANK[10].loop_end==Sfx.BANK[10].data.size()>>1,"loop")
	ck(change_scene_to_file("res://turnbay/vault.tscn")==OK,"real scene")
	map.queue_free()
	await scene_changed
	for i in 10:await physics_frame
	var g=current_scene
	if not g.get_script() or g.get("hall")==null or g.get("actor")==null:quit(3);return
	ck(g.actor.is_on_floor() and g.eye.current and g.rig.hands.visible,"arrived on floor")
	ck(g.hall.rows==16*rows,"upload count")
	ck(g.hall.lined_up(0) and not g.hall.lined_up(1),"index and aperture match")
	ck(g.hall.screens.size()==2 and not g.hall.shutters_down(),"open first")
	ck(g.hall.rotor.find_children("*","CollisionShape3D",true,false).size()>58,"physical shell")
	ck(g.hall.props.WiredGlass.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"single frosted pane")
	ck(g.hall.props.WiredGlass.global_position.distance_to(Vector3(.0,1.643,-6.294))<.003,"pane world position")
	g._release()
	print("TURN_ARCHIVE ",stats," lamps=",lamps.size()," checks=",total," failures=",bad)
	quit(1 if bad>0 else 0)