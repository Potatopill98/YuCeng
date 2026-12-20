extends "res://wallrain/shell.gd"
## The rail, the two covered tracks and the hinged eave share actual transforms
## with the grilles and their standing surfaces. No static floor under a drywalk.
const Weather=preload("res://wallrain/weather.gd")
const Props=preload("res://wallrain/residents.gd")
var drizzle:=Weather.new()
var spill:=preload("res://wallrain/gutter.gd").new()
var corner_light:OmniLight3D
var rain_lamp:OmniLight3D
var bridge_lights:Array[OmniLight3D]=[]
var prior_reveal:=.0
var railway:Node3D
var fold:Node3D
var plates:Array[AnimatableBody3D]=[]
var grilles:Array[AnimatableBody3D]=[]
var handles:Array[Node3D]=[]
var lights:Array[Node3D]=[]
var waters:Array[Node3D]=[]
var prior:=[-1.,-1.,-1.]
var previous:=[-1.,-1.,-1.]
var previous_x:=-20.
var prior_angle:=-1.
var last_clock:=-1.

func build(parent:Node3D,field:ImageTexture)->void:
	start(parent,field)
	envelope()
	foyer()
	for i in 3:
		drywalk(parent,i)
		pull_rod(parent,i)
	first_shelter(parent)
	wall_hinge(parent)
	end_bend()
	Props.new().dress(self)
	finish()
	drizzle.build(self,parent,field)
	spill.build(self,parent)

func envelope()->void:
	slab(0.,6.55,8.4,13.1)
	slab(0.,-13.8,8.4,10.4,Color("#788c83"))
	slab(0.,-30.6,8.4,6.,Color("#a1ac9f"))
	slab(-7.45,-31.75,6.5,3.7)
	block(site,Vector3(0,4.13,-10.25),Vector3(8.6,.26,46.7),Color("#465654"),.39)
	block(site,Vector3(-7.45,4.13,-31.75),Vector3(6.57,.26,3.7),Color("#3c4c49"),.39)
	tiles(4.3,-10.25,.2,46.7)
	tiles(-4.3,-8.4,.2,43.)
	tiles(0.,13.2,8.6,.2)
	tiles(-3.25,-33.7,14.9,.2,Color("#c0cdc0"))
	tiles(-7.5,-29.8,6.61,.2)
	tiles(-10.8,-31.75,.2,3.74)
	for i in 18:
		var z:=12.36-i*2.64
		panel(site,Vector3(0,3.895,z),Vector3(8.52,.21,.19),Color("#636d66"),.36)
		for s in [-1,1]:
			panel(site,Vector3(s*4.042,3.686,z),Vector3(.29,.42,.21),STEEL,.32)
	# The booth is a real dead end. There is never a route under the divider.
	tiles(.0,-10.159,.31,3.14)
	block(site,Vector3(0,.804,-4.27),Vector3(.31,1.608,8.69),TURQ,.211)
	panel(site,Vector3(0,1.647,-4.27),Vector3(.38,.095,8.69),MILK,.222)
	tiles(-2.1,-11.56,4.23,.23)
	# Narrow protected railings close off the outer service gutters.
	for s in [-1.,1.]:
		safety(Vector3(3.83*s,0.,-4.3),8.66)
		safety(Vector3(2.529*s,0.,-23.3),8.62)
		for z in [-19.,-27.6]:
			if z==-19. and s>0:
				# The sheet would be hidden behind an opaque forewall. An actual
				# tiled parapet reveals the source without allowing a jump bypass.
				block(site,Vector3(3.401,.51,z),Vector3(1.724,1.022,.275),TURQ,.22)
				panel(site,Vector3(3.401,1.043,z),Vector3(1.764,.067,.34),MILK,.215)
				for x0 in [2.615,4.104]:
					panel(site,Vector3(x0,2.469,z),Vector3(.139,2.945,.229),TEAL,.509)
				rod(site,Vector3(2.61,1.444,z),Vector3(4.142,1.444,z),.048,METAL)
				rod(site,Vector3(2.61,2.74,z),Vector3(4.142,2.74,z),.103,TEAL)
				solid(site,Vector3(3.401,1.232,z),Vector3(1.724,.467,.133))
				block(site,Vector3(3.401,3.406,z),Vector3(1.724,1.192,.255),STEEL,.359)
			else:tiles(3.401*s,z,1.724,.275)
		for z in [0.,-8.6]:
			tiles(4.018*s,z,.475,.33)
	for x in [3.36,-3.36]:
		submerged(x,-23.3,1.67,8.6)
	# Wired outdoor panes contrast with an interior rain source.
	window(4.153,9.25,6.24)
	window(4.153,-4.28,7.12)
	window(-4.153,-3.36,5.12)
	window(-4.153,-15.43,5.58)
	window(-4.153,-23.23,7.42)
	window(4.153,-30.68,4.89)

