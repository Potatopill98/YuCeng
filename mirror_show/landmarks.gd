extends RefCounted
## Empty seats only. Each district has its own pennants and its own glass.
## They encode places, never seat values or a route.
const GOLD="ebbb68"
const BRASS="633321"
const IVORY="ffe0a3"
const LAMP="ffce78"
const PAINT=["bc1833","dc8752","198981","484bb0"]
const GLOW=["ff7462","ffcb72","68ffe1","a5afff"]
var anchors={}
var gilt=SurfaceTool.new()
var accept
var beacon

func _init():
	gilt.begin(Mesh.PRIMITIVE_TRIANGLES)

# Cut brass and painted wood appliques. The whole set shares one surface.
func relief(t,xy,z,tint):
	var points=PackedVector2Array()
	for i in range(0,xy.size(),2):points.append(Vector2(xy[i],xy[i+1]))
	var color=Color(tint).srgb_to_linear()
	var indices=Geometry2D.triangulate_polygon(points)
	if t.basis.determinant()>0.:indices.reverse()
	for j in indices:
		gilt.set_normal(t.basis.z.normalized())
		gilt.set_color(color)
		gilt.add_vertex(t*Vector3(points[j].x,points[j].y,z))

func star(t,x,y,z,r,tint):
	var xy=[]
	for i in 10:
		var a=i*PI/5.
		var arm=r*(1. if i%2==0 else .44)
		xy.append(x+arm*sin(a))
		xy.append(y+arm*cos(a))
	relief(t,xy,z,tint)

func trim(h,t,key,a,b,z,d):
	var center=(a+b)*.5
	h.put(t,key,Vector3(center.x,center.y,z),Vector3(a.distance_to(b)+.002,d,d),(b-a).angle())

func booth(h,t):
	var rear=t.origin.z<h.midpoint.z
	var area=(1 if rear else 0) if t.origin.x<0. else (2 if rear else 3)
	anchors[area]=t.origin
	for side in [-1.,1.]:
		var wing=t*Transform3D(Basis.IDENTITY.scaled(Vector3(side,1.,1.)),Vector3.ZERO)
		match area:
			0:velvet(h,wing)
			1:carousel(h,wing)
			2:box_office(h,wing)
			3:constellation(h,wing)

func velvet(h,t):
	# The gathered wings leave the central pane open even from one step away.
	for i in 9:
		var f=i/9.
		var k=(i+1)/9.
		var tone=["610b22","c61931","8a112a"][i%3]
		relief(t,[1.06+f*.46,2.85,1.06+k*.46,2.85,1.31+k*.21,1.4,
			1.11+k*.41,.18,1.11+f*.41,.18,1.31+f*.21,1.4],.124,tone)
		var x=f*1.5
		var u=k*1.5
		var y=2.82-.28*sin(f*PI)
		var v=2.82-.28*sin(k*PI)
		relief(t,[x,2.88,u,2.88,u,v,x,y],.139,tone)
		trim(h,t,GOLD,Vector2(x,y),Vector2(u,v),.157,.022)
		if not h.low_spec:h.put(t,LAMP,Vector3(x,y-.038,.153),Vector3.ONE*.039)
	h.put(t,GOLD,Vector3(1.41,1.37,.158),Vector3(.25,.067,.035),.16)
	trim(h,t,GOLD,Vector2(1.32,1.37),Vector2(1.18,1.16),.158,.021)
	relief(t,[1.18,1.19,1.26,.97,1.10,.97],.17,IVORY)

