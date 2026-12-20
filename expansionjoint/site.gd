extends RefCounted
const R:=preload("res://expansionjoint/travel.gd")
const STOCK:=preload("res://expansionjoint/annex.scn")
const SURFACE:=preload("res://expansionjoint/stone.gdshader")
var site:StaticBody3D
var props:Dictionary={}
var texts:Array[Array]=[]
var upload_count:=0
var stock_rows:=0
var manifest:Array=[]
var gates:Array[AnimatableBody3D]=[]
var leaves:Array[AnimatableBody3D]=[]
var last_split:=[-1.,-1.]
var last_height:=[-1.,-1.]
var writes:=[0,0]
var paint:=.0

func build(parent:Node3D,grain:ImageTexture)->void:
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	var skin:=ShaderMaterial.new()
	skin.shader=SURFACE
	skin.set_shader_parameter("grain",grain)
	for mesh:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var rows:PackedFloat32Array=mesh.get_meta("rows")
		assert(rows.size()==16*mesh.multimesh.instance_count)
		mesh.multimesh.buffer=rows
		stock_rows+=rows.size()
		upload_count+=1
		mesh.material_override=skin
	for lab:Label3D in site.find_children("*","Label3D",true,false):
		var msg:Array=lab.get_meta("sign")
		texts.append([lab,msg[0],msg[1],msg[2]])
	for id:String in site.get_meta("joints"):
		props[id]=site.find_child(id,true,false)
		assert(is_instance_valid(props[id]))
	manifest=site.get_meta("statistics")
	for i in 2:
		for s:String in ["N","F"]:
			gates.append(props["Gate%d%s"%[i,s]])
			leaves.append(props["Leaf%d%s"%[i,s]])
	props.Unbroken.visible=false

func set_language(english:bool)->void:
	for item in texts:
		var lab:Label3D=item[0]
		lab.text=item[2] if english else item[1]
		var f:Font=lab.font if lab.font else ThemeDB.fallback_font
		var right:=f.get_string_size(item[1],HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		var actual:=f.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		lab.pixel_size=item[3]*minf(1.,right/maxf(1.,actual))

func tick(s:R)->void:
	for i in 2:
		for side in 2:
			var j:=i*2+side
			var key:="%d%s"%[i,"F" if side else "N"]
			if s.split[i]!=last_split[i]:
				leaves[j].position.z=R.AXIS[i].z+s.split[i]*(-1. if side else 1.)
				writes[i]+=1
			if s.guard[i]!=last_height[i]:
				gates[j].position.y=s.guard[i]
				writes[i]+=1
			var lamp:Node3D=props["Clear"+key]
			if lamp.visible!=s.passable(i):lamp.visible=s.passable(i)
			var latch:Node3D=props["Cap"+key]
			if latch.visible!=s.held[i]:latch.visible=s.held[i]
		last_split[i]=s.split[i]
		last_height[i]=s.guard[i]
	var len_z:float=s.split[1] if s.bound else .0
	if len_z!=paint:
		paint=len_z
		props.Unbroken.visible=paint>.001
		if paint>.001:props.Unbroken.scale.z=paint+.003
