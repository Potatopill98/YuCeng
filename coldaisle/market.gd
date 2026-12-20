extends "res://coldaisle/cartworks.gd"
## Back of a Lingchuan grocery after the shutters close. Used by stamp.gd only.
const TIN:=Color("#596f79")
const WASH:=Color("#6a7b7e")
const VELLUM:=Color("#dcc69a")
const FROST:=Color("#49677a")
const FOAM:=Color("#e1e3d5")
const TILE:=Color("#596068")
const RIND:=Color("#995022")
const OVEN:=Color("#ca7e3f")
const BASKET:=Color("#a74825")
const GLOW:=Color("#c1effd")
var bakery_count:=0
var bottles:=0
var chillers:=0
var sign_count:=0

func cold(hall:Node3D,side:float,z:float,j:int)->void:
	var axis:=Vector3(-side,.0,.0)
	var p:=Vector3(side*2.827,.0,z)
	var dark:=j%7==2
	chillers+=1
	panel(hall,p+Vector3.UP*1.314,Vector3(.552,2.651,1.492),STEEL,.42)
	panel(hall,p+axis*.292+Vector3.UP*1.382,Vector3(.09,2.032,1.397),DARK if dark else FROST,.34)
	for y in [.084,.261,.355,2.438,2.617]:
		panel(hall,p+axis*.332+Vector3.UP*y,Vector3(.077,.061,1.457),WIRE,.522)
	for k in 4:
		var lip:=p+axis*.343+Vector3.UP*(.665+k*.434)
		panel(hall,lip,Vector3(.052,.036,1.371),WASH,.534)
		panel(hall,lip+Vector3.BACK*.23,Vector3(.061,.054,.161),VELLUM,.77)
		if dark or (j+k)%3==1:continue
		for a in range(3+(j+k)%4):
			var jug:=lip+Vector3.BACK*(-.518+a*.159+.102*((k+j)%3))+Vector3.UP*.146
			if (a+k+j)%5==1:continue
			var tint:Color=[FOAM,LEAF,WHITE,TEAL][(j+k)%4]
			panel(hall,jug,Vector3(.063,.249,.123),tint,.372)
			panel(hall,jug+Vector3.UP*.136,Vector3(.074,.047,.106),tint,.36,Vector3(.34,0.,.0))
			panel(hall,jug+Vector3.UP*.01+axis*.026,Vector3(.031,.091,.079),CLIP if k%3==0 else LEAF,.376)
			bottles+=1
	for d in [-.691,.0,.691]:
		var post:=p+axis*.387+Vector3(.0,1.393,d)
		panel(hall,post,Vector3(.081,2.08,.058),ALU,.499)
		panel(hall,post+axis*.043,Vector3(.02,2.074,.024),TEAL,.475)
	for d in [-.071,.071]:
		var handle:=p+axis*.496+Vector3(.0,1.359,d)
		pipe(hall,handle,.037,.703,ALU)
		for h in [-.351,.351]:pipe(hall,handle+Vector3.UP*h-axis*.06,.033,.148,WIRE,FZ)
	for n in 5:panel(hall,p+axis*.363+Vector3.UP*(.104+.033*n),Vector3(.048,.022,1.171),DARK,.252)
	panel(hall,p+axis*.366+Vector3.UP*2.515,Vector3(.036,.068,1.321),INK if dark else GLOW,.267 if dark else .975)
	panel(hall,p+axis*.316+Vector3.UP*2.894,Vector3(.08,.437,1.496),DARK if dark else TEAL,.396)
	for n in 3:
		var flake:=p+axis*.371+Vector3(.0,2.89,.0)
		panel(hall,flake,Vector3(.031,.028,.262),STEEL if dark else WHITE,.79,Vector3(n*PI/3.,.0,.0))
	if not dark and j%3==1:
		lamp(hall,p+axis*.912+Vector3.UP*1.811,.984,3.632,BLUE)

