extends "res://wallrain/shell.gd"
## Rebuild the same municipal sleeping room twice, one seat set for two.
## Units are metres. The floor, doors and stops have independent physical shapes.
const Latch:=preload("res://ajar/latch.gd")
const LACQUER:=preload("res://ajar/lacquer.gdshader")
const PINE:=Color("#ab6a34")
const OAK:=Color("#7d4529")
const CREAM:=Color("#d7c8aa")
const COTTON:=Color("#8eaaac")
const UMBER:=Color("#68452c")
const MOSS:=Color("#4c6e62")
const CHALK:=Color("#f2e6ba")
const CAP:=Color("#eaad46")
const SCARLET:=Color("#cf4932")
const PASTE:=Color("#c7c3ac")
const FOAM:=Color("#eee4c8")
const WASH:=Color("#b8c6af")
const NIGHT:=Color("#76b4c5")
const ORANGE:=Color("#ffb963")
const STEEL_DOOR:=Color("#406465")
const STOP_WOOD:=Color("#ed9937")
const STOP_RED:=Color("#de3420")
const STOP_TAPE:=Color("#fff0b6")
const LIN:=Color("#8c907f")
const H:=3.17
const X:=3.25
const FLAT:=Vector3(PI*.5,0.,0.)
const ROUND:=Vector3(0.,0.,PI*.5)

func divide(x:float,z:float,w:float,d:float,upper:=PASTE,lower:=MOSS)->void:
	block(site,Vector3(x,H*.5,z),Vector3(w,H,d),upper,.197)
	for band in [[.522,1.044,lower],[1.059,.041,TEAL],[1.111,.019,lower],[.075,.15,INK],[3.107,.125,STEEL]]:
		var rich:=.036 if band[0]==.075 else .02
		panel(site,Vector3(x,band[0],z),Vector3(w+rich,band[1],d+rich),band[2],.198)

func gate_wall(z:float,bedroom:=true)->void:
	for signum in [-1.,1.]:
		var x:float=signum*(X+Latch.JAMB)*.5
		divide(x,z,X-Latch.JAMB,.219)
		var rim:=Vector3(signum*(Latch.JAMB+.033),1.197,z)
		panel(site,rim,Vector3(.114,2.394,.298),TEAL,.793)
		panel(site,rim+Vector3(signum*.06,0.,0.),Vector3(.057,2.404,.339),STEEL,.52)
		for k in 3:
			var pivot:=Vector3(signum*.979,.237+k*.88,z)
			pipe(site,pivot,.082,.186,BRASS)
			pipe(site,pivot,.088,.022,INK)
		if bedroom:
			panel(site,Vector3(signum*1.196,1.262,z+.145),Vector3(.188,.334,.083),MILK,.695)
			panel(site,Vector3(signum*1.196,1.268,z+.194),Vector3(.067,.136,.047),METAL,.52)
	block(site,Vector3(0.,2.756,z),Vector3(1.944,.828,.211),PASTE,.197)
	panel(site,Vector3(0.,2.337,z),Vector3(2.128,.119,.309),TEAL)
	panel(site,Vector3(0.,2.401,z),Vector3(2.26,.022,.33),METAL,.49)
	panel(site,Vector3(0.,.005,z),Vector3(1.941,.012,.244),COLD,.53)
	for dx in [-.064,0.,.064]:
		panel(site,Vector3(0.,.012,z+dx),Vector3(1.885,.003,.006),CORD)
	if bedroom:
		wall_clock(z)
		plaque(site,Vector3(-1.799,1.851,z+.134),Vector2(1.301,.419),"夜班宿舍","NIGHT ROOM",.00456,.0,CHALK)
		plaque(site,Vector3(1.858,1.866,z+.14),Vector2(.93,.421),"二班","SHIFT 2",.00544,.0,CHALK)
		# Both rooms have the same chipped edge and the same torn work rota.
		for i in 4:
			var at:=Vector3(-1.456+i*.201,1.046-(i%2)*.011,z+.127)
			panel(site,at,Vector3(.147,.019,.013),CREAM,.19,Vector3(0,0,-.09+i*.054))
		var at:=Vector3(2.716,1.793,z+.134)
		panel(site,at,Vector3(.732,.862,.043),OAK,.283)
		panel(site,at+Vector3.BACK*.028,Vector3(.61,.749,.016),LIN,.65)
		for i in 8:panel(site,at+Vector3(.0,.216-i*.06,.045),Vector3(.515,.009,.013),STEEL)
		for i in 4:panel(site,at+Vector3(-.19+i*.123,-.014,.051),Vector3(.005,.514,.009),RUBBER)
		panel(site,at+Vector3(.0,.266,.054),Vector3(.43,.037,.014),FLOWER)
		for i in 4:panel(site,at+Vector3(-.141+i*.06,.182-i*.061,.062),Vector3(.049,.037,.006),SCARLET,.61,Vector3(.0,.0,-.221))

