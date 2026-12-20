extends "res://roofline/ward.gd"
## Maintenance roofs, the actual route, exterior line, protected duct and handover.
const D=Pathway
const DUSK=Color("#a8aca4")

func hut(p:Vector3,w:float,d:float,h:float,turn:float=0.,hard:=true)->void:
	var u:=Basis(Vector3.UP,turn)
	var v:=Vector3(.0,turn,.0)
	var horiz:=absf(sin(turn))>.8
	if hard:solid(site,p+Vector3.UP*h*.5,Vector3(d if horiz else w,h,w if horiz else d))
	box(p+Vector3.UP*h*.5,Vector3(w,h,d),DUSK,.214,false,v)
	box(p+Vector3.UP*.442,Vector3(w+.047,.884,d+.047),WORN,.213,false,v)
	box(p+Vector3.UP*.892,Vector3(w+.069,.089,d+.069),BLUE,.421,false,v)
	box(p+Vector3.UP*.118,Vector3(w+.023,.23,d+.056),RUST,.432,false,v)
	box(p+Vector3.UP*h,Vector3(w+.438,.215,d+.432),WEATHER,.23,false,v)
	box(p+Vector3.UP*(h+.112),Vector3(w+.512,.047,d+.516),GUM,.461,false,v)
	var front:=p+u*Vector3(.0,.0,d*.5+.057)
	var door:=front-u*Vector3(.22*w,.0,.0)
	box(door+Vector3.UP*1.112,Vector3(1.198,2.224,.155),GUM,.447,false,v)
	box(door+Vector3.UP*1.08+u*Vector3.BACK*.09,Vector3(1.029,2.16,.035),BLUE,.422,false,v)
	box(door+Vector3.UP*1.688+u*Vector3.BACK*.12,Vector3(.701,.513,.038),PAPER,.907,false,v)
	for k in 5:box(door+u*Vector3(-.34+k*.17,1.688,.147),Vector3(.022,.549,.036),GUM,.418,false,v)
	for k in 4:box(door+u*Vector3(.0,.409+k*.057,.141),Vector3(.629,.031,.039),GUM,.454,false,v)
	rod(group,door+u*Vector3(.246,.993,.173),door+u*Vector3(.439,.993,.173),.035,SIGNAL)
	var wp:=front+u*Vector3(w*.218,.0,.063)
	box(wp+Vector3.UP*1.685,Vector3(w*.328,1.152,.121),GUM,.399,false,v)
	box(wp+Vector3.UP*1.699+u*Vector3.BACK*.068,Vector3(w*.308,1.03,.042),WORN,.681,false,v)
	for y:float in [.0,.378]:
		box(wp+u*Vector3(.0,1.744+y,.102),Vector3(w*.331,.037,.031),BLUEGREY,.435,false,v)
	for j in 5:
		box(wp+u*Vector3(((j/4.)-.5)*w*.305,1.716,.123),Vector3(.02,1.024,.019),BLUEGREY,.454,false,v)
	fixture(door+u*Vector3(.0,2.53,.044),turn)
	for side:float in [-1.,1.]:
		var foot:=front+u*Vector3(side*(w*.5-.146),.0,.04)
		pipe(group,foot+Vector3.UP*h*.5,.078,h,BLUE)
		for level in [.41,1.274,2.013,2.876]:
			pipe(group,foot+Vector3.UP*level,.103,.074,RUST)

func sleeper(a:float,b:float,z:float,positions:bool)->void:
	var n:=ceili((b-a)/.455)
	for j in n:
		var x:=lerpf(a,b,(j+.5)/n)
		var at:=Vector3(x,.007,z)
		if not positions:at=Vector3(z,.007,x)
		var size:=Vector3(.033,.013,2.27)
		if not positions:size=Vector3(2.26,.013,.033)
		box(at,size,BLUEGREY,.511)
		if j%3==0:
			if positions:
				box(at-Vector3.UP*.334,Vector3(.15,.294,2.556),STEEL,.45)
			else:
				box(at-Vector3.UP*.334,Vector3(2.49,.294,.15),STEEL,.45)

