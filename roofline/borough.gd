extends "res://roofline/works.gd"
## Bake-time-only skyline, drying lines, garments, gloves. No raster panoramas.
const Pattern=preload("res://roofline/needlework.gd")
const WARM=Color("#f4b47b")
var uniforms:=0
var seams:=0

func suspended(name0:String,nearby:bool,places:Array[Transform3D])->void:
	var pattern:=Pattern.new()
	var cluster:=MultiMesh.new()
	cluster.transform_format=MultiMesh.TRANSFORM_3D
	cluster.mesh=pattern.shape(not nearby)
	cluster.instance_count=places.size()
	seams+=pattern.triangles*places.size()
	var batch_node:=MultiMeshInstance3D.new()
	batch_node.name=name0
	batch_node.multimesh=cluster
	batch_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch_node.set_meta("coats",places)
	site.add_child(batch_node)
	uniforms+=places.size()

func hanger(p:Vector3,detail:bool)->void:
	var top:=p+Vector3(.0,.197,-.342)
	var ends:=[top+Vector3(.0,-.189,-.342),top+Vector3(.0,-.189,.342)]
	rod(group,top,top+Vector3.UP*.101,.021,RUST)
	for t:Vector3 in ends:rod(group,t,top,.034,YELLOW)
	if detail:
		rod(group,ends[0],ends[1],.019,RUST)
		pipe(group,top+Vector3.UP*.109,.081,.055,SIGNAL,ARC)
		for off in [-.4,.476,.528]:
			box(top+Vector3(.0,.107,off),Vector3(.035,.149,.039),YELLOW,.303,false,Vector3(.16,.0,.0))

func laundry()->void:
	section("Clothesline")
	var p:=D.MARK+Vector3(.0,.484,.341)
	suspended("Near",true,[Transform3D(Basis.IDENTITY,p)])
	hanger(p,true)
	rod(group,Vector3(p.x,p.y+.3,-11.972),Vector3(p.x,p.y+.3,-5.966),.018,GUM)
	for z in [-11.972,-5.966]:
		pipe(group,Vector3(p.x,1.288,z),.073,2.576,BLUE)
		pipe(group,Vector3(p.x,2.495,z),.125,.063,RUST)
		pipe(group,Vector3(p.x,.096,z),.139,.192,STEEL)
		rod(group,Vector3(p.x,.0,z-.466),Vector3(p.x,.759,z),.044,BLUE)
	# Three plain clothes pins, a stationary tea towel and the closed cups
	# offer scale and independent evidence that nothing else was blown about.
	for j in 2:
		var t:=Vector3(p.x,2.23,-7.433+j*.354)
		box(t,Vector3(.047,.594,.321),SW if j==0 else WEATHER,.635)
		for k in 3:box(t+Vector3(-.029,-.241+k*.037,.0),Vector3(.023,.022,.325),BLUE,.64)
		for side:float in [-1.,1.]:box(t+Vector3(.0,.297,side*.117),Vector3(.071,.117,.024),RUST,.449)
	lamp(site,Vector3(66.782,2.596,-9.131),1.615,4.151,Color("#ffc587"))
	fixture(Vector3(67.977,2.373,-11.962),-HALF,true)
	var rows:Array[Transform3D]=[]
	for tier in 3:
		var x:=D.FAR_X if tier==0 else 78.426+tier*7.331
		var z:=-9.391
		var base:=.224 if tier==0 else .309+tier*3.036
		var lo:=z-19.08
		var hi:=z+19.08
		footprint(x-.373,x+4.906,lo,hi,base-.692,53.228,FOG,.755,false)
		footprint(x-.53,x+5.08,lo,hi,base-.564,.209,DUSK,.213,false)
		# Each stepped washing deck stands out against a lit recess.
		box(Vector3(x+1.61,base+1.145,z),Vector3(.2,3.507,38.221),BLUEGREY,.202)
		box(Vector3(x+1.56,base+2.846,z),Vector3(1.367,.221,38.212),GUM,.48)
		var h:=base+2.156
		rod(group,Vector3(x,h,lo),Vector3(x,h,hi),.034,BLUE)
		for j in 15:
			var from:=Vector3(x,h-.3,lo+1.282+j*2.49)
			var middle:=from+Vector3(.0,.0,-.342)
			if tier==0:
				# A nearer quiet run of frosted lights; no mullion through the moving cuffs.
				box(middle+Vector3(1.428,-.651,.0),Vector3(.06,2.363,2.484),Color("#ffdda6"),2.)
			else:
				box(middle+Vector3(1.423,-.654,.0),Vector3(.057,2.272,2.21),WARM if j%3 else PAPER,.916)
				box(middle+Vector3(1.329,-.682,-.719),Vector3(.102,2.318,.058),BLUEGREY,.471)
			box(middle+Vector3(1.333,.298,.0),Vector3(.112,.059,2.267),BLUEGREY,.514)
			if j%2==0:
				pipe(group,Vector3(x,base+.818,from.z-1.284),.068,2.893,STEEL)
				box(Vector3(x+1.431,base+1.066,from.z-1.581),Vector3(.66,3.398,.149),DUSK,.223)
			if tier==0 and j in [2,7,12]:continue
			hanger(from,false)
			rows.append(Transform3D(Basis.IDENTITY,from))
		for s:float in [-1.,1.]:
			spindle(Vector3(x+2.879,base+2.914,z+14.293*s),4.321,false)
	suspended("Far",false,rows)

