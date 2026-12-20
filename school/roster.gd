extends RefCounted
# The second answer to the register has a body, but only while the host
# hears a step. It always approaches on the offender's own walkable sheet.
const S=preload("res://school/service.gd")
const Path=preload("res://school/echo_path.gd")
const Doll=preload("res://school/roll_doll.res")
const Felt=preload("res://school/roll_felt.res")
const Ink=preload("res://school/roll_doll.gdshader")
const Sounds=[preload("res://school/roll_doll0.res"),preload("res://school/roll_doll1.res"),preload("res://school/roll_doll2.res")]
const FADE=.38
var players=[]
var active=0
var local_bite=-100.

func mount(stage,grain=null):
	Path.prepare()
	for i in 4:
		var model=MeshInstance3D.new()
		model.name="RollCallEcho"+str(i+1)
		model.mesh=Doll
		model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint=ShaderMaterial.new()
		paint.shader=Ink
		paint.set_shader_parameter("wood",preload("res://runout/breach/assets/textures/wood_planks_dirt/diff.jpg"))
		paint.set_shader_parameter("wear",preload("res://runout/breach/assets/textures/rusty_metal_02/rough.jpg"))
		if grain!=null: paint.set_shader_parameter("grain",grain)
		model.material_override=paint
		model.hide()
		stage.add_child(model)
		var speaker=AudioStreamPlayer3D.new()
		speaker.name="WoodRatchet"+str(i+1)
		speaker.unit_size=4.7
		speaker.panning_strength=1.38
		speaker.max_distance=13.5
		speaker.max_db=-2.
		stage.add_child(speaker)
		players.append({model=model,paint=paint,epoch=-1.,leave=0.,caught=false,sound=speaker,mode=0,last=0,step=-1,show=0.,phase=0.,aim=Vector3.FORWARD,range=Path.REACH,home=Vector3.ZERO})

func clear(slot):
	var f=players[slot]
	f.model.hide()
	f.sound.stop()
	f.epoch=-1.
	f.mode=0
	f.last=0
	f.show=0.
	f.phase=0.
	active&=~(1<<slot)

func reset():
	local_bite=-100.
	for slot in players.size(): clear(slot)

func sound(f,k,soft,quiet,scale=1.):
	if DisplayServer.get_name()=="headless": return
	f.sound.stream=Sounds[k]
	f.sound.pitch_scale=scale*(1.24 if soft else 1.)
	f.sound.volume_db=([-9.,-10.,-6.][k])-(6. if quiet else 0.)
	f.sound.play()

func aim_for(slot):
	return players[slot].aim

func advance(r,b,dt,quiet,soft):
	var owner=r.peers[r.me]
	var mask=0
	for id in r.peers:
		var a=r.peers[id]
		var i=a.slot
		var f=players[i]
		var hunting=b.fault(a,r.time_passed)
		var start=hunting and f.epoch!=b.released[i]
		if not hunting and f.epoch<0.: continue
		if start:
			f.epoch=b.released[i]
			f.model.position=b.spots[i]
			f.phase=0.
			f.show=0.
			f.step=-1
			f.leave=0.
			f.caught=false
		if hunting:
			f.mode=S.RUSH
			f.model.position=f.model.position.lerp(b.spots[i],minf(1.,dt*(54. if r.host else 22.)))
			f.model.rotation.y=lerp_angle(f.model.rotation.y,b.headings[i],1. if start else minf(1.,dt*19.))
			f.aim=(f.model.position-b.stand(a)).normalized()
		else:
			if f.leave==0.:
				f.caught=a.down
				sound(f,2 if a.down else 1,soft,quiet)
			f.leave+=dt
			if f.leave>(.89 if f.caught else FADE):
				clear(i)
				continue
			if not f.caught:
				f.model.rotation.y+=dt*7.6
				f.model.position.y-=dt*.72
		mask|=1<<i
		f.sound.position=f.model.position+Vector3.UP*1.17
		var costume=Felt if soft else Doll
		if f.model.mesh!=costume:f.model.mesh=costume
		f.model.visible=f.model.position.distance_to(owner.p)<42.
		f.show=minf(1.,f.show+dt*7.)
		var proximity=1.-smoothstep(.7,9.,f.model.position.distance_to(b.stand(a)))
		f.phase+=dt*(12.4+proximity*5.2)
		if hunting and f.step!=floori(f.phase/PI):
			f.step=floori(f.phase/PI)
			sound(f,0,soft,quiet,.86+.24*proximity)
		var strike=smoothstep(0.,.18,f.leave) if f.caught else 0.
		var release=smoothstep(.49,.88,f.leave) if f.caught else smoothstep(.02,FADE,f.leave)
		f.paint.set_shader_parameter("movement",Vector4(f.phase,proximity,0.,strike))
		f.paint.set_shader_parameter("ink",Vector4(minf(f.show,1.-release),release,float(quiet),float(soft)))
	for i in 4:
		if active&(1<<i) and not mask&(1<<i): clear(i)
	active=mask

