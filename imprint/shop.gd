extends "res://imprint/workshop.gd"
## Closed public counter, two indexed interiors, wet bench, sitting room and service exit.
const ADORN=preload("res://imprint/props.gd")
var scenery:=ADORN.new()
var next_mark:Array[Node3D]=[]
var path_index:=-1
var last_soak:=-1.0
var last_reg:=-1.
var last_progress:=-1.0
var last_rail:=-1.0
var last_door:=-1.0
var last_elapsed:=-1.0
var last_receipt:=-1.0
var duplicate_print:Node3D

func build(parent:Node3D,source:ImageTexture,proof:Texture2D)->void:
	start(parent,source,proof)
	envelope()
	counter()
	for i in 2:form_image(parent,i)
	lightbox(parent)
	wash(parent)
	stage(parent)
	egress(parent)
	scenery.dress(self)
	flush()

func envelope()->void:
	# Continuous flush bays. Wall development never replaces a floor.
	for piece in [[6.825,13.65,Color("#786c56")],[-3.75,7.5,Color("#667369")],[-12.05,9.1,Color("#5a5149")],[-19.65,6.1,Color("#747769")],[-26.95,8.5,Color("#576763")]]:
		var z:float=piece[0]
		var depth:float=piece[1]
		block(site,Vector3(0,-.147,z),Vector3(12.1,.294,depth),piece[2],.091)
		block(site,Vector3(0,3.69,z),Vector3(12.1,.18,depth),Color("#6a6f60"),.42)
		for i in ceili(depth/1.35):
			panel(site,Vector3(0,3.579,z+depth*.5-.6-i*1.35),Vector3(12,.043,.038),DUST)
	for side in [-1,1]:
		if side==-1:wall(site,-6.1,-6.86,.20,41.02)
		else:wall(site,6.1,-8.775,.20,44.85)
		panel(site,Vector3(5.86*side,3.34,-8.775),Vector3(.075,.075,44.85),BLACK)
		for j in 19:
			panel(site,Vector3(5.91*side,3.335,13.2-j*2.32),Vector3(.205,.144,.031),BRONZE)
	wall(site,0,13.75,12.12,.20)
	wall(site,0,-31.30,12.12,.20)
	for i in 28:
		panel(site,Vector3(0,.077+float(i)*.107,13.58),Vector3(8,.104,.064),STEEL if i%2 else DADO)
	profile(Vector3(0,0,13.50),9.15)
	plaque(site,Vector3(0,1.58,13.38),Vector2(1.67,.44),"暂停营业","CLOSED",.0064,PI)
	panel(site,Vector3(-2.15,.012,12.14),Vector3(3.97,.024,1.4),FABRIC,.732)
	panel(site,Vector3(-3.75,.04,13.43),Vector3(.76,.078,.19),FLASH,2.)
	ambient(Vector3(-3.72,.68,12.9),.7,4.0,Color("#89b2bc"))

func profile(p:Vector3,width:float)->void:
	for side in [-1,1]:
		panel(site,p+Vector3(width*.5*side,1.675,0),Vector3(.186,3.35,.12),WOOD,.63)
		panel(site,p+Vector3(width*.5*side,.81,-.043),Vector3(.221,.064,.16),BRONZE)

