extends "res://airwell/floodworks_layout.gd"
## Appends B/C stages to the first tested build. All collision is explicit.
const Span := preload("res://airwell/floodworks_more_rules.gd")
const OAK_WET := Color("#62543c")
const IRON_BLACK := Color("#212c27")
const PAPER := Color("#e2c896")
var surge:=preload("res://airwell/surge.gd").new()
var span_fans:Array=[]
var gate_body:StaticBody3D
var gate_handle:Node3D
var gate_lamp:MeshInstance3D
var terminal_wet_imprint:MeshInstance3D
var terminal_audio := preload("res://airwell/terminal_audio.gd").new()

func _b_service_bay() -> void:
	# Keep the old light, with a span between the two concrete uprights on
	# each side and visible drop rods instead of a lamp at the player's eyes.
	for z in [-86.76,-83.77]:
		var end:=9.00 if z== -86.76 else 10.24
		var start:=5.92 if z== -86.76 else 2.69
		skin(Vector3((start+end)*.5,8.56,z),Vector3(end-start,.23,.21),POST)
	skin(Vector3(B_FIXTURE.x,8.56,-85.265),Vector3(.99,.145,3.15),DUCT)
	for side in [-1.,1.]:
		var drop:=B_FIXTURE+Vector3(.418*side,0.,0.)
		skin(drop+Vector3.UP*.615,Vector3(.041,.65,.045),POST)
		skin(drop+Vector3.UP*.30,Vector3(.116,.076,.25),B_OXIDE)
		skin(drop+Vector3.UP*.035,Vector3(.032,.16,.242),POST)
	# Suspended inspection receipt and base posts attach to existing structures.
	skin(Vector3(8.50,7.44,-86.62),Vector3(.049,2.23,.089),POST)
	bars(Vector3(11.74,8.62,-87.33),Vector3(12.68,8.62,-90.84),Vector2(.132,.166),POST)
	bars(Vector3(11.74,7.52,-87.33),Vector3(12.09,8.62,-88.64),Vector2(.098,.098),B_OXIDE)
	for x in [3.32,4.54]:
		skin(Vector3(x,4.49,-84.90),Vector3(.071,1.18,.083),POST)
		skin(Vector3(x,3.95,-84.90),Vector3(.19,.10,.17),B_OXIDE)
	# Bolted kick panel at the outside guard. The left turn stays open.
	skin(Vector3(12.376,5.828,-85.78),Vector3(.065,.42,2.44),DUCT)
	skin(Vector3(12.33,6.035,-85.78),Vector3(.098,.055,2.46),B_GUARD)
	for i in 4:
		var z:float=-84.70-i*.716
		skin(Vector3(12.33,5.832,z),Vector3(.048,.365,.076),POST)
		for y in [5.702,5.956]:
			skin(Vector3(12.296,y,z),Vector3(.028,.043,.043),TRIM)

func _b_foldback_overmark() -> void:
	# The low original sign still serves an arriving first-person player.
	# This companion sits left of the workwear silhouette, beyond the guard.
	var at:=Vector3(13.34,7.37,-85.93)
	plaque(at,-PI*.5,"←  B2 上梯","←  B2 STAIRS",1.12,.00330)
	# Centre stanchion and two diagonal brackets tie into the outside guard.
	# No obstruction or mount in the B2 opening.
	skin(Vector3(13.41,6.537,-85.93),Vector3(.091,1.60,.105),POST)
	for z in [-85.76,-86.10]:
		bars(Vector3(12.43,5.99,z),Vector3(13.41,6.47,z),Vector2(.056,.075),POST)
		skin(Vector3(12.465,5.978,z),Vector3(.096,.137,.125),B_OXIDE)
	bars(Vector3(12.42,6.46,-85.93),Vector3(13.41,6.46,-85.93),Vector2(.054,.063),TRIM)

func rail(x:float,y:float,near:float,far:float) -> void:
	handrail(Vector3(x,y,near),Vector3(x,y,far),.86)

func ground_step(y:float,x:float,front:float,back:float,w:float) -> void:
	platform(x,y,(front+back)*.5,w,front-back)

func tube_rack(at:Vector3,y:float,raise_head:=0.0) -> void:
	for s in [-1.0,1.0]:
		var here:=at+Vector3(s,0,0)*2.40
		skin(here+Vector3.UP*(y*.5-.56),Vector3(.33,y+3.15,.35),POST)
		if raise_head>0.:
			# Tie the raised B header into the existing post, not open air.
			skin(here+Vector3.UP*(y+1.79),Vector3(.319,1.67,.337),POST)
		for segment in [-1.25,1.4,y*.54,y,y+1.82+raise_head]:
			skin(here+Vector3.UP*segment,Vector3(.57,.17,.62),TRIM)
	bars(at+Vector3(-2.42,y+1.9+raise_head,0),at+Vector3(2.42,y+1.9+raise_head,0),Vector2(.23,.28),TRIM)
	bars(at+Vector3(-2.42,y*.56,0),at+Vector3(2.42,y-.19,0),Vector2(.18,.22),POST)
	bars(at+Vector3(2.42,y*.56,0),at+Vector3(-2.42,y-.19,0),Vector2(.18,.22),POST)

func intake_pool(bounds:Rect2) -> void:
	var mid:=bounds.get_center()
	var bed:=Vector3(mid.x,-4.68,mid.y)
	solid(bed,Vector3(bounds.size.x,.53,bounds.size.y),WET)
	var surface:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=bounds.size
	surface.mesh=plane
	surface.position=Vector3(mid.x,Span.WATER_Y,mid.y)
	surface.material_override=water
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_lining(bounds)
	_outfall(bounds)

