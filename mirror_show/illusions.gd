extends RefCounted

# One per hall. This audience exists in the local player's reflections only.
# No input, collision, shared RNG, navigation, target selection or network state.
enum { NONE, DELAY, STILL, TURN, EMPTY, EXTRA, WALK, SMILE, TAP, DARK, RUSH, CHORUS }
const BODY=4
const FIRST_LAYER=128
var rng=RandomNumberGenerator.new()
var cast=[]
var masks={}
var frames=[]
var deck=[]
var effect=NONE
var pane
var elapsed=0.
var duration=0.
var cooldown=3.5
var count=0
var mark=-1
var start
var watched=false
var last_effect=NONE
var intro_look=0.

func _init():
	rng.randomize()

func body_mask(p):
	return masks.get(p.node.get_instance_id(),BODY)

func build_actor(g):
	# Each body has its own render bit; a mirror across the hall must not
	# accidentally inherit its neighbour's face. Reuse the sculpted mesh.
	var w=g.Worker.new()
	g.hall.add_child(w)
	w.construct(g.rig,0)
	w.self_view=true
	w.number.hide()
	var face=preload("res://mirror_show/face.gd").new()
	face.mount(w,g.rig.grain,g.face.shell.mesh)
	face.costume(g.desk.cotton)
	g.layers(w,FIRST_LAYER<<cast.size())
	w.hide()
	cast.append([w,face])

func reset_effect():
	if pane!=null:
		pane.mat.set_shader_parameter("tarnish",0.)
		pane.mat.set_shader_parameter("knock",-1.)
	pane=null
	for pair in cast:pair[0].hide()
	masks.clear()
	effect=NONE
	elapsed=0.

func tick(g,dt):
	var stage=g.acts.stage
	if stage==4:return
	if g.phase>=g.CAUGHT or g.paused or (g.crew and g.crew.players[g.crew.me].down):
		if effect!=NONE:reset_effect()
		frames.clear()
		return
	if stage==0:
		# Only the already incorrect star can look back at the player's back.
		# Leave the two honest stars and the opening animation untouched.
		if g.phase==g.SEARCH:
			var v=g.hall.stars[g.false_star].at-g.actor.position
			v.y=0.
			var away=v.length()<3.7 and v.normalized().dot(-g.eye.global_basis.z)<-.24
			intro_look=move_toward(intro_look,1. if away else 0.,dt*(2. if away else 4.))
			if intro_look>0.:
				g.double.turn("Head",-.04,1.39*intro_look,.22*intro_look)
		return
	if cast.is_empty():build_actor(g)
	if stage==2 and cast.size()<g.hall.silver.capacity and g.acts.elapsed>cast.size()*.55:
		build_actor(g)
	var gait=g.actor.gait
	frames.append({"p":g.actor.position,"yaw":g.yaw,"pitch":g.pitch,"lit":g.rig.visible_torch,
		"fast":gait.fast,"crouch":gait.crouch,"air":gait.air,"t":g.clock})
	while frames.size()>1 and frames[1].t<g.clock-.54:frames.pop_front()
	cooldown-=dt
	elapsed+=dt
	if effect!=NONE and elapsed>=duration:reset_effect()
	if stage==2:
		var c=g.acts.corridor
		if c.visited>=12:
			if effect!=NONE:reset_effect()
			return
		# Begin the turn *on approach* so even a running player sees it.
		if not watched and c.visited>=10:
			var corner=g.layout.center(c.cells[c.WALK[11]])
			if corner.distance_to(g.actor.position)<8.35:
				watched=true
				begin(g,CHORUS,null,5.5)
		if not watched and c.visited!=mark and effect==NONE and cooldown<=0.:
			var p=choose(g)
			if p!=null:
				mark=c.visited
				if deck.is_empty():
					deck=[DELAY,STILL,TURN,EMPTY,EXTRA,WALK,SMILE,TAP,DARK,RUSH]
				# Draw without replacement. Hold back the most violent tells.
				var i=rng.randi_range(0,mini(deck.size()-1,3 if mark<3 else deck.size()-1))
				var what=deck.pop_at(i)
				begin(g,what,p,1.78 if what!=EMPTY else 1.32)
				cooldown=2.15
	elif stage==1:
		if count!=g.acts.seats.size():
			count=g.acts.seats.size()
			cooldown=.5
		if g.acts.keypad:
			if effect!=NONE:reset_effect()
			return
		if cooldown<=0. and effect==NONE:
			var p=choose(g)
			if p!=null:
				var choices=[[EXTRA],[DELAY,TURN],[STILL,EMPTY,DELAY],[EXTRA,SMILE,TURN],[WALK,EXTRA,SMILE]][count]
				var what=choices[rng.randi_range(0,choices.size()-1)]
				if what==last_effect and choices.size()>1:what=choices[(choices.find(what)+1)%choices.size()]
				begin(g,what,p,.94 if count==0 else 1.82)
				cooldown=rng.randf_range(10.,16.)+2.*(4-count)
	elif stage==3:
		if not g.acts.corridor.dark or not g.rig.visible_torch or g.phase!=g.PURSUIT:
			if effect!=NONE:reset_effect()
			return
		if cooldown<=0. and effect==NONE:
			var p=choose(g)
			if p!=null:
				begin(g,RUSH if last_effect!=RUSH else EXTRA,p,.93)
				cooldown=rng.randf_range(5.6,8.4)
	if effect==CHORUS:chorus(g,dt)
	elif effect!=NONE:play(g,dt)

