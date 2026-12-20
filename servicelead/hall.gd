extends "res://staticload/fixtures.gd"
const C=preload("res://servicelead/level.gd")
const STOCK=preload("res://servicelead/vault.scn")
const SKIN=preload("res://servicelead/finish.gdshader")
const GLASS=preload("res://servicelead/slit.gdshader")
var site:StaticBody3D
var props:Dictionary={}
var lantern:Node3D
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
	lantern=props.Lamp
	gate=props.Shutter

	line=braid(152,"Tether")
	offcut=braid(SPANS,"Sample")
	_case(.0)

const SPANS:=48
const SLEEVE:=Color("#251d19")
const JACKET:=Color("#ffc149")
const THREAD:=Color("#ffcd5c")
var line:MultiMesh
var offcut:MultiMesh
var last_tip:=Vector2(INF,INF)
var last_extension:=-1.
var lead_writes:=0
var sample_writes:=0
var count:=0
var case_points:=PackedVector3Array()
var cable_metres:=.0

func braid(n:int,tag:String)->MultiMesh:
	var base:=CylinderMesh.new()
	base.radial_segments=8
	base.rings=0
	base.top_radius=.5
	base.bottom_radius=.5
	base.height=1.
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=base
	mesh.use_colors=true
	mesh.instance_count=n
	mesh.visible_instance_count=0
	var visible:=MultiMeshInstance3D.new()
	visible.name=tag
	visible.multimesh=mesh
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://servicelead/wire.gdshader")
	visible.material_override=skin
	visible.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(visible)
	return mesh

func segment(rope:MultiMesh,i:int,a:Vector3,b:Vector3,width:float,c:Color)->void:
	var axis:=b-a
	var length:=axis.length()
	var basis:=Basis(Quaternion(Vector3.UP,axis/length))
	rope.set_instance_transform(i,Transform3D(basis.scaled_local(Vector3(width,length+.011,width)),(a+b)*.5))
	rope.set_instance_color(i,c)

func _case(u:float)->void:
	if last_extension==u:return
	last_extension=u
	var previous:=C.END_A+Vector3.BACK*.027
	case_points.clear()
	case_points.append(previous)
	for i in SPANS:
		var t:=(i+1.)/SPANS
		var a:=C.END_A.lerp(C.END_B,t)+Vector3.BACK*.027
		# The first belly never moves; an additional equal belly appears
		# between the second pair of existing linen sleeves.
		var depth:=.548*(1. if t<=.5 else u)
		a.y-=depth*pow(absf(sin(TAU*t)),1.34)
		var ring:=i in [3,20,27,44]
		segment(offcut,i,previous,a,.071 if ring else .053,Color("#f5e8bb") if ring else THREAD)
		previous=a
		case_points.append(a)
	offcut.visible_instance_count=SPANS
	sample_writes+=1

func _span(a:Vector2,b:Vector2)->void:
	var d:=a.distance_to(b)
	if d<.0001:return
	var start:=Vector3(a.x,C.GUIDE,a.y)
	var end:=Vector3(b.x,C.GUIDE,b.y)
	segment(line,count,start,end,.051,JACKET)
	count+=1
	var mark:=(floorf(cable_metres/1.33)+1.)*1.33
	while mark<cable_metres+d:
		var p:=start.lerp(end,(mark-cable_metres)/d)
		var v:=(end-start).normalized()
		segment(line,count,p-v*.037,p+v*.037,.064,SLEEVE)
		count+=1
		mark+=1.33
	cable_metres+=d

func lead(c:C)->void:
	if c.wire.tip==last_tip:return
	last_tip=c.wire.tip
	lead_writes+=1
	count=0
	cable_metres=.0
	var points:=c.wire.nodes
	for i in range(1,points.size()):_span(points[i-1],points[i])
	_span(points[-1],c.wire.tip)
	line.visible_instance_count=count

func grip(rig,actor:CharacterBody3D,eye:Camera3D)->Transform3D:
	if rig.shoulder:
		var basis:=Basis(Vector3.UP,eye.rotation.y)
		return Transform3D(basis,actor.position+basis*Vector3(-.309,.975,-.143))
	# The hand lamp sits on the unattached end of the worker's belt loop;
	# only the spring reel-to-belt run is metered.
	var angle:=Basis.from_euler(Vector3(-.064,.217,-.139))
	return eye.global_transform*Transform3D(angle.scaled_local(Vector3.ONE*.132),Vector3(-.128,-.113,-.281))

func sync(c:C,rig,actor:CharacterBody3D,eye:Camera3D)->void:
	if c.state!=last_state:
		last_state=c.state
		last_transform=lantern.global_transform
	var target:=Transform3D(Basis.IDENTITY,c.tip_3d())
	match c.state:
		C.LIFT:target=last_transform.interpolate_with(grip(rig,actor,eye),smoothstep(.0,C.LIFT_TIME,c.phase))
		C.HAND:target=grip(rig,actor,eye)
		C.FIT:target=last_transform.interpolate_with(Transform3D(Basis.IDENTITY,C.STAND),smoothstep(.0,C.FIT_TIME,c.phase))
		C.RETURNING:target=last_transform.interpolate_with(target,smoothstep(.0,.236,c.phase))
	lantern.global_transform=target
	props.Glove.visible=not rig.shoulder and (c.state==C.HAND or (c.state==C.LIFT and c.phase>.253))
	if gate.position.y!=c.gate:gate.position.y=c.gate
	var latch:=smoothstep(.0,.247,c.phase) if c.state==C.SEATED else .0
	if c.state==C.HAND and c.warning>3.15:
		latch=.32*sin((3.56-c.warning)*PI/.41)
	props.HookL.rotation.z=-1.031*latch
	props.HookR.rotation.z=1.031*latch
	lead(c)
	_case(c.extension)
