extends "res://counterbelt/geometry.gd"
const HT:=.008
const WALL_X:=6.312
const REAR:=-23.339
const FRONT:=10.388
const FLOOR_Z:=(REAR+FRONT)*.5

func boundary(x:float,z:float,w:float,d:float)->void:
	block(root,Vector3(x,H*.5,z),Vector3(w,H,d),LIME,.219)
	plate(root,Vector3(x,.669,z),Vector3(w+.022,1.338,d+.022),TILE,.185)
	plate(root,Vector3(x,1.337,z),Vector3(w+.047,.065,d+.054),TIN,.565)
	plate(root,Vector3(x,.103,z),Vector3(w+.065,.206,d+.065),ANCHOR,.41)
	plate(root,Vector3(x,H-.22,z),Vector3(w+.168,.44,d+.168),SMOKE,.238)

func glass_bay(host:Node3D,p:Vector3,s:float,i:int)->void:
	var normal:=Vector3.LEFT*s
	var sides:=Vector3(.185,3.46,.155)
	pane(host,p+Vector3.UP*1.27,Vector2(3.907,2.533),Vector3(.0,-s*PI*.5,.0))
	for k:float in [-1.,1.]:
		plate(host,p+Vector3(0,1.197,1.996*k),sides,KIT,.337)
		plate(host,p+Vector3(0,1.348,2.041*k)+normal*.099,Vector3(.063,2.809,.042),TIN,.522)
		for h in 8:
			var j:=p+Vector3(.0,.249+.307*h,1.996*k)+normal*.102
			tube(host,j,.043,.033,BRASS,AX,.57)
	for h:float in [.128,2.533,2.772]:
		var bar:=p+Vector3.UP*h
		plate(host,bar,Vector3(.228,.096,4.065),KIT,.331)
		plate(host,bar+normal*.112,Vector3(.042,.041,3.97),TIN,.523)
	plate(host,Vector3(p.x,3.941,p.z),Vector3(.289,.99,4.101),KIT,.349)
	plate(host,Vector3(p.x,3.524,p.z)+normal*.151,Vector3(.052,.093,4.106),TIN,.542)
	var wet:=p+Vector3.DOWN*.554
	plate(host,wet,Vector3(.582,1.446,4.083),TILE,.179)
	plate(host,wet+Vector3.UP*.707,Vector3(.678,.092,4.089),ANCHOR,.462)
	plate(host,wet+Vector3.UP*.757,Vector3(.672,.018,4.087),TIN,.558)
	plate(host,wet+Vector3.DOWN*.429,Vector3(.611,.711,4.065),DARK,.28)
	if i%2==0:
		plaque(host,p+Vector3(.0,.697,.11)+normal*.091,Vector2(.918,.211),"请 勿 靠 窗","KEEP CLEAR",.0037,-s*PI*.5)
	for j in 2:
		var leaf:=p+Vector3(0,.217,(-.701+1.573*j))
		plate(host,leaf+normal*.121,Vector3(.085,.158,.238),DARK,.426)
		tube(host,leaf+normal*.183,.087,.07,BRASS,AX,.56)
	for j in 17:
		var grate:=Vector3(p.x,.008,p.z+(j-8)*.237)+normal*.384
		plate(host,grate,Vector3(.157,.013,.201),DARK,.421)
		plate(host,grate+Vector3.UP*.008,Vector3(.146,.016,.025),TIN,.52)
	# Outboard fixed pilings seen through the glass; no reflection camera.
	var pier:=p+Vector3(.0,.142,.461)-normal*(5.42+(-.74 if i%2 else .48))
	tube(host,pier,.711,2.68,Color("#192735"),Vector3.ZERO,.375)
	tube(host,pier+Vector3.UP*1.276,.888,.193,Color("#22333e"),Vector3.ZERO,.341)
	for k in 2:
		var at:=pier+Vector3.UP*(.76+.253*k)
		tube(host,at,.737,.046,Color("#46535a"),Vector3.ZERO,.524)
	if i%2==1:
		var tip:=pier+Vector3.UP*1.439
		rod(host,tip,tip+Vector3.UP*.33,.032,KIT)
		tube(host,tip+Vector3.UP*.351,.11,.112,Color("#542c2b"),Vector3.ZERO,.944)
	shaft+=1

