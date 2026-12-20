extends Node3D
## Geometry, material batches and cues only. Coordinates are shared with Rules.
const Rules := preload("res://airwell/floodworks_rules.gd")
const LIQUID := preload("res://airwell/floodworks_water.gdshader")
const DRIVE := preload("res://airwell/audio/pressure.res")
const RESTORE := preload("res://airwell/audio/service.res")
const SCRAPE := preload("res://airwell/audio/reverse.res")
const DUCT := Color("#283e36")
const WET := Color("#26342e")
const POST := Color("#46544b")
const DECK := Color("#464942")
const TRIM := Color("#778171")
const PAINT := Color("#96814f")
const GREEN := Color("#9cc1a1")
const STEPS := Color("#63716a")
const AMBER := Color("#e7b98a")
var batches: Dictionary = {}
var surfaces: Dictionary = {}
# Reuse the already-built old-well materials and the workwear atlas they hold.
# No new textures, ShaderMaterial, or lookup from disk. Standalone QA without
# the mounted old well keeps the original untextured surface batches.
var entry_finishes: Array[ShaderMaterial] = []
var b_floor:ShaderMaterial
const B_GUARD := Color("#885329")
const B_OXIDE := Color("#714334")
const B_FIXTURE := Vector3(7.88,7.58,-85.17)

func _reuse_entry_finishes() -> void:
	var mount_point:=get_parent()
	var room:=mount_point.get_parent() if is_instance_valid(mount_point) else null
	var dressing: Variant=room.get("dressing") if is_instance_valid(room) else null
	if not dressing is Node: return
	var finishes: Variant=dressing.get("_paints")
	if not finishes is Array or finishes.size()<3: return
	var form:ShaderMaterial=dressing.finish(2) as ShaderMaterial
	var steel:ShaderMaterial=dressing.finish(0) as ShaderMaterial
	if not is_instance_valid(form) or not is_instance_valid(steel):return
	entry_finishes.assign([form,steel])
	b_floor=dressing.finish(1) as ShaderMaterial

func _entry_stock(at:Vector3,dim:Vector3,tint:Color,lit:bool) -> int:
	if entry_finishes.size()!=2 or lit:return -1
	# A exit / B foldback only. Both bank ladders, bridge and fan cues are outside.
	if at.x>2.50 and at.x<13.20 and at.z< -83.50 and at.z> -91.30 and at.y>2.25:
		if b_floor and ((tint==POST and is_equal_approx(dim.y,.26)) or (tint==DECK and is_equal_approx(dim.y,.29))):
			return 2
		if tint==DUCT and dim.y>13.0:return 0
		if tint in [POST,TRIM,STEPS,DUCT,B_GUARD,B_OXIDE]:return 1
	if tint==DUCT and is_equal_approx(at.z,-25.55) and is_equal_approx(dim.y,9.38):
		return 0 # subordinate abutment, never the green water.
	if tint==DECK and is_equal_approx(dim.y,.29):
		if is_equal_approx(at.z,-26.05) or is_equal_approx(at.z,-26.535) or is_equal_approx(at.z,-26.99): return 1
	if tint==POST and is_equal_approx(at.z,-25.91) and dim.is_equal_approx(Vector3(.38,5.86,.39)):
		return 1 # two existing near A uprights.
	if at.z>-30.05 and at.z< -29.45:
		if tint==POST and is_equal_approx(dim.x,2.40) and is_equal_approx(dim.y,.26):return 1 # two physical stair planes.
		if tint==TRIM and is_equal_approx(dim.x,.069) and is_equal_approx(dim.y,.069) and dim.z>4.7:return 1 # inclined top rails.
	return -1