func carousel(h,t):
	h.put(t,GOLD,Vector3(1.247,1.506,.142),Vector3(.038,2.69,.038))
	for i in 11:
		h.put(t,BRASS,Vector3(1.247,.3+i*.238,.156),Vector3(.061,.032,.022),.72)
	# Painted carousel pony facing into the mirror. Boots, mane, velvet
	# saddle and eye are independent cut shapes on a turned pole.
	var horse=t.translated_local(Vector3(1.226,1.55,0.))
	relief(horse,[.15,.095,.26,.134,.31,.014,.29,-.129,.242,-.23,.234,-.077,.14,-.054],.165,"943b22")
	relief(horse,[-.212,.2,-.134,.314,-.128,.373,-.063,.305,.007,.193,.079,.105,
		.17,.119,.236,.038,.23,-.098,.16,-.175,.174,-.269,.111,-.269,
		.093,-.153,.132,-.063,.007,-.109,-.101,-.087,-.188,-.159,-.262,-.101,
		-.26,-.05,-.185,-.089,-.125,.017,-.143,.156,-.215,.101,-.264,.13,-.263,.181],.179,IVORY)
	relief(horse,[-.115,.3,-.023,.32,.078,.23,.033,.215,.124,.137,.064,.142,.126,.067,.023,.078],.181,"803024")
	relief(horse,[-.069,.099,.121,.111,.083,-.033,.008,-.061,-.055,-.019],.183,"af1826")
	star(horse,.025,.022,.186,.05,GOLD)
	h.put(horse,"14272a",Vector3(-.151,.218,.187),Vector3.ONE*.027)
	trim(h,horse,GOLD,Vector2(-.223,.206),Vector2(-.184,.113),.187,.013)
	trim(h,horse,BRASS,Vector2(-.191,.132),Vector2(-.035,.071),.19,.01)
	for i in 6:
		var x=i*.25
		relief(t,[x,2.85,x+.25,2.85,x+.25,2.661,x+.126,2.569,x,2.661],.134,IVORY if i%2==0 else "9a2034")
		h.put(t,LAMP,Vector3(x+.126,2.574,.155),Vector3.ONE*.055)

func box_office(h,t):
	relief(t,[1.142,.183,1.495,.183,1.495,2.84,1.142,2.84],.124,PAINT[2])
	for x in [1.15,1.47]:
		h.put(t,GOLD,Vector3(x,1.54,.156),Vector3(.027,2.66,.046))
	for i in 8:
		var f=i/8.
		var k=(i+1)/8.
		var a=Vector2(1.15*f,2.784-.45*f*f)
		var b=Vector2(1.15*k,2.784-.45*k*k)
		relief(t,[a.x,2.835,b.x,2.835,b.x,b.y,a.x,a.y],.127,PAINT[2])
		trim(h,t,GOLD,a,b,.153,.038)
		h.put(t,LAMP,Vector3(b.x,b.y+.006,.184),Vector3.ONE*.054)
	for i in 7:
		h.put(t,BRASS,Vector3(1.312,1.164+i*.185,.156),Vector3(.277,.041,.038))
		h.put(t,GOLD,Vector3(1.312,1.175+i*.185,.18),Vector3(.22,.011,.006))
	for i in 3:
		var ticket=t.translated_local(Vector3(1.24,.663+i*.124,.183+i*.005))
		h.put(ticket,"ebbb68",Vector3.ZERO,Vector3(.317,.156,.006),.17)
		star(ticket,-.05,-.016,.004,.06,"7e181d")
		for j in 4:h.put(ticket,BRASS,Vector3(.071,.058-j*.031,.005),Vector3(.008,.014,.005))

func constellation(h,t):
	for i in 4:
		var x=.24+i*.326
		var y=[2.65,2.434,2.62,2.196][i]
		trim(h,t,GOLD,Vector2(x,2.88),Vector2(x,y),.14,.014)
		star(t,x,y,.149,.189,GOLD)
		star(t,x,y,.152,.139,PAINT[3])
		h.put(t,LAMP,Vector3(x,y,.174),Vector3.ONE*.062)
	for i in 11:
		var a=i*.308
		var x=1.36-.22*sin(a)
		var y=.402+i*.142
		if i%3==1:star(t,x,y,.148,.113,IVORY)
		else:h.put(t,LAMP,Vector3(x,y,.154),Vector3.ONE*.043)

