extends "res://ghostlamp/truck.gd"
## Offline set dressing. Baked by print_venue.gd; never rebuilt while playing.
const Chair:=preload("res://ghostlamp/chair.gd")
const VOILE:=Color("#867568")
const BLUE:=Color("#83b9b5")
const SEAM:=Color("#b59369")
const FLAT:=Color("#554a3f")
const OLD:=Color("#bec0ac")
const PLUM:=Color("#531f2c")

func curtain(parent:Node3D,at:Vector3,w:float,h:float,turn:=.0,col:=VELVET)->void:
	# Guipure and braid follow the actual arc. The lower edge scallops gently.
	var count:=ceili(w/.071)
	var forward:=Vector3.BACK.rotated(Vector3.UP,turn)
	var span:=Vector3.RIGHT.rotated(Vector3.UP,turn)
	var last:=at-span*w*.5
	for i in range(1,count+1):
		var u:=float(i)/count
		var phase:=TAU*(u*maxf(2.,roundf(w/.428)))
		var next:=at+span*w*(u-.5)+forward*(.116*sin(phase)+.019*sin(2.*phase))
		var foot:=.026+.037*cos(.5*phase)+.053*(sin((u-.32)*PI)+.131*cos(phase))
		var d:=next-last
		var base:=(next+last)*.5
		var rot:=Vector3(.0,atan2(-d.z,d.x),.0)
		var deep:=d.length()+.005
		panel(parent,base+Vector3.UP*(h+foot)*.5,Vector3(deep,h-foot,.034),col.lerp(PLUM,.218*(1.-sin(phase-.36))),.414,rot)
		for j in 2:
			panel(parent,base+Vector3.UP*(foot+.085+j*.066),Vector3(deep,.025 if j==0 else .043,.043),SEAM if j==0 else GOLD,.538,rot)
		last=next

func rail(p:Vector3,w:float,rot:float,h:float,side:=false)->void:
	var across:=Vector3.RIGHT.rotated(Vector3.UP,rot)
	var turns:=Vector3(.0,rot,.0)
	for a in [[.083,.142,LACQUER],[.47,.037,STEEL],[h,.055,GOLD]]:
		panel(site,p+Vector3.UP*a[0],Vector3(w,a[1],.058),a[2],.532,turns)
	var count:=ceili(w/.732)
	for i in count+1:
		var corner:=p+across*(float(i)/count-.5)*w
		pipe(site,corner+Vector3.UP*h*.5,.05,h,STEEL)
		pipe(site,corner+Vector3.UP*.09,.108,.18,METAL)
		if i%3==0:
			for y in [.199,.263]:
				pipe(site,corner+Vector3.UP*y,.059,.042,EDGE,Vector3.ZERO,.71)
	var sz:=Vector3(.129,1.524,w) if side else Vector3(w,1.524,.129)
	solid(site,p+Vector3.UP*.762,sz)



