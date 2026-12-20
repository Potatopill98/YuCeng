extends "res://interior.gd"

const R=preload("res://bath/ritual.gd")
const TEAL="1c534d"
const IRON="26302d"
const PORCELAIN="e1dfc5"
const RUST="854a30"
const WOOD="915f3c"
const CORD="ba3521"
const LEMON="ffe0a1"
const ICE="adffea"
const HEIGHT=3.68
var lighting=preload("res://office/lighting.gd").new()
var reflection=preload("res://bath/reflection.gd").new()
var tile=ShaderMaterial.new()
var paving=ShaderMaterial.new()
var fog=ShaderMaterial.new()
var handles=[]
var frames=[]
var stalls=[]
var cuts=[]
var signals=[]
var bulbs=[]
var cabinet
var ticket
var locker_story=preload("res://bath/locker_story.gd").new()
var passage
var previous=-1
var steam_sound
var rubbing
var breathing
var last_attack=-10.
var last_pressure=0.
var next_drip=0.
var rng=RandomNumberGenerator.new()

func build(source):
	rng.seed=2357047
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("09191a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a4c1bd")
	env.ambient_light_energy=.066
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.42
	env.glow_hdr_threshold=1.05
	env.ssao_radius=.83
	env.ssao_intensity=3.45
	env.ssao_light_affect=.88
	env.adjustment_enabled=true
	env.adjustment_contrast=1.103
	env.adjustment_saturation=.79
	env.fog_enabled=true
	env.fog_density=.052
	env.fog_light_color=Color("93b8b3")
	env.fog_light_energy=.097
	for finish in [tile,paving]:
		finish.shader=preload("res://bath/tiles.gdshader")
		finish.set_shader_parameter("grain",grain)
	paving.set_shader_parameter("floor_tile",true)
	fog.shader=preload("res://bath/mist.gdshader")
	fog.set_shader_parameter("grain",grain)
	stage=root3(self,Vector3.ZERO)
	stage.name="PublicBath"
	var ground=box(stage,Vector3(0,-.08,2.25),Vector3(24,.16,25.5),IRON,0,true)
	ground.material_override=paving
	box(stage,Vector3(0,HEIGHT+.08,2.25),Vector3(24,.16,25.5),"999585")
	for x in [-12,12]: wall(x,2.25,.24,25.5)
	for z in [-10.45,15]: wall(0,z,24,.24)
	for x in [-9,-3,3,9]:
		for z in [-5.2,1.1,8.]:
			wall(x,z,.65,.65)
			box(stage,Vector3(x,3.47,z),Vector3(.98,.42,.98),"9e9a83")
			if z<2:
				for h in [.19,1.37,2.3]:
					box(stage,Vector3(x+.386,h,z),Vector3(.18,.048,.105),IRON)
				beam(stage,Vector3(x+.44,0,z),Vector3(x+.44,3.64,z),.038,"896347")
	for s in [-1,1]:
		showers(s)
		change_room(s)
	for i in 3:
		washstand(i)
		stall(i)
	ceiling()
	corridor()
	batch_static()
	sound("air",null,-23.,true)
	sound("drip",Vector3(-8,.45,-4),-11.,true)
	sound("drip",Vector3(8,.45,2),-14.,true).pitch_scale=.73
	sound("ballast",Vector3(0,2.78,-8.),-19.,true)
	sound("bath_flow",Vector3(9.6,1.8,-3),-11.,true)
	sound("bath_flow",Vector3(-9.6,1.8,-3),-16.,true).pitch_scale=.72
	steam_sound=sound("bath_steam",null,-65.,true)
	rubbing=sound("bath_wipe",null,-65.,true)
	breathing=sound("bath_whisper",null,-65.,true)
	reflection.build(self)

func wall(x,z,w,d,h=HEIGHT):
	var b=box(stage,Vector3(x,h*.5,z),Vector3(w,h,d),PORCELAIN,0,true)
	b.material_override=tile
	return b

func pipe(p,x,y,z,x2,y2,z2,r=.031,c="7c8476"):
	beam(p,Vector3(x,y,z),Vector3(x2,y2,z2),r,c,4)

