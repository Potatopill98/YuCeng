extends "res://wallrain/shell.gd"
## Off-line authoring palette. This script only builds a compressed stock scene.
const Run=preload("res://closingshift/level.gd")
const HOR:=Vector3(0.,0.,HALF)
const ZED:=Vector3(HALF,.0,.0)
const OCHRE:=Color("#e2ab56")
const BRICK:=Color("#9b412f")
const LINEN:=Color("#ddd2ac")
const PEARL:=Color("#f7e8c6")
const WAX:=Color("#efc78d")
const RED:=Color("#cc5138")
const COOL:=Color("#80c4b4")
const ENAMEL:=Color("#305455")
const DEEP:=Color("#152329")
const DUST:=Color("#998777")
const RUSSET:=Color("#653d2f")
const SAGE:=Color("#527469")
const BROWN:=Color("#5b3828")
const CLAY:=Color("#67534a")
const MAT:=.421
const GOLD:=.564
const SHINE:=.868
const WARM:=.929
const CLEAR:=.965
const WHITE:=.986
var names:Array[String]=[]
var bulbs:=0
var balls:Dictionary={}
var spheres:=0
var globe:=SphereMesh.new()
var clocks:=0
var gowns:=0
var cages:=0
func joint(parent:Node3D,key:String,p:Vector3,slide:=false)->Node3D:
	var n:=motor(parent,p) if slide else part(parent,p)
	n.name=key
	names.append(key)
	return n
func oval(n:Node3D,p:Vector3,size:Vector3,c:Color,tag:=.444,rot:=Vector3.ZERO)->void:
	if not balls.has(n):balls[n]=[]
	c.a=tag
	balls[n].append([Transform3D(Basis.from_euler(rot).scaled_local(size),p),c])
	spheres+=1
func ring(n:Node3D,p:Vector3,r:float,w:float,c:Color,tag:=.54,count:=22)->void:
	for i in count:
		var a:=TAU*i/count
		var b:=TAU*(i+1)/count
		rod(n,p+r*Vector3(cos(a),sin(a),0.),p+r*Vector3(cos(b),sin(b),0.),w,c,tag)
func light(at:Vector3,power:float,length:float,tint:Color)->void:
	lamp(site,at,power,length,tint)
	bulbs+=1
func strip(n:Node3D,p:Vector3,span:float,lighton:float,side:=false)->void:
	var rot:=Vector3(0.,HALF if side else .0,.0)
	var x:=Vector3.RIGHT.rotated(Vector3.UP,rot.y)
	panel(n,p,Vector3(span+.134,.073,.357),STEEL,.318,rot)
	for f:float in [-1.,1.]:
		rod(n,p+x*f*(span*.5-.095),p+x*f*(span*.5-.095)+Vector3.UP*.608,.015,BRASS)
		rod(n,p-x*span*.5+Vector3(.0,-.061,f*.09).rotated(Vector3.UP,rot.y),p+x*span*.5+Vector3(.0,-.061,f*.09).rotated(Vector3.UP,rot.y),.065,PEARL,lighton)
		panel(n,p+x*f*(span*.5+.022),Vector3(.066,.191,.314),DUST,.335,rot)
