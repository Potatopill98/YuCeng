extends "res://wallrain/shell.gd"
## All measurements in metres. The cart, hands, doors and loose caster are
## articulated once when baking. Gameplay changes parent transforms only.
const R:=preload("res://coldaisle/caster.gd")
const FX:=Vector3(HALF,0.,0.)
const FZ:=Vector3(0.,0.,HALF)
const WHITE:=Color("#dfebdf")
const ALU:=Color("#b6c7c5")
const WIRE:=Color("#94aaae")
const NAVY:=Color("#193142")
const CLIP:=Color("#da4324")
const LEAF:=Color("#328682")
const OAT:=Color("#e3ad61")
const CREAM:=Color("#ffe6a9")
const BLUE:=Color("#adf0ff")
const DARK:=Color("#101a1e")
const GOLD:=Color("#e3ac4d")
const NICKEL:=Color("#c4b69a")
const PALE:=Color("#f9f5da")
const STRAP:=Color("#754630")
const WHEEL:=Color("#273539")
var names:Array[String]=[]

func articulated(parent:Node3D,name:String,at:Vector3,physical:=false)->Node3D:
	var n:Node3D=motor(parent,at) if physical else part(parent,at)
	n.name=name
	names.append(name)
	return n

func caster(host:Node3D,number:int,pos:Vector3,worn:bool)->Node3D:
	var wheel:=articulated(host,"Wheel"+str(number),pos)
	pipe(wheel,Vector3.ZERO,2.*R.RADIUS,2.*R.TYRE_HALF,DARK,FZ,.24)
	pipe(wheel,Vector3.ZERO,.166,.072,WHEEL,FZ,.24)
	pipe(wheel,Vector3.ZERO,.129,.078,LEAF if worn else STEEL,FZ,.38)
	pipe(wheel,Vector3.ZERO,.059,.082,STEEL,FZ,.414)
	pipe(wheel,Vector3.ZERO,.024,.114,INK,FZ,.395)
	for side in [-.041,.041]:
		for j in 5:
			var q:=Vector3(0.,.05,.0).rotated(Vector3.RIGHT,j*TAU/5.)
			pipe(wheel,Vector3.RIGHT*side+q,.022,.008,DARK,FZ,.57)
		if worn:
			# Two daubs and a torn diagonal stripe on the ONE chipped tyre.
			var bar:=Vector3(.0,.113,.0).rotated(Vector3.RIGHT,.427)
			rod(wheel,Vector3.RIGHT*side+bar*.573,Vector3.RIGHT*side+bar,.031,GOLD,.88)
			pipe(wheel,Vector3(side,-.073,-.047),.026,.011,PALE,FZ,.87)
			pipe(wheel,Vector3(side,-.058,-.073),.013,.012,PALE,FZ,.87)
	if worn:
		for j in 3:
			var spot:=Vector3(.0,.117,.0).rotated(Vector3.RIGHT,.271+j*.151)
			rod(wheel,spot-Vector3.RIGHT*.039,spot+Vector3.RIGHT*.039,.021,GOLD,.887)
	return wheel

func yoke(body:Node3D,at:Vector3)->void:
	# Identical upright profile in the running cart and the service recess.
	for flank in [-.057,.057]:
		var edge:Vector3=at+Vector3.RIGHT*flank
		rod(body,edge,edge+Vector3(.0,.139,-.061),.028,ALU,.518)
		pipe(body,edge,.042,.019,STEEL,FZ,.394)
	var top:=at+Vector3(.0,.144,-.061)
	pipe(body,top,.144,.025,STEEL)
	pipe(body,top+Vector3.UP*.03,.097,.04,ALU)

