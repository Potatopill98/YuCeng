extends RefCounted
## All fixed details in an assembly are instances of one unit box; collision is independent.
const IRON=preload("res://staticload/iron.gdshader")
const RIG=preload("res://staticload/balance.gd")
const INK=Color("#252c2c")
const STEEL=Color("#516361")
const COLD=Color("#9db4ac")
const YELLOW=Color("#d3a457")
const BONE=Color("#e2dec2")
const JADE=Color("#9fd9b9")
const OXIDE=Color("#a55536")
const WALL=Color("#687570")
const FLOOR=Color("#424e4d")
var shader: ShaderMaterial
var glow: StandardMaterial3D
var unit:=BoxMesh.new()
var bins:Dictionary={}
var texts:Array[Array]=[]
var english:=false
var box_count:=0
var batches:=0
var colliders:=0

func prepare(grain: ImageTexture)->void:
	shader=ShaderMaterial.new()
	shader.shader=IRON
	shader.set_shader_parameter("grain",grain)
	glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo=true
	glow.vertex_color_is_srgb=true
	unit.size=Vector3.ONE

func part(parent:Node3D,at:Vector3)->Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=at
	return node

func motor(parent:Node3D,at:Vector3)->AnimatableBody3D:
	var body:=AnimatableBody3D.new()
	body.sync_to_physics=false
	parent.add_child(body)
	body.position=at
	return body

func solid(body:CollisionObject3D,at:Vector3,size:Vector3)->void:
	var shape:=CollisionShape3D.new()
	var bounds:=BoxShape3D.new()
	bounds.size=size
	shape.shape=bounds
	shape.position=at
	body.add_child(shape)
	colliders+=1

func panel(parent:Node3D,at:Vector3,size:Vector3,colour:Color,stock:=.8,rotation:=Vector3.ZERO)->void:
	if not bins.has(parent): bins[parent]=[[],[]]
	var light:=int(stock>1.0)
	colour.a=1.0 if light else stock
	var poses:Array=bins[parent][light]
	poses.append([Transform3D(Basis.from_euler(rotation).scaled_local(size),at),colour])
	box_count+=1

func assemble()->void:
	for group:Node3D in bins:
		for layer in 2:
			var queue:Array=bins[group][layer]
			if queue.is_empty():continue
			var board:=MultiMesh.new()
			board.transform_format=MultiMesh.TRANSFORM_3D
			board.use_colors=true
			board.mesh=unit
			board.instance_count=queue.size()
			for i in queue.size():
				board.set_instance_transform(i,queue[i][0])
				board.set_instance_color(i,queue[i][1])
			var vis:=MultiMeshInstance3D.new()
			vis.multimesh=board
			vis.material_override=shader if layer==0 else glow
			vis.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(vis)
			batches+=1
	bins.clear()

func lamp(parent:Node3D,at:Vector3,pow_lum:float,reach:float,tint:Color)->OmniLight3D:
	var l:=OmniLight3D.new()
	parent.add_child(l)
	l.position=at
	l.light_color=tint
	l.omni_range=reach
	l.light_energy=pow_lum
	l.shadow_enabled=false
	return l

func label3(parent:Node3D,at:Vector3,cn:String,en:String,px:float,turn:=0.0,col:=BONE)->Label3D:
	var l:=Label3D.new()
	l.font_size=45
	l.pixel_size=px
	l.position=at
	l.rotation.y=turn
	l.modulate=col
	l.outline_size=5
	l.double_sided=false
	parent.add_child(l)
	if en!="":
		texts.push_back([l,cn,en,px])
	else:l.text=cn
	return l

func set_language(en:bool)->void:
	english=en
	for item in texts:
		var lab:Label3D=item[0]
		lab.text=item[2] if en else item[1]
		var f:Font=lab.font if lab.font!=null else ThemeDB.fallback_font
		var natural:=f.get_multiline_string_size(item[1],HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		var desired:=f.get_multiline_string_size(lab.text,HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		lab.pixel_size=item[3]*minf(1.0,natural/maxf(desired,1.0))

func plaque(parent:Node3D,at:Vector3,dims:Vector2,cn:String,en:String,px:float,turn:=0.0,col:=BONE)->Label3D:
	var front:=Vector3.BACK.rotated(Vector3.UP,turn)
	var rot:=Vector3(0,turn,0)
	panel(parent,at,Vector3(dims.x,dims.y,.102),STEEL,.8,rot)
	panel(parent,at+front*.057,Vector3(dims.x-.057,dims.y-.057,.021),INK,.8,rot)
	for side in [-1,1]:
		panel(parent,at+front*.076+Vector3(side*(dims.x*.5-.087),0,0).rotated(Vector3.UP,turn),Vector3(.034,.034,.017),COLD,.8,rot)
	return label3(parent,at+front*.078,cn,en,px,turn,col)

func deck(body:StaticBody3D,x:float,y:float,z:float,width:float,depth:float)->void:
	var at:=Vector3(x,y-.19,z)
	var size:=Vector3(width,.38,depth)
	panel(body,at,size,FLOOR,.12)
	solid(body,at,size)

func guard(body:CollisionObject3D,at:Vector3,length:float,cross:=false,sight:=false)->void:
	var rot:=Vector3(0,PI*.5 if cross else 0.0,0)
	for h in [.105,.185 if sight else .54,1.08]:
		panel(body,at+Vector3.UP*h,Vector3(length,.13 if h<.2 else .052,.065),YELLOW if h>1.0 else STEEL,.8,rot)
	var count:=4 if sight else ceili(length/1.5)
	for i in count+1:
		var p:Vector3=at+Vector3(length*(float(i)/count-.5),.545,0).rotated(Vector3.UP,rot.y)
		if sight:p.z=at.z+[-2.24,-1.51,.13,1.42,2.24][i]
		panel(body,p,Vector3(.065,1.09,.065),STEEL)
	solid(body,at+Vector3.UP*.75,Vector3(.1,1.5,length) if cross else Vector3(length,1.5,.1))
