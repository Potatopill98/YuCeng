extends "res://servicelead/fixtures.gd"
## Offline architectural kit. Wall-mounted fittings stay outside the two
## tangent corridors. No trigger boxes disguised as obstructions.
func wall(x:float,z:float,w:float,d:float)->void:
	var p:=Vector3(x,.0,z)
	block(site,p+Vector3.UP*(H*.5),Vector3(w,H,d),MORTAR,.246)
	panel(site,p+Vector3.UP*.927,Vector3(w+.028,1.854,d+.028),CERAMIC,.183)
	panel(site,p+Vector3.UP*1.848,Vector3(w+.064,.077,d+.064),TIN,.53)
	panel(site,p+Vector3.UP*1.919,Vector3(w+.046,.056,d+.046),LEATHER,.418)
	panel(site,p+Vector3.UP*.101,Vector3(w+.117,.202,d+.117),OIL,.413)
	panel(site,p+Vector3.UP*(H-.248),Vector3(w+.19,.498,d+.19),DEEP,.258)

func arch(z:float)->void:
	# Polygonal barrel arch with chamfered haunches, transverse steel ribs
	# and suspended drip trays. Above reach, never in the cable plane.
	for s:float in [-1.,1.]:
		for k in 5:
			var ta:=k*PI/10.
			var tb:=(k+1)*PI/10.
			var v:=Vector3(3.08*s,2.442,z)
			var a:=v+Vector3(2.91*s*cos(ta),2.16*sin(ta),.0)
			var b:=v+Vector3(2.91*s*cos(tb),2.16*sin(tb),.0)
			var m:=(a+b)*.5
			var angle:=Vector3(.0,.0,atan2(b.y-a.y,b.x-a.x))
			panel(site,m,Vector3(a.distance_to(b)+.012,.249,.339),DEEP,.319,angle)
			panel(site,m,Vector3(a.distance_to(b)+.017,.076,.379),STEAM,.553,angle)
			pipe(site,m,.063,.404,BRONZE,AZ,.553)
		for j in 3:
			var p:=Vector3(s*(4.159+j*.376),3.759-.129*j,z)
			pipe(site,p,.189+.054*j,3.322,LEATHER if j==1 else STEAM,AZ,.347)
			pipe(site,p,.235+.054*j,.102,TIN,AZ,.534)
			rod(site,p,p+Vector3.UP*.716,.03,PITCH)
		panel(site,Vector3(4.638*s,3.283,z),Vector3(1.511,.089,.161),PITCH,.426)
	panel(site,Vector3(.0,4.592,z),Vector3(6.22,.244,.332),DEEP,.312)
	for i in 11:pipe(site,Vector3(-2.924+.581*i,4.592,z),.068,.384,BRONZE,AZ)
	ribs+=1

func roller(index:int)->void:
	var point:Vector2=C.Cord.POSTS[index]
	var p:=Vector3(point.x,.0,point.y)
	var col:=CollisionShape3D.new()
	var shell:=CylinderShape3D.new()
	shell.height=H
	shell.radius=C.Cord.SURFACE
	col.shape=shell
	col.position=p+Vector3.UP*(H*.5)
	site.add_child(col)
	colliders+=1
	var tint:=CERAMIC if index==0 else Color("#614038")
	pipe(site,p+Vector3.UP*(H*.5),3.729,H,MORTAR,Vector3.ZERO,.242)
	pipe(site,p+Vector3.UP*.98,3.746,1.958,tint,Vector3.ZERO,.347)
	pipe(site,p+Vector3.UP*.132,3.84,.263,SMALT,Vector3.ZERO,.418)
	pipe(site,p+Vector3.UP*.267,3.807,.075,TIN,Vector3.ZERO,.524)
	pipe(site,p+Vector3.UP*C.GUIDE,3.819,.452,Color("#121719"),Vector3.ZERO,.414)
	for step:float in [-1.,1.]:
		pipe(site,p+Vector3.UP*(C.GUIDE+step*.235),3.832,.051,STEAM,Vector3.ZERO,.541)
		pipe(site,p+Vector3.UP*(C.GUIDE+step*.312),3.776,.081,SLATE,Vector3.ZERO,.413)
	pipe(site,p+Vector3.UP*1.949,3.797,.127,TIN,Vector3.ZERO,.552)
	pipe(site,p+Vector3.UP*2.025,3.791,.061,SMALT,Vector3.ZERO,.435)
	pipe(site,p+Vector3.UP*4.019,3.762,.623,tint,Vector3.ZERO,.347)
	pipe(site,p+Vector3.UP*3.722,3.805,.13,SLATE,Vector3.ZERO,.441)
	for j in 36:
		var t:=TAU*(j+.5)/36.
		var normal:=Vector3(sin(t),.0,cos(t))
		var mark:=p+normal*1.863
		var rot:=Vector3(.0,t,.0)
		panel(site,mark+Vector3.UP*1.657,Vector3(.31,.382,.038),tint,.324,rot)
		panel(site,mark+Vector3.UP*.409,Vector3(.31,.197,.038),tint,.328,rot)
		panel(site,mark+Vector3.UP*3.246,Vector3(.251,.322,.044),SMALT if (j%3)==0 else tint,.338,Vector3(.0,t,.239))
		var s:=mark+normal*.034
		rod(site,s+Vector3.UP*1.775,s+Vector3.UP*1.775+normal*.037,.049,TIN,.539)
		if j%3==0:panel(site,mark+Vector3.UP*.169,Vector3(.086,.189,.132),TIN,.53,rot)
		if j%4==0:
			rod(site,mark+Vector3.UP*3.899,mark+Vector3.UP*3.899+normal*.069,.122,BRONZE)
	for j in 4:
		var t:=TAU*j/4.
		var dir:=Vector3(sin(t),.0,cos(t))
		var q:=p+dir*1.869+Vector3.UP*2.614
		panel(site,q,Vector3(.893,.893,.064),PITCH,.417,Vector3(.0,t,.0))
		panel(site,q+dir*.026,Vector3(.786,.786,.046),tint,.354,Vector3(.0,t,.0))
		label3(site,q+dir*.058,"甲" if index==0 else "乙","A" if index==0 else "B",.0126,t,IVORY)
		for k in index+1:
			var pos:=p+dir*1.892+Vector3.UP*1.614+dir.cross(Vector3.UP)*(.121*k-.06*index)
			rod(site,pos,pos+dir*.026,.089,STRAW,.941)
	# A dark floor annulus catches the fixture even on minimum quality.
	pipe(site,p+Vector3.UP*.009,4.06,.016,PITCH,Vector3.ZERO,.433)