func gate(i:int)->void:
	var m:=joint(site,"Blind"+str(i),Run.latch(i)+Vector3.UP*Run.OPEN,true)
	var w:=Run.width(i)
	var p:=Run.latch(i)
	var grade:=.605+.016*i
	# Visible lip and collision share a continuous, exactly matching base.
	solid(m,Vector3(0.,1.645,0.),Vector3(w,3.29,.231))
	panel(m,Vector3(0.,1.658,.0),Vector3(w,3.26,.134),Color("#697572") if i%3==0 else Color("#80776b"),.213)
	for j in 24:
		var h:=.17+j*.131
		panel(m,Vector3(.0,h,.079),Vector3(w-.023,.024,.062),Color("#827d69") if j%5 else STEEL,.336)
	panel(m,Vector3(.0,.061,.0),Vector3(w,.122,.231),INK,.349)
	for j in int(w/.42):
		var x:=.218+j*.42-w*.5
		panel(m,Vector3(x,.069,.122),Vector3(.206,.078,.012),COOL if i>0 and i%3==0 else OCHRE,.868,Vector3(0.,0.,.28))
	for side:float in [-1.,1.]:
		var a:=p+Vector3.RIGHT*(w*.5+.063)*side
		block(site,a+Vector3.UP*1.856,Vector3(.121,3.712,.321),INK,.355)
		panel(site,a+Vector3(0.,1.54,.168),Vector3(.114,2.989,.042),Color(.01,0.,0.),grade)
		for y:float in [.169,.242,2.882,2.957]:
			panel(site,a+Vector3(.0,y,.194),Vector3(.143,.033,.046),METAL,GOLD)
		block(site,a+Vector3(.0,3.29,.049),Vector3(.319,.375,.493),DUST,.334)
		pipe(site,a+Vector3(.0,3.29,.326),.249,.097,BRASS,ZED)
		for y:float in [.453,1.636,2.629]:
			pipe(site,a+Vector3(.0,y,.198),.052,.025,DUST,ZED)
	var beam:=p+Vector3(.0,3.498,.0)
	block(site,beam,Vector3(w+.076,.603,.722),ENAMEL,.361)
	panel(site,beam+Vector3(.0,.446,.0),Vector3(w+.33,.362,.68),CLAY,.244)
	panel(site,beam+Vector3(.0,.193,.376),Vector3(w-.059,.041,.043),STEEL,GOLD)
	panel(site,beam+Vector3(.0,-.036,.373),Vector3(1.613,.313,.057),INK,MAT)
	for j in 3:
		var v:=beam+Vector3((j-1)*.492,-.032,.427)
		panel(site,v,Vector3(.424,.211,.036),Color(.21+j*.295,0.,0.),grade)
		# Permanently visible brass bezels even when all segments are dark.
		for side:float in [-1.,1.]:panel(site,v+Vector3(side*.219,.0,.0),Vector3(.024,.218,.043),BRASS,GOLD)
	if i%3==0:
		label3(site,beam+Vector3(-2.083,.0,.384),"试 铃" if i==0 else "隔 断　%02d"%(i/3),"BELL TEST" if i==0 else "BREAK  %02d"%(i/3),.006)
		label3(site,beam+Vector3(2.139,.0,.384),"三 格 熄 灭 后 下 落" if i==0 else "越 线 暂 歇","DROPS AFTER 3" if i==0 else "SAFE BEYOND",.00445)
	else:
		for f:float in [-1.,1.]:
			panel(site,beam+Vector3(1.471*f,-.03,.381),Vector3(1.023,.068,.029),WAX,.557)
	var thresh:=p+Vector3.UP*.008
	if i>0 and i%3==0:
		# The two bright bars end just inside the true 797 mm clearance.
		# Nothing on the approach side can be confused with them.
		panel(site,thresh,Vector3(w,.012,.073),STEEL,.462)
		for j in 2:
			var mark:=p+Vector3(.0,.008,-.561-j*.192)
			panel(site,mark,Vector3(w,.009,.143),INK,.374)
			panel(site,mark+Vector3.UP*.007,Vector3(w,.009,.079),PEARL,.894)
	else:
		for j in 3:panel(site,thresh+Vector3.BACK*(.061+j*.166),Vector3(w,.011,.058),OCHRE,.866)

func big_clock(n:Node3D,p:Vector3,scale0:=1.)->void:
	# Wide brass dial at a watch stall; irregular faded indices, not a countdown.
	pipe(n,p,.99*scale0,.145*scale0,BROWN,ZED)
	pipe(n,p+Vector3.BACK*.083*scale0,.87*scale0,.046*scale0,PEARL,ZED,SHINE)
	ring(n,p+Vector3.BACK*.095*scale0,.451*scale0,.039*scale0,BRASS,GOLD,24)
	for k in 12:
		var d:=k*TAU/12.
		panel(n,p+Vector3(sin(d)*.354,cos(d)*.354,.117)*scale0,Vector3(.026,.079 if k%3==0 else .05,.013)*scale0,INK,.421,Vector3(.0,.0,-d))
	for j in 2:
		var a:float=[-.714,.875][j]
		rod(n,p+Vector3.BACK*.136*scale0,p+Vector3(sin(a)*(.212+j*.095),cos(a)*(.212+j*.095),.136)*scale0,.037*scale0,BRICK if j>0 else DEEP,MAT)
	pipe(n,p+Vector3.BACK*.153*scale0,.078*scale0,.051*scale0,BRASS,ZED,GOLD)
	clocks+=1