func _lining(bounds:Rect2) -> void:
	var mid:=bounds.get_center()
	var side:=signf(mid.x)
	# A thin cast skin over the existing piers. Leave the swim volume alone.
	for x in [side*1.707,side*7.868]:
		skin(Vector3(x,-2.35,mid.y),Vector3(.018,4.12,bounds.size.y),WET)
	for z in [bounds.position.y+.007,bounds.end.y-.007]:
		skin(Vector3(mid.x,-2.35,z),Vector3(bounds.size.x,4.12,.018),WET)
		var face:=signf(mid.y-z)
		var rule:=Vector3(side*3.55,-1.88,z+.036*face)
		skin(rule,Vector3(.186,3.12,.044),PAPER)
		for i in 30:
			var major:=i%5==0
			skin(rule+Vector3(.03 if not major else 0,1.45-i*.10,.027*face),
				Vector3(.144 if major else .080,.042 if major else .022,.016),B_OXIDE if major else IRON_BLACK)
		# Two horizontal wear strips and vertical seats where beams meet the wall.
		skin(Vector3(side*5.96,-.36,z+.067*face),Vector3(3.76,.17,.147),POST)
		for x in [4.45,7.34]:
			skin(Vector3(side*x,-2.35,z+.056*face),Vector3(.22,4.11,.10),DUCT)
			for y in [-.56,-3.89]:
				skin(Vector3(side*x,y,z+.072*face),Vector3(.31,.17,.126),B_OXIDE)
	for k in 4:
		var center:=Vector3(side*1.745,-2.37,bounds.position.y+.90+1.89*k)
		skin(center,Vector3(.082,4.06,.19),POST)
		skin(center+Vector3(side*.04,1.98,0),Vector3(.17,.21,.34),TRIM)
	for y in [-.56,-3.72]:
		skin(Vector3(side*1.81,y,mid.y),Vector3(.071,.11,bounds.size.y),B_OXIDE)
	# Drain baskets are flush to the floor, below the dive limit.
	var drain:=Vector3(mid.x,-4.40,mid.y)
	skin(drain,Vector3(1.45,.061,2.63),IRON_BLACK)
	for i in 18:
		skin(drain+Vector3(0,.047,(i-8.5)*.139),Vector3(1.32,.05,.051),POST)
	for rail_side in [-1.,1.]:
		skin(drain+Vector3(.67*rail_side,.055,0),Vector3(.085,.081,2.61),DECK)

func _outfall(bounds:Rect2) -> void:
	var mid:=bounds.get_center()
	var side:=signf(mid.x)
	var inward:=Vector3.LEFT*side
	var offset:=.46 if mid.y>0. else -.53
	var seat:=Vector3(side*7.84,-2.51,mid.y+offset)
	for h in [-1.32,-3.76]:
		plant.fitting(Vector3(side*7.74,h,mid.y),Vector3.BACK,.216,bounds.size.y,B_OXIDE)
		for dz in [-2.75,0.,2.75]:
			var clamp_at:=Vector3(side*7.74,h,mid.y+dz)
			plant.fitting(clamp_at,Vector3.BACK,.292,.128,POST)
			skin(clamp_at+inward*.113,Vector3(.128,.345,.081),TRIM)
	# Concentric throat, cast flange, black gasket and a removable bar screen.
	plant.fitting(seat,inward,2.06,.125,B_OXIDE)
	plant.fitting(seat+inward*.066,inward,1.77,.051,Color("#091213"))
	plant.fitting(seat+inward*.122,inward,1.78,1.32,TRIM,1)
	plant.fitting(seat+inward*.092,inward,2.06,1.08,POST,1)
	for i in 16:
		var angle:=float(i)*TAU/16.
		plant.fitting(seat+Vector3(0,.925*cos(angle),.925*sin(angle))+inward*.095,inward,.065,.062,PAINT)
	for i in range(-5,6):
		var dz:=i*.141
		skin(seat+Vector3.BACK*dz+inward*.128,Vector3(.075,2.*sqrt(.707-dz*dz),.049),STEPS)
	for dir in [-1.,1.]:
		skin(seat+Vector3.UP*dir*.32+inward*.17,Vector3(.041,.077,1.57),POST)
		var riser:=Vector3(side*7.814,-2.50,mid.y+dir*1.49)
		plant.fitting(riser,Vector3.UP,.072,3.76,POST)
		for y in [-1.75,-2.56,-3.38]:
			skin(Vector3(side*7.8,y,riser.z),Vector3(.139,.07,.28),B_OXIDE)
	var fixture:=seat+inward*.14+Vector3.UP*1.52
	skin(fixture,Vector3(.36,.205,1.15),IRON_BLACK)
	skin(fixture+inward*.19,Vector3(.066,.102,.88),AMBER,true)
	for i in range(-3,4):
		skin(fixture+inward*.24+Vector3.BACK*i*.132,Vector3(.032,.155,.025),POST)
	var wash:=lamp(fixture+inward*.56+Vector3.DOWN*.57,Color("#ffcc91"),3.31)
	wash.light_energy=1.85
	wash.distance_fade_begin=7.
	wash.distance_fade_length=3.

func extend_water(bounds:Rect2,tag:int) -> void:
	var bed:=Vector3(bounds.get_center().x,-4.68,bounds.get_center().y)
	solid(bed,Vector3(bounds.size.x,.53,bounds.size.y),WET)
	var mesh:=PlaneMesh.new()
	mesh.size=bounds.size
	var pond:=MeshInstance3D.new()
	pond.mesh=mesh
	pond.position=Vector3(bed.x,Span.WATER_Y,bed.z)
	pond.material_override=water
	pond.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pond)
	for x in [bounds.position.x-.10,bounds.end.x+.10]:
		solid(Vector3(x,.66,bed.z),Vector3(.39,10.43,bounds.size.y+.4),DUCT)
		for y in [-1.12,-.62,1.69,5.64]:
			if tag==2 and is_equal_approx(y,-.62):
				# Replace only the old C water-edge trim. The patchy dark rust is not a ladder cue.
				for field:Vector2 in [Vector2(.14,.244),Vector2(.415,.225),Vector2(.67,.235),Vector2(.903,.146)]:
					var near:float=bounds.position.y+bounds.size.y*field.x
					var height:=Span.WATER_Y+.26
					var face:=lerpf(x,bed.x,.017)
					skin(Vector3(face,height,near),Vector3(.035,.11,bounds.size.y*field.y),Color("#544b39"))
			else:
				skin(Vector3(lerpf(x,bed.x,.017),y,bed.z),Vector3(.033,.13,bounds.size.y-.17),TRIM if y>=1.60 else POST)
	for z in [bounds.position.y-.12,bounds.end.y+.12]:
		solid(Vector3(bed.x,.66,z),Vector3(bounds.size.x,10.43,.34),DUCT)
		skin(Vector3(bed.x,-.55,z+(.18 if z==bounds.position.y-.12 else -.18)),Vector3(bounds.size.x-.06,.14,.065),POST)
	plant.hall(tag,bounds,Span.B2_X if tag==1 else Span.C3_X)

