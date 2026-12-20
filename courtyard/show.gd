extends RefCounted
## Local projection, seating, sound and practical lights. No effect here
## completes an exposure or decides who is visible to the shutter.
const Fit=preload("res://courtyard/cinema.gd")
var film=ShaderMaterial.new()
var rays=ShaderMaterial.new()
var house
var audience
var soft_seats
var spools=[]
var banner
var direction
var pilot
var washes=[]
var bulbs=[]
var mixer=[]
var last_frames=-1
var last_eye=0.
var room_id=0
var hit_at=-30.

func mount(l,stage):
	house=l.root3(stage,Vector3.ZERO)
	house.name="BorrowedShadows"
	Fit.new(l,house,"SixOClockPictureHouse").build(l,spools)
	audience=l.root3(house,Vector3.ZERO)
	# Batches live under their own root so the seats can fill between reels.
	Fit.new(l,audience,"Tenants").spectators(false)
	film.shader=preload("res://courtyard/negative.gdshader")
	film.set_shader_parameter("grain",l.grain)
	var screen=MeshInstance3D.new()
	var sheet=QuadMesh.new()
	sheet.size=Vector2(18.,6.8)
	sheet.subdivide_width=96
	sheet.subdivide_depth=10
	screen.mesh=sheet
	screen.material_override=film
	screen.position=Vector3(0,6.91,-7.19)
	screen.cast_shadow=0
	house.add_child(screen)
	banner=l.label(house,Vector3(0,9.76,-7.052),"",.00496,"fff0cc",true)
	direction=l.label(house,Vector3(0,3.75,-7.048),"",.00434,"fff3bc",true)
	for note in [banner,direction]:
		note.outline_size=11
		note.outline_modulate=Color("1c1516")
		note.render_priority=2
	pilot=l.light(house,Vector3(-2.1,2.56,10.58),"ffc273",1.26,5.4)
	l.oval(house,Vector3(-2.,1.63,8.69),Vector3(.211,.212,.102),"fff6db",-1,5.)
	for s in [-1,1]:
		for k in 2:
			washes.append(l.light(house,Vector3(s*(3.9 if k else 8.),3.45,-4.8 if k else 4.),"ffca79",2.,10.))
		var prev=Vector3(s*9.38,10.28,-7.13)
		for j in range(1,19):
			var u=j/18.
			var p=prev.lerp(Vector3(s*5.89,6.,14.),1./float(19-j))
			p.y=10.28-4.28*u-2.17*sin(PI*u)
			l.beam(house,prev,p,.018,"241f21")
			l.beam(house,p,p-Vector3.UP*.15,.036,"342917")
			bulbs.append(l.oval(house,p-Vector3.UP*.22,Vector3(.14,.18,.14),"ffc77b",-1,3.8))
			prev=p
	rays.shader=preload("res://courtyard/rays.gdshader")
	rays.set_shader_parameter("dust",l.grain)
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 5:
		for v in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
			surface.set_uv(v)
			surface.add_vertex(Vector3(-2.+v.x*.06,1.63,8.68).lerp(Vector3(-8.82+17.64*v.x,3.88+1.47*j,-7.),v.y))
	var shaft=MeshInstance3D.new()
	shaft.mesh=surface.commit()
	shaft.material_override=rays
	shaft.cast_shadow=0
	house.add_child(shaft)
	var file=FileAccess.open("res://courtyard/reels.bin",FileAccess.READ)
	for i in 5:
		var clip=AudioStreamWAV.new()
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=24000
		clip.data=file.get_buffer(file.get_32())
		var player=AudioStreamPlayer.new()
		house.add_child(player)
		player.stream=clip
		mixer.append(player)
		if i<2:
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=clip.data.size()/2
			player.volume_db=-60.
			if DisplayServer.get_name()!="headless":player.play()

func cue(index,db,pitch):
	var player=mixer[index]
	player.volume_db=db
	player.pitch_scale=pitch
	if DisplayServer.get_name()!="headless":player.play()

