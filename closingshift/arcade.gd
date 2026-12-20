extends "res://closingshift/counter.gd"
## The long concourse is broken into culling cells, not one 161m multimesh.
const SIGNS:=[["钟 表 修 理","WATCHES"],["量 体 裁 衣","TAILOR"],["灯 具 专 柜","LAMPS"]]
const PAINT:=[Color("#764b35"),Color("#6b3740"),Color("#225561")]
const LIT:=[Color("#ffd29a"),Color("#b4d8dc"),Color("#fbd19f")]
var cells:=0
func floorbay(a:float,b:float)->Node3D:
	var n:=part(site,Vector3.ZERO)
	n.name="StockRoom"+str(cells)
	cells+=1
	var length:=b-a
	var z:=-(a+b)*.5
	panel(n,Vector3(0.,-.183,z),Vector3(10.99,.366,length),Color("#7f8076"),.108)
	var step:=ceili(length/5.68)
	# 3mm each way: GodotPhysics3D must see the same top along every float32 seam.
	for k in step:
		for x:float in [-2.74,2.74]:
			solid(site,Vector3(x,-.183,-a-length*(k+.5)/step),Vector3(5.48,.366,length/step+.006))
	panel(n,Vector3(.0,4.037,z),Vector3(11.16,.241,length),Color("#666c66"),.298)
	for side:float in [-1.,1.]:
		var x:=side*5.437
		var p:=Vector3(x,1.99,z)
		panel(n,p,Vector3(.28,4.,length),ENAMEL,.343)
		solid(site,p-Vector3.RIGHT*side*.266,Vector3(.474,4.,length))
		for y:float in [.11,.234,.994,2.888,3.632]:
			panel(n,Vector3(x-side*.338,y,z),Vector3(.256,.075,length),RUSSET if y<1. else DUST,.376)
		for k in 3:
			var pt:=Vector3(side*(4.284+.158*k),3.677,z)
			pipe(n,pt,.081,length,OCHRE if k==1 else DEEP,ZED)
		for f:float in [-1.,1.]:panel(n,Vector3(x-side*.408+f*.076,.005,z),Vector3(.031,.008,length),DUST,.513)
	return n
func front(n:Node3D,p:Vector3,layer:int,cell:int,side:float)->void:
	var facing:=-side*HALF
	var inner:=Vector3.LEFT*side
	var tint:Color=PAINT[layer]
	# Eighties enamel shop fascia and inset shutter doors. Deeper window bays
	# retain raised glass beads and three non-transparent silhouettes.
	panel(n,p+Vector3.UP*1.645,Vector3(.087,2.61,4.77),INK,.231)
	panel(n,p+Vector3.UP*2.909+inner*.061,Vector3(.143,.527,4.855),tint,.889)
	for y:float in [.217,.748,2.614,3.207]:
		panel(n,p+Vector3.UP*y+inner*.105,Vector3(.157,.057,4.826),BRASS)
	var stall:=(cell+int(side>0.)+layer)%3
	if stall==1:
		label3(n,p+Vector3.UP*2.895+inner*.162,SIGNS[layer][0],SIGNS[layer][1],.00651,facing,PEARL)
		for j in 3:
			var center:=p+Vector3(.0,.0,1.431*(j-1))
			panel(n,center+inner*.087+Vector3.UP*1.662,Vector3(.036,1.822,1.369),tint,.412)
			if layer==0:big_clock(n,center+inner*.273+Vector3.UP*1.673,.831)
			elif layer==1:shopcoat(n,center+inner*.209+Vector3.UP*.266,BRICK if j==2 else OCHRE,facing)
			else:pendant(n,center+inner*.205+Vector3.UP*(1.67+j*.212),.299+.101*j)
		solid(site,p+inner*.26+Vector3.UP*1.36,Vector3(.55,2.72,4.8))
		panel(n,p+inner*.251+Vector3.UP*.484,Vector3(.53,.928,4.748),tint,.328)
		panel(n,p+inner*.281+Vector3.UP*.975,Vector3(.576,.099,4.767),BRASS,GOLD)
		panel(n,p+inner*.268+Vector3.UP*2.457,Vector3(.557,.164,4.773),ENAMEL)
		panel(n,p+inner*.303+Vector3.UP*2.414,Vector3(.429,.062,4.469),WAX,WARM)
		for k in 4:panel(n,p+inner*.478+Vector3(0.,1.723,(k-1.5)*1.545),Vector3(.095,1.592,.051),BROWN)
	else:
		panel(n,p+inner*.062+Vector3.UP*1.425,Vector3(.125,2.381,4.637),STEEL if stall else CLAY,.213)
		for k in 3:
			panel(n,p+inner*.122+Vector3(.0,1.424,(k-1)*1.582),Vector3(.078,2.391,.063),BRASS,.354)
		for k in 10:
			panel(n,p+inner*.126+Vector3(.0,.313+k*.241,.0),Vector3(.036,.024,4.693),METAL if k%3 else BRASS,.346)
		for k in 3:panel(n,p+inner*.125+Vector3(.0,2.92,(k-1)*1.347),Vector3(.059,.083,1.157),LINEN,.846)
		if cell%2==0:
			var d:=p+inner*.163+Vector3(.0,1.686,.852)
			panel(n,d,Vector3(.023,.552,.412),LINEN,.864,Vector3(.179,.0,.0))
			for i in 5:panel(n,d+inner*.016+Vector3(.0,.136-.049*i,.023),Vector3(.009,.019,.214+.027*(i%3)),RUSSET,MAT,Vector3(.132,.0,.0))
	for j:float in [-1.,1.]:
		var bar:=p+Vector3(.0,1.95,j*2.398)
		panel(n,bar+inner*.11,Vector3(.27,3.937,.189),LINEN,.17)
		panel(n,bar+inner*.127-Vector3.UP*1.362,Vector3(.283,1.226,.207),ENAMEL,.17)
		panel(n,bar+inner*.135+Vector3.UP*.932,Vector3(.293,.418,.228),tint,.318)
		pipe(n,bar+inner*.235,.034,3.51,BRASS)
