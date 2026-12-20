extends "res://returntube/fixture.gd"
## Authoring source; only freeze.gd references this class.
const H:=4.26
const PUTTY:=Color("#b4ab91")
const GLAZE:=Color("#395a53")
const MOSS:=Color("#445048")
const PASS:=Color("#4b5550")
const MIST:=Color("#bec1a9")
const TEA:=Color("#b78048")

func wall(x:float,z:float,w:float,d:float,surface:=PUTTY)->void:
	var p:=Vector3(x,.0,z)
	block(site,p+Vector3.UP*2.13,Vector3(w,H,d),surface,.211)
	panel(site,p+Vector3.UP*.702,Vector3(w+.021,1.405,d+.021),GLAZE,.188)
	panel(site,p+Vector3.UP*1.39,Vector3(w+.047,.106,d+.047),STEAM,.377)
	panel(site,p+Vector3.UP*1.461,Vector3(w+.039,.024,d+.039),MIST,.728)
	panel(site,p+Vector3.UP*.124,Vector3(w+.068,.248,d+.068),PITCH,.362)
	panel(site,p+Vector3.UP*3.954,Vector3(w+.084,.612,d+.084),MOSS,.295)

func fluorescent(p:Vector3,w:float,amber:bool,energy:float,reach:float,on:=true)->void:
	panel(site,p,Vector3(w,.141,.398),ENAMEL,.325)
	panel(site,p+Vector3.DOWN*.079,Vector3(w-.059,.048,.379),TIN,.53)
	for s:float in [-1.,1.]:
		var side:=p+Vector3.RIGHT*(s*(w*.5-.059))
		rod(site,side+Vector3.UP*.048,Vector3(side.x,H,side.z),.024,PITCH,.425)
		panel(site,side+Vector3.DOWN*.106,Vector3(.094,.191,.412),SLATE,.373)
		var tube_at:=p+Vector3(.0,-.158,s*.084)
		pipe(site,tube_at,.076,w-.16,HALO if amber else FLUOR,AX,.992 if on else .462)
	if on:
		lamp(site,p+Vector3.DOWN*.367,energy,reach,Color("#ffc893") if amber else Color("#add3c9"))
		bulbs+=1

func hoist()->void:
	var p:=C.GATE
	var gate:=joint(site,"Service",p,true) as AnimatableBody3D
	solid(gate,Vector3(.0,1.4,.0),Vector3(2.308,2.8,.198))
	panel(gate,Vector3(.0,1.4,.0),Vector3(2.302,2.8,.186),PITCH,.347)
	for i in 16:
		var q:=Vector3(.0,.118+i*.173,.105)
		panel(gate,q,Vector3(2.274,.158,.045),STEAM if i%5 else ENAMEL,.318)
		panel(gate,q+Vector3(.0,-.059,.027),Vector3(2.264,.026,.043),SLATE,.477)
		for s:float in [-1.,1.]:
			pipe(gate,q+Vector3(s*.997,.032,.038),.053,.023,TIN,AZ,.544)
	for i in 11:panel(gate,Vector3((i-5)*.192,.127,.153),Vector3(.129,.204,.026),BRONZE,.59,Vector3(.0,.0,-.43))
	panel(gate,Vector3(.0,.034,.136),Vector3(2.286,.068,.137),PITCH,.416)
	plaque(gate,Vector3(.0,1.712,.153),Vector2(1.564,.337),"交 班 通 道","STAFF PASSAGE",.00497)
	for s:float in [-1.,1.]:
		var e:=p+Vector3(1.197*s,1.409,.0)
		block(site,e,Vector3(.093,2.817,.596),PITCH,.404)
		panel(site,e+Vector3.BACK*.298,Vector3(.115,2.834,.051),TIN,.545)
		for n in 7:pipe(site,e+Vector3(.0,-1.227+n*.407,.34),.061,.039,BRONZE,AZ,.53)
	block(site,p+Vector3.UP*3.53,Vector3(2.478,1.464,.873),MOSS,.339)
	panel(site,p+Vector3(.0,2.981,.49),Vector3(2.594,.446,.327),ENAMEL,.359)
	for n in 5:panel(site,p+Vector3(.0,2.864+.046*n,.659),Vector3(2.321,.017,.027),TIN,.542)
	plaque(site,p+Vector3(.0,3.481,.49),Vector2(1.843,.382),"总 务 处","GENERAL AFFAIRS",.00531)
	for n in 3:panel(site,p+Vector3(.0,.005,.593+.127*n),Vector3(2.246,.011,.043),PAPER,.785)
	var flag:=joint(site,"Permit",p+Vector3(-.943,2.71,.446))
	panel(flag,Vector3(.0,-.158,.0),Vector3(.326,.322,.039),BRONZE,.55)
	hole(flag,Vector3(.0,-.158,.024),true,.213,IVORY,PITCH)

