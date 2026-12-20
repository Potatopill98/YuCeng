extends Node3D
## Submerged maintenance zone. All floor fittings stay below the dive limit.
const Wet:=preload("res://airwell/floodworks_more_rules.gd")
const Lens:=preload("res://airwell/silt.gdshader")
var haze:=ShaderMaterial.new()
var film:ColorRect
var dust:=GPUParticles3D.new()
var dry_far:=0.
var water_fill:=OmniLight3D.new()
var wet:=0.
var age:=0.
var quiet:=false
var previous:Environment
var submerged:=false

func dress(room)->void:
	var steel:=Color("#375653")
	var iron:=Color("#182928")
	var copper:=Color("#7c5137")
	var stripes:=Color("#bf8646")
	for i in 3:
		var bounds:Rect2=[Wet.WET_RECT,Wet.B2_WATER,Wet.C3_WATER][i]
		var mid:=bounds.get_center()
		_bed(room,i,bounds)
		for dir in [-1.,1.]:
			var x:float=mid.x+dir*4.48
			for j in 8:
				var z:=mid.y+(float(j)-3.5)*7.2
				var p:=Vector3(x,-4.215,z)
				# Cast pipes, expansion collars and service hatches.
				room.plant.fitting(p,Vector3.BACK,.34,7.20,steel)
				for dz in [-2.75,2.75]:
					room.plant.fitting(p+Vector3.BACK*dz,Vector3.BACK,.463,.146,copper)
					room.skin(p+Vector3(0,-.11,dz),Vector3(.62,.23,.36),iron)
				if j%2==i%2:
					var grate:=p+Vector3(-dir*1.94,-.12,0)
					room.skin(grate,Vector3(2.48,.097,2.75),iron)
					for n in 17:
						room.skin(grate+Vector3(.137*(n-8),.073,0),Vector3(.071,.074,2.51),steel)
					for end in [-1.,1.]:
						room.skin(grate+Vector3(0,.105,end*1.17),Vector3(2.38,.085,.094),stripes)
				# Low-lying pressure lines clipped into the outer retaining wall.
				var wall:=Vector3(mid.x+dir*(bounds.size.x*.5-.21),-2.85,z)
				for n in 3:
					var seat:=wall+Vector3.UP*(n*.37)
					room.plant.fitting(seat,Vector3.BACK,.26,7.20,steel)
					room.plant.fitting(seat,Vector3.BACK,.34,.11,copper)
				room.skin(wall+Vector3.UP*.39,Vector3(.38,1.52,.082),iron)
	var law:=Wet.new()
	_return_lines(room,law)
	for i in 12:
		var top:=law.ladder_top(i)
		var anchor:=Vector3(top.x,-2.65,top.z)
		var normal:=law.ladder_normal(i)
		var tangent:=normal.cross(Vector3.UP)
		for side in [-1.,1.]:
			var p:Vector3=anchor+tangent*.54*side
			room.plant.line(p-Vector3.UP*1.64,p+Vector3.UP*1.72,.048,copper)
			for height in [-.7,.1,.9]:
				room.plant.fitting(p+Vector3.UP*height,Vector3.UP,.096,.204,stripes)
		# Each ladder has a lamp visible from either side. The narrow lit
		# returns let a swimmer recognise the ladder even when seen edge-on.
		var frame:=Basis(Vector3.UP,atan2(normal.x,normal.z))
		for side:float in [-1.,1.]:
			var post:=anchor+tangent*.54*side
			var housing:=post+Vector3.UP*.69
			room.skin(housing,Vector3(.16,.91,.20),iron,false,frame)
			room.skin(housing,Vector3(.185,.61,.217),Color("#90c7ae"),true,frame)
			for y in [-.26,.0,.26]:
				room.skin(housing+Vector3.UP*y,Vector3(.207,.04,.242),steel,false,frame)
			room.skin(post-Vector3.UP*1.31,Vector3(.184,.84,.202),steel,false,frame)
			room.skin(post-Vector3.UP*1.69,Vector3(.385,.118,.485),copper,false,frame)
			for y in [-1.19,.14,1.28]:
				room.skin(post+Vector3.UP*y-tangent*side*.092,Vector3(.269,.075,.174),copper,false,frame)
		room.lamp(anchor+normal*.34+Vector3.UP*.54,Color("#99ecd1"),4.52).light_energy=1.69