func drive(g,b,t,dt):
	var r=g.game
	var cotton=g.level.lighting.cotton
	var reduced=cotton or g.level.lighting.reduced
	var danger=b.eye(t)
	var second=b.round_idx==1
	var exposed=b.phase==b.WATCH
	var complete=b.phase in [b.CROSS,b.EXIT] or (b.phase==b.RETREAT and b.marked>=0) or b.frames==5
	var fresh=room_id!=b.get_instance_id()
	if fresh:
		room_id=b.get_instance_id()
		for i in range(2,mixer.size()):mixer[i].stop()
		last_frames=b.frames
		last_eye=danger
		hit_at=-30.
	house.visible=not b.rear
	for spool in spools:
		spool.rotation.x=t*1.93
	audience.visible=second and not cotton
	if second and cotton and not soft_seats:
		soft_seats=g.level.root3(house,Vector3.ZERO)
		Fit.new(g.level,soft_seats,"Matinee").spectators(true)
	if soft_seats:soft_seats.visible=second and cotton
	for i in 2:
		var db=-60. if b.rear or (i==1 and (not second or cotton)) else (-12. if i==0 else -8.+danger*4.)
		mixer[i].volume_db=move_toward(mixer[i].volume_db,db,dt*80.)
	if b.rear:
		last_eye=0.
		return 0.
	if b.frames>last_frames:
		hit_at=t
		cue(2,-11. if reduced else -6.,1.+.04*b.frames)
	if danger>0. and last_eye==0. and not cotton:cue(3,-13. if reduced else -6.,1.)
	if danger<.01 and last_eye>.72 and last_eye<1.:
		hit_at=t
		cue(2 if cotton else 4,-13. if reduced else -6.,.84)
	if exposed and last_eye<1.:cue(2 if cotton else 4,-15. if reduced else -5.,.72)
	last_eye=danger
	last_frames=b.frames
	var flash=1.-smoothstep(.0,.37,t-hit_at)
	var figures=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
	var a=r.peers[r.me]
	var goal=b.pose(t)
	for peer in r.peers.values():
		if peer.down or absf(peer.p.x)>5.75 or peer.p.z< -5. or peer.p.z>7.1:continue
		figures[peer.slot]=b.project(peer.p,peer.crouch)
	var red=danger if not cotton else 0.
	film.set_shader_parameter("clock",t)
	film.set_shader_parameter("figure",figures)
	film.set_shader_parameter("owner",a.slot)
	film.set_shader_parameter("stencil",b.project(goal,goal.y))
	film.set_shader_parameter("develop",b.progress(t))
	film.set_shader_parameter("hunt",second)
	film.set_shader_parameter("cotton",cotton)
	film.set_shader_parameter("steady",reduced)
	film.set_shader_parameter("cut",complete or exposed)
	film.set_shader_parameter("flash",flash)
	film.set_shader_parameter("shutter",danger)
	rays.set_shader_parameter("clock",t)
	rays.set_shader_parameter("red",red)
	for l in washes:
		l.light_color=Color("9ad7cf" if second else "ffba6f").lerp(Color("ff2211"),red)
		l.light_energy=.89+red*2.49+flash*(.3 if reduced else 2.1)
	for i in bulbs.size():
		bulbs[i].visible=not second or cotton or (not complete and i%3==0)
	banner.text="岭 川 市 总 务 处    ·    露 天 电 影     /     第 ０４７ 场" if not second else "散   场   后     ·     请   勿   回   头"
	if danger>.03:banner.text="快   门   将   闭      /      蹲   下"
	if exposed:banner.text="已     收     录"
	if complete:
		direction.text="▼   "+("总 台" if second else "洗 印 室")+"   ▼"
		direction.position.x=b.POINTS[b.target].x*.84
	else:
		direction.position.x=0.
		var hint="走 进 两 排 座 椅 之 间" if a.p.z>7.1 or absf(a.p.x)>5.75 else "后 退   ·   离 开 布 帘"
		if figures[a.slot].y>0.:
			if absf(goal.x-a.p.x)>=.76:hint="←   向 左" if goal.x<a.p.x else "向 右   →"
			elif absf(goal.z-a.p.z)>=1.32:hint="往 前   ·   缩 小" if goal.z<a.p.z else "后 退   ·   放 大"
			elif absf(goal.y-a.crouch)>=.27:hint="Ctrl   蹲 下" if goal.y else "站 起 来"
			else:hint="正 在 显 影"
		direction.text=hint if g.guidance or figures[a.slot].y==0. else ""
	return danger*(.29 if reduced else .89)