func _entry_paint(stock:int,dim:Vector3,tint:Color) -> Color:
	if stock==2:return Color.WHITE # stamped plate reads world coordinates
	if tint==B_GUARD:return Color(.672,.453,.212,.22)
	if tint==B_OXIDE:return Color(.395,.221,.135,.11)
	if tint==DUCT and stock==1:return Color(.18,.237,.203,.11)
	if tint==STEPS:return Color(.425,.486,.436,.20)
	if stock==0:return Color(.23,.30,.27,.06)
	if tint==TRIM:return Color(.41,.47,.405,.19) # above the safe route, not a luminous arrow.
	if is_equal_approx(dim.x,2.40) and is_equal_approx(dim.y,.26):
		return Color(.262,.335,.313,.17) # satin tread ground, not wet-floor shiny.
	if tint==POST:return Color(.295,.372,.350,.14)
	return Color(.293,.345,.315,.17)
var plaques:Array = []
var fans:Array[Node3D] = []
var fans_sound:Array[AudioStreamPlayer3D] = []
var flags:Array[Node3D] = []
var indicators:Array[MeshInstance3D] = []
var lure:Node3D
const Path := preload("res://airwell/floodworks_path.gd")
var plant := preload("res://airwell/floodworks_plant.gd").new()
var water:ShaderMaterial
var cue:AudioStreamPlayer3D
var veil:ColorRect
var sump:=preload("res://airwell/sump.gd").new()
var collider_count:=0

func rubber(color:Color, lit:bool=false) -> StandardMaterial3D:
	var key:=color.to_html()+str(lit)
	if not surfaces.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=.91
		m.metallic=.17 if not lit else .0
		if lit:
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		surfaces[key]=m
	return surfaces[key]

func skin(at:Vector3, dim:Vector3, tint:Color, lit:bool=false, rotation:=Basis.IDENTITY) -> void:
	var region:=floori((-at.z-24.0)/14.0)
	var key:=str(region)+":"+tint.to_html()+":"+str(lit)
	var stock:=_entry_stock(at,dim,tint,lit)
	if stock>=0:
		key="%d:entry_reused_%d"%[region,stock]
		if not batches.has(key):
			batches[key]=[b_floor if stock==2 else entry_finishes[stock],[],[]]
		batches[key][2].append(_entry_paint(stock,dim,tint))
	elif not lit and not plant.paint.is_empty():
		var finish:=0
		if tint==plant.SIGHT_GLASS:finish=4
		elif tint==Color("#695339"):finish=1
		elif tint==Color("#626962") or tint==DECK:finish=3
		elif tint==WET or maxf(dim.x,dim.z)>9.0 and dim.y>2.0:finish=2
		key="%d:plant_%d"%[region,finish]
		if not batches.has(key):batches[key]=[plant.paint[finish],[],[]]
		batches[key][2].append(tint)
	elif not batches.has(key):
		batches[key]=[rubber(tint,lit),[]]
	batches[key][1].append(Transform3D(rotation.scaled_local(dim),at))

func bars(a:Vector3,b:Vector3,size:Vector2,tint:Color) -> void:
	var delta:=b-a
	if delta.length_squared()<.05:
		return
	var up:=Vector3.UP if absf(delta.normalized().dot(Vector3.UP))<.965 else Vector3.RIGHT
	skin((a+b)*.5,Vector3(size.x,size.y,delta.length()),tint,false,Basis.looking_at(delta,up))

