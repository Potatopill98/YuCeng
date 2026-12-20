extends Node3D
# Distances in metres along the existing service route. Local -Z is outbound.
const Track=preload("res://runout/breach/route.gd")
const RAM=[84,310,532]
const LIFT=[115,452,676]
const FORKS=[30,50,100,160,190,225,265,295,360,425,475,515,595,635,710]
const WIDTH=0.96
const INK="111c20"
const STEEL="576361"
const PALE="a3ada3"
const OXIDE="924935"
const RED="fd4827"
const TUBE="8bffec"
const STRIPE="fca853"
var stage
var path
var grain=ShaderMaterial.new()
var bins={}
var basis_at=Transform3D.IDENTITY
var rng=RandomNumberGenerator.new()
var forms=[]
var sides
var lifts=[]
var jaws=[]
var count=0
var sector=0

func place(d):
	var f=path.at(d+.2)-path.at(d-.2)
	return Transform3D(Basis(Vector3.UP,atan2(-f.x,-f.z)),path.at(d))

func shape(t,p,s,c,l=0.,b=Basis.IDENTITY):
	var key=sector*4+t
	if not bins.has(key): bins[key]=[]
	var a=Color(c).srgb_to_linear()
	bins[key].append([basis_at*Transform3D(b*Basis.from_scale(s),p),Color(a.r,a.g,a.b,l)])
	count+=1

func box(x,y,z,w,h,d,c,l=0.,angle=0.):
	shape(0,Vector3(x,y,z),Vector3(w,h,d),c,l,Basis(Vector3.BACK,angle))

func bar(p,q,r,c,l=0.):
	shape(1,(p+q)*.5,Vector3(r,p.distance_to(q),r),c,l,Basis(Quaternion(Vector3.UP,p.direction_to(q))))

func flush():
	for key in bins:
		var data=bins[key]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=forms[key%4]
		mm.instance_count=data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_custom_data(i,data[i][1])
		var m=MultiMeshInstance3D.new()
		m.multimesh=mm
		m.material_override=grain
		m.visibility_range_end=42.
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(m)
	bins.clear()

func solid(parent,tr,size):
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=size
	hit.transform=tr
	parent.add_child(hit)

func plate(txt,x,y,z,h=.16):
	var tag=stage.label(self,basis_at*Vector3(x,y,z),txt,h/48.,"ffdfa3",true)
	tag.basis=basis_at.basis
	tag.visibility_range_end=24.
	tag.font_size=48