func counter()->void:
	ledge(Vector3(-4.96,.523,6.37),Vector3(1.83,1.046,5.66),WOOD)
	for i in 11:
		panel(site,Vector3(-4.086,.58,3.92+.479*i),Vector3(.12,.064,.18),BRONZE)
	for h in [1.35,1.83,2.31]:
		panel(site,Vector3(-5.73,h,6.32),Vector3(.51,.047,5.59),WOOD,.63)
		for k in 14:
			var z:=3.90+k*.379
			var tint:Color=[IVORY,INKBLUE,DUST,BRONZE,WOOD,DADO][(k+roundi(h*5))%6]
			panel(site,Vector3(-5.704,h+.21,z),Vector3(.41,.369,.335),tint)
			panel(site,Vector3(-5.495,h+.18,z),Vector3(.019,.085,.215),IVORY)
	plaque(site,Vector3(-5.36,2.905,6.34),Vector2(3.24,.48),"证照存根  ·  只存底，不补拍","FILE COPIES   /   NO RETAKES",.00452,YAW)
	for i in 4:
		var z:=3.28+i*1.42
		portrait(Vector3(5.862,1.99,z),.77,-YAW)
		panel(site,Vector3(5.93,1.98,z),Vector3(.095,1.18,.91),WOOD,.63)
		panel(site,Vector3(5.826,1.318,z),Vector3(.026,.063,.29),BRONZE)
	ledge(Vector3(5.32,.214,5.35),Vector3(1.16,.428,5.42),INKBLUE)
	panel(site,Vector3(5.65,.81,5.35),Vector3(.145,.76,5.42),FABRIC,.74,Vector3(0,0,-.144))
	for i in 6:
		panel(site,Vector3(5.214,.47,3.125+.89*i),Vector3(.85,.105,.844),FABRIC,.74)
		tube(site,Vector3(5.55,.83,3.125+.89*i),.058,.07,BRONZE,Vector3(0,0,YAW))
	# Frame of a stained glass transom catches the last street light.
	ledge(Vector3(5.45,.516,10.77),Vector3(1,.98,3.40),WOOD)
	for i in 6:
		var z:=9.38+i*.566
		panel(site,Vector3(5.916,2.106,z),Vector3(.059,2.155,.53),Color("#626f69") if i%2 else Color("#7f8e81"),2.)
		for k in 11:
			panel(site,Vector3(5.815,1.42+.163*k,z),Vector3(.165,.077,.54),BLACK,.62,Vector3(0,0,.43))
		panel(site,Vector3(5.86,2.08,z+.28),Vector3(.169,2.22,.044),WOOD)
	ambient(Vector3(4.54,2.25,10.98),1.66,5.66,Color("#8ebdc8"))
	shade(Vector3(0,3.00,8.41),2.03,Color("#e5bd83"),1.84,6.55)
	shade(Vector3(-4.4,2.98,5.19),1.2,Color("#a0c0bb"),1.16,5.5)
	shade(Vector3(4.85,3.114,1.08),.85,Color("#efcd9b"),1.22,5.3)
	for x in [-3.,3.]:
		trim(site,x,.13,3.,WOOD,2.73)
		block(site,Vector3(x,3.19,.075),Vector3(3.08,.82,.161),DADO)
		var a:bool=x<0
		plaque(site,Vector3(x,3.023,.196),Vector2(2.44,.438),"●  取片  A" if a else "●●  暗房  B","●  PICKUP  A" if a else "●●  DARKROOM  B",.0056)
	plaque(site,Vector3(0,2.91,.15),Vector2(2.88,.545),"岭川　　　　证照","CITY           PHOTO",.0061)

