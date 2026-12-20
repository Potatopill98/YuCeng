extends "res://interior.gd"
# Auto-extracted exact geometry builders from 0.15 isolated prototype.
# This file is wholly stage geometry and props: no input, camera or clock.
const Track=preload("res://runout/breach/route.gd")
const ReturnCase=preload("res://runout/breach/return_crate.gd")
const PbrKit=preload("res://runout/breach/pbr_kit.gd")
const EARS=[0.,70.,147.,246.,348.,475.,595.,685.]
const WALLS=["525b58","4c5653","514d44","333d3d","424347","2e363c","8a8052","343d40"]
const FLOORS=["38403e","272f30","32322d","253032","373130","22262b","6e633e","252932"]
const LIGHTS=["d8dcd4","b8c4bc","c89c6a","6a9498","ba6c48","4e78a6","e6dd9c","748ca6"]
var track=Track.new()
var pbr:=PbrKit.new()
var real_world
var surf={}
var groups={}
var colliders:StaticBody3D
var pane:MeshInstance3D
var subject:Node3D
var hunter:Node3D
var flaps=[]
var use_pbr_art:=false
var use_fold_span:=false
var use_return_case:=false
var use_inspection_deck:=false
var chips=[]

func mat(key,c,glow=0.):
	if surf.has(key): return surf[key]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(c)
	m.roughness=.77
	if glow>0.:
		m.emission_enabled=true
		m.emission=Color(c)
		m.emission_energy_multiplier=glow
	surf[key]=m
	return m

func world():
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("192127")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("afbfc4")
	env.ambient_light_energy=.55
	env.fog_enabled=true
	env.fog_density=.018
	env.fog_light_color=Color("192127")
	var holder=WorldEnvironment.new()
	holder.environment=env
	add_child(holder)
	colliders=StaticBody3D.new()
	add_child(colliders)

func batch(key,p,size,material,solid=false,tilt=0.):
	if not groups.has(key): groups[key]=[material,[]]
	groups[key][1].append(Transform3D(Basis(Vector3.RIGHT,tilt).scaled_local(size),p))
	if solid:
		var body=CollisionShape3D.new()
		var shape=BoxShape3D.new()
		shape.size=size
		body.shape=shape
		body.position=p
		body.rotation.x=tilt
		colliders.add_child(body)

func piece(parent,p,size,material):
	var n=MeshInstance3D.new()
	var cube=BoxMesh.new()
	cube.size=size
	n.mesh=cube
	n.material_override=material
	n.position=p
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func sign_at(p,what,angle=0.):
	var s=Label3D.new()
	s.position=p
	s.rotation.y=angle
	s.pixel_size=.0033
	s.font_size=72
	s.modulate=Color("b5bfa7")
	s.outline_modulate=Color("182224")
	s.double_sided=false
	s.text=what
	add_child(s)
	return s

