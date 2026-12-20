extends "res://staticload/fixtures.gd"
## Shared one-time batching and signage. All dimensions in metres.
const Rule=preload("res://imprint/negative.gd")
const SURFACE=preload("res://imprint/stock.gdshader")
const FILM=preload("res://imprint/emulsion.gdshader")
const PAPER=preload("res://imprint/paper.gdshader")
const IVORY=Color("#dad1b6")
const DADO=Color("#527773")
const TILE=Color("#83968a")
const SMOKE=Color("#243132")
const BLACK=Color("#242324")
const BRONZE=Color("#ae8551")
const RUBY=Color("#983a29")
const POPPY=Color("#f85b38")
const WOOD=Color("#724635")
const INKBLUE=Color("#325466")
const GREEN=Color("#67ac8e")
const CHEM=Color("#72928d")
const FABRIC=Color("#672a28")
const FLASH=Color("#f7e2aa")
const DUST=Color("#929c85")
const UNIT=Vector3.ONE
const YAW=PI*.5
var roll:=CylinderMesh.new()
var stock:ImageTexture
var drum:Dictionary={}
var masks:Array[Node3D]=[]
var cards:Array[Transform3D]=[]
var site:StaticBody3D
var emulsion:=ShaderMaterial.new()
var copy:=ShaderMaterial.new()
var gloss:Array[ShaderMaterial]=[]
var carrier:Node3D
var light:OmniLight3D
var final_cold:OmniLight3D
var input_barrier:Array[AnimatableBody3D]=[]
var exit_gate:AnimatableBody3D
var backdrop:AnimatableBody3D
var chair:AnimatableBody3D
var holder:Node3D
var witness:MeshInstance3D
var line_lamp:Node3D

func start(parent:Node3D,field:ImageTexture,negative:Texture2D)->void:
	stock=field
	site=StaticBody3D.new()
	parent.add_child(site)
	prepare(field)
	shader.shader=SURFACE
	shader.set_shader_parameter("grain",field)
	roll.radial_segments=16
	roll.rings=0
	roll.top_radius=.5
	roll.bottom_radius=.5
	roll.height=1.0
	emulsion.shader=FILM
	var map:=Rule.new().image()
	emulsion.set_shader_parameter("plan",ImageTexture.create_from_image(map))
	copy.shader=PAPER
	copy.set_shader_parameter("grain",field)
	copy.set_shader_parameter("witness",true)
	if negative!=null:copy.set_shader_parameter("negative",negative)

func flush()->void:
	var pile:=bins
	bins={}
	var static_shader:=shader
	for group:Node3D in pile:
		if masks.has(group):
			shader=static_shader.duplicate()
			gloss.append(shader)
		bins[group]=pile[group]
		assemble()
		shader=static_shader
	for parent:Node3D in drum:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=roll
		var parts:Array=drum[parent]
		mm.instance_count=parts.size()
		for i in parts.size():
			mm.set_instance_transform(i,parts[i][0])
			mm.set_instance_color(i,parts[i][1])
		batch(parent,mm,static_shader)
	drum.clear()
	if cards.size()>0:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=QuadMesh.new()
		mm.instance_count=cards.size()
		for i in cards.size():
			mm.set_instance_transform(i,cards[i])
			mm.set_instance_color(i,Color(float(i%16)/16.0,0,0))
		var ink:=ShaderMaterial.new()
		ink.shader=PAPER
		ink.set_shader_parameter("grain",stock)
		batch(site,mm,ink)
		cards.clear()

func batch(parent:Node3D,mm:MultiMesh,m:Material)->void:
	var obj:=MultiMeshInstance3D.new()
	obj.multimesh=mm
	obj.material_override=m
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	batches+=1

func tube(parent:Node3D,p:Vector3,d:float,h:float,c:Color,axis=Vector3.ZERO,finish:=.52)->void:
	if not drum.has(parent):drum[parent]=[]
	var pose:=Transform3D(Basis.from_euler(axis).scaled_local(Vector3(d,h,d)),p)
	c.a=finish
	drum[parent].append([pose,c])
	box_count+=1

func paper(parent:Node3D,p:Vector3,width:float,height:float,kind:Material,angle=Vector3.ZERO)->MeshInstance3D:
	var frame:=MeshInstance3D.new()
	var plane:=QuadMesh.new()
	plane.size=Vector2(width,height)
	frame.mesh=plane
	frame.position=p
	frame.rotation=angle
	frame.material_override=kind
	frame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(frame)
	return frame