func quarter(x:float,z:float,w:float,d:float,h:float,nearby:bool)->void:
	var shade:=seed0.randf_range(.0,1.)
	var tint:=Color("#657278").lerp(Color("#a59383"),shade)
	box(Vector3(x,(h-78.)*.5,z),Vector3(w,h+78.,d),tint,.755)
	box(Vector3(x,h+.114,z),Vector3(w+.363,.236,d+.358),BLUEGREY,.401)
	box(Vector3(x+.138*w,h+1.229,z-.102*d),Vector3(.39*w,2.387,.433*d),tint.darkened(.11),.223)
	if nearby:
		var front:=1. if z<-25. else -1.
		var side:=1. if x<18. else -1.
		lathe(Vector3(x-.194*w,h+.227,z+.243*d),2.268,2.196,tint,false)
		spindle(Vector3(x+.13*w,h+2.436,z-.124*d),3.11+shade*3.247,false)
		for s:float in [-1.,1.]:
			box(Vector3(x+s*(w*.5-.252),h-16.19,z+front*(d*.5+.069)),Vector3(.211,32.59,.219),BLUEGREY,.234)
		for j in 8:
			var height:=h-.337-j*3.01
			box(Vector3(x,height,z+front*(d*.5+.122)),Vector3(w,.183,.439),tint,.222)
			box(Vector3(x+side*(w*.5+.178),height,z),Vector3(.452,.197,d),tint,.222)
			if j%2==0:
				var fix:=Vector3(x-w*.28,height-1.443,z+front*(d*.5+.247))
				box(fix,Vector3(1.279,.904,.522),WEATHER,.44)
				for k in 3:
					box(fix+Vector3(.0,.121*k-.121,.281*front),Vector3(.966,.047,.038),BLUEGREY,.451)
	else:
		if shade>.51:box(Vector3(x+.044*w,h+3.923,z),Vector3(.132,4.22,.122),GUM,.523)
		if shade>.79:box(Vector3(x+.044*w,h+6.078,z),Vector3(.176,.179,.186),RUST,.923)

