extends "res://interior.gd"

const S=preload("res://courtyard/service.gd")
const LINEN=preload("res://courtyard/linen.gdshader")
const BRICK=preload("res://courtyard/neighbourhood.gdshader")
const DUSK=preload("res://courtyard/dusk.gdshader")
const BAKE="res://courtyard/dusk.bin"
const LinenFigure=preload("res://courtyard/linen_figure.gd")
var grab_figure:LinenFigure
var crawler
var last_yard_instance:int=0
var lighting=preload("res://office/lighting.gd").new()
var ambient
var sky_mat=ShaderMaterial.new()
var sun=DirectionalLight3D.new()
var clips=[]
var linen=[]
var windows=[]
var lamps04=[]
var signs=[]
var stair=[]
var tags=[]
var pointer
var palm
var coat
var sleeve_number
var clock_label
var bell_rule
var bell_lamp
var soft_mask
var whiskers
var last_phase=-1
var last_round=-1
var show=preload("res://courtyard/show.gd").new()
var last_address=-1
var last_caught=-30.
var last_step=-1
var last_mark=-1
var clouds=0.
var batches=0
var pieces=0
var bell_pole
var chime
var skyline
var retreat_words=[]

var bay_headers=[]
var bay_sconces=[]
var in_basement=false

func build(source):
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky_mat.shader=DUSK
	env.sky.sky_material=sky_mat
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9dcff")
	env.ambient_light_energy=.536
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.47
	env.glow_hdr_threshold=1.18
	env.fog_enabled=true
	env.fog_light_color=Color("f8ba91")
	env.fog_light_energy=.58
	env.fog_density=.012
	env.fog_sky_affect=.16
	env.ssao_radius=1.13
	env.ssao_intensity=2.18
	env.ssao_light_affect=.73
	env.adjustment_enabled=true
	env.adjustment_saturation=.859
	env.adjustment_contrast=1.047
	add_child(sun)
	sun.rotation=Vector3(-.52,-2.44,0.)
	sun.light_color=Color("ffbf86")
	sun.light_energy=1.183
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=29.
	sun.shadow_enabled=true
	sun.shadow_opacity=.77
	sun.shadow_bias=.046
	shadow_lamps.append(sun)
	stage=root3(self,Vector3.ZERO)
	stage.name="BorrowedShadows"
	bell_pole=root3(stage,Vector3.ZERO)
	bell_pole.position=Vector3(2.6,0,8.)
	_load_bake()
	skyline=preload("res://office/residential.gd").new(stage,0.)
	skyline.courtyard()
	chime=preload("res://courtyard/bell.gd").new(self,bell_pole,"Foundry")
	chime.mount()
	grab_figure=LinenFigure.new()
	stage.add_child(grab_figure)
	grab_figure.mount()
	crawler=preload("res://courtyard/crawler.gd").new()
	crawler.mount(stage,clips)
	_fittings()
	_curtain_fence()
	preload("res://courtyard/finishes.gd").new(self,stage,"LaundryWinches").yard()
	_hanging()
	_visitor()
	_mail()
	show.mount(self,stage)
	ambient=_play(0,Vector3(9,4.8,-10.14),-9.,1.)
	ambient.unit_size=9.
	ambient.max_distance=44.

func _load_bake():
	var file=FileAccess.open(BAKE,FileAccess.READ)
	if file==null or file.get_buffer(4).get_string_from_ascii()!="YRD1":
		push_error("Missing yard geometry: "+BAKE)
		return
	var nc=file.get_32()
	var nh=file.get_32()
	var stone=ShaderMaterial.new()
	stone.shader=BRICK
	stone.set_shader_parameter("grain",grain)
	var tube=CylinderMesh.new()
	tube.radial_segments=10
	tube.height=1.
	tube.rings=0
	var ball=SphereMesh.new()
	ball.radial_segments=10
	ball.rings=5
	var geometry=[base_box,tube,ball]
	for i in nc:
		var zone=file.get_32()
		var shape=file.get_32()
		var count=file.get_32()
		# Count records decoded from the immutable bake, including replaced props.
		batches+=1
		pieces+=count
		if zone==12 or zone==8:
			file.seek(file.get_position()+64*count)
			continue
		var group=MultiMesh.new()
		group.transform_format=MultiMesh.TRANSFORM_3D
		group.use_custom_data=true
		group.mesh=geometry[shape]
		group.instance_count=count
		var transforms=file.get_buffer(64*count).to_float32_array()
		if zone==0:
			# Remove the old suspended laundry and lines across the projection.
			for j in count:
				var base=j*16
				if transforms[base+7]>3.1 and absf(transforms[base+3])<12.5 and transforms[base+11]>-7.4:
					transforms[base+7]=-50.
		group.buffer=transforms
		var cut=MultiMeshInstance3D.new()
		cut.name="Sector%02d_Part%d"%[zone,shape]
		cut.multimesh=group
		cut.material_override=stone
		stage.add_child(cut)
	for j in nh:
		var p=Vector3(file.get_float(),file.get_float(),file.get_float())
		var dim=Vector3(file.get_float(),file.get_float(),file.get_float())
		hit(stage,p,dim)
	for q in 4:
		var voice=AudioStreamWAV.new()
		voice.mix_rate=22050
		voice.format=AudioStreamWAV.FORMAT_16_BITS
		voice.stereo=false
		voice.data=file.get_buffer(file.get_32())
		if q==0:
			voice.loop_mode=AudioStreamWAV.LOOP_FORWARD
			voice.loop_end=voice.data.size()/2
		clips.append(voice)
	file.close()

