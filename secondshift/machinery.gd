extends "res://wallrain/shell.gd"
## Offline metalwork. All slots, brackets, netting and actuators are stored as
## packed instance rows; only named hinges move in a loaded gym.
const R:=preload("res://secondshift/relay.gd")
const AX:=Vector3(HALF,.0,.0)
const AZ:=Vector3(.0,.0,HALF)
const PAPER:=Color("#ebe0bc")
const WAX:=Color("#cf944a")
const STRAP:=Color("#a54521")
const RED:=Color("#d85d32")
const AMBER:=Color("#ffc966")
const AQUA:=Color("#8ad9d3")
const BLUE:=Color("#22505b")
const PAINT:=Color("#247068")
const SHINE:=Color("#b1bdb5")
const SHADE:=Color("#182328")
const BLACK:=Color("#101819")
const ROPE:=Color("#d5ac6f")
const GRIP:=Color("#cc4d23")
const TITLES:=[["甲","A"],["乙","B"]]
var names:Array[String]=[]
var seats:=0
var webs:=0
var leaves:=0

func joint(parent:Node3D,n:String,at:Vector3,physical:=false)->Node3D:
	var body:Node3D=motor(parent,at) if physical else part(parent,at)
	body.name=n
	names.append(n)
	return body

func ring(host:Node3D,centre:Vector3,radius:float,tube:float,tint:Color,stock:float,n:=24,vertical:=false,from:=.0,span:=TAU)->void:
	for j in n:
		var t:=from+span*j/n
		var u:=from+span*(j+1)/n
		var p:=Vector3(cos(t),sin(t) if vertical else 0.,0. if vertical else sin(t))
		var q:=Vector3(cos(u),sin(u) if vertical else 0.,0. if vertical else sin(u))
		rod(host,centre+p*radius,centre+q*radius,tube,tint,stock)

func dial(host:Node3D,key:String,p:Vector3)->void:
	pipe(host,p,.818,.068,BRASS,AX,.47)
	pipe(host,p+Vector3.BACK*.041,.774,.034,INK,AX,.59)
	pipe(host,p+Vector3.BACK*.064,.709,.032,LAMP,AX,.991)
	var centre:=p+Vector3.BACK*.086
	for j in 31:
		var tilt:=-1.832+3.664*j/30.
		var v:=Vector3(sin(tilt),cos(tilt),0.)
		rod(host,centre+v*(.234 if j%5==0 or j==12 else .28),centre+v*.334,.023 if j in [0,12,30] else .012,STRAP if j<12 else PAINT,.731)
	ring(host,centre,.324,.042,PAINT,.998,22,true,-.2618,2.2)
	label3(host,centre+Vector3(.0,-.197,.012),"2.4  –  6 s","",.00158,.0,BLACK).outline_size=0
	var needle:=joint(host,"Needle"+key,centre+Vector3.BACK*.013)
	panel(needle,Vector3(.0,.107,0.),Vector3(.018,.427,.021),STRAP,.796)
	pipe(needle,Vector3.BACK*.023,.078,.027,INK,AX,.421)
	pipe(needle,Vector3.BACK*.041,.033,.014,BRASS,AX,.57)

func small_test(host:Node3D,key:String,p:Vector3)->void:
	panel(host,p,Vector3(.632,.728,.094),STEEL,.442)
	panel(host,p+Vector3.BACK*.051,Vector3(.564,.634,.042),SHADE,.548)
	for i in 2:
		panel(host,p+Vector3(.249*(2*i-1),-.005,.089),Vector3(.029,.591,.04),BRASS,.535)
	for j in 5:
		panel(host,p+Vector3(.0,-.208+j*.105,.079),Vector3(.38,.012,.01),AQUA,.881)
	var grate:=joint(host,"Sample"+key,p+Vector3(.0,-.276,.111))
	for i in 7:
		panel(grate,Vector3(-.189+i*.063,.138,.0),Vector3(.024,.255,.026),WAX,.861)
	for h:float in [.0,.269]:panel(grate,Vector3(.0,h,.0),Vector3(.452,.037,.044),RED,.879)
	label3(host,p+Vector3(.0,-.446,.063),"试闸","TEST",.00214)

