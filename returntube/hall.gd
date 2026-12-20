extends "res://staticload/fixtures.gd"
const C=preload("res://returntube/level.gd")
const STOCK=preload("res://returntube/annex.scn")
const SKIN=preload("res://returntube/finish.gdshader")
const GLASS=preload("res://returntube/slit.gdshader")
var site:StaticBody3D
var props:Dictionary={}
var capsule:Node3D
var gate:AnimatableBody3D
var ledger:Array
var last_state:=-1
var last_transform:=Transform3D.IDENTITY
var rows:=0
var uploads:=0
var panes:=0

func build(parent:Node3D,rig,_eye:Camera3D)->void:
	prepare(rig.grain)
	shader.shader=SKIN
	shader.set_shader_parameter("grain",rig.grain)
	var window:=ShaderMaterial.new()
	window.shader=GLASS
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	for mesh:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=mesh.get_meta("stock")
		assert(data.size()==16*mesh.multimesh.instance_count)
		rows+=data.size()
		mesh.multimesh.buffer=data
		uploads+=1
		if mesh.has_meta("pane"):
			mesh.material_override=window
			panes+=mesh.multimesh.instance_count
		else:mesh.material_override=glow if mesh.get_meta("emissive") else shader
	for sign0:Label3D in site.find_children("*","Label3D",true,false):
		if sign0.has_meta("sign"):
			var t:Array=sign0.get_meta("sign")
			texts.append([sign0,t[0],t[1],t[2]])
	for n:String in site.get_meta("joints"):
		props[n]=site.find_child(n,true,false)
		assert(props[n]!=null)
	ledger=site.get_meta("layout")
	capsule=props.Carrier
	gate=props.Service

func grip(rig,actor:CharacterBody3D,eye:Camera3D)->Transform3D:
	if rig.shoulder:
		var basis:=Basis(Vector3.UP,eye.rotation.y)
		return Transform3D(basis,actor.position+basis*Vector3(-.332,1.058,-.286))
	# Low on the non-torch side, below aim, safely in front of near clip.
	var angle:=Basis.from_euler(Vector3(-.086,.148,-.072))
	return eye.global_transform*Transform3D(angle.scaled_local(Vector3.ONE*.192),Vector3(-.114,-.081,-.249))

func sync(c:C,rig,actor:CharacterBody3D,eye:Camera3D)->void:
	if c.state!=last_state:
		last_state=c.state
		last_transform=capsule.global_transform
	var target:=Transform3D(Basis.IDENTITY,c.cylinder)
	match c.state:
		C.LIFT:
			target=last_transform.interpolate_with(grip(rig,actor,eye),smoothstep(.0,C.LIFT_TIME,c.phase))
		C.HAND:target=grip(rig,actor,eye)
		C.FEED:
			target=last_transform.interpolate_with(Transform3D(Basis.IDENTITY,C.TARGETS[c.route]),smoothstep(.0,C.FEED_TIME,c.phase))
	capsule.global_transform=target
	props.Filled.visible=c.stamped
	props.Glove.visible=(not rig.shoulder and (c.state==C.HAND or (c.state==C.LIFT and c.phase>.257)))
	props.Stamp.position.y=C.HUB.y+.418-.031*c.shoe
	props.Flag.rotation.z=-.996*c.recess
	if gate.position.y!=c.gate:gate.position.y=c.gate
	props.Permit.rotation.x=1.697*(1.-smoothstep(.01,.344,c.slot_age))
	props.Imprint.visible=c.offset>.001
	props.Imprint.position.y=C.MAIL.y+.354-.408*c.offset
	var rise:=smoothstep(1.004,1.224,c.slot_age)
	props.Lid.rotation.x=-1.471*rise+.836*smoothstep(1.992,2.218,c.slot_age)