func form_image(parent:Node3D,idx:int)->void:
	var group:=StaticBody3D.new()
	group.name="PickupNegative" if idx==0 else "DarkroomNegative"
	parent.add_child(group)
	masks.append(group)
	# Coalesce adjacent opaque pixels. A wall cannot disagree with its projected plan.
	for y in 5:
		var row:String=Rule.NEGATIVES[idx][y]
		var x:=0
		while x<8:
			if row[x]!="#":
				x+=1
				continue
			var end:=x+1
			while end<8 and row[end]=="#":end+=1
			var w:float=(end-x)*Rule.TILE
			wall(group,-6.0+x*Rule.TILE+w*.5,-(y+.5)*Rule.TILE,w,Rule.TILE,
				Color("#acada0") if idx==1 else Color("#bac1a7"),DADO)
			x=end
	var lx:=3. if not idx else -3.
	# A glazed wall and fixtures get developed together, not an opening door.
	for k in 3:
		var cx:float=lx+(k-1)*.69
		panel(group,Vector3(cx,1.97,.025),Vector3(.572,.761,.047),WOOD,.64)
		panel(group,Vector3(cx,1.97,.056),Vector3(.495,.685,.018),IVORY,.39)
		panel(group,Vector3(cx,1.97,.079),Vector3(.426,.606,.016),FABRIC if k==1 else INKBLUE,.7)
		panel(group,Vector3(cx,2.032,.101),Vector3(.163,.231,.017),INK,.7)
		panel(group,Vector3(cx,1.8,.106),Vector3(.362,.187,.015),INK,.7)
		panel(group,Vector3(cx,1.50,.051),Vector3(.21,.049,.046),BRONZE)
	if idx==0:
		block(group,Vector3(-3,.56,-4.02),Vector3(2.895,1.12,.82),WOOD,.61)
		panel(group,Vector3(-3,1.14,-4.02),Vector3(2.9,.086,.87),IVORY,.21)
		for i in 14:
			panel(group,Vector3(-4.26+.19*i,1.965,-4.21),Vector3(.024,1.59,.057),STEEL)
		plaque(group,Vector3(-3,1.9,-4.02),Vector2(2.49,.65),"已打烊\n请换 B 片，走暗房","CLOSED\nUse slide B for the darkroom",.0054)
		for i in 3:
			panel(group,Vector3(-3.70+i*.58,1.193,-3.95),Vector3(.34,.013,.218),IVORY,.321,Vector3(0,.24*i-.31,0))
		lamp(group,Vector3(-3.1,2.49,-2.04),1.86,5.78,Color("#edbe78"))
		panel(group,Vector3(-3,2.77,-3.97),Vector3(2.15,.08,.28),FLASH,2.)
	else:
		plaque(group,Vector3(2.78,1.93,-5.867),Vector2(2.21,.45),"红灯区  ·  暗房","SAFE LIGHT   /   DARKROOM",.0051)
		for x in [-3.13,.0,3.13]:
			panel(group,Vector3(x,3.061,-4.55),Vector3(.82,.17,.368),BLACK)
			panel(group,Vector3(x,2.968,-4.55),Vector3(.67,.046,.28),POPPY if x!=3.13 else FLASH,2.)
			lamp(group,Vector3(x,2.59,-4.52),1.74,5.15,Color("#ff7044") if x!=3.13 else Color("#d5c18e"))
		for side in [-1,1]:
			for y in [.42,.52]:
				panel(group,Vector3(0,y,-4.5+side*1.453),Vector3(2.985,.048,.045),BRONZE)
		for k in 8:
			var dx:=float(k)*.361-1.224
			panel(group,Vector3(dx,1.85,-5.89),Vector3(.281,.388,.019),IVORY,.38,Vector3(0,0,.08*sin(k*3.7)))
			panel(group,Vector3(dx,1.86,-5.865),Vector3(.232,.301,.019),BLACK)
		trim(group,-3.,-7.43,3.)
		plaque(group,Vector3(-3.,2.998,-7.35),Vector2(2.16,.36),"请勿开白灯","NO WHITE LIGHT",.0054)
		block(group,Vector3(-3.,3.187,-7.43),Vector3(3.06,.84,.155),DADO)