func island(n:Node3D,l:int,j:int)->void:
	var i:=1+3*l+j
	var lane:=Run.lane(i)
	var s:=Run.line(i)
	var face:=Vector3(.0,.0,-s+2.822)
	var post_len:=5.75 if i!=5 else 9.654
	if i==5:face.z+=2.283
	var spine:=face+Vector3(.0,1.921,-post_len*.5)
	solid(site,spine,Vector3(.415,3.856,post_len))
	panel(n,spine,Vector3(.401,3.856,post_len),Color("#485251"),.221)
	for sign_x:float in [-1.,1.]:
		var side:=spine+Vector3.RIGHT*sign_x*.21
		panel(n,side+Vector3.DOWN*.32,Vector3(.034,1.918,post_len),PAINT[l],.323)
		for y:float in [.087,.297,1.399,2.743]:
			panel(n,Vector3(side.x,y,side.z),Vector3(.055,.069,post_len),BRASS)
	var feature:=face+Vector3.BACK*.577
	var title:=str(l+1)+"－"+str(j+1)
	var labelpos:=face+Vector3(.0,2.786,.946)
	plaque(n,labelpos,Vector2(2.054,.436),SIGNS[l][0],SIGNS[l][1],.00559,.0,PEARL)
	label3(n,face+Vector3(.0,3.412,.359),title,"",.0078,.0,OCHRE)
	solid(site,face+Vector3(.0,1.634,.439),Vector3(1.976,3.281,1.125))
	panel(n,face+Vector3(.0,1.463,.107),Vector3(1.936,2.889,.252),PAINT[l],.431)
	for sign_x:float in [-1.,1.]:
		panel(n,feature+Vector3(sign_x*.914,1.485,.0),Vector3(.093,2.972,.863),BRASS,.342)
	panel(n,feature+Vector3.UP*2.56,Vector3(1.938,.075,.795),WAX,WARM if l!=2 else CLEAR)
	panel(n,feature+Vector3.UP*.293,Vector3(1.966,.586,.92),DEEP,.354)
	panel(n,feature+Vector3.UP*.596,Vector3(1.956,.032,.926),BRASS)
	icon(n,feature+Vector3.UP*(.333 if l==1 else -.137),l)
	for y:float in [.079,.493]:
		panel(n,feature+Vector3(0.,y,.473),Vector3(1.918,.052,.024),LINEN,.59)
	# The dummy shortcut is deep enough to enter and see the grille block.
	if i==5:
		var x:=lane
		# Two uprights and weighted feet are inside the same physical stop.
		for side:float in [-1.,1.]:
			var base:=Vector3(x+side*1.008,.0,-s+.321)
			panel(n,base+Vector3.UP*1.207,Vector3(.118,2.414,.093),STEEL,.341)
			panel(n,base+Vector3.UP*.064,Vector3(.207,.128,.14),INK,.356)
			for mark:float in [.205,.341,1.147,2.122]:
				panel(n,base+Vector3.UP*mark,Vector3(.132,.067,.112),BRASS,.864)
			for mark:float in [1.381,1.885]:
				pipe(n,base+Vector3(.0,mark,.127),.077,.025,BRASS,ZED,.55)
		for j0 in 2:
			var d:=Vector3(x,1.381+j0*.504,-s+.372)
			panel(n,d,Vector3(2.226,.275,.092),INK,.369)
			for k in 12:panel(n,d+Vector3((k-5.5)*.173,.0,.059),Vector3(.079,.209,.025),OCHRE,.879,Vector3(.0,.0,-.35))
		plaque(n,Vector3(x,2.337,-s+.415),Vector2(2.312,.406),"库房　／　不通","STOCK / NO EXIT",.0054)
		solid(site,Vector3(x,1.25,-s+.335),Vector3(2.23,2.491,.144))
	var safe:=-lane
	var safeat:=Vector3(safe,3.489,-s+.022)
	panel(n,safeat,Vector3(4.636,.578,.337),PAINT[l],.344)
	for y:float in [-.232,.243]:
		panel(n,safeat+Vector3(.0,y,.179),Vector3(4.476,.042,.055),BRASS,.876)
	label3(n,safeat+Vector3(.0,.0,.199),"职 工 道","STAFF",.00645,.0,LINEN)
	for f:float in [-1.,1.]:
		var support:=Vector3(safe+f*2.242,1.611,-s)
		solid(site,support,Vector3(.109,3.21,.241))
		panel(n,support,Vector3(.109,3.21,.241),ENAMEL,.427)
		for y:float in [1.421,1.577]:
			panel(n,Vector3(support.x,y,support.z+.139),Vector3(.116,.066,.034),PEARL,.873)
	# A small unlit steel sill under the pass-through. No through-wall arrow.
	panel(n,Vector3(safe,.005,-s),Vector3(4.434,.007,.099),METAL,.41)