func service_marker(at:Vector3,angle:float,code:String,zh:String,en:String,span:float)->void:
	var plate=preload("res://office/maintenance_plate.gd").install(self,at,angle,code,zh,span)
	plaques.append([plate,zh,en])

func refuge(rect:Rect2,seq:int) -> void:
	var c:=rect.get_center()
	var y0:=.012
	# Welded side/bottom rails, two human-size openings on the open x edge.
	# Origin of pocket trigger is behind these solid pieces, not before them.
	for z in [rect.position.y-.08,rect.end.y+.08]:
		solid(Vector3(c.x,-2.40,z),Vector3(rect.size.x+.27,3.63,.12),DUCT)
	solid(Vector3(rect.end.x+.073,-2.41,c.y),Vector3(.14,3.63,rect.size.y+.19),DUCT)
	for z in [rect.position.y+.125,c.y,rect.end.y-.125]:
		solid(Vector3(rect.position.x-.056,-2.41,z),Vector3(.12,3.63,.17),POST)
	for z in [c.y-.56,c.y+.56]:
		skin(Vector3(rect.position.x-.09,-.79,z),Vector3(.128,.087,.81),GREEN,true)
	for i in 7:
		var z:=rect.position.y+.14+i*.38
		skin(Vector3(c.x,y0,z),Vector3(rect.size.x,.078,.068),TRIM)
	for i in 3:
		skin(Vector3(c.x+(i-1)*.80,y0,c.y),Vector3(.064,.087,rect.size.y),POST)
	skin(Vector3(rect.position.x-.14,.21,c.y),Vector3(.08,.16,.24),GREEN,true)
	service_marker(Vector3(rect.position.x-.14,.48,c.y),-PI/2.0,"B-%02d"%(seq+1),"双口避险格","TWIN CAGE",2.08)
	# The in-water edge matches the lamps above the two real openings.
	for z in [c.y-.55,c.y+.55]:
		var guard:=Vector3(rect.position.x-.14,-2.64,z)
		skin(guard,Vector3(.096,.212,.90),IRON_BLACK)
		skin(guard-Vector3.RIGHT*.056,Vector3(.043,.091,.73),GREEN,true)
		for k in range(-2,3):
			skin(guard+Vector3(-.084,0,.141*k),Vector3(.032,.145,.026),TRIM)
	# Keep both clear entrances. Rails along the closed faces pick up the beam.
	for z in [rect.position.y+.125,c.y,rect.end.y-.125]:
		var upright:=Vector3(rect.position.x-.056,-2.41,z)
		for y in [-1.53,-.93,.62,1.14]:
			skin(upright+Vector3.UP*y,Vector3(.181,.107,.204),B_OXIDE)
		skin(upright-Vector3.UP*1.835,Vector3(.271,.215,.264),TRIM)
	for y in [-3.71,-2.71,-1.56]:
		for edge:float in [-1.,1.]:
			skin(Vector3(c.x,y,c.y+edge*rect.size.y*.50),Vector3(rect.size.x,.074,.12),TRIM)
		skin(Vector3(rect.end.x-.023,y,c.y),Vector3(.107,.071,rect.size.y),B_OXIDE)
	var inside:=lamp(Vector3(c.x,-1.54,c.y),Color("#75c8b5"),3.15)
	inside.light_energy=1.25
	inside.distance_fade_begin=6.
	inside.distance_fade_length=2.

func additional_ladder(i:int) -> void:
	var top:Vector3=Span.EXTRA_LADDERS[i]
	var normal:Vector3=Span.EXTRA_NORMALS[i]
	var yaw:=atan2(normal.x,normal.z)
	var basis:=Basis(Vector3.UP,yaw)
	var setoff:=normal*.074
	var height:=top.y-Span.FLOAT_Y+1.0
	for side in [-1.0,1.0]:
		var at:Vector3=top+basis.x*side*.415+setoff
		skin(at-Vector3.UP*(height*.50-.52),Vector3(.081,height,.092),STEPS,false,basis)
		skin(at+Vector3.UP*.18,Vector3(.11,.088,.34),GREY_METAL(),false,basis)
	# Highlight three existing rungs above water, and two below for diving.
	var water_rung:=floori((top.y-.045-(Span.WATER_Y+.060))/.39)
	for j in ceili(height/.39):
		var sight:bool=j%5==0 or (j<=water_rung+2 and j>=water_rung-2)
		skin(top+setoff-Vector3.UP*(.045+j*.39),Vector3(.80,.051,.077),GREEN if sight else TRIM,sight,basis)
	var at_shallow:=Vector3(top.x,Span.WATER_Y+.12,top.z)+normal*.12
	for arm in [-1.0,1.0]:
		skin(at_shallow+basis.x*arm*.47,Vector3(.085,.34,.075),AMBER,true,basis)
	if i>=8:
		_intake_grips(top,basis)
		return
	plaque(top+Vector3.UP*.62+basis.x*.74+normal*.032,yaw,"驳岸梯 %02d"%(i+5),"LADDER %02d"%(i+5),1.02,.0031)