func motor_arm(host:Node3D,key:String,origin:Vector3)->void:
	for sx:float in [-.232,.232]:
		var hub:=origin+Vector3.RIGHT*sx
		panel(host,hub+Vector3(.0,-.114,-.056),Vector3(.089,.243,.308),TEAL,.48)
		pipe(host,hub,.222,.086,STEEL,AZ,.49)
		pipe(host,hub+Vector3.RIGHT*sx*.226,.156,.045,BRASS,AZ,.561)
		pipe(host,hub+Vector3.RIGHT*sx*.36,.082,.024,BLACK,AZ,.416)
	var handle:=joint(host,"Lever"+key,origin)
	pipe(handle,Vector3.ZERO,.114,.598,SHINE,AZ,.568)
	for sx:float in [-.167,.167]:
		rod(handle,Vector3.RIGHT*sx,Vector3(sx,.384,0.),.059,SHINE,.544)
		pipe(handle,Vector3(sx,.28,0.),.078,.043,BRASS)
	pipe(handle,Vector3(.0,.397,.0),.124,.514,RED,AZ,.863)
	pipe(handle,Vector3(.0,.397,.0),.126,.276,STRAP,AZ,.749)
	for j in 13:pipe(handle,Vector3(-.118+.0197*j,.397,.0),.132,.008,RED,AZ,.841)
	for sx:float in [-.261,.261]:pipe(handle,Vector3(sx,.397,.0),.096,.027,BRASS,AZ)
	# A cam-driven pressure shoe actually comes down with the replay,
	# rather than displaying an unrelated animated silhouette.
	var hand:=joint(handle,"Glove"+key,Vector3(.0,.411,-.012))
	pipe(hand,Vector3(.0,.043,.0),.138,.196,SHADE,AZ,.28)
	for f in 4:
		var finger:=Vector3(-.07+.046*f,.049,.004)
		rod(hand,finger,finger+Vector3(.0,-.022,.083),.048,STEEL,.278)
		rod(hand,finger+Vector3(.0,-.022,.083),finger+Vector3(.0,-.081,.089),.046,INK,.271)
	rod(hand,Vector3(-.334,-.411,.012),Vector3(-.35,.276,-.041),.064,BRASS,.543)
	rod(hand,Vector3(.0,.076,.0),Vector3(-.341,.284,-.039),.157,BLUE,.265)
	rod(hand,Vector3(-.107,.141,-.012),Vector3(-.146,.167,-.017),.164,AMBER,.87)
	rod(hand,Vector3(-.339,.282,-.039),Vector3(-.363,.006,-.036),.153,TEAL,.279)
	pipe(hand,Vector3(-.35,.276,-.041),.145,.163,STEEL,AX,.491)
	pipe(hand,Vector3(-.35,.276,.053),.062,.035,BRASS,AX,.499)