func board(x,y,z,w,s,angle=0.,col=TEAL):
	var p=root3(stage,Vector3(x,y,z),angle)
	box(p,Vector3.ZERO,Vector3(w,.48,.085),col)
	for side in [-1,1]:
		box(p,Vector3(0,.208*side,.046),Vector3(w-.06,.014,.011),PORCELAIN)
		box(p,Vector3((w*.5-.034)*side,0,.046),Vector3(.014,.417,.011),PORCELAIN)
	label(p,Vector3(0,0,.051),s,minf(.0031,w/(s.length()*88.)),PORCELAIN,true)
	return p

func vapor(x,y,z,size):
	var m=MeshInstance3D.new()
	stage.add_child(m)
	m.mesh=QuadMesh.new()
	m.mesh.size=size
	m.material_override=fog
	m.position=Vector3(x,y,z)
	m.cast_shadow=0

func ceiling():
	for z in [-8,-2,4,10]:
		box(stage,Vector3(0,3.5,z+1.68),Vector3(24,.36,.31),"706f60")
		for x in [-6,0,6]:
			var fixture=root3(stage,Vector3(x,3.16,z))
			box(fixture,Vector3.ZERO,Vector3(1.76,.103,.296),IRON)
			var active=not (x==-6 and z==4 or x==6 and z==-2)
			for s in [-1,1]:
				box(fixture,Vector3(.71*s,.26,0),Vector3(.021,.51,.023),IRON)
				box(fixture,Vector3(0,-.066,.068*s),Vector3(1.61,.045,.054),"dcfbef" if active else "66644b",-1,false,2.9 if active else 0.)
			if active:
				var bulb=light(stage,Vector3(x,2.88,z),"bdf3e5" if z<4 else "ffce8f",1.01,6.24)
				bulb.omni_attenuation=1.13
				bulbs.append(bulb)
	for x in [-10.5,-3.65,3.65,10.5]:
		for i in 3:
			pipe(stage,x+i*.178,3.044,-10.33,x+i*.178,3.044,14.84,.067 if i==0 else .039,["6d5039","606f67","a87a56"][i])
		for z in range(-10,15,3):
			box(stage,Vector3(x+.18,2.955,z),Vector3(.71,.046,.092),IRON)
			for s in [-1,1]:
				box(stage,Vector3(x+.18+s*.295,3.27,z),Vector3(.032,.62,.03),IRON)
			pipe(stage,x,3.044,z-.09,x,3.044,z+.09,.087,IRON)
	for z in [-9.78,3.13,13.95]:
		pipe(stage,-11.87,2.92,z,11.87,2.92,z,.062,"82563a")
		for x in range(-10,11,2):
			pipe(stage,x,2.92,z,x,3.66,z,.017,IRON)
	for s in [-1,1]:
		for z in [-7,-2,3,8]:
			var window=root3(stage,Vector3(11.82*s,2.61,z),-s*PI*.5)
			box(window,Vector3.ZERO,Vector3(3.18,1.32,.08),IRON)
			for i in 4:
				for j in 2:
					box(window,Vector3(-1.16+.776*i,-.301+.612*j,.05),Vector3(.741,.562,.02),"6aadae" if z<5 else "815e42",-1,false,.37 if i%3 else .23)
			box(window,Vector3(0,-.68,.088),Vector3(3.34,.089,.21),PORCELAIN)
			light(stage,Vector3(s*11.34,2.23,z),"7ecfe0",.53,4.3)