func build(level):
	stage=level
	path=stage.track
	rng.seed=2358047
	grain.shader=preload("res://art/plant.gdshader")
	grain.set_shader_parameter("grime",preload("res://art/fixed/grime.res"))
	var drum=CylinderMesh.new()
	drum.radial_segments=10
	drum.rings=1
	drum.height=1.
	var bulb=SphereMesh.new()
	bulb.radial_segments=10
	bulb.rings=6
	forms=[BoxMesh.new(),drum,bulb]
	sides=StaticBody3D.new()
	add_child(sides)
	for d in range(15,760,5):
		basis_at=place(d)
		sector=int(d/20.)
		var band=path.band(d)
		var slope=(d>=240 and d<=250) or (d>=270 and d<=280)
		var fork=d in FORKS
		var bay=false
		for p in Track.BAYS:
			if absf(path.stations[p]-d)<=5.: bay=true
		var gate=d in LIFT or d in [40,60,125,145,150,165,175,200,255,260,270,335,340,345,385,400,465,495,505,550,565,570,575,585,605,620,645,650,660,665,700,740,745]
		for v in stage.flaps:
			if absf(v.d-d)<5.: gate=true
		for v in RAM:
			if absi(v-d)<5: gate=true
		if not fork and d<685 and not gate and band!=6 and not (d>=245 and d<=295) and d not in [35,140,195,380,395,460,500,525,530,535,600,615,670]: overhead(d,band)
		if slope:
			for s in [-1,1]:
				for h in [.43,1.05]:
					var a=Vector3(s*2.16,h+Track.deck(d-2.5)-Track.deck(d),2.5)
					var b=Vector3(s*2.16,h+Track.deck(d+2.5)-Track.deck(d),-2.5)
					bar(a,b,.074,STEEL)
				box(2.16*s,.56,0.,.088,1.17,.11,INK)
			continue
		if not fork and not gate and band!=6 and band!=7 and not (d>=245 and d<=295):
			for s in [-1,1]:
				if d<70 and s==1: continue
				if stage.use_fold_span and s==1 and d in [305,310,315,320,325]: continue
				# The returned load may traverse the centre, never close either wall lane.
				# Retire intrusive old banks on both sides, not just the signed shoulder.
				if stage.use_return_case and d>=370 and d<=405: continue
				var x=(4.96 if bay else 1.97)*s
				var model=(int(d/5.)+s+band)%4
				if band==2 and s<0: model=0
				if band==3 and s>0: model=1
				if band>=4 and s<0: model=3
				match model:
					0: store(x,s,band==2)
					1: coolant(x,s)
					2: locker(x,s)
					3: cargo(x,s)
				if not bay:
					solid(sides,basis_at*Transform3D(Basis.IDENTITY,Vector3(s*1.95,1.23,0)),Vector3(.87,2.46,3.78))
				else:
					for i in 3: drum_at(s*3.15,-1.55+i*1.18,.7+.17*i)
		if not fork and band!=6: litter()
	for d in [22,108,183,278,438,542,660]:
		basis_at=place(d)
		sector=int(d/20.)
		bar(Vector3(-2.34,.68,0),Vector3(-1.62,.68,0),.17,STEEL)
		bar(Vector3(-1.7,.68,0),Vector3(-1.58,.68,0),.21,STRIPE,.28)
		box(-1.54,.37,0,.082,.72,.57,OXIDE)
	for d in ram_stations(): press(d)
	for d in LIFT: shutter(d)
	for lane in path.spurs:
		var d=lane.s
		basis_at=place(d+3.8)
		sector=int(d/20.)
		# Twin mint lozenges survive power loss. A single mark is inconclusive.
		for i in 2:
			box(-.53+i*.35,.033,.18,.24,.012,.068,TUBE,.8)
		basis_at=Transform3D(Basis(Vector3.UP,atan2(-lane.dir.x,-lane.dir.z)),lane.entry+lane.dir*3.8)
		box(-.53,.033,.18,.24,.012,.068,TUBE,.69)
		basis_at.origin+=lane.dir*1.17
		locker(-1.97,-1)
		solid(sides,basis_at*Transform3D(Basis.IDENTITY,Vector3(-1.95,1.23,0)),Vector3(.87,2.46,3.76))
		basis_at.origin=lane.bend+lane.out*8.7
		basis_at.basis=Basis(Vector3.UP,atan2(-lane.out.x,-lane.out.z))
		cargo(1.95,1)
	basis_at=place(10.)
	sector=0
	box(1.54,1.62,0,.93,.85,.09,INK)
	plate("外送  /  双标",1.54,1.83,.05,.12)
	for i in 2: box(1.37+i*.33,1.51,.052,.23,.06,.02,TUBE,1.)
	# A caged red pilot at each fixed point in the travelling light pool.
	for k in 85:
		var d=k*8+4
		if d>=684: break
		if d>=246 and d<=296: continue
		basis_at=place(d)
		sector=int(d/20.)
		var x=1.14 if k%2 else -1.14
		var b_idx:int=path.band(d)
		var h=3.10 if b_idx==6 else 3.09
		var roof=[4.3,7.8,4.6,10.9,5.6,4.2,3.55,5.8][b_idx]
		bar(Vector3(x,h+.12,0.),Vector3(x,roof,0.),.055,STEEL)
		bar(Vector3(x,h+.07,0.),Vector3(x,h+.181,0.),.39,INK)
		# Negative custom alpha denotes the warning lens in plant.gdshader.
		bar(Vector3(x,h-.23,0.),Vector3(x,h+.068,0.),.292,RED,-1.)
		for y in [h-.092,h-.245]:
			bar(Vector3(x,y,0.),Vector3(x,y+.026,0.),.323,STEEL)
		for j in 4:
			var offset=Vector3(.157,0,0).rotated(Vector3.UP,j*PI*.5)
			bar(Vector3(x,h-.24,0)+offset,Vector3(x,h+.08,0)+offset,.018,INK)
	service_fittings()
	flush()
	print("OUTBOUND / ",count," fittings, ",sides.get_child_count()," solid banks")

