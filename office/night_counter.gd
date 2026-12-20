extends RefCounted
# Reception, 23:57. This is a review build, not a baked or published asset.
# Construction runs once from level.build(). No node here has a per-frame job.
# Keep all simulation, targeting, alarm control and the collision box in level.gd.

const FINISH = preload("res://office/counter_finish.gdshader")
enum { COAT, RAIL, STILE, BRASS, ENAMEL, OPAL, TUBE, PAPER, IVORY, BAKELITE }
const BROWN = "69452e"
const OAK = "b3845b"
const TRIM = "aa8e5e"
const COPPER = "715235"
const EBONY = "262820"
const SEAM = "171a16"
const TEAL = "264e43"
const BLACK_GREEN = "1d362f"
const BONE = "e6dcbb"

var g
var root: Node3D
var finish: ShaderMaterial
var frame := Transform3D.IDENTITY
var shapes := {}
var rounded := {}
var barrels := {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var print_quad := QuadMesh.new()
var paints := PackedColorArray()
var indices := PackedInt32Array()

func install(level, mount: Node3D) -> Label3D:
	g = level
	root = mount
	root.name = "NightRegistry"
	finish = ShaderMaterial.new()
	finish.shader = FINISH
	finish.set_shader_parameter("grain", g.grain)
	_counter()
	_hanging_sign()
	_clock()
	var readout = _terminal()
	_ledger()
	_telephone()
	return readout

# Cache primitive data and append transforms directly into a few spatially
# coherent opaque meshes. Lettering stays separate for font fallback and state.
func _append(mesh: Mesh, pose: Transform3D, rgb: Color, stock: int):
	if not shapes.has(mesh):
		shapes[mesh] = mesh.surface_get_arrays(0)
	var src: Array = shapes[mesh]
	var xyz: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var normal: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = src[Mesh.ARRAY_INDEX].duplicate()
	var base = vertices.size()
	vertices.append_array(pose * xyz)
	# Non-uniform scaling is only used along the principal axes of boxes/rods.
	var rot = Transform3D(pose.basis.orthonormalized(),Vector3.ZERO)
	normals.append_array(rot * normal)
	var ink := PackedColorArray()
	ink.resize(xyz.size())
	rgb.a = stock/255.
	ink.fill(rgb)
	paints.append_array(ink)
	for i in order.size():
		order[i] += base
	indices.append_array(order)

func _finish(name: String, distance:=0.):
	if OS.is_debug_build():
		assert(vertices.size()==normals.size() and vertices.size()==paints.size())
		for i in indices: assert(i>=0 and i<vertices.size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = paints
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0,finish)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.name = name
	part.visibility_range_end = distance
	root.add_child(part)
	vertices.clear()
	normals.clear()
	paints.clear()
	indices.clear()
	frame = Transform3D.IDENTITY

func _block(at: Vector3, size: Vector3, tint: String, stock:=COAT, radius:=0., basis:=Basis.IDENTITY):
	var shape: Mesh = g.base_box
	var pose = Transform3D(basis,at)
	if radius > 0.:
		var name = str(size,"/",radius)
		if not rounded.has(name):
			# Reuse the game's rounded steel/plastic tooling. The helper node
			# only supplies a template, not a permanent draw or new material.
			var temp = g.props.mould(root, Vector3.ZERO, size, EBONY, radius)
			rounded[name] = temp.mesh
			temp.free()
		shape = rounded[name]
	else:
		pose.basis *= Basis.from_scale(size)
	_append(shape,frame*pose,Color(tint),stock)

func _rod(a:Vector3,b:Vector3,r:float,tint:String,stock:=COAT,sides:=12):
	if not barrels.has(sides):
		var tube := CylinderMesh.new()
		tube.top_radius = .5
		tube.bottom_radius = .5
		tube.height = 1.
		tube.radial_segments = sides
		tube.rings = 0
		barrels[sides] = tube
	var axis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	var size = Basis.from_scale(Vector3(2.*r,a.distance_to(b),2.*r))
	_append(barrels[sides],frame*Transform3D(axis*size,(a+b)*.5),Color(tint),stock)

func _ink_at(at: Vector3, size:Vector2, tint:String, angle:=0., flat:=false, stock:=COAT):
	# Printed lines and clock ticks have only one visible side.
	var orient = Basis(Vector3.RIGHT,-PI*.5) if flat else Basis.IDENTITY
	var rot = orient*Basis(Vector3.BACK,angle)*Basis.from_scale(Vector3(size.x,size.y,1.))
	_append(print_quad,frame*Transform3D(rot,at),Color(tint),stock)

func _screw(at:Vector3,r:=.012,tilt:=.38):
	_rod(at,at+Vector3(0,0,.003),r,TRIM,BRASS)
	_ink_at(at+Vector3(0,0,.0036),Vector2(1.44*r,.22*r),EBONY,tilt)

func _print(at:Vector3, words:String, px:float, tint:String, width:float, bright:=true, bold:=true, flat:=false):
	var mark = g.label(root,frame*at,words,px,tint,bold,bright)
	var extent = mark.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,mark.font_size).x
	mark.pixel_size = minf(px,width/maxf(1.,extent))
	mark.basis = frame.basis * (Basis(Vector3.RIGHT,-PI*.5) if flat else Basis.IDENTITY)
	if flat: mark.visibility_range_end = 2.45
	return mark

