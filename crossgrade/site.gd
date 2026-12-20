extends RefCounted
const R:=preload("res://crossgrade/arc.gd")
const STOCK:=preload("res://crossgrade/passage.scn")
const FABRIC:=preload("res://crossgrade/enamel.gdshader")
var surface:ShaderMaterial
var site:StaticBody3D
var props:Dictionary={}
var texts:Array[Array]=[]
var upload_count:=0
var stock_rows:=0
var manifest:Array=[]
var last_latch:=-1.
var last_weight:=-1.
var live_pad:=false
var second_language:=false
var last_shutter:=-1.
var writes:=[0,0,0]
func build(parent:Node3D,grain:ImageTexture)->void:
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	var mat:=ShaderMaterial.new()
	surface=mat
	mat.shader=FABRIC
	mat.set_shader_parameter("grain",grain)
	for m:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=m.get_meta("rows")
		assert(data.size()==16*m.multimesh.instance_count)
		m.multimesh.buffer=data
		upload_count+=1
		stock_rows+=data.size()
		m.material_override=mat
	for sign0:Label3D in site.find_children("*","Label3D",true,false):
		var txt:Array=sign0.get_meta("sign")
		texts.append([sign0,txt[0],txt[1],txt[2]])
	for id:String in site.get_meta("joints"):
		props[id]=site.find_child(id,true,false)
		assert(is_instance_valid(props[id]))
	manifest=site.get_meta("statistics")
	for i in 2:_guard(props["Toe%d"%i],i)

# A low toe plate alone can be jumped. The telescoping gate is part
# of the real bolt on each landing; it retracts with the handle.
func _guard(bolt:AnimatableBody3D,index:int)->void:
	var bar:=BoxMesh.new()
	bar.size=Vector3(.119,.097,R.HALF_BAND*2.)
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("#558f89") if index==0 else Color("#c49345")
	bar.material=paint
	var post:=BoxMesh.new()
	post.size=Vector3(.071,.833,.066)
	post.material=paint
	for z:float in [-2.12,-.708,.708,2.12]:
		var upright:=MeshInstance3D.new()
		upright.mesh=post
		upright.position=Vector3(0.,.591,z)
		bolt.add_child(upright)
	var top:=MeshInstance3D.new()
	top.mesh=bar
	top.position.y=1.015
	bolt.add_child(top)
	var stop:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(bar.size.x,.878,bar.size.z)
	stop.shape=box
	stop.position.y=.625
	bolt.add_child(stop)


func set_pad(on_pad:bool)->void:
	if on_pad==live_pad:return
	live_pad=on_pad
	set_language(second_language)

func set_language(english:bool)->void:
	second_language=english
	for item in texts:
		var lab:Label3D=item[0]
		lab.text=item[2] if english else item[1]
		if live_pad and lab.has_meta("live_key"):lab.text="X"+lab.text.substr(1)
		var f:Font=lab.font if lab.font else ThemeDB.fallback_font
		var right:=f.get_string_size(item[1],HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		var actual:=f.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		lab.pixel_size=item[3]*minf(1.,right/maxf(1.,actual))

func tick(s:R)->void:
	if s.latch!=last_latch:
		for i in 2:
			var bolt:=props["Toe%d"%i] as AnimatableBody3D
			bolt.position.y=-1.155*smoothstep(.0,1.,s.latch)
		last_latch=s.latch
		writes[0]+=1
	if s.pendulum!=last_weight:
		props.Plumb.rotation.z=-PI*.5*s.pendulum
		last_weight=s.pendulum
		writes[1]+=1
	if s.shutter!=last_shutter:
		props.Shutter.position.y=R.RISE+s.shutter
		props.Pull.rotation.x=lerpf(.0,-.637,s.shutter/R.SLIDE)
		last_shutter=s.shutter
		writes[2]+=1

func soften(value:bool)->void:surface.set_shader_parameter("light_cap",.625 if value else 1.)