func choose(g):
	# Use last frame's reflected set, reject occluded panes. Keep the ticket
	# counters clear even after a remote teammate registers a seat.
	var eye=g.eye.global_position
	var best=null
	var score=0.
	for p in g.hall.silver.panes:
		if not p.live or (g.acts.stage==1 and p.star):continue
		var delta=p.node.global_position-eye
		var distance=delta.length()
		if distance<.83 or distance>8.75:continue
		var forward=delta.normalized().dot(-g.eye.global_basis.z)
		if forward<.58:continue
		var normal=p.node.global_basis.z
		var facing=absf(delta.normalized().dot(normal))
		if facing<.3:continue
		var weight=forward*forward*facing/(1.+absf(distance-2.6)*.15)
		if weight<=score:continue
		var ray=PhysicsRayQueryParameters3D.create(eye,p.node.global_position-delta.normalized()*(.14/facing),1)
		if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		score=weight
		best=p
	if best==null:cooldown=.14
	return best

func begin(g,what,p,seconds):
	reset_effect()
	if g.desk.comfort and not g.desk.cotton and what in [RUSH,TAP,DARK]:what=TURN
	effect=what
	last_effect=what
	pane=p
	duration=seconds
	start=frames.back()
	if what in [WALK,EXTRA,RUSH,CHORUS]:
		for pair in cast:
			pair[0].movement=0.
			pair[0].running=0.
	if g.acts.stage==2 and what in [SMILE,EXTRA,RUSH]:g.sound.whisper()

func face_pose(pair,amount):
	var mask=pair[1]
	if amount>0.:
		mask.reveal(amount,amount)
	elif mask.revealed:
		mask.conceal()

func place(g,p,slot,dist,offset,turn,dt):
	var pair=cast[slot]
	var w=pair[0]
	var center=p.node.global_position
	var n=p.node.global_basis.z
	var origin=g.eye.global_position
	if n.dot(origin-center)<0.:n=-n
	var eye=origin-2.*n*(origin-center).dot(n)
	var pos=center+n*dist+n.cross(Vector3.UP)*offset
	pos.y=0.
	var to_eye=eye-pos
	w.show()
	w.position=pos
	w.rotation.y=atan2(to_eye.x,to_eye.z)+turn
	w.held_lit=false
	w.head_tilt=.17*sin(elapsed*1.1+.44*slot)
	w.animate(dt,g.rig,false,effect==RUSH)
	return w