func build_map():
	var metal=mat("metal","394248")
	var wet=mat("wet","192225")
	var rail=mat("rail","707273")
	var brick=mat("baseband","27292e")
	var hood=mat("hood","25292c")
	var shades=[4.3,7.8,4.6,10.9,5.6,4.2,3.55,5.8]
	for cell in track.cells:
		var d=track.cells[cell]
		var band=track.band(d)
		var chunk=str(band)+":"+str(floori(float(cell.x)/5.))+":"+str(floori(float(cell.y)/5.))+":"
		var q=Track.pos(cell)+Vector3.UP*Track.deck(d)
		var height=shades[band]
		var wall=mat("w"+str(band),WALLS[band])
		var floor_mat=mat("f"+str(band),FLOORS[band])
		var neon=mat("l"+str(band),LIGHTS[band],.48 if band!=5 else .14)
		var tilt=0.
		if track.stations.has(cell) and d>237.5 and d<282.5:
			tilt=atan2(Track.deck(d+2.5)-Track.deck(d-2.5),5.)
		var depth=5./cos(tilt)
		var base=q-Vector3.UP.rotated(Vector3.RIGHT,tilt)*.15
		batch(chunk+"f",base,Vector3(5,.3,depth),floor_mat,true,tilt)
		var open_abyss:bool=use_pbr_art and ((d>=247.5 and d<=295.0) or (d>=687.5 and d<=752.5))
		if d<Track.BANDS[-1] and not (use_pbr_art and d>=247.5 and d<=295.0):
			batch(chunk+"h",q+Vector3.UP*height,Vector3(5,.2,5),hood)
			if posmod(cell.x*7+cell.y*3,5)<2 and band!=5:
				batch(chunk+"lamp-case",q+Vector3(0,height-.19,0),Vector3(2.22,.18,.35),metal)
				batch(chunk+"lamp",q+Vector3(0,height-.30,0),Vector3(1.83,.075,.16),neon)
		for axis in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if track.cells.has(cell+axis): continue
			var n=Vector3(axis.x,0.,axis.y)
			var shape=Vector3(.18,height,5.) if axis.x else Vector3(5.,height,.18)
			if open_abyss:
				# Rip open opaque walls onto bottomless abyss / torrential storm void!
				# Keep invisible safety rail collider + low fractured concrete curb visually.
				var body=CollisionShape3D.new()
				var cshape=BoxShape3D.new()
				cshape.size=shape
				body.shape=cshape
				body.position=q+n*2.48+Vector3.UP*height*.5
				colliders.add_child(body)
				var curb=Vector3(.26,.54,5.) if axis.x else Vector3(5.,.54,.26)
				batch(chunk+"wall",q+n*2.42+Vector3.UP*.27,curb,wall,false)
				continue
			batch(chunk+"wall",q+n*2.48+Vector3.UP*height*.5,shape,wall,true)
			batch(chunk+"rim",q+n*2.37+Vector3.UP*.33,Vector3(shape.x+.12,.63,shape.z+.12),brick)
			if band==1:
				batch(chunk+"rail",q+n*2.28+Vector3.UP*2.98,Vector3(shape.x+.30,.76,shape.z+.30),metal)
			if posmod(cell.x+cell.y,3)==0 and band!=6:
				batch(chunk+"pipes",q+n*2.30+Vector3.UP*(height-.93),Vector3(shape.x+.14,.23,shape.z+.14),rail)
			if band in [2,4,5]:
				batch(chunk+"siding",q+n*2.34+Vector3.UP*1.38,Vector3(shape.x+.15,1.16,shape.z+.15),wet)
		if band in [0,1,3,5,7] and posmod(cell.x*9+cell.y,4)==0:
			batch(chunk+"floor-water",q+Vector3(.6,.011,.25),Vector3(2.35,.012,1.26),wet)
	build_seals()
	for k in groups:
		var b=groups[k]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=b[1].size()
		for j in mm.instance_count: mm.set_instance_transform(j,b[1][j])
		var view=MultiMeshInstance3D.new()
		view.multimesh=mm
		view.material_override=b[0]
		view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
	# Keep only muted weathered sector stencils for 01..05 (compatible with art/breach_pass.gd).
	for i in range(1,mini(6,EARS.size())):
		var m=track.at(EARS[i]+5.)
		var dir=track.at(EARS[i]+5.2)-m
		var st=sign_at(m+Vector3(0.,2.85,.25),"%02d   %s"%[i,Track.NAMES[i]],atan2(-dir.x,-dir.z))
		if use_pbr_art:
			st.modulate=Color("6e746a")
			st.pixel_size=.0024
	# Retired primitive greybox bay placeholder cubes when commercial PBR art is active
	# (previously left giant untextured blocks clipping into drums in bays 2..7).
	var steel=mat("cabinet","4b5553")
	var dim=mat("dim","6d8d87",.23)
	if not use_pbr_art:
		for mid in Track.BAYS:
			var p=Track.pos(mid)
			var band=track.band(track.cells[mid])
			for k in [-1.,1.]:
				if band in [0,2]:
					piece(self,p+Vector3(k*3.75,1.29,0),Vector3(1.16,2.53,3.5),steel)
				elif band in [1,3]:
					piece(self,p+Vector3(k*4.2,3.6,0),Vector3(2.65,.43,9.8),steel)
					piece(self,p+Vector3(k*3.05,4.11,0),Vector3(.11,.78,9.5),rail)
				else:
					piece(self,p+Vector3(k*3.85,.91,0),Vector3(1.7,1.8,3.8),steel)
	# The case is to the left of the exit line, not across it.
	subject=Node3D.new()
	subject.position=Vector3(-3.42,0.,-3.)
	add_child(subject)
	piece(subject,Vector3(0.,.51,0.),Vector3(2.18,1.01,2.32),metal)
	piece(subject,Vector3(0.,3.66,0.),Vector3(2.11,.21,2.27),metal)
	var glass=StandardMaterial3D.new()
	glass.albedo_color=Color(.43,.78,.71,.32)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness=.19
	pane=piece(subject,Vector3(0.,2.34,0.),Vector3(1.94,2.55,1.98),glass)
	for i in 13:
		var chip=piece(subject,Vector3.ZERO,Vector3(.12,.19,.035),dim)
		chip.visible=false
		chips.append(chip)
	var dark=mat("black","141b1e")
	hunter=Node3D.new()
	hunter.visible=false
	add_child(hunter)
	for i in 11:
		var x=float(i%4)-1.5
		var y=float(i)/10.
		var arm=piece(hunter,Vector3(x*.68,1.2+1.35*y,-.25+sin(i*2.2)*.27),Vector3(.30+.18*y,2.3-y*.45,.42),dark)
		arm.rotation.z=x*.33
	piece(hunter,Vector3(0.,2.44,0.),Vector3(1.64,.42,.47),mat("ash","61625b",.12))
	var end=track.at(track.total)
	piece(self,end+Vector3(0,2.75,-.8),Vector3(4.2,.18,.30),mat("outer","aec2d0",.9))
	sign_at(end+Vector3(0,2.2,-.66),"夜间出货  •  23:58")
	build_flaps()