func arrow(host:Node3D,p:Vector3,dir:float,shade:Color)->void:
	var q:=p+Vector3(.0,.001,.324*dir)
	plate(host,p+Vector3(.0,.002,-.078*dir),Vector3(.082,.009,.343),shade,.952)
	for s:float in [-1.,1.]:
		var a:=q+Vector3(s*.151,.0,-.176*dir)
		rod(host,a,q,.068,shade,.951)

func runner(x:float,a:float,b:float,post_tint:Color)->void:
	var h:=.918
	var len:=b-a
	var mid:=(b+a)*.5
	var signs:=maxi(3,ceili(len/1.55))
	# No invisible trim: the solid extends exactly along the visible rail.
	solid(root,Vector3(x,.491,mid),Vector3(.128,.982,len))
	for i in signs+1:
		var z:=lerpf(a+.064,b-.064,float(i)/signs)
		var p:=Vector3(x,.471,z)
		plate(root,p,Vector3(.109,.943,.097),post_tint,.334)
		plate(root,p-Vector3.UP*.423,Vector3(.162,.097,.208),TIN,.549)
		for s:float in [-1.,1.]:
			tube(root,p+Vector3(.052*s,.369,.0),.045,.014,BRASS,AX,.581)
	plate(root,Vector3(x,h,mid),Vector3(.119,.085,len),post_tint,.366)
	plate(root,Vector3(x,h+.042,mid),Vector3(.107,.016,len-.011),TIN,.565)
	plate(root,Vector3(x,.23,mid),Vector3(.106,.093,len),DARK,.367)
	plate(root,Vector3(x,.283,mid),Vector3(.089,.028,len),post_tint,.353)

func belt(i:int)->void:
	var x:=(-1. if i==0 else 1.)*R.LANE_X
	var length:=R.HEAD-R.TAIL
	var mid:=(R.HEAD+R.TAIL)*.5
	var p:=Vector3(x,HT-.027,mid)
	stock(root,p,Vector3(2.*R.WIDTH,.054,length),Color.WHITE,5+i)
	for clip:float in [-1.,1.]:
		var v:=x+clip*(R.WIDTH+.017)
		plate(root,Vector3(v,.021,mid),Vector3(.081,.042,length+.15),TIN,.536)
		plate(root,Vector3(v,.044,mid),Vector3(.039,.013,length+.107),DARK,.462)
		for k in 21:
			var g:=Vector3(v,.049,R.HEAD-.417-.981*k)
			tube(root,g,.031,.016,BRASS,Vector3.ZERO,.545)
		var fence:=v+clip*.057
		var paint:=KIT if i==0 else SIENNA
		runner(fence,R.TAIL+1.25,R.GAP_A,paint)
		runner(fence,R.GAP_B,R.HEAD-.904,paint)
		for z:float in [R.GAP_A,R.GAP_B,R.HEAD-.904,R.TAIL+1.25]:
			tube(root,Vector3(fence,.96,z),.156,.053,YELLOW,Vector3.ZERO,.545)
	for s:float in [-1.,1.]:
		var at:=Vector3(x,.046,R.HEAD if s>0 else R.TAIL)
		# Two fixed nickel bridge plates at each drum.
		plate(root,at+Vector3.BACK*s*.137,Vector3(2.074,.075,.293),DARK,.462)
		plate(root,at+Vector3.BACK*s*.202,Vector3(1.942,.019,.155),TIN,.561)
		tube(root,at+Vector3(.0,-.045,s*.096),.179,2.025,BRASS,AX,.57)
		for j in 11:
			var d:=at+Vector3(-.86+.172*j,.049,s*.208)
			panel_tick(d,s)
	for z:float in [6.48, -15.18]:
		if i==0 and z<.0:continue
		var at:=Vector3(x,.008,z)
		arrow(root,at,.999 if i==1 else -.999,PAPER)
	for section in 5:
		var z:=4.48-4.235*section
		for sx:float in [-1.,1.]:
			arrow(root,Vector3(x+sx*1.245,.009,z),1. if i==1 else -1.,YELLOW)