func station(i:int)->void:
	var p:Vector3=R.DESK[i]
	var desk:=part(site,p)
	var key:=str(i)
	var pl:float=.955 if i==0 else .964
	solid(site,p+Vector3(.0,.731,.0),Vector3(2.436,1.462,1.102))
	solid(site,p+Vector3(.0,1.611,-.346),Vector3(2.417,1.378,.315))
	panel(desk,Vector3(.0,.44,.0),Vector3(2.262,.83,.844),TEAL,.445)
	for z:float in [-.417,.417]:
		for x:float in [-1.112,1.112]:
			panel(desk,Vector3(x,.424,z),Vector3(.079,.848,.09),STEEL,.462)
			panel(desk,Vector3(x,.049,z),Vector3(.134,.098,.156),BLACK,.252)
	panel(desk,Vector3(.0,.815,.0),Vector3(2.402,.126,1.08),COPPER,.656)
	panel(desk,Vector3(.0,.885,.0),Vector3(2.425,.045,1.092),BRASS,.651)
	for i2 in 2:
		var x:=.555*(2*i2-1)
		panel(desk,Vector3(x,.435,.439),Vector3(1.016,.61,.066),PAINT,.439)
		for m in 8:panel(desk,Vector3(x,.239+m*.029,.483),Vector3(.503,.014,.044),SHADE,.399)
		pipe(desk,Vector3(x,.603,.487),.113,.036,BRASS,AX)
		panel(desk,Vector3(x,.599,.512),Vector3(.042,.018,.02),INK,.36)
	for h:float in [.111,.716]:panel(desk,Vector3(.0,h,.489),Vector3(2.26,.055,.043),WAX,.751)
	panel(desk,Vector3(.0,1.591,-.352),Vector3(2.374,1.402,.277),PAINT,.447)
	panel(desk,Vector3(.0,1.576,-.193),Vector3(2.281,1.288,.053),BLUE,.417)
	panel(desk,Vector3(.0,2.312,-.269),Vector3(2.483,.081,.475),TEAL,.457)
	for d:float in [-1.,1.]:
		for y:float in [.969,2.211]:
			pipe(desk,Vector3(d*1.072,y,-.132),.062,.071,BRASS,AX)
	panel(desk,Vector3(.0,2.251,-.069),Vector3(1.85,.03,.071),PAPER,.967)
	# The test track is separated from the real lane by a brass rail.
	dial(desk,key,Vector3(.0,1.696,-.114))
	small_test(desk,key,Vector3(-.778,1.696,-.126))
	panel(desk,Vector3(.806,1.733,-.12),Vector3(.6,.632,.103),BLACK,.42)
	panel(desk,Vector3(.806,1.54,-.059),Vector3(.49,.034,.024),AQUA,pl)
	label3(desk,Vector3(.806,1.942,-.046),TITLES[i][0]+"  留时",TITLES[i][1]+"  HOLD",.00239)
	var counter:=label3(desk,Vector3(.806,1.726,-.045),"0.00","",.00399,.0,AQUA)
	counter.name="Seconds"+key
	names.append(counter.name)
	counter.outline_size=2
	for m in 2:
		var spindle:=Vector3(-.972+.359*m,1.049,.123)
		pipe(desk,spindle,.322,.241,BLACK,AX,.38)
		pipe(desk,spindle+Vector3.BACK*.124,.286,.022,COPPER,AX,.671)
		var roundel:=joint(desk,"Reel"+key+str(m),spindle+Vector3.BACK*.148)
		for k in 3:
			panel(roundel,Vector3.ZERO,Vector3(.312,.031,.038),SHINE,.52,Vector3(0.,0.,k*PI/3.))
		pipe(roundel,Vector3.BACK*.035,.068,.026,BRASS,AX,.461)
	rod(desk,Vector3(-1.116,1.072,.127),Vector3(-.785,.947,.111),.021,ROPE)
	motor_arm(desk,key,Vector3(.0,1.013,.298))
	var guide:=Vector3(.806,1.194,.148)
	panel(desk,guide,Vector3(.622,.452,.236),STEEL,.45)
	panel(desk,guide+Vector3.BACK*.127,Vector3(.568,.401,.041),INK,.447)
	for j in 7:
		panel(desk,guide+Vector3(-.214+j*.071,.012,.153),Vector3(.041,.241 if j>=3 else .131,.017),AMBER if j<3 else AQUA,.872 if j<3 else pl)
	label3(desk,Vector3(.806,1.358,.313),"绿 区 松 杆","GREEN: RELEASE",.00168)
	for n in 6:panel(desk,Vector3(-.316+n*.126,.544,.5),Vector3(.064,.143,.023),WAX,.656,Vector3(.0,.0,-.354))
	plaque(desk,Vector3(.0,2.593,-.304),Vector2(2.083,.454),TITLES[i][0]+"  裁判台",TITLES[i][1]+"  REFEREE",.00567,.0,PAPER)
	for x:float in [-.74,.74]:pipe(desk,Vector3(x,2.352,-.323),.036,.31,SHINE)
	lamp(desk,Vector3(.0,2.084,.664),1.235,3.835,Color("#ffdc9b"))
	var reel:=joint(desk,"Rope"+key,Vector3(.0,1.267,-.61))
	pipe(reel,Vector3(0.,1.037,.0),.03,2.41,ROPE)
	pipe(reel,Vector3(.0,1.614,.0),.121,.378,BRASS)
	for h:float in [1.448,1.593,1.775]:pipe(reel,Vector3(.0,h,.0),.125,.044,RED)
	rod(desk,Vector3(.0,2.798,-.61),Vector3(.0,3.911,-.61),.034,ROPE)
	var near_side:float=-1. if i==0 else 1.
	var over:Vector3=R.PORT[i]-p+Vector3(1.381*near_side,4.021,.0)
	rod(desk,Vector3(.0,4.081,-.61),over,.046,ROPE)
	rod(desk,over,over-Vector3.RIGHT*2.762*near_side,.046,ROPE)
	rod(desk,Vector3(.0,3.914,-.649),Vector3(.0,4.45,-.649),.083,STEEL)
	rod(desk,Vector3(.0,4.45,-.649),Vector3(.0,4.45,-2.453),.096,STEEL)
	rod(desk,Vector3(.0,4.45,-2.453),Vector3(.0,3.049,-2.453),.096,STEEL)
	rod(desk,Vector3(.0,4.422,-1.337),Vector3(.0,3.391,-2.453),.066,STEEL)
	pipe(desk,Vector3(.0,3.914,-.61),.372,.101,BRASS,AX)
	pipe(desk,Vector3(.0,3.914,-.544),.267,.062,INK,AX)
	pipe(desk,Vector3(.0,3.914,-.495),.083,.044,SHINE,AX)