func pigeon(p:Vector3,s:float,section:int,locked:=true)->void:
	# Deep mail bins: mixed pull rings, crockery tabs and stopped chutes.
	var facing:=Vector3.RIGHT*(-s)
	block(site,p+Vector3.UP*1.392,Vector3(.789,2.784,2.049),ENAMEL,.33)
	var board:=p+facing*.406
	panel(site,board+Vector3.UP*1.414,Vector3(.051,2.693,1.971),PITCH,.417)
	for k in 4:
		for j in 5:
			var n:=section*7+k*11+j*17
			var t:=board+Vector3(.0,.457+j*.474,-.728+k*.49)
			var skip:=(n%11==2 or n%13==7)
			if skip:
				for page in n%4+1:
					var q:=t+facing*(.081+.013*page)+Vector3(.0,-.148+page*.039,.0)
					panel(site,q,Vector3(.216,.028,.329),PAPER if page%2 else PUTTY,.792,Vector3(.039,.055*page,.0))
				continue
			var latch:=t+facing*.053
			panel(site,latch,Vector3(.072,.411,.444),GLAZE if n%5 else SLATE,.329)
			panel(site,latch+facing*.041+Vector3.UP*.078,Vector3(.024,.101,.286),LEATHER,.443)
			panel(site,latch+facing*.057+Vector3.UP*.078,Vector3(.015,.078,.259),PAPER if n%6 else TWINE,.786)
			panel(site,latch+facing*.067+Vector3(.0,.079,.035),Vector3(.011,.011,.138),SLATE,.424)
			pipe(site,latch+facing*.062+Vector3.DOWN*.082,.081,.082,BRONZE if n%3 else TIN,AX,.537)
			drawers+=1
		for row in 6:
			panel(site,board+Vector3(.0,.219+.474*row,-.728+k*.49)+facing*.079,Vector3(.155,.034,.465),STEAM,.399)
	if locked:
		for i in 2:
			panel(site,board+Vector3(.0,1.455,(-.51+i*1.134))+facing*.192,Vector3(.039,2.441,.073),LEATHER,.44,Vector3(.076-.138*i,.0,.0))
	pipe(site,board+Vector3.UP*2.816,.081,2.034,BRONZE,Vector3(HALF_PI,.0,.0),.523)

const HALF_PI:=PI*.5
func chronometer(p:Vector3)->void:
	pipe(site,p,.934,.125,LEATHER,AZ,.418)
	pipe(site,p+Vector3.BACK*.067,.881,.045,BRONZE,AZ,.535)
	pipe(site,p+Vector3.BACK*.097,.803,.029,PAPER,AZ,.751)
	for n in 12:
		var t:=n*TAU/12.
		var at:=p+Vector3(sin(t)*.341,cos(t)*.341,.119)
		panel(site,at,Vector3(.033 if n%3==0 else .017,.087 if n%3==0 else .058,.015),PITCH,.452,Vector3(.0,.0,-t))
	var hub:=p+Vector3.BACK*.14
	for t:float in [57.*TAU/60.,11.95*TAU/12.]:
		var length:=.328 if t<6.1 else .225
		rod(site,hub,hub+Vector3(sin(t)*length,cos(t)*length,.0),.021 if length>.3 else .035,PITCH,.404)
	pipe(site,hub,.061,.028,MAROON,AZ,.627)

func foreman(p:Vector3)->void:
	block(site,p+Vector3.UP*.473,Vector3(2.853,.946,1.424),SLATE,.35)
	panel(site,p+Vector3.UP*.924,Vector3(2.898,.133,1.47),LEATHER,.445)
	panel(site,p+Vector3.UP*.988,Vector3(2.833,.032,1.424),TWINE,.518)
	for n in 4:
		var at:=p+Vector3(-.982+n*.658,.506,.723)
		panel(site,at,Vector3(.584,.679,.029),STEAM,.347)
		panel(site,at+Vector3(.0,.158,.031),Vector3(.302,.047,.06),BRONZE,.533)
	for stack in 3:
		for i in 5-stack:
			panel(site,p+Vector3(-1.069+stack*.584,1.034+.05*i,.138-.138*stack),Vector3(.496,.047,.645),PAPER if i%2 else TWINE,.73,Vector3(.0,sin(2.34*stack+i)*.12,.0))
	var flask:=p+Vector3(.832,1.016,.085)
	pipe(site,flask+Vector3.UP*.314,.269,.628,MAROON,Vector3.ZERO,.623)
	for j in 5:pipe(site,flask+Vector3.UP*(.072+.031*j),.275,.009,BRONZE)
	pipe(site,flask+Vector3.UP*.641,.207,.068,TIN)
	pipe(site,flask+Vector3.UP*.712,.172,.079,LEATHER)
	var cup:=flask+Vector3(.341,.0,.167)
	pipe(site,cup+Vector3.UP*.106,.223,.212,IVORY,Vector3.ZERO,.621)
	pipe(site,cup+Vector3.UP*.207,.234,.024,STEAM)
	pipe(site,cup+Vector3.UP*.224,.188,.007,LEATHER)
	plaque(site,p+Vector3(.0,1.418,-.37),Vector2(2.478,.462),"楼号撤了。检修单照送。","Address retired. Keep sending work orders.",.00471)

