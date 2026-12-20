extends RefCounted

# Cross-sections of the tailored coat and the lathed brass lamp. Each section
# specifies height, width and depth radii, and offset toward the front.
const INK = "20231f"
const BRASS = "b68842"
const OXIDE = "57432b"
const LAPEL = "424039"
const COAT = "30312d"
var fringe = []
var chains = []
var beam_light
var inner

func profile(g,p,rows,color,folds=0,metal=false):
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg = 56
	for j in rows.size():
		var row = rows[j]
		var v = j/float(rows.size()-1)
		for i in seg+1:
			var a = i*TAU/seg
			var wave = 0.
			var hem = 0.
			if folds>0:
				wave = (.043*sin(a*folds+.3*v)+.014*cos(a*19.-v))*(1.-.6*v)
				hem = (.037*sin(a*7.)+.081*cos(a-.74))*(1.-v)**4.
			var pos = Vector3(sin(a)*row[1]*(1.+wave),row[0]+hem,cos(a)*row[2]*(1.+wave)+row[3])
			mesh.set_uv(Vector2(i/float(seg),v))
			mesh.add_vertex(pos)
			if j>0 and i>0:
				var k = j*(seg+1)+i
				for idx in [k-seg-2,k-1,k,k-seg-2,k,k-seg-1]: mesh.add_index(idx)
	mesh.generate_normals()
	var instance = MeshInstance3D.new()
	instance.mesh = mesh.commit()
	p.add_child(instance)
	instance.material_override = g.material(color,15 if metal else 14)
	return instance

func coat(g,trunk):
	profile(g,trunk,[
		[-.463,.287,.203,-.043],[-.448,.292,.211,-.04],[-.314,.264,.208,-.031],
		[-.12,.221,.163,-.019],[.02,.185,.14,0],[.16,.171,.131,0],
		[.31,.213,.152,0],[.47,.253,.162,.018],[.535,.286,.148,.016],
		[.581,.239,.136,.02],[.63,.134,.106,.023],[.655,.115,.097,.017]
	],COAT,13)
	profile(g,trunk,[[.572,.157,.126,.014],[.655,.158,.119,.009],[.717,.132,.11,0]],LAPEL,8)
	for s in [-1,1]:
		var flap = g.box(trunk,Vector3(s*.077,.466,.168),Vector3(.086,.317,.025),LAPEL,14)
		flap.rotation.z=-s*.39
		g.beam(trunk,Vector3(.02*s,.319,.179),Vector3(.155*s,.586,.148),.005,"8e774c")
		var patch = g.root3(trunk,Vector3(s*.127,.256,.13),.39*s)
		g.box(patch,Vector3.ZERO,Vector3(.112,.127,.023),INK,14)
		g.box(patch,Vector3(0,.046,.011),Vector3(.123,.038,.019),LAPEL,14)
		g.oval(patch,Vector3(0,.034,.023),Vector3(.017,.018,.01),BRASS,15)
		g.box(trunk,Vector3(s*.189,.592,.01),Vector3(.134,.022,.092),INK,14).rotation.z=-.16*s
		g.oval(trunk,Vector3(s*.158,.607,.041),Vector3(.03,.011,.028),BRASS,15)
		g.beam(trunk,Vector3(s*.064,.034,.147),Vector3(s*.121,-.419,.155),.006,"181914")
	for i in 6:
		g.oval(trunk,Vector3(.007,.119+i*.055,.161),Vector3(.022,.022,.014),BRASS,15)
	profile(g,trunk,[[.031,.196,.146,0],[.047,.198,.15,0],[.097,.194,.149,0]],"251b14")
	for s in [-1,1]:
		g.box(trunk,Vector3(.041*s,.065,.161),Vector3(.012,.059,.018),BRASS,15)
		g.box(trunk,Vector3(0,.065+.024*s,.161),Vector3(.086,.011,.018),BRASS,15)
	var tag = g.root3(trunk,Vector3(-.135,.391,.161),-.23)
	tag.rotation.z=-.138
	g.box(tag,Vector3.ZERO,Vector3(.107,.074,.009),"95763e",15)
	g.box(tag,Vector3(0,0,.006),Vector3(.097,.064,.006),"dac59d")
	g.label(tag,Vector3(0,.002,.012),"夜  班",.00037,"3b3023",true,false)
	g.box(tag,Vector3(0,.036,.011),Vector3(.032,.015,.018),INK)
	# Clothespin-thin keys hang from the belt, at different lengths.
	for j in 4:
		var key = g.root3(trunk,Vector3(.141+j*.014,.063,.123))
		var length = .103+j*.021
		g.beam(key,Vector3.ZERO,Vector3(.021,-length,.052),.005,"b3996d")
		g.box(key,Vector3(.03,-length,.052),Vector3(.03,.018,.012),BRASS,15)
		chains.append(key)