func portrait(p:Vector3,width:float,turn:=0.0,shim:=0.0)->void:
	var rot:=Vector3(0,turn,shim)
	var front:=Vector3.BACK.rotated(Vector3.UP,turn)
	panel(site,p,Vector3(width,width*1.33,.013),IVORY,.4,rot)
	var s:=Vector3(width*.89,width*1.13,1.)
	cards.append(Transform3D(Basis.from_euler(rot).scaled_local(s),p+Vector3.UP*width*.036+front*.008))

func block(body:CollisionObject3D,p:Vector3,size:Vector3,col:Color,finish:=.8)->void:
	solid(body,p,size)
	panel(body,p,size,col,finish)

func wall(body:CollisionObject3D,x:float,z:float,sx:float,sz:float,plaster:=IVORY,dado:=DADO)->void:
	var p:=Vector3(x,1.8,z)
	block(body,p,Vector3(sx,3.60,sz),plaster,.372)
	var lip:=Vector3(.016,0,.016)
	panel(body,Vector3(x,.635,z),Vector3(sx,1.27,sz)+lip,dado,.237)
	panel(body,Vector3(x,1.265,z),Vector3(sx,.084,sz)+lip*1.66,SMOKE)
	panel(body,Vector3(x,1.32,z),Vector3(sx,.018,sz)+lip*1.67,BRONZE)
	panel(body,Vector3(x,.076,z),Vector3(sx,.15,sz)+lip*1.91,SMOKE)
	panel(body,Vector3(x,3.50,z),Vector3(sx,.147,sz)+lip*1.6,SMOKE)

func ledge(p:Vector3,d:Vector3,col:=WOOD)->void:
	block(site,p,d,col,.64)
	var front:=d.z<d.x
	var lip:=Vector3(.014,0,0) if not front else Vector3(0,0,.014)
	panel(site,p+Vector3.UP*(d.y*.5),Vector3(d.x+.03,.073,d.z+.03)+lip,IVORY,.245)
	panel(site,p+Vector3.UP*(d.y*.5-.071),Vector3(d.x,.042,d.z)+lip,BRONZE)
	for step in range(1,ceili(maxf(d.x,d.z)/.61)):
		var along:=float(step)/float(ceili(maxf(d.x,d.z)/.61))-.5
		var pos:=p+Vector3(d.x*along,0,0) if front else p+Vector3(0,0,d.z*along)
		panel(site,pos,Vector3(.022,d.y-.14,d.z+.012) if front else Vector3(d.x+.012,d.y-.14,.022),BLACK)

func ambient(p:Vector3,energy:float,reach:float,tint:Color)->OmniLight3D:
	return lamp(site,p,energy,reach,tint)

func shade(p:Vector3,width:float,c:Color,amount:float,rad:float,warm:=false)->OmniLight3D:
	var cap:=RUBY if warm else DADO
	for side in [-1.,1.]:
		var dist:=3.53-p.y
		panel(site,p+Vector3(side*width*.36,dist*.5,0),Vector3(.015,dist,.015),BLACK)
	panel(site,p,Vector3(width+.08,.095,.37),cap)
	panel(site,p-Vector3.UP*.068,Vector3(width,.067,.244),c,2.)
	panel(site,p-Vector3.UP*.103,Vector3(width+.021,.013,.252),BRONZE)
	return ambient(p-Vector3.UP*.26,amount,rad,c)

func trim(body:Node3D,x:float,z:float,w:float,colour:=WOOD,h:=2.74)->void:
	for side in [-1.,1.]:
		var off:=Vector3(x+side*w*.5,h*.5,z)
		panel(body,off,Vector3(.142,h,.232),colour,.632)
		panel(body,off+Vector3(side*.05,0,.121),Vector3(.024,h,.028),BRONZE,.52)
	panel(body,Vector3(x,h,z),Vector3(w+.18,.18,.236),colour,.63)
	panel(body,Vector3(x,.008,z),Vector3(w+.08,.016,.162),BRONZE,.52)

func outline(body:Node3D,p:Vector3,w:float,h:float,t:float,c:=IVORY)->void:
	for side in [-1.,1.]:
		panel(body,p+Vector3(side*w*.5,0,0),Vector3(t,h+t,.023),c)
		panel(body,p+Vector3(0,side*h*.5,0),Vector3(w,t,.023),c)

func stripe(body:Node3D,p:Vector3,w:float,d:float,t:=.038,c:=IVORY)->void:
	for side in [-1.,1.]:
		panel(body,p+Vector3(side*w*.5,0,0),Vector3(t,.009,d+t),c)
		panel(body,p+Vector3(0,0,side*d*.5),Vector3(w,.009,t),c)