func skyline_walk()->void:
	section("Hinges")
	roof(-4.8,3.,-13.,8.)
	along_x(8.,-4.8,3.,true)
	along_z(-4.8,-13.,8.,true)
	along_x(-13.,-4.8,3.)
	along_z(3.,-13.,D.Z0-1.046)
	along_z(3.,D.Z0+1.046,8.)
	hut(Vector3(-3.44,.0,.43),5.73,2.32,3.31,HALF)
	spindle(Vector3(-3.48,3.431,.0),2.69,false)
	lathe(Vector3(-2.985,.0,-9.051),2.085,2.806,FOG)
	# A decommissioned aerial, wire hanging slack and a child-sized stool.
	spindle(Vector3(1.88,.0,2.839),4.132)
	hut(Vector3(-.03,.0,7.28),4.56,1.264,3.123,PI)
	plaque(group,Vector3(-.0,2.377,6.558),Vector2(2.33,.538),"总务处　屋面交接","ROOF HANDOVER",.00584,PI)
	enamel(Vector3(.0,1.466,-11.267),"试　轨　　东","PRACTICE   /   EAST",1.671,.00572,.0,PAPER)
	enamel(Vector3(1.862,1.783,-10.81),"试轨","PRACTICE",.865,.00591,-HALF)
	mark(Vector3(.0,.0,3.021),Vector3(.0,.0,-8.592))
	bay(Vector3(D.X0.x,.0,D.Z0),true,true)
	lamp(site,Vector3(-1.568,2.34,1.624),2.143,5.54,Color("#ffb267"))
	section("Practice")
	rail(1.695,11.14,D.Z0)
	net(3.,9.8,D.Z0-1.64,D.Z0+1.58)
	bay(Vector3(D.X0.y,.0,D.Z0),false,true)
	# A low, visible catch line. It is not a solid bypass above the mesh.
	for k in 3:
		rod(group,Vector3(3.,-.988,D.Z0-.844+k*.833),Vector3(9.8,-.988,D.Z0-.844+k*.833),.033,YELLOW)
	section("Telecom")
	roof(9.8,17.,-32.,-5.5)
	along_x(-5.5,9.8,17.,true)
	along_z(9.8,-32.,D.Z0-1.046)
	along_z(9.8,D.Z0+1.046,-5.5)
	along_z(17.,-32.,D.Z1-1.046)
	along_z(17.,D.Z1+1.046,-5.5,true)
	along_x(-32.,9.8,12.27)
	along_x(-32.,14.73,17.)
	lathe(Vector3(15.012,.0,-14.224),2.813,3.436,WORN)
	hut(Vector3(11.184,.0,-19.46),5.768,2.145,2.953,HALF)
	spindle(Vector3(11.064,3.068,-20.937),3.964,false)
	spindle(Vector3(10.84,.0,-27.033),4.641)
	mark(Vector3(12.923,.0,-10.134),Vector3(13.294,.0,-23.837))
	mark(Vector3(13.5,.0,-26.574),Vector3(13.5,.0,-31.074),true,MINT)
	enamel(Vector3(13.991,1.87,-5.86),"回廊　北行","NORTH PASSAGE",1.82,.00588,PI)
	enamel(Vector3(15.584,1.64,-23.932),"外轨　　换握","RAIL + TRANSFER",1.941,.00587,.0,SIGNAL)
	enamel(Vector3(11.736,1.256,-29.978),"内廊","LOW DECK",.946,.00639,.0,MINT)
	enamel(Vector3(15.286,2.197,-27.341),"外轨","OUTER RAIL",.926,.00555,-HALF,SIGNAL)
	enamel(Vector3(13.458,2.438,-31.498),"内廊　　低身","INNER  /  DUCK",2.57,.0061,.0,MINT)
	bay(Vector3(17.,.0,D.Z1),true)
	bay(Vector3(35.,.0,D.Z2),false)
	section("Transfer")
	catch_eye(-1.,D.Z1)
	catch_eye(1.,D.Z2)
	rail(15.612,D.SLOT-.538,D.Z1)
	rail(D.SLOT+.538,36.36,D.Z2)
	net(17.,D.SLOT-.84,D.Z1-1.529,D.Z1+1.553)
	net(D.SLOT-.84,D.SLOT+.84,D.Z2-1.526,D.Z1+1.553)
	net(D.SLOT+.84,35.,D.Z2-1.526,D.Z2+1.56)
	for s:float in [-1.,1.]:
		var x:float=D.SLOT+s*.669
		var pt:=Vector3(x,2.645,D.Z1-D.OFFSET)
		rod(group,pt+Vector3.BACK*.313,pt-Vector3.BACK*(D.Z1-D.Z2+.318),.107,WORN)
		for z:float in [D.Z1,D.Z2]:
			var h:=Vector3(x,D.GRAB_Y,z-D.OFFSET)
			var roof_top:=Vector3(x,2.645,z-D.OFFSET)
			pipe(group,roof_top,.189,.138,BLUEGREY,BAR)
			if (s<0. and z==D.Z1) or (s>0. and z==D.Z2):
				var anchor:=h+Vector3(.0,.0,-.21)
				rod(group,anchor,roof_top,.068,BLUEGREY)
				rod(group,anchor,h,.059,RUST)
				pipe(group,roof_top-Vector3.UP*.28,.079,.167,SIGNAL,Vector3.ZERO,.887)
			box(roof_top+Vector3.UP*.132,Vector3(.211,.151,.62),GUM,.472)
			box(roof_top+Vector3.UP*.148,Vector3(.222,.082,.433),SIGNAL,.961)
		var anchor:=Vector3(D.SLOT+s*.77,2.78,D.Z1-D.OFFSET)
		rod(group,anchor,anchor+Vector3.FORWARD*(D.Z1-D.Z2),.029,BLUE)
	for z:float in [D.Z1,D.Z2]:
		box(Vector3(D.SLOT,2.787,z-D.OFFSET),Vector3(1.725,.186,.14),BLUE,.478)
		for i in 3:box(Vector3(D.SLOT+(i-1)*.212,2.779,z-D.OFFSET),Vector3(.079,.191,.161),SW,.399)
	plaque(group,Vector3(D.SLOT,2.459,(D.Z1+D.Z2)*.5-.46),Vector2(1.471,.471),"横　移","SHUTTLE",.00541,-HALF,SIGNAL)
	var cart:=named(site,"Shuttle",Vector3(D.SLOT,D.GRAB_Y,D.Z1-D.OFFSET))
	pipe(cart,Vector3.ZERO,.096,1.081,SIGNAL,ARC,.817)
	for s:float in [-1.,1.]:
		for j in 3:pipe(cart,Vector3(s*(.136+j*.078),.0,.0),.103,.033,GUM,ARC)
		rod(cart,Vector3(s*.481,.0,-.056),Vector3(s*.669,1.327,.0),.06,SIGNAL)
		pipe(cart,Vector3(s*.669,1.315,.0),.23,.13,STEEL,ARC)
		pipe(cart,Vector3(s*.669,1.315,.0),.163,.157,RUST,ARC)
		pipe(cart,Vector3(s*.669,1.315,.0),.067,.166,PAPER,ARC,.816)