func trolley()->void:
	var cart:=articulated(site,"EmptyCart",Vector3.ZERO,true) as AnimatableBody3D
	solid(cart,Vector3(.0,.578,.0),Vector3(.842,1.076,1.228))
	var wire:=articulated(cart,"Cage",Vector3.ZERO)
	for k in 4:
		var sign_x:=1. if k%2==1 else -1.
		var sign_z:=1. if k>=2 else -1.
		var centre:=Vector3(sign_x*R.HUB,R.RADIUS,sign_z*R.FORE)
		var fork:=cart as Node3D
		if k==1:fork=articulated(cart,"BentFork",centre)
		var at:=Vector3.ZERO if k==1 else centre
		yoke(fork,at)
		caster(fork,k,at,k==1)
	for dir in [-1.,1.]:
		rod(cart,Vector3(.332*dir,.323,-.541),Vector3(.332*dir,.323,.489),.051,ALU)
		rod(wire,Vector3(.333*dir,.317,.357),Vector3(.34*dir,1.034,.574),.048,ALU)
		rod(wire,Vector3(.333*dir,.332,-.412),Vector3(.345*dir,.524,-.388),.04,WIRE)
		rod(wire,Vector3(.31*dir,.474,-.467),Vector3(.345*dir,.507,.386),.039,WIRE)
		pipe(wire,Vector3(.345*dir,1.016,.567),.082,.057,LEAF,FZ,.72)
	for z in [-.54,-.383,.366,.477]:pipe(cart,Vector3(.0,.325,z),.037,.67,ALU,FZ)
	for j in 11:
		var u:=j/10.
		var h:=.495+.482*u
		var w:=.317+.079*u
		var fore:=-.452-.116*u
		var aft:=.327+.1*u
		var d:=.021 if j==0 or j==10 else .009
		for s in [-1.,1.]:
			rod(wire,Vector3(s*w,h,fore),Vector3(s*w,h,aft),d,ALU)
		for z in [aft,fore]:pipe(wire,Vector3(0.,h,z),d,w*2.+.014,ALU,FZ)
	for j in 14:
		var u:=j/13.
		for s in [-1.,1.]:
			rod(wire,Vector3(.317*s,.494,lerpf(-.452,.327,u)),Vector3(.396*s,.976,lerpf(-.568,.427,u)),.011,WIRE)
			var tip:=.427 if s>0. else -.568
			var foot:=.327 if s>0. else -.452
			rod(wire,Vector3((u-.5)*.634,.495,foot),Vector3((u-.5)*.792,.976,tip),.011,WIRE)
		pipe(wire,Vector3((u-.5)*.634,.485,-.061),.013,.791,STEEL,FX)
	for s in [-1.,1.]:
		var c:=Vector3(.397*s,.979,-.569)
		panel(wire,c,Vector3(.05,.062,.087),LEAF)
		panel(wire,c+Vector3(0.,-.038,.0),Vector3(.049,.016,.065),WHITE)
		rod(wire,c,c+Vector3(-.089*s,.0,.0),.037,LEAF)
		rod(wire,c,c+Vector3(.0,.0,.143),.037,LEAF)
	pipe(wire,Vector3(0.,1.022,.578),.049,.691,LEAF,FZ,.758)
	for s in [-1.,1.]:
		pipe(wire,Vector3(.274*s,1.022,.578),.055,.06,WHITE,FZ,.77)
		for i in 3:pipe(wire,Vector3((.13+i*.027)*s,1.022,.578),.055,.006,STEEL,FZ)
	var clamp_arm:=articulated(wire,"Brake",Vector3(.0,.948,.546))
	pipe(clamp_arm,Vector3.ZERO,.039,.525,GOLD,FZ,.882)
	for s in [-1.,1.]:
		rod(clamp_arm,Vector3(s*.251,.0,.0),Vector3(s*.263,.014,-.105),.022,NICKEL)
	# An actual bent Bowden cable echoes the bad caster all the way to the handle.
	var knots:=[Vector3(.312,.95,.483),Vector3(.415,.808,.337),Vector3(.424,.589,-.137),Vector3(.378,.363,-.493),Vector3(.356,.292,-.478)]
	for k in knots.size()-1:rod(wire,knots[k],knots[k+1],.016,GOLD)
	var flag:=articulated(wire,"Flag",Vector3(.373,.986,.408))
	panel(flag,Vector3(.0,.038,.0),Vector3(.065,.086,.036),CLIP,.87)
	panel(flag,Vector3(.0,.053,.019),Vector3(.062,.024,.006),WHITE,.907)
	pipe(wire,Vector3(.377,.943,.418),.082,.069,STEEL)
	var arms:=articulated(wire,"Grip",Vector3.ZERO)
	for dir in [-1.,1.]:
		var palm:=Vector3(.222*dir,1.028,.592)
		rod(arms,palm,palm+Vector3(.136*dir,.048,.372),.109,TEAL,.283)
		rod(arms,palm+Vector3(.044*dir,.014,.117),palm+Vector3(.14*dir,.046,.393),.134,TEAL,.294)
		# Overlap the forearm and elbow below the near edge of the camera.
		# The shoulder folds inward behind the eye rather than ending in a cap.
		var elbow:=palm+Vector3(.14*dir,.037,.385)
		var bend:=Vector3(.363*dir,1.051,1.271)
		rod(arms,elbow-Vector3(.021*dir,.006,.04),bend,.147,TEAL,.294)
		rod(arms,elbow-Vector3(.008*dir,.0,.007),elbow+Vector3(.004*dir,-.005,.038),.152,TEAL,.271)
		rod(arms,bend-Vector3(.0,.012,.046),Vector3(.222*dir,1.338,1.398),.161,TEAL,.289)
		rod(arms,palm+Vector3(.046*dir,.014,.122),palm+Vector3(.058*dir,.017,.153),.138,ALU,.49)
		rod(arms,palm+Vector3(.02*dir,.0,.056),palm+Vector3(.044*dir,.014,.122),.125,WHEEL,.263)
		rod(arms,palm+Vector3(.0,.004,-.012),palm+Vector3(.033*dir,.002,.082),.115,STRAP,.269)
		for j in 4:
			var q:=palm+Vector3((j-1.5)*.023*dir,.029,-.013)
			rod(arms,q+Vector3(.0,.003,.041),q+Vector3(.0,-.011,-.018),.031,NICKEL,.271)
			rod(arms,q+Vector3(.0,-.011,-.018),q+Vector3(.0,-.067,-.022),.029,STRAP,.27)
		rod(arms,palm+Vector3(-.066*dir,-.012,.012),palm+Vector3(-.026*dir,-.026,.06),.046,NICKEL,.269)