func showers(s):
	for i in 5:
		var z=-7.75+i*2.51
		var p=root3(stage,Vector3(11.71*s,0,z),-s*PI/2)
		for x in [-.43,.43]:
			pipe(p,x,.16,.03,x,2.36,.03)
			pipe(p,x,2.36,.03,x,2.36,.49)
			pipe(p,x,2.36,.49,x,2.19,.49)
			pipe(p,x,2.19,.49,x,2.123,.49,.106)
			pipe(p,x,1.12,.036,x,1.12,.17,.051)
			box(p,Vector3(x,1.12,.183),Vector3(.238,.035,.037),CORD if x<0 else TEAL)
			if i==2 and x<0:
				for j in 11:
					var dx=rng.randf_range(-.06,.06)
					var dz=rng.randf_range(-.06,.06)
					pipe(p,x+dx,2.14,.49+dz,x+dx*2,0.,.49+dz*2,.0023,"709297")
		pipe(p,-1.26,.22,.031,1.26,.22,.031,.044)
		if i<4:
			wall(10.69*s,z+1.25,2.48,.137,1.87)
			box(stage,Vector3(10.69*s,1.89,z+1.25),Vector3(2.52,.049,.161),TEAL)
		vapor(s*10.19,1.1,z,Vector2(3.7,3.65))
		if i%2==0: basin(p,Vector3(.48,.015,1.36),"b79e6f" if i else "e7e0c6")
	for i in 3:
		var z=-5.8+i*3.
		var p=root3(stage,Vector3(s*8.16,0,z))
		box(p,Vector3(0,.005,0),Vector3(.189,.009,3.),IRON)
		for j in 25:
			box(p,Vector3(0,.011,-1.45+j*.12),Vector3(.164,.008,.028),BLACK)
	for z in [-4.6,1.85]:
		var ring=root3(stage,Vector3(s*8.8,1.31,z))
		towel(ring,0,0,0,"b2b295" if z<0 else "935b3c")

func basin(p,at,color):
	var root=root3(p,at)
	pipe(root,0,0,0,0,.117,0,.182,color)
	pipe(root,0,.117,0,0,.142,0,.207,TEAL)
	pipe(root,0,.142,0,0,.145,0,.189,"485957")

func towel(p,x,y,z,col):
	var hook=root3(p,Vector3(x,y,z))
	pipe(hook,-.32,.34,0,.32,.34,0,.017)
	for j in 7:
		box(hook,Vector3((j-3)*.054,.02*sin(j),.009*cos(j*1.7)),Vector3(.056,.718,.049),col)
	for y0 in [-.247,-.295]: box(hook,Vector3(0,y0,.035),Vector3(.382,.014,.018),"d2ccae")

# A single porcelain surface rolls from the square counter into the bowl.
func sink(p,k):
	var surf=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector2(.01,.707),Vector2(.24,.714),Vector2(.61,.731),Vector2(.81,.761),Vector2(.875,.823),Vector2(.9,.864),Vector2(.931,.876),Vector2(.986,.876),Vector2(1.,.855),Vector2(2.,.855)]
	var rings=[]
	for j in profile.size():
		var row=[]
		for i in 65:
			var a=TAU*i/64.
			var ray=Vector2(cos(a)*.402,sin(a)*.253)
			var uv=ray*profile[j].x
			if j==profile.size()-1:
				uv=ray/maxf(absf(ray.x)/.71,absf(ray.y)/(.367 if ray.y>0. else .55))
			row.append(Vector3(uv.x,profile[j].y,uv.y))
		rings.append(row)
	for j in range(1,rings.size()):
		for i in 64:
			var a=rings[j-1][i]
			var b=rings[j-1][i+1]
			var c=rings[j][i+1]
			var d=rings[j][i]
			for v in [a,d,b,b,d,c]: surf.add_vertex(v)
	surf.generate_normals()
	surf.index()
	var enamel=MeshInstance3D.new()
	p.add_child(enamel)
	enamel.mesh=surf.commit()
	enamel.material_override=material(PORCELAIN,0)
	enamel.position=Vector3(k,0,.643)
	pipe(p,k,.705,.643,k,.717,.643,.046,STEEL)
	for i in 7:
		var a=i*TAU/7
		var x=k+.027*cos(a)
		var z=.643+.027*sin(a)
		pipe(p,x,.716,z,x,.718,z,.007,BLACK)

var rope_cards=[]

