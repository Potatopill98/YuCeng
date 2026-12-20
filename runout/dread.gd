extends Node3D
# Only the original 047 can catch a player. The moving shadows are projections.
const CROSSINGS=[41.,94.,153.,202.,261.,334.,408.,468.,512.,578.,630.,724.]
const TINT=["c8d0ca","b8c4bc","d09a68","78b2c4","c4885c","5e8ab8","e8d888","88a8cc"]
const Rules=preload("res://runout/service.gd")
const NightmareActors=preload("res://runout/breach/nightmare_actors.gd")
var stage
var nightmare:=NightmareActors.new()
var pursuer_rig:Dictionary={}
var relay
var last_drop=-1
var last_clock=-1.
var alarm_level=0.
var light_pool=[]
var backlight
var cast
var dummy
var in_case
var shade
var spec
var rain
var shadow_life=-3.
var shadow_index=-1
var epoch=-2.
var hit={}
var music
var score:=preload("res://runout/lockdown.gd").new()
var cue
var valve

func bulb():
	var lamp=OmniLight3D.new()
	lamp.omni_range=8.6
	lamp.omni_attenuation=1.24
	lamp.shadow_bias=.045
	lamp.shadow_normal_bias=1.23
	lamp.light_specular=.59
	add_child(lamp)
	return lamp

func build(s):
	stage=s
	var art=s.art_pass
	var plush=preload("res://office/cotton.gd").new()
	dummy=plush.sample(s.hunter,3)
	dummy.scale=Vector3.ONE*2.1
	in_case=plush.sample(self,3)
	in_case.position=s.subject.position+Vector3.UP*1.89
	in_case.rotation.y=.678
	in_case.scale=Vector3.ONE*1.48
	dummy.hide()
	in_case.hide()
	var height=art.runner.mesh.get_aabb().size.y
	art.runner.scale=Vector3(3.66,3.53,3.66)/height
	art.runner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	art.runner.material_override.set_shader_parameter("pursuer",1.)
	shade=art.fixed(self,"Afterimage",art.Echo,art.coat(1.))
	shade.material_override.set_shader_parameter("amount",1.)
	shade.scale=Vector3.ONE*3.14/shade.mesh.get_aabb().size.y
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	shade.hide()
	cast=plush.sample(self,0)
	cast.scale=Vector3.ONE*1.61
	cast.hide()
	spec=bulb()
	spec.omni_range=6.25
	backlight=bulb()
	for i in 7: light_pool.append(bulb())
	stage.env.tonemap_mode=Environment.TONE_MAPPER_ACES
	stage.env.tonemap_white=6.0
	stage.env.ssao_enabled=true
	stage.env.ssao_radius=1.35
	stage.env.ssao_intensity=2.35
	stage.env.ssao_power=1.6
	stage.env.fog_density=.028
	stage.env.fog_light_energy=.48
	stage.env.volumetric_fog_enabled=true
	stage.env.volumetric_fog_density=.046
	stage.env.volumetric_fog_anisotropy=.68
	stage.env.volumetric_fog_length=42.0
	stage.env.volumetric_fog_albedo=Color("7a5856")
	stage.env.volumetric_fog_emission=Color("0e0404")
	stage.env.glow_enabled=true
	stage.env.glow_intensity=.68
	stage.env.glow_strength=.82
	stage.env.glow_bloom=.045
	stage.env.glow_hdr_threshold=.88
	stage.env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	make_rain()
	build_clamps()
	pursuer_rig=nightmare.make_nightmare_stalker(s.hunter,3.25,true)
	pursuer_rig.root.position=Vector3(0.,0.,0.35)
	make_jet()
	add_child(score)
	score.build(s)
	var sound=s.audio_pass
	if not sound.disabled:
		score_init(sound)
		relay=AudioStreamPlayer.new()
		relay.stream=preload("res://audio/assets/brownout.ogg")
		sound.add_child(relay)
		music=score.parts[0]
		cue=sound.point("Crossing",9.,23.,-9.)
		valve=sound.point("Pressure",8.,22.,-10.)
		sound.get_clip("screed")
		sound.get_clip("ram")

