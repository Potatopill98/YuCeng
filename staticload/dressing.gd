extends RefCounted
## Fixed finish for the municipal test hall. Runs once before the existing batches assemble.
## Every detail belongs to an existing opaque stock group. Leave contacts, moving clearances and lights alone.
const GRAPHITE := Color("#232d2c")
const GREASE := Color("#282b27")
const EDGE := Color("#4b5350")
const CASING := Color("#53605b")
const SCALE := Color("#697470")
const BARE := Color("#89948d")
const OCHRE := Color("#786348")
const DARK_GLASS := Color("#273e3a")
const GLASS := Color("#46625c")

func build(p) -> void:
	_track(p)
	_inspection(p)
	_well(p)
	_underframe(p,p.car_a,true)
	_underframe(p,p.car_b,false)
	_test_mass(p)

func _track(p) -> void:
	# Lip of the existing rail, not new geometry to catch a wheel or a foot.
	for landing in [-1.0,1.0]:
		var y: float = 0.0 if landing > 0.0 else p.L
		for side in [-1.0,1.0]:
			var x: float = -3.0+side*.46
			p.panel(p.wall,Vector3(x,y+.0455,landing*5.50),Vector3(.031,.003,6.13),BARE,.78)
			for n in 7:
				var z: float = landing*(3.04+float(n)*.79+side*.037)
				var length_m := .38+.095*float((n*7+2)%6)
				# Localized under the flange contact. Different lengths avoid a repeated tread decal.
				p.panel(p.wall,Vector3(x+side*.061,y+.0028,z),Vector3(.081,.004,length_m),GREASE,.33)
				p.panel(p.wall,Vector3(x-side*.069,y+.0025,z+.045),Vector3(.050,.004,length_m*.82),EDGE,.31)
			for z in [4.25,6.13,7.99]:
				p.panel(p.wall,Vector3(x,y+.0475,landing*z),Vector3(.046,.002,.018),EDGE,.71)
		# A short sump slot beside the rail's parking end. Flush, and sealed to the deck.
		var shaft_z: float = landing*9.41
		p.panel(p.wall,Vector3(-4.58,y+.002,shaft_z),Vector3(.31,.004,1.02),GRAPHITE,.73)
		for n in 12:
			p.panel(p.wall,Vector3(-4.58,y+.005,shaft_z-.441+n*.080),Vector3(.263,.004,.029),EDGE,.71)

func _inspection(p) -> void:
	var y: float = p.L+1.97
	# A wall-mounted steel inspection sash, not a doorway. Dark filled panes have no
	# transparency or real cavity; the well remains split into the two working docks.
	var x := -3.77
	var z := -13.976
	p.panel(p.wall,Vector3(x,y,z),Vector3(3.18,1.61,.068),GRAPHITE,.73)
	p.panel(p.wall,Vector3(x,y,z+.031),Vector3(3.06,1.46,.022),DARK_GLASS,.50)
	for n in 3:
		var px := x+float(n-1)*.995
		p.panel(p.wall,Vector3(px,y+.22,z+.048),Vector3(.961,.868,.016),GLASS if n==0 else DARK_GLASS,.43)
		p.panel(p.wall,Vector3(px,y-.49,z+.049),Vector3(.961,.52,.014),Color("#34504a"),.54)
		# A faint light caught at the top of long-idle wire glass, not an emissive strip.
		p.panel(p.wall,Vector3(px,y+.602,z+.057),Vector3(.90,.028,.009),SCALE,.61)
	for dx in [-1.523,-.50,.50,1.523]:
		p.panel(p.wall,Vector3(x+dx,y,z+.069),Vector3(.066,1.50,.045),CASING,.75)
	for dy in [-.733,-.211,.734]:
		p.panel(p.wall,Vector3(x,y+dy,z+.073),Vector3(3.09,.063,.047),CASING,.79)
	p.panel(p.wall,Vector3(x,y-.818,z+.075),Vector3(3.27,.082,.161),SCALE,.73)
	for dx in [-.55,.55]:
		p.panel(p.wall,Vector3(x+dx,y-.305,z+.111),Vector3(.09,.155,.031),OCHRE,.69)
	# Fan covers fitted into the distant masonry where the B cage opens.
	for px in [-.86,5.23]:
		p.panel(p.wall,Vector3(px,p.L+.89,z),Vector3(1.26,.69,.056),GRAPHITE,.76)
		p.panel(p.wall,Vector3(px,p.L+.89,z+.035),Vector3(1.21,.64,.023),CASING,.72)
		for n in 7:
			p.panel(p.wall,Vector3(px,p.L+.642+n*.075,z+.052),Vector3(1.065,.028,.016),GRAPHITE,.75)
	# Closed electric service plates on the original tiled wall; no extra pickup glyph.
	for side in [-1.0,1.0]:
		var y0: float = 0.0 if side > 0.0 else p.L
		var w_z: float = side*10.15
		p.panel(p.wall,Vector3(-7.078,y0+1.03,w_z),Vector3(.082,1.06,1.48),CASING,.74)
		p.panel(p.wall,Vector3(-7.03,y0+1.03,w_z),Vector3(.023,.969,1.35),DARK_GLASS,.66)
		for n in 7:
			p.panel(p.wall,Vector3(-7.012,y0+1.10+n*.058,w_z-.04),Vector3(.019,.020,.95),GRAPHITE,.77)
		p.panel(p.wall,Vector3(-7.007,y0+.777,w_z-.37),Vector3(.015,.10,.29),OCHRE,.66)