func balcony()->void:
	var seats:=part(site,Vector3(.0,-.617,9.721))
	for row in 7:
		var z:=.622+row*1.013
		var y:=.231*row
		panel(seats,Vector3(.0,y-.187,z),Vector3(14.6,.36,1.07),DARK,.184)
		panel(seats,Vector3(.0,y-.158,z-.532),Vector3(14.6,.086,.04),CLOTH,.637)
		for side in [-1.,1.]:
			var p:=Vector3(.625*side,y+.021,z)
			panel(seats,p,Vector3(.044,.024,.282),Color("#bb7437"),2.)
			for chair in 8:
				var at:=Vector3((1.011+chair*.782)*side,y,z)
				panel(seats,at+Vector3(.0,.708,.251),Vector3(.638,.743,.095),CLOTH if row%3 else LEATHER,.612,Vector3(.096,.0,.0))
				panel(seats,at+Vector3(.0,1.089,.283),Vector3(.552,.061,.118),CLOTH,.617)
				panel(seats,at+Vector3(.0,.456,.181),Vector3(.542,.452,.117),LEATHER,.641,Vector3(-.224,.0,.0))
				for arm in [-.299,.299]:
					panel(seats,at+Vector3(arm,.282,.066),Vector3(.058,.592,.095),STEEL,.547)
					panel(seats,at+Vector3(arm,.584,.009),Vector3(.059,.041,.471),BOARD,.277)
				if (chair*7+row*11+int(side))%8==0:
					# The very back of every seat remains empty. A number of them carry coats.
					panel(seats,at+Vector3(.0,.792,.183),Vector3(.446,.656,.087),TEAL,.612,Vector3(.132,.0,.051))
					rod(seats,at+Vector3(-.141,1.032,.047),at+Vector3(-.347,.438,.004),.112,TEAL,.627)
					rod(seats,at+Vector3(.14,1.03,.06),at+Vector3(.234,.594,.113),.096,TEAL,.627)
	panel(seats,Vector3(.0,3.075,7.381),Vector3(14.624,7.54,.336),PLUM,.182)
	for i in 3:
		var p:=Vector3(-2.+2.*i,3.672,7.198)
		panel(seats,p,Vector3(1.527,.71,.114),STEEL)
		panel(seats,p-Vector3.BACK*.066,Vector3(1.437,.613,.038),DARK)
		for side in [-.421,.421]:
			panel(seats,p+Vector3(side,-.277,-.086),Vector3(.11,.02,.04),Color("#825833"),2.)
	for s in [-1.,1.]:
		for i in 5:
			var front:=Vector3(s*7.11,1.322+i*.322,.874+i*1.39)
			panel(seats,front,Vector3(.212,.702,.164),BOARD,.28)
			panel(seats,front-Vector3(s*.125,.0,.0),Vector3(.1,.475,.104),Color("#da9145"),2.)
		for j in 2:
			lamp(seats,Vector3(s*4.39,2.881+j*.45,1.471+j*3.9),.62,5.94,Color("#ff945b"))
	rail(Vector3(.0,.0,9.66),14.68,.0,1.09)
	plaque(site,Vector3(.0,.727,9.583),Vector2(2.201,.411),"散场后　请勿入座","HOUSE CLOSED",.00528,PI)

func roof()->void:
	panel(site,Vector3(.0,6.74,.0),Vector3(14.94,.315,34.81),DARK,.191)
	for n in 10:
		var z:=-11.832+n*2.58
		for x in [-4.86,.0,4.86]:
			pipe(site,Vector3(x,6.29,z),.037,.641,STEEL)
		for y in [5.9,6.387]:pipe(site,Vector3(.0,y,z),.068,14.64,STEEL,FZ)
		for j in 14:
			rod(site,Vector3(-7.23+j*1.034,5.924+.43*(j%2),z),Vector3(-6.196+j*1.034,6.354-.43*(j%2),z),.044,STEEL)
	for x in [-5.83,-3.11,3.14,6.051]:
		pipe(site,Vector3(x,5.726,-1.81),.084,22.53,STEEL,FX)
		for j in range(5):
			var p:=Vector3(x,5.433,6.472-j*3.91)
			pipe(site,p+Vector3.UP*.231,.071,.216,METAL)
			pipe(site,p,.347,.524,INK,Vector3(.439,.0,.0))
			pipe(site,p-Vector3(.0,.247,.111),.351,.048,METAL,Vector3(.439,.0,.0))
			pipe(site,p-Vector3(.0,.279,.122),.233,.025,DARK,Vector3(.439,.0,.0))

