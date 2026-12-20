extends RefCounted

# Local origin is the old headlamp plane, not the middle of the wheelbase.
const ENAMEL=0
const WINDOW=1
const METAL=2
const TRIM=3
const LENS=4
const COLORS=["9bbab1","152b30","a2b8b4","10191a","a4130a"]
const AXLES=[.84,3.44]
var shell:MeshInstance3D
var wheels=[]
var contact=ShaderMaterial.new()
var mat=ShaderMaterial.new()
var tool:SurfaceTool
var last_position=Vector3.ZERO

func quad(a,b,c,d,outward,kind):
	var normal=(b-a).cross(c-a).normalized()
	if normal.length_squared()<.1: return
	var reverse=normal.dot(outward)>0.
	if not reverse: normal=-normal
	for point in ([a,c,b,a,d,c] if reverse else [a,b,c,a,c,d]):
		tool.set_normal(normal)
		tool.set_color(Color(COLORS[kind]).srgb_to_linear())
		tool.set_uv(Vector2(kind,0.))
		tool.add_vertex(point)

func block(center,size,kind):
	var half=size*.5
	for axis in 3:
		var e=Vector3.ZERO
		var a=Vector3.ZERO
		var b=Vector3.ZERO
		e[axis]=half[axis]
		a[(axis+1)%3]=half[(axis+1)%3]
		b[(axis+2)%3]=half[(axis+2)%3]
		for s in [-1,1]:
			var p=center+e*s
			quad(p-a-b,p+a-b,p+a+b,p-a+b,e*s,kind)

func finish():
	tool.index()
	return tool.commit()

func part(parent,mesh):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func build(g,parent):
	mat.shader=preload("res://garage/ghost.gdshader")
	mat.set_shader_parameter("grain",g.grain)
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	bodywork()
	cabin()
	details()
	shell=part(parent,finish())
	shell.name="NightSedan"
	contact.shader=preload("res://garage/contact.gdshader")
	var shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(2.55,5.14)
	shadow.position=Vector3(0,.017,2.18)
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override=contact
	shell.add_child(shadow)
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	wheel()
	var mesh=finish()
	for z in AXLES:
		for s in [-1,1]:
			var tire=part(shell,mesh)
			tire.position=Vector3(.777*s,.317,z)
			if s<0: tire.rotation.y=PI
			wheels.append(tire)
	shell.visible=false

func bodywork():
	# Sweep the fenders around the tyres, with a thin rolled lip.
	var stations=[Vector2(.02,.38),Vector2(.15,.26)]
	for axle in AXLES:
		stations.append(Vector2(axle-.386,.245))
		for i in 17:
			var a=PI*i/16.
			stations.append(Vector2(axle-.382*cos(a),.332+.38*sin(a)))
		stations.append(Vector2(axle+.386,.245))
	stations.append(Vector2(4.26,.28))
	stations.append(Vector2(4.38,.39))
	for s in [-1,1]:
		var previous=[]
		for station in stations:
			var z=station.x
			var h=station.y
			var x=.887-.09*maxf(0.,1.-minf(z,4.4-z)/.44)
			var row=[Vector3(x*s,h,z),Vector3((x+.009)*s,h+.026,z),
				Vector3(x*s,.778,z),Vector3((x-.035)*s,.852,z)]
			if not previous.is_empty():
				for j in 3:
					quad(previous[j],row[j],row[j+1],previous[j+1],Vector3(s,0,0),METAL if j==0 else ENAMEL)
			previous=row
	# Bonnet, belt line, roof pillars, glass and boot are independent strips.
	var top=[[.02,.77,.852],[.44,.852,.887],[1.37,.852,.939],
		[3.59,.852,.954],[3.96,.852,.944],[4.38,.77,.87]]
	for i in top.size()-1:
		var a=top[i]
		var b=top[i+1]
		for s in [-1,1]:
			var outside=Vector3(0,1,0)
			quad(Vector3(a[1]*s,.852,a[0]),Vector3(b[1]*s,.852,b[0]),Vector3((b[1]-.095)*s,b[2],b[0]),Vector3((a[1]-.095)*s,a[2],a[0]),outside,ENAMEL)
			quad(Vector3((a[1]-.095)*s,a[2],a[0]),Vector3((b[1]-.095)*s,b[2],b[0]),Vector3(0,b[2]+.018,b[0]),Vector3(0,a[2]+.018,a[0]),outside,ENAMEL)
	for z in [.02,4.38]:
		var out=Vector3.FORWARD if z<1 else Vector3.BACK
		quad(Vector3(-.805,.38,z),Vector3(.805,.38,z),Vector3(.77,.854,z),Vector3(-.77,.854,z),out,ENAMEL)

