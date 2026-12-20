extends "res://ajar/furnish.gd"
## Each leaf has a single moving physics box on its own hinge. Stops are
## subject to location checks and cannot be dropped through other geometry.
var door:AnimatableBody3D
var screen:AnimatableBody3D
var twin:AnimatableBody3D
var wood:AnimatableBody3D
var copy:AnimatableBody3D
var in_hand:Node3D
var in_wrist:Node3D
var last_state:=-1
var last_pose:=Vector2(-1.,-1.)
var last_block:=Vector2(89.,89.)
var cue:=0.
var back_lamp:OmniLight3D
var last_screen:=-1.
var placement_corners:MeshInstance3D

func _leaf(center:Vector3,right:bool,privacy:bool)->AnimatableBody3D:
	var metal:=motor(site,center)
	var s:=-1. if right else 1.
	var p:=Vector3(s*Latch.JAMB,1.153,0.)
	solid(metal,p,Vector3(Latch.LENGTH,2.306,Latch.HALF_THICK*2.))
	panel(metal,p,Vector3(Latch.LENGTH-.026,2.282,Latch.HALF_THICK*2.),STEEL_DOOR if not privacy else STEEL,.769)
	for side in [-1.,1.]:
		var front:Vector3=Vector3.BACK*side
		var turn:=PI if side<0. else 0.
		for x in [-.903,.903]:
			panel(metal,p+front*.056+Vector3.RIGHT*x,Vector3(.062,2.263,.016),TEAL,.723)
		for y in [.065,1.986,2.219]:
			panel(metal,p+front*.059+Vector3.UP*(y-p.y),Vector3(1.775,.051,.019),METAL if y<.1 else TEAL,.51)
		var kick:=p-Vector3.UP*.892+front*.068
		panel(metal,kick,Vector3(1.734,.318,.027),METAL,.552)
		for x in [-.792,.792,-.24,.24]:
			for h in [-.119,.119]:pipe(metal,kick+Vector3(x,h,.022*side),.019,.011,INK,FLAT)
		if privacy:
			var ribbed:=p+front*.066
			panel(metal,ribbed,Vector3(1.474,1.51,.039),RUBBER,.534)
			panel(metal,ribbed+front*.023,Vector3(1.392,1.439,.011),COLD,.967)
			for n in 8:
				panel(metal,ribbed+Vector3(.0,-.612+n*.174,.037*side),Vector3(1.457,.031,.061),STEEL,.544)
			continue
		var center_window:=p+Vector3(-s*.454,.406,side*.069)
		panel(metal,center_window,Vector3(.449,.732,.041),RUBBER,.532)
		panel(metal,center_window+front*.025,Vector3(.374,.659,.019),COTTON,.969)
		for x in [-.206,.206]:
			for h in [-.286,.286]:
				pipe(metal,center_window+Vector3(x,h,side*.036),.021,.012,BRASS,FLAT)
		# Different sides have an honest pull handle vs an unoccupied face.
		if not right or side<0.:
			var latch_at:=p+Vector3(.699*s,-.019,.079*side)
			panel(metal,latch_at,Vector3(.14,.423,.022),BRASS,.512)
			for height in [-.147,.147]:pipe(metal,latch_at+Vector3(.0,height,side*.054),.052,.12,BRASS,FLAT)
			pipe(metal,latch_at+Vector3(.0,.0,side*.117),.05,.338,BRASS)
		else:
			var scar:=p+Vector3(.698*s,-.019,.063*side)
			panel(metal,scar,Vector3(.142,.421,.021),STEEL,.541)
			for h in [-.15,.15]:pipe(metal,scar+Vector3(.0,h,side*.014),.034,.014,INK,FLAT)
		var pal:=p+Vector3(.237*s,.384,side*.068)
		panel(metal,pal,Vector3(.764,.274,.029),INK,.736)
		label3(metal,pal+front*.023,"请勿闭门","LEAVE AJAR",.00327,turn,CHALK)
		var closer:=p+Vector3(-s*.61,.983,side*.102)
		panel(metal,closer,Vector3(.447,.126,.101),METAL,.548)
		pipe(metal,closer+Vector3(.0,.058,.0),.031,.074,STEEL)
		rod(metal,closer+Vector3(.014,.101,.0),closer+Vector3(.277*s,.102,.039*side),.027,STEEL)
	return metal