func wall_clock(z:float)->void:
	var p:=Vector3(0.,2.754,z+.135)
	pipe(site,p,.63,.092,CORD,FLAT)
	pipe(site,p+Vector3.BACK*.054,.593,.041,BRASS,FLAT,.513)
	pipe(site,p+Vector3.BACK*.081,.543,.022,FOAM,FLAT,.704)
	for i in 12:
		var a:=float(i)*PI/6.
		var d:=Vector3(sin(a),cos(a),0.)
		rod(site,p+Vector3.BACK*.101+d*(.18 if i%3==0 else .213),p+Vector3.BACK*.101+d*.247,.022 if i%3==0 else .012,INK,.63)
	for hand in [[-.314,.208,.021],[-.026,.139,.036],[2.67,.191,.009]]:
		var d:=Vector3(sin(hand[0]),cos(hand[0]),0.)
		rod(site,p+Vector3.BACK*.12-d*.025,p+Vector3.BACK*.123+d*hand[1],hand[2],SCARLET if hand[0]>0. else CORD,.64)
	pipe(site,p+Vector3.BACK*.141,.051,.022,BRASS,FLAT,.53)

func tube_lamp(x:float,z:float,colour:Color,power:float,reach:float,w:=1.36)->OmniLight3D:
	var at:=Vector3(x,2.902,z)
	for n in [-1.,1.]:
		panel(site,at+Vector3(n*.361*w,.159,0),Vector3(.018,.299,.018),INK)
	panel(site,at+Vector3.UP*.034,Vector3(w+.109,.127,.299),INK,.541)
	panel(site,at,Vector3(w+.061,.093,.29),STEEL,.54)
	panel(site,at-Vector3.UP*.051,Vector3(w,.035,.271),MILK,.697)
	for d in [-.065,.065]:
		panel(site,at+Vector3(0,-.097,d),Vector3(w-.07,.063,.051),colour,2.)
	for grip in [-1.,1.]:
		panel(site,at+Vector3(grip*(w*.5-.028),-.082,0.),Vector3(.068,.123,.235),METAL,.54)
	return lamp(site,at-Vector3.UP*.22,power,reach,colour)

func cup(at:Vector3,color:Color)->void:
	pipe(site,at+Vector3.UP*.071,.178,.136,color,Vector3.ZERO,.684)
	pipe(site,at+Vector3.UP*.142,.19,.009,TEAL,Vector3.ZERO,.7)
	pipe(site,at+Vector3.UP*.149,.161,.007,INK)
	pipe(site,at+Vector3.UP*.063,.181,.027,FLOWER,Vector3.ZERO,.692)
	for h in [.036,.117]:pipe(site,at+Vector3(.12,h,.0),.018,.074,color,ROUND,.694)
	pipe(site,at+Vector3(.157,.077,.0),.018,.079,color,Vector3.ZERO,.696)

func thermos(at:Vector3,color:Color)->void:
	pipe(site,at+Vector3.UP*.238,.198,.446,color,Vector3.ZERO,.681)
	for h in [.036,.409]:pipe(site,at+Vector3.UP*h,.213,.032,BRASS)
	for h in [.158,.311]:pipe(site,at+Vector3(.13,h,0.),.026,.089,WALL,ROUND)
	pipe(site,at+Vector3(.178,.234,0.),.027,.177,WALL)
	pipe(site,at+Vector3.UP*.476,.146,.079,CREAM,Vector3.ZERO,.704)
	pipe(site,at+Vector3.UP*.546,.112,.065,UMBER,Vector3.ZERO,.286)