func tray(hall:Node3D,side:float,z:float,y:float,id:int,has_bread:bool)->void:
	var p:=Vector3(side*2.944,y,z)
	var col:Color=[BASKET,RIND,OVEN,LEAF,TEAL][id%5]
	panel(hall,p+Vector3.UP*.016,Vector3(.705,.033,1.279),col,.697)
	for d in [-1.,1.]:
		var edge:=p+Vector3(.336*d,.0,.0)
		for h in [.068,.153,.248]:
			panel(hall,edge+Vector3.UP*h,Vector3(.043,.049,1.276),col,.761)
			panel(hall,p+Vector3(.0,h,.623*d),Vector3(.706,.045,.047),col,.741)
		for j in 10:
			if j in [4,5]:continue
			panel(hall,edge+Vector3(.0,.131,-.599+j*.133),Vector3(.051,.232,.031),col,.73)
		if d==-side:
			panel(hall,edge+Vector3(d*.035,.112,.395),Vector3(.027,.119,.223),VELLUM,.766)
			for j in 4:panel(hall,edge+Vector3(d*.061,.115,.34+j*.034),Vector3(.009,.074,.016),INK,.39)
	if has_bread:
		for j in range(3+(id%3)):
			var bread:=p+Vector3(.0,.138+.024*(j%2),-.482+j*.182)
			var tilt:=Vector3(.0,.021*(j%4),HALF-.05*(j%3))
			var h:=.433+.021*(j%4)
			pipe(hall,bread,.172,h,OAT,tilt,.666)
			for d in [-1.,1.]:
				pipe(hall,bread+Vector3(h*.513*d,.0,.0),.141,.055,OVEN,tilt,.676)
			for n in 3:
				rod(hall,bread+Vector3(-.161+.123*n,.059,-.062),bread+Vector3(-.102+.123*n,.091,.039),.019,VELLUM,.677)
			bakery_count+=1

func bakery(hall:Node3D,side:float,z:float,k:int)->void:
	var p:=Vector3(side*3.09,.0,z)
	panel(hall,p+Vector3.UP*1.445,Vector3(.13,2.876,1.486),STRAP,.633)
	for d in [-.728,.728]:
		var leg:=p+Vector3(-side*.523,1.307,d)
		panel(hall,leg,Vector3(.078,2.759,.077),ALU,.533)
		for j in 4:panel(hall,leg+Vector3(.0,-.601+.556*j,.0),Vector3(.084,.054,.083),STEEL,.541)
	for i in 4:
		var y:=.19+i*.59
		var shelf:=p+Vector3(-side*.127,y-.072,.0)
		panel(hall,shelf,Vector3(.879,.085,1.474),WIRE,.516)
		panel(hall,shelf-Vector3.RIGHT*side*.457,Vector3(.032,.072,1.386),GOLD,.874)
		if (i+k)%6!=4:tray(hall,side,z,y,k*4+i,(k+i)%4 in [0,1] and i!=0)
		if (k+i)%4 in [1,2]:panel(hall,shelf-Vector3.RIGHT*side*.216-Vector3.UP*.05,Vector3(.038,.034,1.295),CREAM,.958)
	panel(hall,p+Vector3(-side*.254,2.467,0.),Vector3(.842,.133,1.478),STRAP,.644)
	panel(hall,p+Vector3(-side*.45,2.327,0.),Vector3(.103,.112,1.382),CREAM,.953)
	for k2 in 8:
		var y:=2.57+.14*(k2%2)
		panel(hall,p+Vector3(-side*.428,y,-.647+.172*k2),Vector3(.422,.622,.165),BASKET if k%2 else TEAL,.68)
		panel(hall,p+Vector3(-side*.647,y+.121,-.647+.172*k2),Vector3(.026,.09,.147),OAT if k%2 else VELLUM,.663)
	if k%3==1:lamp(hall,p+Vector3(-side*.798,1.716,0.),1.548,3.851,Color("#ffad63"))