func foyer()->void:
	# Dry eave and wet threshold are both safe to walk on.
	panel(site,Vector3(1.961,.004,8.36),Vector3(3.93,.007,2.64),Color("#364f53"),.028)
	panel(site,Vector3(-1.95,.004,8.36),Vector3(3.87,.007,2.64),Color("#b1ab92"),.133)
	for x in [-1.95,1.95]:
		for z in [7.015,9.715]:
			panel(site,Vector3(x,.005,z),Vector3(3.85,.01,.096),RUBBER)
			for j in 26:
				panel(site,Vector3(x-1.78+.141*j,.008,z),Vector3(.052,.012,.096),METAL)
	# Warm scalloped dry side, cold exposed gutter.
	panel(site,Vector3(-1.965,2.866,8.34),Vector3(3.90,.118,2.703),COVER,.63)
	for k in 24:
		var x:=-3.819+.161*k
		var stripe_c:=MILK if k%4 in [1,2] else COVER
		panel(site,Vector3(x,2.806,8.36),Vector3(.153,.035,2.67),stripe_c,.69)
		panel(site,Vector3(x,2.732,9.676),Vector3(.157,.166,.082),stripe_c,.69)
	for x in [-3.64,-.22]:
		for z in [7.23,9.47]:pipe(site,Vector3(x,3.428,z),.042,1.137,TEAL)
	for z in [7.2,8.26,9.42]:
		rod(site,Vector3(.02,3.49,z),Vector3(4.,3.49,z),.114,METAL)
		for i in 8:
			pipe(site,Vector3(.31+i*.466,3.403,z),.066,.129,BRASS)
	plaque(site,Vector3(0.,3.163,10.01),Vector2(3.57,.612),"家属院   /   雨  廊","STAFF HOUSING   /   ARCADE",.00751)
	housing(Vector3(-1.82,2.685,8.17),1.43,LAMP,1.88,5.93,true)
	housing(Vector3(2.044,3.18,8.355),1.58,Color("#b3dae2"),2.148,6.42)
	housing(Vector3(0.,3.217,3.792),2.42,Color("#c6d6be"),2.03,6.93)