func _well(p) -> void:
	# Greased scrape face on the fixed cheeks. Nothing extends into +/-2.4 world Z.
	# The farther cheek is seen through a genuinely empty A cage while it drops.
	for side in [-1.0,1.0]:
		var sill: float = -.39 if side>0.0 else p.L-.39
		var face: float = side*2.416
		for x in [-3.0,3.0]:
			p.panel(p.wall,Vector3(x,sill-.089,face),Vector3(4.09,.186,.018),EDGE,.72)
			p.panel(p.wall,Vector3(x,sill-.012,face-side*.005),Vector3(4.13,.027,.015),BARE,.60)
			for n in 10:
				p.panel(p.wall,Vector3(x-1.84+n*.409,sill-.093,face-side*.007),Vector3(.044,.040,.010),SCALE,.72)
			for hand in [-1.0,1.0]:
				var px: float = x+hand*1.59
				var depth: float = 2.62 if side>0.0 else 1.70
				p.panel(p.wall,Vector3(px,sill-depth*.5,face),Vector3(.22,depth,.016),GREASE,.58)
				p.panel(p.wall,Vector3(px-hand*.07,sill-depth*.47,face-side*.005),Vector3(.027,depth*.93,.009),SCALE,.76)
				p.panel(p.wall,Vector3(px+hand*.16,sill-depth*.46,face-side*.006),Vector3(.033,depth*.72,.008),OCHRE,.63)
				for row in 3:
					var pos := Vector3(px,sill-.44-.51*row,face-side*.009)
					p.panel(p.wall,pos,Vector3(.27,.18,.008),EDGE,.70)
					p.panel(p.wall,pos-Vector3(side*.062,0,side*.002),Vector3(.030,.042,.006),OCHRE,.71)

func _underframe(p,b:Node3D,is_a:bool) -> void:
	# Work only within the original floor slab's plan. Its upper face is unchanged.
	var paint := OCHRE if is_a else EDGE
	for side in [-1.0,1.0]:
		var x: float = side*1.64
		p.panel(b,Vector3(x,-.377,0),Vector3(.27,.166,4.31),CASING,.74)
		p.panel(b,Vector3(x,-.465,0),Vector3(.33,.041,4.24),EDGE,.77)
		for z in [-1.93,-.81,.81,1.93]:
			p.panel(b,Vector3(x,-.389,z),Vector3(.355,.16,.123),paint,.75)
	for z in [-1.54,0.,1.54]:
		p.panel(b,Vector3(0,-.401,z),Vector3(3.04,.185,.206),GRAPHITE,.76)
		p.panel(b,Vector3(0,-.502,z),Vector3(3.23,.033,.265),CASING,.71)
	for s in [-1.0,1.0]:
		# Slide-guide scrape is caught by a lamp when the cage floor leaves the dock.
		for x in [-1.84,1.84]:
			p.panel(b,Vector3(x,-.215,s*2.365),Vector3(.29,.15,.039),paint,.75)
			p.panel(b,Vector3(x,-.251,s*2.389),Vector3(.23,.028,.012),BARE,.86)
	for x in [-.71,.71]:
		p.panel(b,Vector3(x,-.338,-2.03),Vector3(.305,.137,.47),GRAPHITE,.76)
		p.panel(b,Vector3(x,-.417,-2.03),Vector3(.25,.032,.43),OCHRE if is_a else CASING,.74)

func _test_mass(p) -> void:
	var f: Node3D = p.freight
	# Retainer straps on the calibration weights. Keep the red/yellow control untouched.
	for x in [-.316,.316]:
		p.panel(f,Vector3(x,.937,-.019),Vector3(.049,.010,1.12),EDGE,.78)
		p.panel(f,Vector3(x,.950,-.29),Vector3(.115,.026,.132),OCHRE,.75)
		p.panel(f,Vector3(x,.966,-.29),Vector3(.069,.009,.077),BARE,.80)
		for n in 3:
			p.panel(f,Vector3(x,.943,.344+n*.062),Vector3(.047,.006,.015),GRAPHITE,.71)
	for hand in [-1.0,1.0]:
		var x: float = hand*.599
		for z in [-.62,.62]:
			p.panel(f,Vector3(x,.297,z),Vector3(.072,.114,.150),EDGE,.76)
			p.panel(f,Vector3(x+hand*.036,.297,z),Vector3(.014,.038,.052),BARE,.81)
