extends RefCounted
## Tailoring bench. Cut & sew an empty coverall offline. Its left shoulder is
## the bind origin; UV2.x is a binary bone weight, not a per-instance CPU rig.
const POCKET=Color("#42616b")
const SHELL=Color("#375460")
const SEAM=Color("#769294")
const UNDER=Color("#23343c")
const STRIP=Color("#d8aa60")
const THREAD=Color("#fff3ce")
var cut:=SurfaceTool.new()
var sleeve:=false
var triangles:=0
var far:=false
var sides:=19

func vert(p:Vector3,n:Vector3,col:Color)->void:
	col.a=.631
	cut.set_color(col)
	cut.set_uv2(Vector2(1. if sleeve else 0.,.0))
	cut.set_normal(n)
	cut.add_vertex(p)

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,n:Vector3)->void:
	vert(a,n,col);vert(b,n,col);vert(c,n,col)
	vert(c,n,col);vert(d,n,col);vert(a,n,col)
	triangles+=2

func strip(a:Vector3,b:Vector3,w:float,col:Color,front:=Vector3.LEFT)->void:
	var cross:=(b-a).normalized().cross(front)*w*.5
	face(a+cross,b+cross,b-cross,a-cross,col,front)

func ring(p:Vector3,w:float,d:float,phase:float)->Array[Vector3]:
	var loop:Array[Vector3]=[]
	for i in sides:
		var t:=TAU*i/sides
		var crumple:=1.+.044*sin(7.*t+phase)+.063*sin(4.*t+phase*.424)
		loop.append(p+Vector3(d*cos(t)*crumple,.009*sin(3.*t+phase),w*sin(t)*crumple))
	return loop

func fabric(top:Array[Vector3],bottom:Array[Vector3],tint:Color)->void:
	for i in sides:
		var j:=(i+1)%sides
		var n:=(bottom[i]-top[i]).cross(top[j]-top[i]).normalized()
		var mid:=(bottom[i]+top[i])*.5
		var centre:=(bottom[(i+sides/2)%sides]+top[(i+sides/2)%sides])*.5
		if n.dot(mid-centre)<.0:n=-n
		face(top[i],top[j],bottom[j],bottom[i],tint,n)

func arm(left:bool)->void:
	sleeve=left
	var s:=1. if left else -1.
	var p:=Vector3.ZERO if left else Vector3(.0,.0,-.684)
	var top:=ring(p+Vector3.UP*.072,.023,.027,.118)
	var levels:=[[.0,.128,.138,.001],[.084,.146,.128,.004],[.224,.121,.117,.038],[.248,.119,.117,.049],
		[.314,.112,.108,.056],[.402,.104,.105,.072],[.436,.124,.107,.081],[.486,.109,.098,.072],
		[.558,.102,.097,.076],[.683,.111,.114,.102],[.725,.087,.093,.107],[.817,.093,.094,.106],[.827,.061,.072,.105]]
	for i in levels.size():
		var spec:Array=levels[i]
		var centre:=p+Vector3(.0,-spec[0],s*spec[3])
		# Preserve cuff silhouette across the air shaft. No distant stitch detail.
		var fold:float=float(spec[1])+(.039*smoothstep(.34,.72,float(spec[0])) if far else .0)
		var bottom:=ring(centre,fold,spec[2],i*.248)
		var tint:=STRIP if i in [3,4] else (UNDER if i in [10,12] else SHELL)
		fabric(top,bottom,tint)
		top=bottom
	if left and not far:
		# Three stitches only on the close, inspectable sleeve. Broken dark seam.
		strip(Vector3(-.126,-.369,.081),Vector3(-.123,-.626,.092),.024,UNDER)
		for i in 3:
			var p1:=Vector3(-.136,-.416-i*.076,.019)
			var p2:=p1+Vector3(.0,[-.022,.011,-.029][i],.136)
			strip(p1,p2,.021,THREAD)
			strip(p2,p2+Vector3(.016,-.013,.004),.014,SEAM,Vector3(.0,.0,1.))
	sleeve=false

func shape(long_view:bool)->ArrayMesh:
	far=long_view
	sides=10 if far else 26
	cut.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre:=Vector3(.0,.0,-.342)
	var top:=ring(centre+Vector3.UP*.138,.146,.114,.0)
	var levels:=[[.067,.148,.138],[.026,.361,.167],[-.116,.382,.163],[-.137,.355,.147],
		[-.231,.349,.152],[-.263,.353,.151],[-.425,.344,.146],[-.611,.361,.157],[-.824,.385,.163],
		[-.864,.393,.168],[-.883,.363,.153]]
	for i in levels.size():
		var v:Array=levels[i]
		var row:=ring(centre+Vector3.UP*v[0],v[1],v[2],i*.449)
		fabric(top,row,STRIP if i in [4] else (UNDER if i in [0,9] else SHELL))
		top=row
	strip(centre+Vector3(-.186,.047,.0),centre+Vector3(-.185,-.852,.0),.034,UNDER)
	for s:float in [-1.,1.]:
		face(centre+Vector3(-.182,.111,.0),centre+Vector3(-.182,.089,.143*s),centre+Vector3(-.187,-.115,.175*s),centre+Vector3(-.177,-.054,.0),SEAM,Vector3.LEFT)
		var pocket:=centre+Vector3(-.19,-.381,.171*s)
		strip(pocket,pocket+Vector3.DOWN*.214,.183,POCKET)
		strip(pocket,pocket+Vector3.DOWN*.041,.203,SEAM)
		if not far:
			strip(pocket+Vector3(-.002,-.199,-.086),pocket+Vector3(-.002,-.211,.086),.006,SEAM)
	if not far:
		for j in 4:
			var button:=centre+Vector3(-.195,-.281-j*.156,.0)
			strip(button,button+Vector3.DOWN*.021,.021,SEAM)
	arm(false)
	arm(true)
	cut.index()
	var mesh:=cut.commit()
	mesh.custom_aabb=AABB(Vector3(-.327,-.971,-1.024),Vector3(.654,1.345,2.065))
	return mesh
