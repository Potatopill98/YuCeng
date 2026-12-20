extends "res://secondshift/machinery.gd"
## Offline scenery, paired spectator banks, absent referee and still clock.
const PINE:=Color("#bd8655")
const COOL:=Color("#65827e")
const LIME:=Color("#ccc9a8")
const FACET:=Color("#394851")
const PAD:=Color("#206965")

func bleachers(side:float,z:float,block_id:int)->void:
	var bank:=part(site,Vector3(8.338*side,0.,z))
	panel(bank,Vector3(.0,.441,.0),Vector3(.154,.883,5.547),TEAL,.338)
	for y:float in [.132,.807]:panel(bank,Vector3(-.08*side,y,.0),Vector3(.081,.065,5.556),WAX,.722)
	for m in 4:
		var height:=.544+.445*m
		var x:float=side*(.68+.899*m)
		var centre:=Vector3(x,height,.0)
		panel(bank,Vector3(x,height*.5,.0),Vector3(.902,height,5.55),FACET,.349)
		panel(bank,centre+Vector3(-side*.449,.0,.0),Vector3(.055,.052,5.551),PAPER,.707)
		for k in 9:
			var n:=m*9+k+block_id*47+int(side)*34
			var p:=centre+Vector3(.0,.358,-2.327+.582*k)
			panel(bank,p-Vector3.UP*.217,Vector3(.146,.369,.118),STEEL,.456)
			if (n+31)%51==0:continue
			seats+=1
			var tint:=STRAP if ((block_id in [1,5] and m in [1,2]) or (block_id in [3,4] and m==0)) else BLUE
			tint=tint.lightened(.013*abs(n%5))
			var angle:=Vector3(0.,0.,-.142*side)
			panel(bank,p,Vector3(.469,.073,.514),tint,.748)
			panel(bank,p+Vector3(side*.245,.222,0.),Vector3(.068,.473,.516),tint,.738,angle)
			panel(bank,p+Vector3(side*.284,.451,0.),Vector3(.081,.062,.501),tint,.778,angle)
			panel(bank,p+Vector3(side*.193,.313,0.),Vector3(.029,.058,.109),LIME,.821,angle)
			if n%7==3:
				panel(bank,p-Vector3(.063*side,-.067,.0),Vector3(.237,.032,.177),PAPER,.657,Vector3(.0,-.219,.0))
		for n in 2:
			var step:=centre+Vector3(.267*side*(2*n-1),-.093*(1-n),2.848)
			panel(bank,step,Vector3(.453,.148,.49),COOL,.36)
			panel(bank,step-Vector3(side*.218,.0,0.),Vector3(.029,.164,.49),WAX,.887)
	for k in 6:
		var rail:=Vector3(.05,.0,-2.587+k*.928)
		pipe(bank,rail+Vector3.UP*.763,.061,1.471,SHINE)
	for y:float in [1.476,1.129]:pipe(bank,Vector3(.05,y,.0),.063,5.55,SHINE,AX)

func glazing(side:float,k:int,z:float)->void:
	var row:=part(site,Vector3(12.61*side,.0,z))
	panel(row,Vector3(.0,4.91,0.),Vector3(.27,10.426,5.75),COOL,.346)
	for a in 6:
		var pane:=Vector3(-side*.158,5.757,-2.377+a*.951)
		var dark:bool=(k*13+a*int(side)+15)%7==1
		panel(row,pane,Vector3(.09,3.418,.921),SHADE if dark else FACET,.32 if dark else .383)
		for b in 3:panel(row,pane+Vector3(-side*.064,-1.648+b*1.12,.0),Vector3(.051,.054,.913),STEEL,.433)
		panel(row,pane+Vector3(-side*.067,.0,.46),Vector3(.086,3.431,.058),INK,.416)
	for h:float in [3.88,7.489]:
		panel(row,Vector3(-side*.179,h,.0),Vector3(.279,.143,5.71),TEAL,.426)
	var edge:=Vector3(-side*.457,4.868,2.821)
	panel(row,edge,Vector3(.399,9.71,.322),PAINT,.443)
	for y:float in [4.091,4.407,7.446,9.131]:
		panel(row,Vector3(edge.x,y,edge.z),Vector3(.532,.213,.441),STEEL,.461)
	if k%3==1:
		var banner:=Vector3(-side*.829,5.847,1.738)
		panel(row,banner,Vector3(.035,4.722,.947),STRAP,.262)
		for d:float in [-.414,.414]:panel(row,banner+Vector3(-side*.027,.0,d),Vector3(.03,4.703,.029),WAX,.711)
		for h:float in [-2.287,2.289]:panel(row,banner+Vector3(.0,h,.0),Vector3(.041,.042,.95),AMBER,.813)
		pipe(row,banner+Vector3(.0,2.391,.0),.073,1.267,STEEL,AX)
		label3(row,banner+Vector3(-side*.056,.0,.0),"岭\n川\n市\n体\n育\n馆","L\nC\nG\nY\nM",.011,-side*HALF,LIME)

