extends "res://staticload/fixtures.gd"
## Offline only. One static hall, one capsule, one gate, four short throws.
const C:=preload("res://returntube/level.gd")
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
var drawers:=0

func start(parent:Node3D,grain:ImageTexture)->void:
	parent.add_child(site)
	prepare(grain)
	tube_mesh.radial_segments=16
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

func hole(parent:Node3D,p:Vector3,filled:bool,size:float,pigment:Color,under:Color)->void:
	# Geometric, not a font glyph or a colour cue.
	pipe(parent,p,size,.011,pigment,AZ,.955)
	if not filled:pipe(parent,p+Vector3.BACK*.007,size*.586,.009,under,AZ,.408)

func scar(parent:Node3D,p:Vector3,c:Color)->void:
	# A hooked groove with one short detached chip. The negative only repeats
	# its outline, never the cylinder, cuffs, disc, tray or inventory.
	var points:=[Vector3(-.124,.043,.0),Vector3(.036,.039,.0),Vector3(-.033,-.038,.0),Vector3(.102,-.039,.0),Vector3(.121,-.016,.0)]
	for k in 4:
		rod(parent,p+points[k],p+points[k+1],.022,c,.962)
	pipe(parent,p+Vector3(.096,.044,.0),.028,.013,c,AZ,.96)

func can()->void:
	var core:=joint(site,"Carrier",C.TRAY)
	pipe(core,Vector3.ZERO,.369,.481,SEAL,Vector3.ZERO,.662)
	for s:float in [-1.,1.]:
		pipe(core,Vector3.UP*(s*.251),.407,.069,PITCH,Vector3.ZERO,.375)
		pipe(core,Vector3.UP*(s*.279),.339,.049,BRONZE,Vector3.ZERO,.551)
		pipe(core,Vector3.UP*(s*.206),.39,.029,IVORY,Vector3.ZERO,.957)
		pipe(core,Vector3.UP*(s*.186),.38,.013,LACQUER,Vector3.ZERO,.65)
		for i in 11:
			var t:=float(i)/11.*TAU
			panel(core,Vector3(.198*cos(t),s*.25,.198*sin(t)),Vector3(.02,.056,.03),SLATE,.338,Vector3(0.,-t,.0))
	panel(core,Vector3(.0,.0,.163),Vector3(.307,.359,.065),LEATHER,.616)
	panel(core,Vector3(.0,.0,.199),Vector3(.293,.343,.018),PITCH,.341)
	hole(core,Vector3(.0,.064,.213),false,.185,IVORY,PITCH)
	var insert:=joint(core,"Filled",Vector3(.0,.064,.229))
	pipe(insert,Vector3.ZERO,.126,.01,IVORY,AZ,.955)
	scar(core,Vector3(.0,-.103,.219),HALO)
	# The physical grip belongs to the same moving assembly as the carrier.
	# No arm is drawn on the locked dock, in the glass or in shoulder view.
	var hand:=joint(core,"Glove",Vector3(.0,-.189,.0))
	var glove:=Color("#463c2d")
	var seam:=Color("#97886b")
	panel(hand,Vector3(-.169,-.032,-.051),Vector3(.149,.234,.272),glove,.457,Vector3(-.074,.051,.128))
	for k in 3:
		var y:=.066-.067*k
		rod(hand,Vector3(-.19,y,-.053),Vector3(-.187,y-.017,.122),.072,glove,.467)
		rod(hand,Vector3(-.187,y-.017,.122),Vector3(-.124,y-.034,.19),.07,glove,.458)
		rod(hand,Vector3(-.154,y+.009,.154),Vector3(-.127,y-.005,.19),.009,seam,.732)
	rod(hand,Vector3(-.196,-.118,.046),Vector3(-.133,-.08,.195),.092,glove,.451)
	rod(hand,Vector3(-.137,-.082,.194),Vector3(-.045,-.045,.218),.083,glove,.466)
	rod(hand,Vector3(-.112,-.055,.242),Vector3(-.046,-.031,.258),.008,seam,.747)
	rod(hand,Vector3(-.192,-.081,.0),Vector3(-.364,-.288,.117),.248,glove,.451)
	rod(hand,Vector3(-.297,-.224,.093),Vector3(-.598,-.674,.286),.301,ENAMEL,.345)
	rod(hand,Vector3(-.275,-.196,.069),Vector3(-.346,-.288,.117),.294,SLATE,.447)
	rod(hand,Vector3(-.286,-.21,.079),Vector3(-.303,-.232,.091),.298,seam,.731)