func _intake_grips(top:Vector3,frame:Basis) -> void:
	var outward:=frame.z
	for arm in [-1.,1.]:
		var foot:Vector3=top+frame.x*arm*.415
		var rail:=foot+outward*.074
		for y in [-.155,-1.77,-2.99]:
			skin(rail+Vector3.UP*y,Vector3(.146,.085,.182),B_OXIDE,false,frame)
		# Bent handhold returns land on the existing deck beside the opening.
		var base:=foot-outward*.19
		skin(base+Vector3.UP*.035,Vector3(.17,.068,.173),POST,false,frame)
		plant.fitting(base+Vector3.UP*.24,Vector3.UP,.068,.39,PAINT)
		plant.line(base+Vector3.UP*.425,base+Vector3.UP*.517+outward*.08,.068,PAINT)
		plant.line(base+Vector3.UP*.517+outward*.06,rail+Vector3.UP*.517,.068,PAINT)
		plant.fitting(rail+Vector3.UP*.35,Vector3.UP,.102,.27,PAINT)
		# Black rubber pads behind the illuminated steps.
		skin(rail-frame.x*arm*.147-Vector3.UP*1.64-outward*.042,Vector3(.16,3.12,.027),DECK,false,frame)
	for i in 9:
		skin(top+outward*.075-Vector3.UP*(.045+i*.39),Vector3(.52,.068,.084),STEPS,false,frame)
	var guard:=top-Vector3.UP*1.39+outward*.083
	skin(guard,Vector3(.76,.206,.116),IRON_BLACK,false,frame)
	skin(guard+outward*.066,Vector3(.653,.096,.041),GREEN,true,frame)
	for i in range(-2,3):
		skin(guard+outward*.097+frame.x*i*.131,Vector3(.022,.161,.026),POST,false,frame)
	var light:=lamp(guard+outward*.38,Color("#abe6c7"),3.65)
	light.light_energy=1.37
	light.distance_fade_begin=9.
	light.distance_fade_length=3.

func _silencer(side:float,z:float) -> void:
	var normal:=Vector3.LEFT*side
	for j in 11:
		var center:=Vector3(5.52*side,.37,z+(j-5)*.595)
		var tilt:=Basis(Vector3.UP,.47*side)
		skin(center,Vector3(.49,1.92,.10),STEPS,false,tilt)
		var lip:=center+normal*.218+Vector3.BACK*.109
		skin(lip,Vector3(.066,1.96,.142),POST,false,tilt)
		for h in [-.42,1.21]:
			skin(Vector3(lip.x,h,lip.z),Vector3(.112,.107,.148),PAINT,false,tilt)
			skin(Vector3(lip.x,h,lip.z)+normal*.059,Vector3(.034,.042,.043),TRIM)
	for h in [-.65,1.58]:
		skin(Vector3(side*5.66,h,z),Vector3(.44,.156,7.16),POST)
		for dz in [-3.1,0.,3.1]:
			skin(Vector3(side*6.88,h,z+dz),Vector3(2.02,.132,.134),DUCT)
	# Recessed tube behind the drip lip faces the water.
	skin(Vector3(side*5.356,-.59,z),Vector3(.19,.14,2.32),IRON_BLACK)
	skin(Vector3(side*5.251,-.599,z),Vector3(.048,.076,2.14),Color("#9ccac4"),true)
	for j in range(-4,5):
		skin(Vector3(side*5.218,-.59,z+j*.247),Vector3(.042,.134,.032),TRIM)

func _return_grille(z:float,index:int) -> void:
	# Twin filters with folded louvres locked behind fixed mullions.
	var span:=1. if index==1 else .53
	var shell:=Color("#354844")
	var edge:=Color("#8a9486")
	var void_tint:=Color("#101916")
	skin(Vector3(7.741,1.64,z),Vector3(.282,2.64,3.43*span),shell)
	skin(Vector3(7.59,1.62,z),Vector3(.047,2.34,3.18*span),void_tint)
	for i in 13:
		var y:=.55+.177*i
		skin(Vector3(7.48,y,z),Vector3(.197,.041,3.09*span),STEPS,false,Basis(Vector3.BACK,.56))
		skin(Vector3(7.391,y-.052,z),Vector3(.023,.046,3.09*span),edge)
	for x in [-1.,1.]:
		var post_z:float=z+x*1.604*span
		skin(Vector3(7.465,1.638,post_z),Vector3(.298,2.626,.134),POST)
		skin(Vector3(7.307,1.638,post_z),Vector3(.025,2.624,.041),PAINT)
		for y in [.48,1.56,2.79]:
			plant.fitting(Vector3(7.28,y,post_z),Vector3.LEFT,.057,.066,TRIM)
		var y:float=1.64+x*1.213
		skin(Vector3(7.442,y,z),Vector3(.346,.146,3.11*span),shell)
		skin(Vector3(7.262,y,z),Vector3(.025,.035,3.11*span),TRIM)
		plant.fitting(Vector3(7.328,3.211,z+x*.70*span),Vector3.UP,.054,.604,POST)
	for j in range(-2,3):
		var zz:=z+.519*j*span
		skin(Vector3(7.338,1.636,zz),Vector3(.073,2.36,.085 if j==0 else .036),POST)
		for y in [.588,2.675]:
			skin(Vector3(7.287,y,zz),Vector3(.039,.142,.074),B_OXIDE)
			skin(Vector3(7.261,y,zz),Vector3(.024,.039,.035),edge)
	skin(Vector3(7.24,2.969,z),Vector3(.388,.115,1.65),IRON_BLACK)
	skin(Vector3(7.183,2.895,z),Vector3(.161,.062,1.45),AMBER,true)
	var glow:=lamp(Vector3(6.91,2.68,z),Color("#ffdbab"),3.01)
	glow.light_energy=.83 if index==1 else .47
	glow.distance_fade_begin=14.
	glow.distance_fade_length=4.
	plaque(Vector3(7.198,2.32,z),-PI*.5,"回风滤网","RETURN AIR",1.12,.00345)

func GREY_METAL() -> Color:
	return Color("#586259")