func floor_key(i:int)->void:
	var pos:=R.marker(i)
	var key:=str(i)
	var pl:float=.913 if i==0 else .924
	var glow:float=.933 if i==0 else .946
	var mark:=part(site,pos)
	pipe(mark,Vector3.UP*.007,2.289,.014,BLUE,Vector3.ZERO,.268)
	ring(mark,Vector3.UP*.017,1.112,.056,AQUA,pl,44)
	ring(mark,Vector3.UP*.017,.974,.022,PAPER,.844,44)
	var loop:=Vector3(.0,.025,-.018)
	ring(mark,loop,.509,.103,PAPER,.87,26,false,.36,5.189)
	for d:float in [-1.,1.]:
		rod(mark,loop+Vector3(.445,.0,-.188),loop+Vector3(.318+d*.182,.0,-.526),.083,PAPER,.88)
	for d:float in [-1.,1.]:
		for j in 5:
			panel(mark,Vector3(d*.633,.012,-1.128-.26*j),Vector3(.053,.02,.15),AQUA,pl)
	var heel:=joint(site,"Plate"+key,R.weight(i))
	panel(heel,Vector3(.0,.021,.0),Vector3(1.852,.069,1.835),SHADE,.271)
	panel(heel,Vector3(.0,.058,.0),Vector3(1.689,.028,1.681),WAX,.266)
	for d:float in [-1.,1.]:
		panel(heel,Vector3(d*.853,.073,.0),Vector3(.072,.024,1.81),AMBER,glow)
		panel(heel,Vector3(.0,.073,d*.866),Vector3(1.76,.024,.071),AMBER,glow)
		for k in 6:panel(heel,Vector3(d*.631,.075,-.62+.252*k),Vector3(.316,.014,.112),BLACK,.277,Vector3(.0,-.528*d,.0))
		var foot:=Vector3(.215*d,.082,.094)
		pipe(heel,foot,.253,.019,INK,Vector3.ZERO,.294)
		panel(heel,foot+Vector3(.0,.0,-.202),Vector3(.252,.019,.348),INK,.292)
		pipe(heel,foot+Vector3(.0,.0,-.381),.253,.019,INK,Vector3.ZERO,.291)
		var sole:=foot+Vector3(.0,.0,.279)
		pipe(heel,sole,.206,.019,INK,Vector3.ZERO,.297)
		for n in 4:panel(heel,foot+Vector3(.0,.014,-.137*n),Vector3(.227,.012,.023),WAX,.713)
	# Back edge leaves the straight line to the plate entirely clear.
	var sign:=Vector3(R.PORT[i].x+1.626*(1-2*i),.73,pos.z-.968)
	solid(site,sign+Vector3.DOWN*.179,Vector3(.944,1.127,.277))
	plaque(site,sign+Vector3.UP*.231,Vector2(1.083,.441),"回放圈","REPLAY",.00516,.0,AQUA)
	pipe(site,sign+Vector3.DOWN*.272,.085,.884,SHINE)
	pipe(site,sign+Vector3.DOWN*.676,.437,.084,INK)
	lamp(site,pos+Vector3(.0,1.94,-.361),1.196,3.652,Color("#afdddc"))