func _play(which,p,db,pitch=1.):
	var a=AudioStreamPlayer3D.new()
	add_child(a)
	a.stream=clips[which]
	a.position=p
	a.max_distance=38.
	a.unit_size=6.9
	a.max_db=-1.
	a.volume_db=db
	a.pitch_scale=pitch
	if which!=0: a.finished.connect(a.queue_free)
	if DisplayServer.get_name()!="headless": a.play()
	elif which!=0: a.queue_free()
	return a

func _fittings():
	# Numbers are unreliable; silhouettes, roof objects and directions persist.
	for i in 3:
		var x=S.POINTS[i].x
		var pane=box(stage,Vector3(x,4.74,-11.475),Vector3(2.092,1.598,.032),"ffb456",-1,false,2.73)
		pane.visible=false
		windows.append(pane)
		var l=light(stage,Vector3(x,3.96,-10.47),"ffbf71",.17,5.137)
		lamps04.append(l)
		var card=label(stage,Vector3(x,3.124,-11.264),S.MARKS[i],.00347,"fce6c6",true)
		card.visible=false
		signs.append(card)
		var tag=label(stage,Vector3(x,1.8,-11.121),"",.00458,"e9e3c2",true)
		tags.append(tag)
		var row=[]
		for k in 3:
			var y=7.292-k*2.354
			var lamp=box(stage,Vector3(x-1.429,y,-11.286),Vector3(.291,.281,.144),"ff842f",-1,false,3.)
			lamp.visible=false
			row.append(lamp)
		stair.append(row)
	var address=label(stage,Vector3(0,2.924,13.839),"总务处家属院   /   04 线末站",.00291,"fadb9e",true)
	address.rotation.y=PI
	# Crisp dark-enamel faceplate inset on the central clock post (matches Ch1/Ch6 signage).
	box(bell_pole,Vector3(.941,1.69,2.032),Vector3(1.06,.34,.014),"172b29",4)
	box(bell_pole,Vector3(.941,1.39,2.032),Vector3(1.06,.20,.014),"1c2e2c",4)
	for ry in [1.86,1.52,1.29]:
		box(bell_pole,Vector3(.941,ry,2.038),Vector3(1.08,.015,.012),"9c8258",4)
	clock_label=label(bell_pole,Vector3(.941,1.69,2.049),"18 : 00",.00285,"f2e2b8",true)
	bell_rule=label(bell_pole,Vector3(.941,1.392,2.049),"对准白影 · 前小后大",.00138,"d9cba0",true)
	box(bell_pole,Vector3(.941,.838,2.004),Vector3(.85,.25,.016),"172b29",4)
	label(bell_pole,Vector3(.941,.838,2.022),"放映须知  /  E",.00175,"ebd69d",true)
	bell_lamp=light(bell_pole,Vector3(.176,1.693,2.52),"ffba6d",.39,2.92)
	for i in [-1,1]:
		var cue=label(stage,Vector3(i*1.67,.072,-5.038),"▲  退至线外  ▲",.00295,"f8deb2",true)
		cue.rotation.x=-PI*.5
		cue.rotation.y=PI
		cue.visible=false
		retreat_words.append(cue)

