extends "res://afterheat/relay.gd"
## Called only by freeze.gd. Most surfaces use one shared opaque shader.
func wall(x:float,z:float,w:float,d:float)->void:
	var at:=Vector3(x,HEIGHT*.5,z)
	block(site,at,Vector3(w,HEIGHT,d),Color("#b7b39d"),.235)
	panel(site,Vector3(x,.612,z),Vector3(w+.037,1.224,d+.037),GREEN,.178)
	panel(site,Vector3(x,1.268,z),Vector3(w+.067,.085,d+.067),MAIL,.345)
	panel(site,Vector3(x,1.329,z),Vector3(w+.061,.032,d+.061),DUST,.511)
	panel(site,Vector3(x,.127,z),Vector3(w+.082,.254,d+.082),SHADOW,.34)
	panel(site,Vector3(x,3.635,z),Vector3(w+.072,.447,d+.072),AGED,.231)

func partition(z:float,double_gate:bool)->void:
	if double_gate:
		wall(0.,z,3.032,.336)
		wall(-5.297,z,2.906,.336)
		wall(5.297,z,2.906,.336)
	else:
		wall(-3.959,z,5.59,.336)
		wall(3.959,z,5.59,.336)

func in_lamp(p:Vector3,span:float,warm:bool,power:float,reach:float)->void:
	# One common ceiling body keeps all the fixture casings in the same batch.
	for d:float in [-1.,1.]:
		var t:=p+Vector3(d*(span*.5-.074),0.,.0)
		rod(site,t+Vector3.UP*.032,t+Vector3.UP*(3.89-p.y),.022,INK)
		panel(site,t,Vector3(.086,.159,.291),INK,.44)
		pipe(site,p+Vector3(.0,-.081,.063*d),.058,span-.197,PEARL,AX,.929 if warm else FLUOR)
	panel(site,p+Vector3.UP*.049,Vector3(span,.095,.294),AGED,.335)
	lamp(site,p-Vector3.UP*.281,power,reach,Color("#ffd3a2") if warm else Color("#b1d5cf"))
	room_lamps+=1

func lighting()->void:
	for s:float in [-1.,1.]:
		for i in 2:
			var z:=4.-12.*i
			in_lamp(Vector3(s*2.75,3.328,z+2.662),2.139,false,1.283,6.17)
			in_lamp(Vector3(s*2.812,3.321,z-3.346),1.494,true,.842,5.91)
	for z:float in [17.368,11.68,-2.761]:
		in_lamp(Vector3(.0,3.337,z),2.673,z>14.,1.129,7.68)
	in_lamp(Vector3(-2.68,3.44,-16.848),2.71,false,1.219,6.571)
	in_lamp(Vector3(3.651,3.31,-17.238),1.847,true,.945,6.136)
	in_lamp(Vector3(3.655,3.34,-21.663),1.632,false,1.242,5.73)
	in_lamp(Vector3(0.,3.347,21.914),1.695,false,.775,5.438)

func conduits()->void:
	panel(site,Vector3(0.,3.984,-.609),Vector3(13.556,.241,47.614),Color("#6d736d"),.235)
	for j in 19:
		var z:=22.475-j*2.542
		panel(site,Vector3(.0,3.779,z),Vector3(13.395,.171,.159),AGED,.333)
		for s:float in [-1.,1.]:
			var p:=Vector3(s*5.673,3.516,z)
			panel(site,p,Vector3(1.164,.059,.099),METAL,.523)
			for k in 2:panel(site,p+Vector3((2*k-1)*.514,.193,.0),Vector3(.035,.372,.043),INK,.44)
	for s:float in [-1.,1.]:
		for n in 6:
			var p:=Vector3(s*(5.226+.163*n),3.609,-.63)
			pipe(site,p,.117,47.188,COPPER if n==1 else SHADOW,AZ,.341)
			tubes+=1
			for i in 6:
				pipe(site,p+Vector3.BACK*(20.-7.96*i),.135,.118,TAPE if n%2 else BRASS,AZ,.433)
		for z:float in [15.,4.,-8.,-19.]:
			for i in 3:
				var x:=s*(6.164-.102*i)
				pipe(site,Vector3(x,1.802,z+.293),.073,3.567,BROWN,Vector3.ZERO,.531)
				for y:float in [.247,1.248,2.243,3.252]:
					pipe(site,Vector3(x,y,z+.293),.093,.094,BRASS)
	# Tiled service lane with aluminium edging. No floor decals across doors.
	for j in 4:
		for x:float in [-5.522,5.522]:
			panel(site,Vector3(x,.006,17.481-11.831*j),Vector3(.064,.008,11.793),DUST,.561)