func lantern(g,trunk,skull):
	skull.position+=Vector3(.035,.122,.136)
	for i in 7:
		var f=i/6.
		var ax=Vector3(.01*f,.63+.205*f,.034+.083*f)
		g.uniform(trunk,ax,.066,.076,.022,BRASS if i%2 else "302817",15)
	profile(g,skull,[
		[-.104,.236,.236,0],[-.077,.239,.239,0],[-.055,.213,.213,0],
		[.004,.163,.163,0],[.057,.118,.118,0],[.106,.113,.113,0],
		[.125,.097,.097,0],[.133,.054,.054,0],[.145,.048,.048,0],[.149,.001,.001,0]
	],"3d4233",0,true)
	g.uniform(skull,Vector3(0,-.094,0),.244,.242,.018,BRASS,15)
	g.uniform(skull,Vector3(0,.099,0),.116,.118,.011,"9c8356",15)
	g.uniform(skull,Vector3(0,-.107,0),.227,.225,.011,"1c1914")
	g.uniform(skull,Vector3(0,-.115,0),.177,.179,.015,"cf9d55",15)
	g.uniform(skull,Vector3(0,-.125,0),.154,.155,.012,"553623",15)
	g.oval(skull,Vector3(0,-.131,0),Vector3(.28,.048,.28),"e5a44d",-1,.75)
	inner = g.oval(skull,Vector3(0,-.151,0),Vector3(.128,.14,.128),"ffe3a4",-1,2.75)
	for j in 12:
		var rib = g.root3(skull,Vector3.ZERO,j*TAU/12.)
		g.beam(rib,Vector3(0,-.076,.228),Vector3(0,.061,.114),.005,"8f774b",15)
		g.oval(rib,Vector3(0,-.106,.21),Vector3(.018,.013,.018),BRASS,15)
		if j%2==0:
			g.beam(rib,Vector3(0,-.115,.16),Vector3(0,-.232,.076),.006,OXIDE,15)
			g.beam(rib,Vector3(0,-.232,.076),Vector3(0,-.232,0),.005,OXIDE,15)
	for j in 11:
		var ang = j*TAU/11.
		var strip = g.root3(skull,Vector3(.211*cos(ang),-.113,.211*sin(ang)),PI/2.-ang)
		var size = .087+.104*(.5+.5*sin(ang*4.))+.082*maxf(0.,-sin(ang))
		g.box(strip,Vector3(0,-size*.5,0),Vector3(.028,size,.003),"c6ad7d")
		for i in 3: g.box(strip,Vector3(0,-size*.67-.008*i,.002),Vector3(.019,.004,.001),"503c25")
		fringe.append(strip)
	var lamp = g.light(skull,Vector3(0,-.274,0),"ffa54d",.22,1.76)
	beam_light = SpotLight3D.new()
	skull.add_child(beam_light)
	beam_light.position = Vector3(0,-.24,0)
	beam_light.rotation.x = -PI*.5
	beam_light.spot_angle = 28.
	beam_light.spot_range = 6.8
	beam_light.light_energy = 1.6
	beam_light.light_color = Color("ffbd74")
	return lamp

func sleeve(g,arm,elbow,s,length):
	g.oval(arm,Vector3(0,.009,0),Vector3(.199,.172,.215),COAT,14)
	for j in 4:
		var ring = g.uniform(arm,Vector3(0,-length+.029*j,0),.071,.074,.022,COAT,14)
		ring.rotation.x = .16*sin(j*1.8)
	g.uniform(elbow,Vector3(0,-.017,0),.076,.071,.06,COAT,14)
	g.uniform(elbow,Vector3(0,-length+.012,0),.061,.064,.054,INK,14)
	g.uniform(elbow,Vector3(0,-length+.041,0),.059,.06,.009,BRASS,15)
	var hand = g.root3(elbow,Vector3(0,-length-.058,0),s*.5)
	g.oval(hand,Vector3.ZERO,Vector3(.11,.177,.069),"584635",14)
	g.beam(hand,Vector3(-s*.036,.016,.005),Vector3(-s*.073,-.089,.054),.014,"937459")
	for j in 4:
		var off = j-1.5
		var c = Vector3(off*.027,-.067,0)
		var tip = Vector3(off*.037,-.162+.019*abs(off),.023)
		g.beam(hand,c,tip,.0117,"ae9272")
		g.oval(hand,tip,Vector3(.026,.034,.029),"75624e")
		g.beam(hand,tip,tip+Vector3(.003*off,-.062,.043),.0095,"b19c79")

func pose(dt,t,cycle,weight):
	for j in fringe.size():
		fringe[j].rotation.x = -.11-.16*sin(t*2.9+j)+.11*sin(cycle*2.+j)
		fringe[j].rotation.z = .12*cos(t*2.3+j)
	for j in chains.size():
		chains[j].rotation.x = -.15-.16*j-.2*cos(cycle+j*.4)
	beam_light.light_color = Color("ffbd74").lerp(Color("ff673e"),weight)
