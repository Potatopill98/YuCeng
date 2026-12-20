extends RefCounted
## Residential cues, not another industrial test bench. Drawing code runs once.
const AW=PI*.5
const OIL=Color("#20292b")
const RUST=Color("#95563c")
const PETROL=Color("#29555e")
const BERRY=Color("#a7352d")
const BISCUIT=Color("#e2cf9d")

func dress(s)->void:
	mail(s)
	bicycle(s,-3.721,5.162)
	desk(s)
	yard(s)
	corners(s)
	piping(s)

func mail(s)->void:
	var b=s.site
	s.block(b,Vector3(-4.051,1.562,8.247),Vector3(.263,1.31,2.481),OIL,.546)
	for row in 4:
		for n in 6:
			var p:=Vector3(-3.877,1.091+row*.315,7.247+.401*n)
			var tint:Color=PETROL if (row+n)%3 else Color("#40736e")
			s.panel(b,p,Vector3(.079,.292,.384),tint,.552)
			s.panel(b,p+Vector3(.042,.054,0),Vector3(.018,.042,.292),OIL)
			s.panel(b,p+Vector3(.061,.082,0),Vector3(.058,.016,.299),s.METAL,.51,Vector3(0,0,-.18))
			s.pipe(b,p+Vector3(.049,-.07,-.125),.041,.026,s.BRASS,Vector3(0,0,AW))
			s.panel(b,p+Vector3(.047,-.057,.061),Vector3(.017,.06,.116),BISCUIT,.37)
			if n+row*6 in [2,6,12,15,22]:
				s.panel(b,p+Vector3(.081,.015,0),Vector3(.011,.161,.234),s.MILK,.317,Vector3(.06*n,0,.44))
	s.plaque(b,Vector3(-4.021,2.561,8.237),Vector2(2.008,.392),"岭川总务   家属院","STAFF HOUSING",.0051,AW)
	for i in 2:
		var p:=Vector3(-4.12,1.675,10.553+i*.571)
		s.panel(b,p,Vector3(.066,1.384,.54),BERRY,.686)
		for j in 5:
			s.panel(b,p+Vector3(.04,.545-j*.252,0),Vector3(.032,.176,.176),BISCUIT,.682,Vector3(.73,0,0))
	s.plaque(b,Vector3(4.063,2.067,4.775),Vector2(1.627,.377),"雨天当心脚下","SLIPPERY WHEN WET",.00421,-AW)
	s.lamp(b,Vector3(-3.255,2.381,8.756),.632,3.41,BISCUIT)

func bicycle(s,x:float,z:float)->void:
	var b=s.site
	s.solid(b,Vector3(x,.575,z),Vector3(.68,1.15,2.08))
	s.panel(b,Vector3(x,.004,z),Vector3(.47,.009,1.824),Color("#425750"),.124)
	for wheel in [-1.,1.]:
		var centre:=Vector3(x,.357,z+wheel*.629)
		s.pipe(b,centre,.12,.202,s.METAL,Vector3(0,0,AW))
		for i in 24:
			var a:=i*TAU/24.
			var along:=Vector3(0.,sin(a),cos(a))
			var unit:=Vector3(0.,sin(a+TAU/24.),cos(a+TAU/24.))
			var p:=centre+along*.333
			s.rod(b,p,centre+unit*.333,.052,OIL,.699)
			s.rod(b,centre+along*.296,centre+unit*.296,.014,s.METAL,.526)
			if i%2==0:s.rod(b,centre,centre+along*.296,.008,s.METAL,.552)
			if i in range(1,12):s.rod(b,centre+along*.389,centre+unit*.389,.046,PETROL,.549)
	var pedal:=Vector3(x,.319,z+.051)
	var seat:=Vector3(x,.909,z+.223)
	var front:=Vector3(x,.975,z-.563)
	s.rod(b,Vector3(x,.355,z-.633),front,.051,PETROL)
	s.rod(b,front,pedal,.063,PETROL)
	s.rod(b,seat,pedal,.063,PETROL)
	s.rod(b,seat,Vector3(x,.35,z+.633),.029,PETROL)
	s.rod(b,pedal,Vector3(x,.35,z+.633),.041,PETROL)
	s.rod(b,front+Vector3(0,-.197,0),seat+Vector3(0,-.148,0),.041,PETROL)
	s.panel(b,seat+Vector3(0,.034,0),Vector3(.25,.088,.28),RUST,.697)
	s.panel(b,seat+Vector3(0,.061,.049),Vector3(.237,.067,.21),BERRY,.692)
	s.pipe(b,pedal,.224,.098,s.BRASS,Vector3(0,0,AW))
	s.panel(b,pedal+Vector3(.16,-.041,.026),Vector3(.13,.041,.085),OIL)
	s.rod(b,front,front+Vector3(0,.156,.081),.039,s.METAL)
	s.rod(b,front+Vector3(-.292,.156,.081),front+Vector3(.292,.156,.081),.033,s.METAL)
	for a in [-1.,1.]:
		s.rod(b,front+Vector3(.27*a,.156,.081),front+Vector3(.275*a,.182,.198),.042,RUST)
		s.rod(b,Vector3(x+.122*a,.779,z+.377),Vector3(x+.122*a,.779,z+.815),.027,s.METAL)
		for k in 3:
			var y:=.761+k*.092
			s.rod(b,Vector3(x+.218*a,y,z-.62),Vector3(x+.218*a,y,z-.89),.013,s.METAL)
			s.rod(b,Vector3(x-.218,y,z-.753+.134*a),Vector3(x+.218,y,z-.753+.134*a),.013,s.METAL)
		for i in 5:
			s.pipe(b,Vector3(x-.211+i*.106,.859,z-.753+.134*a),.017,.229,s.METAL)
		s.rod(b,Vector3(x,a*.07+.943,z-.791),Vector3(x,.775,z-.98),.021,OIL)
	s.panel(b,Vector3(x,.804,z+.596),Vector3(.275,.061,.452),s.TEAL,.49)
	s.panel(b,Vector3(x,.786,z+.826),Vector3(.136,.055,.035),BERRY,.531)
	s.panel(b,Vector3(x,.819,z-.757),Vector3(.207,.147,.174),BISCUIT,.69,Vector3(.15,0,.1))

