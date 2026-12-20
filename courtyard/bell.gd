extends "res://office/site_finishes.gd"

const Cast=preload("res://courtyard/ironwork.res")
var shell:MeshInstance3D
var tongue:MeshInstance3D

func mount():
	origin(Vector3(.941,0,1.902))
	rod(Vector3.ZERO,Vector3.UP*.2,.34,"77726b",MATTE)
	rod(Vector3.UP*.15,Vector3.UP*2.11,.079,PAINT)
	for y in [.204,.256,.416,.692,.983,1.121,2.093]:
		rod(Vector3.UP*y,Vector3.UP*(y+.058),.103,BRASS if y==.256 else INK)
	for i in 8:
		var foot=Vector3(sin(i*PI*.25)*.253,.2,cos(i*PI*.25)*.253)
		rod(foot,foot+Vector3.UP*.044,.024,OXIDE)
	for j in 2:
		var p=Vector3(0,1.574,0) if j==0 else Vector3(0,.838,0)
		var d=Vector3(1.247,.88,.207) if j==0 else Vector3(.94,.326,.149)
		box(p,d,PAINT,ENAMEL,Vector3.ZERO,true)
		box(p+Vector3.BACK*d.z*.51,Vector3(d.x-.06,d.y-.055,.028),BRASS,METAL,Vector3.ZERO,true)
		box(p+Vector3.BACK*d.z*.56,Vector3(d.x-.088,d.y-.083,.024),INK)
		for sx in [-1,1]:
			for sy in [-1,1]:
				bolt(p+Vector3(sx*(d.x*.5-.059),sy*(d.y*.5-.059),d.z*.56+.013))
	for i in 9:
		box(Vector3(-.062+i*.071,1.942,.129),Vector3(.045,.03,.004),EDGE if i%3==0 else INK,MATTE)
	box(Vector3(0,2.036,0),Vector3(1.39,.094,.43),OXIDE,METAL,Vector3.ZERO,true)
	box(Vector3(0,2.005,.206),Vector3(1.38,.026,.037),BRASS)
	for s in [-1,1]:
		var z=s*.101
		var stanchion=Vector3(-.429,1.964,z)
		rod(stanchion,Vector3(-.429,2.589,z),.043,INK)
		rod(Vector3(-.419,2.219,z),Vector3(-.757,2.555,z),.034,PAINT)
		box(Vector3(-.736,2.572,z),Vector3(.79,.071,.074),PAINT,METAL,Vector3.ZERO,true)
		rod(Vector3(-.889,2.575,z),Vector3(-.889,2.508,z),.04,INK)
		rod(Vector3(-.889,2.51,z),Vector3(-.889,2.51,z*1.32),.038,BRASS)
		for x in [-1.087,-.89,-.441]:
			bolt(Vector3(x,2.57,.14*s))
		for i in 8:
			var a=i*PI/4.
			var b=a+PI/4.
			rod(Vector3(-.559+.095*cos(a),2.43+.095*sin(a),z),Vector3(-.559+.095*cos(b),2.43+.095*sin(b),z),.011,OXIDE)
	rod(Vector3(-.889,2.51,-.129),Vector3(-.889,2.51,.129),.026,BRASS)
	bake(0.)
	var metal=ShaderMaterial.new()
	metal.shader=preload("res://courtyard/bronze.gdshader")
	metal.set_shader_parameter("wear",Wear)
	metal.set_shader_parameter("oxide",preload("res://runout/breach/assets/textures/rusty_metal_02/diff.jpg"))
	metal.set_shader_parameter("relief",preload("res://runout/breach/assets/textures/rusty_metal_02/nor.jpg"))
	for key in ["bronze","clapper"]:
		var item=MeshInstance3D.new()
		item.mesh=Cast.get_meta(key)
		item.material_override=metal
		item.position=Vector3(.052,2.55,1.902)
		anchor.add_child(item)
		if key=="bronze":shell=item
		else:tongue=item

func ring(age:float,reduced:bool):
	if age<0. or age>3.:
		if tongue.rotation!=Vector3.ZERO or shell.rotation!=Vector3.ZERO:
			tongue.rotation=Vector3.ZERO
			shell.rotation=Vector3.ZERO
		return
	var amplitude=(.43 if reduced else 1.)*exp(-2.43*age)
	shell.rotation.z=.127*sin(10.2*age)*amplitude
	tongue.rotation.z=.43*sin(13.1*age)*amplitude
	tongue.rotation.x=.129*sin(8.*age)*amplitude