func service_fittings():
	# In tank coordinates. Keep the inspection window and plate clear.
	sector=0
	basis_at=stage.art_pass.body.transform
	box(1.15,1.975,1.19,.566,.052,.467,STEEL)
	box(1.15,1.945,1.413,.568,.096,.038,INK)
	box(1.15,1.94,1.32,.405,.019,.078,"f6d6a1",.58)
	for side in [-1.,1.]:
		var x=1.15+side*.243
		box(x,1.876,1.271,.027,.155,.165,STEEL)
		for y in [1.235,1.917]:
			bar(Vector3(x,y,1.19),Vector3(x,y,1.227),.034,PALE)
		# Service unions, rubber seals and threaded feed into the overhead slab.
		var foot=Vector3(side*.60,3.52,-.17)
		bar(foot,foot+Vector3.UP*.89,.136,OXIDE if side<0. else STEEL)
		for y in [.18,.785]:
			var end=foot+Vector3.UP*y
			bar(end-Vector3.UP*.05,end+Vector3.UP*.05,.282,STEEL)
			bar(end-Vector3.UP*.012,end+Vector3.UP*.012,.292,INK)
			for i in 6:
				var bolt=end+Vector3(.111,0,0).rotated(Vector3.UP,i*TAU/6.)
				bar(bolt-Vector3.UP*.067,bolt+Vector3.UP*.067,.025,PALE)
	# Flush trench covers. All inserts share the existing distance batches.
	for d in [17,59,134,176,209,288,369,416,433,458,491,528,562,614,655,694,728,749]:
		basis_at=place(d)
		sector=int(d/20.)
		for side in [-1.,1.]:
			var x=side*1.016
			box(x,.003,0,.313,.009,1.77,INK)
			for i in [-1.,1.]:
				box(x+i*.153,.01,0,.029,.013,1.79,STEEL)
				box(x,.011,i*.866,.29,.011,.054,OXIDE)
			for i in 22:
				box(x,.01,(i-10.5)*.077,.286,.012,.039,"717972" if i%6 else STEEL)

func overhead(d,band):
	if band==6:
		# Ultra-low claustrophobic 3.15 m compression vent ceiling ribs & red strip lamps.
		box(0.,2.96,0.,4.72,.16,.24,STEEL)
		box(0.,2.84,0.,1.72,.055,.10,RED,1.55)
		for s in [-1.,1.]:
			bar(Vector3(s*1.85,2.88,-2.5),Vector3(s*1.85,2.88,2.5),.16,OXIDE)
		return
	var top=3.38+(.51 if band in [1,3] else 0.)
	for s in [-1,1]:
		var x=s*1.62
		box(x,top,0,.54,.09,5.,STEEL)
		for i in 3:
			var a=x+.16*(i-1)
			bar(Vector3(a,top+.126,-2.5),Vector3(a,top+.126,2.5),.123,OXIDE if i==1 else INK)
		box(x,top+.82,1.73,.048,1.78,.048,PALE)
	box(0,top-.11,1.75,4.73,.19,.18,STEEL)
	box(0,top-.234,1.75,1.86,.06,.113,TUBE if band!=4 else STRIPE,1.72)
	var end=Vector3(-1.89,top-.18,-1.62)
	var fall=rng.randf_range(.18,.65)
	for j in range(1,11):
		var v=j*.1
		var next=Vector3(-1.89+v*3.78,top-.18-fall*4.*v*(1.-v),-1.62-.46*sin(PI*v))
		bar(end,next,.041,INK)
		end=next
	if d%15==0:
		for i in 5:
			var h=.32+rng.randf()*.74
			box(-1.65+.109*i,top-.19-h*.5,1.75,.034,h,.034,OXIDE)
			box(-1.65+.109*i,top-.19-h,1.75,.077,.12,.063,STRIPE,.16)