func make_rain():
	rain=GPUParticles3D.new()
	rain.amount=2280
	rain.lifetime=.83
	rain.preprocess=.8
	rain.visibility_aabb=AABB(Vector3(-13,-9,-13),Vector3(26,18,26))
	var p=ParticleProcessMaterial.new()
	p.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(10.,1.,10.)
	p.direction=Vector3(.12,-1.,.02)
	p.spread=3.
	p.initial_velocity_min=11.
	p.initial_velocity_max=15.
	rain.process_material=p
	var streak=BoxMesh.new()
	streak.size=Vector3(.005,.26,.005)
	streak.material=stage.mat("rain-threads","66869f",.5)
	rain.draw_pass_1=streak
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting=false
	add_child(rain)

func once(d,at,metal,rate,soft):
	if hit.has(d): return
	hit[d]=true
	var bus=stage.audio_pass
	if not music or bus.disabled or stage.lighting.cotton or stage.sound_paused: return
	bus.one(valve if metal else cue,bus.bank.ram if metal else bus.bank.screed,at,
		(-14. if metal else -12.)-(7. if soft else 0.),rate)

# Results stop normal camera updates. Keep the release tail independent.
func _process(dt):
	if stage.state in [Rules.WON,Rules.LOST]:
		for i in stems.size(): bed(i,-65.,dt)
	if music and not stage.sound_paused and (stage.state in [Rules.WON,Rules.LOST] or stage.lighting.cotton):
		fade_out(dt)

func fade_out(dt):
	score.fade(dt)