func _enamel_plaque(parent:Node3D,at:Vector3,span:float,h:float,txt:String,px:float,yaw:float=0.)->Label3D:
	var frame = root3(parent,at,yaw)
	box(frame,Vector3.ZERO,Vector3(span,h,.056),"6e5b3f",4)
	box(frame,Vector3(0,0,.026),Vector3(span-.05,h-.05,.018),"172b29",4)
	for sy in [-1.,1.]:
		box(frame,Vector3(0,sy*(h*.5-.026),.036),Vector3(span-.04,.014,.008),"a98e60",4)
	for sx in [-1.,1.]:
		for sy in [-1.,1.]:
			box(frame,Vector3(sx*(span*.5-.055),sy*(h*.5-.055),.039),Vector3(.022,.022,.012),"b99b68",4)
	var line=label(frame,Vector3(0,0,.045),txt,px,"ede0bc",true)
	line.visibility_range_end=34.
	return line

# The three gaps are actual routes through a continuous laundry fence.
# The baked east/west yard walls meet the new fence at x +/-16.4 m.
func _curtain_fence():
	var segments=[-16.62,-9.-S.CURTAIN_HALF,-9.+S.CURTAIN_HALF,-S.CURTAIN_HALF,S.CURTAIN_HALF,9.-S.CURTAIN_HALF,9.+S.CURTAIN_HALF,16.62]
	var gauze=StandardMaterial3D.new()
	gauze.albedo_color=Color(.36,.39,.36,.53)
	gauze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	gauze.roughness=.93
	gauze.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in 4:
		var a:float=segments[i*2]
		var b:float=segments[i*2+1]
		var x=(a+b)*.5
		var width=b-a
		var column=root3(stage,Vector3(x,0,S.CURTAIN_Z))
		column.name="ClosedLaundryFence%d"%i
		var block=hit(column,Vector3(0,1.53,0),Vector3(width+.015,3.06,.19))
		block.name="CannotClimbOrSlipAround"
		# Weathered stone plinth with dark cap coping (avoids stretched rust streaks on low walls).
		box(column,Vector3(0,.31,0),Vector3(width,.62,.29),"565c55",1)
		box(column,Vector3(0,.655,0),Vector3(width+.02,.075,.34),"38403e",4)
		for y in [.73,1.61,2.31,2.97]:
			box(column,Vector3(0,y,0),Vector3(width,.066,.175),"26302f",4)
		var ribs=maxi(2,ceili(width/.49))
		for j in range(ribs+1):
			var sweep=lerpf(a,b,float(j)/ribs)-x
			beam(column,Vector3(sweep,.683,0),Vector3(sweep,2.99,0),.024,"343e3c")
		var privacy=box(column,Vector3(0,1.826,.076),Vector3(width-.12,2.17,.029),"58726d",-1)
		privacy.material_override=gauze
		privacy.cast_shadow=0
	for i in 3:
		var x:float=S.POINTS[i].x
		var door=root3(stage,Vector3(x,0,S.CURTAIN_Z))
		door.name="CurtainLane%d"%i
		var w=S.CURTAIN_HALF
		# Side returns stop walking behind one bed straight into a different door.
		for side in [-1,1]:
			var post=w*side
			box(door,Vector3(post,.14,0),Vector3(.25,.28,.30),"3a413e",4)
			box(door,Vector3(post,1.532,0),Vector3(.155,3.064,.215),"323c3a",4)
			box(door,Vector3(post,1.44,-1.83),Vector3(.097,2.86,3.69),"31403a",4,true)
			box(door,Vector3(post,2.76,-1.85),Vector3(.129,.059,3.67),"8a7a5c",4)
			box(door,Vector3(post,.182,-1.85),Vector3(.167,.35,3.7),"4f554b",1)
			for j in 3:
				var z=-.66-j*1.14
				box(door,Vector3(post,1.78,z),Vector3(.139,.25,.11),"616557",4)
		box(door,Vector3(0,2.81,0),Vector3(w*2.,.078,.117),"7a6d52",4)
		# Low head bar visible over the cloth; no empty collision spanning the way.
		box(door,Vector3(0,2.98,0),Vector3(w*2.08,.21,.36),"2d3735",4,true)
		for peg in [-1,1]:
			# Brass clothesline tension pulley & wooden corner clothespin.
			box(door,Vector3(peg*(w-.181),2.554,.047),Vector3(.066,.162,.066),"b28c5c",4)
			box(door,Vector3(peg*(w-.10),2.78,.055),Vector3(.09,.12,.09),"8f744c",4)
		# Overhead Ch1-style enamel bay header mounted cleanly on the front lintel (never clipped).
		var hdr:=_enamel_plaque(door,Vector3(0.,2.99,.195),2.26,.34,S.MARKS[i],.00245)
		bay_headers.append(hdr)
		# Caged warm bulkhead sconce tucked beneath the bay lintel for dusk contrast & cloth readability.
		box(door,Vector3(0.,2.76,.19),Vector3(.42,.08,.12),"26302f",4)
		box(door,Vector3(0.,2.72,.21),Vector3(.32,.045,.07),"ffc982",-1,false,1.45)
		var sconce = light(door,Vector3(0.,2.48,.48),"ffbe78",.52,4.4)
		bay_sconces.append(sconce)
		# Paint is the safe south retreat, not a collectible route marker.
		box(stage,Vector3(x,.033,S.SAFE_Z),Vector3(2.88,.012,.071),"eff0db",-1,false,.10)
		for seg in [-1,1]:
			box(stage,Vector3(x+seg*1.32,.033,S.SAFE_Z+.17),Vector3(.217,.012,.058),"d9dbcd",-1,false,.08)
	# Sleek Ch1-style municipal enamel stanchion offset beside the center lane (clear sightline to all curtains).
	var card=root3(stage,Vector3(5.21,0.,-6.91),-0.28)
	card.name="LinenInstructionCard"
	for sx in [-.56,.56]:
		box(card,Vector3(sx,.04,0.),Vector3(.22,.08,.34),"38403e",4)
		beam(card,Vector3(sx,.07,0.),Vector3(sx,1.26,0.),.026,"2a3433")
	box(card,Vector3(0.,1.24,0.),Vector3(1.52,.49,.068),"6d5a3e",4)
	box(card,Vector3(0.,1.24,.031),Vector3(1.45,.43,.016),"182d2b",4)
	for sy in [-.195,.195]:
		box(card,Vector3(0.,1.24+sy,.041),Vector3(1.42,.014,.008),"a98e60",4)
	for sx in [-.68,.68]:
		for sy in [-.16,.16]:
			box(card,Vector3(sx,1.24+sy,.044),Vector3(.02,.02,.012),"b99b68",4)
	var line1 = label(card,Vector3(0.,1.318,.049),"快门响前蹲下",.00185,"f0e2be",true)
	var line2 = label(card,Vector3(0.,1.158,.049),"亮布可穿 · 其余勿近",.00138,"d2c8a4",true)
	line1.visibility_range_end=22.
	line2.visibility_range_end=22.