func cabinet(p:Vector3,side:float,k:int)->void:
	# Same outline, but different cable drapes, stores and inspection tabs.
	var near:=Vector3(-side,0.,0.)
	panel(site,p+Vector3.UP*1.421,Vector3(.872,2.842,1.036),MAIL,.341)
	panel(site,p+near*.438+Vector3.UP*1.429,Vector3(.022,2.671,.979),STEEL,.335)
	panel(site,p+near*.461+Vector3.UP*2.19,Vector3(.034,.934,.879),INK,.344)
	panel(site,p+near*.482+Vector3.UP*2.565,Vector3(.035,.115,.674),DUST,.581)
	for i in 5:
		panel(site,p+near*.47+Vector3(.0,.281+i*.048,.0),Vector3(.068,.024,.767),INK,.433)
	for row in 4:
		var q:=p+near*.487+Vector3.UP*(1.841+row*.161)
		panel(site,q,Vector3(.035,.112,.827),AGED,.33)
		for n in 6:
			var d:=q+near*.031+Vector3(.0,.0,-.331+.132*n)
			pipe(site,d,.052,.057,BRASS if (n+row)%4==2 else RUBBER,AX,.544)
		if (k+row)%3==1:panel(site,q+Vector3(.0,.058,.26)+near*.041,Vector3(.022,.018,.188),CREAM,.695)
	for n in 4:
		var t:=p+near*.481+Vector3(.0,.696+n*.252,.0)
		panel(site,t,Vector3(.029,.219,.837),TEAL,.355)
		panel(site,t+near*.024,Vector3(.042,.034,.245),BRASS,.54)
	if k%3==0:
		for n in 2:
			var d:=p+near*.536+Vector3(.0,1.944+.161*n,.0)
			coil(site,d+Vector3.FORWARD*.261,d+Vector3.BACK*.223,.681+.144*n,.018,TAPE if n else CORD)
	panel(site,p+Vector3.UP*2.819,Vector3(.948,.076,1.079),AGED,.392)

func gallery()->void:
	for s:float in [-1.,1.]:
		for lane in 4:
			var z:float=[21.852,13.682,2.593,-9.421][lane]
			var count:int=[5,7,7,6][lane]
			for k in count:
				var base:=Vector3(6.107*s,.0,z-1.087*k)
				cabinet(base,s,k+lane)
			solid(site,Vector3(6.107*s,1.422,z-1.087*(count-1)*.5),Vector3(1.116,2.847,1.087*count))
	for z:float in [4.,-8.]:
		var s:=-1. if z>0 else 1.
		var end:=z-6.287
		wall(.0,z-3.137,.307,6.261)
		wall(3.329*s,end,6.711,.319)
		dead_end(Vector3(2.672*s,.0,end+.375),s)
		for n in 4:
			var p:=Vector3(.48*s,1.403,z-1.294-n*1.24)
			block(site,p,Vector3(.595,2.81,.833),GREEN,.364)
			for m in 5:
				panel(site,p+Vector3(.323*s,.557-.106*m,.0),Vector3(.053,.042,.753),INK,.444)
		# Way back is on the back of the same opening; never lock it behind the player.
		plaque(site,Vector3(2.68*s,3.115,z-.277),Vector2(2.264,.461),"原 路 返 回","RETURN",.00573,PI,FOG)