func catch_eye(side:float,z:float)->void:
	# At the far end, the rail itself would be hidden by the bar at eye
	# height. A pair of low brass saddles shows where the rail continues.
	var stem:=Vector3(D.SLOT+side*.748,D.GRAB_Y-.531,z-D.OFFSET-.169)
	rod(group,stem,stem+Vector3.RIGHT*side*2.05,.081,SW,.861)
	for d:float in [.0,.493,1.971]:
		var p:=stem+Vector3.RIGHT*side*d
		rod(group,p,p+Vector3.UP*.387,.072,BLUE,.447)
		pipe(group,p,.137,.217,GUM,ARC,.427)
		pipe(group,p,.155,.096,SIGNAL,ARC,.912)
	for j in 2:
		var p:=stem+Vector3.RIGHT*side*(j*.493)+Vector3.BACK*.097
		for i in 12:
			var a:=i*TAU/12.
			var b:=(i+1)*TAU/12.
			var u:=Vector3(cos(a),sin(a),.0)*.154
			var v:=Vector3(cos(b),sin(b),.0)*.154
			rod(group,p+u,p+v,.058,SIGNAL,.953)
		pipe(group,p-Vector3.BACK*.071,.256,.027,BLUEGREY,BAR,.421)
		pipe(group,p-Vector3.BACK*.031,.097,.044,SW,BAR,.869)

