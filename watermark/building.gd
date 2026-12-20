extends "res://watermark/gauge.gd"
## Missing address • Lingchuan Water Service / Shift 23:57
var lamps:=0
func wall(x:float,z:float,w:float,d:float)->void:
	var extra:=Vector3(.026,0.,.026)
	block(site,Vector3(x,2.688,z),Vector3(w,5.377,d),Color("#8c9488"),.305)
	panel(site,Vector3(x,.641,z),Vector3(w,1.282,d)+extra,MOSS,.22)
	panel(site,Vector3(x,1.323,z),Vector3(w,.086,d)+extra*1.87,INK,.446)
	panel(site,Vector3(x,1.41,z),Vector3(w,.04,d)+extra*1.24,OLD,.691)
	panel(site,Vector3(x,.113,z),Vector3(w,.223,d)+extra*1.784,TEAL,.478)
	panel(site,Vector3(x,4.609,z),Vector3(w,.752,d)+extra*1.527,STEEL,.29)
func lum(p:Vector3,w:float,tone:Color,power:float,r:float)->void:
	var top:=5.252-p.y
	for s:float in [-1.,1.]:
		pipe(site,p+Vector3(s*.411*w,top*.5,.0),.029,top,INK)
		panel(site,p+Vector3(s*(w*.5-.06),-.069,0.),Vector3(.097,.139,.316),RUBBER,.46)
	panel(site,p,Vector3(w+.092,.129,.376),MOSS,.461)
	panel(site,p-Vector3.UP*.072,Vector3(w,.03,.312),FACE,.711)
	for v:float in [-.074,.074]:
		pipe(site,p+Vector3(.0,-.119,v),.049,w-.182,tone,AX,AMBER if tone.b<.72 else FLUOR)
	lamp(site,p-Vector3.UP*.383,power,r,tone)
	lamps+=1

func roof()->void:
	panel(site,Vector3(.0,5.471,2.93),Vector3(18.3,.342,32.33),Color("#515a57"),.303)
	panel(site,Vector3(11.812,5.446,11.331),Vector3(6.0,.291,6.901),TEAL,.306)
	for j in 10:
		var z:=-12.4+3.368*j
		panel(site,Vector3(.0,5.142,z),Vector3(18.,.293,.329),STEEL,.307)
		for x:float in [-8.533,8.533]:
			# The doorway has its own lintel; no phantom column in the aperture.
			if x>0. and absf(z-11.54)<1.877:continue
			panel(site,Vector3(x,2.582,z),Vector3(.38,5.19,.434),SAGE,.304)
			panel(site,Vector3(x,.893,z),Vector3(.397,1.786,.457),TEAL,.352)
			for k in 4:
				panel(site,Vector3(x,.582+.277*k,z),Vector3(.407,.118,.475),GOLD if k%2==0 else INK,.43)
	for side:float in [-1.,1.]:
		for k in 3:
			var x:=side*(7.763-.489*k)
			var c:=MOSS if k else MAROON
			pipe(site,Vector3(x,4.371,2.16),.397-.069*k,28.701,c,AZ,.446)
			for j in 16:
				var p:=Vector3(x,4.371,-11.826+1.812*j)
				pipe(site,p,.483-.065*k,.094,METAL,AZ,.455)
				pipe(site,p+Vector3.BACK*.101,.409-.053*k,.062,GOLD,AZ,.442)
				if j%2==0:panel(site,p+Vector3.UP*.56,Vector3(.051,1.106,.067),INK,.493)
		# Side gallery rails and dry cabinet banks behind pipes.
		for j in 7:
			var z:=-9.638+2.705*j
			var p:=Vector3(side*8.402,2.68,z)
			panel(site,p,Vector3(.162,1.331,1.954),TEAL,.478)
			for k in 11:
				panel(site,p+Vector3(-side*.124,-.507+.101*k,0.),Vector3(.118,.052,1.79),MOSS if k%2 else STEEL,.445,Vector3(0.,0.,-side*.389))
			for k in 4:
				panel(site,p+Vector3(-side*.193,.553,(-.697+k*.43)),Vector3(.06,.174,.033),BRASS,.56)
	# The transfer header, work tags and paired isolation bands.
	for j in 2:
		var z:=5.087-j*.482
		var y:=4.11+j*.378
		pipe(site,Vector3(.0,y,z),.239,15.084,MOSS if j else Color("#974f34"),AX,.46)
		for k in 14:
			pipe(site,Vector3(-7.151+k*1.092,y,z),.327,.095,BRASS,AX,.53)
	for z:float in [-10.731,-2.151,2.151,10.691]:
		var sag:=.38
		for k in 14:
			var t:=float(k)/14.
			var u:=float(k+1)/14.
			rod(site,Vector3(14.*t-7.,4.307-sag*sin(PI*t),z),Vector3(14.*u-7.,4.307-sag*sin(PI*u),z),.037,INK)