func tube(a:Vector3,b:Vector3,count:int)->void:
	# Rails with a dark trough and a single front inspection pane. No
	# refracted viewport, sorting chains or scene-wide transparent cylinder.
	var length:=a.distance_to(b)
	var along:=(b-a).normalized()
	var across:=along.cross(Vector3.BACK)
	var h:=absf(along.y)>.5
	var mid:=(a+b)*.5
	var w:=.272 if h else .366
	var dims:=Vector3(2.*w,length,.114) if h else Vector3(length,2.*w,.114)
	panel(site,mid+Vector3.FORWARD*.274,dims,PITCH,.405)
	for side:float in [-1.,1.]:
		var start:=a+across*side*w
		var end:=b+across*side*w
		rod(site,start+Vector3.FORWARD*.156,end+Vector3.FORWARD*.156,.063,TIN,.555)
		rod(site,start+Vector3.BACK*.196,end+Vector3.BACK*.196,.043,BRONZE,.566)
		rod(site,start+Vector3.BACK*.223,end+Vector3.BACK*.223,.012,PAPER,.923)
		for i in count:
			var p:=start.lerp(end,(i+.5)/count)
			rod(site,p+Vector3.FORWARD*.201,p+Vector3.BACK*.21,.037,STEAM)
			pipe(site,p+Vector3.BACK*.219,.07,.039,BRONZE,AZ,.531)
			pipe(site,p+Vector3.BACK*.24,.037,.011,PITCH,AZ,.412)
	pane(Vector3(mid.x,mid.y,.176),.507 if h else length-.05,length-.06 if h else .683)

func mouth(index:int)->void:
	var p:Vector3=C.TARGETS[index]
	var color0:Color=MAROON if index==1 else ENAMEL
	pipe(site,p+Vector3.FORWARD*.233,.87,.165,PITCH,AZ,.431)
	pipe(site,p+Vector3.FORWARD*.145,.819,.043,TIN,AZ,.533)
	pipe(site,p+Vector3.FORWARD*.116,.747,.032,color0,AZ,.377)
	pipe(site,p+Vector3.FORWARD*.096,.647,.027,PITCH,AZ,.413)
	for i in 13:
		var t:=i*TAU/13.-PI*.5
		pipe(site,p+Vector3(.371*cos(t),.371*sin(t),-.108),.032,.04,BRONZE,AZ,.512)
	for s:float in [-1.,1.]:
		var e:=p+Vector3(s*.285,-.054,.0)
		panel(site,e,Vector3(.069,.434,.435),color0,.378)
		panel(site,e+Vector3.BACK*.231,Vector3(.071,.445,.029),TIN,.526)
		panel(site,e+Vector3.UP*.154+Vector3.BACK*.247,Vector3(.051,.066,.021),IVORY,.94)
	hole(site,p+Vector3.FORWARD*.061,index==2,.419,IVORY,PITCH)
	panel(site,p+Vector3(.0,-.302,.08),Vector3(.672,.094,.494),PITCH,.392)
	panel(site,p+Vector3(.0,-.261,.079),Vector3(.613,.024,.477),BRONZE,.58)
	var at:=p+Vector3(.0,-.552,.238)
	plaque(site,at,Vector2(1.28,.318),"验　讫" if index==1 else "夜　班","STAMP" if index==1 else "NIGHT MAIL",.00478)
	tube(p+Vector3.UP*.385,p+Vector3.UP*.973,2)
	var top:=Vector3(p.x,C.HUB.y,C.HUB.z)
	tube(top,C.HUB,3)
	var shell:=top+Vector3.FORWARD*.343
	panel(site,shell,Vector3(.712,.78,.107),SLATE,.388)
	for s:float in [-1.,1.]:
		panel(site,shell+Vector3(.32*s,.43,.186),Vector3(.056,.197,.472),BRONZE,.525)
	if index==1:
		var stamp:=joint(site,"Stamp",top+Vector3.UP*.418)
		pipe(stamp,Vector3.UP*.114,.142,.414,BRONZE)
		pipe(stamp,Vector3.ZERO,.365,.142,MAROON,Vector3.ZERO,.39)
		pipe(stamp,Vector3.DOWN*.082,.372,.027,IVORY,Vector3.ZERO,.919)
		for s:float in [-1.,1.]:
			rod(site,top+Vector3(.236*s,.39,.0),top+Vector3(.236*s,.92,.0),.046,TIN)
		panel(site,top+Vector3.UP*.817,Vector3(.632,.285,.457),STEAM,.325)
	else:
		var tongue:=joint(site,"Flag",top+Vector3(.0,.414,.11))
		pipe(tongue,Vector3.ZERO,.183,.119,BRONZE,AZ)
		panel(tongue,Vector3(.0,.094,.073),Vector3(.056,.215,.071),SEAL,.956)

func basket()->void:
	tube(C.HUB,Vector3(.0,1.417,C.HUB.z),3)
	var p:=C.TRAY
	panel(site,p+Vector3(.0,-.343,.0),Vector3(.925,.093,.672),LEATHER,.445)
	for s:float in [-1.,1.]:
		var e:=p+Vector3(.361*s,-.199,.0)
		panel(site,e,Vector3(.065,.316,.69),BRONZE,.525)
		for i in 3:
			rod(site,e+Vector3(.0,.087-.089*i,.359),e+Vector3(-.119*s,.087-.089*i,.359),.029,TIN,.545)
	for i in 11:
		panel(site,p+Vector3(-.309+i*.061,-.283,.0),Vector3(.029,.039,.58),TIN,.527)
	panel(site,p+Vector3(.0,-.324,.357),Vector3(.794,.082,.044),BRONZE,.53)
	plaque(site,p+Vector3(.0,-.541,.22),Vector2(1.192,.289),"退 件 口","RETURNS",.0039)
	# Single soft inspection light casts along the face of the tray.
	lamp(site,Vector3(.0,1.987,1.231),.61,3.4,Color("#ffc08d"))
	bulbs+=1