func _counter():
	# Recessed kickboard and oak returns. Original collision is untouched.
	_block(Vector3(0,.058,.404),Vector3(2.66,.116,.784),"493327",RAIL,.012)
	_block(Vector3(0,.511,.404),Vector3(2.78,.816,.84),BROWN,RAIL,.017)
	_block(Vector3(0,.125,.41),Vector3(2.79,.045,.856),"8f6542",RAIL,.007)
	_block(Vector3(0,.145,.847),Vector3(2.76,.009,.014),TRIM,BRASS)
	for side in [-1,1]:
		_block(Vector3(side*1.34,.515,.836),Vector3(.087,.73,.056),"8b5d3b",STILE,.012)
		_block(Vector3(side*1.29,.515,.849),Vector3(.009,.728,.018),TRIM,BRASS)
		_block(Vector3(side*1.389,.51,.399),Vector3(.015,.63,.674),"80573a",STILE)
		for j in 10:
			_block(Vector3(side*(.698+j*.061),.51,.842),Vector3(.043,.688,.047),"a2714a" if j%3 else "966845",STILE,.005)
	# A shallow cabinet instead of floating text on slats.
	_block(Vector3(0,.51,.833),Vector3(1.36,.711,.041),"795338",RAIL,.012)
	_block(Vector3(0,.50,.865),Vector3(1.84,.445,.076),COPPER,BRASS,.024)
	_block(Vector3(0,.50,.901),Vector3(1.808,.41,.028),TRIM,BRASS,.012)
	_block(Vector3(0,.50,.916),Vector3(1.763,.365,.014),BLACK_GREEN,ENAMEL,.006)
	_block(Vector3(.463,.50,.926),Vector3(.009,.246,.004),TRIM,BRASS)
	_print(Vector3(-.173,.498,.931),"值 班 总 台",.00214,"e2d8b5",1.075)
	_print(Vector3(.643,.495,.931),"00",.00208,"d8b780",.251)
	for s in [-1,1]:
		for t in [-1,1]:
			_screw(Vector3(.846*s,.50+.146*t,.923),.011,s*.5)
	# Full-depth rolled edge, dark reveal and fine brass wear rail.
	_block(Vector3(0,.892,.414),Vector3(2.826,.074,.914),"4a3021",RAIL,.008)
	_block(Vector3(0,.961,.42),Vector3(2.88,.075,.945),OAK,RAIL,.017)
	_block(Vector3(0,.942,.892),Vector3(2.838,.009,.006),TRIM,BRASS)
	for side in [-1,1]:
		_block(Vector3(side*1.439,.942,.424),Vector3(.004,.009,.886),TRIM,BRASS)
	# Low-pile leather writing pad; a pair of impressed seam lines.
	_block(Vector3(-.205,1.002,.57),Vector3(1.754,.007,.509),"443a27",COAT,.003)
	_block(Vector3(-.205,1.006,.57),Vector3(1.738,.005,.494),"435444",COAT,.002)
	for side in [-1.,1.]:
		_block(Vector3(-.205,1.0087,.57+side*.231),Vector3(1.708,.0005,.002),"a28b62",PAPER)
		_block(Vector3(-.205+side*.854,1.0087,.57),Vector3(.002,.0005,.462),"a28b62",PAPER)
	_finish("OakAndEnamel")