func tick(g,b,a,dt):
	var art=stage.art_pass
	var t=g.game.time_passed
	var path=stage.track
	var here=path.nearest(a.p)
	var band=path.band(here.x)
	var plush=stage.lighting.cotton
	var soft=stage.lighting.reduced or plush
	var run=b.phase==Rules.FLEE and b.in_party(a) and not b.finished(a)
	animate_clamps(stage.timer,plush)
	vent(here.x,run and here.z>=0.,soft)
	var alive=stage.hunter.visible
	var gap=a.p.distance_to(b.hunter) if alive else 70.
	var fear=1.-smoothstep(2.,17.,gap)
	var light=stage.lighting.brightness
	if epoch!=b.opened:
		epoch=b.opened
		hit.clear()
		shadow_index=-1
		shadow_life=-3.
		if music:
			music.stop()
			for p in stems: p.stop()
			cue.stop()
			valve.stop()
			music.volume_db=-60.
	if not stage.sound_paused:
		score.mix(dt,b,t,here.x,run,soft,plush,fear)
	if run and here.z>=0.:
		for d in stage.plant.ram_stations()+stage.plant.LIFT:
			if d-here.x<8.3 and d-here.x>6.:
				once(d,path.at(d)+Vector3.UP*1.7,true,.83+.04*(d%8),soft)
		for i in CROSSINGS.size():
			# Don't cover the signed live wall event with a duplicate fake threat.
			if (stage.use_fold_span and CROSSINGS[i]==334.) or (stage.use_return_case and CROSSINGS[i]==408.): continue
			var dist=CROSSINGS[i]-here.x
			if i<=shadow_index or dist>14. or dist<8.: continue
			shadow_index=i
			shadow_life=t
			once(-i-1,path.at(CROSSINGS[i])+Vector3.UP*1.67,false,.86+i*.047,soft)
	if alive and run and stage.timer<2.1:
		once(-100,b.hunter+Vector3.UP*2.23,false,.715,soft)
	var u=(t-shadow_life)/1.21
	var showing=run and u>=0. and u<1. and shadow_index>=0
	shade.visible=showing and not plush
	cast.visible=showing and plush
	if showing:
		var tr=stage.plant.place(CROSSINGS[shadow_index])
		var dir=1. if shadow_index%2 else -1.
		var x=dir*lerpf(-3.26,3.26,smoothstep(.03,1.,u))
		shade.position=tr*Vector3(x,.013,0)
		shade.rotation.y=tr.basis.get_euler().y+dir*1.11
		shade.rotation.z=-dir*.24
		shade.material_override.set_shader_parameter("stride",u*19.)
		cast.position=shade.position+Vector3.UP*(1.+.14*absf(sin(u*10.)))
		cast.rotation.y=shade.rotation.y
	dummy.visible=plush
	dummy.position.y=1.31+.093*absf(sin(stage.timer*6.2))
	dummy.rotation.z=.087*sin(stage.timer*6.2)
	in_case.visible=plush and stage.timer<.307
	var inside=here.x<685.
	var low=inside and not soft
	var flicker=power_drop(t,low,run)
	alarm_level=warning(t,run,soft,plush)
	var blackout:float=stage.choreography.blackout_power if stage.choreography and not soft else 0.
	var surge=0.
	if low:
		surge=.77+.14*flicker+blackout*.18
		if showing: surge+=.055*sin(PI*u)
	surge=clampf(surge,0.,1.)
	for mat in art.lights: mat.set_shader_parameter("power_loss",surge)
	stage.plant.grain.set_shader_parameter("loss",surge)
	stage.plant.grain.set_shader_parameter("pilot",alarm_level)
	stage.plant.grain.set_shader_parameter("plush",1. if plush else 0.)
	stage.pbr.set_environment(surge,plush)
	if not pursuer_rig.is_empty():
		pursuer_rig.root.visible=alive and not plush
		if pursuer_rig.root.visible:
			nightmare.animate_stalker(pursuer_rig,stage.timer,1.6)
	# Photorealistic horror lighting: ACES filmic contrast, real SSAO + Forward+ Volumetric Fog,
	# deep pitch-black shadows pierced by flashlight beam, crimson hospital strobes & buzzing Level 0 yellow!
	var lab=1.-smoothstep(676.,690.,here.x) if not soft else 0.
	stage.env.tonemap_exposure=lerpf(1.06,1.025-blackout*.15,lab)
	var fill=.82 if plush else .56 if soft else .28-.06*fear
	var flash:float=stage.choreography.lightning if stage.choreography and not soft else 0.
	var dark_mul:float=lerpf(1.,.43,blackout)
	stage.env.ambient_light_energy=light*(lerpf(fill,(.216-.024*fear-.018*flicker)*dark_mul,lab)+flash*.62)
	stage.env.ambient_light_color=Color("fff0df" if plush else "d6ecff" if flash>.15 else "b8aa6e" if band==6 else "687a8c" if blackout>.4 else "988886")
	var zone_fog=["180707","140709","1a0f0a","0a141c","1a110c","04070c","2c2612","080f18"][band]
	stage.env.fog_light_color=Color("516569" if plush else zone_fog)
	stage.env.ssao_enabled=g.quality>0 and not plush
	stage.env.volumetric_fog_enabled=g.quality>0 and not plush
	if stage.env.volumetric_fog_enabled:
		var vfog_albedo=["883834","783034","7c543c","4c6878","785844","303c4a","b8aa64","485e74"][band]
		var vfog_emit=["180303","140304","0c0402","04090e","0c0503","010204","141004","02050a"][band]
		stage.env.volumetric_fog_albedo=Color(vfog_albedo)
		stage.env.volumetric_fog_emission=Color(vfog_emit).lerp(Color("4c6888"),flash*.8)
		stage.env.volumetric_fog_density=lerpf(.042,.072,blackout)+(.012 if band==6 else 0.)+(.014 if band==7 else 0.)
	stage.env.glow_enabled=g.quality>0
	if stage.real_world:
		var shock_v:float=stage.choreography.shock_lens if stage.choreography else 0.
		var pulse_v:float=fear*alarm_level if run else 0.
		var lens_on:bool=(not soft) and (not g.paused) and g.mode>=0 and (b.phase in [Rules.WAIT,Rules.FLEE,Rules.LOST])
		stage.real_world.update_env(surge,plush,fear,shock_v,blackout,pulse_v,lens_on)
	weather(t,here.x,run,soft,plush,dt,fear)
	rain.visible=here.x>679.
	if rain.emitting!=rain.visible: rain.emitting=rain.visible
	if rain.visible: rain.position=a.p+Vector3.UP*7.
	spec.visible=alive or b.phase==Rules.WAIT or here.x<12.
	spec.position=(stage.hunter.position if alive else stage.subject.position)+Vector3(.53,2.37,1.09)
	spec.light_color=Color("ffd5ac" if plush else "e8180c" if run else "88d8cc")
	spec.light_energy=(4.2 if alive else .68 if low else 1.32)*light
	backlight.visible=showing
	if showing:
		backlight.position=path.at(CROSSINGS[shadow_index]+1.77)+Vector3.UP*1.98
		backlight.light_color=Color("ffd59b" if plush else "d6c8b0")
		backlight.light_energy=(1.8 if soft else 2.8 if low else 4.6)*sin(u*PI)*light
		backlight.shadow_enabled=g.quality>0
	var index=floori(here.x/8.)
	for j in light_pool.size():
		var k=index-2+j
		var d=k*8.+4.
		var lamp=light_pool[posmod(k,light_pool.size())]
		lamp.visible=d>=0. and d<760. and (g.quality>0 or j<5)
		if not lamp.visible: continue
		var tr=stage.plant.place(d)
		var lband=path.band(d)
		lamp.position=tr*Vector3(1.08 if k%2 else -1.08,2.92 if lband==6 else 3.05,0.)
		lamp.shadow_enabled=g.quality==2 and (j==3 or j==4)
		if d<685. and not soft:
			# Photorealistic 8-zone horror lighting:
			# 0-1 Escape-the-Backrooms Level ! blood-crimson hospital strobes + cold dead fluorescents
			# 2   Crimson structural collapse    3 Open abyssal chasm    4 Dim industrial/silence
			# 5   Pitch-black Level 3 blackout   6 Warped Level 0 buzzing yellow fluorescent nightmare!
			var zone_tint:Color=Color("d91a10")
			if lband==0: zone_tint=Color("d4dcd4") if k%3==0 else Color("e0160c")
			elif lband==1: zone_tint=Color("c8d4cc") if k%4==0 else Color("e6160c")
			elif lband==2: zone_tint=Color("d65a20") if k%2==0 else Color("d8180e")
			elif lband==3: zone_tint=Color("5898b8") if k%3!=2 else Color("d61c10")
			elif lband==4: zone_tint=Color("c45e28") if k%3!=0 else Color("b08a56")
			elif lband==5: zone_tint=Color("6cb8ff") if k%3==0 else Color("e0180c")
			elif lband==6: zone_tint=Color("e8d97c") if k%3!=2 else Color("e0140a")
			var quiet_bay:float=1.-smoothstep(1.5,5.5,absf(d-414.8))
			var cutoff:float=1.-smoothstep(.3,5.2,absf(d-200.)) if b.released>=0. else 0.
			var wave:float=1.-smoothstep(1.1,10.5,absf(d-b.chase-6.)) if run else 0.
			var swallowed:float=smoothstep(b.chase+1.5,b.chase-3.5,d) if run and b.chase>8. else 0.
			lamp.light_color=zone_tint.lerp(Color("e61008"),wave*.88).lerp(Color("7ac8b0"),cutoff).lerp(Color("d6c096"),quiet_bay*.85)
			lamp.omni_range=10.5 if lband in [1,3,6] else 8.8
			# Erratic realistic fluorescent flicker in Hospital (0-1) & Warped Backrooms Level 0 (6)!
			var fluor_buzz:float=1.0
			if lband in [0,1,6] and k%2==0:
				var hz:float=sin(t*29.0+float(k)*4.1)*cos(t*13.7+float(k)*1.9)
				fluor_buzz=0.18 if hz>0.62 else 1.0
			var pulse_mul:float=.34+alarm_level*(.62 if lband==3 and k%3!=2 else 1.24 if lband<=1 else 1.0)
			var base_e:float=(.42+3.75*pulse_mul)*fluor_buzz+wave*2.6+cutoff*1.35+quiet_bay*.85
			if lband==6:
				# Buzzing yellow Backrooms Level 0 fluorescent glare interrupted by crimson fractures
				base_e=(2.65*fluor_buzz if k%3!=2 else .35+3.4*alarm_level)+wave*2.2
			if lband==5 and blackout>.15:
				# Pitch-black Substation: dead fixtures with violent erratic electric arc sputters!
				var arc_sputter:float=smoothstep(.84,.98,sin(t*21.+float(k)*3.7)*cos(t*8.3+float(k))) if k%2==0 else 0.
				base_e=lerpf(base_e,.19+arc_sputter*4.4+wave*2.8,blackout)
			# Blue-green bounce on alternating fixtures keeps obstacle silhouettes readable.
			var bounce:float=.24 if k%3==1 else .086
			lamp.light_color=lamp.light_color.lerp(Color("bad3cd"),bounce*(1.-blackout*.74))
			lamp.light_energy=light*base_e*lerpf(1.,.12,swallowed)
		else:
			var alarm=run and not plush and (d<=b.chase+10. or k%4==2)
			var base_c=Color("ffddaf" if plush else "e02a1a" if alarm else TINT[lband])
			lamp.light_color=base_c.lerp(Color("d6eeff"),flash*.85)
			lamp.omni_range=11.0 if d>=685. else 9.0
			lamp.light_energy=light*((3.25 if alarm else 1.85)*(1. if d>14. else .56)+flash*5.2)