func roof(z:float,index:int)->void:
	var beam:=part(site,Vector3(.0,8.711,z))
	for h:float in [.0,1.128]:
		panel(beam,Vector3(.0,h,.0),Vector3(25.531,.147,.181),STEEL,.49)
	for j in 15:
		var base:=Vector3(-12.75+j*1.7,.0,.0)
		rod(beam,base,base+Vector3(.85,1.136,.0),.085,COOL,.469)
		rod(beam,base+Vector3(.85,1.136,.0),base+Vector3(1.7,.0,.0),.085,COOL,.468)
	for d:float in [-1.,1.]:
		var lamp_pos:=Vector3(d*4.676,-1.63,.0)
		var lit:=index not in [1,4] or d<.0
		for sx:float in [-.713,.713]:
			pipe(beam,lamp_pos+Vector3(sx,.802,.0),.023,1.611,INK)
		panel(beam,lamp_pos,Vector3(2.36,.23,.567),STEEL,.443)
		for j in 3:
			panel(beam,lamp_pos+Vector3(.0,-.134,-.192+.192*j),Vector3(2.221,.05,.131),PAPER if lit else INK,.983 if lit else .611)
		for k in 9:
			panel(beam,lamp_pos+Vector3(-1.085+.267*k,-.18,.0),Vector3(.037,.048,.576),METAL,.472)
		if lit:lamp(beam,lamp_pos+Vector3.DOWN*.371,2.7,10.693,Color("#a5cbdf") if index!=2 else Color("#e7d9a4"))

func board()->void:
	var p:=Vector3(.0,5.82,-12.304)
	var board0:=part(site,p)
	for x:float in [-2.06,2.06]:
		for z:float in [-.213,.213]:
			rod(board0,Vector3(x,.91,z),Vector3(x,4.227,z*4.31),.068,STEEL)
	panel(board0,Vector3.ZERO,Vector3(5.217,2.399,.462),STEEL,.411)
	for side:float in [-1.,1.]:
		var face:=part(board0,Vector3(.0,.0,side*.243))
		if side<0.:face.rotation.y=PI
		panel(face,Vector3.ZERO,Vector3(5.081,2.264,.094),BLACK,.638)
		for y:float in [-.886,.536]:panel(face,Vector3(.0,y,.058),Vector3(4.836,.029,.029),BRASS,.878)
		label3(face,Vector3(.0,.806,.073),"岭 川 市 体 育 馆","LINGCHUAN GYM",.00815)
		label3(face,Vector3(.0,-.117,.087),"23:57","",.0181,.0,AMBER)
		for d:float in [-1.,1.]:
			var x:float=d*1.877
			label3(face,Vector3(x,.248,.083),"主" if d<0 else "客","HOME" if d<0 else "AWAY",.0061,.0,AQUA)
			label3(face,Vector3(x,-.236,.083),"00","",.0114,.0,AQUA)
			for j in 5:panel(face,Vector3(x-.29+j*.145,-.685,.061),Vector3(.081,.046,.034),AMBER,.858)
		for x:float in [-2.26,2.26]:
			for h:float in [-1.027,1.022]:
				pipe(face,Vector3(x,h,.056),.096,.042,SHINE,AX)

func basket(z:float,side:float)->void:
	var hoop:=part(site,Vector3(.0,3.05,z))
	if side<.0:hoop.rotation.y=PI
	panel(hoop,Vector3(.0,.412,.0),Vector3(1.884,1.232,.109),PAPER,.67)
	for p:float in [-1.,1.]:
		panel(hoop,Vector3(.329*p,.277,.061),Vector3(.041,.489,.029),RED,.719)
		panel(hoop,Vector3(.0,.274+.226*p,.061),Vector3(.699,.042,.029),RED,.722)
		rod(hoop,Vector3(p*.754,.789,-.11),Vector3(p*.754,5.711,-1.017),.093,TEAL)
		rod(hoop,Vector3(.0,.2,-.09),Vector3(p*1.277,5.781,-2.255),.079,TEAL)
	ring(hoop,Vector3(.0,.0,.352),.247,.043,RED,.84,25)
	panel(hoop,Vector3(.0,.0,.122),Vector3(.168,.083,.232),RED,.765)
	for k in 12:
		var theta:=k*TAU/12.
		rod(hoop,Vector3(.247*cos(theta),.0,.352+.247*sin(theta)),Vector3(.149*cos(theta+.47),-.399,.352+.149*sin(theta+.47)),.011,LIME,.7)
		rod(hoop,Vector3(.247*cos(theta),.0,.352+.247*sin(theta)),Vector3(.149*cos(theta-.47),-.399,.352+.149*sin(theta-.47)),.011,LIME,.7)
	ring(hoop,Vector3(.0,-.393,.352),.154,.012,LIME,.727,12)