func _bed(room,index:int,bounds:Rect2) -> void:
	var center_x:float=[Wet.LANE_X,Wet.B2_X,Wet.C3_X][index]
	var soot:=Color("#111f21")
	var steel:=Color("#59685d")
	var amber:=Color("#985233")
	# Sludge sumps sit just above the foundation. All exposed edges remain
	# below dive depth. Vary the bay spacing and alternate the closed screens.
	for j in 6:
		var z:=bounds.end.y-(j+.49)*bounds.size.y/6.
		var side:float=-1. if j%2==0 else 1.
		var p:=Vector3(center_x+side*2.12,-4.379,z)
		room.skin(p,Vector3(2.24,.073,2.90),soot)
		for k in range(-8,9):
			room.skin(p+Vector3(0,.066,.153*k),Vector3(2.06,.061,.055),steel)
		for edge:float in [-1.,1.]:
			room.skin(p+Vector3(edge*1.04,.076,0),Vector3(.109,.089,2.74),amber)
			room.skin(p+Vector3(0,.070,edge*1.331),Vector3(2.16,.102,.101),steel)
			for dz in [-1.19,0.,1.19]:
				room.skin(p+Vector3(edge*1.04,.135,dz),Vector3(.064,.039,.064),steel)
		var joint:=Vector3(center_x+side*4.48,-4.212,z)
		room.plant.line(joint,p+Vector3(side*1.11,.16,0),.205,amber)
		room.plant.fitting(joint-Vector3.RIGHT*side*.52,Vector3.RIGHT,.334,.12,steel)
		var end:=p+Vector3(side*1.24,.153,0)
		room.skin(end,Vector3(.359,.365,.573),steel)
		room.skin(end+Vector3.UP*.19,Vector3(.293,.052,.41),amber)
		# A drowned service light grazes every other drain.
		if j%2==index%2:
			var spot:=end+Vector3.UP*.25
			room.skin(spot,Vector3(.18,.072,.30),Color("#c3b38a"),true)
			var glimmer:OmniLight3D=room.lamp(spot+Vector3.UP*.21,Color("#ebbf7d"),3.94)
			glimmer.light_energy=1.12
			glimmer.distance_fade_begin=5.8
			glimmer.distance_fade_length=1.8


func _return_lines(room,law)->void:
	var enamel:=Color("#81cabb")
	var brass:=Color("#b38b51")
	var dark:=Color("#223734")
	for i in Wet.FEEDS.size():
		var start:Vector3=Wet.FEEDS[i]+Vector3.DOWN*4.025
		var end:Vector3=law.feed_end(i)+Vector3.DOWN*4.025
		var forward:=start.direction_to(end)
		var across:=forward.cross(Vector3.UP)
		var base:=Basis(across,Vector3.UP,-forward)
		var length:=start.distance_to(end)
		for side in [-1.,1.]:
			var shift:Vector3=across*side*1.22
			room.plant.line(start+shift,end+shift,.107,dark)
			for k in 5:
				var q:Vector3=start.lerp(end,k*.25)+shift
				room.plant.fitting(q,forward,.164,.133,brass)
				room.skin(q+Vector3.UP*.093,Vector3(.078,.027,.23),enamel,true,base)
		for k in int(length/1.52):
			var p:=start+forward*(.4+1.52*k)
			room.skin(p,Vector3(1.65,.068,.66),dark,false,base)
			for step in [-.19,.0,.19]:
				room.skin(p+forward*step-Vector3.UP*.14,Vector3(2.54,.15,.069),brass,false,base)
			for edge:float in [-1.,1.]:
				room.skin(p+across*edge*.886-Vector3.UP*.18,Vector3(.121,.41,.58),dark,false,base)
			for side in [-1.,1.]:
				room.skin(p+across*side*.206+Vector3.UP*.052,Vector3(.543,.035,.085),enamel,true,base*Basis(Vector3.UP,-side*.56))
			for s in [-.67,.67]:
				room.skin(p+across*s+Vector3.UP*.05,Vector3(.056,.04,.41),brass,false,base)
		# Keep the illuminated ascending cue beside the rungs and out of the swim lane.
		for side in [-1.,1.]:
			for k in 4:
				room.skin(end+across*side*.93+Vector3.UP*(.39+.56*k),Vector3(.12,.052,.104),enamel,true,base)

