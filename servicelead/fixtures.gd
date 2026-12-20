extends "res://staticload/fixtures.gd"
## Offline only. One hard shell, two rollers, one hinged cradle, one moving lamp.
const C:=preload("res://servicelead/level.gd")
const AZ:=Vector3(PI*.5,.0,.0)
const AX:=Vector3(.0,.0,PI*.5)
const STEAM:=Color("#486763")
const IVORY:=Color("#ebddb6")
const TIN:=Color("#9ca499")
const SEAL:=Color("#dc692d")
const LEATHER:=Color("#422921")
const PITCH:=Color("#191e20")
const SLATE:=Color("#2b3739")
const ENAMEL:=Color("#223f3c")
const MAROON:=Color("#7e3027")
const LACQUER:=Color("#b84e33")
const BURNT:=Color("#864329")
const BRONZE:=Color("#b59154")
const COPPER:=Color("#a86344")
const PAPER:=Color("#ddca9f")
const BLUE:=Color("#9bb5b6")
const TWINE:=Color("#666451")
const HALO:=Color("#f4d898")
const FLUOR:=Color("#ade7d5")
var site:=StaticBody3D.new()
var pipes:Dictionary={}
var tube_mesh:=CylinderMesh.new()
var window_mesh:=QuadMesh.new()
var windows:Dictionary={}
var names:Array[String]=[]
var cylinders:=0
var glass_count:=0
var bulbs:=0
var ribs:=0

func start(parent:Node3D,grain:ImageTexture)->void:
	parent.add_child(site)
	prepare(grain)
	tube_mesh.radial_segments=36
	tube_mesh.rings=0
	tube_mesh.top_radius=.5
	tube_mesh.bottom_radius=.5
	tube_mesh.height=1.
	window_mesh.size=Vector2.ONE

func block(body:CollisionObject3D,p:Vector3,size:Vector3,c:Color,stock:=.8)->void:
	solid(body,p,size)
	panel(body,p,size,c,stock)

func pipe(body:Node3D,p:Vector3,d:float,h:float,c:Color,axis:=Vector3.ZERO,stock:=.55)->void:
	if not pipes.has(body):pipes[body]=[]
	c.a=stock
	pipes[body].append([Transform3D(Basis.from_euler(axis).scaled_local(Vector3(d,h,d)),p),c])
	cylinders+=1

func rod(body:Node3D,start_at:Vector3,end_at:Vector3,d:float,c:Color,stock:=.55)->void:
	if not pipes.has(body):pipes[body]=[]
	var along:=end_at-start_at
	c.a=stock
	var rot:=Basis(Quaternion(Vector3.UP,along.normalized()))
	pipes[body].append([Transform3D(rot.scaled_local(Vector3(d,along.length(),d)),(start_at+end_at)*.5),c])
	cylinders+=1

func joint(parent:Node3D,tag:String,at:Vector3,moving:=false)->Node3D:
	var piece:Node3D=motor(parent,at) if moving else part(parent,at)
	names.append(tag)
	piece.name=tag
	return piece

func pane(p:Vector3,w:float,h:float)->void:
	if not windows.has(site):windows[site]=[]
	windows[site].append([Transform3D(Basis.IDENTITY.scaled_local(Vector3(w,h,1.)),p),Color.WHITE])
	glass_count+=1

const H:=4.824
const MORTAR:=Color("#9d9c89")
const CERAMIC:=Color("#2e5653")
const SMALT:=Color("#1e323e")
const SEAM:=Color("#d0bc81")
const OIL:=Color("#242324")
const AMBER:=Color("#e49c36")
const STRAW:=Color("#ffe193")
const DEEP:=Color("#29393c")
const BRICK:=Color("#984433")
const WAX:=Color("#dd4630")
const GREEN:=Color("#7faa96")