func _hanging_sign():
	frame.origin = Vector3(0,2.54,1.95)
	for side in [-1,1]:
		var x = side*1.206
		_rod(Vector3(x,.16,0),Vector3(x,.50,0),.011,EBONY)
		for y in [.196,.481]:
			_rod(Vector3(x,y-.017,0),Vector3(x,y+.017,0),.023,COPPER,BRASS)
		_block(Vector3(x,.492,0),Vector3(.11,.016,.083),EBONY)
	_block(Vector3.ZERO,Vector3(3.09,.401,.095),EBONY,COAT,.019)
	_block(Vector3(0,0,.048),Vector3(3.041,.366,.018),COPPER,BRASS,.007)
	_block(Vector3(0,0,.057),Vector3(3.025,.348,.012),TEAL,ENAMEL,.005)
	for side in [-1,1]:
		_block(Vector3(side*1.467,0,.064),Vector3(.032,.337,.005),"dea45a",OPAL)
		_block(Vector3(side*.803,0,.064),Vector3(.007,.223,.003),"a9a47e",ENAMEL)
		for y in [-.137,.137]:
			_screw(Vector3(side*1.404,y,.063),.008,side*.38)
	_print(Vector3(-1.116,0,.067),"←  A",.00233,BONE,.462)
	_print(Vector3(0,.001,.067),"值 班 总 台",.00237,BONE,1.20)
	_print(Vector3(1.116,0,.067),"B  →",.00233,BONE,.462)
	_finish("SuspendedDirectory")

func _clock():
	frame.origin = Vector3(0,2.448,.031)
	# Discs lie in XY, and the hands turn about Z (23:57, not 00:00).
	_rod(Vector3(0,0,-.063), Vector3(0,0,.018), .251, EBONY, BAKELITE,64)
	_rod(Vector3(0,0,.018), Vector3(0,0,.028),.238, TRIM, BRASS,64)
	_rod(Vector3(0,0,.028), Vector3(0,0,.033),.227, "ddd1a8", IVORY,64)
	for j in 60:
		var b = Basis(Vector3.BACK,TAU*j/60.)
		var major = j%5==0
		var arm = .033 if major else .014
		_ink_at(b*Vector3(0,.211-arm*.5,.034),Vector2(.011 if major else .0034,arm),EBONY,TAU*j/60.)
	for j in 4:
		var p = Basis(Vector3.BACK,-j*PI*.5)*Vector3(0,.147,.036)
		var numeral = _print(p,["12","3","6","9"][j],.00066,"292821",.072,false)
		numeral.visibility_range_end = 8.
	for hand in [[.314159,.173,.010,.040],[.026180,.11,.018,.044]]:
		var b = Basis(Vector3.BACK,hand[0])
		_block(b*Vector3(0,hand[1]*.5-.013,hand[3]),Vector3(hand[2],hand[1]+.026,.003),SEAM,COAT,0.,b)
	_rod(Vector3(0,0,.047),Vector3(0,0,.053),.016,"984a2b",BAKELITE)
	_finish("Clock2357")