func washstand(i):
	var x=R.MIRRORS[i].x
	var p=root3(stage,Vector3(x,0,-10.28))
	box(p,Vector3(0,1.706,.18),Vector3(4.32,1.642,.128),IRON)
	for s in [-1,1]:
		box(p,Vector3(0,1.69+.776*s,.272),Vector3(4.27,.048,.057),STEEL,4)
		box(p,Vector3(2.08*s,1.69,.272),Vector3(.049,1.54,.061),STEEL,4)
	hit(p,Vector3(0,.765,.548),Vector3(4.42,.18,.908))
	box(p,Vector3(0,.765,.991),Vector3(4.42,.18,.048),PORCELAIN)
	box(p,Vector3(0,.685,.548),Vector3(4.42,.033,.908),TEAL)
	for side in [-1,1]: box(p,Vector3(side*2.166,.765,.548),Vector3(.088,.18,.908),PORCELAIN)
	box(p,Vector3(0,.667,.98),Vector3(4.46,.05,.063),TEAL)
	for j in [-1,0,1]:
		var k=1.414*j
		sink(p,k)
		pipe(p,k,.029,.63,k,.715,.63,.059)
		pipe(p,k,.862,.336,k,1.067,.336,.034)
		pipe(p,k,1.067,.336,k,1.067,.597,.031)
		pipe(p,k,1.067,.597,k,1.02,.597,.031)
		for s in [-1,1]:
			pipe(p,k+s*.178,.855,.35,k+s*.178,.957,.35,.033)
			box(p,Vector3(k+s*.178,.969,.35),Vector3(.123,.035,.048),CORD if s<0 else TEAL)
	for j in 3:
		var u=-.8+j*.121+.04*i
		var h=.17+.066*(j%2)
		pipe(p,u,.86,.69,u,.86+h,.69,.047,["64856f","bf9244","a1b9b2"][j])
		pipe(p,u,.86+h,.69,u,.9+h,.69,.021,IRON)
		pipe(p,u,.898,.69,u,.975,.69,.048,"d4c79c")
		pipe(p,u,.924,.69,u,.942,.69,.049,TEAL if j!=1 else CORD)
	box(p,Vector3(.74,.89,.71),Vector3(.185,.06,.107),"e8d09c")
	pipe(p,2.28,2.94,.48,2.28,1.49,.48,.021,CORD)
	var handle=root3(self,Vector3(x+2.28,1.48,-9.8))
	handles.append(handle)
	for s in [-1,1]: pipe(handle,0,0,0,.126*s,-.22,0,.021,CORD)
	pipe(handle,-.126,-.22,0,.126,-.22,0,.025,CORD)
	label(p,Vector3(2.52,1.85,.37),"蒸\n汽",.00198,"ff9970",true)
	rope_cards.append(label(self,Vector3(x+2.28,2.22,-9.66),R.MARKS[i],.0046,"ffcb75",true))
	frames.append(box(self,Vector3(x,2.61,-9.89),Vector3(2.45,.078,.12),ICE,-1,false,3.))
	signals.append(light(self,Vector3(x,2.28,-9.19),"b9fff3",.81,4.25))
	board(x,2.96,-10.,3.5,["01    洗  面  池","02    冷  水","03    热  水"][i])

func stall(i):
	var x=(i-1)*4.6
	wall(x,4.26,4.6,1.03,2.85)
	var p=root3(stage,Vector3(x,0,3.65),PI)
	box(p,Vector3(0,1.18,.012),Vector3(1.64,2.36,.112),IRON)
	box(p,Vector3(0,1.165,.088),Vector3(1.443,2.247,.057),BLACK)
	var leaf=root3(self,Vector3(x-.715,0,3.52))
	stalls.append(leaf)
	var skin=root3(leaf,Vector3(.715,0,0),PI)
	box(skin,Vector3(0,1.168,0),Vector3(1.411,2.215,.068),["516d63","415f58","34534b"][i])
	for j in 9: box(skin,Vector3(0,.257+j*.051,.038),Vector3(.93,.025,.025),IRON)
	box(skin,Vector3(0,1.63,.044),Vector3(.639,.498,.02),PORCELAIN)
	label(skin,Vector3(0,1.636,.063),R.MARKS[i],.005,IRON,true,false)
	box(skin,Vector3(-.532,1.07,.059),Vector3(.092,.28,.064),IRON)
	pipe(skin,-.53,1.09,.12,-.35,1.09,.12,.022)
	var mark=box(skin,Vector3(0,1.621,.078),Vector3(.74,.035,.015),CORD,-1,false,.42)
	mark.rotation.z=.57
	cuts.append(mark)
	board(x,2.58,3.61,2.48,"淋 浴 间   0%d"%(i+1),PI)
	towel(p,1.39,1.35,.13,["994537","ba9b55","6898a3"][i])
	light(stage,Vector3(x,2.27,2.63),"c7e7d8",.61,3.5)
	# These symbols and red bulbs only exist on the reflection layer.
	var hint=root3(self,Vector3(x,0,3.35),PI)
	stall_lights.append(hint)
	box(hint,Vector3(0,2.267,.01),Vector3(1.41,.083,.059),"ff471c",-1,false,5.)
	for s in [-1,1]: box(hint,Vector3(.697*s,1.177,0),Vector3(.046,2.17,.047),"ff471c",-1,false,2.8)
	label(hint,Vector3(0,1.66,.095),R.MARKS[i],.009,"ffb867",true)
	for part in hint.get_children(): part.layers=2

