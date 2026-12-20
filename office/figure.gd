extends Node3D

# Mesh joints are animated by distance, including on interpolated remote actors.
var joints = []
var tailor
var hunt_weight = 0.
var trunk
var skull
var lamp
var travel = 0.
var step = 0
var previous = Vector3.ZERO
var idle = 0.
var body
var optic:MeshInstance3D

func _fit_optic():
	# Only the early shift uses the extra brass lens on this shared keeper.
	var lens=ShaderMaterial.new()
	lens.shader=preload("res://office/lantern.gdshader")
	optic=preload("res://office/articulated.gd").attach(skull,preload("res://office/lantern.res"),"optic",lens)
	optic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if outfit:outfit.original.append(optic)

func construct(g):
	var coat = "30312d"
	var dark = "1a1d1b"
	body = g.root3(self,Vector3.ZERO)
	trunk = g.root3(body,Vector3(0,.92,0))
	g.uniform(trunk,Vector3(0,.3,0),.236,.172,.591,coat).scale.z = .65
	g.oval(trunk,Vector3(0,.555,0),Vector3(.523,.173,.31),coat)
	g.uniform(trunk,Vector3(0,.042,0),.179,.192,.082,dark).scale.z = .73
	skull = g.root3(trunk,Vector3(0,.723,.027))
	g.beam(trunk,Vector3(0,.54,0),skull.position,.074,dark)
	body.scale = Vector3(1.04,1.32,1.04)
	tailor = preload("res://office/keeper.gd").new()
	tailor.coat(g,trunk)
	lamp = tailor.lantern(g,trunk,skull)
	for s in [-1,1]:
		var arm = g.root3(trunk,Vector3(s*.242,.538,0))
		var reach = .481 if s==1 else .39
		g.uniform(arm,Vector3(0,-reach/2.,0),.088,.062,reach,coat)
		var elbow = g.root3(arm,Vector3(0,-reach,0))
		g.uniform(elbow,Vector3(0,-reach/2.,0),.066,.049,reach,coat)
		g.uniform(elbow,Vector3(0,-reach+.02,0),.059,.06,.043,"b39661")
		tailor.sleeve(g,arm,elbow,s,reach)
		var hip = g.root3(body,Vector3(s*.096,.95,0))
		g.uniform(hip,Vector3(0,-.227,0),.103,.077,.463,"30302a")
		var knee = g.root3(hip,Vector3(0,-.445,0))
		g.uniform(knee,Vector3(0,-.201,0),.078,.058,.416,"30302a")
		g.oval(knee,Vector3(0,-.432,.048),Vector3(.142,.144,.294),dark)
		joints.append([s,arm,elbow,hip,knee])
	previous = position

	_batch_shadows()

# Each animated pivot keeps an independent caster. Opaque rigid details share
# one shadow surface per pivot, with their original triangles, normals and UVs.
func _batch_shadows():
	var groups = {trunk: [], skull: []}
	for pivot in tailor.fringe + tailor.chains:
		groups[pivot] = []
	for joint in joints:
		for pivot in joint.slice(1):
			groups[pivot] = []
	for piece in body.find_children("*","MeshInstance3D",true,false):
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
		var anchor = piece.get_parent()
		while anchor != body and not groups.has(anchor):
			anchor = anchor.get_parent()
		if anchor != body: groups[anchor].append(piece)
	for pivot in groups:
		var parts = groups[pivot]
		if parts.size() < 2: continue
		var surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece in parts:
			var local = piece.transform
			var parent = piece.get_parent()
			while parent != pivot:
				local = parent.transform * local
				parent = parent.get_parent()
			surface.append_from(piece.mesh,0,local)
		var caster = MeshInstance3D.new()
		caster.mesh = surface.commit()
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		pivot.add_child(caster)
		for piece in parts: piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func freeze_pose():
	var handles := []
	for row in joints:
		handles.append([row[0],get_path_to(row[1]),get_path_to(row[2]),get_path_to(row[3]),get_path_to(row[4])])
	var fringe := []
	var chains := []
	for piece in tailor.fringe: fringe.append(get_path_to(piece))
	for piece in tailor.chains: chains.append(get_path_to(piece))
	set_meta(&"keeper_pose",{"trunk":get_path_to(trunk),"skull":get_path_to(skull),
		"body":get_path_to(body),"lamp":get_path_to(lamp),"beam":get_path_to(tailor.beam_light),
		"handles":handles,"fringe":fringe,"chains":chains})

func restore_pose():
	var saved: Dictionary = get_meta(&"keeper_pose")
	trunk=get_node(saved.trunk)
	skull=get_node(saved.skull)
	body=get_node(saved.body)
	lamp=get_node(saved.lamp)
	tailor=preload("res://office/keeper.gd").new()
	tailor.beam_light=get_node(saved.beam)
	for path in saved.fringe: tailor.fringe.append(get_node(path))
	for path in saved.chains: tailor.chains.append(get_node(path))
	for row in saved.handles:
		joints.append([row[0],get_node(row[1]),get_node(row[2]),get_node(row[3]),get_node(row[4])])
	previous = position

func animate(dt,g,alarm,with_optic=false):
	hunt_weight = lerpf(hunt_weight,alarm,1.-exp(-dt*7.))
	var d = position.distance_to(previous)
	previous = position
	idle += dt
	var moving = d>.001 and d<.9
	if moving: travel += d*3.35
	var swing = sin(travel) if moving else 0.
	var t = minf(1.,dt*14.)
	var h = hunt_weight
	if with_optic and not optic:_fit_optic()
	if optic:
		optic.visible=with_optic and not (outfit and outfit.active)
		if optic.visible:optic.material_override.set_shader_parameter("focus",h)
	trunk.rotation.x = lerpf(trunk.rotation.x,.14+.34*h,t)
	trunk.rotation.z = .124*sin(idle*1.82)+.066*swing
	trunk.position.y = .92+.009*cos(idle*2.1)+.026*abs(swing)-.058*h
	skull.rotation.x = -.94-.61*h+.113*cos(idle*1.67)+.05*abs(swing)
	skull.rotation.y = (.58-.48*h)*sin(idle*.82)
	skull.rotation.z = .116*cos(idle*1.01)
	tailor.pose(dt,idle,travel,h)
	if outfit and outfit.active:
		outfit.update(idle,h)
		tailor.beam_light.light_color=Color("ffdc95")
	lamp.light_energy = .22+h*.11
	for joint in joints:
		var side = joint[0]
		joint[1].rotation.z = side*(.099+.21*h)
		joint[1].rotation.x = lerpf(joint[1].rotation.x,side*swing*(.42+.18*h)-.14-(.88 if side==1 else .28)*h,t)
		joint[2].rotation.x = -.21+.163*side*swing-.18*h
		joint[3].rotation.x = lerpf(joint[3].rotation.x,-side*(.48+.21*h)*swing-.132,t)
		joint[4].rotation.x = lerpf(joint[4].rotation.x,.183+(.58*max(0.,side*cos(travel)) if moving else 0.),t)
	if moving and floori(travel/PI)>step:
		step = floori(travel/PI)
		if g.lighting.cotton: g.sound("cotton_step",position+Vector3.UP,-12.).pitch_scale=1. if step%2 else 1.18
		else: g.sound("punch",position+Vector3.UP,-5.).pitch_scale = .54 if step%2 else .65

const Outfit=preload("res://office/cotton.gd")
var outfit

func dress(on):
	if on and not outfit:
		outfit=Outfit.new()
		outfit.keeper(self)
	if outfit: outfit.wear(on)