func blower(section:int,i:int,x:float,deck_y:float,z:float,side:float) -> void:
	var pos:=Vector3(x,deck_y+1.39,z)
	var fan:=Node3D.new()
	fan.position=pos
	add_child(fan)
	for j in 12:
		var a:=TAU*j/12.0
		var radial:=Vector3(0,cos(a),sin(a))
		skin(pos+radial*1.84,Vector3(.66,.19,1.04),DUCT,false,Basis(Vector3.RIGHT,a))
	plant.impeller(fan,side)
	for j in range(-4,5):
		var h:=j*.36
		var length:=2.0*sqrt(1.70*1.70-h*h)
		skin(pos+Vector3(.43*side,h,0),Vector3(.040,.058,length),TRIM)
	var center:=Path.center_x(section,z+4.25)
	var mount_at:=Vector3(center-side*.78,deck_y+1.15,z+4.25)
	skin(mount_at-Vector3.UP*.66,Vector3(.058,1.32,.063),POST)
	skin(mount_at+Vector3(.17*side,-1.30,0.),Vector3(.42,.11,.12),POST)
	var flag:=Node3D.new()
	flag.position=mount_at
	add_child(flag)
	moving_box(Vector3(.0,-.192,.015),Vector3(.172,.386,.028),PAINT,flag,true)
	moving_box(Vector3(.0,-.328,.030),Vector3(.174,.053,.015),DUCT,flag)
	var tell:=moving_box(mount_at+Vector3(0,.088,.014),Vector3(.16,.077,.073),GREEN,self,true)
	var speaker:AudioStreamPlayer3D
	if DisplayServer.get_name()!="headless":
		speaker=AudioStreamPlayer3D.new()
		speaker.position=pos
		speaker.stream=DRIVE
		speaker.volume_db=-34.0
		speaker.unit_size=3.25
		speaker.max_distance=14.0
		add_child(speaker)
		speaker.play()
	span_fans.append([fan,flag,tell,speaker,section,i])
	skin(pos+Vector3(-side*.21,-2.43,0),Vector3(.51,4.29,2.16),POST)
	skin(pos+Vector3(-side*.12,2.01,0),Vector3(.59,.36,3.87),TRIM)

func deck_light(at:Vector3) -> void:
	skin(at+Vector3.UP*.16,Vector3(1.17,.27,.29),DUCT)
	skin(at,Vector3(.91,.068,.14),AMBER,true)
	lamp(at-Vector3.UP*.10,AMBER,7.5)

func _terminal_jamb(at:Vector3,dim:Vector3) -> void:
	# Exact original collision and batch dimensions. Only the old outer jamb faces get stone grain.
	boundary(at,dim)
	if entry_finishes.size()!=2:
		skin(at,dim,DUCT)
		return
	var region:=floori((-at.z-24.0)/14.0)
	var key:="%d:terminal_existing_form"%region
	if not batches.has(key):
		batches[key]=[entry_finishes[0],[],[]]
	batches[key][1].append(Transform3D(Basis.IDENTITY.scaled_local(dim),at))
	batches[key][2].append(Color(.29,.34,.29,.08))

func _terminal_face_finish() -> ShaderMaterial:
	var mount_point:=get_parent()
	var room:=mount_point.get_parent() if is_instance_valid(mount_point) else null
	var dressing: Variant=room.get("dressing") if is_instance_valid(room) else null
	if not dressing is Node:return null
	var materials: Variant=dressing.get("_paints")
	if not materials is Array or materials.size()<5:return null
	# This stock does not depend on instance color; reuse it on the moving BoxMesh.
	return dressing.finish(4) as ShaderMaterial

func _c_clearance_steel(at:Vector3,dim:Vector3,dye:Color) -> void:
	# Share the resident steel finish for all new C door frame and threshold faces.
	if entry_finishes.size()!=2:
		skin(at,dim,POST)
		return
	var region:=floori((-at.z-24.0)/14.0)
	var key:="%d:clearance_steel"%region
	if not batches.has(key):
		batches[key]=[entry_finishes[1],[],[]]
	batches[key][1].append(Transform3D(Basis.IDENTITY.scaled_local(dim),at))
	batches[key][2].append(dye)

func _c_clearance_surround(mid:float,y:float,z:float) -> void:
	var oxide:=Color(.58,.408,.254,.18)
	var worn:=Color(.394,.435,.414,.10)
	var metal:=Color(.258,.305,.298,.08)
	var seat:=Color(.203,.265,.266,.07)
	for side in [-1.0,1.0]:
		# The visible tracks flank the real opening. Anchor plates sit against
		# the existing jambs, never inside the clear 2.37 m gate.
		var x:float=mid+1.558*side
		_c_clearance_steel(Vector3(x,y+1.525,z+.351),Vector3(.385,3.03,.077),oxide)
		_c_clearance_steel(Vector3(mid+1.263*side,y+1.44,z+.343),Vector3(.09,2.82,.065),worn)
		for h in [.235,1.19,2.23,2.79]:
			_c_clearance_steel(Vector3(x,y+h,z+.407),Vector3(.219,.059,.041),worn)
		# These are the inner faces of the same jamb extended to the existing end
		# of the floor. Their inner surface is x=±1.185, flush with the gate.
		_c_clearance_steel(Vector3(mid+1.246*side,y+1.39,z-.732),Vector3(.122,2.78,1.242),metal)
	_c_clearance_steel(Vector3(mid,y+3.06,z+.298),Vector3(3.53,.30,.20),oxide)
	_c_clearance_steel(Vector3(mid,y+2.85,z-.745),Vector3(2.49,.16,1.246),seat)
	# The real finish line is just past z=-217.69. Show continuous flooring up
	# to the original deck end (never extend it visually beyond that).
	_c_clearance_steel(Vector3(mid,y+.006,z-.723),Vector3(2.37,.012,1.254),metal)
	_c_clearance_steel(Vector3(mid,y+.013,z-.522),Vector3(2.34,.013,.198),worn)
	for i in 2:
		_c_clearance_steel(Vector3(mid,y+.019,z-.569+.095*i),Vector3(2.28,.008,.025),seat)
	# A blank return-air grille at the deck limit catches only the
	# original lamp; it does not suggest another door or an off-deck path.
	_c_clearance_steel(Vector3(mid,y+1.385,z-1.376),Vector3(2.54,2.77,.039),seat)
	for i in 5:
		_c_clearance_steel(Vector3(mid,y+.50+i*.25,z-1.34),Vector3(1.88,.065,.033),metal)