var stall_lights=[]

func change_room(s):
	for row in 2:
		for i in 9:
			var x=s*(2.24+.878*i)
			var special=s<0 and i==2 and row==1
			var z=6.29+row*3.76
			var p=root3(stage,Vector3(x,0,z))
			box(p,Vector3(0,1.068,0),Vector3(.863,2.136,.684),IRON,0,true)
			var col=["405c50","42675d","607a69","3b5856"][rng.randi_range(0,3)]
			var door=root3(self if special else stage,Vector3(x-.4,0,z+.37))
			if special: cabinet=door
			box(door,Vector3(.397,1.084,0),Vector3(.786,2.03,.054),col)
			for j in 5:
				box(door,Vector3(.394,1.703+j*.052,.033),Vector3(.443,.028,.021),IRON)
			box(door,Vector3(.398,1.478,.035),Vector3(.327,.158,.02),LEMON if special else "bfb99a")
			var num=47 if special else (101+row*20+i+(10 if s>0 else 0))
			label(door,Vector3(.398,1.48,.05),"%03d"%num,.00161,BLACK,true,false)
			box(door,Vector3(.687,1.081,.045),Vector3(.078,.222,.05),IRON)
			pipe(door,.687,1.02,.087,.687,1.167,.087,.018)
			if special:
				box(p,Vector3(0,1.11,.347),Vector3(.782,1.96,.009),BLACK)
				locker_story.build(self,x,z)
				ticket=locker_story.fare
				light(stage,Vector3(x,2.53,z+1.26),"ffb973",1.36,3.85)
	for z in [8.21,12.32]:
		var bench=root3(stage,Vector3(s*6.21,0,z))
		for dx in [-2.05,2.05]:
			box(bench,Vector3(dx,.203,0),Vector3(.18,.406,.47),IRON,0,true)
		for j in [-1,0,1]:
			box(bench,Vector3(0,.443,.18*j),Vector3(4.88,.074,.164),WOOD)
		hit(bench,Vector3(0,.245,0),Vector3(4.88,.49,.521))
		basin(bench,Vector3(1.4*s,.484,0),"d0c6ac")
		box(bench,Vector3(-1.37*s,.514,0),Vector3(.43,.068,.323),"b9af98")
		for dx in [-.081,.081]:
			oval(bench,Vector3(.057+dx,.026,.63),Vector3(.107,.052,.27),"804330")
			oval(bench,Vector3(.057+dx,.072,.58),Vector3(.111,.093,.113),"a15739")

func corridor():
	board(0,2.32,4.89,4.96,"←   洗面池    /    浴室   →")
	board(0,1.56,4.88,3.68,"热 水 供 应 已 结 束",0.,"702e20")
	label(stage,Vector3(0,.89,4.83),"末班职工请自行擦镜",.0024,LEMON,true)
	light(stage,Vector3(0,2.14,5.62),"ffb962",.89,4.)
	for x in [-10.51,10.51]:
		board(x,2.47,5.6,2.41,"↑  洗面池")
		for s in [-1,1]: pipe(stage,x+.81*s,2.68,5.6,x+.81*s,3.68,5.6,.017)
	for x in [-1.35,1.35]:
		var leaf=root3(stage,Vector3(x*.63,0,14.74),PI)
		box(leaf,Vector3(0,1.22,0),Vector3(1.675,2.44,.13),TEAL)
		box(leaf,Vector3(0,1.76,.078),Vector3(1.3,.89,.023),"608582",-1,false,.33)
		for j in [-1,0,1]: box(leaf,Vector3(.32*j,1.76,.097),Vector3(.035,.92,.031),IRON)
		pipe(leaf,-x*.419,.86,.124,-x*.419,1.36,.124)
	passage=light(self,Vector3(0,2.52,13.82),ICE,.35,4.2)
	board(0,2.79,14.69,3.82,"04   换乘通道   ↑",PI)
	for x in [-7.64,7.64]:
		for z in [10.37,6.65]:
			label(stage,Vector3(x,2.426,z),"更 衣 室   /   02",.002,LEMON,true)
	for z in [-6.,-.5,4.]:
		vapor(0,.64,z,Vector2(9,2.34))