# The same host timestamp drives every warning lens and its pool on the floor.
func warning(t,run,soft,plush):
	if plush: return .12
	if soft: return .29
	var phase=fposmod(t,1.2)
	var pulse=smoothstep(.012,.22,phase)*(1.-smoothstep(.29,.79,phase))
	return pulse*(1. if run else .42)

func power_drop(t,active,run):
	var cycle=floori(t/4.85)
	var age=fposmod(t,4.85)-2.99
	var continuous=last_clock>=0. and t>=last_clock and t-last_clock<.6
	if t<last_clock-.5: last_drop=-1
	last_clock=t
	if not active:
		if relay and relay.playing: relay.stop()
		return 0.
	if continuous and relay and age>=0. and age<.32 and cycle!=last_drop:
		last_drop=cycle
		relay.volume_db=-15. if run else -19.
		relay.pitch_scale=1.06 if cycle%2 else .87
		relay.play()
	return smoothstep(0.,.12,age)*(1.-smoothstep(.31,.83,age))

# 047 still wears the inspection suit. The broken clamps now travel with it.
var harness
var mandible
var hooks=[]
var jet
func taper(parent,a,b,r1,r2,mat):
	var tube=CylinderMesh.new()
	tube.radial_segments=8
	tube.rings=1
	tube.top_radius=r2
	tube.bottom_radius=r1
	tube.height=a.distance_to(b)
	var part=MeshInstance3D.new()
	part.mesh=tube
	part.position=(a+b)*.5
	part.basis=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	part.material_override=mat
	parent.add_child(part)
	return part