# A shutter is a real collision surface in front of the old end wall.
# The signature on the reverse side of the elbow is a clue, not a HUD hint.

func build_seals():
	var alloy=mat("seal-laminate","323b3b")
	var slat=mat("seal-slat","596265")
	var ink=mat("seal-tab","c49a5e",.49)
	var receipts=[
		"047    交接数：2",
		"047    复核人：047",
		"047    入库：23:58",
		"047    出库：23:57",
		"047    冷藏位：空",
		"047    配电：已断",
		"047    风道：负压",
		"047    车内人数：0",
		"047    签收：未到"
	]
	for i in track.spurs.size():
		var b=track.spurs[i]
		var n=b.out
		var width=Vector3(absf(n.z),0.,absf(n.x))
		var depth=n.abs()
		var back=track.dead_end[i]+n*1.65
		var id="blind-%d-"%i
		batch(id+"shutter",back+1.94*Vector3.UP,width*4.88+Vector3.UP*3.88+depth*.28,alloy,true)
		colliders.get_child(-1).name="ArchiveSeal_%d"%roundi(b.s)
		for j in 8:
			batch(id+"rib",back+Vector3.UP*(.23+j*.47)-n*.16,width*4.66+Vector3.UP*.04+depth*.08,slat)
		for side in [-1.,1.]:
			batch(id+"tab",back+width*(2.12*side)+Vector3.UP*1.82-n*.19,
				width*.14+Vector3.UP*2.65+depth*.08,ink)
		var yaw=atan2(-n.x,-n.z)
		sign_at(back-n*.28+Vector3.UP*2.49,"闭  锁",yaw)
		sign_at(back-n*.28+Vector3.UP*1.55,receipts[i],yaw)

func build_flaps():
	var edge=mat("flap-edge","695e4b")
	var blade=mat("flap","393c3b")
	var gasket=mat("gasket","8e784c",.12)
	for i in [0,1,2,3,4]:
		var d=[70.,133.,218.,319.,426.][i]
		if use_fold_span and i==3:
			# Preserve the host event clock 3, and retire this physical flap.
			flaps.append({d=d,fold=true})
			continue
		if use_return_case and i==ReturnCase.SLOT:
			# Retire the whole 426m flap. This timestamp belongs only to
			# the case's s371 start, never two unrelated objects.
			flaps.append({d=ReturnCase.TRIGGER_STATION,return_case=true})
			continue
		var pos=track.at(d)
		var f=(track.at(d+.6)-track.at(d-.6)).normalized()
		var yaw=atan2(-f.x,-f.z)
		var side=1 if i%2==0 else -1
		var root=Node3D.new()
		root.position=pos+Vector3(2.27*side,0.,0.).rotated(Vector3.UP,yaw)
		root.rotation.y=yaw
		add_child(root)
		if use_inspection_deck and i==2:
			# Preserve the original clock/distance and spatial sound origin.
			root.name="InspectionDeckS218Cue"
			flaps.append({d=d,inspection_deck=true,pivot=root})
			continue
		var pivot=AnimatableBody3D.new()
		pivot.sync_to_physics=false
		root.add_child(pivot)
		# Photorealistic rusted corrugated blast bulkhead leaf + heavy steel hinge barrel.
		pbr.box(pivot,Vector3(0.,1.44,-1.05),Vector3(.15,2.82,2.08),"555b5c",2)
		pbr.box(pivot,Vector3(0.,2.82,-1.05),Vector3(.22,.16,2.10),"4a4946",0)
		pbr.box(pivot,Vector3(0.,.14,-1.05),Vector3(.18,.14,2.10),"24292b",5)
		pbr.box(pivot,Vector3(-side*.085,1.44,-2.01),Vector3(.05,2.68,.09),"8f2a1d",6,.75)
		pbr.cyl(root,Vector3(0.,0.,0.),Vector3(0.,2.92,0.),.24,"363c3e",3)
		for hy in [.36,1.44,2.52]:
			pbr.cyl(root,Vector3(0.,hy-.08,0.),Vector3(0.,hy+.08,0.),.31,"59676a",3)
		var stop=CollisionShape3D.new()
		var shape=BoxShape3D.new()
		shape.size=Vector3(.13,2.87,2.10)
		stop.position=Vector3(0.,1.44,-1.05)
		stop.shape=shape
		pivot.add_child(stop)
		flaps.append({d=d,side=side,pivot=pivot,beg=-1.,called=false,yaw=yaw})