func lightbox(parent:Node3D)->void:
	# One fixed aperture. The two prints share both map texels and film transport.
	ledge(Vector3(0,.465,3.8),Vector3(2.86,.93,1.10),DADO)
	panel(site,Vector3(0,1.62,.123),Vector3(2.788,1.83,.206),WOOD,.62)
	outline(site,Vector3(0,1.62,.247),2.68,1.696,.045,BRONZE)
	paper(site,Vector3(0,1.62,.263),2.587,1.61,emulsion)
	light=ambient(Vector3(0,1.66,1.07),1.05,4.65,Color("#f7d695"))
	solid(site,Vector3(0,1.65,.136),Vector3(2.859,1.925,.27))
	panel(site,Vector3(0,1.3,3.93),Vector3(1.274,.749,.362),BLACK)
	outline(site,Vector3(0,1.305,4.126),1.161,.688,.026,BRONZE)
	paper(site,Vector3(0,1.305,4.152),1.092,.651,emulsion)
	solid(site,Vector3(0,1.33,3.94),Vector3(1.324,.787,.368))
	carrier=part(parent,Vector3(0,1.732,4.02))
	panel(carrier,Vector3(.552,0,0),Vector3(1.45,.069,.155),BRONZE,.512)
	for k in 2:
		var x:=float(k)*1.10
		panel(carrier,Vector3(x,.051,.04),Vector3(.083,.087,.074),IVORY,2.)
		for i in 2:
			panel(carrier,Vector3(x-.125+i*.243,.035,0),Vector3(.018,.057,.063),BLACK)
		for side in [-1,1]:
			panel(site,Vector3(side*.115,1.792,4.169),Vector3(.031,.105,.11),RUBY)
	panel(site,Vector3(0,1.693,4.14),Vector3(2.24,.015,.023),DUST,.512)
	for side in [-1,1]:
		tube(site,Vector3(side*.889,1.286,4.042),.373,.17,SMOKE,Vector3(PI*.5,0,0))
		tube(site,Vector3(side*.889,1.286,4.14),.265,.057,BRONZE,Vector3(PI*.5,0,0))
		tube(site,Vector3(side*.889,1.286,4.192),.164,.057,BLACK,Vector3(PI*.5,0,0))
		for i in 9:
			var a:=i*TAU/9
			tube(site,Vector3(side*.889+.103*sin(a),1.286+.103*cos(a),4.172),.028,.021,SMOKE,Vector3(YAW,0,0))
		plaque(site,Vector3(side*.884,1.566,4.082),Vector2(.448,.16),"A ●" if side<0 else "B ●●","",.00273)
	tube(site,Vector3(.098,1.72,3.459),.129,1.50,BLACK)
	panel(site,Vector3(.056,2.293,3.718),Vector3(.395,.12,.821),STEEL)
	panel(site,Vector3(0,2.263,3.971),Vector3(.472,.315,.422),INKBLUE)
	for i in 5:
		panel(site,Vector3(0,2.086-i*.04,3.972),Vector3(.31-i*.013,.032,.311-i*.012),BLACK if i%2 else WOOD)
	tube(site,Vector3(0,1.87,3.963),.192,.057,BRONZE)
	panel(site,Vector3(.0,1.838,3.963),Vector3(.102,.021,.10),FLASH,2.)
	ambient(Vector3(.34,2.106,4.513),.96,3.47,Color("#ffcd84"))
	panel(site,Vector3(0,.706,4.376),Vector3(2.58,.211,.052),SMOKE)
	for side in [-1.,1.]:
		panel(site,Vector3(.914*side,.706,4.409),Vector3(.42,.035,.066),BRONZE)
		for t in 2:
			tube(site,Vector3(side*(.735+t*.347),.706,4.45),.041,.021,BLACK,Vector3(YAW,0,0))
	stripe(site,Vector3(0,.007,5.469),2.31,1.426,.045,FLASH)
	for side in [-1.,1.]:
		stripe(site,Vector3(.192*side,.008,5.531),.187,.37,.039,Color("#dcc19b"))
	for k in 2:
		var active:=part(parent,Vector3(-3.+6.*k,2.707,.275))
		panel(active,Vector3.ZERO,Vector3(1.611,.046,.061),FLASH,2.)
		next_mark.append(active)