func machine()->void:
	wall(-1.32,-1.12,11.78,.487)
	wall(7.223,-.64,.553,1.439)
	block(site,Vector3(.0,1.923,-.649),Vector3(8.902,3.846,.531),ENAMEL,.317)
	panel(site,Vector3(.0,1.976,-.364),Vector3(8.685,3.395,.032),SLATE,.297)
	for n in 14:
		var x:=-4.074+n*.624
		panel(site,Vector3(x,.488,-.135),Vector3(.587,.761,.471),STEAM if n%2 else ENAMEL,.322)
		for k in 4:panel(site,Vector3(x,.244+.061*k,.112),Vector3(.387,.031,.025),PITCH,.413)
		for j in 2:pipe(site,Vector3(x+(-.221+.442*j),.788,.12),.039,.021,BRONZE,AZ,.537)
	# The continuous housing prevents walking through the channels or
	# climbing onto their shelf, including from the staff corridor.
	solid(site,Vector3(.0,1.909,-.045),Vector3(8.891,3.819,.561))
	solid(site,Vector3(.0,.584,.358),Vector3(.945,1.168,.254))
	block(site,Vector3(-4.51,1.934,-.615),Vector3(.16,3.868,1.397),SLATE,.359)
	for n in 2:
		var x:=-2.407-.724*n
		var p:=Vector3(x,1.642,-.226)
		panel(site,p,Vector3(.656,2.118,.182),STEAM,.361)
		panel(site,p+Vector3(.0,.0,.101),Vector3(.579,2.01,.035),PITCH,.409)
		for i in 6:
			var q:=p+Vector3(.0,.794-.307*i,.122)
			panel(site,q,Vector3(.463,.247,.056),SLATE,.316)
			pipe(site,q+Vector3(-.115,.007,.076),.12,.107,BRONZE,AZ,.546)
			for k in 3:panel(site,q+Vector3(.095,.055-.059*k,.036),Vector3(.181,.035,.037),PAPER if k==0 and i==3 else GLAZE,.661)
	for i in 5:
		var q:=Vector3(-4.165+i*.131,2.057,-.124)
		pipe(site,q,.086,2.622,COPPER if i%2 else LEATHER)
		for n in 3:pipe(site,q+Vector3.UP*(n-.957),.117,.057,TIN)
	chronometer(Vector3(-2.84,3.261,-.084))
	plaque(site,Vector3(.0,3.551,-.112),Vector2(3.353,.461),"岭 川 市　／　退 件 室","LINGCHUAN   /   RETURN OFFICE",.00657)
	for p:float in [-4.283,4.275]:
		panel(site,Vector3(p,1.946,.031),Vector3(.179,3.793,.264),PITCH,.411)
		for n in 7:pipe(site,Vector3(p,.367+.521*n,.166),.065,.043,TIN,AZ,.54)
	mouth(1)
	mouth(2)
	basket()
	can()
	pair()
	# Housing above the sealed letter slot masks the raised carbon strip.
	panel(site,C.MAIL+Vector3(.0,.481,.08),Vector3(.611,.288,.318),LEATHER,.449)
	hoist()

func roof()->void:
	panel(site,Vector3(.0,H+.079,.12),Vector3(15.438,.16,29.33),MOSS,.253)
	for k in 13:
		var p:=Vector3(.0,H-.244,13.671-2.255*k)
		panel(site,p,Vector3(14.913,.433,.147),PASS,.235)
		for s:float in [-1.,1.]:
			panel(site,p+Vector3(5.886*s,-.34,.0),Vector3(1.849,.071,.119),SLATE,.442)
			for n in 3:
				var at:=p+Vector3((5.372+.345*n)*s,-.183,.0)
				pipe(site,at,.166+.046*n,2.254,COPPER if n==1 else PITCH,AZ,.503)
				pipe(site,at,.223+.046*n,.092,BRONZE if n==1 else STEAM,AZ,.548)
	for i in 5:
		var p:=Vector3(-2.86+i*1.43,3.78,6.947)
		pipe(site,p,.133,13.592,SLATE,AZ,.476)
		for k in 6:pipe(site,p+Vector3.BACK*(5.643-2.255*k),.174,.074,TIN,AZ,.55)