func _stop(parent:Node3D)->void:
	# Same worn block, three inlays, bent return handle and brass ferrules.
	for toe in [-.15,.15]:
		panel(parent,Vector3(toe,.019,.0),Vector3(.073,.035,.446),CORD,.861)
	panel(parent,Vector3(.0,.078,.0),Vector3(.399,.104,.452),STOP_WOOD,.296)
	for i in 8:
		var rise:=.015+.0117*i
		panel(parent,Vector3(.0,.128+rise*.5,-.196+.056*i),Vector3(.393,rise,.056),STOP_WOOD,.295)
	panel(parent,Vector3(.0,.198,.0),Vector3(.4,.03,.454),STOP_WOOD,.285,Vector3(-.205,0.,0.))
	panel(parent,Vector3(.0,.099,-.214),Vector3(.402,.115,.023),STOP_RED,.699)
	for x in [-.126,-.065,-.004]:
		panel(parent,Vector3(x,.216,.0),Vector3(.029,.009,.444),STOP_TAPE,.687,Vector3(-.205,0.,0.))
		panel(parent,Vector3(x,.096,-.228),Vector3(.029,.108,.007),STOP_TAPE,.687)
	for side in [-1.,1.]:
		var center:=Vector3(.199*side,.096,0.)
		panel(parent,center,Vector3(.012,.109,.136),STOP_RED,.702)
		pipe(parent,center,.043,.03,BRASS,ROUND)
		rod(parent,Vector3(.21*side,.101,0.),Vector3(.182*side,.309,0.),.032,STOP_RED,.681)
		rod(parent,Vector3(.182*side,.309,0.),Vector3(.142*side,.334,0.),.032,STOP_RED,.681)
	pipe(parent,Vector3(0.,.333,.0),.04,.295,STOP_RED,ROUND,.695)
	for side in [-.103,.103]:pipe(parent,Vector3(side,.333,.0),.043,.018,CHALK,ROUND,.691)
	# A chipped corner on every copy, off-centre and dark where the wood split.
	rod(parent,Vector3(.119,.245,.134),Vector3(.201,.234,.087),.011,UMBER,.303)
	rod(parent,Vector3(.136,.246,.146),Vector3(.117,.246,.137),.009,UMBER,.302)

func _mat(at:Vector3,turn:float,stored:bool)->void:
	var marker:=part(site,at)
	marker.rotation.y=turn
	var edge:=Vector3(.684,.012,.755)
	panel(marker,Vector3.UP*.013,edge,RUBBER,.868)
	panel(marker,Vector3.UP*.019,edge-Vector3(.042,.004,.039),TEAL,.868)
	for signum in [-1.,1.]:
		for z in [-1.,1.]:
			panel(marker,Vector3(.25*signum,.027,z*.222),Vector3(.035,.012,.161),CAP,.707)
			panel(marker,Vector3(.181*signum,.027,z*.286),Vector3(.17,.011,.033),CAP,.707)
	for x in [-.126,-.065,-.004]:
		panel(marker,Vector3(x,.026,0.),Vector3(.031,.009,.418),STOP_TAPE,.69)
	for side in [-1.,1.]:
		pipe(marker,Vector3(.181*side,.027,.0),.079,.013,SCARLET,Vector3.ZERO,.695)
	if stored:
		# Scuffed paint on either side marks the pocket it was kept on.
		for i in 5:
			panel(marker,Vector3(-.404-.067*i,.003,.12*sin(i)),Vector3(.044,.01,.231-i*.031),LIN,.863,Vector3(.0,.219*i,.0))

func _sweep()->void:
	# Rub line follows the actual arc at the end of the leaf, not an arrow.
	for n in 26:
		var a:=.051+.0564*n
		var d:=Vector3(cos(a),0.,-sin(a))
		panel(site,Latch.ORIGIN+d*1.793+Vector3.UP*.005,Vector3(.021,.008,.104),STEEL,.852,Vector3(0.,a,0.))
		if n%5==0:panel(site,Latch.ORIGIN+d*1.829+Vector3.UP*.006,Vector3(.009,.008,.053),COLD,.831,Vector3(.0,a,.0))

func _grip(parent:Node3D)->void:
	# Left sleeve with knitted cuff, glove and fingers under the red handle.
	var root:=Vector3(-.016,.339,-.024)
	rod(parent,Vector3(-.411,.013,.422),Vector3(-.204,.328,.066),.208,TEAL,.618)
	rod(parent,Vector3(-.217,.311,.071),Vector3(-.15,.351,.036),.174,STEEL,.639)
	rod(parent,Vector3(-.17,.34,.044),root+Vector3(.031,.0,.008),.117,UMBER,.627)
	for i in 4:
		var at:=root+Vector3(-.078+i*.033,.036,.0)
		rod(parent,at+Vector3(.0,.001,.073),at+Vector3(.0,.0,-.006),.029,UMBER,.624)
		rod(parent,at+Vector3(.0,.002,-.007),at+Vector3(.0,-.066,-.013),.028,UMBER,.623)
	rod(parent,root+Vector3(-.076,.071,.092),root+Vector3(.061,.014,.066),.045,OAK,.624)

