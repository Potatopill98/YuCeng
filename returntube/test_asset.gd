extends SceneTree
const Hall:=preload("res://returntube/hall.gd")
const C:=preload("res://returntube/level.gd")
const Tone:=preload("res://returntube/roomtone.gd")
var checks:=0
var bad:=0
func verify(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		if bad<10:printerr(reason)
		bad+=1
func _initialize()->void:call_deferred("test")
func test()->void:
	var pack:=Hall.STOCK.instantiate() as StaticBody3D
	root.add_child(pack)
	await physics_frame
	await physics_frame
	var manifest:Array=pack.get_meta("layout")
	var solids:=pack.find_children("*","CollisionShape3D",true,false)
	var bins:=pack.find_children("*","MultiMeshInstance3D",true,false)
	var lamps:=pack.find_children("*","OmniLight3D",true,false)
	verify(solids.size()==manifest[3] and bins.size()==manifest[2] and lamps.size()==manifest[6],"counts")
	verify(pack.find_children("*","SubViewport",true,false).is_empty(),"no secondary view")
	verify(pack.find_children("Carrier","Node3D",true,false).size()==1,"one object")
	verify(pack.find_children("*","AnimatableBody3D",true,false).size()==1,"one moving solid")
	var total:=0
	var panes:=0
	for item:MultiMeshInstance3D in bins:
		var data:PackedFloat32Array=item.get_meta("stock")
		verify(data.size()==item.multimesh.instance_count*16,"stock length")
		for v:float in data:verify(is_finite(v),"stock finite")
		if item.has_meta("pane"):panes+=item.multimesh.instance_count
		total+=item.multimesh.instance_count
	verify(total==manifest[0]+manifest[1]+manifest[5] and panes==manifest[5],"one upload each")
	for light:OmniLight3D in lamps:verify(not light.shadow_enabled,"low-cost bulbs")
	for clip:AudioStreamWAV in Tone.BANK:
		verify(clip.mix_rate==22050 and clip.format==AudioStreamWAV.FORMAT_16_BITS and not clip.stereo,"mono")
		var pcm:=clip.data
		var peak:=0
		for j in (pcm.size()>>1):peak=maxi(peak,absi(pcm.decode_s16(j*2)))
		verify(peak>1000 and peak<23000,"unclipped")
	var phys:=pack.get_world_3d().direct_space_state
	for i in 290:
		var x:=-7.21+.05*i
		for y in [.071,.739,1.512,2.431]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,y,1.3),Vector3(x,y,-1.62))
			verify(not phys.intersect_ray(ray).is_empty(),"divider gap x="+str(x))
	for i in 545:
		var z:=-13.81+.05*i
		for s:float in [-1.,1.]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(6.2*s,1.471,z),Vector3(7.77*s,1.471,z))
			verify(not phys.intersect_ray(ray).is_empty(),"side x="+str(s)+" z="+str(z))
	for i in 288:
		var x:=-7.201+.05*i
		for s:float in [-1.,1.]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,1.471,13.45*s),Vector3(x,1.471,14.98*s))
			verify(not phys.intersect_ray(ray).is_empty(),"end seam "+str(x))
	for i in 145:
		for j in 275:
			var p:=Vector3(-7.2+i*.1,.103,-13.65+j*.1)
			var q:=PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*.39)
			verify(not phys.intersect_ray(q).is_empty(),"hole in floor "+str(p))
	var gate:=pack.find_child("Service",true,false) as AnimatableBody3D
	gate.position.y=C.CLEARANCE
	await physics_frame
	await physics_frame
	for i in 53:
		var x:=4.73+.039*i
		for y in [.074,.987,1.76,2.431]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,y,1.3),Vector3(x,y,-1.62))
			verify(phys.intersect_ray(ray).is_empty(),"gate still blocked")
	print("RT_ASSET layout=",manifest," saved_bytes=",FileAccess.get_file_as_bytes('res://returntube/annex.scn').size()," checks=",checks," failures=",bad)
	quit(int(bad!=0))
