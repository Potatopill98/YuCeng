extends RefCounted

const CASE = "d2c6a8"
const CHARCOAL = "29271f"
var g
var cache = {}
var desktop
var rotor
var screen_time
var glow

# A small rounded chamfer on moulded plastic and stamped metal catches highlights.
func mould(parent,pos,span,color,bevel=.008,kind=0):
	var key = str(span,":",bevel)
	if not cache.has(key):
		var half = span*.5
		var r = minf(bevel,minf(half.x,minf(half.y,half.z))*.92)
		var inner = half-Vector3.ONE*r
		var mesh = SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in 3:
			var u = (n+1)%3
			var v = (n+2)%3
			for side in [-1,1]:
				for row in 4:
					for col in 4:
						var p = Vector3.ZERO
						p[n] = side*half[n]
						p[u] = [-half[u],-inner[u],inner[u],half[u]][col]*side
						p[v] = [-half[v],-inner[v],inner[v],half[v]][row]
						var core = p.clamp(-inner,inner)
						var normal = (p-core).normalized()
						mesh.set_normal(normal)
						mesh.set_uv(Vector2(p[u],p[v]))
						mesh.add_vertex(core+normal*r)
						if row>0 and col>0:
							var first = n*32+(16 if side>0 else 0)+row*4+col
							for k in [-5,-1,0,-5,0,-4]: mesh.add_index(first+k)
		cache[key] = mesh.commit()
	var model = MeshInstance3D.new()
	model.mesh = cache[key]
	model.material_override = g.material(color,kind)
	model.position = pos
	parent.add_child(model)
	return model

func lead(parent,points,radius,color):
	for i in range(1,points.size()): g.beam(parent,points[i-1],points[i],radius,color,0)

func phone(parent,at,angle):
	var a = g.root3(parent,at,angle)
	var red = "8e2519"
	mould(a,Vector3(0,.016,0),Vector3(.271,.029,.244),"2b201a")
	mould(a,Vector3(0,.056,0),Vector3(.288,.081,.26),"671d14",.018)
	var top = g.root3(a,Vector3(0,.102,.033))
	top.rotation.x=.263
	mould(top,Vector3.ZERO,Vector3(.277,.069,.178),red,.016)
	mould(top,Vector3(-.021,.032,.008),Vector3(.135,.012,.124),CHARCOAL)
	for i in 12:
		var pos = Vector3(-.062+i%3*.041,.042,-.034+floor(i/3.)*.028)
		mould(top,pos,Vector3(.034,.014,.023),"e1d6b2",.004)
		var key = g.label(top,pos+Vector3(0,.0084,0),"123456789*0#"[i],.000167,CHARCOAL,true,false)
		key.rotation.x = -PI*.5
	for j in 7:
		g.box(top,Vector3(.092,.035,-.032+j*.009),Vector3(.047,.003,.003),"481510")
	g.box(top,Vector3(.092,.038,.056),Vector3(.05,.006,.018),CASE)
	g.label(top,Vector3(.092,.042,.056),"000",.000143,"441712",true,false).rotation.x = -PI*.5
	for side in [-1,1]:
		mould(a,Vector3(.101*side,.098,-.079),Vector3(.048,.093,.081),red)
		mould(a,Vector3(.129*side,.141,-.078),Vector3(.093,.061,.09),"401414",.02)
		mould(a,Vector3(.129*side,.159,-.078),Vector3(.096,.069,.098),"a6311e",.024)
	mould(a,Vector3(0,.17,-.078),Vector3(.302,.052,.06),"a63322",.023)
	var cord = [Vector3(-.171,.14,-.078),Vector3(-.19,.13,-.078),Vector3(-.207,.059,-.034)]
	for i in 103:
		var f = i/102.
		cord.append(Vector3(-.195-.034*sin(f*PI)+.009*sin(f*100.),.014+.009*cos(f*100.),-.021+.245*f))
	cord.append_array([Vector3(-.123,.012,.225),Vector3(-.067,.012,.183),Vector3(-.065,.016,.119)])
	lead(a,cord,.0036,"311b14")
	return a

