extends "res://ghostlamp/truck.gd"
## The packed house owns all fixed geometry. Only rails, tabs, carriage,
## lamp housings, safety barrier and the counterweight crossing can move.
const Chair:=preload("res://ghostlamp/chair.gd")
const SET:=preload("res://ghostlamp/house.scn")
const SILK:=preload("res://ghostlamp/sizing.gdshader")
const SHADOW:=preload("res://ghostlamp/chaircloth.gdshader")
const MASK:=preload("res://ghostlamp/cast.res")
var bridge:AnimatableBody3D
var fence:AnimatableBody3D
var hydro:Node3D
var lever:Node3D
var fore:Node3D
var shutter:Array[Node3D]=[]
var high:OmniLight3D
var low:OmniLight3D
var leaves:Array[Node3D]=[]
var sheet:=ShaderMaterial.new()
var fixed:Node3D
var last_motion:=Vector2(91.,91.)
var last_cells:=Vector2(91.,91.)
var last_time:=-1.
var last_cross:=-1.
var carrier:Node3D
var figures:Node3D

func house()->void:
	fixed=SET.instantiate()
	site.add_child(fixed)
	for draw:MultiMeshInstance3D in fixed.find_children("*","MultiMeshInstance3D",true,false):
		var layout:PackedFloat32Array=draw.get_meta("instances")
		draw.multimesh.buffer=layout
		draw.material_override=glow if draw.get_meta("fullbright") else shader
	for tag:Label3D in fixed.find_children("*","Label3D",true,false):
		if tag.has_meta("lettering"):
			var words:Array=tag.get_meta("lettering")
			texts.append([tag,words[0],words[1],words[2]])
	var stat:Array=fixed.get_meta("stats")
	box_count=stat[0]
	cylinders=stat[1]
	batches=stat[2]
	colliders=stat[3]

func truck()->void:
	track()
	for side in [-1.,1.]:
		var x:float=side*2.613
		panel(slide_body,Vector3(x,.571,.0),Vector3(.114,.91,.172),STEEL,.553)
		for z in [-.312,.312]:
			pipe(slide_body,Vector3(x,.204,z),.233,.144,DARK,FZ,.634)
			pipe(slide_body,Vector3(x,.204,z),.108,.17,BRASS,FZ)
			rod(slide_body,Vector3(x,.204,z),Vector3(x,.524,.0),.061,BRASS)
	# Set-side brackets sit entirely behind the occupied areas of the flat.
	for row in sheets:
		var p:=Vector3(row.get_center().x,row.end.y-.047,.085)
		panel(slide_body,p,Vector3(row.size.x,.071,.044),BOARD,.28)
	for x in [-2.821,-1.642,-.659,-.057,.896,1.496,2.813]:
		panel(slide_body,Vector3(x,1.717,.086),Vector3(.061,1.438,.038),BOARD,.29)
		for y in [1.093,2.34]:
			pipe(slide_body,Vector3(x,y,.117),.029,.019,GOLD,FX)
	for x in [-2.148,2.096]:
		var window:=Vector3(x,1.798,.086)
		panel(slide_body,window,Vector3(.658,.906,.042),TEAL)
		panel(slide_body,window+Vector3.BACK*.029,Vector3(.578,.795,.023),DARK,.62)
		for offset in [-.272,.0,.272]:
			panel(slide_body,window+Vector3(offset,.0,.046),Vector3(.035,.814,.016),BOARD,.268)
		for y in [-.362,.153,.373]:
			panel(slide_body,window+Vector3(.0,y,.056),Vector3(.591,.038,.018),BOARD,.267)
		panel(slide_body,window+Vector3(.0,-.442,.092),Vector3(.728,.048,.176),BRASS)
	for i in 2:
		var x:=Focus.EARS[i]
		for d in [-1.,1.]:
			panel(slide_body,Vector3(x+d*.287,1.717,.109),Vector3(.058,1.413,.039),GOLD,.666)
		panel(slide_body,Vector3(x,2.505,.109),Vector3(.684,.087,.039),EDGE,.684)
		for k in i+1:
			panel(slide_body,Vector3(x+(k-i*.5)*.103,2.654,.122),Vector3(.064,.161,.031),EDGE,.676)
	for side in 2:
		var x:=Focus.target(side).x
		var tab:=part(site,Vector3(x,.0,-3.151))
		panel(tab,Vector3(.0,.743,.0),Vector3(.441,.551,.061),DARK,.799)
		for dx in [-.199,.199]:
			panel(tab,Vector3(dx,.743,.041),Vector3(.047,.553,.022),BRASS)
		for h in [.478,.998]:
			panel(tab,Vector3(.0,h,.041),Vector3(.41,.043,.02),BRASS)
		for k in side+1:panel(tab,Vector3((k-side*.5)*.124,.742,.05),Vector3(.074,.318,.035),EDGE,.927)
		leaves.append(tab)