func _prior_shift_copy(at:Vector3) -> void:
	# Old evidence is wall-mounted and visual only, away from the 03 prompt.
	skin(at,Vector3(.65,.64,.046),DUCT)
	# The film is on the rear face of a small laminated inspection pane, not on its front.
	# Back, recessed glass and rim are local dressing only, with no collisions or lights.
	skin(at+Vector3(0,.126,.023),Vector3(.555,.278,.010),Color("#26332e"))
	for side:float in [-1.,1.]:
		skin(at+Vector3(side*.272,.126,.068),Vector3(.026,.300,.092),TRIM)
		skin(at+Vector3(0,.126+side*.144,.068),Vector3(.556,.020,.092),TRIM)
	var plate:=QuadMesh.new()
	plate.size=Vector2(.523,.268)
	var laminate:=StandardMaterial3D.new()
	laminate.albedo_color=Color(.64,.72,.66,.22)
	laminate.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	laminate.roughness=.24
	laminate.render_priority=1
	var pane:=MeshInstance3D.new()
	pane.name="PriorShiftInspectionPane"
	pane.mesh=plate
	pane.material_override=laminate
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.position=at+Vector3(0,.126,.062)
	pane.visibility_range_end=12.
	add_child(pane)
	skin(at+Vector3(0,-.166,.026),Vector3(.577,.231,.016),Color("#a8916a"),true)
	for sign_x in [-1.,1.]:
		skin(at+Vector3(sign_x*.285,.274,.032),Vector3(.030,.021,.019),TRIM)
	var slip:=Label3D.new()
	slip.name="PriorShiftDryObservation"
	slip.position=at+Vector3(0,-.165,.039)
	slip.font_size=32
	slip.pixel_size=.00193
	slip.outline_size=0
	slip.modulate=Color("#252018")
	slip.double_sided=false
	slip.visibility_range_end=12.
	var zh:="旧班清退复写联\n观察窗内缘：干燥"
	var en:="PRIOR SHIFT COPY\nGLASS INSIDE: DRY"
	slip.text=zh
	add_child(slip)
	plaques.append([slip,zh,en])
	var mark:=QuadMesh.new()
	mark.size=Vector2(.226,.221)
	var ink:=StandardMaterial3D.new()
	ink.albedo_texture=preload("res://airwell/c_terminal_wet_imprint.tres")
	ink.albedo_color=Color("#8caa93")
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	terminal_wet_imprint=MeshInstance3D.new()
	terminal_wet_imprint.name="PriorShiftGlassWetImprint"
	terminal_wet_imprint.mesh=mark
	terminal_wet_imprint.material_override=ink
	terminal_wet_imprint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terminal_wet_imprint.position=at+Vector3(.025,.126,.058)
	terminal_wet_imprint.visibility_range_end=12.
	terminal_wet_imprint.hide()
	add_child(terminal_wet_imprint)

func terminal() -> void:
	var mid:=Span.C3_X
	var y:=Span.C3_Y
	var z:=-217.18
	for s in [-1.0,1.0]:
		_terminal_jamb(Vector3(mid+2.29*s,y+1.62,z),Vector3(2.22,3.24,.29))
		skin(Vector3(mid+1.245*s,y+1.40,z+.21),Vector3(.104,2.80,.24),TRIM)
		skin(Vector3(mid+1.444*s,y+1.56,z+.18),Vector3(.178,3.22,.28),POST)
	solid(Vector3(mid,y+3.08,z),Vector3(2.50,.62,.37),POST)
	_c_clearance_surround(mid,y,z)
	gate_body=StaticBody3D.new()
	gate_body.position=Vector3(mid,y+1.27,z)
	# This is a moving body, so render follows exactly the solid mesh.
	var box:=BoxShape3D.new()
	box.size=Vector3(2.37,2.55,.17)
	var c:=CollisionShape3D.new()
	c.shape=box
	gate_body.add_child(c)
	add_child(gate_body)
	collider_count+=1
	var shutter_surface:=moving_box(Vector3.ZERO,box.size,DUCT,gate_body)
	var face_finish:=_terminal_face_finish()
	if is_instance_valid(face_finish):shutter_surface.material_override=face_finish
	for i in 5:
		# The lowest wear stripe rides the actual body. A silhouette where it clears,
		# not a fake simultaneous UI indication. Fixed guides stay on the jamb.
		var rib_y:= -1.164 if i==0 else -.95+.46*i
		moving_box(Vector3(0,rib_y,.104),Vector3(2.24,.072,.056),PAINT if i==0 else POST,gate_body)
	solid(Span.FINAL_SWITCH+Vector3(0,-.50,-.18),Vector3(.71,1.18,.65),POST)
	gate_handle=Node3D.new()
	gate_handle.position=Span.FINAL_SWITCH
	add_child(gate_handle)
	# Bring the handwheel clear of the cabinet face at Z + .145.
	var spindle:=Node3D.new()
	spindle.position.z=.212
	gate_handle.add_child(spindle)
	preload("res://airwell/intake_fittings.gd").wheel(spindle)
	plant.line(Span.FINAL_SWITCH+Vector3.BACK*.13,Span.FINAL_SWITCH+Vector3.BACK*.208,.10,TRIM)
	gate_lamp=moving_box(Span.FINAL_SWITCH+Vector3(.32,.254,.171),Vector3(.075,.102,.060),AMBER,self,true)
	plaque(Vector3(mid,y+3.58,z+.21),0,"人员清退口  ·  必须先泄压","CLEARANCE / RELEASE EXHAUST FIRST",2.80,.0048)
	plaque(Span.FINAL_SWITCH+Vector3(0,.53,.06),0,"03 泄压轮","03 EXHAUST",1.29,.0038)
	var panel:=Span.FINAL_SWITCH+Vector3(0,-.636,.153)
	skin(panel,Vector3(.586,.495,.038),IRON_BLACK)
	for k in 6:
		skin(panel+Vector3(0,(k-2.5)*.067,.027),Vector3(.463,.029,.051),STEPS)
	for side:float in [-1.,1.]:
		var lug:=Span.FINAL_SWITCH+Vector3(.28*side,.245,.043)
		skin(lug,Vector3(.049,.61,.066),POST)
		for h in [-.406,-.849]:
			skin(Span.FINAL_SWITCH+Vector3(.271*side,h,.186),Vector3(.028,.028,.028),TRIM)
		var line_at:=Vector3(mid+2.04*side,y+2.29,z+.197)
		plant.line(line_at,line_at+Vector3.UP*1.71,.103,B_OXIDE)
		plant.line(line_at,line_at-Vector3.RIGHT*side*.39,.103,B_OXIDE)
		for h in [.05,.94,1.53]:
			plant.fitting(line_at+Vector3.UP*h,Vector3.UP,.175,.092,TRIM)
	# This is a maintenance observation on a blank wall, never a second action or false winch.
	plaque(Vector3(mid-2.55,y+1.34,z+.166),0,"回水班  ·  收绳后清退","RECOVER ROPE / THEN CLEAR",1.55,.00296)
	_prior_shift_copy(Vector3(mid-2.67,y+1.97,z+.292))
	deck_light(Vector3(mid,y+2.62,-218.27))
	add_child(terminal_audio)
	terminal_audio.set_vent_at(gate_handle.position+Vector3(.21,-.18,-.20))

