extends RefCounted

const N=Vector2i(0,1)
const R=Vector2i(1,0)
const L=Vector2i(-1,0)
const NUM=["","I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV","XVI","XVII","XVIII","XIX","XX"]
# Each bend ends at a numbered mirror. Decoy corridors end at a lower number.
const WALK=[Vector2i.ZERO,N*3,R*3+N*3,R*3+N*6,N*6,N*9,L*3+N*9,L*3+N*12,N*12,N*15,R*3+N*15,R*3+N*18,N*18]
const RUN=[Vector2i.ZERO,N*5,R*4+N*5,R*4+N*10,L*2+N*10,L*2+N*14,R+N*14,R+N*19,R*4+N*19,R*4+N*24]
var cells={}
var signs={}
var labels=[]
var repeaters=[]
var numbers={}
var h
var dark=false
var blackout_time=0.
var turning=-1.
var visited=0
var failing=false
var switch_time=-1.
var surge=0.
var shatter
var bulbs=[]
var shards=[]
var last_break=-1.
var check_at=0.
var gate_light
var bounce

func id(m,c):
	return c.x+m.width/2+m.width*c.y

func connect_line(m,a,b):
	var d=(b-a).sign()
	var c=a
	while true:
		var i=id(m,c)
		if not cells.has(c):
			cells[c]=i
			m.paths.add_point(i,m.center(i))
		if c!=a and not m.paths.are_points_connected(i,cells[c-d]):
			m.paths.connect_points(i,cells[c-d])
		if c==b:break
		c+=d

func mark(m,c,d,n):
	signs[c]=[d,n]
	numbers[id(m,c)]=n

func design(m,run):
	var route=RUN if run else WALK
	m.width=11
	m.depth=route[-1].y+1
	m.start=id(m,route[0])
	m.finish=id(m,route[-1])
	for i in range(1,route.size()):
		var d=(route[i]-route[i-1]).sign()
		connect_line(m,route[i-1],route[i])
		if not run or i<route.size()-1:mark(m,route[i],d,i+12 if run else i)
	var forks=[1,2,3,4,5,6,7,8] if run else [1,2,3,4,5,6,7,8,9,10,11]
	for i in forks:
		var a=route[i]
		var d=(a-route[i+1]).sign()
		var b=a+d*2
		if b.x < -5 or b.x>5 or b.y<0 or b.y>=m.depth:continue
		if cells.has(a+d) or cells.has(b):continue
		connect_line(m,a,b)
		mark(m,b,d,maxi(1,i-1)+(12 if run else 0))

func plaque(t,n):
	h.put(t,"ebbb68",Vector3(0,2.715,.15),Vector3(1.67,.544,.104))
	h.put(t,"14272a",Vector3(0,2.715,.213),Vector3(1.605,.482,.047))
	for s in [-1,1]:
		h.put(t,"ebbb68",Vector3(s*.67,2.714,.244),Vector3(.084,.084,.026),PI/4.)
	var lab=h.letter(t,Vector3(0,2.716,.258),NUM[n],.371,"ffdf94")
	var font=SystemFont.new()
	font.font_names=["Georgia","Times New Roman"]
	font.font_weight=700
	lab.font=font
	lab.outline_size=2
	labels.append(lab)

# Brass number boards hang just inside the torch range. A wrong branch has
# its lower number on the blind end at the same distance. No route arrows.
func hanging_numbers(m):
	for i in range(1,RUN.size()-1):
		var d=(RUN[i]-RUN[i-1]).sign()
		var at=m.center(cells[RUN[i-1]])+Vector3(d.x,0.,-d.y)*8.38
		var t=Transform3D(Basis(Vector3.UP,atan2(-d.x,d.y)),at)
		for side in [-.53,.53]:
			h.put(t,"633321",Vector3(side,3.17,.15),Vector3(.025,.63,.025))
			h.put(t,"ebbb68",Vector3(side,3.17,.156),Vector3(.009,.63,.037))
		plaque(t,12+i)
		repeaters.append(labels.pop_back())