func drywalk(parent:Node3D,i:int)->void:
	var p:Vector3=Flow.BRIDGE[i]
	var width:=4.922 if i==2 else 3.581
	var signx:=-1. if i==0 else 1.
	submerged(p.x,p.z,width+.149,Flow.LENGTH)
	var plate:=motor(parent,p)
	plates.append(plate)
	var plank:=Color("#bcc2ac") if i==2 else Color("#aa9f83")
	block(plate,Vector3(0,-.093,0),Vector3(width,.186,Flow.LENGTH),plank,.145)
	for s in [-1,1]:
		var x:float=(width*.5-.103)*s
		panel(plate,Vector3(x,.001,0),Vector3(.131,.012,8.598),RUBBER)
		panel(plate,Vector3(x,.006,0),Vector3(.063,.006,8.596),YELLOW)
		for k in 23:
			panel(plate,Vector3(x,.009,-4.1+k*.373),Vector3(.09,.006,.074),METAL,.5)
		for k in 6:
			panel(plate,Vector3(x-.103*s,.003,3.981-k*1.58),Vector3(.021,.009,.247),TEAL,.534)
	for k in 6:
		panel(plate,Vector3(0.,.002,4.23-k*1.692),Vector3(width,.008,.024),STEEL,.53)
	# A hollow grille slides *away* from the actor. Access cannot open before
	# the board has caught. Both ends of the same lane are physically guarded.
	var grille:=motor(parent,p)
	grilles.append(grille)
	for s in [-1.,1.]:
		var z:float=s*4.218
		for height in [.116,.876,1.187,1.504]:
			panel(grille,Vector3(0.,height,z),Vector3(width+.131,.071,.087),TEAL if height<1. else COVER)
		for k in ceili(width/.305)+1:
			var x:float=(float(k)/ceili(width/.305)-.5)*(width+.046)
			panel(grille,Vector3(x,.803,z),Vector3(.033,1.494,.036),METAL,.49)
		panel(grille,Vector3(0.,1.047,z),Vector3(width,.3,.082),COVER,.66)
		for k in floori(width/.355):
			var x:float=-width*.5+.18+k*.355
			panel(grille,Vector3(x,1.047,z),Vector3(.153,.307,.088),MILK,.68,Vector3(0,0,.387))
		solid(grille,Vector3(0.,.792,z),Vector3(width+.13,1.585,.127))
		var threshold:=p+Vector3(0,0,s*4.393)
		panel(site,threshold+Vector3.UP*.005,Vector3(width,.01,.157),RUBBER)
		for k in 2:panel(site,threshold+Vector3(0,.009,-.047+k*.094),Vector3(width,.008,.031),BRASS)
	# Integral enamel light, not a countdown. It latches only at the clear end.
	var lead:=p+Vector3(0,2.564,4.509)
	var light:=part(parent,lead)
	lights.append(light)
	panel(light,Vector3.ZERO,Vector3(width*.515,.057,.071),LAMP,2.)
	var cover:=p+Vector3(0,3.245,4.326)
	block(site,cover,Vector3(width+.193,1.508,.241),TEAL,.56)
	var text:Array=[["值班窗","NIGHT DESK"],["内  街","INNER WALK"],["后  巷","BACK LANE"]][i]
	plaque(site,cover+Vector3(0,-.257,.166),Vector2(2.163,.487),text[0],text[1],.0079)
	for s in [-1.,1.]:
		panel(site,cover+Vector3(s*width*.448,-.147,.15),Vector3(.223,1.172,.074),METAL,.49)
		for k in 7:
			panel(site,cover+Vector3(s*width*.448,.313-k*.124,.198),Vector3(.16,.073,.048),RUBBER)
	# Exposed brass drain outside the safe guard. Its fill level follows the
	# plate, but no player has to decode a meter or balance a load.
	var well:=p+Vector3(signx*(width*.5-.269),0.,4.605)
	panel(site,well+Vector3.UP*.478,Vector3(.319,.956,.263),TEAL,.49)
	solid(site,well+Vector3.UP*.508,Vector3(.329,1.016,.27))
	panel(site,well+Vector3.UP*.941,Vector3(.42,.105,.311),BRASS,.51)
	panel(site,well+Vector3(0,.59,.134),Vector3(.218,.566,.035),RUBBER)
	var fill:=part(parent,well+Vector3(0,.316,.153))
	waters.append(fill)
	panel(fill,Vector3(0,.269,0),Vector3(.161,.538,.012),Color("#79b7b7"),2.)