func _hanging():
	var cloth=QuadMesh.new()
	cloth.size=Vector2(S.CURTAIN_HALF*2.07,S.CLOTH_TOP-S.CLOTH_BOTTOM)
	cloth.subdivide_width=60
	cloth.subdivide_depth=45
	# One immutable pressure relief shared by the three bays; loaded only upon entry.
	var impression=load("res://courtyard/linen_impression.res")
	for i in 3:
		var pivot=root3(stage,Vector3(S.POINTS[i].x,(S.CLOTH_TOP+S.CLOTH_BOTTOM)*.5,S.CURTAIN_Z))
		var face=MeshInstance3D.new()
		face.mesh=cloth
		face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.extra_cull_margin=.55
		var mat=ShaderMaterial.new()
		mat.shader=LINEN
		mat.set_shader_parameter("impression",impression)
		mat.set_shader_parameter("grain",grain)
		face.material_override=mat
		pivot.add_child(face)
		for k in [-1,1]:
			# Anticipation starts above eye level; the fabric untucks as the
			# first stairwell clicks on, revealing feet that never touch the ground.
			var leg=uniform(pivot,Vector3(k*.149,-.971,.0),.098,.086,.333,"262728")
			leg.cast_shadow=0
			leg.visible=false
			var shoe=oval(pivot,Vector3(k*.149,-1.149,.054),Vector3(.19,.143,.339),"262728")
			shoe.cast_shadow=0
			shoe.visible=false
		pivot.name="PhysicalCurtain%d"%i
		pivot.visible=true
		linen.append([pivot,mat])
	# A proper plaster cast appears *behind* the fabric in the window.
	# Both the mechanical mask and its animal replacement are client-only.
	soft_mask=root3(stage,Vector3.ZERO)
	whiskers=root3(soft_mask,Vector3.ZERO)
	for k in [-1,1]:
		var ear=oval(whiskers,Vector3(.164*k,.145,0.),Vector3(.176,.177,.071),"d6a86d",0,.173)
		ear.cast_shadow=0
	whiskers.visible=false
	soft_mask.visible=false