func _terminal() -> Label3D:
	# Rolled surround, enameled face, brass screws and a recessed two-part header.
	_block(Vector3(0,1.558,.074),Vector3(1.57,1.10,.216),"655039",RAIL,.034)
	_block(Vector3(0,1.559,.175),Vector3(1.538,1.071,.089),"9c8258",BRASS,.028)
	_block(Vector3(0,1.559,.211),Vector3(1.494,1.024,.043),"586b5a",COAT,.016)
	for side in [-1,1]:
		for y in [1.092,2.025]:
			_screw(Vector3(.705*side,y,.233),.014,side*.56)
		# Side vents and two grounding lugs peek out when approached obliquely.
		for j in 9:
			_block(Vector3(side*.786,1.378+j*.044,.075),Vector3(.004,.014,.119),SEAM)
		_block(Vector3(side*.595,1.019,.112),Vector3(.187,.041,.245),"352c21",BAKELITE,.007)
	_block(Vector3(0,1.918,.232),Vector3(1.304,.206,.028),EBONY,BAKELITE,.012)
	_block(Vector3(-.259,1.918,.248),Vector3(.769,.171,.011),"d4c395",OPAL,.004)
	_block(Vector3(.388,1.918,.247),Vector3(.494,.166,.009),"14241d",COAT,.003)
	_print(Vector3(-.259,1.918,.256),"夜 班 灯 位",.00133,"342e21",.624)
	_print(Vector3(.384,1.918,.256),"23:57",.00152,"f0c17c",.408)
	for s in [-1,1]:
		_screw(Vector3(-.259+.349*s,1.918,.254),.010,s*.8)
	# Keep the four possible states on a single live Label3D; no duplicate UI.
	_block(Vector3(0,1.574,.237),Vector3(1.388,.503,.039),COPPER,BRASS,.017)
	_block(Vector3(0,1.574,.250),Vector3(1.358,.480,.043),SEAM,BAKELITE,.019)
	_block(Vector3(0,1.574,.272),Vector3(1.266,.402,.004),"275542",TUBE)
	for side in [-1,1]:
		_block(Vector3(side*.654,1.574,.276),Vector3(.013,.418,.014),"5a5541",BRASS,.004)
		for y in [1.394,1.754]:
			_block(Vector3(.576*side,y,.275),Vector3(.073,.004,.001),"64947a",OPAL)
			_block(Vector3(.612*side,y+(.017 if y<1.55 else -.017),.275),Vector3(.004,.034,.001),"64947a",OPAL)
	var text = g.label(root,Vector3(0,1.572,.279),"A     ○",.00348,"b7ffd1",true)
	# The warning is set low, leaving space for the existing [E] interaction.
	for s in [-1,1]:
		for j in 9:
			_ink_at(Vector3(s*(.411+j*.031),1.266,.234),Vector2(.012,.057),SEAM)
	_block(Vector3(0,1.134,.235),Vector3(1.308,.152,.027),EBONY,BAKELITE,.009)
	_block(Vector3(0,1.134,.249),Vector3(1.276,.132,.003),"783f23",BRASS)
	_block(Vector3(0,1.134,.251),Vector3(1.264,.123,.003),"30271c",ENAMEL)
	_print(Vector3(-.095,1.135,.256),"只关对应的灯 · 禁止奔跑",.00115,"ffb868",.925)
	for j in 4:
		_ink_at(Vector3(.427+j*.037,1.134,.254),Vector2(.019,.074),"ce8c43",-.36,false,OPAL)
	for s in [-1,1]:
		_screw(Vector3(.601*s,1.137,.253),.011,s*.78)
	_finish("Switchboard")
	return text