func build() -> void:
	super.build()
	_b_service_bay()
	# B tower: the first ramp crosses the base deck, then rises over the real tank wall.
	ground_step(3.90,3.61,-83.28,-86.57,1.42)
	# Place the signs on the rear lip, clear of the switchback and the actor.
	for x in [3.18,4.33]:
		plant.line(Vector3(x,3.9,-86.51),Vector3(x,5.36,-86.51),.056,POST)
	plaque(Vector3(3.91,5.36,-86.43),0,"B 塔入口  ←  从左端上梯","TOWER B / STAIRS AT LEFT",1.93,.0038)
	skin(Vector3(5.21,3.921,-84.08),Vector3(1.60,.023,.095),PAINT)
	skin(Vector3(4.55,3.921,-84.25),Vector3(.11,.023,.4),PAINT,false,Basis(Vector3.UP,-PI/4.0))
	# Only these two B walkways are designed for continuous bidirectional travel.
	# The next flight must start on a flat apron across its full width.
	# Its downhill side used to project into the previous slope.
	stairs(Vector3(4.46,3.90,-85.35),Vector3(9.26,5.60,-85.35),1.89,Vector3(9.312,5.60,-86.45))
	ground_step(5.60,10.85,-84.35,-87.05,3.21)
	rail(12.42,5.60,-84.377,-87.03)
	var turn_y:=5.60
	for ends in [Vector3(9.26,12.43,-84.377),Vector3(11.32,12.43,-87.03)]:
		var a:=Vector3(ends.x,turn_y,ends.z)
		var b:=Vector3(ends.y,turn_y,ends.z)
		handrail(a,b,.86)
	# Facing the approach, not the shaft. Leave the physical throat open.
	plaque(Vector3(12.26,6.51,-85.37),-PI*.5,"左转上梯  ·  B2","B2 / TURN LEFT",1.26,.0034)
	_b_foldback_overmark()
	for shift in [-.42,.42]:
		var toe:=Vector3(12.30,5.99,-85.37+shift)
		bars(toe,toe+Vector3.UP*.68,Vector2(.063,.061),POST)
	for i in 3:
		skin(Vector3(10.28,5.613,-85.68-i*.10),Vector3(.84,.018,.038),TRIM)
	stairs(Vector3(10.28,5.60,-86.45),Vector3(10.28,Span.B2_Y,-90.37),1.88)
	ground_step(Span.B2_Y,10.28,-90.36,Span.B2_NEAR,4.20)
	rail(12.42,Span.B2_Y,-90.40,-91.75)
	tube_rack(Vector3(10.28,0,-90.84),Span.B2_Y,.72)
	for x in [9.14,11.46]:
		skin(Vector3(x,Span.B2_Y+2.49,-90.955),Vector3(.066,.36,.22),POST)
	extend_water(Span.B2_WATER,1)
	plant.walkway(1,Span.B2_Y,Span.B2_WIDTH,.252)
	ground_step(Span.B2_Y,11.695,-115.40,-121.30,1.58)
	ground_step(Span.B2_Y,11.1825,-137.39,-139.78,.555)
	ground_step(Span.B2_Y,10.28,Span.B2_FAR,-151.92,6.76)
	for i in Span.B2_ZONES.size():
		var f:float=(-1.0 if i%2==0 else 1.0)
		blower(1,i,Span.B2_X-5.5*f,Span.B2_Y,Span.B2_ZONES[i].x,f)
	for i in Span.POCKETS.size():
		refuge(Span.POCKETS[i],i)
	deck_light(Vector3(10.25,Span.B2_Y+2.34,-90.63))
	deck_light(Vector3(11.79,Span.B2_Y+2.22,-118.23))
	deck_light(Vector3(10.5,Span.B2_Y+1.9,-149.61))
	plaque(Vector3(10.40,Span.B2_Y+2.68,-90.99),0,"B 塔  ·  两组风窗交替","TOWER B / ALTERNATING FAN WINDOWS",2.73,.0044)
	plaque(Vector3(12.29,Span.B2_Y+1.54,-120.09),-PI*.5,"旁通减压  ·  踩黄板等绿灯","BYPASS / STAND ON YELLOW",2.05,.00345)
	# C tower: the upper path reverses the sightline, then aims straight at the exhaust gate.
	for x in [11.66,13.05]:
		plant.line(Vector3(x,Span.B2_Y,-151.84),Vector3(x,Span.B2_Y+1.46,-151.84),.056,POST)
	plaque(Vector3(12.35,Span.B2_Y+1.46,-151.76),0,"C 塔入口  →  从右端上梯","TOWER C / STAIRS AT RIGHT",2.0,.0038)
	skin(Vector3(11.77,Span.B2_Y+.019,-149.04),Vector3(1.52,.021,.093),PAINT)
	stairs(Vector3(12.04,Span.B2_Y,-150.46),Vector3(6.02,9.00,-150.46),1.85,Vector3(5.958,9.,-151.54))
	ground_step(9.00,4.36,-149.20,-151.72,3.34)
	rail(2.73,9.,-149.507,-151.67)
	handrail(Vector3(2.73,9.,-149.507),Vector3(6.02,9.,-149.507))
	handrail(Vector3(2.73,9.,-151.67),Vector3(4.042,9.,-151.67))
	landing_light(Vector3(2.73,9.,-150.55),Vector3(1.35,0,0))
	stairs(Vector3(5.00,9.00,-151.54),Vector3(5.00,Span.C3_Y,-155.04),1.86)
	ground_step(Span.C3_Y,5.13,-155.03,Span.C3_NEAR,4.35)
	tube_rack(Vector3(5.0,0,-155.73),Span.C3_Y,1.14)
	extend_water(Span.C3_WATER,2)
	plant.walkway(2,Span.C3_Y,Span.C3_WIDTH,.252)
	ground_step(Span.C3_Y,4.115,-175.64,-177.96,.55)
	ground_step(Span.C3_Y,5.875,-195.75,-198.05,.53)
	ground_step(Span.C3_Y,5.18,Span.C3_FAR,-218.55,6.72)
	rail(1.81,Span.C3_Y,-213.0,-218.52)
	rail(8.57,Span.C3_Y,-213.0,-218.52)
	for i in Span.C3_ZONES.size():
		var f:float=(1.0 if i<2 else -1.0)
		blower(2,i,Span.C3_X-5.45*f,Span.C3_Y,Span.C3_ZONES[i].x,f)
	deck_light(Vector3(5.,Span.C3_Y+2.40,-156.57))
	for x in [3.98,6.02]:
		skin(Vector3(x,Span.C3_Y+2.99,-156.22),Vector3(.091,.13,1.03),POST)
	# Remount the one existing apron light on the shutter lintel. Its previous
	# foreground position overlapped the clearance header from the bridge.
	deck_light(Vector3(5.0,Span.C3_Y+2.68,-216.72))
	for s in [-1.0,1.0]:
		_c_clearance_steel(Vector3(5.0+.425*s,Span.C3_Y+2.96,-216.90),Vector3(.083,.21,.46),Color(.26,.31,.29,.09))
	service_marker(Vector3(5.05,Span.C3_Y+2.64,-156.66),0,"C-00","末段反风 / 深潜顺流","DIVE IN FLOW",3.19)
	for i in Span.FEEDS.size():
		var origin:Vector3=Span.FEEDS[i]
		var end:=Span.new().feed_end(i)
		var dir:=origin.direction_to(end)
		var angle:=atan2(-dir.x,-dir.z)
		var right:=dir.cross(Vector3.UP)
		var post:=origin+right*(1.91 if i!=1 else -1.91)
		plant.line(post+Vector3.DOWN*4.23,post+Vector3.UP*.56,.081,POST)
		service_marker(post+Vector3.UP*.19,angle,"C-%02d"%(i+1),"潜流至梯","DIVE TO RUNG",2.08)
		for d in [1.,3.,5.]:
			skin(post+dir*d+Vector3.DOWN*.91,Vector3(.116,.074,.54),GREEN,true,Basis(Vector3.UP,angle))
	terminal()
	_silencer(1.,3.90)
	_silencer(-1.,-9.10)
	_return_grille(-2.56,1)
	_return_grille(-15.27,2)
	for i in Span.INTAKE.size():
		intake_pool(Span.INTAKE[i])
	for i in Span.EXTRA_LADDERS.size():
		additional_ladder(i)
	add_child(surge)
	surge.build(self)
	flush_batches()