func pair()->void:
	tube(Vector3(C.B.x,C.HUB.y,C.HUB.z),Vector3(C.READER.x,C.HUB.y,C.HUB.z),3)
	tube(Vector3(C.READER.x,C.HUB.y,C.HUB.z),C.READER+Vector3.UP*.312,2)
	# The receiver is a blind pocket, not a second mouth.
	var p:=C.READER
	panel(site,p+Vector3.FORWARD*.244,Vector3(.763,.832,.131),PITCH,.367)
	pane(Vector3(p.x,p.y,.198),.591,.692)
	for s:float in [-1.,1.]:
		var at:=p+Vector3(s*.333,.0,.0)
		panel(site,at,Vector3(.067,.827,.566),ENAMEL,.349)
		panel(site,at+Vector3.BACK*.284,Vector3(.038,.789,.023),TIN,.52)
		panel(site,p+Vector3(.0,.39*s,.183),Vector3(.672,.052,.29),BRONZE,.587)
		panel(site,p+Vector3(.0,.305*s,.0),Vector3(.568,.026,.342),PITCH,.423)
	plaque(site,p+Vector3(.0,-.641,.168),Vector2(.783,.273),"收 筒","INBOX",.00361)
	var a:=C.MAIL
	# A crimped branch hangs short of its coupling; the wall above is intact.
	pipe(site,a+Vector3.UP*.592,.302,.29,STEAM)
	pipe(site,a+Vector3.UP*.759,.346,.051,BRONZE)
	pipe(site,a+Vector3.UP*1.741,.302,.989,STEAM)
	pipe(site,a+Vector3.UP*1.226,.346,.059,BRONZE)
	for i in 2:
		panel(site,a+Vector3(.0,.647+.711*i,.156),Vector3(.313,.089,.016),LACQUER,.66,Vector3(.0,.0,.324))
	panel(site,a+Vector3.FORWARD*.217,Vector3(.764,.834,.166),LEATHER,.375)
	panel(site,a+Vector3.FORWARD*.124,Vector3(.689,.741,.036),PITCH,.405)
	for s:float in [-1.,1.]:
		var e:=a+Vector3(s*.331,.0,.0)
		panel(site,e,Vector3(.058,.793,.431),MAROON,.337)
		panel(site,e+Vector3.BACK*.227,Vector3(.041,.769,.044),BRONZE,.546)
		for h:float in [-.298,.298]:
			pipe(site,e+Vector3(.0,h,.259),.042,.02,TIN,AZ,.52)
		panel(site,a+Vector3(.0,s*.372,.124),Vector3(.721,.049,.242),LEATHER,.401)
		panel(site,a+Vector3(.224*s,-.178,.135),Vector3(.037,.247,.078),TIN,.552)
		panel(site,a+Vector3(.182*s,-.266,.135),Vector3(.119,.053,.078),TIN,.552)
	# The slip comes from behind the housing. It is recess-occluded until
	# after the carrier physically enters its separate locked dock.
	panel(site,a+Vector3(.0,.261,.065),Vector3(.653,.225,.36),MAROON,.325)
	panel(site,a+Vector3(.0,.198,.256),Vector3(.623,.067,.035),BRONZE,.537)
	panel(site,a+Vector3(.0,.117,.078),Vector3(.484,.05,.223),PITCH,.413)
	# Above the lip: a right-hand torch otherwise masks the shutdown plate.
	plaque(site,a+Vector3(.0,.492,.288),Vector2(.843,.269),"住户投口·停用","HOME / CLOSED",.00206,.0,IVORY)
	var slip:=joint(site,"Imprint",a+Vector3(.0,.354,.019))
	panel(slip,Vector3.ZERO,Vector3(.399,.399,.017),PAPER,.797)
	for i in 4:panel(slip,Vector3(-.128+i*.082,.124,.011),Vector3(.049,.019,.008),TWINE,.575)
	panel(slip,Vector3(.0,.081,.013),Vector3(.32,.008,.008),MAROON,.627)
	scar(slip,Vector3(.0,-.047,.026),MAROON)
	for i in 5:
		panel(slip,Vector3(-.14+i*.067,-.173,.012),Vector3(.032,.022,.009),STEAM,.567)
	var flap:=joint(site,"Lid",a+Vector3(.0,.155,.238))
	panel(flap,Vector3(.0,-.068,.0),Vector3(.572,.133,.024),COPPER,.535)
	for k in 8:panel(flap,Vector3((k-3.5)*.056,-.09,.016),Vector3(.029,.013,.007),LEATHER,.456)
	lamp(site,a+Vector3(-.401,.517,1.128),.689,3.017,Color("#ffb385"))
	bulbs+=1