func shopcoat(n:Node3D,p:Vector3,col:Color,facing:=.0)->void:
	# Ceramic collar, draped coat and the narrow feet of a window dummy.
	pipe(n,p+Vector3.UP*.067,.51,.089,BRASS)
	pipe(n,p+Vector3.UP*.551,.044,1.021,STEEL)
	oval(n,p+Vector3.UP*1.436,Vector3(.52,.89,.307),col,.49,Vector3(.0,facing,.0))
	oval(n,p+Vector3.UP*1.977,Vector3(.166,.269,.141),DUST,.523)
	pipe(n,p+Vector3.UP*2.132,.123,.071,BRASS)
	for f:float in [-1.,1.]:
		rod(n,p+Vector3(.21*f,1.719,.0).rotated(Vector3.UP,facing),p+Vector3(.354*f,1.097,.031).rotated(Vector3.UP,facing),.177,col,.476)
		panel(n,p+Vector3(.091*f,1.668,.135).rotated(Vector3.UP,facing),Vector3(.107,.319,.038),LINEN,.52,Vector3(.0,facing,-f*.339))
	for k in 4:oval(n,p+Vector3(.0,1.536-k*.091,.155).rotated(Vector3.UP,facing),Vector3.ONE*.031,BRASS,GOLD)
	gowns+=1
func pendant(n:Node3D,p:Vector3,d:float,grade:float=WARM)->void:
	var f:=maxf(.08,3.91-p.y-d*.58)
	pipe(n,Vector3(p.x,p.y+d*.56+f*.5,p.z),.016,f,BROWN)
	oval(n,p,Vector3(d,d*1.196,d),WAX,grade)
	for z:float in [-1.,1.]:
		pipe(n,p+Vector3.UP*d*.55*z,d*.498,.087,BRASS)
	for y in 3:pipe(n,p+Vector3.UP*d*(y-1)*.271,d*(1.018 if y==1 else .915),.019,BROWN)
	cages+=1
func icon(n:Node3D,p:Vector3,chapter:int,which:=.0)->void:
	match chapter:
		0: big_clock(n,p+Vector3.UP*1.814,1.385)
		1: shopcoat(n,p,Color("#962b2a"),which)
		2:
			pendant(n,p+Vector3.UP*1.998,.672)
			pendant(n,p+Vector3(.553,2.588,.0),.312,CLEAR)
			pendant(n,p+Vector3(-.546,2.483,.0),.298,WHITE)
func trackman()->void:
	var n:=joint(site,"Porter",Vector3.ZERO)
	var coat:=Color("#0c1518")
	oval(n,Vector3(.0,2.046,.0),Vector3(.334,.491,.365),DEEP,.264)
	pipe(n,Vector3(.0,2.212,.0),.419,.044,coat,Vector3.ZERO,.266)
	oval(n,Vector3(.0,1.495,.0),Vector3(.602,.921,.412),coat,.288)
	pipe(n,Vector3(.0,1.858,.0),.321,.111,BRICK,Vector3.ZERO,.49)
	for side in 2:
		var k:=side*2.-1.
		var limb:=joint(n,"Step"+str(side),Vector3(.0,1.137,.0))
		rod(limb,Vector3(k*.123,.0,.0),Vector3(k*.153,-1.026,.0),.221,coat,.267)
		panel(limb,Vector3(k*.154,-1.063,-.069),Vector3(.25,.117,.398),BROWN,.272)
		rod(limb,Vector3(k*.269,.572,.0),Vector3(k*.413,-.446,-.078),.154,DEEP,.262)
		oval(limb,Vector3(k*.413,-.479,-.072),Vector3(.114,.196,.117),DUST,.536)
		panel(n,Vector3(k*.17,1.642,-.184),Vector3(.067,.512,.021),BRICK,.94,Vector3(.0,.0,k*.362))
	oval(n,Vector3(.0,.032,.0),Vector3(1.34,.031,1.594),Color("#0f1110"),.414)