func build_clamps():
	var tar=stage.mat("gash","171113")
	var wire=stage.mat("bruised","512724")
	var pale=stage.mat("bone","b9926f",.25)
	var spark=stage.mat("filament","ff4a29",1.58)
	harness=Node3D.new()
	stage.hunter.add_child(harness)
	mandible=Node3D.new()
	harness.add_child(mandible)
	mandible.position=Vector3(0,3.104,.837)
	var mask=MeshInstance3D.new()
	mask.mesh=SphereMesh.new()
	mask.scale=Vector3(.52,.63,.319)
	mask.material_override=tar
	mandible.add_child(mask)
	for s in [-1.,1.]:
		for i in 6:
			var x=s*(.015+.033*i)
			var dz=.185-.044*i/5.
			var span=.115-.011*i
			taper(mandible,Vector3(x,.04+span,dz),Vector3(x,.022*(i%3),dz+.022),.014,.001,pale)
			taper(mandible,Vector3(x,-.1-span,dz-.016),Vector3(x,-.024*(i%4),dz+.013),.016,.002,pale)
		taper(mandible,Vector3(.014*s,.184,.182),Vector3(.19*s,.147,.14),.02,.004,spark)
		for row in 2:
			var pivot=Node3D.new()
			harness.add_child(pivot)
			pivot.position=Vector3(.29*s,2.13+.32*row,-.14)
			hooks.append([pivot,s,row])
			var elbow=Vector3((.86-.18*row)*s,.26+.45*row,-.22)
			var claw=elbow+Vector3(.23*s,-1.36+.63*row,.54+.31*row)
			taper(pivot,Vector3.ZERO,elbow,.123,.063,tar)
			taper(pivot,elbow,claw,.07,.042,wire)
			taper(pivot,elbow*.92,elbow*1.07,.092,.089,pale)
			for j in 3:
				var tip=claw+Vector3(s*(j-.64)*.125,-.37-.137*(j%2),.21)
				taper(pivot,claw,tip,.04,.018,tar)
				taper(pivot,tip,tip+Vector3(-s*.087,-.104,.09),.018,.001,pale)
			for j in range(1,6):
				var at=elbow.lerp(claw,j*.16)
				taper(pivot,at,at+Vector3(-s*.084,.16,.043),.026,.002,pale if j%3 else spark)
		for i in 5:
			var root=Vector3(.38*s,2.41-.118*i,.132)
			var mid=root+Vector3(-s*.132,-.17,.25)
			taper(harness,root,mid,.044,.034,wire)
			taper(harness,mid,mid+Vector3(-.14*s,-.045,.042),.037,.007,pale)

func animate_clamps(t,plush):
	harness.visible=not plush
	if not stage.hunter.visible or plush: return
	mandible.rotation.x=0.
	mandible.rotation.z=.2+.21*sin(t*5.7)
	mandible.position.x=.048*sin(t*6.2)
	for h in hooks:
		var v=t*6.206+h[1]*1.57+3.*h[2]
		h[0].rotation.x=.36*sin(v)
		h[0].rotation.z=h[1]*(.147*cos(v)-.16)
		h[0].rotation.y=h[1]*(-.29-.18*sin(v))