func cabin():
	# z, half width, shoulder height, crown
	var rings=[[1.33,.839,.854,.94],[1.43,.827,.946,1.01],[1.98,.691,1.36,1.429],
		[2.07,.685,1.39,1.46],[2.57,.681,1.412,1.48],[3.01,.684,1.384,1.455],
		[3.105,.695,1.344,1.407],[3.585,.827,.95,1.012],[3.66,.837,.854,.946]]
	for i in rings.size()-1:
		var a=rings[i]
		var b=rings[i+1]
		for s in [-1,1]:
			var rim1=Vector3(a[1]*s,a[2],a[0])
			var rim2=Vector3(b[1]*s,b[2],b[0])
			var roof1=Vector3((a[1]-.066)*s,a[3]-.022,a[0])
			var roof2=Vector3((b[1]-.066)*s,b[3]-.022,b[0])
			quad(rim1,rim2,roof2,roof1,Vector3(s,1,0),ENAMEL)
			quad(roof1,roof2,Vector3(0,b[3],b[0]),Vector3(0,a[3],a[0]),Vector3.UP,WINDOW if i in [1,6] else ENAMEL)
			if i in [0,7]: continue
			var base1=Vector3(.852*s,.861,a[0])
			var base2=Vector3(.852*s,.861,b[0])
			quad(base1,base2,rim2,rim1,Vector3(s,0,0),WINDOW if i in [1,2,3,4] else ENAMEL)
	# Windscreen and rear pillar returns.
	for s in [-1,1]:
		var side=Vector3(s,0,0)
		for ends in [[Vector3(.831*s,.92,1.385),Vector3(.688*s,1.387,2.025)],[Vector3(.69*s,1.376,3.024),Vector3(.829*s,.908,3.61)],[Vector3(.855*s,.87,2.51),Vector3(.694*s,1.412,2.51)]]:
			var e=Vector3(0,0,.044)
			quad(ends[0]-e,ends[1]-e,ends[1]+e,ends[0]+e,side,TRIM)

func details():
	for z in [.003,4.39]:
		block(Vector3(0,.46,z),Vector3(1.704,.156,.116),TRIM)
		block(Vector3(0,.506,z),Vector3(1.72,.028,.125),METAL)
		block(Vector3(0,.598,z),Vector3(.452,.112,.055),TRIM)
		for y in [.549,.647]:
			block(Vector3(0,y,z),Vector3(.454,.008,.063),METAL)
	block(Vector3(0,.757,.009),Vector3(.892,.17,.051),TRIM)
	for i in 5: block(Vector3(0,.687+.034*i,-.019),Vector3(.889,.009,.012),METAL)
	block(Vector3(0,.758,-.033),Vector3(.08,.081,.021),METAL)
	for s in [-1,1]:
		block(Vector3(.657*s,.751,.003),Vector3(.366,.189,.054),TRIM)
		block(Vector3(.659*s,.73,4.385),Vector3(.362,.149,.055),LENS)
		block(Vector3(.659*s,.729,4.418),Vector3(.362,.016,.012),TRIM)
		block(Vector3(.885*s,.852,1.625),Vector3(.172,.053,.082),TRIM)
		block(Vector3(.988*s,.915,1.625),Vector3(.171,.119,.115),ENAMEL)
		block(Vector3(.988*s,.916,1.686),Vector3(.145,.096,.012),WINDOW)
		block(Vector3(.89*s,.525,2.14),Vector3(.016,.055,1.82),TRIM)
		block(Vector3(.895*s,.549,2.14),Vector3(.014,.01,1.82),METAL)
		block(Vector3(.87*s,.84,2.425),Vector3(.018,.023,2.49),METAL)
		for z in [1.38,2.51,3.48]:
			var h=.57 if z<3 else .116
			block(Vector3(.893*s,.831-h*.5,z),Vector3(.012,h,.013),TRIM)
		for z in [2.312,3.295]:
			block(Vector3(.894*s,.766,z),Vector3(.021,.046,.176),TRIM)
			block(Vector3(.907*s,.777,z),Vector3(.016,.021,.157),METAL)

func wheel():
	var profile=[[.105,.0],[.108,.072],[.09,.095],[.09,.154],[.107,.177],[.106,.195],[.118,.254],[.101,.298],[.077,.317],[-.084,.317],[-.11,.282],[-.11,.0]]
	for i in 40:
		var a=i*TAU/40.
		var b=(i+1)*TAU/40.
		var va=Vector3(0,sin(a),cos(a))
		var vb=Vector3(0,sin(b),cos(b))
		for j in profile.size()-1:
			var u=profile[j]
			var w=profile[j+1]
			var dir=Vector3.RIGHT if j<6 else (va if j<10 else Vector3.LEFT)
			var k=METAL if j<5 and not (j==2 and i%4<2) else TRIM
			var x=Vector3.RIGHT*u[0]
			var y=Vector3.RIGHT*w[0]
			quad(x+va*u[1],y+va*w[1],y+vb*w[1],x+vb*u[1],dir,k)

func update(parent,here,clock):
	var delta=parent.position-last_position
	last_position=parent.position
	var d=parent.to_local(here)
	d.z-=clampf(d.z,0.,4.38)
	var amount=1.-smoothstep(3.,21.,d.length())
	shell.visible=amount>.005
	if not shell.visible: return
	mat.set_shader_parameter("presence",.93*amount)
	mat.set_shader_parameter("clock",clock)
	if delta.length()<2.:
		for tire in wheels: tire.rotate_x(-delta.length()/.317)
	contact.set_shader_parameter("presence",amount)