func ceramic()->void:
	# A visible helical spring is kept on a separate service tray throughout.
	var base:=Run.CAT
	var n:=joint(site,"Lucky",base)
	var milk:=Color("#f0dfbb")
	var red:=Color("#b43524")
	oval(n,Vector3(.0,-.245,.0),Vector3(.585,.743,.524),milk,SHINE)
	oval(n,Vector3(.0,.174,.0),Vector3(.679,.547,.559),milk,SHINE)
	for f:float in [-1.,1.]:
		oval(n,Vector3(f*.148,-.551,.128),Vector3(.218,.138,.265),milk,SHINE)
		oval(n,Vector3(f*.242,.374,.015),Vector3(.181,.362,.175),milk,SHINE,Vector3(.0,.0,-f*.337))
		oval(n,Vector3(f*.242,.405,.067),Vector3(.123,.234,.109),red,.868,Vector3(.0,.0,-f*.331))
		oval(n,Vector3(f*.108,.133,.262),Vector3(.047,.064,.03),DEEP,.416)
		oval(n,Vector3(f*.102,.146,.281),Vector3(.016,.019,.014),milk,WHITE)
		for j in 3:
			rod(n,Vector3(f*.128,.067-.019*j,.259),Vector3(f*.252,.091-.039*j,.193),.01,BROWN,.414)
	oval(n,Vector3(.0,.058,.277),Vector3(.064,.042,.044),red,SHINE)
	for f:float in [-1.,1.]:rod(n,Vector3(.0,.031,.281),Vector3(f*.049,.007,.266),.012,BROWN)
	pipe(n,Vector3(.0,-.036,.0),.566,.082,red,Vector3.ZERO,.879)
	oval(n,Vector3(.0,-.111,.285),Vector3.ONE*.102,BRASS,SHINE)
	oval(n,Vector3(-.242,-.247,.148),Vector3(.162,.326,.151),milk,SHINE)
	oval(n,Vector3(-.194,-.301,.261),Vector3(.164,.267,.074),OCHRE,.863)
	var paw:=joint(n,"Paw",Vector3(.254,-.224,.122))
	rod(paw,Vector3(.0,.0,.0),Vector3(.113,.433,.016),.157,milk,SHINE)
	oval(paw,Vector3(.114,.446,.029),Vector3(.208,.235,.204),milk,SHINE)
	oval(paw,Vector3(.114,.438,.129),Vector3(.087,.089,.033),red,.876)
	for j in 3:oval(paw,Vector3(.059+j*.052,.501,.119),Vector3(.031,.038,.034),red,.874)
	var tray:=base+Vector3(-1.067,-.49,.065)
	panel(site,tray,Vector3(1.031,.097,.72),STEEL,MAT)
	panel(site,tray+Vector3.UP*.052,Vector3(.991,.017,.671),Color("#50332c"),.238)
	var prior:=tray+Vector3(.0,.32,.0)
	for i in 74:
		var t:=i/73.
		var pt:=tray+Vector3(cos(t*TAU*3.7)*(.048+.232*t),.339+sin(t*TAU*3.7)*(.048+.232*t),.024)
		rod(site,prior,pt,.034,OCHRE,.868)
		prior=pt
	var hook:=prior+Vector3(-.271,.013,.0)
	rod(site,prior,hook,.036,OCHRE,.864)
	rod(site,hook,hook+Vector3.UP*.141,.037,OCHRE,.867)
	rod(site,hook+Vector3.UP*.141,hook+Vector3(.057,.141,.0),.035,OCHRE,.867)
	for side:float in [-1.,1.]:
		panel(site,tray+Vector3(side*.462,-.309,.479),Vector3(.074,.106,.099),BRASS,GOLD)
	plaque(site,tray+Vector3(.0,-.309,.557),Vector2(1.473,.367),"拆下的发条","REMOVED SPRING",.00512,.0,PEARL)
	var board:=joint(site,"Trade",base+Vector3(1.065,-.108,.0))
	for f:float in [-1.,1.]:
		panel(site,board.position+Vector3(.604*f,-.188,.0),Vector3(.029,.699,.031),BRASS)
		pipe(site,board.position+Vector3(.589*f,.0,.0),.052,.164,BRASS,HOR)
	panel(board,Vector3.ZERO,Vector3(1.094,.418,.051),DEEP,.344)
	label3(board,Vector3(.0,.0,.034),"打 烊","CLOSED",.006,.0,LINEN)
	var rolled:=label3(board,Vector3(.0,.0,-.034),"欢迎光临","OPEN",.00498,PI,WAX)
	rolled.rotation.z=PI
