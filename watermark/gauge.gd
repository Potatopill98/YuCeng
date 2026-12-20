extends "res://watermark/trough.gd"
## Baked paired pump instruments. The measured mark crosses fixed material,
## a bolted brass ruler and the frame of a non-moving mechanical dial.
const INDIGO:=Color("#233b4b")
const VERMILION:=Color("#cb4930")
const FACE:=Color("#e0d9bb")
const DAMP:=.622
const DIAL:=Vector3(-1.36,1.36,7.185)
const WHEEL:=Vector3(-.493,1.21,7.24)
func hand(body:Node3D,length:float,colour:Color,grade:=.47)->void:
	panel(body,Vector3(.0,length*.35,.009),Vector3(.032,length*1.22,.032),colour,grade)
	panel(body,Vector3(.0,length*.821,.009),Vector3(.018,length*.298,.034),colour,grade)
	pipe(body,Vector3(.0,.0,.024),.107,.079,INK,AZ)
	pipe(body,Vector3(.0,.0,.067),.055,.017,BRASS,AZ)

func gauge()->void:
	# Cabinet's two shoulders deliberately sit outside the gauge face.
	block(site,Vector3(-1.245,.894,6.927),Vector3(2.029,1.788,.542),MOSS,.466)
	panel(site,Vector3(-1.245,.052,6.915),Vector3(2.168,.104,.602),INK,.431)
	panel(site,Vector3(-1.247,.801,7.21),Vector3(1.987,.039,.041),BRASS,.544)
	for j in 5:
		panel(site,Vector3(-1.65,.237+j*.071,7.212),Vector3(.831,.039,.026),LAKE,.549)
	for i in 2:
		for h:float in [.135,.732,1.707]:
			pipe(site,Vector3(-2.158+1.834*i,h,7.21),.049,.039,METAL,AZ)
	for k in 2:
		var at:=Vector3(-2.006,.92+k*.225,7.218)
		pipe(site,at,.167,.061,INK,AZ)
		pipe(site,at+Vector3.BACK*.043,.127,.057,GOLD,AZ,READY if k else MOTION)
	for n in 2:
		var p:=Vector3(-2.061+.031*n,1.6+.058*n,7.248)
		rod(site,p,p+Vector3.RIGHT*.166,.018,ENAMEL)
	# Dial: needle and stop segment use the same conversion.
	pipe(site,DIAL,.998,.157,STEEL,AZ,.433)
	pipe(site,DIAL+Vector3.BACK*.098,.926,.054,FACE,AZ,.688)
	ring(site,DIAL+Vector3.BACK*.132,.461,.039,BRASS,.536,48)
	for n in 57:
		var t:=deg_to_rad(-118.+232.*float(n)/56.)
		var d:=Vector3(sin(t),cos(t),0.)
		var line:=DIAL+d*.388+Vector3.BACK*.137
		panel(site,line,Vector3(.009 if n%5 else .017,.052 if n%5 else .081,.013),INK,.633,Vector3(.0,.0,-t))
		if n%5==0 and (n==0 or n==10 or n==20 or n==30 or n==40 or n==50):
			label3(site,DIAL+d*.299+Vector3.BACK*.142,str(n*2),"",.00116,.0,INK).outline_size=0
	for j in 20:
		var t:=deg_to_rad(-118.+232.*(.845+.18*float(j)/19.)/C.CAP)
		panel(site,DIAL+Vector3(sin(t),cos(t),0.)*.422+Vector3.BACK*.149,Vector3(.022,.053,.017),GRASS,.987,Vector3(.0,.0,-t))
	for v:float in [.845,1.025]:
		var t:=deg_to_rad(-118.+232.*v/C.CAP)
		panel(site,DIAL+Vector3(sin(t),cos(t),0.)*.387+Vector3.BACK*.156,Vector3(.017,.116,.019),INDIGO,.74,Vector3(.0,.0,-t))
	var pointer:=joint(site,"Needle",DIAL+Vector3.BACK*.181)
	hand(pointer,.404,VERMILION)
	var readout:=joint(site,"Pointer",WHEEL+Vector3.BACK*.082)
	pipe(site,WHEEL,.32,.152,INK,AZ)
	pipe(site,WHEEL+Vector3.BACK*.087,.244,.076,METAL,AZ)
	rod(readout,Vector3.ZERO,Vector3(.0,.18,.103),.052,INK)
	pipe(readout,Vector3(.0,.194,.144),.119,.155,VERMILION,AZ,.423)
	pipe(readout,Vector3(.0,.194,.232),.067,.026,MILK,AZ,.762)
	plaque(site,Vector3(-1.36,.713,7.28),Vector2(1.316,.202),"85—102　停泵","STOP 85–102",.00279,.0,FROST)
	label3(site,Vector3(-.507,.927,7.292),"启 / 停","RUN / STOP",.00197,.0,FACE)
	label3(site,Vector3(-1.361,1.188,7.344),"转 水","TRANSFER",.00162,.0,INDIGO).outline_size=0
	for i in 4:
		pipe(site,Vector3(-.81+i*.12,.439,7.232),.049,.059,BRASS,AZ)
	panel(site,Vector3(-.605,.259,7.222),Vector3(.522,.087,.048),GRASS,INBAND)
	# Paint the pressure-sensitive threshold and the dry operator's rest.
	stripe(-C.WIDTH,7.322,2.971,1.097,GOLD)
	for i in 13:
		var p:=Vector3(-C.WIDTH+(i-6)*.209,.011,7.436)
		panel(site,p,Vector3(.073,.009,.493),GOLD,.726,Vector3(0.,-.46,.0))
	stripe(C.DESK.x,C.DESK.z,1.728,1.128,COLD)
	for s:float in [-1.,1.]:
		var p:=C.DESK+Vector3(s*.17,.011,0.)
		var angle:=Vector3(.0,-s*.137,.0)
		panel(site,p+Vector3.FORWARD*.078,Vector3(.144,.013,.223),FACE,.761,angle)
		panel(site,p+Vector3.BACK*.104,Vector3(.121,.013,.094),FACE,.761,angle)
		pipe(site,p+Vector3.FORWARD*.194,.141,.015,FACE,Vector3.ZERO,.764)