func inner_pass()->void:
	section("Porch")
	var a:=D.HATCH.x
	var b:=D.HATCH.y
	var across:=D.HALL_Z
	for x:float in [13.5,38.7]:
		footprint(x-1.23,x+1.23,-43.2,-32.,.0,.226,WORN,.308)
		sleeper(-43.2,-32.,x,false)
		along_z(x-1.23,-43.2,-32.)
		along_z(x+1.23,-43.2,-32.)
		mark(Vector3(x,.018,-32.78),Vector3(x,.018,-42.61),true,MINT)
	footprint(12.27,39.93,-45.6,-43.2,.0,.23,BLUE,.308)
	sleeper(12.27,39.93,across,true)
	along_x(-45.6,12.27,39.93)
	along_x(-43.2,14.73,37.47)
	along_z(12.27,-45.6,-43.2)
	along_z(39.93,-45.6,-43.2)
	# Physical rigid beam: no invisible gate, no scripted compression or timeout.
	footprint(a,b,-45.583,-43.217,1.618,.292,GUM,.431)
	for x:float in [a,b]:
		var flank:float=1. if x==b else -1.
		for sign_z:float in [-1.,1.]:
			var p:=Vector3(x,.0,across+sign_z*1.097)
			box(p+Vector3.UP*.861,Vector3(.149,1.722,.107),WORN,.542,true)
			for j in 4:
				box(p+Vector3.UP*(.314+j*.349),Vector3(.152,.127,.12),SIGNAL,.31)
		enamel(Vector3(x+flank*.059,2.037,across),"管廊　　低身","DUCK  /  PIPE BAY",2.356,.00576,flank*HALF,MINT)
		for i in 9:
			box(Vector3(x+flank*.07,1.464,across+(i-4)*.223),Vector3(.052,.227,.106),SIGNAL if i%2 else GUM,.339,false,Vector3(.233,.0,.0))
	for j in 7:
		var x:=lerpf(a+.63,b-.63,j/6.)
		box(Vector3(x,1.293,across),Vector3(.178,.052,2.292),WORN,.448)
		box(Vector3(x,1.254,across),Vector3(.076,.031,.641),PAPER if j%2 else MINT,2.)
		for side:float in [-1.,1.]:
			var p:=Vector3(x,.667,across+side*1.147)
			box(p,Vector3(.079,1.364,.071),WORN,.538)
			rod(group,p+Vector3(.0,.547,.0),p+Vector3(1.034,-.515,.0),.047,RUST)
			box(p+Vector3.UP*.497,Vector3(.313,.183,.082),GUM,.413)
		if j in [1,5]:lamp(site,Vector3(x,1.057,across),.427,3.23,Color("#b3ddcc"))
	for i in 4:
		pipe(group,Vector3((a+b)*.5,1.945,across+(i-1.5)*.537),.479,b-a+.844,BLUEGREY if i%2 else RUST,ARC)
		for j in 5:
			pipe(group,Vector3(lerpf(a,b,j*.25),1.945,across+(i-1.5)*.537),.501,.079,WORN,ARC)
	mark(Vector3(14.323,.018,across),Vector3(37.437,.018,across),true,MINT)