func mount(screen:ColorRect,soft:bool)->void:
	film=screen
	quiet=soft
	haze.shader=Lens
	haze.set_shader_parameter("gentle",1. if soft else 0.)
	film.material=haze
	film.color=Color.WHITE
	film.hide()
	var process:=ParticleProcessMaterial.new()
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents=Vector3(5.,1.49,5.)
	process.direction=Vector3.UP
	process.gravity=Vector3.ZERO
	process.spread=34.
	process.initial_velocity_min=.05
	process.initial_velocity_max=.29
	process.scale_min=.14
	process.scale_max=.88
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("#91b6aa6c")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	var fleck:=QuadMesh.new()
	fleck.size=Vector2(.010,.016)
	fleck.material=mat
	dust.draw_pass_1=fleck
	dust.amount=542
	dust.process_material=process
	dust.visibility_aabb=AABB(Vector3(-6,-3,-6),Vector3(12,7,12))
	dust.lifetime=3.
	dust.local_coords=false
	dust.emitting=false
	add_child(dust)
	water_fill.light_color=Color("#9ed5d0")
	water_fill.omni_range=6.4
	water_fill.omni_attenuation=1.01
	water_fill.light_energy=.85
	water_fill.hide()
	add_child(water_fill)

func observe(dt:float,law,eye:Vector3,cotton:bool)->void:
	var down:bool=law.mode==Wet.Mode.DOWN
	var danger:bool=law.mode==Wet.Mode.SWIM and law.threat==Wet.Threat.CHASE
	age=age+dt if down else 0.
	var under:=eye.y<Wet.WATER_Y-.015
	wet=move_toward(wet,1. if under else 0.,dt*6.)
	if under!=submerged:
		submerged=under
		var cam:=get_viewport().get_camera_3d()
		if cam:
			if under:
				previous=cam.environment
				var water_env:Environment=get_world_3d().environment.duplicate()
				dry_far=cam.far
				cam.far=9. if cotton else 6.8
				water_env.fog_depth_begin=.42
				water_env.fog_density=1.
				water_env.background_color=Color("#0b1f20")
				water_env.fog_depth_end=8.6 if cotton else 6.4
				water_env.fog_depth_curve=1.08
				water_env.fog_light_color=Color("#1b4a4b")
				water_env.fog_light_energy=.41
				cam.environment=water_env
			else:
				if dry_far>0.:cam.far=dry_far
				cam.environment=previous
				previous=null
	if dust.emitting!=under:dust.emitting=under
	dust.position=Vector3(eye.x,-2.77,eye.z)
	dust.visible=under
	water_fill.visible=under
	water_fill.position=eye+Vector3.UP*.37
	film.visible=wet>.0 or down or (danger and not cotton)
	if not film.visible:return
	haze.set_shader_parameter("depth",wet)
	haze.set_shader_parameter("phase",law.time)
	haze.set_shader_parameter("danger",.0 if cotton or quiet else float(danger))
	haze.set_shader_parameter("grip",smoothstep(.21,.91,age)*(1.-smoothstep(1.04,1.47,age)) if not cotton else .0)