func panel_tick(p:Vector3,s:float)->void:
	plate(root,p,Vector3(.061,.023,.047),ANCHOR,.48,Vector3(.0,s*.331,.0))

func baggage()->void:
	var carry:=part(root,"Case",R.BOX,2) as CharacterBody3D
	solid(carry,Vector3(.0,.354,.0),Vector3(.715,.708,.702))
	plate(carry,Vector3(.0,.341,.0),Vector3(.686,.586,.672),Color("#685449"),.671)
	plate(carry,Vector3(.0,.646,.0),Vector3(.717,.071,.704),Color("#72594a"),.631)
	plate(carry,Vector3(.0,.041,.0),Vector3(.713,.082,.706),DARK,.363)
	for s:float in [-1.,1.]:
		plate(carry,Vector3(s*.275,.339,.0),Vector3(.124,.689,.698),Color("#3b4140"),.379)
		plate(carry,Vector3(s*.276,.689,.0),Vector3(.082,.019,.67),BRASS,.552)
		for k:float in [-1.,1.]:
			var point:=Vector3(s*.332,.367,k*.309)
			plate(carry,point,Vector3(.061,.592,.124),TIN,.529)
			for j in 3:tube(carry,point+Vector3(.012*s,-.21+j*.21,.066*k),.038,.018,BRASS,AZ)
			plate(carry,point+Vector3(.02*s,-.324,.032*k),Vector3(.072,.075,.104),DARK,.356)
		for j in 6:
			var plank:=Vector3(s*.346,.219+.069*j,.006)
			plate(carry,plank,Vector3(.009,.038,.559),BRASS if j%2 else DARK,.617 if j%2 else .453)
		var latch:=Vector3(.0,.617,s*.338)
		plate(carry,latch,Vector3(.253,.173,.046),DARK,.428)
		plate(carry,latch+Vector3(.0,.004,s*.031),Vector3(.19,.089,.023),BRASS,.556)
		tube(carry,latch+Vector3(.0,.012,s*.045),.046,.014,ANCHOR,AZ)
		for k in 2:
			var lug:=Vector3((k*2-1)*.184,.706,.0)
			rod(carry,lug,lug+Vector3.UP*.105,.042,TIN)
	rod(carry,Vector3(-.183,.808,.0),Vector3(.183,.808,.0),.053,DARK,.461)
	for k in 5:tube(carry,Vector3(-.136+.066*k,.809,.0),.062,.042,BRASS,AX,.548)
	plaque(carry,Vector3(.0,.362,.368),Vector2(.519,.183),"行 包","LUGGAGE",.00244)