func store(x,s,organic):
	box(x+s*.39,1.47,0,.08,2.92,3.66,INK)
	for z in [-1.77,0.,1.77]:
		for k in [-.36,.36]: box(x+k,1.5,z,.07,3.,.07,PALE)
	for j in 5:
		var y=.24+j*.61
		box(x,y,0,.8,.065,3.62,STEEL)
		if j==4: break
		for i in 6:
			if rng.randf()<.23: continue
			var z=-1.49+.59*i
			var h=rng.randf_range(.35,.49)
			var c="8e6b46" if organic else "466d68"
			bar(Vector3(x,y+.05,z),Vector3(x,y+h,z),.39,c,.14)
			bar(Vector3(x,y+h,z),Vector3(x,y+h+.072,z),.41,PALE)
			box(x-s*.197,y+.12,z,.019,.095,.21,"c3af8d",.19)
			if organic:
				for k in [-1,1]:
					shape(2,Vector3(x-s*.18,y+h*.61,z+.064*k),Vector3(.14,.22,.15),"aa4733",.23,Basis(Vector3.RIGHT,.4*k))
				box(x-s*.25,y+h*.82,z,.02,.12,.025,OXIDE)
		box(x-s*.394,y-.027,.89,.027,.043,1.55,STRIPE,.32)

func coolant(x,s):
	# Three closed pressure vessels feed a common return header.
	bar(Vector3(x,3.893,-1.36),Vector3(x,3.893,1.36),.152,STEEL)
	for end in [-1.,1.]:
		bar(Vector3(x,3.893,end*1.33),Vector3(x,3.893,end*1.385),.207,OXIDE)
	for i in 3:
		var z=(i-1)*1.21
		bar(Vector3(x,0,z),Vector3(x,3.72,z),.58,"3f716f")
		for y in [.18,.88,2.42,3.21]:
			bar(Vector3(x,y,z),Vector3(x,y+.115,z),.72,STEEL)
		shape(2,Vector3(x,3.716,z),Vector3(.585,.26,.585),STEEL)
		bar(Vector3(x,3.78,z),Vector3(x,3.902,z),.124,OXIDE)
		for y in [.938,2.478]:
			bar(Vector3(x,y-.012,z),Vector3(x,y+.012,z),.728,INK)
			for k in 6:
				var pin=Vector3(x,y,z)+Vector3(.321,0,0).rotated(Vector3.UP,k*TAU/6.)
				bar(pin-Vector3.UP*.086,pin+Vector3.UP*.086,.036,PALE)
		box(x-s*.3,1.67,z,.04,1.39,.12,INK)
		box(x-s*.324,1.52,z,.018,1.03,.038,TUBE,.86)
		for j in 4: box(x-s*.336,1.11+.25*j,z,.02,.014,.139,PALE)
	# A shutoff wheel faces the arriving crew.
	bar(Vector3(x,1.24,1.53),Vector3(x,1.24,1.82),.125,PALE)
	var o=Vector3(x,1.24,1.85)
	for j in 12:
		var a=o+Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/12.)*.29
		var b=o+Vector3.RIGHT.rotated(Vector3.BACK,(j+1)*TAU/12.)*.29
		bar(a,b,.058,RED,.22)
		if j%3==0: bar(a,o,.043,OXIDE)

func locker(x,s):
	for z in [-1.21,0.,1.21]:
		box(x,1.36,z,.76,2.72,1.16,STEEL)
		box(x-s*.386,1.87,z,.04,1.21,.95,"2a383b")
		for j in 7: box(x-s*.419,1.53+.098*j,z,.072,.039,.81,PALE)
		for y in [.36,2.35]:
			box(x-s*.405,y,z-.531,.046,.176,.054,INK)
		box(x-s*.4,1.2,z+.513,.041,.398,.071,INK)
		bar(Vector3(x-s*.433,1.06,z+.513),Vector3(x-s*.433,1.34,z+.513),.046,PALE)
		box(x-s*.401,1.,z,.025,.51,.67,INK)
		for j in 3: box(x-s*.423,1.08,z-.18+.18*j,.031,.09,.076,RED if j==0 else TUBE,1.)
		box(x-s*.414,.64,z,.032,.095,.96,STRIPE,.26)
	box(x,2.43,1.804,.57,.21,.08,INK)
	box(x,2.43,1.852,.41,.078,.02,RED,1.35)

