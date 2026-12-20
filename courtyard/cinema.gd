extends "res://office/site_finishes.gd"
## Outdoor projection equipment, tubular steel folding seats and the two
## banks of spectators. The open rectangle between them is the stage.
func build(l,spools):
	fine_hardware()
	for side in [-1,1]:
		for j in range(1,6):
			var z:float=-3.+j*2.48
			var x=8.66*side
			origin(Vector3(x,0,z))
			l.hit(anchor,pose.origin+Vector3.UP*.455,Vector3(5.29,.91,.74))
			for k in 7:
				var dx=(k-3)*.747
				for off in [-.29,.29]:
					rod(Vector3(dx+off,.02,-.29),Vector3(dx+off,.98,.23),.026)
					rod(Vector3(dx+off,.02,.32),Vector3(dx+off,.42,-.26),.022)
				var tint="76432d" if (k+j)%4 else "3f6156"
				for h in 3:
					box(Vector3(dx,.46,-.21+.159*h),Vector3(.657,.052,.148),tint,MATTE)
					box(Vector3(dx,.66+.124*h,.10+.068*h),Vector3(.66,.115,.038),tint,MATTE,Vector3(.45,0,0))
				box(Vector3(dx,.91,.27),Vector3(.138,.054,.014),BRASS)
			rod(Vector3(-2.61,.39,0),Vector3(2.61,.39,0),.04)
		origin(Vector3(side*9.23,0,-7.19))
		for w in [-.12,.12]:
			rod(Vector3(w,3.,0),Vector3(w,10.67,0),.066)
		for i in 18:
			rod(Vector3(.12,3.2+.4*i,0),Vector3(-.12,3.6+.4*i,0),.026)
			rod(Vector3(-side*.11,3.64+i*.38,0),Vector3(-side*.32,3.64+i*.38,0),.016,BRASS)
		rod(Vector3(0,10.54,0),Vector3(side*5.94,4.66,8.),.021,INK)
		origin(Vector3.ZERO)
		box(Vector3(side*5.74,.026,1.),Vector3(.052,.011,11.8),PAPER,MATTE)
		for i in 12:
			box(Vector3(side*5.55,.026,i-4.5),Vector3(.36,.011,.05),BRASS)
	for y in [3.41,10.37]:
		rod(Vector3(-9.55,y,-7.19),Vector3(9.55,y,-7.19),.082,INK)
		for k in 38:
			rod(Vector3(-8.83+k*.48,y-.12,-7.19),Vector3(-8.83+k*.48,y+.12,-7.19),.014,BRASS)
	# Carbon arc projector. The eyepiece and cooling fins face the entrance.
	origin(Vector3(-2.12,0,9.64),-.124)
	l.hit(anchor,pose.origin+Vector3.UP*.75,Vector3(.88,1.5,1.55))
	for side in [-1,1]:
		for k in [-1,1]:
			rod(Vector3(side*.37,0,k*.56),Vector3(side*.22,1.21,k*.32),.041)
	box(Vector3(0,1.19,0),Vector3(.81,.12,1.34),OXIDE,METAL)
	box(Vector3(0,1.59,0),Vector3(.58,.705,1.23),PAINT,ENAMEL,Vector3.ZERO,true)
	for k in 12:
		box(Vector3(0,1.35+.044*k,.62),Vector3(.42,.023,.02),INK)
	for k in 5:
		rod(Vector3(0,1.63,-.55-k*.08),Vector3(0,1.63,-.64-k*.08),.154-.009*k,BRASS if k%2 else INK)
	for k in [-1,1]:
		var p=Vector3(0,2.23,k*.45)
		rod(p-Vector3.UP*.39,p,.04)
		rod(p-Vector3.RIGHT*.22,p+Vector3.RIGHT*.22,.075,BRASS)
		var spool=l.root3(anchor,pose*p)
		spool.rotation.y=-.124
		spools.append(spool)
		var hub=Vector3.RIGHT*.11
		l.beam(spool,-hub,hub,.328,INK)
		for side in [-1,1]:
			var c=Vector3.RIGHT*.129*side
			l.beam(spool,c,c+Vector3.RIGHT*.014,.355,EDGE)
			for i in 6:
				var hole=c+Vector3(0,sin(TAU*i/6.),cos(TAU*i/6.))*.208
				l.beam(spool,hole-Vector3.RIGHT*.009,hole+Vector3.RIGHT*.021,.094,INK)
			l.beam(spool,c-Vector3.RIGHT*.024,c+Vector3.RIGHT*.024,.06,BRASS)
	bake(39.)

func spectators(soft:bool):
	for side in [-1,1]:
		for row in range(1,6):
			for k in 7:
				if (k*17+row*7+side)%5==0:continue
				origin(Vector3(8.66*side+(k-3)*.747,0,-3.+row*2.48),.07*sin(float(row+k)))
				var h=1.18+.07*sin(float(row*4+k))
				var coat="242124" if k%2 else "151b1a"
				if soft:
					var fur="dfae79" if (k+row)%2 else "e3d8ae"
					oval(Vector3(0,.81,0),Vector3(.54,.66,.39),fur,MATTE)
					oval(Vector3(0,h,0),Vector3(.47,.4,.4),fur,MATTE)
					for s in [-1,1]:
						oval(Vector3(.174*s,h+.155,0),Vector3(.15,.155,.15),fur)
						oval(Vector3(.079*s,h,.184),Vector3(.049,.052,.032),INK)
						oval(Vector3(.22*s,.83,.097),Vector3(.17,.22,.18),fur)
					oval(Vector3(0,h-.051,.207),Vector3(.049,.034,.03),"994333")
					continue
				oval(Vector3(0,.82,0),Vector3(.52,.72,.36),coat,MATTE)
				oval(Vector3(0,h,-.04),Vector3(.271,.36,.311),"171416",MATTE)
				for s in [-1,1]:
					rod(Vector3(.203*s,1.,0),Vector3(.258*s,.59,-.17),.079,coat,MATTE)
					rod(Vector3(.134*s,.54,0),Vector3(.134*s,.54,-.41),.096,INK,MATTE)
					rod(Vector3(.134*s,.54,-.41),Vector3(.14*s,.08,-.39),.083,INK,MATTE)
					oval(Vector3(s*.05,h,.103),Vector3(.018,.011,.012),"ffe8a7",INLAY)
	bake(34.)