func stage()->void:
	# Actual cut in the stage; the bridge spans it only after the brake sets.
	var front:=Focus.FRONT
	var back:=Focus.BACK
	slab(.0,(front+9.79)*.5,14.68,9.79-front,BOARD)
	slab(.0,(back-13.51)*.5,14.68,back+13.51,BOARD)
	slab(-1.935,(back+front)*.5,10.81,front-back,BOARD)
	slab(6.665,(back+front)*.5,1.35,front-back,DARK)
	panel(site,Vector3(Focus.AISLE,-2.312,-.27),Vector3(2.55,.212,8.14),RUBBER,.175)
	for s in [-1.,1.]:
		var x:float=Focus.AISLE+s*1.259
		rail(Vector3(x,.0,-.27),7.945,HALF,1.106,true)
		panel(site,Vector3(x,-1.128,-.27),Vector3(.11,2.27,7.96),LACQUER,.754)
		for k in 4:
			pipe(site,Vector3(x-s*.091,-.958,-3.51+k*2.112),.079,2.157,METAL)
			panel(site,Vector3(x-s*.07,.12,-3.44+k*2.065),Vector3(.09,.054,.239),Color("#7bb0af"),2.)
	rail(Vector3(-1.932,.0,front),10.809,.0,1.018)
	rail(Vector3(6.668,.0,front),1.359,.0,1.4)
	for x in [-7.44,7.44]:
		block(site,Vector3(x,3.08,1.496),Vector3(.20,7.02,32.46),Color("#51423b"),.194)
		for i in 11:
			panel(site,Vector3(x*.971,2.925,-11.64+2.521*i),Vector3(.217,6.241,.276),BOARD,.277)
		for y in [.165,1.018,3.687]:
			panel(site,Vector3(x*.965,y,1.496),Vector3(.192,.129,32.46),STEEL,.528)
	for shade in [[-1.94,10.8],[6.66,1.356]]:
		var x:float=shade[0]
		var w:float=shade[1]
		block(site,Vector3(x,2.878,back),Vector3(w,5.756,.237),DARK,.174)
		curtain(site,Vector3(x,.0,back-.16),w,5.651,PI,PLUM)
	# Inspection scrim and house name. Leave the bottom clear under the truck.
	panel(site,Vector3(.0,2.37,-3.342),Vector3(6.398,4.68,.135),VOILE,.886)
	pipe(site,Vector3(.0,4.736,-3.342),.091,6.525,GOLD,FZ)
	pipe(site,Vector3(.0,.112,-3.342),.088,6.517,STEEL,FZ)
	for edge in [-3.196,3.196]:
		for i in 12:
			pipe(site,Vector3(edge,.192+i*.401,-3.24),.044,.052,BRASS,FX)
	# Burgundy proscenium on brass ties.
	curtain(site,Vector3(-5.145,.0,-2.936),4.281,5.884,.0)
	curtain(site,Vector3(3.128,.0,-2.939),.609,5.884,.0)
	curtain(site,Vector3(6.663,.0,-2.87),1.322,5.884,.0)
	curtain(site,Vector3(.0,4.277,-2.77),14.607,1.741,.0)
	plaque(site,Vector3(.0,4.911,-2.52),Vector2(4.49,.852),"岭 川 市 工 人 剧 场","LINGCHUAN  WORKERS’  THEATRE",.00826,.0,GOLD)
	for s in [-1.,1.]:
		for j in 2:
			var z:=1.32+j*1.921
			var x:float=(-5.07 if s<0. else 6.669)
			curtain(site,Vector3(x,.0,z),4.39 if s<0. else 1.297,5.86,.0)
			pipe(site,Vector3(x,1.314,z+.09),.092,3.712 if s<0. else 1.13,BRASS,FZ)
		curtain(site,Vector3(7.039*s,.0,6.515),5.721,5.951,-s*HALF)
	# Side crossing is framed by the same counterweight and worn braid.
	for x in [3.508,5.971]:
		pipe(site,Vector3(x,2.921,3.54),.13,5.82,STEEL)
		pipe(site,Vector3(x,2.871,-3.925),.16,5.74,BRASS)
		curtain(site,Vector3(x,.0,-3.86),.403,5.82,.0)
	curtain(site,Vector3(4.734,2.583,-3.802),2.645,3.31,.0)
	plaque(site,Vector3(4.741,2.896,3.529),Vector2(2.308,.47),"换 景 桥","STAGE BRIDGE",.00568)
	for k in 2:
		var s:float=-1.+2.*k
		var p:=Vector3(Focus.TOE.x*s,.0,-3.177)
		panel(site,p+Vector3.UP*.196,Vector3(.713,.389,.133),DARK,.816)
		for e in [-.343,.343]:
			panel(site,p+Vector3(e,.255,.066),Vector3(.048,.513,.046),GOLD,.543)
		panel(site,p+Vector3(.0,.106,.069),Vector3(.716,.044,.081),BRASS,.54)
		panel(site,p+Vector3(.0,.195,.093),Vector3(.292,.152,.025),EDGE,.927)
		panel(site,p+Vector3(.0,.229,.114),Vector3(.165,.028,.016),LACQUER,.817)
		panel(site,p+Vector3(.0,.013,.27),Vector3(.626,.023,.572),STEEL,.552)
		for j in k+1:
			panel(site,p+Vector3((j-k*.5)*.126,.031,.272),Vector3(.063,.015,.457),TYPE,.927)
	# Lamp rail and scenery track, with physical explanations for the moving pieces.
	for x in [-2.613,2.613]:
		pipe(site,Vector3(x,.048,.0),.121,3.717,STEEL,FX)
		for j in 5:panel(site,Vector3(x,.045,-1.5+.75*j),Vector3(.312,.073,.12),DARK)
		pipe(site,Vector3(x,4.774,3.435),.062,2.19,METAL)
	for y in [3.764,3.928]:pipe(site,Vector3(.0,y,3.435),.098,5.348,BRASS,FZ)
	for n in 5:
		panel(site,Vector3((n-2)*.84,3.77,3.498),Vector3(.095,.13,.045),TYPE,.716)
	for x in [-2.257,2.257]:
		pipe(site,Vector3(x,1.892,3.469),.064,3.861,STEEL)
		for y in [.38,1.17,1.37,2.426,3.37]:
			pipe(site,Vector3(x,y,3.469),.089,.061,BRASS)
	lamp(site,Vector3(.0,3.307,5.58),1.37,5.1,Color("#ffc87e"))
	lamp(site,Vector3(-4.688,2.632,2.148),1.48,4.66,Color("#ff7f44"))
	lamp(site,Vector3(4.719,2.733,-.09),.96,4.837,Color("#8cb8c7"))
	lamp(site,Vector3(-.069,4.381,-.96),1.02,4.523,Color("#ffb370"))