func check_out()->void:
	var p:=R.STAMP
	var station_end:=part(site,p)
	solid(site,p+Vector3(.0,-.39,-.218),Vector3(2.813,2.923,.957))
	panel(station_end,Vector3(.0,-.315,-.361),Vector3(2.637,2.773,.454),PAINT,.444)
	panel(station_end,Vector3(.0,.0,-.061),Vector3(2.514,1.86,.143),BLUE,.447)
	for y:float in [-1.65,-.969,.935]:
		panel(station_end,Vector3(.0,y,-.037),Vector3(2.703,.091,.527),BRASS,.47)
	for d:float in [-1.,1.]:
		pipe(station_end,Vector3(d*1.153,.0,.147),.093,1.746,SHINE)
		for h:float in [.777,-.777]:pipe(station_end,Vector3(d*1.153,h,.147),.149,.12,BRASS)
	panel(station_end,Vector3(.0,.0,.035),Vector3(2.057,1.224,.064),INK,.467)
	label3(station_end,Vector3(.0,.721,.112),"离场　限本人手压","OUT   /   PRESS BY HAND",.00512,.0,PAPER)
	label3(station_end,Vector3(.0,.326,.109),"乙台留时   /   秒","B HOLD   /   SEC",.00449,.0,AQUA)
	var label:=label3(station_end,Vector3(.0,-.052,.119),"— . — —","",.0116,.0,AMBER)
	label.name="Counter"
	names.append(label.name)
	label.outline_size=2
	var ram:=joint(station_end,"Ram",Vector3(.0,-.596,.26))
	pipe(ram,Vector3(.0,.089,.0),.132,.344,SHINE)
	pipe(ram,Vector3(.0,-.089,.0),.327,.107,RED)
	pipe(ram,Vector3(.0,-.147,.0),.30,.046,INK)
	pipe(ram,Vector3(.0,.264,.0),.088,.757,RED,AZ,.861)
	for x:float in [-.37,.37]:pipe(ram,Vector3(x,.264,.0),.133,.078,STRAP,AZ,.777)
	panel(station_end,Vector3(.0,-1.14,.062),Vector3(2.677,.343,.693),SHADE,.435)
	panel(station_end,Vector3(.0,-.978,.218),Vector3(1.372,.052,.497),BRASS,.724)
	var slip:=joint(station_end,"Slip",Vector3(.0,-1.116,.44))
	panel(slip,Vector3(.0,-.147,.0),Vector3(.722,.32,.012),PAPER,.878)
	label3(slip,Vector3(.0,-.062,.018),"出  场","OUT",.00211,.0,STRAP).outline_size=0
	var code:=label3(slip,Vector3(.0,-.192,.018),"","",.00256,.0,SHADE)
	code.name="Emboss"
	names.append(code.name)
	code.outline_size=0
	for k in 5:panel(slip,Vector3(-.279+k*.143,-.304,.017),Vector3(.083,.008,.009),STRAP,.721)
	lamp(station_end,Vector3(0.,.834,.863),1.761,4.722,Color("#ffd79f"))
	plaque(site,Vector3(2.22,2.931,-24.819),Vector2(2.472,.535),"交班口","STAFF EXIT",.00841,.0,AQUA)
	for side:float in [-1.,1.]:
		var x:float=2.22+side*1.394
		block(site,Vector3(x,1.467,-24.991),Vector3(.194,2.936,.449),TEAL,.418)
		panel(site,Vector3(x,1.311,-24.743),Vector3(.092,2.609,.066),AQUA,.982)
	for k in 3:panel(site,Vector3(2.22,.009,-26.268-.204*k),Vector3(2.507,.021,.072),PAPER,.856)
	lamp(site,Vector3(2.22,2.439,-25.772),1.793,5.712,Color("#9dd7d6"))
	block(site,Vector3(-3.772,1.84,-25.027),Vector3(9.333,3.69,.231),PAD,.381)
	block(site,Vector3(6.074,1.84,-25.027),Vector3(4.947,3.69,.231),PAD,.381)