func lock()->void:
	var p:=C.GATE
	var gate:=joint(site,"Shutter",p,true) as AnimatableBody3D
	solid(gate,Vector3(.0,1.397,.0),Vector3(2.217,2.794,.238))
	panel(gate,Vector3(.0,1.394,.0),Vector3(2.214,2.789,.139),SLATE,.325)
	for j in 13:
		var q:=Vector3(.0,.124+.209*j,.088)
		panel(gate,q,Vector3(2.188,.191,.073),STEAM if j%3 else DEEP,.333)
		panel(gate,q+Vector3(.0,-.063,.046),Vector3(2.182,.044,.037),TIN,.437)
		for s:float in [-1.,1.]:pipe(gate,q+Vector3(.953*s,.032,.051),.048,.039,TIN,AZ,.545)
	for j in 12:panel(gate,Vector3((j-5.5)*.171,.147,.167),Vector3(.108,.245,.026),SEAM,.588,Vector3(.0,.0,-.37))
	panel(gate,Vector3(.0,.046,.143),Vector3(2.208,.092,.142),PITCH,.431)
	plaque(gate,Vector3(.0,1.699,.198),Vector2(1.581,.352),"交 班 通 道","STAFF PASSAGE",.00496)
	for s:float in [-1.,1.]:
		var e:=p+Vector3(s*1.166,1.439,.0)
		block(site,e,Vector3(.117,2.878,.699),PITCH,.438)
		panel(site,e+Vector3.BACK*.342,Vector3(.137,2.88,.088),TIN,.533)
		for n in 7:pipe(site,e+Vector3(.0,-1.217+n*.419,.41),.056,.047,BRONZE,AZ,.546)
	block(site,p+Vector3.UP*3.784,Vector3(2.447,1.981,.984),MORTAR,.249)
	panel(site,p+Vector3(.0,3.104,.573),Vector3(2.638,.579,.27),CERAMIC,.344)
	for n in 6:panel(site,p+Vector3(.0,2.969+.053*n,.717),Vector3(2.248,.018,.027),TIN,.54)
	plaque(site,p+Vector3(.0,3.778,.604),Vector2(2.071,.391),"总 务 处","GENERAL AFFAIRS",.00567)
	for n in 3:panel(site,p+Vector3(.0,.007,.716+.133*n),Vector3(2.212,.01,.046),IVORY,.731)

