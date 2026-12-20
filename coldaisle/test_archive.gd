extends SceneTree
## Structural checks against the actual shipped scene, not the generator.
const SET:=preload("res://coldaisle/stock.scn")
const C:=preload("res://coldaisle/caster.gd")
const MIX:=preload("res://coldaisle/foley.gd")
var checks:=0
var fail:=0

func verify(ok:bool,desc:String)->void:
	checks+=1
	if not ok:
		printerr("FAIL ",desc)
		fail+=1

func _initialize()->void:
	var hall:StaticBody3D=SET.instantiate()
	var metrics:Array=hall.get_meta("layout")
	var total:=0
	var arrays:=0
	var strips:=0
	var tyres:=0
	var max_range:=0.
	var active:=0
	for b:MultiMeshInstance3D in hall.find_children("*","MultiMeshInstance3D",true,false):
		arrays+=1
		var rows:PackedFloat32Array=b.get_meta("stock")
		verify(rows.size()==16*b.multimesh.instance_count and b.multimesh.use_colors,"transform and material rows")
		total+=rows.size()
		for j in b.multimesh.instance_count:
			var k:=j*16
			var x:=rows[k+3]
			var y:=rows[k+7]
			var z:=rows[k+11]
			max_range=maxf(max_range,Vector3(x,y,z).length())
			if absf(y-.013)<.0001 and absf(rows[k]-1.072)<.0003:
				verify(absf(x-C.PAD[strips]-C.HUB)<.0003,"felt follows noisy side")
				strips+=1
			if String(b.get_parent().name).begins_with("Wheel") and absf(rows[k+15]-.24)<.0001 and absf(rows[k+10]-.242)<.0003:
				verify(absf(absf(rows[k+1])-.068)<.0003,"wheel tread width")
				tyres+=1
	for n:String in hall.get_meta("joints"):
		var part:=hall.find_child(n,true,false)
		verify(part!=null,"missing joint "+n)
	for l:OmniLight3D in hall.find_children("*","OmniLight3D",true,false):
		verify(not l.shadow_enabled,"no shadow casting light")
		if l.light_energy>0.:active+=1
	var signage:=0
	for tag:Label3D in hall.find_children("*","Label3D",true,false):
		var words:Array=tag.get_meta("sign")
		verify(str(words[0])!="" and str(words[1])!="","bilingual sign")
		if str(words[0]).contains("捏刹"):
			verify(-tag.position.z<C.BACK[1] and -tag.position.z>C.GATES[0] and absf(tag.position.y-1.57)<.16,"brake warning before second yellow line")
		signage+=1
	for clip in MIX.BANK:
		var pcm:PackedByteArray=clip.data
		verify(clip.mix_rate==22050 and pcm.size()>3500 and not clip.stereo,"mono offline clip")
		var peak:=0
		var rms:=0.
		for j in pcm.size()/2:
			var sq:=absi(pcm.decode_s16(j*2))
			peak=maxi(peak,sq)
			rms+=float(sq*sq)
		verify(peak<30001 and sqrt(rms/(pcm.size()/2.))>205.,"finite non-silent signal without clipping")
	verify(strips==2 and tyres==5,"two mats and five tyre faces")
	verify(signage==metrics[4] and arrays==metrics[2] and total==16*(metrics[0]+metrics[1]),"all metrics present")
	print("COLD_ARCHIVE ",metrics," checks=",checks," fail=",fail," floats=",total," lights=",active," extent=",max_range," strips=",strips," tyres=",tyres)
	hall.free()
	quit(int(fail>0))