func build(g,run):
	h=g.hall
	var m=g.layout
	h.env.fog_density=.028
	for c in cells:
		var center=m.center(cells[c])
		h.tile(center,c.y,c.x)
		for d in [N,R,-N,L]:
			var nei=c+d
			if cells.has(nei):
				if m.paths.are_points_connected(cells[c],cells[nei]):continue
			var y=atan2(-d.x,d.y)
			var at=center+Vector3(d.x,0.,-d.y)*1.7
			var t=Transform3D(Basis(Vector3.UP,y),at)
			var is_sign=signs.has(c) and signs[c][0]==d
			if cells.has(nei) and cells[c]>cells[nei]:
				if is_sign:plaque(t,signs[c][1])
				continue
			if run and cells[c]==m.finish and d==N:
				h.wall(at,y,"velvet")
				h.gate=at+Vector3.UP*1.46
				h.put(t,"14272a",Vector3(0,2.04,.12),Vector3(2.,.56,.12))
				labels.append(h.letter(t,Vector3(0,2.04,.196),"员 工 通 道",.226))
				continue
			h.wall(at,y,"booth" if is_sign else "plain")
			if is_sign:
				var n=signs[c][1]
				plaque(t,n)
				if n==12:
					h.gate=at+Vector3.UP*1.47
					h.letter(t,Vector3(0,.68,.14),"谢 幕    /    凭 票 出 场",.119)
				if n==13 and c==RUN[1]:
					h.put(t,"14272a",Vector3(0,2.204,.135),Vector3(2.09,.38,.145))
					gate_light=h.letter(t,Vector3(0,2.2,.224),"散 场 铃",.207,"96ffce")
	if run:
		hanging_numbers(m)
		for repeat in repeaters:repeat.hide()
		bounce=OmniLight3D.new()
		h.add_child(bounce)
		bounce.hide()
		bounce.light_color=Color("b8c6d3")
		bounce.light_energy=.12
		bounce.omni_range=2.48

# Row breakers burn out from the far end, with the same final cut for all.
# Only the host commits the cut. Sprinting can outrun the normal countdown.
func should_cut(g,z):
	return z<=-9.35 or (switch_time>=0. and g.acts.elapsed-switch_time>=2.4)

func splinter(g):
	if g.desk.cotton or g.desk.comfort:
		if shatter and shatter.playing:shatter.stop()
		if not shards.is_empty():
			for glass in shards:glass.mat.set_shader_parameter("shattered",0.)
			shards.clear()
		return
	if not shards.is_empty() and g.clock-last_break<.64:
		shards.back().mat.set_shader_parameter("shattered",smoothstep(0.,.42,g.clock-last_break))
	if g.clock<check_at:return
	check_at=g.clock+.14
	var hand=g.double.position+Vector3.UP*1.44
	for pane in h.silver.panes:
		if pane.star or hand.distance_squared_to(pane.node.global_position)>4.6 or pane in shards:continue
		shards.append(pane)
		last_break=g.clock
		check_at=g.clock+2.7
		shatter.global_position=pane.node.global_position
		shatter.pitch_scale=.65+.08*(shards.size()%4)
		shatter.play()
		break

func brownout(g):
	var front=g.actor.position.z
	if g.crew:
		for row in g.crew.players.values():front=minf(front,row.p.z)
	if front<=-3.4 and switch_time<0.:switch_time=g.acts.elapsed
	var amount=maxf(smoothstep(0.,2.4,g.acts.elapsed-switch_time) if switch_time>=0. else 0.,smoothstep(1.8,9.35,-front))
	if amount<=0. or amount<=surge:return
	if not failing:
		failing=true
		for batch in h.get_children():
			if not batch is MultiMeshInstance3D:continue
			var old=batch.material_override
			if not (old is StandardMaterial3D and old.emission_enabled):continue
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://mirror_show/bulbs.gdshader")
			mat.set_shader_parameter("light_tint",old.emission)
			mat.set_shader_parameter("strength",old.emission_energy_multiplier)
			batch.material_override=mat
			bulbs.append(mat)
		g.sound.power_failing()
	surge=amount
	var edge=lerpf(-21.,4.,amount)
	for mat in bulbs:mat.set_shader_parameter("breaker",edge)
	for lamp in h.lamps:
		var fade=smoothstep(lamp.position.z-3.,lamp.position.z+1.,edge)
		lamp.light_energy=1.29*(1.-fade)
		if fade>=1.:lamp.hide()
	h.env.ambient_light_energy=.19*(1.-amount*.93)
	h.env.fog_light_energy=.48*(1.-amount)
	gate_light.visible=amount<.6
	for label in labels:
		label.modulate.a=1.-amount