func desk(s)->void:
	var b=s.site
	s.block(b,Vector3(-2.112,.463,-10.846),Vector3(3.66,.926,1.016),PETROL,.51)
	s.panel(b,Vector3(-2.111,.948,-10.843),Vector3(3.73,.073,1.162),s.MILK,.232)
	s.panel(b,Vector3(-2.067,1.861,-11.388),Vector3(3.21,1.774,.123),OIL)
	s.panel(b,Vector3(-2.065,1.831,-11.286),Vector3(3.061,1.626,.123),Color("#576a5c"),.383)
	s.plaque(b,Vector3(-2.081,2.191,-11.168),Vector2(2.757,.545),"出门收雨鞋  /  一人一双","ONE PAIR PER PERSON",.0058)
	s.plaque(b,Vector3(-2.061,1.616,-11.169),Vector2(2.299,.329),"本班领用：壹 双","ONE PAIR ISSUED",.00451)
	for x in [-3.536,-.538]:
		s.pipe(b,Vector3(x,1.89,-11.162),.049,1.949,s.BRASS)
	for i in 7:
		var x:float=-3.24+i*.382
		s.panel(b,Vector3(x,.545,-10.305),Vector3(.362,.608,.102),s.TEAL)
		s.panel(b,Vector3(x,.732,-10.249),Vector3(.168,.052,.035),s.BRASS,.51)
	for i in 2:
		var boot:=Vector3(-2.181+.242*i,1.023,-10.825)
		s.panel(b,boot,Vector3(.197,.061,.375),OIL)
		s.panel(b,boot+Vector3(0,.06,.022),Vector3(.183,.116,.333),PETROL,.671)
		s.pipe(b,boot+Vector3(0,.217,-.077),.188,.393,PETROL)
		s.pipe(b,boot+Vector3(0,.396,-.077),.204,.041,s.COVER)
		s.pipe(b,boot+Vector3(0,.422,-.077),.146,.024,OIL)
	for i in 4:
		s.panel(b,Vector3(-2.89,.989+.008*i,-10.694),Vector3(.394,.008,.263),BISCUIT,.31,Vector3(0,.08*i,0))
	s.rod(b,Vector3(-1.336,.995,-11.114),Vector3(-1.336,1.473,-11.114),.041,s.BRASS)
	s.rod(b,Vector3(-1.336,1.473,-11.114),Vector3(-1.482,1.58,-10.784),.035,s.BRASS)
	s.pipe(b,Vector3(-1.493,1.551,-10.778),.309,.105,s.BRASS)
	s.panel(b,Vector3(-1.49,1.487,-10.778),Vector3(.294,.036,.243),s.LAMP,2.)
	s.lamp(b,Vector3(-1.476,1.323,-10.47),.845,1.723,s.LAMP)
	s.housing(Vector3(-2.104,3.21,-9.937),1.44,s.LAMP,2.266,5.314)

