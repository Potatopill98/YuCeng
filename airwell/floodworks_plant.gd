extends RefCounted
## Static fabrication for the three pressure halls. All tube fittings and
## rolled flanges are instanced per bay. No per-frame construction.
const Path := preload("res://airwell/floodworks_path.gd")
const FINISH := preload("res://airwell/floodworks_metal.gdshader")
const IRON := Color("#40514e")
const OXIDE := Color("#89482e")
const BRASS := Color("#ad8449")
const SHELL := Color("#324340")
const SIGHT_GLASS:=Color("#647e77")
const SOOT := Color("#172524")
const COOL := Color("#a0c9be")
const SODIUM := Color("#f1b779")
const HEAT := Color("#ff9834")
const TRIP := Color("#fa4733")
const RELEASE := Color("#bce3f4")
var fan_washes:Array[OmniLight3D]=[]
var emergency:Array[OmniLight3D]=[]
var diffusers:Array[MeshInstance3D]=[]
var released:=false
var room
var paint:Array[ShaderMaterial]=[]
var grain:Texture2D
var shapes:Array[Mesh]=[]
var groups:Dictionary={}
var rotors:Dictionary={}

func setup(owner:Node3D,source:ShaderMaterial) -> void:
	room=owner
	if source:
		grain=source.get_shader_parameter("grain") as Texture2D
	for i in 5:
		var m:=ShaderMaterial.new()
		m.shader=FINISH
		m.set_shader_parameter("stock",i)
		if grain:
			m.set_shader_parameter("grain",grain)
			m.set_shader_parameter("has_grain",true)
		paint.append(m)
	var tube:=CylinderMesh.new()
	tube.height=1.
	tube.top_radius=.5
	tube.bottom_radius=.5
	tube.rings=0
	tube.radial_segments=16
	shapes.append(tube)
	var ring:=TorusMesh.new()
	ring.outer_radius=.5
	ring.inner_radius=.455
	ring.rings=32
	ring.ring_segments=6
	shapes.append(ring)

func fitting(at:Vector3,axis:Vector3,diameter:float,depth:float,dye:Color,kind:=0) -> void:
	var rot:=Basis(Quaternion(Vector3.UP,axis.normalized()))
	var tr:=Transform3D(rot.scaled_local(Vector3(diameter,depth,diameter)),at)
	var key:=Vector2i(floori(-at.z/19.),kind)
	if not groups.has(key):groups[key]=[]
	groups[key].append([tr,dye])

func line(a:Vector3,b:Vector3,dia:float,color:Color) -> void:
	fitting((a+b)*.5,b-a,dia,a.distance_to(b),color)