func wash(parent:Node3D)->void:
	# Bench and drying line, right hand exposure bay remains visible through safety rails.
	wall(site,-2.67,-16.70,6.66,.2,DUST,Color("#515c54"))
	wall(site,5.695,-16.7,.61,.2,DUST,Color("#515c54"))
	trim(site,3.025,-16.606,4.704,BLACK,2.704)
	block(site,Vector3(3.025,3.141,-16.635),Vector3(4.771,.916,.215),SMOKE)
	plaque(site,Vector3(3.025,2.995,-16.485),Vector2(2.62,.432),"照相间　·　请站白线","STUDIO  /  STAND ON THE STRIPE",.00572)
	for side in [-1,1]:
		var leaf:=motor(parent,Vector3(3.025+1.208*side,0,-16.56))
		input_barrier.append(leaf)
		for h in [.148,.993,1.143]:
			panel(leaf,Vector3(0,h,0),Vector3(2.412,.077,.072),BLACK)
			panel(leaf,Vector3(0,h+.036,.033),Vector3(2.412,.028,.044),BRONZE)
		for i in 8:
			panel(leaf,Vector3(-1.063+i*.303,.61,0),Vector3(.031,1.115,.031),BLACK)
		panel(leaf,Vector3(-side*1.182,.592,0),Vector3(.051,1.185,.103),BRONZE)
		# Continuous higher collision includes the visible darkroom baffle mesh above.
		for i in 4:
			panel(leaf,Vector3(-1.022+i*.69,1.85,0),Vector3(.02,1.414,.023),STEEL)
		panel(leaf,Vector3(0,2.561,0),Vector3(2.399,.129,.062),BLACK)
		solid(leaf,Vector3(0,1.34,0),Vector3(2.412,2.68,.122))
	ledge(Vector3(-5.162,.465,-12.512),Vector3(1.407,.93,6.947),SMOKE)
	ledge(Vector3(-1.134,.461,-15.723),Vector3(4.109,.922,1.388),WOOD)
	ledge(Vector3(5.234,.496,-10.127),Vector3(1.39,.992,4.871),DADO)
	for x in [-5.264,5.246]:
		shade(Vector3(x,2.641,-10.924),1.15,Color("#ff3418"),3.09,5.22,true)
	# Distinct vertical racks fitted with real trays. Photo rises while emulsion develops.
	for side in [-1.,1.]:
		panel(site,Vector3(-.88+1.152*side,1.858,-16.125),Vector3(.078,1.775,.095),STEEL)
		tube(site,Vector3(-.88+1.152*side,2.62,-16.126),.136,.109,BRONZE,Vector3(YAW,0,0))
	panel(site,Vector3(-.88,2.609,-16.123),Vector3(2.44,.054,.066),STEEL)
	panel(site,Vector3(-.88,1.791,-16.22),Vector3(2.181,1.39,.099),BLACK)
	# The sheet rises in its frame. The wet front travels up the whole print.
	holder=part(parent,Vector3(-.88,1.594,-16.042))
	panel(holder,Vector3(0,0,0),Vector3(1.99,1.234,.055),IVORY,.36)
	outline(holder,Vector3(0,0,.054),1.951,1.188,.024,DUST)
	witness=paper(holder,Vector3(0,.0,.061),1.86,1.04625,copy)
	for side in [-1.,1.]:
		panel(holder,Vector3(side*.74,.598,.055),Vector3(.074,.126,.066),BRONZE)
		panel(holder,Vector3(side*.74,.614,.083),Vector3(.044,.035,.039),BLACK)
	# Framed form highlights the contradiction after the player enters, never before.
	plaque(site,Vector3(-.88,2.959,-16.41),Vector2(2.751,.308),"背面留样　·　先站线，后显影","BACK VIEW  /  POSE BEFORE PRINTING",.00414)
	plaque(site,Vector3(-.883,.712,-14.964),Vector2(2.16,.29),"显影盘   /   13 × 18","DEVELOPER   /   13 × 18",.00524)
	stripe(site,Vector3(-.88,.012,-13.936),2.719,1.62,.055,BRONZE)
	scenery.tray(self,Vector3(-.88,.963,-15.49),.946,.607,0.)
	shade(Vector3(-1.392,3.01,-14.96),1.22,Color("#ff381d"),2.46,5.75,true)
	shade(Vector3(2.433,3.04,-9.015),.66,Color("#fe3520"),1.76,5.44,true)
	line_lamp=part(parent,Vector3(3.026,2.73,-16.436))
	panel(line_lamp,Vector3.ZERO,Vector3(.19,.092,.061),GREEN,2.)

