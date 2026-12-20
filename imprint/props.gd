extends RefCounted
## Shop dressing, laid out once. No photo files, characters or likenesses from outside the project.
const S=preload("res://imprint/workshop.gd")

func dress(s:S)->void:
	var b:=s.site
	var box:=s.part(b,Vector3(-4.62,1.109,7.925))
	# Payment register, receipt envelope and matching perforations.
	s.panel(box,Vector3(0,.149,0),Vector3(.546,.298,.636),S.INKBLUE)
	s.panel(box,Vector3(.141,.226,0),Vector3(.389,.211,.586),S.SMOKE,.64,Vector3(0,0,-.347))
	for x in 4:
		for k in 5:
			s.panel(box,Vector3(.034+x*.076,.389-x*.027,-.212+k*.107),Vector3(.055,.037,.076),S.IVORY if k<4 else S.BRONZE)
	s.panel(box,Vector3(-.18,.462,0),Vector3(.167,.283,.636),S.BLACK)
	s.panel(box,Vector3(-.085,.493,0),Vector3(.026,.108,.441),S.DADO,2.)
	s.tube(box,Vector3(-.171,.642,0),.147,.316,S.IVORY,Vector3(S.YAW,0,0),.41)
	for i in 7:
		var z:=4.126+i*.36
		for j in 3:
			s.panel(b,Vector3(-4.567+j*.025,1.1+j*.014,z+.013*j),Vector3(.418,.013,.275),S.IVORY,.375,Vector3(0,.152*sin(i+j),0))
		s.panel(b,Vector3(-4.55,1.144,z),Vector3(.05,.029,.307),S.RUBY)
	for x in range(4):
		var p:=Vector3(5.358,1.054,10.158+x*.604)
		stock_bottle(s,p,.167,.475 if x!=3 else .292,x)
	# Pairs of backlit portraits hang above a drying trough, away from headroom.
	for i in 3:
		var z:float=-11.589-1.756*i
		for side in [-1.,1.]:
			s.tube(b,Vector3(-4.017+side*1.926,2.895,z),.013,1.329,S.STEEL)
		s.panel(b,Vector3(-4.017,2.398,z),Vector3(3.905,.018,.018),S.BRONZE)
		for k in 8:
			var p:=Vector3(-5.667+k*.47,2.146+.028*cos(k*3.1),z+.018)
			s.portrait(p,.326,0,.09*sin(i*2.6+k))
			s.panel(b,Vector3(p.x,2.389,p.z+.013),Vector3(.061,.169,.049),S.WOOD,.64,Vector3(0,0,.086*sin(k*1.3)))
			s.panel(b,Vector3(p.x,2.39,p.z+.048),Vector3(.048,.017,.018),S.BRONZE)
	for i in 5:
		tray(s,Vector3(-4.987,.969,-10.21-i*1.128),.932,.672,S.YAW)
	for k in 13:
		stock_bottle(s,Vector3(-5.568,.968,-9.687-k*.455),.155+.032*(k%3),.356+.066*(k%4),k)
	for k in 9:
		stock_bottle(s,Vector3(5.495,1.032,-8.204-k*.492),.147+.036*(k%3),.281+.087*(k%4),k+2)
	for k in 3:
		tray(s,Vector3(4.966,1.027,-8.531-k*1.341),.996,.699,S.YAW)
	for i in 2:
		stock_bottle(s,Vector3(-2.74+i*.298,.972,-15.845),.198,.389+.136*i,i+1)
	# Contact print tongs and supply tins.
	for k in 3:
		s.tube(b,Vector3(.16+k*.269,1.115,-15.648),.232,.277,S.BLACK)
		s.tube(b,Vector3(.16+k*.269,1.255,-15.648),.239,.038,S.BRONZE)
		s.tube(b,Vector3(.16+k*.269,1.085,-15.648),.234,.096,S.IVORY,Vector3.ZERO,.36)
	for k in 7:
		var strip:=s.part(b,Vector3(-4.874+.563*k,3.461,-8.014))
		for i in 4:
			s.panel(strip,Vector3(0,-.112-.223*i,0),Vector3(.169,.217,.018),S.BLACK)
			s.panel(strip,Vector3(0,-.112-.223*i,.011),Vector3(.115,.175,.017),S.WOOD,.626)
			for side in [-1,1]:
				for t in 3:
					s.panel(strip,Vector3(.074*side,-.042-i*.223-t*.069,.014),Vector3(.014,.031,.009),S.DUST)
	# Brass back wall water service and red stop.
	s.tube(b,Vector3(-5.793,1.496,-12.467),.061,6.399,S.DADO,Vector3(S.YAW,0,0))
	for k in 5:
		var z:float=-10.315-k*1.128
		s.tube(b,Vector3(-5.542,1.496,z),.045,.543,S.STEEL,Vector3(0.,0.,S.YAW))
		s.tube(b,Vector3(-5.284,1.418,z),.057,.166,S.STEEL)
		s.tube(b,Vector3(-5.278,1.603,z),.107,.036,S.RUBY)