func record_wall()->void:
	# A dry service bay; a constant 0 reading, a high-water witness plate
	# and the animated old stain all share this sightline.
	var z:=14.638
	var center:=Vector3(4.56,1.422,z)
	block(site,Vector3(5.165,2.699,z+.157),Vector3(7.497,5.43,.286),SAGE,.29)
	panel(site,center,Vector3(5.454,2.846,.128),ENAMEL,DAMP)
	for side:float in [-1.,1.]:
		panel(site,center+Vector3(side*2.736,0.,-.015),Vector3(.084,2.851,.241),MOSS,.451)
	for h:float in [.071,2.859]:
		panel(site,Vector3(center.x,h,z-.025),Vector3(5.551,.115,.249),MOSS,.455)
	var edge:=Vector3(4.621,.0,z-.081)
	panel(site,edge+Vector3.UP*1.365,Vector3(.291,2.514,.062),ENAMEL,.672)
	for i in 49:
		var yy:=.149+.05*i
		var length0:=.138 if i%10==0 else (.089 if i%2==0 else .054)
		panel(site,edge+Vector3(-.14+length0*.5,yy,-.043),Vector3(length0,.018 if i%10==0 else .012,.025),INK,.653)
		if i%10==0:
			var ink:=label3(site,edge+Vector3(.062,yy,-.069),str(i*5),"",.00134,PI,INK)
			ink.outline_size=0
			decals+=1
	# Fixed dry reference: valve pressure parked at zero.
	var ref0:=Vector3(5.673,1.75,z-.178)
	pipe(site,ref0,.791,.172,INK,AZ,.494)
	pipe(site,ref0+Vector3.FORWARD*.102,.69,.069,ENAMEL,AZ,.672)
	for i in 19:
		var ang:=deg_to_rad(-110.+220.*i/18.)
		var t:=ref0+Vector3(sin(ang),cos(ang),0.)*.286+Vector3.FORWARD*.144
		panel(site,t,Vector3(.017,.063,.014),INK,.728,Vector3(.0,.0,-ang))
	var zero:=part(site,ref0+Vector3.FORWARD*.189)
	zero.rotation=Vector3(.0,PI,deg_to_rad(110.))
	hand(zero,.304,MAROON)
	label3(site,ref0+Vector3(.168,-.169,-.159),"0","",.00218,PI,INK).outline_size=0
	plaque(site,ref0+Vector3(.0,-.659,.0),Vector2(1.689,.416),"泵　停","PUMP OFF",.0063,PI,Color.WHITE)
	plaque(site,Vector3(4.531,3.246,z-.109),Vector2(3.343,.551),"抄 表 间　/　干 区","METER ROOM  /  DRY",.00527,PI,FROST)
	# Chalk mark, ceramic conduits and a row of old enamel meter boxes.
	for j in 4:
		var x:=2.254+j*.251
		pipe(site,Vector3(x,1.414,z-.148),.094,2.836,TEAL,Vector3.ZERO,.465)
		for y in [.22,1.107,2.47]:
			pipe(site,Vector3(x,y,z-.148),.139,.065,BRASS)
		panel(site,Vector3(x,.765,z-.173),Vector3(.221,.36,.243),MOSS,.437)
		pipe(site,Vector3(x,.829,z-.312),.124,.049,ENAMEL,AZ,.74)
	for k in 4:
		var p:=Vector3(6.73-.57*(k%2),1.624+.58*floorf(k/2.),z-.135)
		panel(site,p,Vector3(.492,.453,.176),STEEL,.447)
		panel(site,p+Vector3.FORWARD*.112,Vector3(.346,.206,.061),LAKE,.701)
		for j in 4:panel(site,p+Vector3(j*.069-.104,0.,-.149),Vector3(.044,.112,.022),ENAMEL,.719)
		for off:float in [-.181,.181]:
			pipe(site,p+Vector3(off,-.154,-.096),.036,.03,BRASS,AZ)
		pipe(site,p-Vector3.UP*.773,.049,1.539,INK)
	for y in [.28,2.39]:
		pipe(site,Vector3(4.622,y,z-.141),.041,.05,METAL,AZ)