func returns(hall:Node3D,side:float,z:float,id:int)->void:
	# Behind the lane: battered return bins and dormant till keyboards.
	var p:=Vector3(side*2.988,.0,z)
	panel(hall,p+Vector3.UP*.485,Vector3(1.081,.97,1.492),STEEL,.414)
	for h in [.077,.952,1.005]:panel(hall,p+Vector3.UP*h,Vector3(1.142,.071,1.523),ALU,.54)
	var till:=p+Vector3(-side*.131,1.128,.132)
	panel(hall,till,Vector3(.626,.164,.522),FOAM,.71)
	panel(hall,till+Vector3.UP*.11,Vector3(.533,.068,.445),INK,.742)
	for j in 4:
		for k in 5:
			panel(hall,till+Vector3(-.166+k*.084,.157,-.155+j*.082),Vector3(.071,.041,.068),CLIP if j==3 and k==2 else MILK,.702)
	pipe(hall,till+Vector3(.046,.354,-.451),.067,.862,WIRE)
	panel(hall,till+Vector3(.046,.728,-.451),Vector3(.618,.289,.113),INK,.666)
	panel(hall,till+Vector3(.046,.721,-.386),Vector3(.547,.209,.044),DARK,.345)
	if id%3==1:
		for j in 7:
			panel(hall,till+Vector3(-.176+j*.069,.731,-.36),Vector3(.043,.021,.011),BLUE,.983)
	for k in 7:
		panel(hall,p+Vector3(-side*.549,.199+k*.095,.0),Vector3(.017,.037,1.301),TEAL,.252)

func lane(i:int)->void:
	var start:float=R.BACK[i]-.427
	var end:float=R.SEAM[i][-1]+1.16
	var x:float=R.PAD[i]
	var mid:=-(start+end)*.5
	# Only the faulty caster matters, but the whole four-wheel push fits the mat.
	panel(site,Vector3(x,.006,mid),Vector3(2.*(R.TRACK_HALF+R.HUB),.012,end-start),Color("#657272"),.227)
	# Light felt carries the defective wheel. The darker left underlay is
	# merely the matching support under the opposite bearing.
	panel(site,Vector3(x+R.HUB,.013,mid),Vector3(2.*R.TRACK_HALF,.006,end-start),Color("#a5aba4"),.226)
	for side in [-1.,1.]:
		panel(site,Vector3(x+side*.836,.021,mid),Vector3(.067,.011,end-start),WHITE,.882)
	for i2 in range(1,25):
		var z:=lerpf(-start,-end,i2/25.)
		for d in [-1.,1.]:
			panel(site,Vector3(x+d*.757,.021,z),Vector3(.11,.012,.039),INK,.236)
	for s in R.SEAM[i]:
		var z:float=-s
		panel(site,Vector3(.0,.003,z),Vector3(5.05,.006,.125),DARK,.155)
		for d in [-.056,.056]:
			panel(site,Vector3(.0,.004,z+d),Vector3(5.074,.008,.022),ALU,.503)
		for k in 17:
			var ax:=-2.368+k*.297
			if absf(ax-x)<.876:continue
			panel(site,Vector3(ax,.008,z),Vector3(.21,.009,.069),TIN,.534)
		for direction in [-1.,1.]:
			var u:float=direction*2.404
			panel(site,Vector3(u,.027,z),Vector3(.19,.054,.145),GOLD,.88)
	var back:float=-R.BACK[i]
	for d in [-.046,.046]:panel(site,Vector3(.0,.02,back+d),Vector3(4.86,.011,.043),GOLD,.88)
	for k in 14:panel(site,Vector3(-2.21+.339*k,.023,back-.13),Vector3(.124,.012,.114),GOLD,.89,Vector3(0.,-.393,.0))

