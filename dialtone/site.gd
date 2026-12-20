extends RefCounted
const R:=preload("res://dialtone/filter.gd")
const STOCK:=preload("res://dialtone/lab.scn")
const FABRIC:=preload("res://dialtone/fabric.gdshader")
var surface:ShaderMaterial
var site:StaticBody3D
var props:Dictionary={}
var texts:Array[Array]=[]
var upload_count:=0
var stock_rows:=0
var manifest:Array=[]
var gates:Array[AnimatableBody3D]=[]
var last:=[-1.,-1.]
var old:=[Vector2(-1.,-1.),Vector2(-1.,-1.)]
var knobs:=[-9.,-9.]
var seat:=[-1.,-1.]
var deck:=-1.
var disconnect:=-1.
var raised:=-1.
var writes:=[0,0,0,0,0,0,0]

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
	for i in 2:gates.append(props["Slide%d"%i])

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
		if old[i]!=s.needle[i]:
			for j in 2:props["Needle%d%d"%[i,j]].rotation.z=lerpf(.888,-.888,s.needle[i][j])
			old[i]=s.needle[i]
			writes[0]+=1
		if knobs[i]!=s.pointer[i]:
			props["Dial%d"%i].rotation.z=-.474*s.pointer[i]
			knobs[i]=s.pointer[i]
			writes[1]+=1
		if seat[i]!=s.seat[i]:
			var tab:Node3D=props["Pass%d"%i]
			tab.visible=s.seat[i]>.126
			tab.position.y=R.Rx[i].y+.672+.314*smoothstep(.126,R.LOCK,s.seat[i])
			seat[i]=s.seat[i]
			writes[2]+=1
		if last[i]!=s.wing[i]:
			gates[i].position.x=(R.PORT.x if i==0 else R.OUT.x)+s.wing[i]
			last[i]=s.wing[i]
			writes[3]+=1
	if deck!=s.current:
		for j in 2:
			props["Send%d"%j].rotation.z=lerpf(.872,-.872,s.current)
			props["SourceTag%d"%j].visible=s.current>.01
		props.Silence.visible=s.current==.0
		deck=s.current
		writes[4]+=1
	if disconnect!=s.lever:
		props.Disconnect.rotation.x=lerpf(-.861,.861,s.lever)
		disconnect=s.lever
		writes[5]+=1
	if raised!=s.tongue:
		# Start flat over the spindle; only the brass edge is readable when folded.
		props.RepeatVane.rotation.x=lerpf(PI*.5,.0,s.tongue)
		raised=s.tongue
		writes[6]+=1

func soften(value:bool)->void:surface.set_shader_parameter("light_cap",.625 if value else 1.)