func flush() -> void:
	for key:Vector2i in groups:
		var data:Array=groups[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=shapes[key.y]
		mm.instance_count=data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_color(i,data[i][1])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.visibility_range_end=81.
		node.material_override=paint[0]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(node)
	groups.clear()

func walkway(section:int,y:float,w:float,h:float) -> void:
	var points:Array=Path.RUNS[section]
	for i in range(1,points.size()):
		var a:Vector2=points[i-1]
		var b:Vector2=points[i]
		var axis:=Vector3(a.x-b.x,0,a.y-b.y)
		var basis:=Basis(Vector3.UP,atan2(axis.x,axis.z))
		var center:=Vector3((a.x+b.x)*.5,y-h*.5,(a.y+b.y)*.5)
		# Centreline width is defined along X in rules. Overlap the inside
		# corners of the two horizontal solids, never step their heights.
		var width:=w*basis.z.z
		var span_len:=axis.length()+w*absf(basis.z.x)
		room.boundary(center,Vector3(width,h,span_len),basis)
		# Shear only the visible stock. All seams end in the same Z plane,
		# so adjacent top faces meet precisely without coplanar overlaps.
		var mitre:=Basis(Vector3.RIGHT,Vector3.UP,axis/axis.z)
		room.skin(center,Vector3(w,h,axis.z),Color("#695339") if section<2 else Color("#626962"),false,mitre)
		for side in [-1.,1.]:
			var edge:=center+Vector3.RIGHT*float(side)*(w*.5-.063)
			room.skin(edge+Vector3.UP*(h*.5+.006),Vector3(.05,.012,axis.z),BRASS,false,mitre)
			room.skin(edge-Vector3.UP*h*.50,Vector3(.092,.22,axis.z),IRON,false,mitre)
		var count:=ceili(axis.length()/.88)
		for j in count:
			var p:=center+basis.z*((j+.5)/count-.5)*axis.length()
			room.skin(p+Vector3.UP*(h*.5+.004),Vector3(width-.018,.009,.016),SOOT,false,basis)
			if j%4==0:
				room.skin(p-Vector3.UP*(h*.5+.11),Vector3(width+.26,.17,.18),IRON,false,basis)
				for side in [-1.,1.]:
					var bolt:=p+basis.x*(width*.5-.14)*float(side)+Vector3.UP*(h*.5+.011)
					room.skin(bolt,Vector3(.045,.023,.045),BRASS,false,basis)
		if i>1:
			var p:=Vector3(a.x,y,a.y)
			room.skin(p+Vector3.UP*.009,Vector3(w,.02,.12),BRASS)
			room.skin(p-Vector3.UP*(h+.13),Vector3(w+.44,.28,.36),IRON)
			# Suspension cables bear each kink in the inspection route.
			for side in [-1.,1.]:
				var foot:=p+Vector3(float(side)*(w*.5+.20),-h-.13,0.)
				var apex:=Vector3(foot.x+float(side)*1.35,[12.0,17.2,16.0][section],foot.z)
				line(foot,apex,.047,IRON)
				line(foot,foot.lerp(apex,.085),.086,OXIDE)

func blades(side:float) -> ArrayMesh:
	if rotors.has(side):return rotors[side]
	# Curved, pitched, swept blades share one local mesh. Rotate their carrier
	# with the existing clock, leaving the stationary grille and pipe behind.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var row:Array[Vector3]=[]
		for j in 6:
			var t:=j*.2
			var angle:=k*TAU/7.+side*t*t*.40
			var r:=.16+t*1.45
			var radial:=Vector3(0,cos(angle),sin(angle))
			var width:=Vector3(.104*side,-sin(angle)*(.09+.17*t),cos(angle)*(.09+.17*t))
			row.append(radial*r-width)
			row.append(radial*r+width)
			if j>0:
				for idx in [0,1,2,1,3,2]:
					st.add_vertex(row[(j-1)*2+idx])
	st.generate_normals()
	rotors[side]=st.commit()
	return rotors[side]

func impeller(parent:Node3D,side:float) -> void:
	var blade:=MeshInstance3D.new()
	blade.mesh=blades(side)
	var burnish:StandardMaterial3D=room.rubber(Color("#947457"))
	burnish.cull_mode=BaseMaterial3D.CULL_DISABLED
	blade.material_override=burnish
	blade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(blade)
	var p:=parent.position
	var n:=Vector3.RIGHT*side
	fitting(p-n*.45,n,3.69,.26,SOOT)
	fitting(p-n*.78,n,3.45,.50,SHELL)
	fitting(p+n*.10,n,.53,.55,BRASS)
	fitting(p+n*.39,n,.30,.085,IRON)
	for offset in [-.34,.32]:
		fitting(p+n*float(offset),n,3.92,3.9,OXIDE,1)
	for r in [1.03,2.64,3.55]:
		fitting(p+n*.485,n,r,.85,IRON,1)
	for i in 16:
		var phase:=TAU*i/16.
		var ray:=Vector3(0.,cos(phase),sin(phase))
		fitting(p+ray*1.869+n*.42,n,.10,.09,BRASS)
		if i%4==0:
			room.bars(p+n*.48,p+n*.48+ray*1.77,Vector2(.044,.053),IRON)
	var supply:=p-n*1.75
	line(p-n*.66,supply,2.14,IRON)
	line(supply,supply-Vector3.UP*(supply.y+.72),1.61,SHELL)
	for h in [1.16,2.32]:
		fitting(supply-Vector3.UP*float(h),Vector3.UP,1.76,.15,OXIDE)
	# Caged flood, offset towards the player instead of a light in empty air.
	var lamp:=p+n*.65+Vector3.UP*1.95
	room.skin(lamp-n*.23,Vector3(.74,.28,1.12),SOOT)
	room.skin(lamp+n*.16,Vector3(.04,.14,.90),SODIUM,true)
	for k in range(-3,4):
		room.skin(lamp+n*.194+Vector3.BACK*k*.13,Vector3(.035,.19,.026),IRON)
	# The wash follows the fan, with a relay box and a pair of clipped feeds.
	var wash:OmniLight3D=room.lamp(lamp+n*.93-Vector3.UP*.64,SODIUM,8.7)
	wash.distance_fade_begin=17.
	wash.distance_fade_length=6.
	fan_washes.append(wash)
	for sign_z in [-1.,1.]:
		var drop:Vector3=supply+Vector3.BACK*.85*sign_z
		line(drop,drop-Vector3.UP*(drop.y+.83),.092,BRASS)
		for y in [1.16,2.32]:
			room.skin(drop-Vector3.UP*y,Vector3(.19,.13,.26),SOOT)
		var tie:Vector3=p-n*.21+Vector3.BACK*sign_z*.87
		room.bars(tie-Vector3.UP*1.69,tie+n*.08-Vector3.UP*3.58,Vector2(.14,.15),OXIDE)
		room.bars(tie-Vector3.UP*1.69,supply-Vector3.UP*3.58,Vector2(.14,.15),IRON)
	fitting(supply,Vector3.UP,1.74,.28,OXIDE)
	for h in [.22,-.47]:
		fitting(Vector3(supply.x,h,supply.z),Vector3.UP,1.74,.14,IRON)

func fan_load(slot:int,pressure:float,off:bool,soft:bool) -> void:
	var wash:=fan_washes[slot]
	if off:
		wash.light_color=COOL
		wash.light_energy=.48
	else:
		var heat:=pressure*(.34 if soft else 1.)
		wash.light_color=SODIUM.lerp(Color("#ff4823"),heat)
		wash.light_energy=1.28+heat*2.72

func _roof_bay(index:int,point:Vector3,width:float,top:float) -> void:
	# Continuous cable tray with sagging looms between its clamp points.
	var at:=Vector3(point.x,top-.73,point.z)
	for side in [-1.,1.]:
		var lug:=at+Vector3(side*width*.29,0,0)
		room.skin(lug,Vector3(.56,1.17,.57),IRON)
		room.skin(lug-Vector3.UP*.46,Vector3(.74,.16,.74),OXIDE)
		room.bars(lug-Vector3.UP*.45,at+Vector3(side*1.1,.49,0),Vector2(.11,.16),IRON)
		var start:=lug-Vector3.UP*.52
		var stop:=at+Vector3(side*1.25,-.27,0)
		for k in 5:
			var f:float=k*.2
			var a:=start.lerp(stop,f)-Vector3.UP*sin(f*PI)*(.69+.14*index)
			var b:=start.lerp(stop,f+.2)-Vector3.UP*sin((f+.2)*PI)*(.69+.14*index)
			room.bars(a,b,Vector2(.072,.079),SOOT)
	room.skin(at,Vector3(2.93,.17,.58),SHELL)
	room.skin(at-Vector3.UP*.114,Vector3(2.94,.059,.62),BRASS)
	for s in [-1.,1.]:
		room.skin(point+Vector3(.895*s,-.132,0),Vector3(.109,.136,.313),IRON)
	for k in range(-3,4):
		room.skin(point+Vector3(.217*k,-.147,0),Vector3(.023,.107,.32),IRON)

func _wall_station(index:int,base:Vector3,side:float) -> void:
	# Stiffeners share a concrete seat. Recessed filter runs above the old flood mark.
	var n:=Vector3.LEFT*side
	var post:=base+n*.34
	room.skin(post,Vector3(.46,6.66,.63),SHELL)
	for h in [-2.79,-1.94,2.88]:
		room.skin(post+Vector3.UP*h,Vector3(.62,.23,.74),IRON)
		room.skin(post+Vector3.UP*h+n*.34,Vector3(.064,.13,.52),OXIDE)
	var seat:=post+n*.25+Vector3.UP*.29
	room.skin(seat,Vector3(.22,2.93,3.74),SOOT)
	for k in 12:
		room.skin(seat+n*.16+Vector3.UP*(k-5.5)*.215,Vector3(.19,.059,3.42),IRON,false,Basis(Vector3.BACK,-side*.36))
	for j in [-1.,1.]:
		var edge:Vector3=seat+Vector3.BACK*j*1.77
		room.skin(edge+n*.22,Vector3(.24,2.95,.155),OXIDE)
		room.bars(edge+Vector3.DOWN*1.29,post+Vector3.DOWN*2.08,Vector2(.105,.148),IRON)
		room.skin(seat+Vector3.UP*j*1.397+n*.22,Vector3(.23,.13,3.49),IRON)
	room.skin(seat+n*.25,Vector3(.14,2.76,.089),BRASS)
	var cap:=seat+n*.31+Vector3.UP*1.56
	var tint:Color=[COOL,SODIUM,TRIP][index]
	room.skin(cap,Vector3(.59,.16,1.56),SOOT)
	room.skin(cap+n*.23-Vector3.UP*.089,Vector3(.156,.079,1.19),tint,true)
	var spill:OmniLight3D=room.lamp(cap+n*.73-Vector3.UP*.43,tint,6.2)
	spill.light_energy=1.62
	spill.distance_fade_begin=15.
	spill.distance_fade_length=6.



func hall(index:int,water_rect:Rect2,rail_x:float) -> void:
	var left:=water_rect.position.x
	var right:=water_rect.end.x
	var z0:=water_rect.end.y
	var z1:=water_rect.position.y
	var mid:=water_rect.get_center()
	var high:float=[12.0,17.2,16.0][index]
	var w:=water_rect.size.x
	var d:=water_rect.size.y
	var z_span:=d+1.2
	room.skin(Vector3(mid.x,high+.21,mid.y),Vector3(w+.6,.42,z_span),SHELL)
	for side in [-1.,1.]:
		var x:=left if side<0 else right
		var inner:=x-float(side)*.66
		var lining:Color=[SHELL,Color("#66513e"),Color("#303844")][index]
		room.skin(Vector3(x,high*.5+2.85,mid.y),Vector3(.41,high-5.65,z_span),lining)
		# Windows face the service lanes. They are too high to enter.
		var near_z:float=[-43.7,-109.4,-170.3][index]
		var window_y:float=[5.51,8.96,12.13][index]
		var bay:=Vector3(x-side*.97,window_y,near_z-(15. if side<0 else 0.))
		var n:Vector3=Vector3.LEFT*side
		room.skin(bay-n*.42,Vector3(.93,2.97,5.89),SOOT)
		room.skin(bay+n*.075,Vector3(.099,2.54,5.55),SIGHT_GLASS)
		for k in range(-3,4):
			room.skin(bay+n*.192+Vector3.BACK*k*.947,Vector3(.20,2.84,.085),IRON)
		for h in [-1.39,-.47,1.39]:
			room.skin(bay+n*.204+Vector3.UP*h,Vector3(.259,.106,5.84),IRON)
		for dz in [-2.09,2.09]:
			var bracket:Vector3=bay+Vector3.BACK*dz
			room.bars(bracket-Vector3.UP*1.39,bracket-Vector3.UP*2.35-n*.72,Vector2(.159,.187),OXIDE)
		for j in 3:
			var z:=z0-(.11+.33*j+(.12 if side<0 else .0))*d
			_wall_station(index,Vector3(x,2.55,z),side)
		if index==1:
			for y in [7.42,11.18]:
				room.skin(Vector3(inner,y,mid.y),Vector3(.53,.49,d),BRASS)
			for i in 9:
				var beam:=Vector3(inner,7.49,z0-i*7.1)
				room.bars(beam,beam+Vector3(0,3.73,-3.49),Vector2(.29,.32),OXIDE)
				room.bars(beam+Vector3(0,3.73,-3.49),beam+Vector3(0,0,-7.1),Vector2(.29,.32),OXIDE)
				if i%2==0:
					var lamp:=beam+Vector3(-float(side)*.33,3.36,-3.49)
					room.skin(lamp,Vector3(.31,.23,2.32),HEAT,true)
					room.lamp(lamp-Vector3(float(side)*.72,.22,0.),HEAT,13.2).light_energy=4.25
		elif index==2:
			for y in [8.75,9.59,10.18]:
				line(Vector3(inner,y,z0),Vector3(inner,y,z1),.75 if y==8.75 else .44,SOOT)
			for i in 6:
				var pipe:=Vector3(inner,9.45,z0-i*6.43)
				room.skin(pipe,Vector3(1.04,2.21,.23),OXIDE)
				room.skin(pipe+Vector3(-float(side)*.56,0,0),Vector3(.06,.82,.12),TRIP,true)
		for y in [high-.82,high-1.58]:
			line(Vector3(inner,y,z0+.43),Vector3(inner,y,z1-.6),.62,OXIDE if y==high-.82 else IRON)
		# Bare pressure line, silt sill and submerged waste screens.
		for j in 6:
			var z:=z0-(j+.5)*d/6.
			var p:=Vector3(x-float(side)*.26,-2.46,z)
			room.skin(p,Vector3(.19,2.91,4.05),SIGHT_GLASS if j%3==1 else SOOT)
			for dy in [-.94,.94]:
				room.skin(p+Vector3(-float(side)*.154,dy,0),Vector3(.083,.091,4.12),IRON)
			for dz in [-2.01,2.01]:
				room.skin(p+Vector3(-float(side)*.11,0,dz),Vector3(.28,3.11,.132),OXIDE)
				for dy in [-1.30,.0,1.30]:
					room.skin(p+Vector3(-float(side)*.269,dy,dz),Vector3(.072,.119,.101),BRASS)
			for i in 12:
				room.skin(p+Vector3(-float(side)*.11,0.,(i-5.5)*.32),Vector3(.10,2.88,.061),IRON)
			for h in [-1.47,1.47]:
				room.skin(p+Vector3(-float(side)*.13,h,0),Vector3(.21,.14,4.22),OXIDE)
			for y in [high-.82,high-1.58]:
				fitting(Vector3(inner,y,z),Vector3.BACK,.78,.13,BRASS)
	for i in 7:
		var z:=lerpf(z0-.65,z1+.65,i/6.)
		var top:=Vector3(mid.x,high-.22,z)
		room.skin(top,Vector3(w,.43,.48),IRON)
		for s in [-1.,1.]:
			var root:=Vector3(mid.x+float(s)*(w*.5-.32),4.78,z)
			room.skin(Vector3(root.x,(high+4.78)*.5,z),Vector3(.55,high-4.78,.58),IRON)
			room.bars(root,top+Vector3(float(s)*(w*.5-4.22),0,0),Vector2(.37,.39),IRON)
		# Upper A arches are assembled from rolled segments with heavy shoes.
		if index==0:
			var last:=Vector3.ZERO
			for n in 13:
				var angle:=PI*n/12.
				var here:=Vector3(mid.x+cos(angle)*(w*.5-.27),5.55+sin(angle)*(high-5.95),z)
				if n>0:room.bars(last,here,Vector2(.54,.55),IRON)
				if n%3==0:room.skin(here,Vector3(.73,.66,.65),OXIDE)
				last=here
		if index==2 and z< -188.:continue
		var point:=Vector3(rail_x,high-1.71,z)
		_roof_bay(index,point,w,high)
		for s in [-1.,1.]:
			line(point+Vector3(float(s)*.82,0,0),point+Vector3(float(s)*.82,1.45,0),.05,IRON)
		room.skin(point,Vector3(2.,.21,.46),SOOT)
		if index==2:
			circuit_light(point-Vector3.UP*.125)
		else:
			var tone:=COOL if index==0 else HEAT
			room.skin(point-Vector3.UP*.125,Vector3(1.81,.05,.22),tone,true)
			room.lamp(point-Vector3.UP*.25,tone,10.9).light_energy=1.3 if index==0 else 3.0
	# Sump reference lights are fixed to the bed and stop short of any ladder.
	for j in 5:
		var z:=lerpf(z0,z1,(j+.5)/5.)
		var x:=rail_x+(-2.8 if j%2==0 else 2.8)
		var p:=Vector3(x,-4.37,z)
		room.skin(p,Vector3(1.6,.12,.55),SOOT)
		room.skin(p+Vector3.UP*.085,Vector3(1.19,.05,.22),COOL,true)
		for k in range(-4,5):
			room.skin(p+Vector3(k*.14,.113,0),Vector3(.026,.048,.397),IRON)
		for flank in [-1.,1.]:
			room.skin(p+Vector3(.695*flank,.066,0),Vector3(.126,.182,.494),OXIDE)
			room.skin(p+Vector3(0,.065,.202*flank),Vector3(1.38,.12,.05),BRASS)
		room.lamp(p+Vector3.UP*.22,COOL,6.35)
	if index==0:
		# Partition over the old shaft. Keep both flights of the entrance open.
		room.skin(Vector3(mid.x,8.39,z0+.13),Vector3(w,7.21,.34),SHELL)
		room.skin(Vector3(mid.x,11.,z1),Vector3(w,4.26,.37),SHELL)
	elif index==1:
		gantry()
	elif index==2:
		pressure_lock()

func gantry() -> void:
	for x in [-1.5,18.7]:
		room.skin(Vector3(x,15.83,-120.83),Vector3(.46,.76,63.8),OXIDE)
		for z in [-99.,-118.,-136.]:
			room.skin(Vector3(x,16.58,z),Vector3(.62,1.28,.58),IRON)
	for z in [-115.36,-121.36]:
		room.skin(Vector3(8.5,14.8,z),Vector3(22.4,1.30,.45),BRASS)
		for y in [14.15,15.45]:
			room.skin(Vector3(8.5,y,z),Vector3(22.6,.14,.64),OXIDE)
		for i in 14:
			room.skin(Vector3(-2.+i*1.61,14.8,z+.24),Vector3(.084,1.30,.16),OXIDE)
		for x in [3.72,13.12]:
			var cage:=Vector3(x,14.66,z+.52)
			room.skin(cage,Vector3(1.95,.67,.56),SOOT)
			room.skin(cage+Vector3.BACK*.293,Vector3(1.68,.36,.04),HEAT,true)
			room.lamp(cage+Vector3(0,-.34,.92),HEAT,12.94).light_energy=4.8
			for dx in [-.61,-.32,0.,.32,.61]:
				room.skin(cage+Vector3(dx,0,.33),Vector3(.045,.47,.063),IRON)
		for x in [2.3,4.6]:
			line(Vector3(x,14.45,z),Vector3(x,6.32,z),.058,IRON)
	# Partly withdrawn sluice leaf, with the dark submerged twin visible below.
	room.skin(Vector3(3.45,4.78,-118.36),Vector3(2.76,3.44,6.26),SHELL)
	for z in [-115.36,-118.36,-121.36]:
		room.skin(Vector3(3.45,4.82,z),Vector3(2.94,3.53,.22),OXIDE)
	for i in 9:
		room.skin(Vector3(4.90,3.27+i*.379,-118.36),Vector3(.13,.084,6.02),IRON)
	# Sealed external edge and open inner side. The centre gap is ladder 06.
	for ends:Vector2 in [Vector2(-115.40,-117.72),Vector2(-118.96,-121.30)]:
		var center:=(ends.x+ends.y)*.5
		room.solid(Vector3(12.49,8.48,center),Vector3(.15,2.48,ends.x-ends.y),IRON)
		for h in [7.65,8.97]:
			room.skin(Vector3(12.39,h,center),Vector3(.065,.125,ends.x-ends.y),BRASS)
		for i in 5:
			room.skin(Vector3(12.35,8.09+i*.133,center),Vector3(.108,.059,1.82),SOOT)
	room.skin(Vector3(11.64,9.82,-118.35),Vector3(1.98,.21,6.05),SHELL)
	for z in [-115.43,-121.27]:
		room.skin(Vector3(12.42,8.46,z),Vector3(.18,2.62,.17),OXIDE)
		line(Vector3(11.13,9.88,z),Vector3(11.13,14.52,z),.075,IRON)
		room.skin(Vector3(11.72,9.68,z),Vector3(1.63,.10,.21),BRASS)

func circuit_light(at:Vector3) -> void:
	diffusers.append(room.moving_box(at,Vector3(1.72,.079,.24),TRIP,room,true))
	var lamp:OmniLight3D=room.lamp(at-Vector3.UP*.34,TRIP,9.6)
	lamp.light_energy=3.6
	emergency.append(lamp)

func pressure_lights(open:bool) -> void:
	if open==released:return
	released=open
	room.water.set_shader_parameter("depressurized",open)
	var color:=RELEASE if open else TRIP
	for lamp in emergency:
		lamp.light_color=color
		lamp.light_energy=2.12 if open else 3.6
	for strip in diffusers:
		strip.material_override=room.rubber(color,true)

func pressure_lock() -> void:
	# Octagonal compression collar. The entire bottom is open so a fall
	# still reaches the reservoir. Leave slots around both right hand blowers.
	# Seal the wall outside the throat, keep 8.32 m clear in the middle.
	room.skin(Vector3(-3.54,11.13,-188.75),Vector3(8.73,9.74,.55),SHELL)
	room.skin(Vector3(15.29,11.13,-188.75),Vector3(12.28,9.74,.55),SHELL)
	room.skin(Vector3(5.,15.63,-188.75),Vector3(8.38,.91,.55),IRON)
	for s in [-1.,1.]:
		var side:=float(s)
		var x:=5.+4.16*side
		var edge:=Vector3(x+side*.72,12.05,-188.37)
		room.skin(edge,Vector3(.68,7.91,.32),OXIDE)
		room.skin(edge+Vector3.BACK*.18,Vector3(.18,4.31,.08),TRIP,true)
		for i in 9:
			room.skin(edge+Vector3(0,(i-4)*.5,.24),Vector3(.62,.079,.12),SOOT)
		room.lamp(edge+Vector3.BACK*.63,TRIP,7.18).light_energy=2.61
		for ends:Vector2 in [Vector2(-188.5,-196.4),Vector2(-200.6,-205.2),Vector2(-209.4,-218.66)]:
			var center:=(ends.x+ends.y)*.5
			room.skin(Vector3(x,11.87,center),Vector3(.23,4.15,ends.x-ends.y),IRON)
		if side<0:
			for z in [-198.5,-207.3]:
				room.skin(Vector3(x,11.87,z),Vector3(.23,4.15,4.21),IRON)
		line(Vector3(x-side*.56,13.36,-188.51),Vector3(x-side*.56,13.36,-216.92),.29,OXIDE)
		for y in [10.24,10.55]:
			line(Vector3(x-side*.31,y,-188.51),Vector3(x-side*.31,y,-216.92),.134,SOOT)
		room.skin(Vector3(x-side*.68,14.40,-203.57),Vector3(1.97,.25,30.14),SHELL,false,Basis(Vector3.BACK,-side*PI*.25))
	room.skin(Vector3(5.,15.09,-203.57),Vector3(5.63,.27,30.14),SHELL)
	for z in [-188.52,-192.5,-196.35,-200.65,-205.15,-209.45,-212.75,-216.84]:
		var p:=Vector3(5.,14.86,z)
		room.skin(p,Vector3(5.49,.38,.36),OXIDE)
		for s in [-1.,1.]:
			var side:=float(s)
			var knee:=p+Vector3(3.96*side,-1.41,0.)
			room.bars(p+Vector3(2.62*side,0.,0.),knee,Vector2(.32,.33),OXIDE)
			room.skin(knee-Vector3.UP*1.91,Vector3(.34,4.09,.37),OXIDE)
			# Pinned splice, heavy pipe shoe and raceway beside the pressure lock.
			for h in [-.48,-2.04,-3.75]:
				var seat:Vector3=knee+Vector3.UP*h
				room.skin(seat,Vector3(.444,.228,.477),IRON)
				for b in [-.12,.12]:
					room.skin(seat+Vector3(-side*.236,0,b),Vector3(.05,.076,.071),BRASS)
			var shoe:=knee+Vector3(-side*.31,-.091,0)
			room.skin(shoe,Vector3(.616,.472,.23),SOOT)
			fitting(shoe+Vector3(-side*.21,0,0),Vector3.BACK,.442,.30,BRASS)
			room.bars(knee-Vector3.UP*.81,knee+Vector3(-side*1.25,.36,0),Vector2(.14,.155),IRON)
			for h in [-1.45,-3.09]:
				room.skin(knee+Vector3(-.19*side,h,0.),Vector3(.069,.091,.30),SODIUM,true)
		if z in [-188.52,-200.65,-209.45]:
			circuit_light(p-Vector3.UP*.23)
	room.plaque(Vector3(5.,14.19,-188.22),0.,"C  /  末端泄压廊","C  /  EXHAUST",3.76,.0083)
	for x in [3.65,6.35]:
		room.skin(Vector3(x,14.56,-188.33),Vector3(.072,.71,.15),IRON)
	# Seal the plenum behind the final landing down to the original tank
	# wall. The maintenance grate hangs from the apron, above the swim lane.
	room.skin(Vector3(6.80,10.71,-218.84),Vector3(29.28,10.62,.27),SHELL)
	room.skin(Vector3(5.,10.29,-213.22),Vector3(6.77,.352,.39),IRON)
	for side:float in [-1.,1.]:
		var screen:=Vector3(5.+side*2.13,9.32,-213.38)
		room.skin(screen,Vector3(2.34,1.56,.192),SOOT)
		for k in 8:
			room.skin(screen+Vector3(0,(k-3.5)*.17,.117),Vector3(2.22,.063,.12),IRON)
		for dx in [-1.14,.0,1.14]:
			room.skin(screen+Vector3(dx,0,.19),Vector3(.091,1.61,.103),OXIDE)
		room.skin(screen+Vector3(0,-.82,.09),Vector3(2.41,.15,.29),IRON)
		var leg:=Vector3(5.+side*3.19,5.37,-213.55)
		room.skin(leg,Vector3(.38,10.16,.42),IRON)
		room.bars(leg+Vector3.UP*1.29,leg+Vector3(-side*2.58,4.72,0),Vector2(.22,.29),OXIDE)
		room.skin(leg-Vector3.UP*5.63,Vector3(.59,1.36,.62),SHELL)
		for h in [1.35,3.07,4.84]:
			room.skin(leg+Vector3.UP*h,Vector3(.474,.18,.537),BRASS)