func motor_unit(body:Node3D,base:Vector3,side:float)->void:
	var metal:=MOSS if side<0. else TEAL
	block(site,base+Vector3.UP*.768,Vector3(2.057,1.536,2.239),LAKE,.322)
	panel(body,base+Vector3.UP*1.568,Vector3(2.179,.103,2.393),GOLD,.468)
	var axle:=base+Vector3.UP*2.222
	pipe(body,axle,1.135,1.436,metal,AZ,.449)
	for j in 23:
		var angle:=j*TAU/23.
		panel(body,axle+Vector3(sin(angle),cos(angle),0.)*.58,Vector3(.04,.124,1.39),metal,.451,Vector3(.0,.0,-angle))
	for dx:float in [-.73,.73]:
		pipe(body,axle+Vector3.BACK*dx,1.237,.113,METAL,AZ,.488)
		pipe(body,axle+Vector3.BACK*dx*1.143,.913,.124,metal,AZ,.441)
		pipe(body,axle+Vector3.BACK*dx*1.246,.529,.124,BRASS,AZ)
		for k in 16:
			pipe(body,axle+Vector3(cos(k*TAU/16.)*.537,sin(k*TAU/16.)*.537,dx*1.097),.065,.076,INK,AZ)
	for k in 9:
		var off:=(k-4)*.183
		panel(body,base+Vector3(off,.951,1.133),Vector3(.084,.467,.064),STEEL,.484)
	for s:float in [-1.,1.]:
		rod(body,base+Vector3(.693*s,1.624,.0),axle,.166,METAL)
		pipe(body,base+Vector3(.844*s,1.677,.873),.126,.158,BRASS)
	pipe(body,axle+Vector3.BACK*1.069,.349,.317,RUBBER,AZ)
	pipe(body,axle+Vector3(.0,1.215,-.383),.256,2.481,MOSS,Vector3.ZERO,.464)
	pipe(body,axle+Vector3(.0,1.817,-.383),.409,.156,INK)
	for j in 3:pipe(body,axle+Vector3(.0,.921+.193*j,-.383),.297,.087,GOLD)
	plaque(body,base+Vector3(.0,.512,1.252),Vector2(1.66,.305),"一号泵组" if side<0. else "二号泵组","P-01" if side<0. else "P-02",.00329)