func stage(parent:Node3D)->void:
	wall(site,-.103,-19.676,.211,6.147,Color("#8e9185"),STEEL)
	wall(site,-3.06,-22.807,6.158,.22,Color("#8c9388"),STEEL)
	wall(site,4.544,-24.196,3.033,.21,Color("#8c9388"),STEEL)
	wall(site,3.108,-25.689,.213,3.005,Color("#8c9388"),STEEL)
	# A paper backdrop on a roller. One aperture looks into the shallow booth,
	# the same frame after the sitting leads around the corner into service.
	backdrop=motor(parent,Vector3(1.5,0,-22.746))
	block(backdrop,Vector3(0,1.735,0),Vector3(3.015,3.47,.196),INKBLUE,.74)
	tube(backdrop,Vector3(0,2.96,.11),.166,3.02,STEEL,Vector3(0,0,YAW))
	panel(backdrop,Vector3(0,1.661,.183),Vector3(2.722,2.59,.055),Color("#67948c"),.73)
	outline(backdrop,Vector3(0,1.634,.233),2.272,2.049,.035,IVORY)
	panel(backdrop,Vector3(0,.288,.215),Vector3(2.728,.106,.095),WOOD,.64)
	for side in [-1,1]:
		panel(backdrop,Vector3(side*1.344,1.62,.207),Vector3(.064,2.622,.059),BRONZE)
		tube(backdrop,Vector3(side*1.344,2.873,.24),.083,.052,BLACK,Vector3(YAW,0,0))
	panel(site,Vector3(3,3.357,-22.691),Vector3(6.,.338,.524),BLACK)
	panel(site,Vector3(3,3.143,-22.523),Vector3(6.,.062,.052),BRONZE)
	for x in [1.5,4.5]:
		trim(site,x,-22.524,2.929,BLACK,3.10)
		stripe(site,Vector3(x,.008,-21.336),1.74,1.391,.044,Color("#d5c497"))
	# Empty red chair and its worn track. A deep physical seat, not a decal.
	chair=motor(parent,Vector3(1.47,0,-21.366))
	scenery.seat(self,chair)
	solid(chair,Vector3(0,.615,0),Vector3(.94,1.23,.88))
	for dz in [-.27,.27]:
		panel(site,Vector3(3,.008,-21.366+dz),Vector3(3.91,.008,.026),Color("#413024"))
	for x in [.27,5.72]:
		panel(site,Vector3(x,1.47,-20.19),Vector3(.103,2.94,1.749),SMOKE)
		panel(site,Vector3(x,1.59,-20.19),Vector3(.283,1.838,.971),Color("#ab9e7f"),2.)
		for j in 7:
			panel(site,Vector3(x,1.093+j*.177,-20.19),Vector3(.291,.034,.979),BLACK)
		solid(site,Vector3(x,1.46,-20.19),Vector3(.29,2.92,1.74))
		ambient(Vector3(lerpf(x,3.,.177),1.91,-20.19),1.53,3.62,Color("#e9b07c"))
	shade(Vector3(1.56,3.032,-21.35),1.055,Color("#cbe5da"),1.69,5.44)
	shade(Vector3(4.36,3.032,-21.35),1.055,Color("#ffd7a4"),1.69,5.44)
	final_cold=ambient(Vector3(1.418,2.71,-23.774),1.933,5.051,Color("#91cfc4"))
	# A plausible camera centre for the offline proof. The player can look up at it.
	tube(site,Vector3(3.053,2.55,-16.756),.182,.176,BLACK,Vector3(YAW,0,0))
	panel(site,Vector3(3.046,2.607,-16.788),Vector3(.325,.266,.208),INK)
	tube(site,Vector3(3.046,2.55,-16.925),.136,.154,BRONZE,Vector3(YAW,0,0))
	tube(site,Vector3(3.046,2.55,-17.02),.103,.093,BLACK,Vector3(YAW,0,0))
	panel(site,Vector3(2.932,2.672,-16.91),Vector3(.029,.033,.046),POPPY,2.)
	# The tactile sole centres coincide with the stopping line.
	panel(site,Vector3(3,.008,Rule.MARK_Z),Vector3(1.066,.013,.858),SMOKE)
	for side in [-1,1]:
		var x:float=3.+.203*side
		panel(site,Vector3(3.+side*1.673,.008,Rule.MARK_Z),Vector3(2.48,.013,.093),IVORY,2.)
		panel(site,Vector3(x,.022,Rule.MARK_Z-.101),Vector3(.234,.022,.304),FLASH,2.,Vector3(0,-.067*side,0))
		panel(site,Vector3(x,.022,Rule.MARK_Z+.193),Vector3(.202,.022,.167),FLASH,2.)
		panel(site,Vector3(x,.022,Rule.MARK_Z-.269),Vector3(.173,.021,.045),FLASH,2.)
		panel(site,Vector3(x,.036,Rule.MARK_Z-.074),Vector3(.159,.009,.029),WOOD)
	for i in 5:
		panel(site,Vector3(.721+i*1.148,.014,-16.705),Vector3(.544,.015,.037),BRONZE)
	plaque(site,Vector3(1.508,2.491,-24.95),Vector2(1.774,.455),"交接通道","SERVICE",.00632,0,JADE)
	panel(site,Vector3(1.508,2.505,-25.078),Vector3(2.13,.115,.23),SMOKE)
	for side in [-1.,1.]:
		tube(site,Vector3(1.508+side*.731,3.051,-25.06),.025,1.102,BLACK)