func _visitor():
	pointer=root3(stage,Vector3.ZERO)
	pointer.visible=false
	var silhouette=preload("res://courtyard/widow.gd").new(.016)
	var body=silhouette.piece(pointer,"shroud",Vector3(.23,-.722,-.03))
	body.scale=Vector3(.91,.448,.56)
	var head=silhouette.piece(pointer,"skull",Vector3(.225,.066,.036))
	head.rotation=Vector3(.23,-.31,.26)
	palm=root3(pointer,Vector3(.055,-.296,.131))
	beam(palm,Vector3.ZERO,Vector3(-.389,.153,.0),.056,"182232")
	beam(palm,Vector3(-.39,.153,.0),Vector3(-.66,-.044,.0),.049,"182232")
	oval(palm,Vector3(-.664,-.044,.0),Vector3(.135,.138,.082),"152332")
	beam(palm,Vector3(-.681,-.052,.0),Vector3(-.694,-.242,.0),.026,"152332")
	coat=root3(stage,Vector3.ZERO)
	coat.visible=false
	box(coat,Vector3.ZERO,Vector3(.658,.973,.135),"235660")
	box(coat,Vector3(0,-.225,.072),Vector3(.673,.09,.012),"edc170",-1,false,.51)
	for k in [-1,1]:
		var sleeve=box(coat,Vector3(k*.408,.075,0.),Vector3(.193,.746,.126),"275660")
		sleeve.rotation.z=k*.191
		beam(coat,Vector3(0,.67,0),Vector3(k*.43,.431,0),.022,"6d5c46")
	beam(coat,Vector3(0,.67,0),Vector3(0,.821,0),.021,"6d5c46")
	sleeve_number=label(coat,Vector3(0,.15,.084),"047",.00214,"f1cf89",true)

var visitor_suit
var sheet_suit

func dress(on):
	if on and not visitor_suit:
		visitor_suit=preload("res://office/cotton.gd").new()
		visitor_suit.cover(pointer)
		visitor_suit.kind=1
		visitor_suit.face(pointer,Vector3(.236,.084,.068)).scale=Vector3.ONE*.83
		visitor_suit.suit(pointer,Vector3(.258,-.427,-.06)).scale=Vector3.ONE*.84
		# Keep the original pointing motion and direction cue at the window.
		for limb in palm.get_children():
			visitor_suit.original.erase(limb)
		visitor_suit.paw(palm,Vector3(-.66,-.057,.033),.82)
		sheet_suit=preload("res://office/cotton.gd").new()
		sheet_suit.kind=1
		var cat=sheet_suit.face(soft_mask,Vector3(0,0,-.415))
		cat.rotation.y=PI
		cat.scale=Vector3.ONE*.93
		for side in [-1,1]:
			sheet_suit.paw(soft_mask,Vector3(.337*side,-.19,-.472),.81).rotation.y=PI
	if visitor_suit:
		visitor_suit.wear(on)
		sheet_suit.wear(on)
	lighting.cotton=on
	if whiskers: whiskers.visible=on
	for sheet in linen:
		sheet[1].set_shader_parameter("soft",on)

func _changing_sky(b,dt):
	skyline.group.visible=not b.rear
	if b.rear:
		if not in_basement:
			in_basement=true
			sun.visible=false
		# Underground basement: block outdoor dusk sun/sky so fluorescent cages and
		# practical inspection lamps carve Ch1-grade moody pools and dark flanks.
		env.ambient_light_color=Color("6e8884") if b.round_idx==0 else Color("587e85")
		env.ambient_light_energy=(.165 if lighting.cotton else .064)*lighting.brightness
		env.fog_light_color=Color("293d3b") if b.round_idx==0 else Color("1f3840")
		env.fog_light_energy=.08
		env.fog_density=.022
		env.tonemap_exposure=lighting.brightness*(1.06 if lighting.cotton else .93)
		lighting.alarm=0.
		return
	var left_basement:bool=in_basement
	if in_basement:
		in_basement=false
		sun.visible=true
	var dark=b.phase in [S.RETREAT,S.WATCH]
	var soft=lighting.cotton or lighting.reduced
	var target_night=.97 if b.round_idx else .845
	if dark: target_night=.796 if soft else .976
	elif b.phase==S.EXIT: target_night=.88
	if last_phase<0:clouds=target_night
	if absf(target_night-clouds)>.0001 or last_phase<0 or left_basement:
		clouds=move_toward(clouds,target_night,dt*(.464 if soft else .854))
		sky_mat.set_shader_parameter("night",clouds)
		skyline.mat.set_shader_parameter("night",clouds)
		sky_mat.set_shader_parameter("disc",Vector3(-.499,.535-.341*clouds,-.729))
		sun.light_energy=lerpf(.81,.041,clouds)
		sun.light_color=Color("ffbf86").lerp(Color("a6bbff"),clouds)
		env.ambient_light_color=Color("d9dcff").lerp(Color("95afd8"),clouds)
		env.fog_light_color=Color("e4a373").lerp(Color("6d799e"),clouds)
		env.fog_light_energy=lerpf(.51,.092,clouds)
		env.fog_density=.011+.013*clouds
	env.ambient_light_energy=lerpf(.42,.061,clouds)+(.136 if lighting.cotton else 0.)
	env.tonemap_exposure=lighting.brightness*(1.145 if lighting.cotton else 1.)
	lighting.alarm=.53 if dark else 0.