func shutter(i:int)->void:
	var z:float=-R.GATES[i]
	for s in [-1.,1.]:
		block(site,Vector3(3.429*s,2.108,z),Vector3(1.958,4.216,.642),NAVY,.496)
		for x in [2.41,2.542]:
			panel(site,Vector3(s*x,1.802,z),Vector3(.079,3.604,.368),ALU,.50)
		panel(site,Vector3(s*2.529,1.075,z+.343),Vector3(.234,2.15,.077),WHEEL,.24)
		for y in 7:
			panel(site,Vector3(2.529*s,.222+.288*y,z+.396),Vector3(.214,.111,.038),GOLD,.88,Vector3(.0,.0,-.32*s))
		pipe(site,Vector3(2.332*s,2.477,z+.195),.181,.083,WIRE,FX)
		pipe(site,Vector3(2.332*s,2.477,z+.236),.113,.042,DARK,FX)
	var roll:=articulated(site,"Gate"+str(i),Vector3(0.,.645,z),true) as AnimatableBody3D
	# A wire grille with a solid bottom member. Headroom when idle is only 0.645 m.
	solid(roll,Vector3(0.,1.524,0.),Vector3(4.912,3.048,.139))
	panel(roll,Vector3(0.,.047,0.),Vector3(4.833,.094,.149),RUBBER,.232)
	for h in [.124,.242,1.008,1.834,2.553,3.033]:
		panel(roll,Vector3(0.,h,0.),Vector3(4.83,.069,.118),BRASS,.535)
	for k in 30:
		var x:=-2.366+k*.163
		panel(roll,Vector3(x,1.544,.0),Vector3(.022,3.042,.046),WIRE,.522)
	for k in 14:panel(roll,Vector3(0.,.301+k*.199,.017),Vector3(4.83,.018,.028),STEEL,.541)
	for k in 16:
		panel(roll,Vector3(-2.176+k*.29,.169,.069),Vector3(.159,.091,.013),GOLD,.872,Vector3(.0,.0,-.351))
	block(site,Vector3(.0,3.544,z),Vector3(5.19,1.402,.781),NAVY,.456)
	for y in [2.887,3.443]:panel(site,Vector3(0.,y,z+.404),Vector3(5.121,.082,.114),BRASS,.509)
	plaque(site,Vector3(0.,3.164,z+.411),Vector2(3.624,.396),"面包房   /   静推" if i==0 else "冻库   /   静推","BAKERY   /   QUIET" if i==0 else "FREEZER   /   QUIET",.0065)
	var tab:=articulated(site,"Detector"+str(i),Vector3(.0,2.747,z+.416))
	panel(tab,Vector3.ZERO,Vector3(3.631,.143,.072),GOLD,.924+i*.024)
	for s in [-1.,1.]:
		panel(tab,Vector3(s*1.853,.0,.0),Vector3(.149,.282,.127),BRASS,.53)
		for j in 3:
			panel(tab,Vector3(s*(1.321+j*.162),.0,.041),Vector3(.054,.128,.016),DARK,.233,Vector3(.0,.0,s*.303))
	lamp(site,Vector3(.0,2.669,z+.93),.852,4.722,Color("#ffd49c"))