func play(g,dt):
	var id=pane.node.get_instance_id()
	masks[id]=FIRST_LAYER
	if effect==EMPTY:
		masks[id]=0
		return
	var x=elapsed/duration
	if effect==DARK:
		masks[id]=BODY
		pane.mat.set_shader_parameter("tarnish",(.24 if g.desk.cotton else 1.)*smoothstep(0.,.27,x)*(1.-smoothstep(.73,1.,x)))
		return
	var pair=cast[0]
	var w=pair[0]
	w.show()
	w.head_tilt=0.
	face_pose(pair,0.)
	match effect:
		DELAY:g.pose(w,frames.front(),dt)
		STILL:
			g.pose(w,start,dt)
			w.turn("Head",.06,.54*smoothstep(.43,.88,x),-.27)
		TURN:
			g.pose(w,frames.back(),dt)
			var look=smoothstep(.0,.22,x)*(1.-smoothstep(.62,1.,x))
			w.turn("Head",-.09,.96*look,-.29*look)
		EXTRA:
			masks[id]|=BODY
			place(g,pane,0,2.52,.73,.16,dt)
			face_pose(pair,smoothstep(.27,.72,x) if g.acts.stage!=1 or count>0 else 0.)
		WALK:
			place(g,pane,0,.98,lerpf(-1.3,1.3,x),-PI*.5,dt)
			w.turn("Head",0.,1.22,.12)
		SMILE:
			place(g,pane,0,.66,0.,0.,dt)
			face_pose(pair,smoothstep(.1,.62,x))
		TAP:
			place(g,pane,0,.61,0.,0.,dt)
			var knock=elapsed-.67
			var raise=smoothstep(.09,.52,elapsed)*(1.-smoothstep(.85,1.35,elapsed))
			w.turn("ArmL",-.84*raise,0.,.12)
			w.turn("ElbowL",-.29-raise*(1.27+.47*exp(-pow(knock*19.,2.))))
			if knock>=0.:
				if knock<dt:g.sound.cue("tap")
				pane.mat.set_shader_parameter("knock",minf(1.,knock*1.93))
		RUSH:
			place(g,pane,0,lerpf(2.82,.88 if g.desk.cotton else .41,smoothstep(.06,.89,x)),0.,0.,dt)
			face_pose(pair,smoothstep(.14,.73,x))

func chorus(g,dt):
	masks.clear()
	var live=[]
	var focus=null
	var weight=0.
	for p in g.hall.silver.panes:
		if not p.live:continue
		live.append(p)
		var v=p.node.global_position-g.eye.global_position
		var aim=v.normalized().dot(-g.eye.global_basis.z)
		var score=aim*absf(v.normalized().dot(p.node.global_basis.z))/(1.+v.length()*.05)
		if score>weight:
			focus=p
			weight=score
	if focus==null:return
	live.erase(focus)
	live.sort_custom(func(a,b):return a.rank>b.rank)
	var turn=smoothstep(.19,1.05 if not g.desk.comfort else 1.65,elapsed)
	# A second row shares the forward pane. Remaining actors turn in the side
	# panes. Bound both the number of workers and draws by the current preset.
	var group=2 if g.low else 3
	for i in cast.size():
		if i>=g.hall.silver.capacity or i>=live.size()+group:
			cast[i][0].hide()
			continue
		var p=focus if i<group else live[i-group]
		var side=-1. if i%2 else 1.
		var offset=side*.73 if i<group and i>0 else 0.
		var id=p.node.get_instance_id()
		masks[id]=masks.get(id,0)|(FIRST_LAYER<<i)
		var w=place(g,p,i,.74+absf(offset),offset,side*1.63*(1.-turn),dt)
		w.turn("Head",-.06,-side*.54*sin(PI*turn),side*.165*turn)
		face_pose(cast[i],smoothstep(.21,.97,turn))