func update_courtyard(game,dt):
	var r=game.game
	var b=r.yard
	var t=r.time_passed
	var age=maxf(0.,t-b.stamp)
	var soft=lighting.cotton or lighting.reduced
	var danger=crawler.drive(r,b,dt,lighting.cotton,soft)
	var threat=not b.rear and b.phase==S.RETREAT
	var known=not b.rear and b.marked>=0
	var a=r.peers[r.me]
	var address=b.target*4+b.clothes[3] if b.phase==S.EXIT else -1
	danger=maxf(danger,show.drive(game,b,t,dt))
	if b.get_instance_id()!=last_yard_instance:
		last_yard_instance=b.get_instance_id()
		last_caught=-30.
	var changed=last_phase!=b.phase or last_round!=b.round_idx or last_address!=address
	last_address=address
	_changing_sky(b,dt)
	_mail_pose(game,b,age,soft)
	chime.ring(t-b.call_at,soft)
	bell_pole.visible=not b.rear
	if changed:
		last_step=-1
		clock_label.text="18 : 00"
		bell_rule.text="快门响前 · 蹲下" if b.round_idx else "对准白影 · 前小后大"
		for j in 2:
			retreat_words[j].visible=threat
			if threat: retreat_words[j].position.x=S.POINTS[b.wrong].x+(2*j-1)*1.41
		for j in 3:
			tags[j].text="%02d 栋"%(1+posmod(j+b.round_idx,3))
			var hdr_txt:String=S.MARKS[j] if j!=b.marked else ("▼   总  台   ▼" if b.round_idx else "▼   洗 印 室   ▼")
			signs[j].text=hdr_txt
			if j<bay_headers.size():
				bay_headers[j].text=hdr_txt
				bay_headers[j].modulate=Color("ffe29c" if b.phase==S.EXIT and j==b.target else "ede0bc")
			if b.phase==S.EXIT and j==b.target: tags[j].text="047   ·   "+b.spare_mark()
		if threat: _play(2,b.sheet_point(b.wrong),-15. if soft else -8.,.74)
		elif b.phase==S.READY and last_phase>=0 and b.round_idx!=last_round: _play(2,game.current+Vector3.UP*1.3,-13.,.93)
		last_phase=b.phase
		last_round=b.round_idx

	if threat:
		var step=mini(2,floori(age/(S.WINDUP/3.)))
		if step!=last_step:
			last_step=step
			_play(3,b.sheet_point(b.wrong)+Vector3.BACK*1.05,-15. if soft else -7.,1.12-.16*step)
		danger=lerpf(.12,.32 if soft else .64,smoothstep(.18,S.WINDUP,age))
	if not b.rear and b.caught_at>last_caught:
		last_caught=b.caught_at
		if t-last_caught<.69:
			if b.grab_live():
				for grabbed in r.peers.values():
					if grabbed.slot!=b.victim: continue
					_play(2,grabbed.p+Vector3.UP*1.14,-17. if soft else -10.,.70)
					_play(3,grabbed.p+Vector3.UP*1.26,-24. if soft else -19.,.89)
					break
	if not b.rear and b.victim==a.slot and t-b.caught_at<.87:
		danger=maxf(danger,(.26 if soft else .73)*(1.-smoothstep(.16,.87,t-b.caught_at)))
	for i in 3:
		var chase=threat and i==b.wrong
		var acknowledged=known and i==b.marked
		var showing=(b.phase==S.EXIT and i==b.target) or chase
		windows[i].visible=showing
		var lamp=lamps04[i]
		lamp.light_color=Color("d8a57e" if soft else "f19c71") if chase else Color("ffbf71")
		lamp.light_energy=(.79 if soft else 1.37) if chase else (.07 if not showing else 1.52)
		if i<bay_sconces.size():
			bay_sconces[i].light_color=Color("f29a72" if soft else "ff6c48") if chase else Color("b4f5d2") if acknowledged else Color("ffbe78")
			bay_sconces[i].light_energy=(.85 if soft else 1.45) if chase else (2.25 if acknowledged else .21)
		for k in 3: stair[i][k].visible=chase and k<=last_step
		var sheet=linen[i][0]
		var mat=linen[i][1]
		sheet.visible=not b.rear
		sheet.position=Vector3(S.POINTS[i].x,(S.CLOTH_TOP+S.CLOTH_BOTTOM)*.5,S.CURTAIN_Z)
		var grip=smoothstep(.12,.67,age)*(.66 if soft else 1.) if chase else .0
		mat.set_shader_parameter("clock",t*(.63 if soft else 1.))
		mat.set_shader_parameter("force",grip)
		mat.set_shader_parameter("pattern",1. if acknowledged else 2.)
		mat.set_shader_parameter("reveal",1. if acknowledged else 0.)
		mat.set_shader_parameter("brush",(1.-smoothstep(.13,.80,a.p.distance_to(Vector3(S.POINTS[i].x,0,S.CURTAIN_Z)))) if acknowledged else 0.)
		for limb in sheet.get_children().slice(1): limb.visible=chase and age>.44 and age<S.Pounce.WARNING
		if chase:
			soft_mask.position=sheet.position+Vector3(0,.066,.36)
			soft_mask.rotation.y=0.
	soft_mask.visible=lighting.cotton and threat and (age>.48 and age<S.Pounce.WARNING)
	if lighting.cotton:
		soft_mask.scale=Vector3.ONE*maxf(.01,smoothstep(.40,1.05,age))
		sheet_suit.update(t,.60)
		visitor_suit.update(t,.55)
	pointer.visible=b.phase==S.EXIT
	if pointer.visible:
		pointer.position=Vector3(S.POINTS[b.target].x,4.74,-11.259)
		palm.rotation.z=.15+.24*sin(3.74*age)
	coat.visible=not b.rear and b.victim>=0 and b.wrong>=0
	if coat.visible:
		coat.position=Vector3(S.POINTS[b.wrong].x,4.788,-11.137)
		coat.rotation.z=.07*sin(t*2.41)
		if last_mark!=b.victim:
			last_mark=b.victim
			sleeve_number.text="P%d • 047"%(b.victim+1)
	bell_lamp.light_energy=.19
	ambient.volume_db=move_toward(ambient.volume_db,-47. if threat else -15. if b.phase==S.EXIT else -18.,dt*54.)
	grab_figure.drive(game,b,t,age,soft,dt)
	if grab_figure.face_view.visible and soft: danger=minf(danger,.29)
	return clampf(danger,0.,1.)