func make_jet():
	jet=GPUParticles3D.new()
	jet.amount=68
	jet.lifetime=.77
	jet.visibility_aabb=AABB(Vector3(-5,-3,-5),Vector3(10,8,10))
	var p=ParticleProcessMaterial.new()
	p.direction=Vector3(.94,.23,0)
	p.spread=17.
	p.gravity=Vector3(0,2,0)
	p.initial_velocity_min=2.3
	p.initial_velocity_max=5.1
	p.scale_min=.48
	p.scale_max=1.22
	var ramp=GradientTexture1D.new()
	ramp.gradient=Gradient.new()
	ramp.gradient.colors=PackedColorArray([Color(.77,.96,1,.22),Color(.63,.89,.9,0.)])
	p.color_ramp=ramp
	jet.process_material=p
	var mist=QuadMesh.new()
	mist.size=Vector2(.82,.82)
	var m=StandardMaterial3D.new()
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo=true
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var fuzz=GradientTexture2D.new()
	fuzz.fill=GradientTexture2D.FILL_RADIAL
	fuzz.fill_from=Vector2(.5,.5)
	fuzz.fill_to=Vector2(1.,.5)
	fuzz.gradient=Gradient.new()
	fuzz.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	m.albedo_texture=fuzz
	mist.material=m
	jet.draw_pass_1=mist
	jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jet.emitting=false
	add_child(jet)

func vent(pos,run,soft):
	var firing=false
	if run:
		for d in [22,108,183,278,438,542,660]:
			if d-pos>9. or d-pos<1.: continue
			jet.transform=stage.plant.place(d)*Transform3D(Basis.IDENTITY,Vector3(-1.69,.68,0.))
			firing=true
			once(500+d,jet.position,true,1.44,soft)
			break
	if jet.emitting!=firing: jet.emitting=firing

# Recorded music and procedural weather share pause / stop ownership with
# BreachSound. Here the cached streams survive a fresh breach in the same room.
var stems=[]
func score_init(bus):
	for id in ["anxiety","reaction","squall"]:
		var p=AudioStreamPlayer.new()
		p.name=id.capitalize()
		p.stream=load("res://audio/assets/"+id+".ogg").duplicate()
		p.stream.loop=true
		p.volume_db=-65.
		bus.add_child(p)
		stems.append(p)

func bed(index,db,dt):
	if stems.is_empty() or stage.sound_paused: return
	var p=stems[index]
	if p.stream==null: return
	if db> -60. and not p.playing: p.play()
	p.volume_db=move_toward(p.volume_db,db,dt*(26. if db>p.volume_db else 40.))
	if db<=-60. and p.volume_db<=-60. and p.playing: p.stop()

func weather(t,d,run,soft,plush,dt,fear):
	var outside=smoothstep(630.,694.,d)
	var wind=.5+.5*sin(t*1.23)+.18*sin(t*2.66)
	var gust=.5+.5*sin(t*2.81)
	var drop=5. if soft else 0.
	var anxiety=stage.state==Rules.WAIT or (run and stage.timer<4.)
	bed(0,-19.-drop if anxiety and not plush else -65.,dt)
	bed(1,-26.-drop if run and not plush and stage.timer>.83 and stage.timer<3.7 else -65.,dt)
	bed(2,-35.+outside*(20.+wind*2.2)-drop if d>605. else -65.,dt)
	if d>668.:
		rain.process_material.direction=Vector3(.18+.44*wind,-1.,.10+gust*.20)
		rain.process_material.gravity=Vector3(wind*6.5,-9.8,-3.2)
		rain.draw_pass_1.size=Vector3(.007,.34+.13*gust,.007)
		rain.rotation.z=.18+.30*wind
	stage.env.background_color=Color("0e161d")
	var blackout_fog:float=.014 if (d>=475. and d<595. and not soft) else (.010 if d>=595. and d<685. and not soft else 0.)
	stage.env.fog_density=.028 if plush else .036+blackout_fog+.014*outside
	if not plush: stage.env.ambient_light_energy*=.94 if soft else .78
	stage.env.fog_light_energy=lerpf(.68 if soft else .42,.72+.20*wind,outside)