func grille(i:int)->void:
	var pos:Vector3=R.PORT[i]
	var key:=str(i)
	var pl:=.913 if i==0 else .924
	var frame_light:=.913 if i==0 else .907
	var gl:=.933 if i==0 else .946
	var bank:=part(site,pos)
	for d:float in [-1.,1.]:
		var edge:Vector3=Vector3(d*1.381,.0,.0)
		panel(bank,edge+Vector3.UP*1.817,Vector3(.189,3.63,.356),TEAL,.474)
		panel(bank,edge+Vector3(.0,1.884,.188),Vector3(.083,3.039,.064),SHINE,.529)
		panel(bank,edge+Vector3(.0,1.354,.228),Vector3(.062,2.421,.024),PAPER,frame_light)
		for h:float in [.165,2.827,3.189]:
			panel(bank,edge+Vector3.UP*h,Vector3(.282,.261,.478),STEEL,.418)
			for x:float in [-.054,.054]:pipe(bank,edge+Vector3(x,h,.242),.048,.026,SHINE,AX)
		rod(bank,edge+Vector3(.0,3.237,-.127),edge+Vector3(.0,3.811,-.127),.124,STEEL)
		rod(bank,edge+Vector3(.248*d,3.77,.0),edge+Vector3(.248*d,.079,.0),.046,ROPE)
		pipe(bank,edge+Vector3(.0,3.77,.0),.536,.219,WAX,AX,.446)
		pipe(bank,edge+Vector3(.0,3.77,.136),.377,.078,SHADE,AX,.426)
		pipe(bank,edge+Vector3(.0,3.77,.187),.124,.033,BRASS,AX,.443)
		var end:=8.542*d-pos.x
		var span:=absf(end-edge.x)
		var c:=(end+edge.x)*.5
		solid(site,pos+Vector3(c,1.69,.0),Vector3(span+.163,3.381,.292))
		panel(bank,Vector3(c,.321,.0),Vector3(span,.641,.231),PAINT,.449)
		for y:float in [.169,.478,.667,2.833,3.111]:
			panel(bank,Vector3(c,y,.0),Vector3(span,.085,.26),STEEL,.448)
		var n:=ceili(span/.153)
		for a in n:
			var x:=lerpf(edge.x,end,float(a)/n)
			panel(bank,Vector3(x,1.786,.0),Vector3(.052 if a%9 else .112,2.673,.061 if a%9 else .144),TEAL,.473)
			webs+=1
		for j in 8:
			panel(bank,Vector3(c,.837+.256*j,.0),Vector3(span,.021,.043),METAL,.411)
		for j in ceili(span/2.4):
			var x:=lerpf(edge.x,end,(j+.46)/ceili(span/2.4))
			panel(bank,Vector3(x,.323,.124),Vector3(.674,.247,.013),BLUE,.406)
			for k in 4:panel(bank,Vector3(x-.222+.142*k,.328,.143),Vector3(.064,.215,.023),WAX,.841,Vector3(0.,0.,-.33))
	panel(bank,Vector3(.0,3.234,.0),Vector3(3.256,.459,.487),TEAL,.452)
	panel(bank,Vector3(.0,2.984,.252),Vector3(2.465,.044,.052),AQUA,frame_light)
	var title:="甲　同时压住" if i==0 else "乙　踩住等松杆"
	var text:="A   HOLD BOTH" if i==0 else "B   STAY ON UNTIL RELEASE"
	plaque(bank,Vector3(.0,3.227,.284),Vector2(2.894,.476),title,text,.00599)
	lamp(bank,Vector3(.0,2.718,.913),1.41,4.328,Color("#e4c58a") if i==0 else Color("#94c9c9"))
	var lift:=joint(site,"Gate"+key,pos,true) as AnimatableBody3D
	solid(lift,Vector3(.0,1.49,.0),Vector3(2.74,2.982,.257))
	for k in 16:
		var x:=-1.22+k*.1626
		panel(lift,Vector3(x,1.485,.0),Vector3(.049,2.817,.076),SHINE,.452)
		for h:float in [.285,1.749,2.726]:
			panel(lift,Vector3(x,h,.0),Vector3(.066,.075,.098),BRASS,.469)
	for y:float in [.124,.268,.936,1.709,2.686,2.824]:
		panel(lift,Vector3(.0,y,.0),Vector3(2.66,.089,.137),STEEL,.443)
	panel(lift,Vector3(.0,.102,.0),Vector3(2.661,.201,.218),SHADE,.29)
	for j in 12:
		panel(lift,Vector3(-1.18+.211*j,.113,.117),Vector3(.105,.18,.029),WAX,.836,Vector3(.0,.0,-.495))
	leaves+=1
	for d:float in [-1.,1.]:
		var x:=d*.453
		var feed:=Vector3(x,2.731,.289)
		panel(bank,feed,Vector3(.858,.327,.143),INK,.426)
		panel(bank,feed+Vector3(0.,-.127,.086),Vector3(.678,.047,.02),RED,gl if d<0 else pl)
		if d<.0:label3(bank,feed+Vector3(.0,.022,.094),"压杆","LEVER",.00362)
		else:label3(bank,feed+Vector3(.0,.022,.094),"脚踏","PLATE",.00362)