func desk()->void:
	var at:=Vector3(.0,.0,4.121)
	block(site,at+Vector3.UP*.442,Vector3(2.049,.884,.673),LACQUER,.76)
	panel(site,at+Vector3.UP*.871,Vector3(2.138,.104,.741),BRASS,.518)
	panel(site,at+Vector3.UP*.924,Vector3(2.051,.038,.697),TEAL,.756)
	for y in [.068,.791]:
		panel(site,at+Vector3(.0,y,.345),Vector3(1.982,.046,.031),BRASS,.543)
	for s in [-1.,1.]:
		for edge in [-.923,.923]:
			pipe(site,at+Vector3(edge,.435+s*.313,.367),.028,.034,METAL,FX)
		for i in 4:
			panel(site,at+Vector3(s*.846,.267+.074*i,.352),Vector3(.264,.022,.035),INK)
		panel(site,at+Vector3(s*.802,.946,.0),Vector3(.294,.034,.61),STEEL,.543)
	label3(site,at+Vector3(.0,.578,.351),"先照亮两道脚标","LIGHT BOTH FOOT MARKS",.00357,.0,EDGE)
	label3(site,at+Vector3(.0,.304,.351),"E / X　握柄","E / X  GRIP",.00343,.0,TYPE)
	for n in 5:
		var peg:=at+Vector3(-.773+n*.168,.971,.0)
		panel(site,peg,Vector3(.023,.028,.178),EDGE,.687)
		for z in [-.083,.082]:pipe(site,peg+Vector3.BACK*z,.025,.044,BRASS)
	panel(site,at+Vector3(-.437,.954,.0),Vector3(.824,.031,.054),DARK)
	panel(site,at+Vector3(.367,.956,.0),Vector3(.054,.036,.606),DARK)
	for n in 3:
		panel(site,at+Vector3(.367,.963,(n-1)*.204),Vector3(.225,.043,.031),EDGE,.688)
	var xa:=label3(site,at+Vector3(-.437,.973,.258),"A　移灯　D","A  LAMP  D",.00257,.0,TYPE)
	xa.rotation.x=-1.322
	panel(site,at+Vector3(.65,.983,.0),Vector3(.332,.026,.535),DARK,.785,Vector3(.109,.0,.0))
	var za:=label3(site,at+Vector3(.65,1.003,.0),"W\n推景\nS","W\nFLAT\nS",.00231,.0,TYPE)
	za.rotation.x=-PI*.5+.109
	for x in [-.758,.758]:
		for s in [-1.,1.]:
			var p:=Vector3(x,.011,5.215+.426*s)
			panel(site,p,Vector3(.067,.012,.255),GOLD,.683)
			panel(site,p+Vector3(-signf(x)*.091,.0,s*.089),Vector3(.237,.011,.077),GOLD,.687)
	# One stripe and two not dots: duplicate foot signals at hand level.
	for side in 2:
		var x:float=-.908+1.816*side
		panel(site,Vector3(x,1.038,3.934),Vector3(.266,.276,.089),DARK,.794)
		for i in side+1:
			panel(site,Vector3(x+(i-.5*side)*.082,1.048,3.988),Vector3(.049,.164,.019),OLD,.927)
		pipe(site,Vector3(x,1.166,3.94),.044,.281,BRASS,FZ)
	# Two old desk lamps and separate brass operation plates flank the empty stool.
	for s in [-1.,1.]:
		var p:=Vector3(s*1.441,.0,3.708)
		pipe(site,p+Vector3.UP*.794,.059,1.589,STEEL)
		rod(site,p+Vector3(.0,1.59,.0),p+Vector3(-.127*s,1.606,.214),.054,BRASS)
		pipe(site,p+Vector3(-.127*s,1.56,.214),.271,.112,LACQUER)
		pipe(site,p+Vector3(-.127*s,1.485,.214),.184,.037,CREAM,Vector3.ZERO,.985)
		var nameplate:="移灯" if s<.0 else "推景"
		var caption:="LAMP" if s<.0 else "FLAT"
		plaque(site,p+Vector3(.0,1.175,.098),Vector2(.633,.35),nameplate,caption,.004057)
		label3(site,p+Vector3(.0,.796,.119),"←  →" if s<.0 else "↑  ↓","",.0049,.0,EDGE)