# The unclaimed pattern appears twice, never in advance: hanging from the
# returned pocket, then swinging out of the door under the matching address.
# Neither the visitor nor the shirt left by a downed player wears this key.
# The letterbox belongs to one leaf, off the door seam. At normal
# interaction distance the E prompt and the torch both clear its seal.
const MAIL_OFFSET=Vector3(-.68,1.524,-11.092)
var letter_flaps=[]
var keychain
var enamel
var last_key_door=-1
var last_key_age=-1.
var latch_hit=false

func _brass(tool,points,front,back,face,rim):
	# Shallow cut brass and inset enamel. Both sides belong to the same
	# static surface; only the hinge moves during the final crossing.
	var indices=Geometry2D.triangulate_polygon(points)
	for i in indices:
		var pt=points[i]
		tool.set_color(Color(face))
		tool.add_vertex(Vector3(pt.x,pt.y,front))
	for i in points.size():
		var a=points[i-1]
		var b=points[i]
		var v=Vector3(a.x,a.y,front)
		var w=Vector3(b.x,b.y,front)
		var d=Vector3(0,0,back-front)
		tool.set_color(Color(rim))
		for pt in [v,w,w+d,v,w+d,v+d]: tool.add_vertex(pt)

func _key_mesh():
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal=StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo=true
	metal.vertex_color_is_srgb=true
	metal.cull_mode=BaseMaterial3D.CULL_DISABLED
	metal.roughness=.37
	metal.metallic=.16
	s.set_material(metal)
	var cut=PackedVector2Array([
		Vector2(-.048,-.026),Vector2(.048,-.026),Vector2(.091,-.069),Vector2(.091,-.154),
		Vector2(.05,-.195),Vector2(.021,-.195),Vector2(.021,-.261),Vector2(.058,-.261),
		Vector2(.058,-.285),Vector2(.038,-.285),Vector2(.038,-.304),Vector2(.073,-.304),
		Vector2(.073,-.343),Vector2(.019,-.343),Vector2(.008,-.368),Vector2(-.02,-.349),
		Vector2(-.02,-.195),Vector2(-.05,-.195),Vector2(-.091,-.154),Vector2(-.091,-.069)])
	_brass(s,cut,.01,-.012,"ffc363","92511f")
	# Pin runs through the ring back into the pocket or the letter slot.
	var pin=PackedVector2Array()
	for i in 8: pin.append(Vector2(0,-.008)+Vector2(.008,0).rotated(i*PI*.25))
	_brass(s,pin,.015,-.058,"ffce7a","985b2c")
	var inset=PackedVector2Array()
	for i in 8: inset.append(Vector2(0,-.112)+Vector2(.081,0).rotated((i+.5)*PI*.25))
	_brass(s,inset,.014,.01,"7d2017","fbd995")
	s.generate_normals()
	return s.commit()