func stock_bottle(s:S,p:Vector3,d:float,h:float,idx:int)->void:
	var tint:Color=[S.WOOD,S.INKBLUE,S.FABRIC,S.DADO][idx%4]
	s.tube(s.site,p+Vector3.UP*h*.40,d,h*.8,tint)
	s.tube(s.site,p+Vector3.UP*h*.827,d*.6,h*.18,tint)
	s.tube(s.site,p+Vector3.UP*h*.95,d*.71,h*.12,S.BLACK)
	s.tube(s.site,p+Vector3.UP*h*.42,d*1.037,h*.376,S.IVORY,Vector3.ZERO,.35)
	s.tube(s.site,p+Vector3.UP*h*.352,d*1.046,h*.035,S.RUBY)

func tray(s:S,p:Vector3,width:float,depth:float,turn:float)->void:
	var b:=s.site
	var rot:=Vector3(0,turn,0)
	s.panel(b,p+Vector3.UP*.031,Vector3(width,.056,depth),S.DADO,.231,rot)
	s.panel(b,p+Vector3.UP*.064,Vector3(width-.072,.032,depth-.071),S.CHEM,.481,rot)
	for side in [-1,1]:
		var dx:=Vector3((width*.5-.022)*side,.066,0).rotated(Vector3.UP,turn)
		var dz:=Vector3(0,.066,(depth*.5-.022)*side).rotated(Vector3.UP,turn)
		s.panel(b,p+dx,Vector3(.048,.114,depth),S.IVORY,.20,rot)
		s.panel(b,p+dz,Vector3(width,.114,.048),S.IVORY,.20,rot)
		s.panel(b,p+dx+Vector3.UP*.055,Vector3(.049,.017,depth),S.INKBLUE,.23,rot)
		s.panel(b,p+dz+Vector3.UP*.056,Vector3(width,.017,.049),S.INKBLUE,.23,rot)
		var t:=Vector3(.223,.208,.014*side).rotated(Vector3.UP,turn)
		s.panel(b,p+t,Vector3(.39,.014,.015),S.BRONZE,.51,Vector3(0,turn+side*.066,.72))
	for k in 3:
		var size:=Vector3(.28-.052*k,.006,.015)
		s.panel(b,p+Vector3(-.17,.086,-.132+.024*k).rotated(Vector3.UP,turn),size,S.DUST,.512,rot)

func seat(s:S,node:Node3D)->void:
	# Riveted oxblood vinyl over a circular brushed pedestal.
	s.tube(node,Vector3(0,.036,0),.814,.073,S.SMOKE)
	s.tube(node,Vector3(0,.068,0),.776,.043,S.BRONZE)
	s.tube(node,Vector3(0,.317,0),.206,.537,S.BLACK)
	s.tube(node,Vector3(0,.417,0),.143,.448,S.COLD)
	s.tube(node,Vector3(0,.479,0),.383,.063,S.BRONZE)
	s.tube(node,Vector3(0,.544,0),.923,.064,S.WOOD,Vector3.ZERO,.617)
	s.tube(node,Vector3(0,.632,0),.895,.14,S.RUBY,Vector3.ZERO,.673)
	s.tube(node,Vector3(0,.688,0),.901,.019,S.BRONZE)
	for side in [-1.,1.]:
		s.tube(node,Vector3(.352*side,.889,-.299),.046,.754,S.BRONZE,Vector3(-.157,0,0))
		s.tube(node,Vector3(.409*side,.744,.094),.037,.455,S.BRONZE)
		s.panel(node,Vector3(.406*side,.973,.035),Vector3(.096,.063,.539),S.WOOD,.63)
	for i in 9:
		var f:float=(i-4.0)*.22
		var q:=Vector3(.49*sin(f),1.113,-.416*cos(f))
		var rot:=Vector3(-.076,-f,0)
		s.panel(node,q,Vector3(.109,.492,.089),S.RUBY,.74,rot)
		for side in [-1.,1.]:
			s.panel(node,q+Vector3.UP*.231*side,Vector3(.122,.032,.119),S.WOOD,.625,rot)
		s.tube(node,q+Vector3(.0,.057,.045),.029,.035,S.BRONZE,Vector3(S.YAW,0,0))
