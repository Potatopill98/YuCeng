extends "res://staticload/fixtures.gd"
## Six stock finishes on a single instanced box, with pipes grouped by assembly.
const Flow=preload("res://wallrain/runoff.gd")
const TILES=preload("res://wallrain/porcelain.gdshader")
const GLASS=preload("res://wallrain/wired.gdshader")
const COVER=Color("#ca793f")
const MILK=Color("#dcdcc5")
const TURQ=Color("#3a726c")
const TEAL=Color("#2e4d4d")
const RUBBER=Color("#222a2a")
const BRASS=Color("#b58a51")
const SLATE=Color("#546375")
const FLOWER=Color("#98462e")
const METAL=Color("#889795")
const COPPER=Color("#865638")
const LAMP=Color("#f6dba6")
const CORD=Color("#322d2b")
const HALF=PI*.5
var site:=StaticBody3D.new()
var glass:=ShaderMaterial.new()
var pipes:Dictionary={}
var tube_mesh:=CylinderMesh.new()
var cylinders:=0
var windows:Array[Transform3D]=[]

func start(parent:Node3D,grain:ImageTexture)->void:
	parent.add_child(site)
	prepare(grain)
	shader.shader=TILES
	glass.shader=GLASS
	shader.set_shader_parameter("grain",grain)
	glass.set_shader_parameter("grain",grain)
	tube_mesh.radial_segments=12
	tube_mesh.rings=0
	tube_mesh.top_radius=.5
	tube_mesh.bottom_radius=.5
	tube_mesh.height=1.

func finish()->void:
	assemble()
	for body:Node3D in pipes:
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_colors=true
		mesh.mesh=tube_mesh
		var stack:Array=pipes[body]
		mesh.instance_count=stack.size()
		for i in stack.size():
			mesh.set_instance_transform(i,stack[i][0])
			mesh.set_instance_color(i,stack[i][1])
		batch(body,mesh,shader)
	pipes.clear()
	if not windows.is_empty():
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=QuadMesh.new()
		mesh.instance_count=windows.size()
		for i in windows.size():mesh.set_instance_transform(i,windows[i])
		batch(site,mesh,glass)

func batch(parent:Node3D,mesh:MultiMesh,finish_mat:Material)->MultiMeshInstance3D:
	var part3d:=MultiMeshInstance3D.new()
	part3d.multimesh=mesh
	part3d.material_override=finish_mat
	part3d.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part3d)
	batches+=1
	return part3d

func pipe(body:Node3D,p:Vector3,d:float,h:float,c:Color,axis:=Vector3.ZERO,stock:=.55)->void:
	if not pipes.has(body):pipes[body]=[]
	c.a=stock
	pipes[body].append([Transform3D(Basis.from_euler(axis).scaled_local(Vector3(d,h,d)),p),c])
	cylinders+=1

func rod(body:Node3D,start_at:Vector3,end_at:Vector3,d:float,col:Color,stock:=.55)->void:
	if not pipes.has(body):pipes[body]=[]
	var along:=end_at-start_at
	col.a=stock
	var rot:=Basis(Quaternion(Vector3.UP,along.normalized()))
	pipes[body].append([Transform3D(rot.scaled_local(Vector3(d,along.length(),d)),(start_at+end_at)*.5),col])
	cylinders+=1

func block(body:CollisionObject3D,p:Vector3,size:Vector3,c:Color,stock:=.8)->void:
	solid(body,p,size)
	panel(body,p,size,c,stock)

func tiles(x:float,z:float,w:float,d:float,c:=MILK)->void:
	block(site,Vector3(x,2.0,z),Vector3(w,4.,d),c,.22)
	var extra:=Vector3(.03,0,.03)
	panel(site,Vector3(x,.47,z),Vector3(w,.94,d)+extra,TURQ,.22)
	panel(site,Vector3(x,.966,z),Vector3(w,.064,d)+extra*1.3,TEAL,.32)
	panel(site,Vector3(x,1.018,z),Vector3(w,.027,d)+extra*1.24,TURQ,.28)
	panel(site,Vector3(x,.082,z),Vector3(w,.164,d)+extra*1.67,TEAL,.52)
	panel(site,Vector3(x,3.81,z),Vector3(w,.38,d)+extra*1.4,STEEL,.34)