func station()->void:
	# Low cradle, its forward jaw catches the single, physical luggage case.
	var p:=R.CATCH
	solid(root,p+Vector3(.0,.132,-.516),Vector3(1.71,.264,.25))
	plate(root,p+Vector3(.0,.077,-.542),Vector3(1.862,.154,.282),KIT,.351)
	for s:float in [-1.,1.]:
		var q:=p+Vector3(s*.596,.163,.0)
		block(root,q,Vector3(.119,.327,.867),DARK,.39)
		plate(root,q+Vector3.UP*.145,Vector3(.171,.056,.91),BRASS,.55)
		for k in 4:plate(root,q+Vector3(.0,.176,-.304+.196*k),Vector3(.139,.014,.137),SIENNA,.623,Vector3(.0,.324,.0))
		var latch:=part(root,"DockLeft" if s<.0 else "DockRight",q+Vector3.UP*.233)
		rod(latch,Vector3.ZERO,Vector3(.059*s,.294,-.104),.106,CORAL,.63)
		rod(latch,Vector3(.059*s,.294,-.104),Vector3(-s*.16,.382,-.092),.071,BRASS,.591)
		tube(latch,Vector3(.0,.014,.002),.155,.088,TIN,AX)
	var dock:=Vector3(p.x,.72,-15.643)
	plaque(root,dock+Vector3.UP*1.072,Vector2(1.741,.369),"行 包 检 修 位","BAGGAGE INTAKE",.00487)
	plate(root,dock+Vector3.UP*.386,Vector3(1.943,.922,.19),KIT,.377)
	for k in 7:
		plate(root,dock+Vector3(-.717+k*.24,.733,.104),Vector3(.1,.215,.021),DARK,.434,Vector3(.0,.0,.441))
	lamp0(dock+Vector3(-.218,.653,.239))
	# Wrong lane ends under an anchored buffer, not a disappearing box.
	var b:=Vector3(R.LANE_X,.236,R.HEAD-.059)
	block(root,b+Vector3.BACK*.11,Vector3(1.962,.472,.295),KIT,.359)
	plate(root,b-Vector3.BACK*.062,Vector3(1.881,.292,.119),ANCHOR,.425)
	for i in 12:
		var q:=b+Vector3(-.843+i*.153,.0,-.127)
		plate(root,q,Vector3(.089,.263,.018),YELLOW,.574,Vector3(.0,.0,-.403))
		for s:float in [-1.,1.]:
			if i%3==0:tube(root,q+Vector3(.0,.183*s,-.027),.036,.019,BRASS,AZ,.56)
	plaque(root,b+Vector3(-.481,.668,-.133),Vector2(.964,.268),"退 回 端","RETURN END",.0037,PI)
	lamp0(b+Vector3(.0,.326,-.173))
	var edge:=b+Vector3(.964,.356,-.106)
	plate(root,edge-Vector3.UP*.138,Vector3(.072,.358,.091),KIT,.391)
	plaque(root,edge+Vector3.RIGHT*.076,Vector2(.795,.251),"取 回 行 李","RECLAIM HERE",.00347,PI*.5)

func lamp0(p:Vector3)->void:
	tube(root,p,.126,.049,BRASS,AZ,.58)
	tube(root,p+Vector3.BACK*.029,.086,.021,Color("#ff9d63"),AZ,.972)

func pounds()->void:
	var board:=Vector3(1.391,1.707,-15.668)
	plate(root,board+Vector3.FORWARD*.493,Vector3(3.381,1.482,.359),KIT,.358)
	plate(root,board+Vector3.FORWARD*.331,Vector3(3.263,1.311,.073),ANCHOR,.432)
	for s:float in [-1.,1.]:
		var v:=board+Vector3(s*1.681,.0,-.151)
		plate(root,v,Vector3(.122,1.493,.673),TIN,.515)
		for i in 6:tube(root,v+Vector3(.0,-.606+i*.242,.359),.051,.038,BRASS,AZ)
	for h:float in [-.751,.747]:
		plate(root,board+Vector3(.0,h,-.131),Vector3(3.476,.099,.673),BRASS,.554)
		plate(root,board+Vector3(.0,h,.219),Vector3(3.459,.057,.059),TIN,.561)
	plate(root,board+Vector3(.0,.0,-.31),Vector3(.074,1.331,.11),DARK,.402)
	pane(root,Vector3(board.x,board.y,board.z+.244),Vector2(3.284,1.33))
	var clear:=StaticBody3D.new()
	clear.collision_layer=8
	clear.collision_mask=0
	root.add_child(clear)
	solid(clear,Vector3(board.x,1.315,board.z+.441),Vector3(3.574,2.64,.199))
	plaque(root,board+Vector3(.0,.952,.285),Vector2(2.901,.344),"秤 房　／　空 台","WEIGH HOUSE   /   EMPTY PLATFORMS",.00527)
	for i in 2:
		scale_pan(i,R.EMPTY_A if i==0 else R.EMPTY_B)
	ambient(root,board+Vector3(-.478,.764,1.227),.415,3.819,WARM)
	ambient(root,board+Vector3(1.539,.288,.73),.382,3.291,AQUA)