func recess(x:float,z:float,s:float,num:int)->void:
	var p:=Vector3(x,1.42,z)
	var dir:=Vector3.LEFT*s
	panel(site,p,Vector3(.14,2.839,2.316),SMALT,.332)
	panel(site,p+dir*.079,Vector3(.075,2.742,2.171),STEAM if num%3 else SLATE,.369)
	for j in 2:
		var centre:=p+dir*.142+Vector3.BACK*(j*1.029-.515)
		panel(site,centre,Vector3(.078,2.599,.962),CERAMIC if num%3 else DEEP,.318)
		panel(site,centre+dir*.046+Vector3.UP*.518,Vector3(.031,.617,.686),PITCH,.45)
		for k in 7:
			panel(site,centre+dir*.067+Vector3.UP*(.26+.082*k),Vector3(.073,.052,.655),TIN if num==2 else STEAM,.455,Vector3(.0,.0,s*.282))
		for k in 3:
			var pt:=centre+dir*.073+Vector3(.0,-.981+k*.959,.431*(j*2-1))
			pipe(site,pt,.083,.229,BRONZE)
		var pivot:=centre+dir*.089+Vector3(.0,-.317,.277*(1-2*j))
		pipe(site,pivot,.166,.064,PITCH,AX,.44)
		rod(site,pivot+dir*.073,pivot+dir*.073+Vector3.DOWN*.213,.054,BRONZE,.551)
		if j==0 and num%3!=1:
			var slip:=centre+dir*.104+Vector3(.0,-.207,-.112)
			panel(site,slip,Vector3(.013,.266,.277),PAPER,.726,Vector3(.09,.0,.0))
			for k in 3:panel(site,slip+dir*.011+Vector3.UP*(.061-.041*k),Vector3(.011,.011,.212),PITCH,.484)
	for k in 9:pipe(site,p+dir*.144+Vector3(.0,1.343,-.951+.238*k),.045,.061,BRONZE,AX,.547)

func layout()->void:
	block(site,Vector3(.0,-.185,-3.785),Vector3(12.964,.37,31.911),Color("#73736c"),.119)
	panel(site,Vector3(.0,H+.079,-3.785),Vector3(13.046,.163,31.911),DEEP,.241)
	wall(.0,11.844,13.112,.421)
	wall(.0,-19.45,13.112,.421)
	for s:float in [-1.,1.]:
		wall(6.277*s,-3.787,.472,31.887)
		# Flat backstops keep all fittings outside the playable convex hull.
		solid(site,Vector3(5.871*s,1.597,-3.787),Vector3(.46,3.194,31.887))
		for i in 7:recess(s*5.976,9.762-3.263*i,s,i+int(s*3))
		for i in 2:recess(s*5.976,-13.862-3.268*i,s,i)
		for n in 10:
			var q:=Vector3(s*5.48,.008,9.776-3.112*n)
			panel(site,q,Vector3(.264,.013,3.115),PITCH,.447)
			for k in 22:panel(site,q+Vector3(.0,.009,-1.491+.141*k),Vector3(.235,.012,.087),STEAM,.538)
	for n in 10:arch(10.087-3.262*n)
	wall(-1.842,-11.746,8.947,.478)
	wall(5.733,-11.746,1.546,.478)
	for n in 5:
		var q:=Vector3(-4.881+n*.584,1.562,-11.371)
		panel(site,q,Vector3(.519,2.336,.232),CERAMIC,.322)
		for k in 10:panel(site,q+Vector3(.0,.971-.203*k,.144),Vector3(.411,.091,.119),PITCH,.452)
	plaque(site,Vector3(-3.717,3.047,-11.258),Vector2(2.603,.345),"通 风 井　／　封 闭","AIR SHAFT  /  CLOSED",.00457)
	roller(0)
	roller(1)
	reel()
	specimen()
	lock()
	# The return corridor folds once behind the inspection wall.
	wall(-2.039,-13.086,8.66,2.178)
	wall(-3.849,-16.518,5.072,.315)
	wall(3.849,-16.518,5.072,.315)
	wall(-1.391,-17.921,.206,2.695)
	wall(1.391,-17.921,.206,2.695)
	for n in 3:panel(site,Vector3(.0,.009,C.ENDZ+.177-.121*n),Vector3(2.578,.013,.052),IVORY,.941)
	plaque(site,Vector3(.0,2.271,-19.158),Vector2(2.107,.431),"夜 班 登 记","NIGHT REGISTER",.00513)
	# Same handover plate, lowered and facing the incoming rear corridor.
	plaque(site,Vector3(-1.209,1.553,-16.881),Vector2(.954,.498),"交 班","HANDOVER",.00691,PI*.5)
	block(site,Vector3(.0,3.788,-16.503),Vector3(2.74,2.038,.53),DEEP,.347)
	for s:float in [-1.,1.]:
		for j in 4:
			var a:=Vector3(.921*s,1.516,-19.154)
			panel(site,a+Vector3.UP*(-.811+.226*j),Vector3(.441,.209,.067),SLATE,.347)
			pipe(site,a+Vector3(.0,-.798+.226*j,.04),.067,.048,TIN,AZ)
	for m:Vector3 in [Vector3(-1.433,3.217,7.726),Vector3(.0,3.476,.0),Vector3(1.389,3.227,-7.644),Vector3(3.574,3.194,-14.114),Vector3(.0,3.363,-18.14)]:
		bulb(m,2.422,absf(m.z)<.1 or m.z< -16.,1.283,6.977)
	for s:float in [-1.,1.]:
		bulb(Vector3(-2.934*s,3.238,4.41*s),1.64,false,.791,5.277)
		bulb(Vector3(4.627*s,2.948,4.627*s),1.271,true,.354,3.477)
		bulb(Vector3(4.523*s,3.18,-1.137*s),1.419,false,.0,3.711)