func console_box(a,at):
	for side in [-1,1]:
		for h in [-.576,.558]:
			var p = Vector3(.615*side,h,.033)
			g.oval(a,p,Vector3(.032,.032,.019),"594626",15)
			g.box(a,p+Vector3(0,0,.011),Vector3(.022,.005,.003),CHARCOAL).rotation.z=.6*side
		mould(a,Vector3(.684*side,.03,-.016),Vector3(.046,1.303,.099),"767361",.011,15)
		for h in [-.337,.201]:
			g.beam(a,Vector3(.679*side,h,-.004),Vector3(.679*side,h+.125,-.004),.032,"615e4c",15)
		var b = g.root3(a,Vector3(side*.31,-.12,.061))
		mould(b,Vector3(0,0,-.026),Vector3(.475,.696,.064),"777055",.018,15)
		for x in [-.184,.184]:
			for y in [-.285,.282]: g.oval(b,Vector3(x,y,.044),Vector3(.019,.019,.012),"b0a77b",15)
		for j in 6: g.box(b,Vector3(.133,-.219+j*.046,.052),Vector3(.04,.006,.006),"87795e")
		g.label(b,Vector3(-.148,-.109,.056),"1" if side<0 else "2",.0013,"ded3ae",true)
		for k in [-1,1]:
			g.beam(a,Vector3(side*.435+k*.042,.65,-.155),Vector3(side*.435+k*.042,1.546,-.155),.019,"746849",15)
			for h in [.712,1.199]:
				mould(a,Vector3(side*.435,h,-.151),Vector3(.161,.036,.067),"524d3f",.007,15)
	for i in 12:
		g.box(a,Vector3(-.48+.023*i,-.544,.034),Vector3(.012,.044,.011),"413f33")
	g.label(a,Vector3(.401,-.54,.036),"LC - 2"+str(at+1),.00098,"2a2b22",true,false)

func desk_fan(a):
	var base = g.root3(a,Vector3(-.057,0,.076),.51)
	g.oval(base,Vector3(0,.021,0),Vector3(.263,.061,.254),"415145",15)
	g.beam(base,Vector3(0,.02,0),Vector3(0,.324,0),.036,"486356",15)
	var head = g.root3(base,Vector3(0,.336,0))
	g.oval(head,Vector3(0,0,-.06),Vector3(.158,.158,.201),"506358")
	rotor = g.root3(head,Vector3(0,0,.037))
	for i in 4:
		var blade = g.root3(rotor,Vector3.ZERO)
		blade.rotation.z = i*TAU/4.
		var m = g.oval(blade,Vector3(.058,.102,0),Vector3(.147,.192,.019),"587863")
		m.rotation = Vector3(.124,.31,-.46)
	for i in 21:
		var rib = g.root3(head,Vector3.ZERO)
		rib.rotation.z=i*TAU/21.
		lead(rib,[Vector3(0,0,.129),Vector3(.197,0,.085),Vector3(.226,0,.031),Vector3(.193,0,-.056),Vector3(.069,0,-.072)],.0024,"7b8070")
	for rad in [.079,.156,.218]:
		var ring = TorusMesh.new()
		ring.inner_radius = rad-.003
		ring.outer_radius = rad+.003
		ring.rings = 40
		ring.ring_segments=6
		var m = MeshInstance3D.new()
		head.add_child(m)
		m.mesh=ring
		m.material_override=g.material("787962",15)
		m.rotation.x=PI*.5
		m.position.z=.13-.064*(rad/.218)
	g.oval(head,Vector3(0,0,.123),Vector3(.116,.116,.041),"345048")
	g.label(head,Vector3(0,0,.15),"岭川",.00039,"e6cf91",true,false)