func sample_wall()->void:
	for side:float in [-1.,1.]:
		var p:=Vector3(3.704*side,1.133,15.577)
		block(site,p,Vector3(3.583,2.266,.694),STEEL,.339)
		for i in 3:
			end_gear(site,p+Vector3((i-1)*1.162,.171,.394),i+int(side))
		panel(site,p+Vector3(.0,-.64,.674),Vector3(3.755,.116,.547),BROWN,.429)
		solid(site,p+Vector3(.0,-.877,.668),Vector3(3.753,.606,.581))
		plaque(site,Vector3(3.61*side,2.789,15.274),Vector2(3.1,.603),"岭 川 市　／　旧 话 局" if side<0. else "夜 班　／　显 温 核 对","LINGCHUAN   /   EXCHANGE" if side<0 else "NIGHT   /   HEAT TRACE",.00586)
	var p:=Vector3(-3.368,.676,16.233)
	handset(site,p)
	coil(site,p+Vector3.LEFT*.314,p+Vector3(-.844,.851,-.015),.637,.02,CORD)
	for row in 3:
		panel(site,Vector3(3.975+.008*row,.56+.019*row,16.288),Vector3(.591,.024,.342),DUST if row==1 else CREAM,.598,Vector3(.0,row*.079-.049,.0))
	label3(site,Vector3(.0,2.801,15.394),"23:57","",.00431,.0,CREAM)
	for j in 5:
		register_bar(site,j)
	for z:float in [4.,-8.]:
		plaque(site,Vector3(.0,2.321,z+.247),Vector2(2.661,.451),"总 机　／　撤 号","EXCHANGE  /  CLOSED",.00486)
		panel(site,Vector3(.0,1.278,z+.271),Vector3(1.898,1.286,.177),TEAL,.315)
		for i in 3:
			panel(site,Vector3(-.599+.583*i,1.359,z+.382),Vector3(.474,.758,.081),AGED,.343)
			for j in 6:panel(site,Vector3(-.601+.583*i,1.612-.057*j,z+.429),Vector3(.383,.022,.023),INK,.432)
			pipe(site,Vector3(-.599+.583*i,1.135,z+.438),.077,.031,BRASS,AZ)
		solid(site,Vector3(.0,1.149,z+.323),Vector3(1.941,1.921,.269))
		plaque(site,Vector3(.0,1.771,z-.267),Vector2(2.531,.393),"旧 话 局","EXCHANGE",.00482,PI)

