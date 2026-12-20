extends RefCounted

const HAIR="0a1112"
const FLESH="aba790"
const RUBBER="2a3835"
const SLEEVE="59655c"
var skin=ShaderMaterial.new()
var skull
var body
var head
var elbows=[]
var wrists=[]
var palms=[]
var boots=[]
var apron
var apparition

func sculpt():
	# Build an elongated mask with hollow temples, a high nose and recessed lids.
	var points=PackedVector3Array()
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 77:
		var phi=(row/76.-.5)*PI
		for i in 113:
			var theta=i/112.*TAU-PI
			var y=sin(phi)
			var x=cos(phi)*sin(theta)*(1.-.28*maxf(0.,-y))
			var z=cos(phi)*cos(theta)
			if z>0.:
				var eye=Vector2((absf(x)-.36)/.27,(y-.148+.083*x)/.159)
				var nose=Vector2(x/.106,(y+.021)/.235)
				var cheek=Vector2((absf(x)-.482)/.18,(y+.23)/.18)
				var lips=Vector2(x/.27,(y+.44)/.14)
				z+=smoothstep(.0,.41,z)*(.294*exp(-nose.length_squared())-.18*exp(-eye.length_squared())-.126*exp(-cheek.length_squared())-.09*exp(-lips.length_squared()))
			points.append(Vector3(x,y,z))
	for row in 76:
		for i in 112:
			var k=row*113+i
			for n in [k,k+113,k+1,k+1,k+113,k+114]: tool.add_vertex(points[n])
	tool.generate_normals()
	tool.index()
	return tool.commit()

func mask(g,parent):
	var h=g.root3(parent,Vector3.ZERO)
	var m=MeshInstance3D.new()
	h.add_child(m)
	m.mesh=skull
	m.material_override=skin
	m.scale=Vector3(.189,.275,.195)
	g.oval(h,Vector3(0,.029,-.059),Vector3(.418,.558,.35),HAIR)
	for s in [-1,1]:
		for i in 11:
			var p=Vector3(s*(.121+.006*i),.166,.112-.021*i)
			var a=p+Vector3(s*(.046-.0018*i),-.227,.036)
			var b=a+Vector3(sin(i*3.4)*.028,-.31-.027*(i%5),.027)
			var c=b+Vector3(-s*.037,-.158-.014*(i%4),.043)
			g.beam(h,p,a,.009,HAIR,0)
			g.beam(h,a,b,.008 if i%3 else .005,HAIR,0)
			g.beam(h,b,c,.0037,HAIR,0)
	return h

func palm(g,parent,s):
	var hand=g.root3(parent,Vector3.ZERO)
	g.oval(hand,Vector3.ZERO,Vector3(.151,.188,.062),FLESH)
	g.oval(hand,Vector3(-.036*s,-.01,.012),Vector3(.077,.126,.055),"988f7d")
	g.oval(hand,Vector3(.008*s,-.145,-.047),Vector3(.094,.267,.14),SLEEVE)
	for i in 5:
		var base=Vector3((i-2.5)*.031*s,.056-.006*absf(i-2),0.)
		var h=[.087,.148,.172,.151,.113][i]
		var spread=[-.071,-.047,-.011,.031,.069][i]*s
		if i==0: base=Vector3(-s*.043,-.021,.01)
		var mid=base+Vector3(spread*.6,h*.49,.018)
		var end=base+Vector3(spread,h*.83,.056)
		var tip=base+Vector3(spread*.98,h,.091)
		for pair in [[base,mid,.035],[mid,end,.029],[end,tip,.023]]:
			link(g.oval(hand,Vector3.ZERO,Vector3.ONE,FLESH),pair[0],pair[1],pair[2])
		g.oval(hand,mid,Vector3.ONE*.034,"958873")
		g.oval(hand,end,Vector3.ONE*.029,"766c62")
		link(g.oval(hand,Vector3.ZERO,Vector3.ONE,"211917"),tip,tip+Vector3(-.004*s,-.004,.029),.014)
	return hand

func layer(root,id):
	for m in root.find_children("*","VisualInstance3D",true,false):
		m.layers=id
		if m is GeometryInstance3D: m.cast_shadow=0