func _ledger():
	# Two carbon copies, numbered tabs, clip, register, wood pencil.
	frame = Transform3D(Basis(Vector3.UP,.141),Vector3(-.919,1.01,.57))
	_block(Vector3(0,.004,0),Vector3(.383,.009,.437),"8a653e",RAIL,.004)
	_block(Vector3(0,.011,0),Vector3(.37,.008,.423),"b78850",PAPER,.003)
	_block(Vector3(-.151,.016,0),Vector3(.031,.006,.41),"846139",PAPER)
	for j in 3:
		_block(Vector3(.167,.015+.003*j,.128-.081*j),Vector3(.061,.003,.058),["765540","ae8646","496b63"][j],PAPER)
	for j in 4:
		_block(Vector3(.013-j*.002,.017+j*.003,.001+j*.002),Vector3(.306,.0027,.393),["baaa85","dbcba4","b0bda3","e4d2a2"][j],PAPER,0.,Basis(Vector3.UP,.045-.015*j))
	# Removable spring clip and folded keeper.
	_block(Vector3(.003,.031,-.175),Vector3(.126,.01,.045),"6b6249",BRASS,.004)
	_block(Vector3(.003,.037,-.177),Vector3(.113,.008,.026),TRIM,BRASS,.003)
	_rod(Vector3(-.048,.041,-.183),Vector3(.054,.041,-.183),.006,"d2b781",BRASS)
	for x in [-.049,.055]:
		_rod(Vector3(x,.041,-.18),Vector3(x,.032,-.152),.003,TRIM,BRASS)
	# Printed form and second entry repeat the scene's existing head-count clue.
	var ink = "514632"
	var wine = "952f21"
	_print(Vector3(.006,.0283,-.118),"夜 班 签 到 簿",.000348,ink,.223,false,true,true)
	_print(Vector3(.006,.028,-.084),"岭 川 市  ·  总 务 处",.00016,ink,.19,false,false,true)
	for j in 7:
		_ink_at(Vector3(.006,.028,-.059+j*.031),Vector2(.256,.002 if j<2 else .0013),"8b7758",0.,true,PAPER)
	for x in [-.122,-.044,.053,.134]:
		_ink_at(Vector3(x,.028,.034),Vector2(.0014,.186),"8b7758",0.,true,PAPER)
	for cell in [[-.083,"登记"],[.005,"到岗"],[.094,"离岗"]]:
		_print(Vector3(cell[0],.0288,-.043),cell[1],.00021,ink,.068,false,true,true)
	_print(Vector3(-.083,.0288,-.011),"01",.000256,ink,.057,false,true,true)
	_print(Vector3(.005,.0288,-.011),"23:57",.000256,"253932",.079,false,true,true)
	var paper = frame
	frame = paper*Transform3D(Basis(Vector3.UP,-.158),Vector3(.079,.0288,.077))
	for s in [-1,1]:
		_block(Vector3(0,0,s*.024),Vector3(.116,.00045,.0028),wine,PAPER)
		_block(Vector3(.057*s,0,0),Vector3(.0028,.00045,.048),wine,PAPER)
	_print(Vector3(0,.0005,0),"实到  02",.000298,wine,.103,false,true,true)
	frame = paper
	_block(Vector3(-.051,.028,.158),Vector3(.139,.0005,.0012),"8b7758",PAPER)
	_print(Vector3(.091,.0288,.155),"LC · 00",.000143,ink,.064,false,false,true)
	frame = Transform3D(Basis(Vector3.UP,-.348),Vector3(-.569,1.015,.593))
	_rod(Vector3(0,0,-.086),Vector3(0,0,.084),.0058,"b47932",COAT,6)
	_rod(Vector3(0,0,.084),Vector3(0,0,.099),.0061,TRIM,BRASS)
	_rod(Vector3(0,0,.099),Vector3(0,0,.108),.0058,"994a32",COAT)
	_rod(Vector3(0,0,-.086),Vector3(0,0,-.098),.0037,BONE,PAPER,6)
	_rod(Vector3(0,0,-.098),Vector3(0,0,-.102),.0018,EBONY)
	_finish("CarbonRegister",10.)

func _telephone():
	# Reuse this game's phone, including the handset cord. Bake the many fixed
	# segments into one draw here only; the title screen prop is not changed.
	_block(Vector3(.97,1.003,.537),Vector3(.492,.009,.39),"342f23",COAT,.004)
	var phone = g.props.phone(root,Vector3(.975,1.007,.537),-.41)
	var relative = root.global_transform.affine_inverse()
	var cord := PackedVector3Array()
	for obj in phone.find_children("*","MeshInstance3D",true,false):
		var pose = relative*obj.global_transform
		if obj.mesh is CylinderMesh and is_equal_approx(obj.mesh.top_radius,.0036):
			if cord.is_empty(): cord.append(pose*Vector3(0,-.5,0))
			cord.append(pose*Vector3(0,.5,0))
			continue
		var pigment: Vector3 = obj.material_override.get_shader_parameter("pigment")
		_append(obj.mesh,pose,Color(pigment.x,pigment.y,pigment.z),BAKELITE)
	_cord(cord)
	for mark in phone.find_children("*","Label3D",true,false):
		mark.reparent(root,true)
		mark.visibility_range_end = 1.67
	phone.free()
	_finish("SwitchboardPhone")

func _cord(path:PackedVector3Array):
	# Continuous extrusion along the original telephone's helix. Adjacent spans
	# share their ring instead of carrying two invisible cylinder caps each.
	const SIDES = 6
	var axis = Vector3.RIGHT
	var tint = Color("311b14")
	tint.a = BAKELITE/255.
	for i in path.size():
		var along = (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		axis = (axis-along*along.dot(axis)).normalized()
		if axis.is_zero_approx(): axis = Vector3.UP
		var side = along.cross(axis).normalized()
		var first = vertices.size()
		for j in SIDES:
			var a = TAU*j/SIDES
			var n = axis*cos(a)+side*sin(a)
			vertices.append(path[i]+n*.0036)
			normals.append(n)
			paints.append(tint)
			if i>0:
				var here = first+j
				var next = first+(j+1)%SIDES
				indices.append_array(PackedInt32Array([here-SIDES,here,next,next,next-SIDES,here-SIDES]))