func booth()->void:
	# A locked, waist-height cable rail; NO invisible blocker across the evidence.
	var ctr:=-2.68
	var front:=-17.538
	var frame:=Vector3(ctr,.0,front)
	block(site,frame+Vector3.UP*.341,Vector3(6.367,.682,.283),GREEN,.332)
	solid(site,frame+Vector3.UP*.952,Vector3(6.365,.603,.094))
	for h:float in [.727,1.019,1.217]:
		panel(site,frame+Vector3.UP*h,Vector3(6.366,.057,.085),BRASS,.525)
	for i in 39:
		panel(site,frame+Vector3((i-19)*.163,.939,.0),Vector3(.026,.566,.031),AGED,.336)
	for s:float in [-1.,1.]:
		block(site,frame+Vector3(1.392*s,1.713,.0),Vector3(.096,3.426,.144),INK,.432)
		for i in 4:
			panel(site,frame+Vector3(1.392*s,.488+i*.116,.0),Vector3(.106,.065,.157),YELLOW,INERT)
		for i in 11:
			panel(site,frame+Vector3((1.52+i*.156)*s,2.206,.0),Vector3(.019,2.017,.023),STEEL,.522)
	panel(site,frame+Vector3.UP*3.301,Vector3(6.357,.074,.081),BRASS,.53)
	plaque(site,frame+Vector3(-.11,1.029,.099),Vector2(1.491,.309),"空席　/　已封","EMPTY  /  SEALED",.00417,.0,CREAM)
	for s:float in [-1.,1.]:
		panel(site,frame+Vector3(s*.895,.993,.177),Vector3(.074,.614,.016),TAPE,.693,Vector3(0.,.0,-s*.27))
	wall(-2.993,-19.951,7.49,.388)
	wall(.597,-18.667,.261,2.334)
	var desk:=Vector3(ctr,1.07,-19.574)
	panel(site,desk,Vector3(2.315,1.718,.356),INK,.336)
	panel(site,desk+Vector3(.0,.04,.233),Vector3(2.157,1.488,.114),MAIL,.338)
	for y:float in [1.188,2.515]:
		var at:=Vector3(ctr,y,-19.404)
		if y>2.:panel(site,at-Vector3.BACK*.189,Vector3(2.283,.964,.261),GREEN,.34)
		panel(site,at,Vector3(1.951,.622,.188),BRASS,.551)
		panel(site,at+Vector3.BACK*.117,Vector3(1.835,.553,.067),INSET,CONTACT if y<2. else .421)
		for k in 2:
			var x:=(-.804+1.608*k)
			pipe(site,at+Vector3(x,.0,.151),.046,.039,BRASS,AZ)
		for j in 3:
			var x:=(j-1)*.315
			var h:float=[-.036,.038,-.055][j]
			if y>2.:
				var pad:=bracket(site,"Pad"+str(j),at+Vector3(x,h,.226))
				panel(pad,Vector3.ZERO,Vector3(.242,.334,.126),DUST,.71+j*.015)
				panel(pad,Vector3(.0,.121,.069),Vector3(.16,.038,.014),BRASS,.539)
				# Small white semaphore pivots out, far larger in profile than key travel.
				var flag:=bracket(site,"Flag"+str(j),at+Vector3(x,.308,.085))
				panel(flag,Vector3(.0,.106,.0),Vector3(.214,.216,.041),Color("#e49e52"),.881)
				panel(flag,Vector3(.0,.111,.024),Vector3(.041,.153,.017),INK,.41)
	plaque(site,Vector3(ctr,1.855,-19.244),Vector2(2.121,.325),"应 答 板　／　停 用","CALLS  /  CLOSED",.00487)
	plaque(site,Vector3(ctr,3.448,-19.618),Vector2(2.116,.406),"总 机　／　空 席","EMPTY SWITCH",.00495)
	label3(site,Vector3(ctr-1.862,2.493,-19.661),"23:57","",.0071,.0,CREAM)
	for s:float in [-1.,1.]:
		var p:=Vector3(ctr+1.951*s,1.436,-19.612)
		end_gear(site,p,3)
		panel(site,p+Vector3(.0,-.945,.173),Vector3(1.272,.114,.576),BROWN,.414)
	var rocker:=bracket(site,"Receiver",Vector3(ctr+1.836,1.415,-18.948))
	handset(rocker,Vector3.ZERO,.692)
	for s:float in [-1.,1.]:
		panel(site,rocker.position+Vector3(.187*s,-.123,-.141),Vector3(.084,.237,.339),BRASS,.542)
	coil(site,rocker.position+Vector3(.285,-.015,.0),rocker.position+Vector3(.481,-.549,-.295),.352,.021,BROWN)
	# Empty switch chair offset so neither set of contacts is hidden.
	var spot:=Vector3(ctr-1.191,.664,-18.272)
	panel(site,spot,Vector3(.662,.107,.633),BROWN,.463)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			rod(site,spot+Vector3(s*.231,.0,.226*t),spot+Vector3(s*.273,-.655,.272*t),.042,METAL)
		rod(site,spot+Vector3(s*.269,-.049,.287),spot+Vector3(s*.274,.682,.355),.046,METAL)
	for i in 3:
		panel(site,spot+Vector3(.0,.396+i*.111,.356),Vector3(.616,.091,.067),BROWN,.424)
	# Exit to the right. Three stripes ahead of a municipal title; no hidden latch.
	wall(1.231,-21.981,1.812,4.324)
	wall(5.929,-21.981,1.684,4.324)
	wall(3.617,-24.127,6.333,.342)
	wall(-6.174,-18.759,1.173,2.663)
	for s:float in [-1.,1.]:
		var pos:=Vector3(3.609+s*1.472,1.481,-19.748)
		block(site,pos,Vector3(.164,2.962,.387),MAIL,.382)
		panel(site,pos+Vector3(.0,.0,.211),Vector3(.075,2.902,.048),PALE,CLEAR)
	block(site,Vector3(3.609,3.396,-19.741),Vector3(3.157,.939,.371),AGED,.242)
	plaque(site,Vector3(3.609,3.089,-19.47),Vector2(2.556,.482),"夜 班 交 接","NIGHT HANDOVER",.00569,.0,PEARL)
	plaque(site,Vector3(3.609,1.833,-23.864),Vector2(2.104,.498),"总 务 处","CIVIC SERVICE",.00558)
	for j in 3:panel(site,Vector3(3.609,.008,-21.647-j*.189),Vector3(2.778,.013,.069),PEARL,.881)
	# Keep the real right turn inside the horizontal view at the witness line.
	# The arrow shares the physical exit strip material, not the text font.
	var turn:=Vector3(-.706,2.035,-17.387)
	panel(site,turn,Vector3(.996,.373,.071),STEEL,.359)
	panel(site,turn+Vector3.BACK*.044,Vector3(.941,.325,.028),INK,.431)
	label3(site,turn+Vector3(-.224,.0,.069),"交班","EXIT",.00402,.0,PEARL)
	panel(site,turn+Vector3(.186,.0,.077),Vector3(.339,.044,.022),PALE,CLEAR)
	for sign_y:float in [-1.,1.]:
		panel(site,turn+Vector3(.306,sign_y*.052,.077),Vector3(.165,.047,.022),PALE,CLEAR,Vector3(.0,.0,-.771*sign_y))
	for i in 4:panel(site,Vector3(3.609,.541+i*.167,-23.912),Vector3(2.081,.078,.065),SHADOW,.37)