func drum_at(x,z,h):
	bar(Vector3(x,.03,z),Vector3(x,h,z),.68,OXIDE)
	for y in [.09,h*.62,h-.043]:
		bar(Vector3(x,y-.04,z),Vector3(x,y+.037,z),.709,INK)
	bar(Vector3(x,h*.34,z),Vector3(x,h*.46,z),.701,STRIPE,.17)

func cargo(x,s):
	for j in 3:
		var z=-1.23+j*1.18
		if j==2:
			drum_at(x,z,1.13)
			break
		for k in range(2+j):
			var y=.48+k*.81
			var stamp=posmod(sector*7+j*3+k,5)
			box(x,y,z,.74,.76,1.13,["725947","5e5245","866650","765949","58493e"][stamp])
			for a in [-.33,.33]:
				box(x,y,z+a,.781,.8,.062,INK)
				box(x-s*.398,y-.205,z+a,.031,.091,.084,STEEL)
			# Rolled lip, corner reinforcement and a stamped consignment slip.
			box(x,y+.331,z,.763,.061,1.142,"49382e")
			for a in [-.54,.54]:
				box(x-s*.373,y,z+a,.035,.714,.043,STEEL)
			var h=y+.032*stamp
			box(x-s*.378,h,z,.04,.312,.481,"cfbc91",.071)
			box(x-s*.402,h+.101,z,.017,.029,.432,OXIDE)
			for i in 9:
				var w=.009+.006*posmod(i*stamp+i*i,4)
				box(x-s*.402,h-.008,z-.18+.045*i,.017,.121,w,INK)
			box(x-s*.402,h-.109,z-.068,.017,.021,.244,STEEL)
			if stamp%2:
				bar(Vector3(x-s*.398,h-.089,z+.157),Vector3(x-s*.41,h-.089,z+.157),.091,OXIDE)
	for a in [-.28,.28]: box(x+a,.07,0,.16,.13,3.58,PALE)

func litter():
	var s=1 if rng.randf()>.5 else -1
	box(1.28*s,.019,0,.27,.018,4.94,INK)
	for j in 14: box(1.28*s,.031,-2.3+.35*j,.24,.013,.034,STEEL)
	for j in 6:
		var p=Vector3(rng.randf_range(.45,1.26)*s,.046+.001*j,rng.randf_range(-2.25,2.25))
		var b=Basis(Vector3.UP,rng.randf_range(-1.,1.))
		shape(0,p,Vector3(.24,.004,.318),"b5aa92",0.,b)
		shape(0,p+b*Vector3(0,.004,-.093),Vector3(.17,.003,.038),OXIDE,0.,b)

func ram_stations() -> Array:
	return [84,532] if stage.use_fold_span else RAM

func press(d):
	basis_at=place(d)
	sector=int(d/20.)
	var pbr=stage.pbr
	var rw=stage.real_world
	# Colossal grinding concrete-and-steel living corridor walls (zero neon arcade banners!).
	var wall_mat:Material=rw.material("dirty_concrete",Color("6e6b66"),0.36,0.16,0.34,0.62,0.0,1.38) if rw else pbr.mat("3a4042",0)
	for stage_idx in 3:
		var dz:float=(1-stage_idx)*2.25
		for s in [-1,1]:
			box(2.24*s,1.95,dz,.44,3.9,1.98,INK)
			var jaw=AnimatableBody3D.new()
			add_child(jaw)
			jaw.sync_to_physics=false
			solid(jaw,Transform3D.IDENTITY,Vector3(.38,3.60,2.14))
			var slab:=MeshInstance3D.new()
			var bm:=BoxMesh.new()
			bm.size=Vector3(.38,3.60,2.14)
			slab.mesh=bm
			slab.material_override=wall_mat
			slab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			jaw.add_child(slab)
			# Heavy corroded steel I-beam edge & rusty hydraulic pistons backing the crushing wall
			pbr.box(jaw,Vector3(-s*.195,0.,0.),Vector3(.05,3.56,2.12),"4b4d4d",0)
			for h in [-1.15,0.,1.15]:
				pbr.cyl(jaw,Vector3(s*.18,h,0.),Vector3(s*.72,h,0.),.22,"8e9496",3)
			if stage_idx==0:
				pbr.caged_lamp(jaw,Vector3(-s*.15,1.45,.95),"d92418",1.75)
			jaws.append([jaw,basis_at,d,s,dz,stage_idx])
	# Grimy heavy steel ceiling lintel beam (no neon text!)
	pbr.box(self,basis_at*Vector3(0.,3.62,2.55),Vector3(4.92,.48,.52),"363a3c",2)
	if rw:
		rw.spawn_model(self,"power_box_01",basis_at*Vector3(-2.15,1.55,3.1),Vector3(0.,basis_at.basis.get_euler().y+PI*.5,0.),Vector3.ONE*1.1)

