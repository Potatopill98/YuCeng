extends "res://office/site_finishes.gd"
## Damp laundry yard. Everything under a switchable parent follows the existing puzzle.

func yard():
	fine_hardware()
	for x in [-9.,0.,9.]:
		origin(Vector3(x,0,-7.53))
		# The winding gear sits entirely on the solid side of each opening.
		for s in [-1,1]:
			var q:=Vector3(s*1.56,0,.124)
			box(q+Vector3.UP*1.49,Vector3(.138,2.93,.082),"324749",METAL)
			box(q+Vector3.UP*.28,Vector3(.184,.56,.132),"4c514b",METAL)
			for h in [.17,.46,1.65,2.45,2.88]:
				box(q+Vector3(0,h,.05),Vector3(.165,.069,.056),EDGE,METAL)
				bolt(q+Vector3(0,h,.08),.02)
			# Each bracket bridges the pulley spindle back to the masonry post.
			for h in [1.11,2.81]:
				box(q+Vector3(.12*s,h,-.019),Vector3(.337,.075,.071),EDGE,METAL)
				var a:=q+Vector3(.24*s,h,.06)
				rod(a-Vector3.BACK*.093,a+Vector3.BACK*.02,.116,OXIDE)
				rod(a+Vector3.BACK*.022,a+Vector3.BACK*.052,.088,EDGE)
				bolt(a+Vector3.BACK*.053,.03)
			for dx in [-.092,.092]:
				rod(q+Vector3(.24*s+dx,1.11,.07),q+Vector3(.24*s+dx,2.81,.07),.008,INK)
			rod(q+Vector3(.24*s,1.11,.12),q+Vector3(.24*s,.966,.12),.019,BRASS)
			rod(q+Vector3(.24*s,.966,.12),q+Vector3(.24*s,.966,.21),.023,INK)
		# Bolted runoff slot on the near side of the linen threshold.
		for s in [-1,1]:
			box(Vector3(s*2.32,.007,.34),Vector3(1.72,.014,.222),INK,MATTE)
			for j in 26:box(Vector3(s*(1.50+j*.065),.017,.34),Vector3(.032,.014,.208),EDGE,METAL)
	bake(31.)

func laundry():
	fine_hardware()
	origin(Vector3(0,0,-22.72))
	# Fielded oak panels with a kick rail and recessed pulls.
	for j in 8:
		var x:float=(j-3.5)*.69
		box(Vector3(x,.443,.296),Vector3(.676,.72,.016),"473324",MATTE)
		box(Vector3(x,.436,.308),Vector3(.598,.623,.016),"725034",MATTE)
		for k in 6:box(Vector3(x+(k-2.5)*.091,.377,.319),Vector3(.016,.425,.014),"503822",MATTE)
		box(Vector3(x,.652,.331),Vector3(.215,.064,.023),INK)
		rod(Vector3(x-.079,.66,.358),Vector3(x+.079,.66,.358),.014,BRASS)
		for s in [-1,1]:bolt(Vector3(x+s*.089,.656,.343))
	rod(Vector3(-2.76,.119,.33),Vector3(2.76,.119,.33),.026,BRASS)
	# Warm pool beneath the rail, shielded above by a folded sheet-metal hood.
	box(Vector3(0,2.493,-.02),Vector3(2.417,.103,.254),INK,METAL)
	box(Vector3(0,2.437,.057),Vector3(2.34,.032,.077),"efd7a1",Color(.37,.1,1.76))
	for sx in [-1.095,1.095]:
		rod(Vector3(sx,2.52,-.023),Vector3(sx,3.413,-.023),.012,EDGE)
	var task:=OmniLight3D.new()
	task.position=pose*Vector3(0.,2.277,.369)
	task.light_color=Color("ffd3a0")
	task.light_energy=.82
	task.omni_range=3.1
	anchor.add_child(task)
	# Empty wire hangers around the reserved 047 space.
	for x in [-2.33,-2.08,1.93,2.23,2.43]:
		var h:=Vector3(x,2.426,-.04)
		cable([h+Vector3(-.045,-.01,.02),h+Vector3(-.043,.054,0),h+Vector3(.025,.054,0),h+Vector3(.029,.006,0),h+Vector3(0,-.107,0),h+Vector3(-.281,-.235,0),h+Vector3(-.26,-.265,0),h+Vector3(.26,-.265,0),h+Vector3(.28,-.23,0),h+Vector3(0,-.107,0)],.009,BRASS)
	for i in 4:
		binder(Vector3(-1.011+.024*sin(i*4.),.978+.082*i,.037),.408,.074,.319,["385b52","67412d","a58958","384347"][i])
	# Folded linen with turned hems, buckles, and webbing straps.
	for s in [-1,1]:
		for j in (4 if s==-1 else 3):
			var p:=Vector3(1.901*s+.19,.98+.083*j,.108)
			box(p,Vector3(.69,.091,.356),["788175","c8b78f","6b807d","a0977d"][j],MATTE,Vector3.ZERO,true)
			rod(p+Vector3(-.29,0,.178),p+Vector3(.29,0,.178),.006,"574b3b",MATTE)
		for j in 4:
			var a:=Vector3(s*4.69,.51+j*.56,-.264)
			for k in 3:
				box(a+Vector3(0,.061*(k-1),.015),Vector3(.865,.062,.362),["a2906a","586861","b5ac96"][(j+k)%3],MATTE,Vector3.ZERO,true)
			for dx in [-.255,.255]:
				box(a+Vector3(dx,0,.199),Vector3(.042,.2,.018),"493929",MATTE)
				bolt(a+Vector3(dx,.021,.21))
	bake(20.)