func stack(at:Vector3,n:int)->void:
	solid(site,at+Vector3.UP*n*.323,Vector3(1.409,n*.646,.778))
	for j in n:
		var p:=at+Vector3.UP*(j*.646+.323)
		panel(site,p,Vector3(1.402,.624,.762),SEAM if j==1 else LACQUER,.292)
		panel(site,p+Vector3.UP*.133,Vector3(1.41,.044,.782),INK)
		for h in [-.294,.285]:
			panel(site,p+Vector3.UP*h,Vector3(1.416,.042,.786),STEEL,.544)
		for x in [-.646,.646]:
			for s in [-1.,1.]:
				panel(site,p+Vector3(x,.0,.374*s),Vector3(.091,.61,.037),METAL,.543)
				for h in [-.22,-.119,.116,.215]:
					pipe(site,p+Vector3(x,h,s*.397),.023,.022,BRASS,FX)
		for x in [-.479,.479]:
			panel(site,p+Vector3(x,.109,.394),Vector3(.094,.168,.025),METAL,.542)
			panel(site,p+Vector3(x,.089,.413),Vector3(.041,.131,.026),BRASS,.533)
		for s in [-1.,1.]:
			panel(site,p+Vector3(.0,-.048,.39*s),Vector3(.341,.184,.015),STEEL,.529)
			pipe(site,p+Vector3(.0,-.046,.433*s),.028,.251,BRASS,FZ)
			for x in [-.128,.128]:
				pipe(site,p+Vector3(x,-.042,.409*s),.031,.073,BRASS,FX)
	label3(site,at+Vector3(.0,n*.646-.116,.41),"岭 川　剧 务","STAGE DEPT.",.00223,.0,TYPE)