func throat(n:Node3D,s:float)->void:
	for side:float in [-1.,1.]:
		var pos:=Vector3(4.209*side,1.964,-s)
		solid(site,pos,Vector3(1.52,3.923,.931))
		panel(n,pos,Vector3(1.519,3.923,.944),ENAMEL,.168)
		for y:float in [.116,1.215,3.502]:
			panel(n,Vector3(pos.x,y,pos.z),Vector3(1.529,.099,.966),BRASS,.551)
		for k in 4:panel(n,pos+Vector3(.0,.26-.137*k,.489),Vector3(.813,.047,.026),DEEP,.264)
func segment(l:int)->void:
	var s:float=Run.BEGIN[l]
	var n:=floorbay(s-4.,s+42.)
	for j in 9:
		for f:float in [-1.,1.]:
			front(n,Vector3(f*5.038,.0,-s-j*4.988+.761),l,j,f)
		var beam:=Vector3(.0,3.871,-s-j*4.988+.761)
		panel(n,beam,Vector3(10.392,.113,.174),BRASS,.364)
		strip(n,beam+Vector3(.0,-.398,.871),2.42,WHITE if j%3!=2 else .338)
		for f:float in [-1.,1.]:
			panel(n,beam+Vector3(f*3.575,-.124,.0),Vector3(.137,.225,.881),INK,.365)
	for j in 2:
		island(n,l,j)
		gate(1+l*3+j)
	throat(n,s+39.)
	gate(3*l+3)
	for k in 3:
		var p:=Vector3(0.,.008,-s+.044+k*.097)
		panel(n,p,Vector3(8.371,.012,.062),BRICK,.874)
	plaque(n,Vector3(.0,3.296,-s+.243),Vector2(4.264,.633),["一　钟 表 廊","二　裁 缝 街","三　灯 市 口"][l],["I   CLOCK ARCADE","II   TAILORS","III   LANTERN ROW"][l],.0083,.0,PEARL)
	for x:float in [-2.376,2.376]:
		for j in 3:panel(n,Vector3(x+j*.097,3.268,-s+.362),Vector3(.046,.404,.099),RED,.94)
	for i in 5:
		var point:=Vector3((1.028 if i%2==0 else -.994),3.163,-s-float([.0,8.431,18.515,28.529,38.591][i]))
		light(point,1.247 if i!=4 else 1.486,7.461,LIT[l] if i%2==0 else Color("#bfd3c4"))