func walkway()->void:
	deck(site,-3.709,.0,12.739,10.476,12.278)
	deck(site,0.,.0,-9.818,17.859,6.436)
	deck(site,5.141,.0,10.695,7.712,8.19)
	deck(site,11.773,.0,11.54,5.786,4.284)
	wall(-8.929,2.8,.268,32.176)
	wall(8.917,-1.836,.266,22.766)
	wall(8.91,14.205,.277,1.245)
	wall(-3.701,18.908,10.601,.287)
	wall(.0,-13.063,18.096,.282)
	wall(1.514,12.762,.269,12.375)
	wall(11.657,9.427,5.781,.262)
	wall(11.685,13.644,5.799,.262)
	wall(14.633,11.54,.287,4.432)
	# Handover hall and reliable walk-out marks.
	for k in 3:panel(site,Vector3(13.081+k*.169,.007,11.54),Vector3(.077,.013,3.969),FROST,.783)
	for s:float in [-1.,1.]:
		var p:=Vector3(8.951,1.45,11.54+1.877*s)
		panel(site,p,Vector3(.436,2.9,.174),INK,.426)
		panel(site,p-Vector3.RIGHT*.238,Vector3(.073,2.862,.089),GRASS,FLUOR)
		solid(site,p,Vector3(.471,2.911,.196))
		panel(site,Vector3(11.436,.559,11.54+s*1.926),Vector3(4.863,.044,.073),GRASS,FLUOR)
		panel(site,Vector3(14.421,1.478,11.54+.794*s),Vector3(.135,2.956,1.566),MOSS,.459)
		panel(site,Vector3(14.337,1.838,11.54+.794*s),Vector3(.069,.88,.799),INK,.497)
		for j in 4:
			panel(site,Vector3(14.291,1.828,11.54+.794*s-.283+j*.183),Vector3(.064,.852,.024),BRASS,.523)
		panel(site,Vector3(14.257,.969,11.54+.204*s),Vector3(.071,.315,.071),BRASS,.56)
	block(site,Vector3(8.97,3.316,11.54),Vector3(.407,.846,4.021),TEAL,.474)
	plaque(site,Vector3(8.701,3.283,11.54),Vector2(2.821,.517),"夜 班 交 接","NIGHT HANDOVER",.00596,-HALF,FROST)
	plaque(site,Vector3(14.297,2.713,11.54),Vector2(2.1,.413),"水 务 处","WATER SERVICE",.00565,-HALF)
	plaque(site,Vector3(7.99,2.223,14.367),Vector2(1.313,.448),"← 交班","← EXIT",.00465,PI,FROST)
	# Far gallery directs the turn with a continuous painted brass curb.
	for n in 2:
		var z:=-8.516-n*.372
		panel(site,Vector3(.0,.005,z),Vector3(8.872,.009,.051),OLD,.76)
	for k in 7:
		var x:=-3.484+k*1.138
		for s:float in [-1.,1.]:
			panel(site,Vector3(x,.009,-8.706+s*.083),Vector3(.26,.019,.046),FACE,.75,Vector3(0.,s*.77,0.))
	plaque(site,Vector3(-4.07,3.327,-12.788),Vector2(4.486,.747),"二池浮台　右转 →","FLOAT 02   RIGHT →",.00891,.0,FROST)
	plaque(site,Vector3(4.23,1.869,-12.776),Vector2(3.183,.646),"转 身　过 浮 台","TURN TO FLOAT",.00749,.0,FROST)
	label3(site,Vector3(.0,3.206,-12.888),"23:57","",.01108,.0,GOLD)
	for k in 7:
		var x:=-7.33+k*.792
		var p:=Vector3(x,1.338,-12.592)
		if k<5 and k>1:continue
		block(site,p,Vector3(.731,2.676,.561),MOSS,.459)
		for j in 9:
			panel(site,p+Vector3(.0,-.934+.051*j,.302),Vector3(.556,.022,.058),INK,.537)
		panel(site,p+Vector3(.0,.051,.306),Vector3(.413,.291,.062),LAKE,.451)
		for b in 3:
			pipe(site,p+Vector3((b-1)*.108,.05,.37),.069,.047,OLD,AZ,AMBER if b==1 else .414)