func furniture(z:float,second:bool)->void:
	# Low drawers, scratched wood, low desk shade, mug and a second setting.
	var p:=Vector3(2.332,.0,z+.623)
	solid(site,p+Vector3.UP*.432,Vector3(1.608,.865,.826))
	panel(site,p+Vector3.UP*.831,Vector3(1.66,.071,.837),PINE,.262)
	for side in [-1.,1.]:
		for front in [-1.,1.]:
			panel(site,p+Vector3(.721*side,.403,.34*front),Vector3(.081,.802,.081),OAK,.277)
		panel(site,p+Vector3(side*.373,.677,.308),Vector3(.72,.215,.103),UMBER,.262)
		panel(site,p+Vector3(side*.373,.677,.364),Vector3(.656,.158,.024),PINE,.261)
		pipe(site,p+Vector3(side*.373,.676,.409),.029,.147,BRASS,ROUND)
	panel(site,p+Vector3(.18,.871,.0),Vector3(1.078,.008,.623),COTTON,.607)
	var tray:=p+Vector3(.0,.892,.048)
	cup(tray+Vector3(.399,0.,.121),MILK)
	thermos(tray+Vector3(.07,.0,-.149),SCARLET)
	if second:
		cup(tray+Vector3(.019,.0,.192),MILK)
		var stool:=Vector3(2.67,.238,z+1.519)
		solid(site,stool,Vector3(.472,.477,.465))
		panel(site,stool+Vector3.UP*.211,Vector3(.503,.065,.504),PINE,.263)
		for side in [-1.,1.]:
			for front in [-1.,1.]:panel(site,stool+Vector3(.177*side,-.027,.178*front),Vector3(.054,.426,.067),OAK,.265)
		# Matching cloth lunch satchel on the pulled-out stool.
		panel(site,stool+Vector3(.026,.37,.0),Vector3(.373,.242,.317),FLOWER,.618)
		for side in [-.106,.106]:
			panel(site,stool+Vector3(side,.377,.0),Vector3(.03,.262,.336),CHALK,.637)
		rod(site,stool+Vector3(-.114,.498,0.),stool+Vector3(.119,.498,0.),.029,INK)
	var t:=p+Vector3(-.523,.883,.02)
	pipe(site,t,.299,.034,TEAL)
	rod(site,t,t+Vector3(.123,.312,0.),.034,BRASS)
	rod(site,t+Vector3(.123,.312,0.),t+Vector3(-.076,.494,0.),.032,BRASS)
	for h in 4:
		pipe(site,t+Vector3(-.078,.463-.032*h,0.),.167+.039*h,.043,MOSS,Vector3.ZERO,.706)
	pipe(site,t+Vector3(-.078,.352,0.),.301,.025,ORANGE,Vector3.ZERO,.677)
	panel(site,t+Vector3(-.078,.323,0.),Vector3(.159,.053,.119),ORANGE,1.5)
	lamp(site,t+Vector3(.021,.289,.156),1.763,2.531,ORANGE)

func cot(z:float)->void:
	var p:=Vector3(-2.389,.0,z+2.027)
	solid(site,p+Vector3.UP*.589,Vector3(1.224,1.18,2.183))
	for end in [-1.,1.]:
		for side in [-1.,1.]:
			pipe(site,p+Vector3(side*.567,.611,end*1.029),.069,1.222,METAL)
			pipe(site,p+Vector3(side*.567,.021,end*1.029),.105,.042,RUBBER)
		for height in [.251,.914,1.159]:
			pipe(site,p+Vector3(.0,height,end*1.029),.049,1.144,METAL,ROUND)
		for rail in 7:pipe(site,p+Vector3(-.453+rail*.15,1.043,end*1.029),.021,.24,METAL)
	panel(site,p+Vector3.UP*.358,Vector3(1.161,.157,2.07),STEEL,.549)
	panel(site,p+Vector3.UP*.484,Vector3(1.171,.124,1.994),CREAM,.608)
	panel(site,p+Vector3(0.,.619,-.711),Vector3(.892,.147,.349),FOAM,.628,Vector3(.022,.103,.004))
	panel(site,p+Vector3(.0,.573,.188),Vector3(1.146,.108,1.471),COTTON,.619)
	panel(site,p+Vector3(.0,.681,.733),Vector3(1.098,.163,.46),MOSS,.606)
	panel(site,p+Vector3(.0,.805,.741),Vector3(1.077,.101,.432),MOSS,.637)
	for i in 8:panel(site,p+Vector3(.586,.451,.158*i-.41),Vector3(.036,.306+.023*sin(3.*i),.181),COTTON.lerp(TEAL,.043*i),.625,Vector3(.018,.062*sin(4*i),.026))
	for side in [.31,.68]:
		pipe(site,p+Vector3(.648,.042,side),.19,.064,INK)
		panel(site,p+Vector3(.644,.052,side),Vector3(.38,.056,.164),TEAL,.635)
		panel(site,p+Vector3(.628,.115,side),Vector3(.126,.093,.173),STEEL,.62)