func collection()->void:
	section("Laundry")
	roof(35.,46.,-32.,-5.5)
	along_z(35.,-32.,D.Z2-1.046)
	along_z(35.,D.Z2+1.046,-5.5)
	along_x(-32.,35.,37.47)
	along_x(-32.,39.93,46.,true)
	along_x(-5.5,35.,46.)
	along_z(46.,-32.,-9.94,true)
	along_z(46.,-7.36,-5.5)
	lathe(Vector3(37.699,.0,-20.277),4.075,3.044,FOG)
	hut(Vector3(44.417,.0,-15.019),7.878,2.624,3.541,-HALF)
	spindle(Vector3(44.08,3.66,-16.66),3.32,false)
	lathe(Vector3(43.884,.0,-28.178),2.424,3.473,BLUE)
	enamel(Vector3(42.118,1.592,-26.393),"收衣台　南行","SOUTH   /   LAUNDRY",2.492,.00584,-HALF,SW)
	enamel(Vector3(40.429,1.982,-6.291),"收衣台","LINE DECK",1.669,.00556,PI)
	mark(Vector3(40.736,.0,-25.034),Vector3(40.947,.0,-10.913))
	mark(Vector3(41.661,.0,-8.65),Vector3(44.962,.0,-8.65))
	for p:Vector3 in [Vector3(42.164,.0,-23.636),Vector3(38.6,.0,-13.662)]:
		# Freestanding cage for the roof's return air, hitbox flush with cabinet.
		box(p+Vector3.UP*.51,Vector3(.737,1.018,.913),BLUEGREY,.433,true)
		for j in 8:
			box(p+Vector3(.0,.149+j*.103,.48),Vector3(.653,.053,.081),FOG,.483,false,Vector3(.368,.0,.0))
		box(p+Vector3.UP*1.053,Vector3(.819,.082,1.028),WEATHER,.401)
	section("CableTray")
	footprint(46.,56.,-9.94,-7.36,.0,.232,STEEL,.301)
	sleeper(46.,56.,-8.65,true)
	along_x(-9.94,46.,56.)
	along_x(-7.36,46.,56.)
	mark(Vector3(46.52,.018,-8.65),Vector3(55.491,.018,-8.65))
	for k in 5:
		var x:=46.28+2.356*k
		for side:float in [-1.,1.]:
			var post:=Vector3(x,.0,-8.65+side*1.241)
			pipe(group,post+Vector3.UP*1.452,.059,2.934,STEEL)
			if k%2==0:fixture(post+Vector3.UP*2.23,.0 if side<0. else PI,false)
		box(Vector3(x,2.854,-8.65),Vector3(.088,.146,2.59),WORN,.436)
		if k<4:
			for side:float in [-1.,1.]:
				rod(group,Vector3(x,2.869,-8.65+side*1.241),Vector3(x+2.356,2.869,-8.65-side*1.241),.04,RUST)
	section("Lookout")
	roof(56.,69.,-16.71,-1.34)
	along_z(56.,-16.71,-9.94)
	along_z(56.,-7.36,-1.34)
	along_x(-16.71,56.,61.445,true)
	along_x(-16.71,64.558,69.,true)
	along_x(-1.34,56.,69.)
	along_z(69.,-16.71,-1.34)
	# Coats are beside the handover door; inspecting them never powers it.
	hut(Vector3(58.413,.0,-14.438),3.906,3.539,3.336)
	spindle(Vector3(58.69,3.441,-14.489),3.337,false)
	lathe(Vector3(59.781,.0,-4.042),2.943,2.279,WEATHER)
	mark(Vector3(56.498,.0,-8.655),Vector3(61.49,.0,-8.655))
	mark(Vector3(63.016,.0,-10.816),Vector3(63.016,.0,-12.397))
	cups(Vector3(67.91,.0,-11.249))
	# Wire metal lip prevents walking through the hanging garment.
	fence(Vector3(67.16,.0,-12.267),Vector3(67.16,.0,-5.68),STEEL)
	along_x(-12.267,67.16,69.)
	along_x(-5.68,67.16,69.)
	for j in 2:
		var x:=61.443+3.119*j
		box(Vector3(x,1.461,-15.025),Vector3(.231,2.922,4.036),BLUE,.194,true)
		box(Vector3(x,1.632,-12.946),Vector3(.172,1.427,.035),SIGNAL,.388)
		fixture(Vector3(x,2.173,-12.913),.0,false)
		box(Vector3(63.,.011,-14.256-j*.882),Vector3(2.819,.02,.216),GUM,.43)
		box(Vector3(63.,.025,-14.256-j*.882),Vector3(2.819,.012,.139),SIGNAL,.961)
	box(Vector3(63.,2.809,-15.025),Vector3(3.225,.218,4.035),WORN,.202,true)
	stairwell()
	plaque(group,Vector3(63.,2.702,-12.893),Vector2(2.686,.492),"交　班　口","SHIFT HANDOVER",.00615,.0,PAPER)
	for i in 8:box(Vector3(63.,2.641,-13.508-.377*i),Vector3(1.883,.044,.061),MINT if i%2==0 else BLUE,.913)
	lamp(site,Vector3(63.,2.142,-13.624),1.49,5.363,Color("#a1dcd1"))