func bulb(p:Vector3,w:float,tinted:bool,power:float,reach:float,hanging:=true)->void:
	# Two linear lamps in an old wire basket; no high-frequency blinking.
	panel(site,p,Vector3(w,.08,.372),STEAM,.36)
	panel(site,p+Vector3.DOWN*.046,Vector3(w-.038,.018,.34),TIN,.55)
	for sign0:float in [-1.,1.]:
		var peg:=p+Vector3.RIGHT*(sign0*(w*.5-.051))
		if hanging:rod(site,peg,Vector3(peg.x,H,peg.z),.021,PITCH,.43)
		panel(site,peg+Vector3.DOWN*.068,Vector3(.101,.195,.36),SMALT,.39)
		pipe(site,p+Vector3(.0,-.109,sign0*.081),.075,w-.143,(HALO if tinted else FLUOR) if power>.0 else TIN,AX,.997 if power>.0 else .48)
		pipe(site,p+Vector3(.0,-.181,sign0*.112),.017,w-.032,TIN,AX,.527)
	for k in 8:
		var q:=p+Vector3.RIGHT*(w*(k-3.5)/8.)
		pipe(site,q+Vector3.DOWN*.182,.014,.294,SLATE,AZ,.57)
	if power>.0:
		lamp(site,p+Vector3.DOWN*.341,power,reach,Color("#ffc285") if tinted else Color("#c0dbea"))
		bulbs+=1

func triangle(parent:Node3D,at:Vector3,s:float,c:Color)->void:
	var rim:=[Vector3(0,.54,0),Vector3(.58,-.387,0),Vector3(-.58,-.387,0)]
	for i in 3:
		rod(parent,at+rim[i]*s,at+rim[(i+1)%3]*s,s*.118,c,.961)
		pipe(parent,at+rim[i]*s,s*.121,s*.128,c,AZ,.961)

func lantern()->void:
	var body:=joint(site,"Lamp",C.REEL_AT)
	# Deliberately cold frosted core. A brass cage, insulator and grip,
	# not a second flashlight; its glass never changes colour on hand-in.
	pipe(body,Vector3.ZERO,.226,.288,Color("#829597"),Vector3.ZERO,.453)
	for j in 10:
		var a:=TAU*j/10.
		pipe(body,Vector3(cos(a)*.136,.0,sin(a)*.136),.014,.352,BRONZE,Vector3.ZERO,.556)
	for s:float in [-1.,1.]:
		pipe(body,Vector3.UP*s*.169,.316,.047,LEATHER,Vector3.ZERO,.403)
		pipe(body,Vector3.UP*s*.134,.301,.023,BRONZE)
		pipe(body,Vector3.UP*s*.205,.279,.044,LACQUER,Vector3.ZERO,.677)
		pipe(body,Vector3.UP*s*.234,.212,.02,SLATE)
		var peg:=Vector3(s*.122,.19,.0)
		rod(body,peg,peg+Vector3.UP*.159,.028,TIN)
		rod(body,peg+Vector3.UP*.151,Vector3(s*.068,.392,.0),.031,TIN)
		pipe(body,Vector3(s*.129,.196,.0),.037,.046,BRONZE,AX)
		var face:=Vector3(.0,-.039,.146*s)
		panel(body,face,Vector3(.176,.157,.025),PITCH,.413)
		triangle(body,face+Vector3.BACK*.02*s,.119,STRAW)
	pipe(body,Vector3.UP*.393,.054,.16,SLATE,AX)
	pipe(body,Vector3.UP*.398,.042,.146,LEATHER,AX)
	for i in 4:pipe(body,Vector3(-.055+i*.038,.394,.0),.058,.009,BRONZE,AX,.59)
	pipe(body,Vector3.DOWN*.274,.087,.059,OIL)
	# Fingers follow the same lamp, not the wall. Hide in shoulder view.
	var hand:=joint(body,"Glove",Vector3(-.074,.393,.0))
	var color0:=Color("#53402d")
	panel(hand,Vector3(-.084,.011,-.031),Vector3(.188,.091,.137),color0,.435,Vector3(.126,.0,.14))
	for k in 3:
		var a:=Vector3(-.064+.044*k,.052,-.055)
		rod(hand,a,a+Vector3(.009,-.019,.104),.046,color0,.437)
		rod(hand,a+Vector3(.009,-.019,.104),a+Vector3(.012,-.08,.097),.044,color0,.461)
	rod(hand,Vector3(-.118,.03,.026),Vector3(-.065,-.032,.062),.059,color0,.443)
	rod(hand,Vector3(-.123,.008,-.043),Vector3(-.291,-.137,.048),.119,color0,.432)
	var wrist:=Vector3(-.243,-.099,.018)
	var forearm:=Vector3(-1.394,-1.287,.538)
	rod(hand,wrist,forearm,.248,SMALT,.346)
	rod(hand,wrist.lerp(forearm,.027),wrist.lerp(forearm,.116),.258,LEATHER,.481)
	rod(hand,wrist.lerp(forearm,.053),wrist.lerp(forearm,.082),.267,TIN,.543)
	rod(hand,wrist.lerp(forearm,.107),wrist.lerp(forearm,.146),.271,AMBER,.659)
	rod(hand,wrist.lerp(forearm,.152),wrist.lerp(forearm,.679),.268,SMALT,.352)
	for k in 4:
		var q:=wrist.lerp(forearm,.164+.069*k)
		rod(hand,q,q+Vector3(-.017,-.016,.008),.271,DEEP,.473)
	# A short flexible pigtail is local to the belt lamp. It leaves the
	# view at the belt, below the guide's measured retractable lead.
	rod(hand,Vector3(.074,-.675,.0),Vector3(.092,-.789,.079),.049,STRAW,.951)
	rod(hand,Vector3(.092,-.789,.079),Vector3(.156,-.912,.164),.049,STRAW,.951)
	rod(hand,Vector3(.156,-.912,.164),Vector3(.281,-1.219,.27),.049,STRAW,.951)