func shutter(d):
	basis_at=place(d)
	sector=int(d/20.)
	var pbr=stage.pbr
	var rw=stage.real_world
	var low_band:bool=path.band(d)==6
	var h_door:float=2.95 if low_band else 3.25
	var door=AnimatableBody3D.new()
	door.sync_to_physics=false
	add_child(door)
	solid(door,Transform3D.IDENTITY,Vector3(4.56,h_door,.20))
	# Authentic corroded corrugated rolling blast shutter (zero arcade banners!)
	pbr.box(door,Vector3.ZERO,Vector3(4.56,h_door,.19),"585d5e",2)
	pbr.box(door,Vector3(0.,-h_door*.5+.14,.11),Vector3(4.50,.22,.08),"303436",0)
	for s in [-1.,1.]:
		pbr.box(door,Vector3(s*1.82,0.,.10),Vector3(.20,h_door-.10,.06),"282c2e",0)
	var top_y:float=3.12 if low_band else 3.40
	var lamp=pbr.box(self,basis_at*Vector3(1.65,top_y-.25,.26),Vector3(.26,.16,.07),"6ce6b8",6,1.65)
	lamp.basis=basis_at.basis
	var red_lamp=pbr.box(self,basis_at*Vector3(1.65,top_y-.25,.25),Vector3(.26,.16,.06),"e62618",6,1.85)
	red_lamp.basis=basis_at.basis
	lifts.append([door,basis_at,d,lamp,red_lamp,h_door])
	box(0,top_y+.28,0,4.86,.56,.48,INK)
	if rw:
		rw.make_exit_sign(self,basis_at*Transform3D(Basis.IDENTITY,Vector3(0.,top_y-.08,.36)),"EXIT")
	for s in [-1.,1.]:
		box(s*2.26,h_door*.5,0.,.26,h_door,.44,STEEL)

# Progress is the host's monotone high-water mark. Once lifted, a door
# stays clear even if the leader disconnects or backtracks.
func drive(front):
	for a in lifts:
		# Stuttering pneumatic catch-and-rocket lift (strictly monotone, fully open by d-2.8m).
		var pre=smoothstep(a[2]-11.6,a[2]-8.3,front)*.24
		var surge=smoothstep(a[2]-7.1,a[2]-2.8,front)*.76
		var u=pre+surge
		var h_door:float=a[5] if a.size()>5 else 3.03
		a[0].transform=a[1]*Transform3D(Basis.IDENTITY,Vector3.UP*(h_door*.5+u*(h_door+.18)))
		a[3].visible=u>.52
		if a.size()>4: a[4].visible=not a[3].visible
	for a in jaws:
		var dz:float=a[4] if a.size()>4 else 0.
		var stage_idx:int=a[5] if a.size()>5 else 0
		var lead:float=float(stage_idx)*1.75
		var u=smoothstep(a[2]-11.2+lead,a[2]-6.6+lead,front)
		a[0].transform=a[1]*Transform3D(Basis.IDENTITY,Vector3(a[3]*lerpf(2.06,WIDTH+.15,u),1.56,dz))