func slab(x:float,z:float,w:float,d:float,c:=Color("#738a85"))->void:
	block(site,Vector3(x,-.161,z),Vector3(w,.322,d),c,.1)

func submerged(x:float,z:float,w:float,d:float)->void:
	block(site,Vector3(x,-.236,z),Vector3(w,.24,d),Color("#193740"),.018)
	for k in 3:
		panel(site,Vector3(x,-.08,z-3.1+3.1*k),Vector3(w-.05,.051,.085),METAL,.55)

func stripe(x:float,z:float,w:float,d:float,c:=YELLOW)->void:
	for side in [-1.,1.]:
		panel(site,Vector3(x+side*.5*w,.004,z),Vector3(.046,.008,d+.04),c,.30)
		panel(site,Vector3(x,.004,z+side*.5*d),Vector3(w,.008,.042),c,.30)

func housing(p:Vector3,w:float,colour:Color,energy:float,reach:float,under:=false)->OmniLight3D:
	if not under:
		for s in [-1.,1.]:
			var len:=4.-p.y
			panel(site,p+Vector3(s*w*.377,len*.5,0.),Vector3(.015,len,.015),RUBBER)
	panel(site,p,Vector3(w+.15,.114,.277),TEAL,.48)
	panel(site,p+Vector3(0,-.035,0),Vector3(w+.05,.08,.26),MILK,.42)
	for shift in [-.071,.071]:
		panel(site,p+Vector3(0,-.11,shift),Vector3(w,.069,.058),colour,2.)
	for s in [-1.,1.]:
		panel(site,p+Vector3(s*w*.495,-.078,0),Vector3(.066,.154,.251),RUBBER)
	return lamp(site,p-Vector3.UP*.35,energy,reach,colour)

func window(x:float,z:float,width:float)->void:
	var facing:=-signf(x)
	var right:=Vector3(facing,0,0)
	var turn:=facing*HALF
	var p:=Vector3(x,2.146,z)
	windows.append(Transform3D(Basis(Vector3.UP,turn).scaled_local(Vector3(width,2.21,1.)),p))
	for y in [-1.11,1.11]:
		panel(site,p+Vector3.UP*y+right*.046,Vector3(.105,.075,width),RUBBER)
		panel(site,p+Vector3.UP*(y-.046)+right*.094,Vector3(.064,.018,width),METAL,.49)
	panel(site,p-Vector3.UP*1.16+right*.072,Vector3(.21,.077,width+.06),MILK,.235)
	for y in [-.23,.69]:
		panel(site,p+Vector3.UP*y+right*.048,Vector3(.086,.049,width),TEAL)
	var n:=ceili(width/1.13)
	for i in n+1:
		var post:=p+Vector3.BACK*(float(i)/n-.5)*width
		panel(site,post+right*.062,Vector3(.104,2.23,.06),TEAL)
		panel(site,post+right*.096,Vector3(.048,2.23,.024),METAL,.51)
		if i<n and i%2==0:
			pipe(site,post+right*.141-Vector3.UP*.156,.035,.26,COPPER)
	for i in range(1,3):
		var lower:=p+Vector3.UP*(-1.1+.241*i)
		rod(site,lower+right*.187-Vector3.BACK*width*.496,lower+right*.187+Vector3.BACK*width*.496,.035,METAL)

func safety(at:Vector3,size:float)->void:
	for h in [.11,.68,1.48]:
		panel(site,at+Vector3.UP*h,Vector3(.108,.097 if h!=.68 else .054,size),METAL if h>1. else TEAL)
	var num:=ceili(size/.52)
	for i in num+1:
		var z:float=(float(i)/num-.5)*size
		panel(site,at+Vector3(.0,.744,z),Vector3(.055,1.49,.051),TEAL)
		if i%4==0:panel(site,at+Vector3(.0,1.039,z),Vector3(.066,.218,.058),YELLOW)
	solid(site,at+Vector3.UP*.77,Vector3(.138,1.54,size))