func worklamp()->void:
	# Along-stage support vanishes above the practical. One obvious high point
	# of light corresponds exactly to the ray origin.
	var cage:=part(casting,Vector3.ZERO)
	cage.rotation.x=-.421
	pipe(cage,Vector3(.0,.0,.31),.534,.618,TEAL,FX)
	for n in 4:pipe(cage,Vector3(.0,.0,.068+.18*n),.571,.047,BRASS,FX)
	pipe(cage,Vector3(.0,.0,.638),.412,.048,INK,FX)
	pipe(cage,Vector3.ZERO,.454,.067,CREAM,FX,.983)
	for j in 5:
		panel(cage,Vector3(.0,-.121+j*.061,.668),Vector3(.209,.021,.019),GOLD,.984)
	for x in [-.32,.32]:
		panel(casting,Vector3(x,.469,.273),Vector3(.054,.766,.127),BRASS)
		pipe(casting,Vector3(x,.129,.274),.151,.141,METAL,FZ)
		pipe(casting,Vector3(x,.872,.264),.237,.12,TEAL,FZ,.53)
	panel(casting,Vector3(.0,.745,.247),Vector3(.731,.133,.262),GOLD,.53)
	high=lamp(casting,Vector3(.0,-.125,-.121),1.631,4.17,Color("#ffbe72"))
	for i in 2:
		var signum:float=2.*i-1.
		var flap:=part(site,Focus.HOUSE+Vector3(signum*.212,.0,-.221))
		panel(flap,Vector3(-signum*.11,.0,.0),Vector3(.221,.479,.034),LACQUER,.767)
		panel(flap,Vector3(-signum*.198,.0,.013),Vector3(.025,.449,.034),BRASS)
		pipe(flap,Vector3.ZERO,.034,.486,STEEL)
		shutter.append(flap)
	low=lamp(site,Focus.HOUSE+Vector3(.0,.084,-.367),1.512,5.94,Color("#ffc380"))
	lever=part(site,Vector3(-.437,.98,4.121))
	fore=part(site,Vector3(.367,.98,4.121))
	for handle in [lever,fore]:
		pipe(handle,Vector3.UP*.075,.048,.166,BRASS)
		pipe(handle,Vector3.UP*.159,.083,.121,CLOTH,FZ,.657)
		pipe(handle,Vector3.UP*.159,.084,.051,TYPE,FZ,.674)
		pipe(handle,Vector3.UP*.022,.103,.037,METAL)