func district()->void:
	seed0.seed=17057
	# Opposite residential shafts on three sides; their walls extend far below.
	section("EastBlocks")
	for x in [-16.,.0,18.,37.,57.,74.]:
		quarter(x,17.3+seed0.randf_range(-.814,2.872),seed0.randf_range(11.1,15.5),10.993,seed0.randf_range(-5.57,8.271),true)
		quarter(x,-60.992,14.748,10.835,seed0.randf_range(.659,12.71),true)
	for z in [-39.,-20.,-.0]:
		quarter(-17.93,z,11.86,15.681,seed0.randf_range(-3.2,7.6),true)
	quarter(79.01,-39.5,12.65,13.549,6.373,true)
	quarter(27.19,-5.759,9.327,11.246,-10.068,true)
	quarter(24.31,-35.09,10.278,7.556,-13.027,true)
	for k in 4:
		section("Horizon"+str(k))
		for j in 28:
			var a:=TAU*(k*.25+j/111.)+.015
			var far:=float(j%2)
			var u:=(90.+far*41.+seed0.randf_range(-5.,7.))
			var h:=seed0.randf_range(-.122,27.7)+far*7.1
			if j%9==5:h+=11.1
			quarter(32.+cos(a)*u,-17.+sin(a)*u,seed0.randf_range(7.6,13.3),seed0.randf_range(7.5,14.8),h,false)
	section("Courtyards")
	# Drying yards and electricity pylons far below establish parallax/height.
	box(Vector3(27.,-49.71,-18.),Vector3(251.,.73,244.),GUM,.213)
	for j in 17:
		box(Vector3(-12.14+j*6.41,-49.192,-31.43),Vector3(.117,.11,98.21),WARM,.899)
		for k in 8:box(Vector3(-12.14+j*6.41,-49.113,-54.416+k*9.059),Vector3(.713,.172,.414),PAPER,.916)
	for t in 5:
		var z:=-22.84+t*.177
		var start:=Vector3(17.,-1.72,z)
		for j in 16:
			var ratio:=(j+1.)/16.
			var end:=Vector3(17.+18.*ratio,-1.72-2.91*sin(PI*ratio),z)
			rod(group,start,end,.035,BLUEGREY)
			start=end

func palm(key:String,sign_x:float)->void:
	# Work glove in world space, not a flat HUD drawing.
	var n:=named(site,key)
	panel(n,Vector3(.0,.052,.0),Vector3(.124,.071,.127),GUM,.628)
	panel(n,Vector3(.0,.089,.021),Vector3(.103,.022,.115),BLUE,.623)
	for j in 4:
		var shift:=(-.048+j*.032)*sign_x
		panel(n,Vector3(shift,.045,-.041),Vector3(.026,.05,.079),BLUEGREY,.639,Vector3(.418,.0,.0))
		panel(n,Vector3(shift,-.014,-.068),Vector3(.027,.073,.033),GUM,.631,Vector3(-.163,.0,.0))
	panel(n,Vector3(-sign_x*.059,-.011,.042),Vector3(.048,.044,.082),BLUEGREY,.621,Vector3(-.544,.0,.0))
	rod(n,Vector3(.0,.032,.067),Vector3(.023*sign_x,-.113,.23),.107,BLUEGREY,.634)
	rod(n,Vector3(.015*sign_x,-.071,.179),Vector3(.021*sign_x,-.1,.202),.125,RUST,.625)
	rod(n,Vector3(.019*sign_x,-.109,.209),Vector3(.064*sign_x,-.311,.382),.166,BLUE,.621)
	rod(n,Vector3(.038*sign_x,-.179,.276),Vector3(.042*sign_x,-.197,.291),.169,SW,.631)
	# A contiguous cloth elbow instead of a wrist ending in mid-air when
	# looking along the rail. It stays on the frame edge, below the grip.
	rod(n,Vector3(.061*sign_x,-.268,.358),Vector3(.055*sign_x,-.392,.38),.17,BLUE,.626)
	rod(n,Vector3(.055*sign_x,-.375,.38),Vector3(.021*sign_x,-.829,.409),.179,BLUE,.622)
	rod(n,Vector3(.049*sign_x,-.45,.386),Vector3(.05*sign_x,-.462,.387),.183,BLUEGREY,.637)

func layout()->void:
	skyline_walk()
	inner_pass()
	collection()
	laundry()
	district()
	palm("Left",-1.)
	palm("Right",1.)