func layout()->void:
	tube_mesh.radial_segments=10
	slab(.0,-8.52,25.615,40.647,PINE)
	panel(site,Vector3(.0,10.192,-8.52),Vector3(25.7,.214,40.71),SHADE,.306)
	for d:float in [-1.,1.]:
		solid(site,Vector3(d*10.594,1.678,-8.521),Vector3(4.576,3.46,40.534))
		block(site,Vector3(.0,4.971,-8.519+d*20.099),Vector3(25.575,10.391,.319),COOL,.327)
		panel(site,Vector3(.0,.823,-8.517+d*19.872),Vector3(25.22,1.646,.167),TEAL,.388)
		for h:float in [.149,1.666,1.774,4.669]:
			panel(site,Vector3(.0,h,-8.513+d*19.771),Vector3(25.256,.061,.093),PAPER,.81)
		for j in 7:
			var z:=8.56-5.702*j
			bleachers(d,z,j)
			glazing(d,j,z)
		for k in range(3):
			pipe(site,Vector3((10.626+.211*k)*d,7.862,-8.6),.142,40.34,STEEL,AX)
	for j in 7:roof(8.53-5.701*j,j)
	basket(9.198,-1.)
	basket(-26.1,1.)
	board()
	for i in 2:
		station(i)
		floor_key(i)
		grille(i)
	check_out()
	handover()

func handover()->void:
	# The service window is behind, not on, the third stripe. The player's
	# hands stay free and the empty crossing remains reachable from both sides.
	var p:=Vector3(2.22,.0,-28.176)
	var frame:=part(site,p)
	solid(site,p+Vector3(.0,1.428,.042),Vector3(3.621,2.853,.564))
	panel(frame,Vector3(.0,1.381,.0),Vector3(3.492,2.742,.298),TEAL,.441)
	panel(frame,Vector3(.0,1.664,.147),Vector3(2.409,1.389,.094),BLACK,.389)
	for d:float in [-1.,1.]:
		var x:=d*1.211
		panel(frame,Vector3(x,1.658,.206),Vector3(.112,1.532,.158),BRASS,.471)
		panel(frame,Vector3(x,1.643,.303),Vector3(.029,1.405,.027),SHINE,.519)
		panel(frame,Vector3(d*1.512,1.288,.239),Vector3(.403,2.404,.079),COOL,.462)
		for h:float in [.243,.313,.388,2.361,2.436]:
			panel(frame,Vector3(d*1.512,h,.298),Vector3(.321,.032,.042),SHADE,.372)
		for h:float in [.165,2.458]:
			pipe(frame,Vector3(x,h,.328),.067,.049,BRASS,AX)
	for y:float in [.096,.912,2.416,2.731]:
		panel(frame,Vector3(.0,y,.204),Vector3(3.518,.079,.172),STEEL,.433)
	panel(frame,Vector3(.0,.922,.286),Vector3(2.682,.126,.582),COPPER,.657)
	panel(frame,Vector3(.0,.977,.312),Vector3(2.669,.046,.571),WAX,.65)
	for i in 9:
		var x:=-1.009+i*.251
		panel(frame,Vector3(x,1.566,.226),Vector3(.031,1.1,.028),SHADE,.461)
	for i in 5:
		var h:=2.349-i*.119
		panel(frame,Vector3(.0,h,.238),Vector3(2.327,.11,.081),STEEL,.479,Vector3(-.187,.0,.0))
		panel(frame,Vector3(.0,h-.047,.275),Vector3(2.321,.018,.028),BRASS,.583)
	for d:float in [-1.,1.]:
		var x:=d*.297
		rod(frame,Vector3(x,1.741,.372),Vector3(x*1.24,2.28,.312),.018,ROPE)
	plaque(frame,Vector3(.0,1.578,.379),Vector2(1.146,.359),"夜班交接","NIGHT SHIFT",.00431,.0,PAPER)
	var stack:=Vector3(-.596,1.014,.381)
	for k in 4:
		var shift:=Vector3(-.011*k,.023*k,.0)
		panel(frame,stack+shift,Vector3(.427,.022,.279),PAPER if k!=3 else STRAP,.734,Vector3(.0,.026*k,.0))
		panel(frame,stack+shift+Vector3(-.188,.0,.014),Vector3(.039,.025,.287),BRASS,.651)
	pipe(frame,Vector3(.708,1.159,.39),.215,.327,PAPER)
	pipe(frame,Vector3(.708,1.327,.39),.222,.022,BLUE)
	pipe(frame,Vector3(.708,1.341,.39),.191,.008,BLACK)
	ring(frame,Vector3(.817,1.181,.391),.087,.021,PAPER,.881,12,true)
	panel(frame,Vector3(.0,2.495,.265),Vector3(2.046,.164,.372),TEAL,.443)
	panel(frame,Vector3(.0,2.413,.351),Vector3(1.836,.044,.161),AMBER,.967)
	lamp(frame,Vector3(.0,2.186,.786),.871,2.672,Color("#ffd6a4"))
	for m in 8:
		var x:=-1.007+m*.287
		panel(frame,Vector3(x,.478,.177),Vector3(.26,.671,.11),PAINT,.426)
		pipe(frame,Vector3(x,.695,.252),.039,.037,BRASS,AX)