func scale_pan(index:int,p:Vector3)->void:
	# Shared top crossbar and patterned empty pan, fixed pointer ruler behind.
	# Pan moves in its own front chamber. Nothing rides it or pushes it.
	var dial:=p+Vector3(.0,-.446,-.159)
	plate(root,dial,Vector3(1.439,.254,.113),DARK,.453)
	plate(root,p+Vector3(.0,.558,-.132),Vector3(1.444,.094,.222),KIT,.359)
	plate(root,p+Vector3(.0,-.656,-.159),Vector3(1.441,.101,.239),KIT,.368)
	for s:float in [-1.,1.]:
		var a:=p+Vector3(s*.595,-.041,-.105)
		tube(root,a,.052,1.207,TIN,Vector3.ZERO,.551)
		tube(root,a+Vector3.UP*.541,.122,.098,BRASS)
		tube(root,a-Vector3.UP*.556,.122,.095,DARK)
		for j in 7:
			var q:=a+Vector3(s*.047,-.443+.115*j,.057)
			plate(root,q,Vector3(.118,.013,.025),PAPER if j in [0,4,6] else TIN,.96 if j in [0,4,6] else .597)
		plate(root,a+Vector3(.0,-.465,.014),Vector3(.178,.048,.036),YELLOW,.942)
		plate(root,a+Vector3(.0,.265,.01),Vector3(.181,.048,.035),PAPER,.947)
	var platform:=part(root,"Yielding" if index==0 else "Reference",p+Vector3.UP*.23)
	plate(platform,Vector3(.0,.0,-.037),Vector3(1.016,.087,.456),BRASS,.537)
	plate(platform,Vector3(.0,.049,-.061),Vector3(.972,.031,.395),Color("#637879"),.537)
	plate(platform,Vector3(.0,.0,.2),Vector3(1.062,.083,.018),PAPER,.945)
	for n in 17:
		plate(platform,Vector3(-.446+n*.056,.066,-.091),Vector3(.011,.009,.287),DARK,.461)
	for s:float in [-1.,1.]:
		plate(platform,Vector3(.494*s,-.046,.18),Vector3(.098,.061,.065),TIN,.548)
		var stem:=part(root,"Stem%d_%d"%[index,int(s>0)],Vector3(p.x+s*.493,p.y-.288,p.z-.024))
		tube(stem,Vector3.ZERO,.071,.613,BRASS)
	plaque(root,p+Vector3(.0,-.451,.058),Vector2(.662,.206),"秤  甲" if index==0 else "秤  乙","SCALE A" if index==0 else "SCALE B",.00376)