func locker(p:Vector3,turn:float,colour:Color,column:int)->void:
	var parent_rot:=Vector3(.0,turn,.0)
	var face:=Vector3.BACK.rotated(Vector3.UP,turn)
	var side:=Vector3.RIGHT.rotated(Vector3.UP,turn)
	panel(site,p+Vector3.UP*1.071,Vector3(.765,2.142,.717),INK,.501,parent_rot)
	for pair in [-1.,1.]:
		var door:Vector3=p+Vector3.UP*1.101+face*.367+side*.184*pair
		panel(site,door,Vector3(.351,2.013,.029),colour,.799,parent_rot)
		for y in [-.804,.816]:
			for i in 4:panel(site,door+Vector3.UP*(y-.036*i)+face*.023,Vector3(.238,.014,.021),INK,.533,parent_rot)
		panel(site,door-side*.098*pair+face*.023,Vector3(.057,.19,.041),METAL,.53,parent_rot)
		panel(site,door+Vector3.UP*.491+face*.025,Vector3(.168,.074,.032),MILK if (column+int(pair))%3!=0 else CAP,.68,parent_rot)

func room(z:float,second:bool)->void:
	gate_wall(z)
	furniture(z,second)
	cot(z)
	window(X-.019,z+4.388,2.479)
	for i in 2:locker(Vector3(-2.78,0.,z+4.66+i*.797),HALF,TEAL if i==1 else MOSS,i)
	solid(site,Vector3(-2.771,1.089,z+5.056),Vector3(.822,2.171,1.61))
	# Linen rails and seams carry across both rooms.
	for x in [-2.74,-2.551]:
		pipe(site,Vector3(x,2.774,z+3.359),.058,6.50,METAL,FLAT)
		for n in 4:pipe(site,Vector3(x,2.774,z+.855+1.6*n),.094,.088,STEEL,FLAT)
	for n in 8:
		var p:=Vector3(2.984,.39,z+3.475+n*.21)
		panel(site,p,Vector3(.316,.77,.125),METAL,.511)
		for h in [.176,-.172]:pipe(site,p+Vector3.UP*h,.075,.248,STEEL,FLAT)
	solid(site,Vector3(2.989,.407,z+4.21),Vector3(.34,.81,1.724))
	tube_lamp(-.18,z+3.724,Color("#acd7d0"),1.207,5.289)
	lamp(site,Vector3(2.508,1.695,z+4.481),.768,3.948,NIGHT)
	lamp(site,Vector3(-1.454,2.314,z+1.563),.746,3.21,Color("#d6d7be"))