func egress(parent:Node3D)->void:
	wall(site,-5.569,-27.235,.91,.206)
	wall(site,-.66,-27.235,3.757,.206)
	wall(site,2.155,-27.235,1.91,.206)
	wall(site,-2.498,-29.238,.206,4.079,DUST,STEEL)
	wall(site,-5.169,-27.495,.206,.628,DUST,STEEL)
	# Short left return after the shutter. Its light can be seen before the corner.
	block(site,Vector3(-7.381,-.147,-29.206),Vector3(2.674,.294,4.013),Color("#576763"),.091)
	block(site,Vector3(-7.381,3.69,-29.206),Vector3(2.674,.18,4.013),Color("#6a6f60"),.42)
	wall(site,-8.69,-29.219,.19,4.122,DUST,STEEL)
	wall(site,-7.329,-31.30,2.55,.20,DUST,STEEL)
	wall(site,-7.329,-27.235,2.55,.206,DUST,STEEL)
	for z in [-30.931,-28.025]:
		panel(site,Vector3(-5.271,1.351,z),Vector3(.209,2.697,.136),WOOD,.632)
	panel(site,Vector3(-5.267,2.685,-29.46),Vector3(.24,.16,3.08),WOOD,.632)
	panel(site,Vector3(-7.434,.011,-29.48),Vector3(.152,.019,3.43),FLASH,2.)
	panel(site,Vector3(-8.547,1.35,-29.486),Vector3(.071,2.7,2.731),SMOKE)
	for i in 7:
		panel(site,Vector3(-8.485,1.35,-30.594+.37*i),Vector3(.056,2.55,.319),Color("#b1ccc1"),2.)
	ambient(Vector3(-6.018,1.584,-29.463),3.27,4.91,Color("#91d4c1"))
	for k in 3:
		panel(site,Vector3(-5.46+.33*k,.015,-29.457),Vector3(.178,.015,2.722),Color("#9eb4a4"),.491)
	trim(site,-3.83,-27.154,2.503,WOOD,2.703)
	block(site,Vector3(-3.835,3.145,-27.224),Vector3(2.55,.921,.201),DADO)
	plaque(site,Vector3(-3.835,2.933,-27.041),Vector2(2.018,.39),"检修出口","STAFF EXIT",.00586,0,JADE)
	exit_gate=motor(parent,Vector3(-3.835,0,-27.216))
	block(exit_gate,Vector3(0,1.313,0),Vector3(2.487,2.626,.125),SMOKE,.62)
	for i in 21:
		panel(exit_gate,Vector3(0,.066+i*.124,.079),Vector3(2.485,.105,.051),STEEL)
	panel(exit_gate,Vector3(0,.163,.13),Vector3(2.466,.175,.044),BRONZE)
	shade(Vector3(-3.901,2.787,-29.924),1.124,Color("#b2dace"),2.511,4.7)
	shade(Vector3(-2.314,2.992,-24.172),1.283,Color("#dfccab"),1.435,5.811)
	panel(site,Vector3(-3.75,.012,-29.632),Vector3(2.29,.016,.118),IVORY)
	# The rear desk has no attendant; only one print slot is occupied.
	ledge(Vector3(-.103,.531,-26.586),Vector3(3.92,1.062,.909),DADO)
	plaque(site,Vector3(-.485,2.061,-27.037),Vector2(2.69,.429),"交班室   ·   未领相片","UNCLAIMED PRINTS",.00527)
	for i in 7:
		var x:float=-1.706+.435*i
		panel(site,Vector3(x,1.443,-26.924),Vector3(.388,.541,.151),WOOD,.64)
		panel(site,Vector3(x,1.443,-26.838),Vector3(.318,.446,.035),BLACK)
		panel(site,Vector3(x,1.76,-26.846),Vector3(.20,.052,.056),BRONZE)
	# This same physical print comes up from behind the counter as the worker
	# enters the passage. A normal walk past the backdrop frames it at eye level.
	duplicate_print=part(parent,Vector3(.969,.581,-26.443))
	panel(duplicate_print,Vector3.ZERO,Vector3(1.486,.869,.051),IVORY,.34)
	outline(duplicate_print,Vector3(0,.0,.031),1.465,.832,.026,BRONZE)
	paper(duplicate_print,Vector3(0,.0,.053),1.382,.77738,copy)
	for side in [-1.,1.]:
		panel(duplicate_print,Vector3(.562*side,.404,.056),Vector3(.086,.078,.061),BLACK)
	for k in 6:
		portrait(Vector3(-5.91,1.954,-26.498+k*.557),.378,YAW,.033*sin(k))