func blackout(g):
	dark=true
	g.rig.visible_torch=false
	gate_light.hide()
	h.env.ambient_light_energy=.0
	h.env.fog_light_energy=.0
	h.env.background_color=Color.BLACK
	for lamp in h.lamps:lamp.hide()
	shatter=AudioStreamPlayer3D.new()
	shatter.stream=preload("res://sound/rail_glass.wav")
	shatter.max_distance=17.
	shatter.unit_size=4.5
	shatter.volume_db=-11.
	h.add_child(shatter)
	for mat in bulbs:mat.set_shader_parameter("breaker",10.)
	for mesh in h.get_children():
		if mesh is MultiMeshInstance3D and mesh.material_override is StandardMaterial3D:
			mesh.material_override.emission_enabled=false
	for p in h.silver.panes:
		for mat in [p.mat,p.back.material_override]:mat.set_shader_parameter("blackout",true)
	g.sound.cut_power()
	g.acts.cue(g,"停电了。按 F 打开手电。",4.)
	var w=g.double
	w.position=Vector3(-.13,0.,clampf(g.actor.position.z+4.12,-5.23,1.))
	w.rotation.y=0.
	w.head_tilt=.22
	w.show()

func illuminate(g):
	var on=g.rig.visible_torch
	g.double.visible=on or g.desk.cotton or (g.crew!=null and g.crew.any_light())
	g.rig.beam.visible=on
	bounce.visible=on
	bounce.global_position=g.eye.global_position-g.eye.global_basis.z*.34
	if not on:
		g.rig.hands.hide()
		g.rig.figure.hide()
		g.rig.boots.hide()
	else:
		g.rig.beam.light_energy=8.
		g.rig.beam.spot_range=12.
	for lab in labels+repeaters:
		var delta=lab.global_position-g.eye.global_position
		var dot=delta.normalized().dot(-g.eye.global_basis.z)
		var power=smoothstep(.82,.965,dot)*(1.-smoothstep(6.,13.5,delta.length())) if on else 0.
		lab.modulate=Color("ffde99")*Color(power,power,power,1.)
		lab.visible=power>.04
	if g.desk.cotton:h.env.ambient_light_energy=.25
	else:h.env.ambient_light_energy=0.

func walk(g,dt):
	var cell=g.layout.index_at(g.actor.position)
	var n=numbers.get(cell,0)
	if n>visited:
		visited=n
		if n==12:
			g.reflection.hide()
			g.sound.tune.stop()
			g.sound.cue("tap")

func run(g,dt):
	if not dark:
		brownout(g)
		if g.crew:g.crew.check_dark()
		elif should_cut(g,g.actor.position.z):blackout(g)
	if not dark:return
	illuminate(g)
	blackout_time+=dt
	if g.phase!=g.SEARCH:return
	if turning<0.:
		if g.crew:
			g.crew.check_turn()
			if turning<0.:return
		elif g.rig.visible_torch or blackout_time>4.:
			turning=0.
			g.acts.cue(g,"快跑！" if g.rig.visible_torch else "F  开手电，快跑！",2.1)
		else:return
	turning+=dt
	var x=smoothstep(.3,1.75,turning)
	g.double.rotation.y=x*PI
	g.double.head_tilt=.22-.17*x
	g.face.reveal(smoothstep(.46,.68,x),.31*x)
	g.double.animate(dt,g.rig)
	if turning>=1.96:
		g.change(g.PURSUIT)
		g.sound.chase_start()