func _mail():
	for i in 3:
		var hinge=root3(stage,MAIL_OFFSET+Vector3.RIGHT*S.POINTS[i].x)
		var slot=box(hinge,Vector3(0,-.065,-.028),Vector3(.536,.163,.047),"111819",4)
		var lid=root3(hinge,Vector3.ZERO)
		letter_flaps.append(lid)
		var panel=box(lid,Vector3(0,-.067,0),Vector3(.481,.125,.022),"9a7442",4)
		for m in [slot,panel]:
			m.cast_shadow=0
			m.visibility_range_end=7.
	keychain=root3(stage,Vector3.ZERO)
	keychain.name="UnmatchedKey"
	keychain.hide()
	var key=MeshInstance3D.new()
	key.mesh=_key_mesh()
	keychain.add_child(key)
	var hoop=MeshInstance3D.new()
	hoop.mesh=TorusMesh.new()
	hoop.mesh.inner_radius=.018
	hoop.mesh.outer_radius=.026
	hoop.mesh.rings=14
	hoop.mesh.ring_segments=6
	hoop.material_override=material("efb866",4)
	hoop.rotation.x=PI*.5
	hoop.position=Vector3(0,-.014,.008)
	keychain.add_child(hoop)
	enamel=label(keychain,Vector3(0,-.112,.016),"",.00131,"fff0c4",true)
	for part in [key,hoop,enamel]:
		part.cast_shadow=0
		part.visibility_range_end=7.

func _mail_pose(game,b,age,soft):
	var pocket=b.delivered and b.rear and b.round_idx==0
	var final_door=b.phase==S.EXIT and b.delivered and not b.rear
	var door=b.target if final_door else -1
	if door!=last_key_door:
		if last_key_door>=0: letter_flaps[last_key_door].rotation.x=0.
		last_key_door=door
		last_key_age=-1.
		latch_hit=false
	keychain.visible=pocket or final_door
	if not keychain.visible: return
	if enamel.text!=b.spare_mark(): enamel.text=b.spare_mark()
	if pocket:
		# Turn-in carries no separate stamp. Don't start a client-side
		# timer or assume who was holding the jacket before it arrived.
		var coat_at=game.annex.return_coat.position
		keychain.scale=Vector3.ONE*.81
		keychain.position=coat_at+Vector3(.165,-.156,.222)
		keychain.rotation=Vector3(-.074,0.,-.113+.06*sin(3.75*age))
		return
	if age>=1.93 and last_key_age>=1.93: return
	if not latch_hit and age>=.47:
		latch_hit=true
		if last_key_age>=0. and age<.61:
			_play(3,letter_flaps[door].global_position,-23. if soft else -17.,1.89)
	last_key_age=age
	var release=smoothstep(.126,.456,age)
	var lift=smoothstep(0.,.176,age)-smoothstep(.315,.57,age)
	var swing=maxf(0.,age-.405)
	var fall=1.-smoothstep(0.,1.52,swing)
	var flick=sin(14.3*swing)*fall*fall
	var lid=letter_flaps[door]
	lid.rotation.x=-1.29*lift-.067*maxf(0.,flick)
	keychain.visible=age>.126
	keychain.scale=Vector3.ONE
	keychain.position=lid.get_parent().position+Vector3(0,-.072-.046*release,.039)
	keychain.rotation=Vector3(1.54*(1.-release)-.23*maxf(0.,flick),.286*flick,-.12+(.19 if soft else .4)*sin(8.7*swing+.5)*fall)