func layout()->void:
	block(site,Vector3(.0,-.172,.0),Vector3(15.17,.344,28.812),Color("#716e61"),.117)
	wall(.0,14.294,15.268,.374)
	wall(.0,-14.139,15.268,.418)
	for side:float in [-1.,1.]:
		wall(7.427*side,.0,.371,28.68)
		for i in 6:pigeon(Vector3(6.784*side,.0,1.727+2.091*i),side,i+int(side*3))
		for i in 3:pigeon(Vector3(6.784*side,.0,-2.83-2.091*i),side,i+1)
		for i in 5:
			panel(site,Vector3(1.492*side,.006,1.866+2.649*i),Vector3(.044,.009,2.563),PAPER,.648)
			panel(site,Vector3(1.638*side,.005,1.866+2.649*i),Vector3(.081,.008,2.563),PITCH,.545)
		for i in 2:
			var edge:=Vector3(3.693*side,.0,6.449+i*3.145)
			for n in 3:
				block(site,edge+Vector3.UP*(.401+.803*n),Vector3(1.261,.795,2.592),GLAZE if n%2 else LEATHER,.39)
				for j in 2:
					var q:=edge+Vector3(-side*.638,.4+.802*n,.536-1.23*j)
					panel(site,q,Vector3(.027,.334,.787),TWINE,.734)
					panel(site,q+Vector3(-side*.021,.0,.0),Vector3(.022,.087,.413),PITCH,.467)
					panel(site,q+Vector3(-side*.042,.0,.0),Vector3(.017,.061,.262),PAPER,.73)
	foreman(Vector3(-4.286,.0,2.821))
	roof()
	machine()
	# The rear staff route turns twice; the old bins behind the hoist have
	# household hardware rather than industrial seals.
	wall(1.647,-3.517,5.043,4.498)
	wall(2.218,-9.762,10.122,.32)
	wall(-6.309,-9.762,1.964,.32)
	wall(-5.362,-11.936,.251,4.385)
	wall(-2.713,-11.938,.25,4.389)
	for i in 4:
		var q:=Vector3(-.614+i*1.41,1.621,-9.563)
		panel(site,q,Vector3(1.306,2.331,.107),MAROON if i==2 else ENAMEL,.379)
		panel(site,q+Vector3(.0,.288,.07),Vector3(1.094,1.327,.046),SLATE,.379)
		panel(site,q+Vector3(.0,-.399,.133),Vector3(.665,.146,.112),LEATHER,.424)
		panel(site,q+Vector3(.0,-.396,.199),Vector3(.603,.12,.027),BRONZE,.546)
		pipe(site,q+Vector3(.469,-.607,.126),.123,.111,BRONZE,AZ,.536)
		for k in 3:rod(site,q+Vector3(-.438+k*.42,.983,.159),q+Vector3(-.262+k*.42,-.271,.147),.037,LEATHER,.453)
	plaque(site,Vector3(-4.041,2.657,-9.533),Vector2(2.352,.456),"总 务 处　／　交 班","HANDOVER",.00584)
	block(site,Vector3(-4.041,3.529,-9.748),Vector3(2.513,1.465,.341),SLATE,.315)
	for n in 3:panel(site,Vector3(-4.048,.006,C.ENDZ+.228-.118*n),Vector3(2.237,.01,.043),IVORY,.906)
	plaque(site,Vector3(-4.067,1.648,-13.819),Vector2(2.183,.486),"人 事 科","PERSONNEL",.00645)
	for p:Vector3 in [Vector3(.0,3.476,11.635),Vector3(.0,3.449,6.51),Vector3(5.211,3.415,3.365),Vector3(-4.248,3.315,3.124)]:
		fluorescent(p,2.26,p.x<0.,.977,6.16)
	fluorescent(Vector3(.0,3.654,1.617),3.329,false,1.24,5.814)
	fluorescent(Vector3(3.077,3.39,1.982),1.614,true,.7,4.23)
	fluorescent(Vector3(5.481,3.361,-3.339),1.611,true,.817,5.861)
	fluorescent(Vector3(2.927,3.376,-7.657),2.482,false,.872,5.517)
	fluorescent(Vector3(-2.743,3.359,-7.907),2.359,false,.611,4.93)
	fluorescent(Vector3(-4.074,3.237,-12.327),1.646,true,.923,4.246)
	fluorescent(Vector3(-4.346,3.429,-4.352),1.945,false,.0,4.3,false)