func repair()->void:
	# A sealed service recess. The axle is perpendicular to the player's sightline.
	block(site,Vector3(-1.369,2.11,-31.147),Vector3(5.354,4.222,.341),NAVY,.443)
	block(site,Vector3(.0,.456,-30.27),Vector3(2.666,.912,1.096),TEAL,.446)
	var p:=R.SHELF
	var post:=articulated(site,"Recess",p)
	post.rotation.y=-1.195
	caster(post,4,Vector3.ZERO,true)
	yoke(post,Vector3.ZERO)
	pipe(post,Vector3(.0,.387,-.061),.061,.389,STEEL)
	pipe(post,Vector3(.0,.546,-.061),.156,.074,ALU)
	pipe(post,Vector3(.0,.218,-.061),.084,.029,GOLD,Vector3.ZERO,.886)
	panel(site,p+Vector3(.0,.0,-.64),Vector3(1.448,1.29,.809),TEAL,.412)
	panel(site,p+Vector3.UP*.046-Vector3.BACK*.217,Vector3(1.384,1.302,.099),Color("#a69773"),.642)
	for d in [-1.,1.]:
		panel(site,p+Vector3(.673*d,.011,-.118),Vector3(.068,1.215,.245),ALU,.525)
		panel(site,p+Vector3(.363*d,.011,-.124),Vector3(.027,1.168,.054),WIRE,.525)
		for j in 11:
			pipe(site,p+Vector3(.411*d,-.516+j*.106,-.163),.022,.047,BRASS,FX)
	for h in [-.57,.59]:
		panel(site,p+Vector3(.0,h,-.12),Vector3(1.385,.063,.247),ALU,.52)
	for d in [-1.,1.]:
		# Two steel roller leaves retract without moving the player.
		var leaf:=articulated(site,"Lid"+str(int(d>0.)),p+Vector3(.311*d,.0,.108))
		panel(leaf,Vector3.ZERO,Vector3(.629,1.082,.053),STEEL,.441)
		for j in 9:panel(leaf,Vector3(-.271+j*.067,.0,.033),Vector3(.022,1.075,.026),WIRE,.547)
		panel(leaf,Vector3(-.261*d,.0,.056),Vector3(.031,1.076,.029),BRASS,.477)
	plaque(site,p+Vector3(0.,.795,.052),Vector2(1.63,.309),"坏轮已拆　停用","WHEEL REMOVED",.00473,0.,CREAM)
	plaque(site,p+Vector3(.0,-.783,.163),Vector2(1.677,.307),"空车入槽","EMPTY CART",.00516)
	for h in [1.05,2.04]:panel(site,Vector3(.0,h,p.z+.078),Vector3(1.172,.034,.031),CREAM,2.)
	lamp(site,p+Vector3(-.334,.371,.298),.57,2.23,Color("#ffb16f"))
	# Actual cut-out sidelight to the staff exit. No connection into a neighbour.
	block(site,Vector3(3.428,2.17,-31.148),Vector3(1.819,4.34,.578),NAVY,.474)
	block(site,Vector3(1.899,3.409,-31.148),Vector3(1.368,1.826,.617),STEEL,.482)
	var exit:=articulated(site,"Staff",Vector3(1.921,.0,-31.041),true) as AnimatableBody3D
	block(exit,Vector3(0.,1.333,.0),Vector3(1.298,2.668,.15),TEAL,.481)
	for k in 21:panel(exit,Vector3(0.,.09+k*.122,.084),Vector3(1.27,.027,.043),WIRE,.513)
	panel(exit,Vector3(0.,.119,.122),Vector3(1.245,.118,.054),GOLD,.88)
	plaque(site,Vector3(1.941,2.769,-30.781),Vector2(1.425,.406),"交班口","STAFF",.00687)
	for s in [-1.,1.]:
		block(site,Vector3(1.93+.725*s,2.,-33.164),Vector3(.174,4.,4.38),TEAL,.41)
		for y in [.175,.947,2.312]:
			panel(site,Vector3(1.93+.637*s,y,-33.164),Vector3(.047,.057,4.381),WIRE,.53)
	block(site,Vector3(1.933,2.,-35.362),Vector3(1.694,4.,.161),NAVY,.393)
	for h in [.141,.373]:
		panel(site,Vector3(1.93,.008,R.EXIT_Z+h-.259),Vector3(1.33,.016,.068),GOLD,.879)
	housing(Vector3(1.938,2.804,-33.496),.831,CREAM,1.793,4.9)
	for k in 3:
		panel(site,Vector3(1.953,2.218-k*.136,-35.271),Vector3(1.171-.273*k,.036,.047),CREAM,2.)
	for d in [-1.,1.]:
		var px:float=d*.932
		# A steel feed lip: the only mechanical stop on the polished end.
		panel(site,Vector3(px,.061,-29.522),Vector3(.106,.121,2.605),STEEL,.54)
		panel(site,Vector3(px,.123,-29.522),Vector3(.115,.023,2.606),GOLD,.869)
		panel(site,Vector3(px,.041,-28.198),Vector3(.14,.095,.134),WHEEL,.246)
		panel(site,Vector3(px,.028,-29.011),Vector3(.042,.027,2.64),WHITE,.88)
	panel(site,Vector3(.0,.104,-29.524),Vector3(1.86,.207,.129),RUBBER,.251)
	for i in 10:panel(site,Vector3(-.811+.176*i,.141,-29.446),Vector3(.089,.098,.024),GOLD,.886,Vector3(.0,.0,-.29))