func layout()->void:
	tube_mesh.radial_segments=12
	slab(.0,-14.849,8.61,41.375,TILE)
	panel(site,Vector3(.0,4.136,-14.846),Vector3(8.719,.254,41.367),DARK,.195)
	block(site,Vector3(.0,2.,5.529),Vector3(8.731,4.214,.328),TEAL,.414)
	for s:float in [-1.,1.]:
		for y in [.07,.327,2.829,3.721]:
			panel(site,Vector3(.0,y,5.323),Vector3(8.654,.06,.08),WIRE,.481)
		block(site,Vector3(4.231*s,2.,-12.887),Vector3(.241,4.209,37.021),TEAL,.443)
		solid(site,Vector3(s*3.47,1.72,-12.928),Vector3(2.212,3.44,36.88))
		# Steel crash rail already defines the retail bay, so one continuous collider.
		for h in [.089,.322]:
			panel(site,Vector3(s*2.402,h,-12.688),Vector3(.075,.089,36.276),WIRE,.513)
		for i in 23:
			var mount:=Vector3(2.41*s,.182,5.3-i*1.612)
			panel(site,mount,Vector3(.084,.366,.09),STEEL,.51)
			panel(site,mount+Vector3.UP*.185,Vector3(.081,.054,.088),GOLD,.788)
		for d in [.0,.231]:
			pipe(site,Vector3((1.84+d)*s,3.751,-12.77),.107,36.081,TIN if d==.0 else LEAF,FX)
	# Split detailed side rows at the two actual gates. A turned camera or an
	# empty segment can leave the frustum as a unit, never a per-prop loop.
	for section in 3:
		var racks:=part(site,Vector3.ZERO)
		var n:int=[10,7,6][section]
		var z0:float=[4.737,-11.532,-23.213][section]
		for i in n:
			var z:=z0-1.491*i
			for d:float in [-1.,1.]:
				if (section==0 and d<0. and i>=2) or section==1 and d>0. and i<=2:
					bakery(racks,d,z,i+section)
				elif (section==2 and d<0. and i>=2) or (section==0 and d<0. and i<2):
					returns(racks,d,z,i)
				else:cold(racks,d,z,section*7+i)
	for i in range(10):
		var z:=3.997-i*3.618
		var sx:float=[.0,-.79,.441,.0,1.298,-.892,.576,.0,.361,-.628][i]
		var c:=BLUE if i not in [1,8] else Color("#ffd8a6")
		for h in [3.673,3.791]:panel(site,Vector3(.0,h,z),Vector3(8.356,.07,.166),TIN,.535)
		if i not in [2,7]:
			housing(Vector3(sx,3.189,z),1.916,c,2.206,6.649)
		else:
			housing(Vector3(sx,3.189,z),1.916,TIN,.0,1.01)
			lamp(site,Vector3(-sx,2.83,z),.427,4.668,BLUE)
		for flip in [-1.,1.]:
			var tap:=Vector3(flip*2.259,3.58,z)
			pipe(site,tap,.107,.796,ALU)
			for h in [-.023,.037]:pipe(site,tap+Vector3.UP*h,.149,.042,INK)
	plaque(site,Vector3(.0,2.77,5.166),Vector2(3.539,.457),"岭川副食　收货口","LINGCHUAN GOODS IN",.0066,PI)
	plaque(site,Vector3(-.927,2.648,-2.282),Vector2(2.264,.402),"灰垫　消音","QUIET MAT",.00688)
	for x in [-1.76,-.093]:pipe(site,Vector3(x,3.421,-2.287),.019,1.208,WIRE)
	for i in 2:
		shutter(i)
		lane(i)
	panel(site,Vector3(.0,.002,-2.314),Vector3(4.78,.004,.062),ALU,.546)
	plaque(site,Vector3(2.398,1.546,-13.58),Vector2(1.735,.402),"慢推　请捏刹","SLOW / BRAKE",.00546,-1.485)
	for n in 5:
		var z:=-25.12-n*.362
		for d in [-1.,1.]:
			panel(site,Vector3(.0+d*(1.241-.064*n),.011,z),Vector3(.235,.022,.063),WHITE,.885,Vector3(.0,d*.552,.0))
	repair()
	trolley()