func pull_rod(parent:Node3D,index:int)->void:
	var p:Vector3=Flow.mount(index)
	var handle:=part(parent,p+Vector3(0.,.923,.189))
	handles.append(handle)
	for s in [-1,1]:
		pipe(site,p+Vector3(s*.315,.527,0),.082,1.055,TEAL)
		pipe(site,p+Vector3(s*.315,.09,0),.148,.181,COPPER)
		pipe(site,p+Vector3(s*.315,.94,0),.148,.12,COPPER)
	block(site,p+Vector3(0.,.76,0),Vector3(.873,.38,.389),TEAL,.49)
	solid(site,p+Vector3(0.,.437,.022),Vector3(.874,.873,.441))
	panel(site,p+Vector3(0,.975,0),Vector3(.936,.077,.441),BRASS,.48)
	for s in [-1,1]:
		panel(handle,Vector3(s*.271,.17,0),Vector3(.055,.363,.052),BRASS,.54)
		pipe(site,p+Vector3(s*.273,.922,.18),.126,.062,COPPER,Vector3(0,0,HALF))
	pipe(handle,Vector3(0,.342,0),.093,.729,COVER,Vector3(0,0,HALF),.633)
	for s in [-1.,1.]:
		pipe(handle,Vector3(.327*s,.342,0),.11,.072,MILK,Vector3(0,0,HALF))
	if index<2:
		plaque(site,p+Vector3(0,.703,.216),Vector2(.795,.237),"移  棚","SLIDE",.00387)
	else:
		# The brass bar passes in front of the raised nameplate. Leave both
		# legible at standing height without hiding the cracked seam beyond.
		for dx in [-.294,.152]:
			pipe(site,p+Vector3(dx,1.188,-.174),.038,.388,METAL)
		plaque(site,p+Vector3(-.071,1.435,-.172),Vector2(.614,.247),"翻  棚","FOLD",.00335)
	stripe(Flow.STALL[index].x,p.z+1.41,2.24,1.904,LAMP)
	pipe(site,p+Vector3(0,.436,0),.164,.874,TEAL)
	# Bowden conduit and floor lock, continuing up the jamb.
	var xw:float=-3.976 if index==0 else 3.976
	rod(site,p+Vector3(0,.048,0),Vector3(xw,.048,p.z),.055,STEEL)
	pipe(site,Vector3(xw,1.792,p.z),.084,3.55,TEAL)
	rod(site,Vector3(xw,3.376,p.z),Vector3(xw,3.376,p.z-3.47),.091,TEAL)

func first_shelter(parent:Node3D)->void:
	railway=part(parent,Vector3(-Flow.W,2.925,-4.3))
	for z in [-.58,-4.29,-8.06]:
		panel(site,Vector3(0,3.338,z),Vector3(8.3,.13,.13),RUBBER,.49)
		panel(site,Vector3(0,3.255,z),Vector3(8.3,.059,.207),BRASS,.49)
		for side in [-1,1]:
			var a:=Vector3(side*1.096,.151,z+4.3)
			panel(railway,a,Vector3(.155,.33,.14),STEEL,.49)
			pipe(railway,a+Vector3(0,.169,.149),.205,.139,TEAL,Vector3(HALF,0,0))
	for k in 19:
		var x:float=-1.789+.199*k
		var col:=COVER if k%4<2 else MILK
		panel(railway,Vector3(x,.0,0),Vector3(.214,.104,8.56),col,.69)
		panel(railway,Vector3(x,-.144,4.229),Vector3(.205,.239,.117),col,.69)
	for side in [-1,1]:
		panel(railway,Vector3(side*1.81,-.081,0),Vector3(.119,.121,8.6),BRASS,.51)
	for k in 6:
		panel(railway,Vector3(0,-.083,-4.124+k*1.637),Vector3(3.65,.079,.074),RUBBER)
	for s in [-1,1]:
		bridge_lights.append(lamp(site,Vector3(s*Flow.W,2.24,-4.27),2.148,6.57,Color("#9ac9cf")))
		panel(site,Vector3(s*3.767,2.38,-4.29),Vector3(.048,.089,5.22),Color("#adcbc0"),2.)
	# One high spine keeps the adjacent mechanism physically independent.
	panel(site,Vector3(0.,2.109,-4.37),Vector3(.382,.106,8.66),TEAL)