func title_set():
	desktop = g.root3(g,Vector3(0,.763,0))
	mould(desktop,Vector3(0,-.047,.16),Vector3(3.6,.094,1.38),"92623c",.022,13)
	g.box(desktop,Vector3(0,-.471,.144),Vector3(3.55,.786,1.25),"463622",13)
	mould(desktop,Vector3(.57,.005,.33),Vector3(1.38,.009,.859),"3f513e",.005)
	desk_fan(desktop)
	var crt = g.root3(desktop,Vector3(.546,.011,.033),-.37)
	mould(crt,Vector3(0,.032,-.053),Vector3(.409,.072,.287),"8b7e5f",.026)
	mould(crt,Vector3(0,.275,-.049),Vector3(.474,.407,.434),"948568",.048)
	mould(crt,Vector3(0,.275,.125),Vector3(.535,.443,.176),CASE,.024)
	mould(crt,Vector3(0,.292,.205),Vector3(.477,.36,.04),"615d4d",.017)
	mould(crt,Vector3(0,.292,.218),Vector3(.461,.34,.045),"212a24",.013)
	g.box(crt,Vector3(0,.292,.241),Vector3(.427,.302,.004),"112b22",-1,false,.45)
	for i in 44: g.box(crt,Vector3(0,.146+i*.00676,.244),Vector3(.425,.00086,.002),"415849",-1,false,.25)
	g.label(crt,Vector3(0,.385,.249),"岭 川 市   ·   值 班 室",.000319,"74c286",true)
	screen_time = g.label(crt,Vector3(0,.292,.249),"23:57",.00124,"95e09d",true)
	g.label(crt,Vector3(0,.195,.249),"人员登记    01     /     实到    02",.000253,"82db92")
	glow = g.light(crt,Vector3(0,.28,.332),"73ffaf",.064,.78)
	for i in 12:
		g.box(crt,Vector3(-.187+.011*i,.083,.215),Vector3(.005,.021,.006),CHARCOAL)
	g.box(crt,Vector3(.142,.086,.219),Vector3(.012,.008,.007),"afff83",-1,false,2.)
	mould(crt,Vector3(.189,.084,.218),Vector3(.052,.029,.021),"94896e")
	for i in 17:
		g.box(crt,Vector3(.237,.339,-.216+i*.013),Vector3(.006,.104,.005),"463c2b")
	var kb=g.root3(desktop,Vector3(.671,.028,.51),-.322)
	mould(kb,Vector3.ZERO,Vector3(.524,.035,.171),"b8ab8c",.011)
	for i in 16:
		for j in 5:
			if i in [4,5,6,7,8] and j==4: continue
			mould(kb,Vector3(-.231+i*.031,.022,-.056+.028*j),Vector3(.028,.017,.025),"86795d" if i==15 or j==0 else "d3c6a4",.004)
	mould(kb,Vector3(-.045,.022,.056),Vector3(.152,.017,.025),CASE)
	phone(desktop,Vector3(.155,.02,.558),.16)
	for i in 6:
		mould(desktop,Vector3(1.027,.029+i*.03,-.063),Vector3(.292,.027,.367),"ab8447" if i%2 else "d4bd89",.004).rotation.y=.03*i
	var spot = SpotLight3D.new()
	desktop.add_child(spot)
	spot.position = Vector3(-.5,1.54,.66)
	spot.look_at(desktop.global_position+Vector3(.44,.0,.38))
	spot.spot_angle = 30.
	spot.spot_range = 2.86
	spot.spot_attenuation = 1.51
	spot.light_energy = 1.24
	spot.light_color=Color("ffe1ad")
	spot.shadow_enabled=true
	spot.shadow_bias=.035
	spot.light_size=.114

func title_frame(t):
	rotor.rotation.z=-t*1.51
	glow.light_energy=.047+.006*cos(t*4.)
	screen_time.text="23:57" if fmod(t,2.)<1.5 else "23 57"