func viewfinder()->void:
	# Pocket optical module; on entry the baked joint attaches to the hand camera.
	var arm:=bracket(site,"Finder",Vector3.ZERO)
	panel(arm,Vector3.ZERO,Vector3(.091,.068,.046),CASE,.414)
	panel(arm,Vector3(.0,.003,.023),Vector3(.086,.056,.01),AGED,.536)
	panel(arm,Vector3(.0,.003,.028),Vector3(.075,.041,.006),SHADOW,.414)
	for i in 10:
		panel(arm,Vector3((i-4.5)*.006,.003,.033),Vector3(.004,.015+.005*float(i%3),.004),CREAM,DETENT)
	for s:float in [-1.,1.]:
		panel(arm,Vector3(s*.045,.0,.0),Vector3(.007,.071,.051),RUBBER,.43)
		pipe(arm,Vector3(s*.038,.027,.031),.004,.005,METAL,AZ)
	pipe(arm,Vector3(-.018,.0,-.028),.061,.042,INK,AZ)
	panel(arm,Vector3(.0,-.053,-.005),Vector3(.051,.066,.031),SHADOW,.433)

func layout()->void:
	# Same continuous finish and top plane. Keep individual collider spans short:
	# the full 47.492 m box lets the shoe dip during a level side-step.
	panel(site,Vector3(.0,-.19,-.503),Vector3(13.53,.38,47.492),FLOOR,.12)
	var span:=47.492/7.
	for i in 7:
		for j in 3:
			solid(site,Vector3((j-1)*4.51,-.19,-.503+(3-i)*span),Vector3(4.51,.38,span))
	wall(.0,23.116,13.532,.296)
	for s:float in [-1.,1.]:wall(6.729*s,-.56,.291,47.551)
	partition(15.,false)
	partition(4.,true)
	partition(-8.,true)
	conduits()
	gallery()
	sample_wall()
	booth()
	lighting()
	viewfinder()