func yard(s)->void:
	var b=s.site
	var x:float=3.91
	var z:=-13.139
	s.block(b,Vector3(x,.292,z),Vector3(.482,.584,2.017),PETROL,.528)
	s.panel(b,Vector3(x,.591,z),Vector3(.421,.025,1.946),OIL)
	for i in 6:
		var entry:=Vector3(x,.608,z-.814+i*.321)
		var tint:Color=[BERRY,BISCUIT,s.SLATE,PETROL,s.MILK,BERRY][i]
		var het:float=(i%3)*.083
		s.pipe(b,entry+Vector3(0,.256+het*.5,0),.154,.512+het,tint,Vector3(0,0,.122),.692)
		s.pipe(b,entry+Vector3(-.019,.326,0),.168,.051,s.BRASS)
		s.pipe(b,entry+Vector3(-.04,.569+het,0),.032,.246,s.METAL)
		var tip:=entry+Vector3(-.039,.687+het,.051)
		for n in 8:
			var a:=n*PI/8.
			s.rod(b,tip+Vector3(0,sin(a),-cos(a))*.055,tip+Vector3(0,sin(a+PI/8.),-cos(a+PI/8.))*.055,.031,RUST)
	s.plaque(b,Vector3(4.056,2.073,-13.163),Vector2(1.831,.41),"旧  伞  借  用","LOAN UMBRELLAS",.0052,-AW)
	s.panel(b,Vector3(-2.863,.002,-12.775),Vector3(2.41,.008,2.813),Color("#44565c"),.042)
	s.plaque(b,Vector3(-2.301,2.437,-11.798),Vector2(2.414,.459),"值班窗   /   请走正面","NIGHT DESK   /   FRONT ONLY",.0047,PI)
	for k in 7:
		s.panel(b,Vector3(-3.666+k*.425,1.64,-11.764),Vector3(.362,1.063,.103),s.STEEL if k%2 else PETROL)
	for x0 in [-3.635,3.853]:
		var v:=Vector3(x0,2.68,-15.478)
		s.pipe(b,v,.176,.41,PETROL)
		s.pipe(b,v+Vector3.DOWN*.206,.143,.10,s.BRASS)
		s.pipe(b,v+Vector3.DOWN*.375,.101,.255,s.STEEL)
	for dz in [-13.047,-17.163]:
		s.rod(b,Vector3(-4.,3.42,dz),Vector3(4.,3.42,dz),.046,s.METAL)
		for i in 11:
			s.panel(b,Vector3(-3.2+i*.60,3.38,dz),Vector3(.057,.19,.044),s.BRASS,.544,Vector3(0,0,.176))

func corners(s)->void:
	var b=s.site
	for z in [-30.638,-32.871]:
		s.rod(b,Vector3(-7.375,.91,z),Vector3(-10.61,.91,z),.089,s.METAL)
		for n in 4:
			s.pipe(b,Vector3(-7.375-n*1.039,.448,z),.054,.922,PETROL)
		s.solid(b,Vector3(-9.,.473,z),Vector3(3.28,.946,.124))
	s.plaque(b,Vector3(-2.632,1.839,-33.424),Vector2(1.888,.474),"岭 川   /   后 巷","LINGCHUAN  /  BACK LANE",.00576,0,s.JADE)
	for x in [-3.771,3.556]:
		s.pipe(b,Vector3(x,1.82,-33.363),.123,3.635,PETROL)
		for k in 4:
			s.pipe(b,Vector3(x,.391+k*.864,-33.363),.166,.126,s.BRASS)
	s.lamp(b,Vector3(-3.106,1.911,-31.125),1.26,4.74,Color("#6bbaba"))
	s.panel(b,Vector3(.206,.009,-33.448),Vector3(2.72,.016,.114),OIL,.51)
	# A second empty boot return at the end of the line.
	s.block(b,Vector3(2.386,.339,-32.973),Vector3(1.012,.678,.664),PETROL,.527)
	s.panel(b,Vector3(2.386,.688,-32.973),Vector3(1.036,.065,.729),BISCUIT,.541)
	for i in 2:
		s.panel(b,Vector3(2.21+i*.364,.731,-32.953),Vector3(.309,.044,.552),OIL)
	for sx in [-.41,.41]:
		s.pipe(b,Vector3(2.386+sx,.932,-33.097),.043,.611,s.METAL)
	s.plaque(b,Vector3(2.386,1.197,-33.079),Vector2(1.19,.351),"还 鞋 口","RETURNS",.00522)
	for x in [-5.87,-7.26,-8.64]:
		for z in [-30.043,-33.481]:
			s.panel(b,Vector3(x,1.514,z),Vector3(1.078,2.706,.158),PETROL)
			for j in 4:
				s.panel(b,Vector3(x,1.73+j*.209,z),Vector3(.814,.122,.172),OIL)
			s.panel(b,Vector3(x+.364,.88,z),Vector3(.118,.232,.211),s.BRASS,.51)

func piping(s)->void:
	var b=s.site
	for edge in [-1.,1.]:
		var x:float=4.032*edge
		for k in 2:
			s.rod(b,Vector3(x,3.397+.128*k,12.74),Vector3(x,3.397+.128*k,-29.668),.093,RUST if k else PETROL)
			for n in 15:
				s.rod(b,Vector3(x,3.397+.128*k,12.45-2.96*n),Vector3(x,3.397+.128*k,12.549-2.96*n),.132,s.METAL)
	for z in [1.846,-9.27,-17.888]:
		for edge in [-1.,1.]:
			var x:float=3.938*edge
			s.pipe(b,Vector3(x,1.783,z),.142,3.611,PETROL)
			for k in 3:
				s.pipe(b,Vector3(x,.422+k*1.344,z),.186,.123,s.BRASS)
			s.solid(b,Vector3(x,1.764,z),Vector3(.176,3.522,.176))
	for n in 4:
		s.panel(b,Vector3(-1.632+n*1.096,1.468,12.939),Vector3(1.036,2.932,.175),s.TEAL,.54)
		for i in 18:s.panel(b,Vector3(-1.632+n*1.096,.185+i*.148,12.879),Vector3(.814,.024,.122),s.METAL,.51)