func wall_hinge(parent:Node3D)->void:
	fold=part(parent,Vector3(2.569,2.892,-23.30))
	for k in 14:
		var x:float=-.104-.195*k
		panel(fold,Vector3(x,0,0),Vector3(.19,.091,8.56),MILK if k%4>1 else COVER,.675)
	for z in [-4.22,-2.1,0.,2.1,4.22]:
		panel(fold,Vector3(-1.361,.086,z),Vector3(2.745,.091,.101),TEAL)
		pipe(fold,Vector3(0,.013,z),.211,.129,BRASS,Vector3(HALF,0,0))
	panel(fold,Vector3(-2.697,-.038,0),Vector3(.12,.136,8.56),BRASS,.55)
	pipe(site,Vector3(2.569,2.892,-23.3),.106,8.78,TEAL,Vector3(HALF,0,0))
	# Broken seam: there is no rain source in the plaster above this path.
	for y in [.78,1.716,2.315]:
		panel(site,Vector3(4.139,y,-23.3),Vector3(.084,.128,8.41),RUBBER)
		panel(site,Vector3(4.087,y+.08,-23.3),Vector3(.145,.044,8.41),MILK,.227)
		for k in 16:
			panel(site,Vector3(4.078,y,-27.216+.522*k),Vector3(.054,.135,.033),TEAL)
	for z in [-19.654,-23.017,-27.082]:
		housing(Vector3(-1.39,3.37,z),1.579,Color("#c1d5c8"),1.83,5.291)
	rain_lamp=lamp(site,Vector3(3.667,1.825,-21.771),2.245,5.39,Color("#78becf"))
	for j in 3:
		var seam:Vector3=spill.ORIGIN[j]
		panel(site,seam+Vector3(.011,.102,0),Vector3(.055,.052,.711),METAL,.491)
		panel(site,seam+Vector3(.001,.022,.237),Vector3(.065,.126,.143),RUBBER,.385,Vector3(.48,0,0))
		panel(site,seam+Vector3(-.012,.096,-.29),Vector3(.046,.186,.127),MILK,.21,Vector3(.38,0,0))
		for k in 3:
			panel(site,seam+Vector3(.012,-.13-.131*k,.061+.053*k),Vector3(.055,.247,.018),RUBBER,.371,Vector3(.47-.284*k,0,0))
	housing(Vector3(1.917,3.26,-12.354),1.786,Color("#a1c4ce"),2.211,6.)
	housing(Vector3(1.237,3.053,-16.82),1.271,LAMP,2.356,6.456)