func reel()->void:
	var p:=C.REEL_AT
	var face:=Vector3.FORWARD
	panel(site,p+Vector3.BACK*.48,Vector3(2.783,2.109,.252),SLATE,.327)
	pipe(site,p+Vector3.BACK*.39,2.016,.254,BRICK,AZ,.356)
	pipe(site,p+Vector3.BACK*.251,1.912,.046,BRONZE,AZ,.557)
	pipe(site,p+Vector3.BACK*.21,1.829,.069,PITCH,AZ,.445)
	for j in 8:
		pipe(site,p+Vector3.BACK*(.174-.009*j),1.734-.086*j,.019,AMBER if j%2 else SEAL,AZ,.632)
	for j in 12:
		var t:=j*TAU/12.
		var v:=Vector3(cos(t),sin(t),.0)
		var end:=p+v*.896+Vector3.BACK*.071
		rod(site,p+v*.494+Vector3.BACK*.075,end,.086,LACQUER,.421)
		pipe(site,end+face*.041,.068,.037,TIN,AZ,.547)
		pipe(site,end+face*.061,.034,.029,PITCH,AZ,.433)
	pipe(site,p+Vector3.BACK*.121,1.04,.118,BRICK,AZ,.389)
	pipe(site,p+Vector3.BACK*.069,.923,.056,TIN,AZ,.552)
	pipe(site,p+Vector3.BACK*.036,.848,.045,PITCH,AZ,.469)
	for s:float in [-1.,1.]:
		panel(site,p+Vector3(s*.224,-.104,-.082),Vector3(.062,.36,.269),BRONZE,.541)
		panel(site,p+Vector3(s*.224,-.048,-.226),Vector3(.054,.059,.019),STRAW,.954)
		var column:=p+Vector3(s*1.129,.0,.153)
		panel(site,column,Vector3(.175,2.164,.287),CERAMIC,.353)
		for j in 6:pipe(site,column+Vector3(.0,.866-.355*j,-.181),.053,.044,BRONZE,AZ)
	panel(site,p+Vector3(.0,-.311,-.097),Vector3(.579,.067,.294),TIN,.553)
	solid(site,Vector3(.0,1.53,11.533),Vector3(2.806,3.06,.726))
	footplate(1.)
	plaque(site,p+Vector3(.0,1.252,.194),Vector2(2.396,.314),"巡 检 灯　／　取 灯","INSPECTION  /  TAKE LAMP",.00476,PI)
	plaque(site,p+Vector3(.0,1.658,.185),Vector2(2.836,.316),"人 防 廊　　甲 乙 段","SHELTER  /  SECTORS A + B",.00483,PI)
	plaque(site,p+Vector3(-1.868,.317,.189),Vector2(.751,.536),"22.52 米","22.52 m",.00357,PI)
	bulb(Vector3(0.,3.203,10.062),2.36,true,1.071,4.28)
	lantern()