func build(g):
	skin.shader=preload("res://bath/skin.gdshader")
	skin.set_shader_parameter("grain",g.grain)
	skull=sculpt()
	body=g.root3(g,Vector3.ZERO)
	body.name="OtherSide"
	apron=g.root3(body,Vector3(0,1.,0))
	g.oval(apron,Vector3(0,.071,0),Vector3(.49,.943,.347),RUBBER)
	g.oval(apron,Vector3(0,.319,0),Vector3(.695,.296,.317),SLEEVE)
	var skirt=MeshInstance3D.new()
	skirt.mesh=CylinderMesh.new()
	skirt.mesh.top_radius=.202
	skirt.mesh.bottom_radius=.341
	skirt.mesh.height=.78
	skirt.mesh.radial_segments=26
	skirt.material_override=g.material("283a36",0)
	apron.add_child(skirt)
	skirt.position=Vector3(0,-.238,0)
	skirt.scale.z=.68
	g.beam(apron,Vector3(0,.26,0),Vector3(0,.67,.136),.099,FLESH,0)
	for s in [-1,1]:
		g.beam(apron,Vector3(s*.19,.39,.102),Vector3(s*.107,.13,.168),.025,"382f24",0)
		g.beam(apron,Vector3(s*.142,-.32,0),Vector3(s*.164,-.87,-.045),.07,HAIR,0)
		boots.append(g.oval(apron,Vector3(s*.16,-.89,.041),Vector3(.148,.159,.299),IRON_COLOR))
		elbows.append(g.oval(body,Vector3.ZERO,Vector3.ONE,SLEEVE))
		wrists.append(g.oval(body,Vector3.ZERO,Vector3.ONE,FLESH))
		palms.append(palm(g,body,s))
	head=mask(g,body)
	layer(body,2)
	body.visible=false

const IRON_COLOR="172623"

func link(piece,a,b,r):
	piece.position=(a+b)*.5
	piece.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	piece.scale=Vector3(r,a.distance_to(b)+r*.67,r)

func pose(eye,mirror,t,wipe,phase):
	var approach=smoothstep(.0,3.47,wipe)
	var palm_time=smoothstep(2.28,2.82,wipe)
	var side=-1. if phase==1 else 1.
	var lean=side*(.71+.1*sin(t*2.1))
	var forward=lerpf(8.95,.45,approach)
	# Approach the wiped patch even when the observer stands to one side.
	var lateral=eye.x-mirror.x
	var x=mirror.x+lean*(1.-palm_time*.82)-lateral*minf(1.15,forward/maxf(1.,eye.z-mirror.z))
	x=clampf(x,mirror.x-1.96,mirror.x+1.96)
	body.position=Vector3(x,0,mirror.z+forward)
	body.rotation.y=PI+atan2(x-eye.x,forward+eye.z-mirror.z)
	var beat=sin(wipe*9.)
	apron.position=Vector3(beat*.048,1.+.048*sin(wipe*18.),-.043)
	head.position=Vector3(-.079*side,1.645+.075*cos(wipe*6.),.154+.086*palm_time)
	head.rotation=Vector3(-.25+.19*approach,.06*sin(t*3.),side*(.41+.23*sin(t*1.6)-.77*palm_time))
	for i in 2:
		var s=i*2-1
		boots[i].position.z=.062+beat*s*.22
		var shoulder=apron.position+Vector3(.286*s,.286,.012)
		var press=palm_time if s==side else smoothstep(2.89,3.47,wipe)
		var elbow=shoulder+Vector3(.161*s,-.471+press*.267,.137*beat*s+.186*press)
		var wrist=Vector3(.32*s,.496+.14*s*beat,.32-.19*beat*s)
		wrist=wrist.lerp(Vector3(.369*s,1.576+.076*s,minf(forward-.153,1.22)),press)
		link(elbows[i],shoulder,elbow,.139)
		link(wrists[i],elbow,wrist,.083)
		palms[i].position=wrist
		palms[i].rotation=Vector3(2.77*(1.-press),0.,-s*.25)
	if outfit and outfit.active: outfit.update(t,palm_time)
	skin.set_shader_parameter("open",smoothstep(2.41,3.54,wipe))

func scare(g,cam,age,soft):
	if age<0. or age>1.13:
		if apparition: apparition.visible=false
		return false
	if not apparition:
		apparition=g.root3(cam,Vector3.ZERO)
		mask(g,apparition)
		for s in [-1,1]:
			var hand=palm(g,apparition,s)
			hand.position=Vector3(.273*s,-.101,.072)
			hand.scale=Vector3.ONE*.84
			hand.rotation.y=s*.29
			hand.rotation.z=.13*s
		layer(apparition,4)
		dress(g.lighting.cotton)
	apparition.visible=true
	var rush=smoothstep(0.,.28 if soft else .156,age)
	if g.lighting.cotton:
		rush=smoothstep(0.,.46,age)
		close_outfit.update(age,rush)
		soft=true
	var tilt=sin(37.*age)*.028 if not soft else 0.
	apparition.position=Vector3(.022*sin(9.*age),.039,-lerpf(1.15,.644 if soft else .498,rush)+.018*sin(age*17.))
	if g.lighting.cotton: apparition.position.z=-lerpf(1.32,.82,rush)
	apparition.rotation=Vector3(.04,tilt,.38-.61*rush+tilt)
	skin.set_shader_parameter("open",smoothstep(.0,.31,age))
	return true

const Outfit=preload("res://office/cotton.gd")
var outfit
var close_outfit

func dress(on):
	if on and not outfit:
		outfit=Outfit.new()
		outfit.mirror(self)
	if outfit: outfit.wear(on)
	if on and apparition and not close_outfit:
		close_outfit=Outfit.new()
		close_outfit.cameo(apparition,2)
		layer(apparition,4)
	if close_outfit: close_outfit.wear(on)