func stairwell()->void:
	# The crossing ends at the second stripe, but it leads somewhere. The
	# lit landing, grilles and turning handrail have real depth behind it.
	section("Handover")
	box(Vector3(63.,2.806,-18.986),Vector3(3.224,.21,4.201),DUSK,.212)
	box(Vector3(63.,2.563,-16.818),Vector3(2.974,.286,.208),BLUE,.418)
	box(Vector3(63.,2.475,-16.716),Vector3(1.658,.044,.061),PAPER,2.)
	for side:float in [-1.,1.]:
		var x:=63.+1.558*side
		box(Vector3(x,.712,-18.978),Vector3(.235,4.48,4.048),DUSK,.215)
		box(Vector3(x-.048*side,-.646,-18.997),Vector3(.224,1.955,4.047),WORN,.233)
		box(Vector3(x-.076*side,.36,-18.989),Vector3(.225,.077,4.053),BLUE,.419)
		box(Vector3(x-.219*side,1.273,-16.793),Vector3(.197,2.546,.292),BLUEGREY,.425)
		box(Vector3(x-.254*side,1.405,-16.628),Vector3(.055,2.074,.054),SIGNAL,.835)
		box(Vector3(x-.295*side,1.21,-17.336),Vector3(.111,2.402,1.146),BLUE,.442)
		box(Vector3(x-.355*side,1.761,-17.389),Vector3(.052,.615,.406),PAPER,.893)
		for y in [.326,1.214,2.17]:
			pipe(group,Vector3(x-.35*side,y,-16.749),.085,.167,STEEL)
		var p:=Vector3(63.+side*.932,1.019,-16.726)
		var q:=p+Vector3(.0,-1.49,-3.114)
		rod(group,p+Vector3.BACK*.419,p,.064,RUST)
		rod(group,p,q,.064,RUST)
		rod(group,q,q+Vector3.FORWARD*.703,.064,RUST)
		for j in 11:
			var pin:=p.lerp(q,j*.1)
			rod(group,pin,pin-Vector3.UP*1.045,.061 if j%5==0 else .029,BLUEGREY)
	# Down-going treads, landing, old glass framing below the stormhood.
	for j in 10:
		box(Vector3(63.,-.113-.149*j,-16.868-j*.31),Vector3(2.321,.226,.312),WEATHER,.22)
		box(Vector3(63.,.011-.149*j,-16.763-j*.31),Vector3(2.321,.023,.051),BLUEGREY,.504)
	box(Vector3(63.,-1.586,-20.392),Vector3(2.91,.192,1.212),WORN,.221)
	box(Vector3(63.,-.65,-20.97),Vector3(3.131,2.274,.18),WORN,.216)
	box(Vector3(63.,2.471,-20.97),Vector3(3.131,.623,.191),DUSK,.217)
	box(Vector3(63.,.478,-20.926),Vector3(3.132,.085,.302),BLUE,.474)
	for j in 7:
		var x:=61.635+.455*j
		box(Vector3(x,1.312,-20.933),Vector3(.047,1.724,.096),BLUEGREY,.42)
		if j!=6:
			# Top lights open to the actual skyline. Lower panes are frosted.
			box(Vector3(x+.226,.782,-20.978),Vector3(.428,.571,.031),PAPER if j!=4 else SW,.886)
	for h in [1.096,1.914]:
		box(Vector3(63.,h,-20.948),Vector3(2.805,.043,.114),BLUEGREY,.447)
	rod(group,Vector3(62.068,-.471,-20.543),Vector3(63.923,-.471,-20.543),.062,RUST)
	lamp(site,Vector3(62.823,.724,-18.682),1.546,3.396,Color("#ffba71"))