func flush_batches() -> void:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	for data in batches.values():
		var transforms:Array=data[1]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var has_paint:bool=data.size()==3
		mm.use_colors=has_paint
		mm.mesh=mesh
		mm.instance_count=transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i,transforms[i])
			if has_paint:mm.set_instance_color(i,data[2][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.visibility_range_end=88.
		node.material_override=data[0]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()
	plant.flush()

func boundary(at:Vector3,dim:Vector3,rotation:=Basis.IDENTITY) -> void:
	var body:=StaticBody3D.new()
	body.transform=Transform3D(rotation,at)
	var edge:=BoxShape3D.new()
	edge.size=dim
	var collider:=CollisionShape3D.new()
	collider.shape=edge
	body.add_child(collider)
	add_child(body)
	collider_count+=1

func solid(at:Vector3,dim:Vector3,color:Color,rotation:=Basis.IDENTITY) -> void:
	boundary(at,dim,rotation)
	skin(at,dim,color,false,rotation)

func platform(x:float,y:float,z:float,w:float,d:float,thick:=.29) -> void:
	solid(Vector3(x,y-thick*.5,z),Vector3(w,thick,d),DECK)
	for i in [-1.0,1.0]:
		skin(Vector3(x+i*(w*.5-.08),y+.008,z),Vector3(.072,.016,d-.035),PAINT)
		skin(Vector3(x,y-thick-.04,z+i*(d*.5-.08)),Vector3(w,.12,.17),DUCT)

func landing_light(foot:Vector3,reach:Vector3) -> void:
	# The feed runs up the outside of the landing and over the clear walk.
	var post:=foot+Vector3.UP*2.85
	var hub:=post+reach
	plant.line(foot,post,.103,POST)
	plant.line(post,hub,.093,POST)
	plant.line(post-Vector3.UP*.43,post+reach*.39,.049,B_OXIDE)
	for level in [.11,.80,2.24,2.83]:
		plant.fitting(foot+Vector3.UP*level,Vector3.UP,.129,.08,TRIM)
	skin(foot+Vector3.UP*.033,Vector3(.205,.07,.20),B_OXIDE)
	var shade:=Basis(Vector3.UP,atan2(-reach.x,-reach.z))
	skin(hub-Vector3.UP*.074,Vector3(.89,.165,.294),DUCT,false,shade)
	skin(hub-Vector3.UP*.173,Vector3(.76,.052,.19),Color("#c6dacc"),true,shade)
	for x in [-.371,-.18,.0,.18,.371]:
		skin(hub+shade.x*x-Vector3.UP*.203,Vector3(.018,.024,.241),POST,false,shade)
	var pool:=lamp(hub-Vector3.UP*.27,Color("#bfd4c4"),6.18)
	pool.light_energy=1.68
	pool.omni_attenuation=1.38
	pool.distance_fade_begin=19.
	pool.distance_fade_length=7.

func handrail(a:Vector3,b:Vector3,high:=.89) -> void:
	# Vertical end faces keep the collision flush with the last stanchion.
	# A pitched box protrudes horizontally into the next flight.
	var dir:=Vector3(b.x-a.x,0,b.z-a.z).normalized()
	var across:=dir.cross(Vector3.UP)
	var root:=(a+b)*.5
	var pts:=PackedVector3Array()
	for end in [a,b]:
		for side in [-1.,1.]:
			var p:Vector3=end-root+across*side*.037
			pts.append(p-Vector3.UP*.022)
			pts.append(p+Vector3.UP*(high+.032))
	var rail_body:=StaticBody3D.new()
	rail_body.name="Guard"
	rail_body.position=root
	var hull:=ConvexPolygonShape3D.new()
	hull.points=pts
	hull.margin=.001
	var hit:=CollisionShape3D.new()
	hit.shape=hull
	rail_body.add_child(hit)
	add_child(rail_body)
	collider_count+=1
	var rise:=Vector3.UP
	var run:=a.direction_to(b)
	var ochre:=Color("#c4934e")
	var worn:=Color("#8e7254")
	var shoe:=Basis(across,across.cross(run),-run)
	var count:=maxi(1,ceili(a.distance_to(b)/1.28))
	plant.line(a+rise*high,b+rise*high,.074,ochre)
	plant.line(a+rise*.409,b+rise*.409,.046,POST)
	for i in count+1:
		var foot:=a.lerp(b,float(i)/count)
		var seat:=foot+rise*high
		plant.line(foot,seat,.063,POST)
		skin(foot+rise*.018,Vector3(.134,.05,.154),B_OXIDE,false,shoe)
		plant.fitting(foot+rise*.067,rise,.097,.086,worn)
		for sign0 in [-1.,1.]:
			plant.fitting(foot+rise*.051+across*sign0*.049,rise,.021,.022,TRIM)
		plant.fitting(seat,run,.091,.107,worn)
		plant.fitting(foot+rise*.409,run,.066,.087,B_OXIDE)
		if i==0 or i==count:
			var along:=run*(1. if i==0 else -1.)
			for d in [.115,.205]:
				plant.fitting(seat+along*d,run,.076,.047,IRON_RUBBER)
			plant.fitting(seat-along*.056,run,.069,.015,TRIM)

const IRON_RUBBER:=Color("#262b28")

func stairs(a:Vector3,b:Vector3,w:float,inner_return:=Vector3.ZERO) -> void:
	# All six flights use one surveyed plane ending level with each landing.
	var run:=b-a
	var f:=run.normalized()
	var side:=Vector3.UP.cross(f).normalized()
	var frame:=Basis(side,f.cross(side),f)
	solid((a+b)*.5-frame.y*.13,Vector3(w,.26,run.length()+.014),DECK,frame)
	var n:=ceili(run.length()/.322)
	for j in n:
		var tread:=a.lerp(b,(j+.5)/n)
		skin(tread+frame.y*.005,Vector3(w-.18,.013,.049),STEPS,false,frame)
		if j%4==0:
			for s in [-1.,1.]:
				skin(tread+frame.y*.016+side*s*(w*.5-.164),Vector3(.122,.013,.047),PAINT,false,frame)
	for s in [-1.,1.]:
		var offset:Vector3=side*s*(w*.5+.028)
		# A short splay into the next post deflects a descending capsule
		# along the rail instead of stopping it against a square end face.
		if inner_return!=Vector3.ZERO and offset.z<0.:
			var bend:=b+offset-f*.72
			handrail(a+offset,bend)
			handrail(bend,inner_return)
		else:
			handrail(a+offset,b+offset)
		var toe:Vector3=(a+b)*.5+side*s*(w*.5-.026)
		skin(toe+frame.y*.045,Vector3(.042,.099,run.length()),B_GUARD,false,frame)
		skin(toe+frame.y*.091,Vector3(.059,.014,run.length()),TRIM,false,frame)
		for j in [0,1]:
			var at:Vector3=a.lerp(b,.075 if j==0 else .925)+side*s*(w*.5-.073)
			skin(at+frame.y*.018,Vector3(.055,.018,.27),Color("#cbad66"),true,frame)

func plaque(at:Vector3, yaw:float, zh:String,en:String, width:float, scale_px:float) -> void:
	var rot:=Basis(Vector3.UP,yaw)
	var head:=rot.z
	skin(at-head*.04,Vector3(width,.36,.083),DUCT,false,rot)
	skin(at+head*.005,Vector3(width-.08,.291,.028),Color("#323b33"),false,rot)
	for side in [-1.0,1.0]:
		skin(at+rot.x*(width*.50-.08)*side+head*.023,Vector3(.027,.027,.016),TRIM,false,rot)
	var label:=Label3D.new()
	label.position=at+head*.024
	label.rotation.y=yaw
	label.font_size=36
	label.pixel_size=scale_px
	label.outline_size=4
	label.modulate=Color("#e5d6a4")
	label.double_sided=false
	label.visibility_range_end=30.
	label.text=zh
	add_child(label)
	plaques.append([label,zh,en])

func localize(english:bool) -> void:
	for row in plaques:
		row[0].text=row[2] if english else row[1]

func lamp(at:Vector3,color:Color,reach:float) -> OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=at
	light.light_color=color
	light.light_energy=1.30
	light.omni_range=reach
	light.shadow_enabled=false
	light.distance_fade_enabled=true
	light.distance_fade_begin=31.
	light.distance_fade_length=12.
	add_child(light)
	return light

func moving_box(at:Vector3,dim:Vector3,tint:Color, parent:Node3D, unlit:=false) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=dim
	node.mesh=mesh
	node.material_override=rubber(tint,unlit)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position=at
	parent.add_child(node)
	return node

func pipe(p:Vector3,diameter:float,height:float,color:Color) -> void:
	var mesh:=CylinderMesh.new()
	mesh.height=height
	mesh.top_radius=diameter*.5
	mesh.bottom_radius=diameter*.5
	mesh.radial_segments=12
	mesh.rings=3
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=p
	node.material_override=rubber(color)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func turbine(zone:int) -> void:
	var f:=Rules.direction(zone)
	var z:float=Rules.ZONES[zone].x
	var x:=Rules.LANE_X-5.82*f
	var at:=Vector3(x,5.32,z)
	var center:=Node3D.new()
	center.position=at
	add_child(center)
	fans.append(center)
	for j in 12:
		var phase:=TAU*j/12.0
		var disk:=Vector3(0,cos(phase),sin(phase))
		var rot:=Basis(Vector3.RIGHT,phase)
		skin(at+disk*1.79,Vector3(.53,.18,.96),DUCT,false,rot)
		skin(at+disk*1.92+Vector3(.27*f,0,0),Vector3(.16,.09,.98),TRIM,false,rot)
	plant.impeller(center,f)
	for j in range(-4,5):
		var ry:=j*.34
		var width:=2.0*sqrt(maxf(0.0,1.64*1.64-ry*ry))
		skin(at+Vector3(.40*f,ry,.0),Vector3(.041,.062,width),POST)
	skin(at+Vector3(-.19*f,-2.28,0),Vector3(.51,4.45,2.84),POST)
	skin(at+Vector3(-.25*f,1.92,.0),Vector3(.53,.22,3.8),TRIM)
	var pole:=Node3D.new()
	pole.position=Vector3(Path.center_x(0,z+3.58)-.83*f,5.09,z+3.58)
	add_child(pole)
	skin(pole.position-Vector3.UP*.675,Vector3(.054,1.35,.056),POST)
	skin(pole.position+Vector3(.17*f,-1.31,0.),Vector3(.41,.11,.12),POST)
	var vane:=Node3D.new()
	pole.add_child(vane)
	moving_box(Vector3(0,-.23,.015),Vector3(.174,.45,.027),PAINT,vane,true)
	moving_box(Vector3(0,-.37,.033),Vector3(.175,.064,.013),DUCT,vane)
	flags.append(vane)
	indicators.append(moving_box(Vector3(0,.079,.06),Vector3(.16,.068,.035),GREEN,pole,true))
	if DisplayServer.get_name() != "headless":
		var speaker:=AudioStreamPlayer3D.new()
		speaker.stream=DRIVE
		speaker.position=at
		speaker.unit_size=3.15
		speaker.max_distance=14.0
		speaker.volume_db=-33.0
		add_child(speaker)
		speaker.play()
		fans_sound.append(speaker)

func ladder(i:int) -> void:
	var top:Vector3=Rules.LADDERS[i]
	var normal:Vector3=Rules.LADDER_NORMALS[i]
	var out:=top+normal*.075
	var yaw:=atan2(normal.x,normal.z)
	var basis:=Basis(Vector3.UP,yaw)
	for side in [-1.0,1.0]:
		var rail:Vector3=out+basis.x*side*.39
		skin(rail-Vector3.UP*3.8,Vector3(.074,8.50,.086),STEPS,false,basis)
		skin(rail+Vector3.UP*.09,Vector3(.094,.091,.36),DUCT,false,basis)
	# Highlight three existing rungs above water, and two below for diving.
	var water_rung:=floori((top.y-.03-(Rules.WATER_Y+.060))/.408)
	for rung in 20:
		var sight:bool=rung%4==0 or (rung<=water_rung+2 and rung>=water_rung-2)
		skin(out-Vector3.UP*(rung*.408+.03),Vector3(.76,.044,.079),GREEN if sight else TRIM,sight,basis)
	for s in [-1.0,1.0]:
		skin(top+basis.x*.53*s+Vector3.UP*.28,Vector3(.12,.44,.065),PAINT,false,basis)
	plaque(top+Vector3.UP*.58+basis.x*.70+normal*.055,yaw,"驳岸 %02d"%(i+1),"LADDER %02d"%(i+1),.90,.0033)

func finish_basin() -> void:
	var pond:=PlaneMesh.new()
	pond.size=Rules.WET_RECT.size
	var node:=MeshInstance3D.new()
	node.mesh=pond
	node.position=Vector3(Rules.WET_RECT.get_center().x,Rules.WATER_Y,Rules.WET_RECT.get_center().y)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water=ShaderMaterial.new()
	water.shader=LIQUID
	if plant.grain:
		water.set_shader_parameter("grain",plant.grain)
		water.set_shader_parameter("has_grain",true)
	node.material_override=water
	add_child(node)
	lure=preload("res://airwell/water_entity.gd").new()
	add_child(lure)
	var cv:=CanvasLayer.new()
	cv.layer=-1
	add_child(cv)
	veil=ColorRect.new()
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color=Color(0.03,.13,.08,.0)
	cv.add_child(veil)
	sump.mount(veil,lure.quiet)
	if DisplayServer.get_name()!="headless":
		cue=AudioStreamPlayer3D.new()
		cue.unit_size=2.2
		cue.max_distance=14.0
		add_child(cue)

func build() -> void:
	_reuse_entry_finishes()
	plant.setup(self,b_floor)
	add_child(sump)
	sump.dress(self)
	plant.hall(0,Rules.WET_RECT,Rules.LANE_X)
	platform(0,0,-26.05,2.70,3.01)
	stairs(Vector3(0,0,-27.42),Vector3(0,1.95,-32.04),2.40)
	platform(2.,1.95,-32.91,6.37,1.73)
	stairs(Vector3(3.82,1.95,-32.04),Vector3(3.82,3.90,-27.42),2.40)
	platform(3.85,3.90,-26.535,2.56,1.81)
	platform(7.53,3.90,-26.99,4.83,2.72)
	for x in [-2.62,5.92,10.24]:
		for z in [-26.15,-33.40,-83.77,-86.20]:
			# Old non-solid columns pierced both walking planes, including the B2 view.
			# The uprights now flank the stairs; keep clear of the approach and return.
			var leg_x:float=9.00 if x==10.24 and z== -86.20 else x
			if x==5.92 and z== -83.77:leg_x=2.69 # outside ladder 04, clear of the bank walk
			var leg_z:float=-86.76 if z== -86.20 else z
			skin(Vector3(leg_x,2.4,leg_z),Vector3(.39,13.55,.38),DUCT)
			for y in [-.85,1.95,3.90,6.70]:
				skin(Vector3(leg_x,y,leg_z),Vector3(.67,.24,.60),TRIM)
	for support in [Vector2(-3.33,-25.91),Vector2(10.22,-25.91),Vector2(3.40,-86.16),Vector2(11.74,-87.33)]:
		skin(Vector3(support.x,5.87,support.y),Vector3(.38,5.86,.39),POST)
	plant.walkway(0,Rules.FLOOR_Y,Rules.WIDTH,.245)
	platform(8.415,3.90,-46.45,1.09,2.5)
	platform(5.995,3.90,-65.00,1.07,2.5)
	platform(7.04,3.90,-84.93,6.86,3.30)
	for z in [-35.3,-48.7,-60.5,-72.4,-80.4]:
		for x in [Path.center_x(0,z)-.48,Path.center_x(0,z)+.48]:
			skin(Vector3(x,3.922,z),Vector3(.12,.039,.24),AMBER,true)
	landing_light(Vector3(.36,1.95,-33.748),Vector3(0.,0.,1.26))
	handrail(Vector3(-1.18,1.95,-33.72),Vector3(5.12,1.95,-33.72))
	for x in [-1.18,5.12]:
		handrail(Vector3(x,1.95,-33.72),Vector3(x,1.95,-32.04))
	handrail(Vector3(1.228,1.95,-32.04),Vector3(2.592,1.95,-32.04))
	handrail(Vector3(3.85,3.90,-25.80),Vector3(7.35,3.90,-25.80))
	# The B stair's continuous inner guard already protects the same edge.
	# Real basin boundary box and floor. Visual scum stripe is separate from collision.
	solid(Vector3(7,-4.68,-56.51),Vector3(25.22,.53,62.03),WET)
	for x in [-5.68,19.67]:
		solid(Vector3(x,.66,-56.52),Vector3(.38,10.43,62.12),DUCT)
		for y in [-1.13,-.64,.36,5.67]:
			skin(Vector3(x-signf(x)*.193,y,-56.52),Vector3(.028,.105 if y<.1 else .19,61.98),POST if y<.1 else TRIM)
	solid(Vector3(7,.66,-87.66),Vector3(25.22,10.43,.37),DUCT)
	for x in [-3.63,11.01]:
		var w:=6.10 if x<0 else 17.90
		solid(Vector3(x,.13,-25.55),Vector3(w,9.38,.39),DUCT)
	for i in Rules.LADDERS.size():
		ladder(i)
	for i in Rules.ZONES.size():
		turbine(i)
	for x in [6.18,8.28]:
		skin(Vector3(x,9.23,-28.43),Vector3(.069,5.55,.109),POST)
	for point in [Vector3(.0,3.46,-27.1),Vector3(7.23,6.22,-28.15),B_FIXTURE]:
		skin(point+Vector3.UP*.18,Vector3(1.12,.26,.30),DUCT)
		skin(point,Vector3(.95,.085,.195),AMBER,true)
		lamp(point-Vector3.UP*.11,AMBER,8.0)
	# Top of the lamp housing, above the trailing shoulder camera.
	for x in [-.42,.42]:
		plant.line(Vector3(x,3.74,-27.16),Vector3(x,3.94,-27.16),.042,POST)
	plaque(Vector3(0,4.04,-27.13),0.0,"回水区  /  A 塔检修梯","RETURN WATER / TOWER A",2.35,.0045)
	plaque(Vector3(7.23,6.94,-28.26),0.0,"01 独木桥  ·  看试风带","01 WALKWAY / WATCH THE FLAG",2.42,.0046)
	plaque(Vector3(7.23,6.55,-28.26),0.0,"风带垂下再过  ·  落水找浅色梯档","WAIT FOR SLACK / FIND PALE LADDER RUNGS",2.85,.0032)
	plaque(Vector3(7.18,6.30,-86.54),0.0,"B 塔  ·  第一档检修回执","TOWER B / FIRST WALKWAY",2.98,.0050)
	plaque(Vector3(19.35,4.55,-37.86),-PI*.5,"旧水位以上：本班未登记","ABOVE OLD MARK / NO SHIFT ENTRY",2.83,.0041)
	flush_batches()
	finish_basin()

func cue_at(at:Vector3,variant:int) -> void:
	if not is_instance_valid(cue):
		return
	cue.stop()
	cue.position=at
	cue.stream=RESTORE if variant==2 else SCRAPE
	cue.pitch_scale=[.53,.73,1.09,.38][variant]
	cue.volume_db=[-13.0,-9.4,-10.5,-6.0][variant]
	cue.play()

func pause_audio(on:bool) -> void:
	if is_instance_valid(sump):sump.dust.speed_scale=0. if on else 1.
	if is_instance_valid(lure):lure.call("pause_audio",on)
	for speaker in fans_sound:
		speaker.stream_paused=on
	if is_instance_valid(cue):
		cue.stream_paused=on

func drives_stopped(_state) -> bool:
	return false

func feedback(dt:float,state,who:Vector3,eye:Vector3) -> void:
	var off:=drives_stopped(state)
	plant.paint[4].set_shader_parameter("glass_clock",state.time)
	plant.paint[4].set_shader_parameter("still_glass",sump.quiet or lure.cotton or off)
	var under:=eye.y<Rules.WATER_Y-.012
	for i in fans.size():
		var p:float=state.pulse(i)
		plant.fan_load(i,p,off,sump.quiet or lure.cotton)
		if not off:fans[i].rotation.x+=dt*(.62+p*7.23)*Rules.direction(i)
		flags[i].rotation.z=move_toward(flags[i].rotation.z,p*1.25*Rules.direction(i),dt*6.5)
		indicators[i].material_override=rubber(AMBER if p>.25 else GREEN,true)
		if i<fans_sound.size():
			fans_sound[i].volume_db=-32.7+p*20.2-(12.0 if under else 0.0)
			fans_sound[i].pitch_scale=.84+p*.29
			if off and fans_sound[i].playing:fans_sound[i].stop()
	lure.call("observe",dt,state,who,eye)
	water.set_shader_parameter("swimmer",who)
	sump.observe(dt,state,eye,lure.cotton)
	water.set_shader_parameter("shift_clock",state.time)