func laundry()->void:
	# The lockers form a single short island, not a second set of doors.
	block(site,Vector3(0,1.473,-5.),Vector3(1.899,2.946,3.443),MOSS,.2)
	for i in 4:
		locker(Vector3(-.623,0.,-3.802-.79*i),-HALF,STEEL if i%2 else TEAL,i)
		locker(Vector3(.623,0.,-3.802-.79*i),HALF,TEAL if i%2 else STEEL,i)
	for z in [-3.274,-6.726]:
		var front:=1. if z> -5 else -1.
		var turn:=.0 if z> -5. else PI
		var at:=Vector3(0,1.796,z+front*.037)
		plaque(site,at,Vector2(1.61,.42),"交班出口" if z> -5. else "回宿舍","HANDOVER" if z> -5. else "TO DORM",.00507,turn)
		panel(site,at+Vector3(.0,.401,front*.055),Vector3(.681,.067,.111),NIGHT if z> -5. else ORANGE,2.)
		for level in range(4):
			panel(site,at+Vector3(0.,-.526-level*.187,front*.052),Vector3(1.444,.173,.127),STEEL,.529)
			pipe(site,at+Vector3(.0,-.515-level*.187,front*.113),.032,1.238,INK,ROUND)
	# On the west route the wire runs past a turned-off electric meter.
	for x in [-3.139,-3.028]:
		pipe(site,Vector3(x,2.581,-4.973),.068,9.716,COPPER,FLAT)
		for j in 7:
			pipe(site,Vector3(x,2.581,-.68-1.421*j),.093,.076,TEAL,FLAT)
	for count in 4:
		var p:=Vector3(-3.109,1.674,-3.597-count*.913)
		block(site,p,Vector3(.311,1.127,.764),STEEL,.748)
		panel(site,p+Vector3(.166,.127,0.),Vector3(.041,.537,.51),INK,.542)
		pipe(site,p+Vector3(.211,.137,0.),.376,.091,CREAM,ROUND,.687)
		var start:=p+Vector3(.262,.137,.0)
		rod(site,start,start+Vector3(0.,.13,-.056-count*.013),.019,FLOWER)
		for side in [-.126,.126]:
			pipe(site,p+Vector3(0.,-.91,side),.046,.81,BRASS)
			panel(site,p+Vector3(.182,-.324,side),Vector3(.07,.106,.101),FLOWER if side<0. else CORD,.762)
	# The east route looks out over sleeping neighbours. The linen is still.
	window(X-.019,-5.,4.899)
	pipe(site,Vector3(2.919,2.665,-5.),.031,5.36,BRASS,FLAT)
	for i in 3:
		var z:float=-3.348-1.521*i
		rod(site,Vector3(2.923,2.686,z),Vector3(2.923,2.43,z+.412),.022,METAL)
		rod(site,Vector3(2.923,2.686,z),Vector3(2.923,2.43,z-.412),.022,METAL)
		pipe(site,Vector3(2.923,2.43,z),.022,.83,METAL,FLAT)
		for k in 7:
			var tint:Color=[MILK,COTTON,Color("#cdaf86")][i]
			panel(site,Vector3(2.924+cos(2.51*k)*.032,1.777,z-.312+k*.103),Vector3(.041,1.359+.052*cos(2.32*k),.123),tint.lerp(TEAL,.055*(k%2)),.639,Vector3(.0,.0,.023))
			panel(site,Vector3(2.906+cos(2.51*k)*.032,1.208,z-.312+k*.103),Vector3(.045,.081,.117),TEAL,.627)
	thermal_bench()
	tube_lamp(-2.118,-4.667,Color("#f2bd7b"),1.267,4.157,.873)
	tube_lamp(2.116,-5.411,Color("#91b4c2"),.726,4.66,.873)
	tube_lamp(0.,-1.586,Color("#e1d4af"),1.465,4.066,1.156)
	tube_lamp(.113,-8.111,Color("#c3dad0"),1.207,4.122)
	plaque(site,Vector3(0.,2.748,-.148),Vector2(1.799,.43),"夜班宿舍","NIGHT ROOM",.00531,PI)
	plaque(site,Vector3(0.,2.743,Latch.REPEAT+.151),Vector2(1.84,.43),"交班出口","HANDOVER",.00531)
	for side in [-1.,1.]:
		for z in [-1.646,-8.414]:
			panel(site,Vector3(side*2.109,.011,z),Vector3(1.668,.009,.059),LIN,.719)
			panel(site,Vector3(side*2.109,.009,z+.128),Vector3(1.662,.007,.032),LIN,.719)

func thermal_bench()->void:
	var p:=Vector3(2.809,.432,-5.064)
	block(site,p,Vector3(.644,.859,3.316),STEEL,.796)
	panel(site,p+Vector3(0.,.418,0.),Vector3(.702,.095,3.407),MILK,.686)
	for z in [-1.25,.0,1.25]:
		var q:=p+Vector3(0.,.522,z)
		pipe(site,q,.527,.106,TEAL,Vector3.ZERO,.671)
		pipe(site,q+Vector3.UP*.052,.561,.03,CREAM,Vector3.ZERO,.681)
		pipe(site,q+Vector3.UP*.072,.494,.013,COLD,Vector3.ZERO,.684)
		pipe(site,q+Vector3(.215,.235,.0),.06,.362,METAL)
		pipe(site,q+Vector3(.09,.406,.0),.058,.306,METAL,ROUND)
		pipe(site,q+Vector3(-.063,.371,.0),.063,.093,METAL)
	thermos(p+Vector3(-.011,.482,.491),MOSS)