func shutter()->void:
	var start:=R.SHUTTER
	var door:=part(root,"Shutter",start,1) as AnimatableBody3D
	solid(door,Vector3(.0,1.399,.0),Vector3(2.198,2.798,.253))
	plate(door,Vector3(.0,1.399,.0),Vector3(2.172,2.792,.159),DARK,.412)
	for i in 16:
		var p:=Vector3(.0,.104+.172*i,.088)
		plate(door,p,Vector3(2.123,.155,.068),KIT if i%3 else SMOKE,.334)
		plate(door,p+Vector3(.0,-.069,.04),Vector3(2.114,.029,.027),TIN,.554)
		for s:float in [-1.,1.]:tube(door,p+Vector3(s*.958,.0,.046),.035,.036,BRASS,AZ)
	for i in 13:plate(door,Vector3((i-6)*.152,.143,.134),Vector3(.102,.184,.021),YELLOW,.574,Vector3(.0,.0,-.44))
	plaque(door,Vector3(.0,1.839,.143),Vector2(1.57,.344),"职 工 通 道","STAFF WALK",.00491)
	boundary(.0,start.z,5.238,.352)
	boundary(5.684,start.z,1.674,.352)
	for s:float in [-1.,1.]:
		var side:=start+Vector3(1.164*s,1.397,.0)
		block(root,side,Vector3(.122,2.795,.576),KIT,.394)
		plate(root,side+Vector3.BACK*.297,Vector3(.148,2.787,.044),TIN,.569)
		for i in 9:tube(root,side+Vector3(.0,-1.202+.282*i,.335),.042,.035,BRASS,AZ)
	block(root,start+Vector3.UP*3.616,Vector3(2.292,1.67,.389),KIT,.386)
	plaque(root,start+Vector3(.0,3.247,.339),Vector2(1.81,.355),"夜 班 交 接","LATE SHIFT",.00511)
	for i in 3:plate(root,start+Vector3(.0,.007,.252+.169*i),Vector3(2.237,.013,.057),PAPER,.916)
	# Narrowing staff bridge: no wrong branch or visible pop to handover.
	boundary(2.407,-19.796,.365,7.019)
	boundary(5.072,-19.796,.367,7.019)
	lamps(root,Vector3(3.739,3.384,-18.219),2.27,false,5.37,.822)
	lamps(root,Vector3(3.731,3.257,-22.438),2.21,true,4.19,.516)
	plaque(root,Vector3(3.731,1.926,REAR+.244),Vector2(1.818,.418),"交 班","HANDOVER",.00586)
	for i in 3:
		plate(root,Vector3(R.END_X,.012,R.END_Z+(i-1)*.154),Vector3(2.274,.019,.071),BONE,.929)

func suspended(p:Vector3,index:int)->void:
	# Rail-mode details: glass shield ribs, black pipe, roof sawtooth.
	plate(root,p,Vector3(12.824,.219,.309),KIT,.337)
	plate(root,p+Vector3.DOWN*.123,Vector3(12.837,.065,.339),TIN,.543)
	for s:float in [-1.,1.]:
		var q:=p+Vector3(s*4.75,-.163,.0)
		plate(root,q,Vector3(2.1,.102,.136),DARK,.464)
		for k in 3:
			var pipe0:=q+Vector3(s*(.52+.318*k),.302-.087*k,.0)
			tube(root,pipe0,.137+.046*k,4.822,KIT if k!=1 else SIENNA,AZ,.366)
			tube(root,pipe0,.204+.045*k,.139,TIN,AZ,.554)
			rod(root,pipe0,pipe0+Vector3.UP*.31,.031,ANCHOR)
		for k in 9:tube(root,p+Vector3((.32+k*.68)*s,-.089,.176),.042,.024,BRASS,AZ)
		if index%2==0:lamps(root,p+Vector3(4.04*s,-.686,.681),2.09,s<0.,5.176,.874 if s<.0 else .754)
		elif s<.0:lamps(root,p+Vector3(.0,-.511,.0),3.438,false,6.027,.624)

func approach()->void:
	var p:=Vector3(.0,.0,8.703)
	plate(root,p+Vector3.UP*.014,Vector3(6.213,.017,3.246),Color("#525c55"),.121)
	for s:float in [-1.,1.]:
		var a:=p+Vector3(s*4.718,.597,.682)
		block(root,a,Vector3(.913,1.194,1.245),KIT,.349)
		plate(root,a+Vector3.UP*.608,Vector3(.991,.063,1.32),TIN,.527)
		for j in 8:plate(root,a+Vector3(.0,-.385+.102*j,-.654),Vector3(.633,.063,.062),SMOKE,.348)
		plaque(root,a+Vector3(.0,.304,-.69),Vector2(.703,.263),"行 李 厅" if s<.0 else "港 务 科","LUGGAGE HALL" if s<.0 else "PORT OFFICE",.00365,PI)
		plaque(root,Vector3(s*2.08,1.913,FRONT-.33),Vector2(1.449,.313),"甲　／　送 进" if s<.0 else "乙　／　退 回","A  /  IN" if s<.0 else "B  /  BACK",.00441,PI)
	plaque(root,Vector3(.0,2.617,FRONT-.313),Vector2(3.719,.568),"岭 川 市　东 河 渡 口","LINGCHUAN   /   EAST RIVER FERRY",.008,PI)
	plaque(root,Vector3(.0,1.989,FRONT-.311),Vector2(1.087,.373),"23:57","23:57",.00581,PI)
	lamps(root,Vector3(.0,3.213,8.484),4.944,true,6.033,1.119)