func _placement_feedback()->void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var at:=Vector3(.254*x,0.,.267*z)
			var dx:=Vector3(-x,0.,0.)
			var dz:=Vector3(0.,0.,-z)
			for rect in [[at,at+dx*.117+dz*.023],[at+dz*.023,at+dx*.023+dz*.117]]:
				var a:Vector3=rect[0]
				var c:Vector3=rect[1]
				var b:=Vector3(c.x,0.,a.z)
				var q:=Vector3(a.x,0.,c.z)
				for v in [a,b,c,a,c,q]:mesh.add_vertex(v)
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.albedo_color=Color("#cec2a1")
	placement_corners=MeshInstance3D.new()
	placement_corners.mesh=mesh.commit()
	placement_corners.material_override=material
	placement_corners.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(placement_corners)
	placement_corners.position=Latch.mark()+Vector3.UP*.037
	placement_corners.rotation.y=Latch.HELD
	placement_corners.hide()

func cue_placement(available:bool)->void:
	if placement_corners.visible!=available:placement_corners.visible=available

func build(parent:Node3D,rig,eye:Camera3D)->void:
	start(parent,rig.grain)
	shader.shader=LACQUER
	shader.set_shader_parameter("grain",rig.grain)
	build_rooms()
	door=_leaf(Latch.ORIGIN,false,false)
	screen=_leaf(Latch.SCREEN,false,true)
	twin=_leaf(Latch.BACK,true,false)
	_sweep()
	_mat(Latch.RACK,0.,true)
	_mat(Latch.mark(),Latch.HELD,false)
	_placement_feedback()
	_mat(Latch.mark(true),-Latch.HELD,false)
	wood=motor(site,Latch.RACK)
	copy=motor(site,Latch.RAIL)
	copy.rotation.y=-Latch.HELD
	for body in [wood,copy]:
		_stop(body)
		solid(body,Vector3(.0,Latch.STOP_H*.5,.0),Vector3(Latch.STOP_W*2.,Latch.STOP_H,Latch.STOP_D*2.))
	in_hand=part(eye,Vector3(-.172,-.291,-.496))
	in_hand.scale=Vector3.ONE*.502
	in_hand.rotation=Vector3(.176,.28,-.088)
	_stop(in_hand)
	_grip(in_hand)
	in_wrist=part(rig.figure.rig,Vector3.ZERO)
	_stop(in_wrist)
	back_lamp=lamp(site,Latch.BACK+Vector3(-.49,.784,-1.216),.0,2.271,ORANGE)
	finish()

func sync(r:Latch,rig)->void:
	# Moving transforms and physics bodies sleep once the latches are quiet.
	if r.screen!=last_screen:
		screen.rotation.y=r.screen
		last_screen=r.screen
	var pose:=Vector2(r.leaf,r.other)
	if pose!=last_pose:
		if pose.x!=last_pose.x:door.rotation.y=r.leaf
		if pose.y!=last_pose.y:
			twin.rotation.y=-r.other
			back_lamp.light_energy=.798*clampf(r.other*1.19,0.,1.)
		shader.set_shader_parameter("gate",pose)
		last_pose=pose
	var block_at:=Vector2(r.other_stop.x,r.other_stop.z)
	if last_block!=block_at:
		copy.position=r.other_stop
		shader.set_shader_parameter("rear_stop",block_at)
		last_block=block_at
	if r.stop!=last_state:
		last_state=r.stop
		wood.visible=r.stop!=Latch.IN_HAND
		wood.collision_layer=1 if wood.visible else 0
		wood.collision_mask=1 if wood.visible else 0
		wood.position=Latch.RACK if r.stop==Latch.ON_MARK else Latch.mark()
		wood.rotation.y=.0 if r.stop==Latch.ON_MARK else Latch.HELD
		shader.set_shader_parameter("blocks",Vector2(float(r.stop==Latch.ON_MARK),float(r.stop==Latch.IN_JAMB)))
		cue=r.elapsed
	in_hand.visible=r.stop==Latch.IN_HAND and not rig.shoulder
	in_wrist.visible=r.stop==Latch.IN_HAND and rig.shoulder and rig.figure.visible
	if in_hand.visible:
		in_hand.position.y=-.298-.141*(1.-smoothstep(0.,.3,r.elapsed-cue))+.003*sin(rig.stride)
	if in_wrist.visible:
		var wrist:Transform3D=rig.figure.rig.get_bone_global_pose(rig.figure.bones.WristL)
		in_wrist.position=wrist.origin+Vector3(.0,-.328,.059)
		in_wrist.rotation.y=.37