func egress()->void:
	divide(0.,7.024,6.51,.186)
	divide(.0,-32.12,6.54,.208)
	for s in [-1.,1.]:
		divide(2.194*s,-21.841,.83,10.367,STEEL,TEAL)
		for y in [.616,1.013]:
			pipe(site,Vector3(1.64*s,y,-21.754),.071,9.443,METAL,FLAT)
		for t in 12:
			pipe(site,Vector3(1.64*s,.538,-17.1-.869*t),.049,1.061,TEAL)
		solid(site,Vector3(1.679*s,.602,-21.754),Vector3(.117,1.199,9.506))
		# The last threshold is one ordinary, open wire vestibule.
		block(site,Vector3(s*1.477,1.311,-22.354),Vector3(.525,2.619,.208),TEAL,.517)
		for h in [.224,1.012,2.38]:
			panel(site,Vector3(s*1.478,h,-22.354),Vector3(.573,.051,.249),METAL,.534)
		for i in 5:pipe(site,Vector3(s*1.484,1.317,-23.113+i*.157),.049,2.637,METAL)
		for k in 3:
			var near_z:float=-24.751+k*2.71
			panel(site,Vector3(1.716*s,1.238,near_z),Vector3(.113,2.48,.104),METAL,.52)
			panel(site,Vector3(1.725*s,2.397,near_z-.169),Vector3(.112,.111,.112),ORANGE if s<0 else NIGHT,1.4)
	block(site,Vector3(0.,2.726,-22.354),Vector3(3.474,.793,.261),INK,.461)
	plaque(site,Vector3(.0,2.662,-22.197),Vector2(1.968,.484),"交班出口","HANDOVER",.0061,.0,JADE)
	for slot in 6:
		panel(site,Vector3(.0,.008,-22.252-.062*slot),Vector3(2.435,.017,.039),METAL,.552)
	# The actual threshold lies under the sign. Beyond it a receding service
	# gallery bends around an unstaffed handover window; no barred dead end.
	divide(-1.482,-29.107,3.531,.251,STEEL,TEAL)
	divide(.183,-30.624,.198,2.887,STEEL,TEAL)
	var desk:=Vector3(-.806,1.017,-28.939)
	panel(site,desk+Vector3(.0,.628,.0),Vector3(1.627,1.271,.08),TEAL,.953)
	panel(site,desk+Vector3(.0,.075,.118),Vector3(1.743,.095,.315),OAK,.269)
	for side in [-1.,1.]:panel(site,desk+Vector3(.796*side,.64,.045),Vector3(.048,1.293,.122),INK)
	panel(site,desk+Vector3(.0,1.241,.064),Vector3(1.727,.126,.124),STEEL,.54)
	thermos(desk+Vector3(.441,.124,.137),SCARLET)
	cup(desk+Vector3(.073,.124,.141),MILK)
	cup(desk+Vector3(-.205,.124,.141),MILK)
	for s in [-1.,1.]:
		panel(site,Vector3(.815*s,.003,-25.566),Vector3(.061,.009,6.119),LIN,.717)
		panel(site,Vector3(.815*s,.003,-20.892),Vector3(.061,.009,2.677),LIN,.717)
	tube_lamp(.404,-18.714,ORANGE,1.886,3.929,1.032)
	tube_lamp(.0,-21.742,NIGHT,1.109,3.948,1.02)
	tube_lamp(.0,-24.713,Color("#b4caba"),1.284,4.072,1.138)
	tube_lamp(.0,-27.182,ORANGE,1.197,4.793,.901)
	lamp(site,Vector3(1.467,1.241,-29.695),1.777,3.735,NIGHT)

func build_rooms()->void:
	block(site,Vector3(.0,-.146,-12.501),Vector3(6.554,.293,39.458),LIN,.085)
	block(site,Vector3(.0,H+.113,-12.501),Vector3(6.54,.226,39.458),STEEL,.367)
	for s in [-1.,1.]:divide(s*(X+.091),-12.501,.182,39.458)
	room(0.,false)
	laundry()
	gate_wall(Latch.REPEAT,false)
	room(Latch.FAR,true)
	egress()
