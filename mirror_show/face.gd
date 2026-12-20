extends BoneAttachment3D

# The understudy keeps the player's exact rig, including the helmet and straps.
# This shell only comes through the rubber visor during the turn.
var shell=MeshInstance3D.new()
var skin=ShaderMaterial.new()
var revealed=false
var plush=Node3D.new()
var cotton=false

func mount(worker,grain,shared_shell=null):
	worker.rig.add_child(self)
	bone_name="Head"
	skin.shader=preload("res://mirror_show/face.gdshader")
	skin.set_shader_parameter("grain",grain)
	skin.set_shader_parameter("portrait",preload("res://mirror_show/portrayal.res"))
	add_child(shell)
	shell.mesh=shared_shell if shared_shell!=null else sculpt()
	shell.material_override=skin
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.extra_cull_margin=.10
	shell.hide()
	add_child(plush)
	plush.hide()
	# Reuse the office fabric and keep the silhouette inside the helmet rim.
	var cloth=preload("res://office/cotton.gd").new()
	cloth.sphere.radial_segments=20
	cloth.sphere.rings=10
	cloth.puff(plush,Vector3(0,.022,.16),Vector3(.304,.257,.185),cloth.MILK)
	for side in [-1,1]:
		var ear=cloth.pivot(plush,Vector3(.078*side,.16,.164))
		ear.rotation.z=-side*.22
		cloth.puff(ear,Vector3.ZERO,Vector3(.084,.185,.072),cloth.MILK)
		cloth.puff(ear,Vector3(0,.005,.025),Vector3(.048,.126,.031),"ffaaa1")
		cloth.puff(plush,Vector3(.057*side,.038,.25),Vector3(.028,.036,.019),cloth.TEA)
		cloth.puff(plush,Vector3(.057*side-.004,.045,.259),Vector3.ONE*.009,"ffffff")
		cloth.puff(plush,Vector3(.086*side,-.002,.233),Vector3(.042,.025,.016),cloth.ROSE)
		cloth.puff(plush,Vector3(.016*side,-.014,.25),Vector3(.052,.042,.024),"fffaf0")
		cloth.puff(plush,Vector3(.009*side,-.019,.262),Vector3(.022,.005,.004),cloth.TEA,side*.34)
	cloth.puff(plush,Vector3(0,-.007,.264),Vector3(.025,.016,.013),"a24b51")
	cloth.star(plush,Vector3(-.075,.114,.207),.29)

func costume(on):
	cotton=on
	plush.visible=on and revealed
	shell.visible=not on and revealed

func reveal(amount,smile):
	if amount<=0.:return
	if not revealed:
		revealed=true
		costume(cotton)
	# Come forward through the visor, never offset the worker's body.
	shell.position.z=-.114*(1.-amount)
	plush.position.z=shell.position.z
	plush.rotation.z=.085*smile
	skin.set_shader_parameter("smile",smile)

func conceal():
	shell.hide()
	plush.hide()
	revealed=false
	shell.position=Vector3.ZERO
	skin.set_shader_parameter("smile",0.)

func sculpt():
	# Curved cheekbones, sockets, nose and chin. The rim turns in on both
	# sides to meet the rubber at the temples, just below the hard hat.
	var points=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	var uv=PackedVector2Array()
	const W=112
	const H=80
	for j in H+1:
		var y=j*2./H-1.
		var jaw=pow(maxf(0.,-y),2.6)
		var narrow=1.-.36*jaw-.128*pow(maxf(0.,y),2.)
		for i in W+1:
			var angle=(i*2./W-1.)*1.55
			var x=sin(angle)
			var u=absf(x)
			var orbit=Vector2((u-.426)/.25,(y-.319)/.146)
			var brow=Vector2((u-.427)/.30,(y-.529)/.103)
			var cheek=Vector2((u-.565)/.264,(y-.036)/.215)
			var bridge=Vector2(x/.129,(y-.101)/.357)
			var nose=Vector2(x/.168,(y+.134)/.12)
			var wing=Vector2((u-.18)/.069,(y+.18)/.077)
			var lip=Vector2(x/.36,(y+.488)/.096)
			var z=.087+.122*cos(angle)
			z+=.015*exp(-bridge.length_squared())+.025*exp(-nose.length_squared())+.009*exp(-wing.length_squared())
			z+=.009*exp(-brow.length_squared())-.013*exp(-orbit.length_squared())+.006*exp(-orbit.length_squared()*3.)
			z+=.01*exp(-cheek.length_squared())+.009*exp(-lip.length_squared())
			z-=.013*jaw+.021*pow(maxf(0.,y),4.)
			points.append(Vector3(x*.129*narrow,.028+.108*y+.014*u*u*jaw-.013*u*u*maxf(y,0.),z))
			uv.append(Vector2(.505+x*.424*(1.-.26*jaw),.498-.498*y))
	for j in H+1:
		for i in W+1:
			var k=j*(W+1)+i
			var dx=points[k+int(i<W)]-points[k-int(i>0)]
			var dy=points[k+(W+1)*int(j<H)]-points[k-(W+1)*int(j>0)]
			normals.append(dx.cross(dy).normalized())
			if j<H and i<W:
				indices.append_array(PackedInt32Array([k,k+W+1,k+1,k+1,k+W+1,k+W+2]))
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