func end_bend()->void:
	corner_light=housing(Vector3(.178,3.059,-30.79),2.2,Color("#e8c497"),1.061,6.383)
	for h in [1.6,2.52]:
		panel(site,Vector3(.21,h,-33.529),Vector3(2.917,.103,.1),TEAL)
	block(site,Vector3(.21,1.39,-33.482),Vector3(2.7,2.78,.182),Color("#dcddc2"),.225)
	plaque(site,Vector3(.21,3.112,-33.441),Vector2(2.33,.451),"封  墙   /   勿 凿","SEALED WALL",.0065)
	for s in [-1,1]:
		panel(site,Vector3(.21+1.351*s,1.421,-33.341),Vector3(.116,2.86,.11),TEAL)
	panel(site,Vector3(.21,2.821,-33.338),Vector3(2.82,.122,.101),TEAL)
	for z in [-30.217,-33.29]:
		panel(site,Vector3(-4.38,1.378,z),Vector3(.277,2.76,.203),TEAL,.49)
		panel(site,Vector3(-4.306,1.35,z),Vector3(.146,.115,.217),COVER)
	rod(site,Vector3(-4.38,2.749,-30.19),Vector3(-4.38,2.749,-33.376),.114,TEAL)
	plaque(site,Vector3(-4.228,3.088,-31.75),Vector2(2.221,.472),"交班出口","SERVICE EXIT",.007,HALF,JADE)
	plaque(site,Vector3(-1.90,2.62,-33.28),Vector2(1.74,.35),"←  交班","←  SERVICE",.0058,0.,JADE)
	# A ribbed drain mat leads around the bend. Its two brass-edged lip
	# strips match the last sill, so a person looking at the shoe prints
	# sees the return passage even without subtitles or directional arrows.
	panel(site,Vector3(-3.166,.003,-31.75),Vector3(2.523,.009,2.878),RUBBER,.432)
	for i in 16:
		panel(site,Vector3(-2.182-.14*i,.011,-31.75),Vector3(.071,.011,2.69),STEEL,.395)
	for i in 2:
		panel(site,Vector3(-1.927-.154*i,.012,-31.75),Vector3(.094,.021,2.854),BRASS,.48)
		panel(site,Vector3(-1.927-.154*i,.025,-31.75),Vector3(.056,.008,2.8),JADE,2.)
		var z:float=-33.15+i*2.8
		panel(site,Vector3(-3.264,.013,z),Vector3(2.41,.018,.092),METAL,.5)
		panel(site,Vector3(-3.233,.025,z),Vector3(2.37,.008,.047),JADE,2.)
	for x in [-5.71,-9.766]:
		housing(Vector3(x,3.032,-31.78),1.214,Color("#b7d4ce"),1.81,5.8)
	for i in 2:
		panel(site,Vector3(-8.31-.176*i,.004,-31.75),Vector3(.075,.009,3.703),MILK,.51)
	for k in 13:
		panel(site,Vector3(-10.639,1.548,-33.426+.282*k),Vector3(.077,3.06,.235),Color("#a4cdc0"),2.)

func sync(r:Flow)->void:
	if previous_x!=r.shade_x():
		previous_x=r.shade_x()
		railway.position.x=previous_x
		for i in 2:
			handles[i].rotation.x=lerpf(-.43,.85,absf(float(i)-r.canopy))
			var covered:=1.-absf(float(i)-r.canopy)
			bridge_lights[i].light_energy=lerpf(1.29,2.24,covered)
			bridge_lights[i].light_color=Color("#8abbc6").lerp(Color("#ebbf83"),covered)
	if prior_angle!=r.angle():
		prior_angle=r.angle()
		fold.rotation.z=prior_angle
		rain_lamp.light_energy=lerpf(2.245,.863,r.wing)
		handles[2].rotation.x=lerpf(.849,-.41,r.wing)
	for i in 3:
		if previous[i]!=r.level[i]:
			previous[i]=r.level[i]
			plates[i].position.y=-Flow.SINK*(1.-smoothstep(0.,1.,r.level[i]))
			waters[i].scale.y=maxf(.018,1.-r.level[i])
		if prior[i]!=r.opening[i]:
			prior[i]=r.opening[i]
			grilles[i].position.x=Flow.BRIDGE[i].x+(-1. if i==0 else 1.)*smoothstep(0.,1.,r.opening[i])*(5.104 if i==2 else 3.82)
			lights[i].visible=r.open(i)
	if last_clock!=r.clock:
		last_clock=r.clock
		shader.set_shader_parameter("clock",r.clock)
		glass.set_shader_parameter("clock",r.clock)
		drizzle.sync(r)
		spill.sync(r.clock,prior_angle)
		var target:=smoothstep(9.,21.,float(r.steps))
		if target!=prior_reveal:
			prior_reveal=move_toward(prior_reveal,target,.0132)
			corner_light.light_energy=1.061+2.033*prior_reveal