func demo()->void:
	var n:=floorbay(-6.,9.)
	block(site,Vector3(.0,1.926,5.816),Vector3(10.732,4.,.276),ENAMEL,.231)
	throat(n,5.)
	gate(0)
	for f:float in [-1.,1.]:
		for j in 3:front(n,Vector3(f*5.038,.0,3.5-j*4.82),0,j,f)
	plaque(n,Vector3(.0,3.208,-1.339),Vector2(5.782,.655),"岭 川 市　／　地 下 商 场","LINGCHUAN UNDERGROUND MALL",.00791)
	label3(n,Vector3(-3.385,3.147,-1.23),"23:57","",.00621,.0,PEARL)
	for x:float in [-4.272,4.272]:
		plaque(n,Vector3(x,2.628,-4.354),Vector2(1.29,.738),"黄灯落闸\n避开卷门","AMBER\nSHUTS",.00533,.0,WAX)
		plaque(n,Vector3(x,1.427,-4.354),Vector2(1.29,.738),"双白线后\n可以暂歇","REST PAST\nTWIN BARS",.00468,.0,COOL)
	strip(n,Vector3(0,3.419,2.359),2.78,WHITE)
	strip(n,Vector3(0,3.43,-6.746),3.38,WARM)
	light(Vector3(.0,3.189,2.154),1.114,7.8,Color("#b3d4cf"))
	light(Vector3(.0,3.178,-5.761),1.358,8.678,Color("#ffd9a6"))
func finish_window()->void:
	var n:=floorbay(147.,158.)
	var s:=Run.CAT
	# Actual cabinet, brass return tray and a clear right-hand service passage.
	block(site,Vector3(-1.646,1.993,-152.673),Vector3(6.381,4.,.35),ENAMEL,.256)
	block(site,Vector3(-1.662,.481,-151.984),Vector3(6.134,1.001,1.278),BROWN,.314)
	panel(n,Vector3(-1.667,1.01,-151.984),Vector3(6.148,.041,1.302),PEARL,.373)
	panel(n,s+Vector3(0.,.29,-.523),Vector3(3.724,1.95,.062),Color("#431e24"),.328)
	for k in 41:panel(n,s+Vector3((k-20)*.084,.29,-.468),Vector3(.03,1.917,.067),Color("#682d26"),.365)
	for side:float in [-1.,1.]:
		var x:=s.x+side*1.855
		block(site,Vector3(x,2.133,-151.571),Vector3(.106,2.263,.109),BRASS,.535)
		for j in 3:panel(n,Vector3(x,1.225+j*.18,-151.571),Vector3(.171,.042,.176),WAX,.869)
		pendant(n,Vector3(x-side*.048,2.455,-151.995),.287)
	plaque(n,Vector3(s.x,2.827,-151.516),Vector2(3.782,.593),"旧 件 寄 修　／　未 领","UNCLAIMED REPAIRS",.00692,.0,WAX)
	panel(n,Vector3(s.x,2.548,-151.66),Vector3(3.481,.097,.232),WAX,WARM)
	block(site,Vector3(1.552,1.974,-154.52),Vector3(.204,3.918,6.847),STEEL,.163)
	block(site,Vector3(.0,1.947,-157.823),Vector3(10.448,3.923,.29),ENAMEL,.165)
	var x:=3.197
	for f:float in [-1.,1.]:
		block(site,Vector3(x+f*1.418,1.528,-151.245),Vector3(.178,3.054,.287),DEEP,.48)
		panel(n,Vector3(x+f*1.418,1.535,-151.074),Vector3(.098,2.958,.052),COOL,CLEAR)
	plaque(n,Vector3(x,3.036,-151.21),Vector2(3.012,.553),"夜 班 交 接","NIGHT HANDOVER",.00722)
	plaque(n,Vector3(x,1.742,-157.576),Vector2(2.348,.47),"总 务 处","SERVICE",.00651)
	for j in 3:panel(n,Vector3(x,.006,-155.365-j*.192),Vector3(2.744,.01,.064),LINEN,.896)
	light(Vector3(-.46,3.147,-149.665),1.419,7.533,Color("#ffd89e"))
	light(Vector3(x,3.197,-154.612),1.231,6.275,Color("#acdac8"))
	strip(n,Vector3(x,3.482,-154.63),2.386,WHITE)
	ceramic()
func layout()->void:
	globe.radius=.5
	globe.height=1.
	globe.radial_segments=12
	globe.rings=6
	demo()
	for l in 3:segment(l)
	finish_window()
	trackman()