func room()->void:
	var steel:=part(site,Vector3.ZERO)
	for s:float in [-1.,1.]:
		motor_unit(steel,Vector3(6.996*s,0.,-10.38),s)
	motor_unit(steel,Vector3(-6.938,0.,9.311),-1.)
	# Two stencilled risers and a little cabinet where the shift starts.
	for k in 4:
		var z:=13.67+k*1.093
		var p:=Vector3(-7.558,1.099,z)
		block(site,p,Vector3(1.402,2.198,1.051),TEAL,.448)
		panel(site,p+Vector3(.716,.0,.0),Vector3(.068,2.086,.969),STEEL,.44)
		panel(site,p+Vector3(.765,.582,.0),Vector3(.055,.323,.561),INK,.417)
		for a in 4:
			panel(site,p+Vector3(.778,.522,-.208+a*.129),Vector3(.065,.119,.086),GOLD if a==k else METAL,.76)
		for j in 11:
			panel(site,p+Vector3(.772,-.428-.041*j,.0),Vector3(.048,.025,.714),INK,.542)
	plaque(site,Vector3(-8.104,3.16,15.38),Vector2(3.801,.578),"岭川市　/　调水站","LINGCHUAN  /  TRANSFER",.00614,HALF,FROST)
	for k in 2:
		var x:=-2.123+.651*k
		rod(site,Vector3(x,4.393,11.458),Vector3(x,3.368,11.458),.027,METAL)
	plaque(site,Vector3(-1.813,3.26,11.458),Vector2(3.653,.604),"检修　/　转水台","SERVICE  /  TRANSFER",.00629)
	for j in 2:
		var p:=Vector3(.53,1.329,15.361-1.157*j)
		block(site,p,Vector3(.947,2.658,1.023),MOSS,.436)
		for k in 3:
			var ctr:=p+Vector3(-.496,-.642+.717*k,.0)
			panel(site,ctr,Vector3(.049,.582,.913),STEEL,.452)
			panel(site,ctr-Vector3.RIGHT*.057,Vector3(.089,.059,.346),BRASS,.517)
	bottles(Vector3(-1.726,0.,17.998))
	# Drain grates on the dry area and salt residue at their lips.
	for k in 2:
		var z:=9.35+3.41*k
		panel(site,Vector3(4.281,.003,z),Vector3(3.069,.007,.264),INK,.165)
		for n in 39:
			panel(site,Vector3(2.803+.077*n,.011,z),Vector3(.026,.012,.263),STEEL,.47)
	for x:float in [-4.28,4.28]:
		for z:float in [-8.863,8.826]:
			lum(Vector3(x,3.804,z),2.538,Color("#c5ebdf"),1.31,6.944)
		lum(Vector3(x,3.723,.0),3.021,Color("#aedad5"),1.742,7.492)
		for z:float in [-4.86,4.86]:
			lamp(site,Vector3(x+signf(x)*1.736,1.247,z),.833,4.528,Color("#ffb362"))
			lamps+=1
	lum(Vector3(-1.067,3.45,7.974),1.385,Color("#ffda9b"),1.307,4.917)
	lum(Vector3(-4.282,3.673,15.491),2.524,Color("#e7dbc2"),1.281,6.467)
	lum(Vector3(.0,3.583,-11.121),2.417,Color("#ebbe87"),1.44,6.52)
	lum(Vector3(4.412,3.785,13.574),2.881,Color("#dfdabb"),1.566,5.671)
	lum(Vector3(11.273,3.402,11.539),1.852,Color("#e8b979"),1.562,5.53)
func layout()->void:
	walkway()
	roof()
	ponds()
	gauge()
	record_wall()
	room()