func pause_audio(on:bool) -> void:
	super.pause_audio(on)
	surge.pause_audio(on)
	for row in span_fans:
		if is_instance_valid(row[3]):
			row[3].stream_paused=on

func drives_stopped(state) -> bool:
	return state is Span and state.gate

func feedback(dt:float,state,who:Vector3,eye:Vector3) -> void:
	super.feedback(dt,state,who,eye)
	surge.follow(self,state,who,eye,sump.quiet,lure.cotton)
	for row in span_fans:
		var phase:float=state.zone_pulse(row[4],row[5])
		var direction:float=state.zone_direction(row[4],row[5])
		var slot:int=fans.size()+(row[4]-1)*4+row[5]
		plant.fan_load(slot,phase,state.gate,sump.quiet or lure.cotton)
		row[0].rotation.x+=dt*(.59+phase*7.24)*direction*(0.0 if state.gate else 1.0)
		row[1].rotation.z=move_toward(row[1].rotation.z,direction*phase*1.23,dt*6.5)
		row[2].material_override=rubber(AMBER if phase>.28 else GREEN,true)
		if is_instance_valid(row[3]):
			row[3].volume_db=-33.4+phase*18.4-(12.0 if eye.y<Rules.WATER_Y-.04 else 0.0)
			row[3].pitch_scale=.84+phase*.29
			if state.gate and row[3].playing:
				row[3].stop()
	apply_terminal_pose(state,eye)
	plant.pressure_lights(state.gate)

func pause_terminal_audio(on:bool)->void:
	terminal_audio.pause_streams(on)

func apply_terminal_pose(state, eye:Vector3)->void:
	if not is_instance_valid(gate_body):return
	if state.gate:
		var value:=smoothstep(.0,1.35,float(state.gate_age))
		gate_body.position.y=Span.C3_Y+1.27+3.03*value
		gate_handle.rotation.z=PI*.85*smoothstep(.0,.56,float(state.gate_age))
		gate_lamp.material_override=rubber(GREEN,true)
	# Compare read-back against the represented full position of this same solid.
	# A clock, switch receipt or team win alone never fires the mechanical stop.
	var before_y:=Vector3(0,Span.C3_Y+1.27,0).y
	var top_y:=Vector3(0,Span.C3_Y+1.27+3.03,0).y
	var seen_y:=gate_body.position.y
	var opening:=clampf((seen_y-before_y)/(top_y-before_y),0.0,1.0)
	# Follow the existing release; this is neither a light nor another action.
	var shown:bool=state.gate and opening>.36
	if is_instance_valid(terminal_wet_imprint) and terminal_wet_imprint.visible!=shown:
		terminal_wet_imprint.visible=shown
	terminal_audio.observe(state.gate,opening,seen_y>=top_y,gate_body.position,eye)