func floor_lift()->void:
	var centre:=Vector3(Focus.AISLE,Focus.PIT,(Focus.BACK+Focus.FRONT)*.5)
	var depth:=Focus.FRONT-Focus.BACK
	bridge=motor(site,centre)
	block(bridge,Vector3(.0,-.151,.0),Vector3(2.52,.302,depth),BOARD,.108)
	for s in [-1.,1.]:
		panel(bridge,Vector3(s*1.091,-.004,.0),Vector3(.089,.012,depth),GOLD,.681)
		for k in 16:
			var pin:=Vector3(s*.994,.008,-3.632+k*.481)
			pipe(bridge,pin,.048,.009,METAL)
			if k%4==0:panel(bridge,pin+Vector3(-s*.112,.0,.0),Vector3(.039,.012,.184),TYPE,.693)
	for edge in [-3.829,-2.071,.0,2.071,3.829]:
		panel(bridge,Vector3(.0,.001,edge),Vector3(2.366,.021,.11),STEEL,.536)
		for x in [-.961,-.334,.334,.961]:
			pipe(bridge,Vector3(x,.012,edge),.031,.009,BRASS)
	fence=motor(site,Vector3(Focus.AISLE,.0,Focus.FRONT))
	solid(fence,Vector3(.0,.768,.0),Vector3(2.49,1.536,.13))
	for h in [.106,.571,1.057,1.426]:
		panel(fence,Vector3(.0,h,.0),Vector3(2.469,.083,.079),BRASS,.54)
	for i in 9:
		var x:=-1.177+.294*i
		panel(fence,Vector3(x,.721,.0),Vector3(.048,1.433,.048),STEEL,.536)
		for h in [.63,.917]:
			panel(fence,Vector3(x,h,.0),Vector3(.053,.057,.054),GOLD,.693)
	panel(fence,Vector3(.0,1.054,.035),Vector3(2.424,.153,.041),INK,.782)
	for k in 11:panel(fence,Vector3(-1.07+k*.214,1.047,.067),Vector3(.104,.156,.014),GOLD,.688,Vector3(.0,.0,-.412))
	hydro=part(site,Vector3(3.374,3.578,3.495))
	for k in 4:panel(hydro,Vector3(.0,-k*.131,.0),Vector3(.327,.102,.337),TEAL,.791)
	pipe(hydro,Vector3.UP*1.42,.031,2.749,BRASS)

func curtain_shadow(grain:ImageTexture)->void:
	var back:=MeshInstance3D.new()
	var linen:=QuadMesh.new()
	linen.size=Vector2(Chair.W,Chair.H)
	sheet.shader=SHADOW
	sheet.set_shader_parameter("cast_sheet",MASK)
	sheet.set_shader_parameter("grain",grain)
	back.mesh=linen
	back.material_override=sheet
	back.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(back)
	back.position=Chair.world(Vector2(.5,.5))
	batches+=1

func build(parent:Node3D,rig)->void:
	start(parent,rig.grain)
	shader.shader=SILK
	shader.set_shader_parameter("grain",rig.grain)
	shader.set_shader_parameter("holes",Vector4(Focus.EARS.x,Focus.EARS.y,Focus.HALF_HOLE,Focus.SKIN))
	shader.set_shader_parameter("caps",Vector2(Focus.SILL,Focus.OVER))
	shader.set_shader_parameter("low_lamp",Focus.HOUSE)
	house()
	truck()
	worklamp()
	floor_lift()
	curtain_shadow(rig.grain)
	finish()

func sync(r:Focus)->void:
	var motion:=Vector2(r.lx,r.z)
	if last_motion!=motion:
		last_motion=motion
		lever.position.x=-.437+r.lx*.2
		fore.position.z=4.121+r.z*(.204/Focus.STEP_Z)
		shader.set_shader_parameter("bulb",r.light())
		shader.set_shader_parameter("truck",r.z)
	var cells:=Vector2(r.ash[0],r.ash[1])
	if last_cells!=cells:
		last_cells=cells
		for i in 2:
			leaves[i].position.y=-.173*(1.-r.ash[i])
			leaves[i].rotation.x=(1.-r.ash[i])*.391
		shader.set_shader_parameter("cells",cells)
	if r.cam_time!=last_cross:
		last_cross=r.cam_time
		bridge.position.y=r.height()
		fence.position.y=-1.564*smoothstep(.0,1.,r.handrail)
		hydro.position.y=3.578-r.height()-1.62
	if last_time!=r.reveal:
		last_time=r.reveal
		low.light_energy=1.512*r.voltage()
		low.visible=r.voltage()>.0
		for j in 2:shutter[j].rotation.y=(1.-2.*j)*1.497*r.voltage()
		shader.set_shader_parameter("volts",r.voltage())
		sheet.set_shader_parameter("act",Vector3(r.voltage(),r.shape(),r.stand()))
		sheet.set_shader_parameter("age",r.reveal)