func chandelier(h):
	# High enough to clear jumping players. The short crystal pendants
	# sit above the mirror frames' sight line from the adjacent junctions.
	var center=Transform3D(Basis.IDENTITY,h.midpoint)
	h.put(center,GOLD,Vector3(0,3.09,0),Vector3(.09,.54,.09))
	h.put(center,LAMP,Vector3(0,2.832,0),Vector3(.24,.33,.24))
	var count=8 if h.low_spec else 12
	for i in count:
		var arm=center.rotated_local(Vector3.UP,TAU*i/count)
		trim(h,arm,GOLD,Vector2(0.,3.22),Vector2(.69,2.88),0.,.017)
		trim(h,arm,BRASS,Vector2(0.,2.82),Vector2(.46,2.727),0.,.055)
		trim(h,arm,GOLD,Vector2(.46,2.727),Vector2(.69,2.88),0.,.041)
		h.put(arm,GOLD,Vector3(.69,2.888,0),Vector3(.128,.056,.128))
		h.put(arm,LAMP,Vector3(.69,3.012,0),Vector3(.108,.214,.108))
		h.put(arm,GOLD,Vector3(.46,2.641,0),Vector3(.013,.143,.013))
		h.put(arm,"86ffdf",Vector3(.46,2.566,0),Vector3(.054,.101,.054))

func pennant(h,p,area):
	# Mounted off centre beside the ceiling rosette. Four hems are readable
	# without colour, with the same brass stud on both sides of the cloth.
	var t=Transform3D(Basis(Vector3.UP,PI*.25 if area%2==0 else PI*-.25),Vector3(p.x,3.411,p.z))
	t=t.translated_local(Vector3(.82,0.,0.))
	h.put(t,GOLD,Vector3.ZERO,Vector3(.697,.044,.044))
	for x in [-.24,.24]:
		h.put(t,BRASS,Vector3(x,.037,0),Vector3(.025,.123,.025))
	var hem=[
		[.28,-.72,0.,-.465,-.28,-.72],
		[.28,-.61,.147,-.61,.147,-.71,-.147,-.71,-.147,-.61,-.28,-.61],
		[.28,-.69,-.28,-.69],
		[.28,-.53,0.,-.734,-.28,-.53]
	][area]
	relief(t,[-.28,0.,.28,0.]+hem,0.,PAINT[area])
	for side in [-1.,1.]:
		h.put(t,GOLD,Vector3(.253*side,-.264,0),Vector3(.012,.528,.016))
		h.put(t,GOLD,Vector3(0.,-.292,side*.014),Vector3(.244,.244,.014),PI*.25)
		h.put(t,BRASS,Vector3(0.,-.292,side*.026),Vector3(.186,.186,.011),PI*.25)
	h.put(t,LAMP,Vector3(0.,-.292,0),Vector3(.086,.086,.159))

func build(h):
	chandelier(h)
	for lamp in h.lamps:
		var p=lamp.position
		var closest=INF
		var area=0
		for key in anchors:
			var d=Vector2(p.x-anchors[key].x,p.z-anchors[key].z).length()
			if d<closest:
				closest=d
				area=key
		lamp.light_color=lamp.light_color.lerp(Color(GLOW[area]),.83*(1.-smoothstep(3.,12.,closest)))
		if closest<3.:lamp.light_energy=1.6
		if closest>3. and closest<7.:pennant(h,p,area)
	# Painted and stamped elements share one draw even in the mirrors.
	var enamel=MeshInstance3D.new()
	enamel.mesh=gilt.commit()
	gilt=null
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.47
	mat.metallic=.18
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	enamel.material_override=mat
	enamel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(enamel)
	var check=Transform3D(Basis.IDENTITY,h.gate)
	h.put(check,BRASS,Vector3(0.,-.021,.113),Vector3(.63,.716,.094))
	h.put(check,"14272a",Vector3(0.,-.021,.17),Vector3(.57,.64,.037))
	for i in 12:
		h.put(check,GOLD,Vector3(.127*(i%3-1),.064-(i/3)*.096,.2),Vector3(.083,.058,.021))
	accept=h.letter(check,Vector3(0.,.184,.202),"待   票",.085,"ff9f75")
	beacon=OmniLight3D.new()
	beacon.position=h.gate+Vector3(0,.62,.96)
	beacon.light_color=Color("79ffcd")
	beacon.light_energy=2.6
	beacon.omni_range=4.6
	beacon.hide()
	h.add_child(beacon)

func illuminate(on):
	if beacon.visible==on:return
	beacon.visible=on
	accept.text="验   票" if on else "待   票"
	accept.modulate=Color("83ffd9" if on else "ff9f75")