func layout()->void:
	block(root,Vector3(.0,-.181,FLOOR_Z),Vector3(12.835,.362,FRONT-REAR+.6),SMOKE,.117)
	plate(root,Vector3(.0,H+.082,FLOOR_Z),Vector3(13.276,.172,FRONT-REAR+.631),DARK,.222)
	boundary(.0,REAR,13.02,.471)
	boundary(.0,FRONT,13.02,.471)
	var exterior:=part(root,"OutsideWater",Vector3.ZERO)
	for side:float in [-1.,1.]:
		var far_side:=part(root,"FarBankWest" if side<.0 else "FarBankEast",Vector3.ZERO)
		var running:=side*28.5
		plate(far_side,Vector3(running,.163,FLOOR_Z),Vector3(7.162,.982,69.436),Color("#2c3b44"),.239)
		plate(far_side,Vector3(running-side*3.52,.478,FLOOR_Z),Vector3(.159,.141,69.463),Color("#4f5e63"),.534)
		for stone in 19:
			var z:=24.42-3.239*stone
			var x:=running+side*(-3.069+.673*sin(stone*3.163))
			var size:=.239+.156*cos(stone*2.646)
			plate(far_side,Vector3(x,.694,z),Vector3(1.443,size,3.221),Color("#26373e"),.262,Vector3(.0,.047*sin(stone*2.67),.0))
		stock(exterior,Vector3(side*24.,.387,FLOOR_Z),Vector3(34.94,.02,78.3),Color.WHITE,5)
	for s:float in [-1.,1.]:
		solid(root,Vector3(WALL_X*s,2.18,FLOOR_Z),Vector3(.257,4.36,FRONT-REAR+.309))
		for i in 8:
			var z:=8.398-4.09*i
			var border:=part(root,"Laneway_%s_%02d"%["W" if s<0. else "E",i],Vector3.ZERO)
			glass_bay(border,Vector3(WALL_X*s,.945,z),s,i)
	for i in 6:suspended(Vector3(.0,H-.366,8.87-4.823*i),i)
	for i in 2:belt(i)
	for s:float in [-1.,1.]:
		plate(root,Vector3(.0,.012,R.BRIDGE+.883*s),Vector3(1.913,.021,.124),BRASS,.556)
		for j in 4:
			plate(root,Vector3(s*4.021,.011,R.BRIDGE-.616+.408*j),Vector3(1.672,.013,.078),TIN,.518)
			for dx:float in [-.628,.628]:
				tube(root,Vector3(s*4.021+dx,.028,R.BRIDGE-.616+.408*j),.033,.023,BRASS)
	for k in 12:
		var g:=Vector3(-.843+.153*k,.012,R.BRIDGE)
		plate(root,g,Vector3(.089,.021,1.56),DARK if k%2 else TILE,.442,Vector3(.0,.078,.0))
	for s:float in [-1.,1.]:
		var split:=Vector3(s*4.49,2.448,R.BRIDGE+.38)
		plaque(root,split,Vector2(1.39,.301),"中 间 跨 道","MID CROSSING",.00501 if s>0. else .00471)
		plaque(root,split-Vector3.UP*.398,Vector2(1.168,.291),"上 带 先 看","WATCH BELT",.00372,PI)
	arrow(root,Vector3(-.442,.014,3.277),-.999,PAPER)
	arrow(root,Vector3(.442,.014,3.277),.999,PAPER)
	approach()
	baggage()
	station()
	pounds()
	shutter()
	lamps(root,Vector3(.0,3.194,-13.766),4.83,false,6.253,.989)