func status(b):
	for i in 3:
		rope_cards[i].visible=b.stage==3
		var active=i==b.stage or (b.stage==3 and b.released<3)
		frames[i].visible=active
		signals[i].visible=active
		cuts[i].visible=bool(b.failed&(1<<i))
		stall_lights[i].visible=b.answer==i and b.stage<3 and b.pressure>=R.READ
	passage.light_energy=1.83 if b.stage==4 else .35

func update_bath(g,dt):
	var r=g.game
	var b=r.ritual
	var t=r.time_passed
	if t<previous:
		last_attack=-10.
		next_drip=0.
	previous=t
	status(b)
	var fog_age=t-b.steam_at
	var danger=clampf(b.pressure/R.LIMIT,0.,1.)
	var soft=lighting.reduced or lighting.cotton
	var intensity=smoothstep(.13,1.,danger)
	lighting.alarm=intensity
	var shade=intensity*(.24 if soft else .56)
	env.ambient_light_energy=.205 if lighting.cotton else .066
	env.tonemap_exposure=lighting.brightness*(1.11-shade*.17 if lighting.cotton else 1.-shade)
	env.fog_density=.052+.055*(1.-smoothstep(.04,1.5,fog_age))
	env.fog_light_color=Color("93b8b3").lerp(Color("657f72"),intensity)
	for i in 3:
		var pull=.184*sin(PI*clampf(fog_age/.62,0.,1.))
		handles[i].position.y=1.48-pull
		var angle=1.28*sin(PI*clampf((t-b.opened_at)/2.3,0.,1.)) if i==b.opened else 0.
		stalls[i].rotation.y=angle
	locker_story.update(self,b,t,soft)
	if t>next_drip:
		next_drip=t+rng.randf_range(4.7,9.2)
		sound("step2",Vector3(8.6 if rng.randf()>.5 else -8.6,0,rng.randf_range(-7.,3.)),-11.).pitch_scale=.63
	if b.pressure>=R.PALM and last_pressure<R.PALM: sound("bath_knock",null,-8.)
	if b.stage==2 and b.pressure>=1.54 and last_pressure<1.54:
		sound("bath_knock",null,-9.).pitch_scale=.62
	for bulb in bulbs:
		var row=clampf((bulb.position.z+8.)/18.,0.,1.)
		var dim=smoothstep(.16,.62,danger+row*.19)
		bulb.light_energy=1.01-dim*(.35 if soft else .82)
	last_pressure=b.pressure
	if b.attack_at>last_attack:
		last_attack=b.attack_at
		if t-b.attack_at<.68: sound("bath_cry",null,-9. if b.victim==r.peers[r.me].slot else -16.)
	rubbing.volume_db=move_toward(rubbing.volume_db,-13. if b.wiping>=0 else -64.,dt*132.)
	breathing.volume_db=move_toward(breathing.volume_db,-64. if lighting.cotton else -49.+intensity*42.,dt*89.)
	steam_sound.volume_db=move_toward(steam_sound.volume_db,-13. if fog_age<.68 else -63.,dt*78.)
	return reflection.update(self,g,b,t,dt)

func pause_loops(quiet):
	for stream in [steam_sound,rubbing,breathing]: stream.stream_paused=quiet

func sound(key,pos=null,vol=-8.,loop=false):
	if lighting.cotton and not loop:
		var cue=preload("res://office/cotton.gd").CUES.get(key,"")
		if cue!="": return super.sound(cue,pos,minf(-13.,vol-3.),false)
	return super.sound(key,pos,vol,loop)