func backstage()->void:
	# A single seat stands before the inside of a linen drop. No occupied body.
	var slabs:=StaticBody3D.new()
	site.add_child(slabs)
	slabs.collision_layer=8
	slabs.collision_mask=0
	slabs.name="RealChair"
	slabs.position=Focus.SEAT
	for b in Chair.pieces():
		panel(slabs,b[0],b[1],b[2],b[3],b[4])
		solid(slabs,b[0],b[1])
		slabs.get_child(-1).rotation=b[4]
	solid(site,Focus.SEAT+Vector3.UP*.543,Vector3(.563,1.086,.521))
	# Freestanding fitted linen, with dark wings and copper eyelets, in a half-bay.
	solid(site,Vector3(4.403,2.629,Focus.SHEET-.088),Vector3(5.93,5.25,.176))
	for y in [.0,5.28]:
		pipe(site,Vector3(4.406,y,Focus.SHEET+.021),.112,5.971,STEEL,FZ)
	for x in [1.456,7.307]:
		pipe(site,Vector3(x,2.641,Focus.SHEET+.034),.073,5.31,BRASS)
		for i in 16:pipe(site,Vector3(x,.249+.31*i,Focus.SHEET+.064),.053,.087,GOLD,FX)
	curtain(site,Vector3(.941,.0,Focus.SHEET+.114),1.574,5.496,.0,PLUM)
	curtain(site,Vector3(7.097,.0,Focus.SHEET+.124),.579,5.583,.0,PLUM)
	curtain(site,Vector3(4.398,4.575,Focus.SHEET+.172),5.931,1.214,.0,PLUM)
	# Conduit reaches from stage bridge to practical. A shoe mark for one person.
	var foot:=Vector3(4.845,.009,-5.798)
	for x in [-.126,.126]:
		var a:Vector3=foot+Vector3.RIGHT*x
		for d in [[-.052,.182,.108],[.101,.078,.086]]:
			panel(site,a+Vector3.BACK*d[0],Vector3(d[2],.011,d[1]),SEAM,.676,Vector3(.0,-x*.71,.0))
		for zz in [-.064,.044]:
			panel(site,a+Vector3(.0,.006,zz),Vector3(.122,.003,.021),FLAT,.498,Vector3(.0,-x*.71,.0))
	for s in [-1.,1.]:
		var p:=Vector3(4.843+s*.458,.013,-5.018)
		panel(site,p,Vector3(.284,.009,.055),SEAM,.696)
		panel(site,p+Vector3(.128*s,.0,-.122),Vector3(.051,.009,.278),SEAM,.697)
	var L:=Focus.HOUSE
	solid(site,Vector3(L.x,.357,L.z),Vector3(.519,.713,.592))
	panel(site,L-Vector3.UP*.356,Vector3(.519,.093,.556),STEEL,.526)
	pipe(site,L-Vector3.UP*.277,.281,.176,LACQUER)
	for s in [-1.,1.]:
		panel(site,L+Vector3(s*.229,-.084,.0),Vector3(.041,.431,.106),GOLD,.534)
		pipe(site,L+Vector3(s*.24,.0,.0),.097,.083,METAL,FZ)
	pipe(site,L,.42,.339,TEAL,FX)
	for i in 3:pipe(site,L+Vector3.BACK*(.16-.138*i),.438,.026,BRASS,FX)
	pipe(site,L+Vector3.BACK*.175,.295,.048,RUBBER,FX)
	for j in 4:panel(site,L+Vector3(.0,-.095+j*.061,.204),Vector3(.192,.016,.019),GOLD,.954)
	pipe(site,L-Vector3.BACK*.185,.343,.052,CREAM,FX,.96)
	for side in [-1.,1.]:
		pipe(site,L+Vector3(side*.168,.258,.0),.042,.117,STEEL)
		pipe(site,L+Vector3(side*.165,.323,.0),.047,.109,BRASS,FZ)
	pipe(site,L+Vector3(.0,.323,.0),.055,.263,INK,FZ)
	for k in 12:
		rod(site,Vector3(L.x-k*.258,.022,L.z+.13*sin(k*.652)),Vector3(L.x-(k+1)*.258,.022,L.z+.13*sin((k+1)*.652)),.033,DARK,.589)
	plaque(site,Vector3(2.897,1.54,-6.158),Vector2(1.062,.421),"空　场","HOUSE EMPTY",.0051,.0,EDGE)
	pipe(site,Vector3(2.897,.694,-6.147),.052,1.46,BRASS)
	pipe(site,Vector3(2.897,.034,-6.147),.367,.061,STEEL)
	solid(site,Vector3(2.897,.849,-6.147),Vector3(.278,1.699,.19))
	# Empty cloak rack, old quick-change trunk, wet umbrellas.
	stack(Vector3(1.176,.0,-5.192),2)
	stack(Vector3(1.018,.0,-11.927),1)
	stack(Vector3(-2.918,.0,-12.811),2)
	stack(Vector3(-6.053,.0,-5.197),1)
	pipe(site,Vector3(-2.714,1.909,-5.067),.064,4.537,METAL,FZ)
	solid(site,Vector3(-2.714,.963,-5.067),Vector3(4.61,1.944,.468))
	for x in [-4.876,-.546]:
		pipe(site,Vector3(x,.959,-5.067),.047,1.927,STEEL)
		pipe(site,Vector3(x,.072,-5.067),.065,.633,BRASS,FX)
	for i in 6:
		var p:=Vector3(-4.358+.57*i,1.696,-5.068)
		pipe(site,p+Vector3.UP*.13,.019,.211,BRASS)
		for s in [-1.,1.]:rod(site,p,p+Vector3(.237*s,-.116,.0),.024,BOARD,.284)
		pipe(site,p-Vector3.UP*.116,.019,.463,BOARD,FZ,.283)
		if i!=3:
			var textile:=TEAL if i%2==0 else LACQUER
			panel(site,p+Vector3(.0,-.423,.0),Vector3(.331,.759,.168),textile,.627)
			for s in [-1.,1.]:
				rod(site,p+Vector3(.149*s,-.113,.0),p+Vector3(.237*s,-.658,.0),.121,textile,.634)
	# Far wing is a real dogleg behind the screen, not a use trigger.
	block(site,Vector3(1.602,2.788,-13.405),Vector3(11.497,5.576,.194),FLAT,.196)
	block(site,Vector3(-6.827,2.788,-13.405),Vector3(1.038,5.576,.194),FLAT,.196)
	slab(-5.218,-15.174,2.257,3.734,BOARD)
	for x in [-6.447,-4.02]:block(site,Vector3(x,1.623,-15.211),Vector3(.246,3.246,3.667),LACQUER,.17)
	block(site,Vector3(-5.221,1.665,-16.992),Vector3(2.526,3.33,.204),TEAL,.187)
	block(site,Vector3(-5.219,4.047,-13.405),Vector3(2.194,3.07,.194),FLAT,.196)
	panel(site,Vector3(-5.222,3.164,-15.179),Vector3(2.281,.183,3.631),LACQUER,.747)
	panel(site,Vector3(-5.219,2.725,-13.416),Vector3(2.493,.509,.346),TEAL,.776)
	plaque(site,Vector3(-5.219,2.726,-13.231),Vector2(1.938,.384),"交 班 口","SHIFT EXIT",.00524,.0,TYPE)
	for s in [-1.,1.]:
		panel(site,Vector3(-5.219+.948*s,1.207,-13.249),Vector3(.088,2.429,.074),GOLD,.687)
		panel(site,Vector3(-5.219+.936*s,1.719,-13.193),Vector3(.039,.691,.031),Color("#a8d2c8"),2.)
		panel(site,Vector3(-5.214,.018,-14.92+.123*s),Vector3(2.106,.022,.056),GOLD,.691)
	for n in 5:
		panel(site,Vector3(-5.211,1.976+n*.068,-16.813),Vector3(1.702,.033,.056),BLUE,2.)
	lamp(site,Vector3(-5.238,2.156,-13.564),2.328,6.64,Color("#7fc0c1"))
	lamp(site,Vector3(-.321,2.761,-6.757),1.219,5.47,Color("#e4aa68"))
	lamp(site,Vector3(5.098,3.512,-6.267),.696,5.671,Color("#988178"))

func venue()->void:
	roof()
	stage()
	balcony()
	desk()
	backstage()