func specimen()->void:
	var p:=C.GLASS
	var base:=p+Vector3.DOWN*.237
	# Single sealed evidence case on a near-black felt backing.
	panel(site,base+Vector3.FORWARD*.173,Vector3(2.35,1.232,.276),LEATHER,.44)
	panel(site,base+Vector3.FORWARD*.054,Vector3(2.223,1.069,.063),SMALT,.349)
	panel(site,base+Vector3.FORWARD*.024,Vector3(2.137,.959,.018),Color("#112128"),.467)
	for s:float in [-1.,1.]:
		var at:=p+Vector3.RIGHT*(.878*s)
		pipe(site,at+Vector3.BACK*.013,.224,.049,PITCH,AZ,.455)
		pipe(site,at+Vector3.BACK*.038,.191,.039,BRONZE,AZ,.565)
		pipe(site,at+Vector3.BACK*.058,.157,.016,IVORY,AZ,.942)
		pipe(site,at+Vector3.BACK*.071,.11,.024,WAX,AZ,.93)
		panel(site,at+Vector3.BACK*.086,Vector3(.069,.018,.014),IVORY,.928,Vector3(.0,.0,.34))
		# Only these two caps are fixed. Leave black around each cap.
		panel(site,base+Vector3(s*1.118,.0,.066),Vector3(.104,1.158,.186),BRONZE,.555)
		panel(site,base+Vector3(.0,s*.538,.066),Vector3(2.24,.093,.186),COPPER,.519)
		for k in 4:pipe(site,base+Vector3(s*1.12,.393-.264*k,.168),.04,.034,TIN,AZ)
		for k in 13:
			var q:=base+Vector3(.078*(k+1)*s,-.421,.012)
			panel(site,q,Vector3(.008,.058 if k%4==0 else .023,.011),TIN,.619)
	pane(base+Vector3.BACK*.128,2.105,.977)
	plaque(site,p+Vector3(.0,.571,.088),Vector2(2.245,.283),"铅 封　／　原 样 留 存","SEALED  /  ORIGINAL SAMPLE",.00391)
	var cradle:=C.STAND
	pipe(site,cradle+Vector3.FORWARD*.229,.913,.188,PITCH,AZ,.41)
	pipe(site,cradle+Vector3.FORWARD*.118,.84,.05,TIN,AZ,.532)
	pipe(site,cradle+Vector3.FORWARD*.09,.774,.032,SMALT,AZ,.394)
	triangle(site,cradle+Vector3.FORWARD*.062,.484,STRAW)
	for s:float in [-1.,1.]:
		var side:=cradle+Vector3(s*.231,-.119,.0)
		panel(site,side,Vector3(.072,.443,.419),BRONZE,.583)
		panel(site,side+Vector3.BACK*.216,Vector3(.063,.292,.018),PITCH,.444)
		panel(site,side+Vector3(.0,.126,.227),Vector3(.048,.098,.023),STRAW,.932)
		var latch:=joint(site,"HookL" if s<.0 else "HookR",side+Vector3(.0,.235,.043))
		panel(latch,Vector3.UP*.089,Vector3(.051,.212,.167),LACQUER,.674)
		pipe(latch,Vector3.BACK*.091,.063,.029,TIN,AZ)
	panel(site,cradle+Vector3(.0,-.339,.0),Vector3(.619,.079,.453),BRONZE,.553)
	plaque(site,cradle+Vector3(.0,-.601,.035),Vector2(1.277,.271),"交 灯 处","RETURN HERE",.00382)
	for s:float in [-1.,1.]:
		panel(site,Vector3(1.294*s,1.562,-11.21),Vector3(.127,3.124,.39),STEAM,.36)
		for k in 7:
			pipe(site,Vector3(1.294*s,.227+.435*k,-10.994),.056,.041,BRONZE,AZ,.536)
	solid(site,Vector3(.0,1.57,-11.533),Vector3(2.77,3.14,.726))
	footplate(-1.)
	bulb(Vector3(.0,3.237,-10.594),2.417,false,.91,3.86,false)
	lamp(site,Vector3(-1.572,1.911,-9.82),.484,3.184,Color("#ffb174"))
	bulbs+=1

func footplate(s:float)->void:
	var p:=Vector3(.0,.397,s*11.241)
	solid(site,p,Vector3(2.737,.794,.953))
	panel(site,p+Vector3(.0,-.088,s*.086),Vector3(2.686,.613,.764),SMALT,.328)
	for i in 6:
		var q:=p+Vector3(-1.05+.42*i,-.081,-.369*s)
		if absf(q.x)<.51:continue
		panel(site,q,Vector3(.38,.493,.227),STEAM,.317)
		for j in 3:panel(site,q+Vector3(.0,.107-.086*j,-s*.119),Vector3(.237,.029,.028),PITCH,.427)
	panel(site,p+Vector3(.0,-.348,-s*.332),Vector3(2.724,.099,.266),TIN,.543)