# The prints get progressively more crowded towards the north return desk.
func darkroom(l):
	fine_hardware()
	for side in [-1,1]:
		for row in 2:
			var x=side*(4.88 if row==0 else 9.11)
			var z=-19.63 if row==0 else -26.37
			origin(Vector3(x,0,z))
			var line=[]
			for i in 11:
				var u=i*.1
				var pt=Vector3(-3.36+u*6.72,3.09-.34*sin(PI*u),0)
				line.append(pt)
				if i==0 or i==10:
					rod(pt,pt+Vector3.UP*.37,.012)
					continue
				var tilt=.075*sin(i*2.+x)
				var card=pt-Vector3.UP*.276
				box(card,Vector3(.417,.532,.012),"d2c4a8",MATTE,Vector3(0,0,tilt))
				box(card+Vector3(0,.023,.008),Vector3(.368,.426,.006),"46312c",MATTE,Vector3(0,0,tilt))
				box(pt+Vector3(.018,-.022,.017),Vector3(.043,.136,.035),"a3744b",MATTE,Vector3(.11,0,tilt))
				for k in 1+(i%3):
					var d=card+Vector3((k-(i%3)*.5)*.099,-.094,.014)
					box(d,Vector3(.091,.167,.005),INK,MATTE)
					oval(d+Vector3(.014*sin(i+k),.133,.001),Vector3(.088,.113,.009),"0c1112",MATTE)
			cable(line,.009,INK)
		for j in 2:
			var p=Vector3(side*(3.6+4.7*j),2.94,-21.7)
			l.beam(anchor,p,p+Vector3.UP*.51,.012,INK)
			l.uniform(anchor,p,.13,.224,.151,"492521")
			l.oval(anchor,p-Vector3.UP*.119,Vector3(.183,.207,.183),"ff572e",-1,3.5)
			l.light(anchor,p-Vector3.UP*.23,"ff4826",1.68,5.5)
		origin(Vector3(side*3.26,0,-22.61))
		for k in 5:
			var p=Vector3(.039*cos(k),1.+.069*k,.04*sin(k))
			rod(p,p+Vector3.UP*.064,.233,EDGE)
			rod(p+Vector3.UP*.047,p+Vector3.UP*.054,.238,BRASS)
			box(p+Vector3(0,.026,.234),Vector3(.146,.033,.009),PAPER,MATTE)
	bake(25.)