func sync(r:Rule)->void:
	if path_index!=r.plate:
		path_index=r.plate
		for n in 2:
			var group:=masks[n] as StaticBody3D
			group.collision_layer=1 if n==path_index else 0
			group.collision_mask=0
			group.visible=n==path_index
			next_mark[n].visible=n==path_index
	if last_elapsed!=r.elapsed or last_reg!=r.slide:
		last_elapsed=r.elapsed
		var ratio:=r.elapsed/Rule.DURATION
		for n in 2:
			gloss[n].set_shader_parameter("rinse",ratio if n==path_index else 0.)
			gloss[n].set_shader_parameter("clearout",1.)
		emulsion.set_shader_parameter("exposure",ratio)
		light.light_energy=1.05+.45*sin(PI*ratio)
	if last_reg!=r.slide:
		last_reg=r.slide
		carrier.position.x=-r.slide*1.10
		emulsion.set_shader_parameter("registration",r.slide)
	if last_soak!=r.soak:
		last_soak=r.soak
		var f:=r.soak/Rule.WET
		copy.set_shader_parameter("bath",f)
		holder.position.y=1.594+.171*smoothstep(.22,.872,f)
		line_lamp.visible=f>=1.0
	if last_rail!=r.rail:
		last_rail=r.rail
		for i in 2:
			input_barrier[i].position.x=3.025+(-1.0 if i==0 else 1.0)*(1.208+2.465*smoothstep(0.,1.,r.rail))
	if last_progress!=r.moved:
		last_progress=r.moved
		chair.position.x=r.chair_x()
		shader.set_shader_parameter("seat_x",r.chair_x())
		chair.rotation.y=sin(r.moved*PI)*.211
		backdrop.position.x=r.backdrop_x()
		final_cold.light_energy=.39+r.moved*1.743
	if last_receipt!=r.receipt:
		last_receipt=r.receipt
		duplicate_print.position.y=.581+1.016*smoothstep(0.,1.,r.receipt)
	if last_door!=r.door:
		last_door=r.door
		exit_gate.position.y=smoothstep(0.,1.,r.door)*2.70
