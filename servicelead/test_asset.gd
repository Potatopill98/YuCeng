extends SceneTree
const Hall:=preload("res://servicelead/hall.gd")
const C:=preload("res://servicelead/level.gd")
const Tone:=preload("res://servicelead/roomtone.gd")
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
	verify(pack.find_children("Lamp","Node3D",true,false).size()==1,"one object")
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
	for i in 222:
		var x:=-5.53+.05*i
		for y in [.071,.739,1.512,2.431]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,y,-10.21),Vector3(x,y,-12.19))
			verify(not phys.intersect_ray(ray).is_empty(),"divider gap x="+str(x))
	for i in 603:
		var z:=-18.96+.05*i
		for s:float in [-1.,1.]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(5.17*s,1.471,z),Vector3(6.71*s,1.471,z))
			verify(not phys.intersect_ray(ray).is_empty(),"side x="+str(s)+" z="+str(z))
	for i in 222:
		var x:=-5.51+.05*i
		for z:float in [-19.417,11.824]:
			var s:=signf(z)
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,1.471,z-.936*s),Vector3(x,1.471,z+.876*s))
			verify(not phys.intersect_ray(ray).is_empty(),"end seam "+str(x))
	for i in 113:
		for j in 303:
			var p:=Vector3(-5.6+i*.1,.103,-18.99+j*.1)
			var q:=PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*.39)
			verify(not phys.intersect_ray(q).is_empty(),"hole in floor "+str(p))
	for centre:Vector2 in C.Cord.POSTS:
		for k in 180:
			var angle:=k*TAU/180.
			var normal:=Vector3(cos(angle),.0,sin(angle))
			for y:float in [.14,C.GUIDE,2.43,3.93]:
				var at:=Vector3(centre.x,y,centre.y)
				var hit:=phys.intersect_ray(PhysicsRayQueryParameters3D.create(at+normal*2.21,at))
				verify(not hit.is_empty() and absf(at.distance_to(hit.position)-C.Cord.SURFACE)<.018,"column shell")
	var gate:=pack.find_child("Shutter",true,false) as AnimatableBody3D
	gate.position.y=C.CLEARANCE
	await physics_frame
	await physics_frame
	for i in 50:
		var x:=2.781+.039*i
		for y in [.074,.987,1.76,2.431]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,y,-10.31),Vector3(x,y,-12.29))
			verify(phys.intersect_ray(ray).is_empty(),"gate still blocked")
	print("SL_ASSET layout=",manifest," saved_bytes=",FileAccess.get_file_as_bytes('res://servicelead/vault.scn').size()," checks=",checks," failures=",bad)
	quit(int(bad!=0))
