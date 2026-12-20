extends RefCounted

const Pursuit=preload("res://garage/pursuit.gd")
const COAT="192220"
const HEM="0e1212"
const SKIN="877e68"
var actor
var upper
var skull
var face_mat=ShaderMaterial.new()
var limbs=[]
var fingers=[]
var shoes=[]
var cuffs=[]
var booth_at=-1.
var breath
var lamp
var step=0.
var prior=-1.
var booth=false
var scare
var caught=false
var elapsed=0.
var frozen=false
var mesh

func sculpt():
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points=[]
	for j in 65:
		var lat=(float(j)/64.-.5)*PI
		for i in 97:
			var a=i*TAU/96.-PI
			var y=sin(lat)
			var x=cos(lat)*sin(a)*(1.-.19*maxf(0.,-y))
			var z=cos(lat)*cos(a)
			if z>0.:
				var eye=Vector2((absf(x)-.36)/.24,(y-.15)/.17)
				var bridge=Vector2(x/.112,(y+.037)/.219)
				var cheek=Vector2((absf(x)-.51)/.17,(y+.205)/.15)
				z+=smoothstep(0.,.48,z)*(.26*exp(-bridge.length_squared())-.18*exp(-eye.length_squared())-.1*exp(-cheek.length_squared())+.071*exp(-pow((y-.34)/.08,2.)))
			points.append(Vector3(x,y,z))
	for j in 64:
		for i in 96:
			var k=j*97+i
			for n in [k,k+97,k+1,k+1,k+97,k+98]: tool.add_vertex(points[n])
	tool.generate_normals()
	tool.index()
	return tool.commit()

func head(g,parent):
	var h=g.root3(parent,Vector3.ZERO)
	var face=MeshInstance3D.new()
	h.add_child(face)
	face.mesh=mesh
	face.material_override=face_mat
	face.scale=Vector3(.212,.296,.203)
	face.cast_shadow=0
	# Wet locks cling to the temples and hang past the collar.
	for s in [-1,1]:
		for i in 7:
			var p=Vector3(s*(.165+.006*i),.071,.085-.032*i)
			var q=p+Vector3(.014*s,-.21-.042*(i%4),.035)
			g.beam(h,p,q,.016 if i%2 else .009,"0b1010",0)
			g.beam(h,q,q+Vector3(-.016*s,-.095-.039*(i%3),.008),.005,"101514",0)
	return h

func build(g):
	mesh=sculpt()
	face_mat.shader=preload("res://garage/visage.gdshader")
	face_mat.set_shader_parameter("grain",g.grain)
	actor=g.root3(g,Vector3.ZERO)
	actor.visible=false
	upper=g.root3(actor,Vector3(0,1.25,0))
	g.oval(upper,Vector3(0,-.14,-.05),Vector3(.49,.91,.345),COAT).rotation.x=.29
	g.oval(upper,Vector3(0,.12,.01),Vector3(.67,.36,.38),HEM)
	for i in 4:
		g.oval(upper,Vector3(0,-.061-i*.094,.129-i*.017),Vector3(.024,.024,.018),"695740",4)
	g.beam(upper,Vector3(0,.03,0),Vector3(0,.35,.19),.105,SKIN,0)
	for s in [-1,1]:
		g.beam(upper,Vector3(.23*s,.15,.105),Vector3(.06*s,-.09,.175),.034,"676453",0)
		g.box(upper,Vector3(s*.168,-.15,.093),Vector3(.134,.18,.025),HEM)
		var side=[]
		for i in 4:
			var limb=g.oval(actor,Vector3.ZERO,Vector3.ONE,COAT if i<3 else SKIN)
			side.append(limb)
		limbs.append(side)
		var shoe=g.root3(actor,Vector3.ZERO)
		g.oval(shoe,Vector3(0,-.021,.071),Vector3(.139,.128,.32),HEM)
		g.oval(shoe,Vector3(0,-.066,.073),Vector3(.147,.058,.334),"090d0c")
		shoes.append(shoe)
		cuffs.append(g.oval(actor,Vector3.ZERO,Vector3(.149,.139,.152),HEM))
		var hand=g.root3(actor,Vector3.ZERO)
		g.oval(hand,Vector3.ZERO,Vector3(.113,.17,.089),SKIN)
		for i in 5:
			var p=Vector3((i-2)*.024,-.051,.01)
			var q=p+Vector3((i-2)*.012,-.154+.014*abs(i-2),.047+.012*i)
			g.beam(hand,p,q,.014,SKIN,0)
			g.beam(hand,q,q+Vector3(.003,-.042,.057),.01,HEM,0)
		fingers.append(hand)
	var badge=g.root3(upper,Vector3(-.134,-.038,.159))
	g.box(badge,Vector3.ZERO,Vector3(.121,.078,.012),"a89560")
	g.label(badge,Vector3(0,0,.009),"047",.00068,HEM,true,false)
	skull=head(g,upper)
	lamp=g.light(actor,Vector3(0,1.38,.63),"ff643c",.28,2.75)
	breath=g.sound("window_breath",Vector3.ZERO,-60.,true)
	breath.unit_size=2.6

func link(limb,a,b,w):
	limb.position=(a+b)*.5
	limb.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	limb.scale=Vector3(w,a.distance_to(b)+w*.5,w)

func pose(t,stride,panic,raised):
	var sway=sin(stride)*.056
	upper.position=Vector3(sway,1.22+.049*cos(2*stride)+.21*raised,.04)
	upper.rotation.z=sway*.9
	skull.position=Vector3(-sway,.34+.026*sin(t*3.),.225+.085*panic)
	skull.rotation=Vector3(-.06+.17*panic,.074*sin(t*2.4),.18+.24*sin(t*1.54)+.43*raised)
	for i in 2:
		var s=i*2-1
		var f=sin(stride)*s
		var ankle=Vector3(.17*s,.1+.21*maxf(0.,cos(stride)*s),-.2+f*.37)
		var knee=Vector3(.25*s,.46,.13+f*.24)
		var arm=upper.position+Vector3(s*.274,.106,.0)
		var reach=panic if i==1 else .18*panic
		var elbow=arm+Vector3(s*(.21+.1*reach),-.51+.32*reach,-.13-f*.2+.63*reach)
		var wrist=Vector3(s*(.32-.22*reach),.31+.13*f+1.04*reach,.28-.38*f+.61*reach)
		if booth:
			elbow=arm+Vector3(.24*s,-.46,-.14)
			# Fingers stay behind the counter until the arms clear the sill.
			var touch=smoothstep(.78,1.06,t-booth_at)
			wrist=Vector3(.61*s,1.44,.056+.354*touch)
		elif raised>.1:
			wrist=wrist.lerp(Vector3(.235*s,1.69,.39),raised)
		var parts=limbs[i]
		link(parts[0],Vector3(.137*s,.9,-.1),knee,.214)
		link(parts[1],knee,ankle,.155)
		link(parts[2],arm,elbow,.167)
		link(parts[3],elbow,wrist,.078)
		shoes[i].position=ankle
		cuffs[i].position=elbow
		fingers[i].position=wrist
		fingers[i].rotation.x=-reach*1.38

func update(g,r,dt,here):
	var t=r.time_passed
	var active=r.awake_at>=0.
	var age=t-r.awake_at
	var window=r.traffic.checkpoint and r.traffic.phase==r.traffic.TOLL
	var reveal=window and here.distance_to(Pursuit.BOOTH)<(6. if booth else 4.8)
	if reveal and not booth:
		booth_at=t
		g.sound("window_tap",Pursuit.BOOTH+Vector3.UP,-6.)
	booth=reveal
	g.cabin_light.light_energy=move_toward(g.cabin_light.light_energy,.17 if booth and not g.lighting.cotton else 1.62,dt*(1.8 if g.lighting.reduced else 4.1))
	frozen=active and r.alarm_until>=0.
	var target=Pursuit.BOOTH if booth else r.keeper_pos
	var distance=target.distance_to(here)
	actor.visible=booth or active
	breath.volume_db=move_toward(breath.volume_db,-10. if active and not g.lighting.cotton else -60.,dt*90.)
	if not actor.visible:
		prior=-1.
		return 0.
	var warp=prior!=r.awake_at or actor.position.distance_to(target)>2.
	if active and prior!=r.awake_at and age<.65: g.sound("window_tap",target+Vector3.UP,-5.)
	prior=r.awake_at
	var old=actor.position
	actor.position=target if warp else old.lerp(target,1.-exp(-dt*26.))
	if not warp: step+=Vector2(actor.position.x-old.x,actor.position.z-old.z).length()*3.38
	actor.rotation.y=0. if booth else r.keeper_heading
	var strength=1.-smoothstep(1.1,12.,distance) if active else 0.
	var flinch=clampf((t-r.alarm_until)/Pursuit.HOLD,0.,1.) if frozen else 0.
	pose(t,0. if booth else step,strength,1. if booth else flinch)
	if booth:
		actor.position.y=-.97*(1.-smoothstep(.32,1.06,t-booth_at))
		upper.position.y=1.64
	elif age<.42: actor.position.y=-1.84*(1.-smoothstep(0.,.42,age))
	else: actor.position.y=0.
	if outfit and outfit.active: outfit.update(t,maxf(strength*.65,flinch))
	face_mat.set_shader_parameter("gape",maxf(strength*.65,flinch))
	face_mat.set_shader_parameter("bleach",flinch)
	breath.position=target+Vector3.UP*1.58
	lamp.light_energy=.15 if booth or g.lighting.reduced else .24+.24*strength
	return strength

func catch_view(game,dt):
	var a=game.game.peers[game.game.me]
	if not a.down or not a.get("marked",false):
		caught=false
		if scare: scare.visible=false
		return false
	if not caught:
		caught=true
		elapsed=0.
		if not scare: scare=head(game.level,game.cam)
		if game.cotton and not close_outfit:
			close_outfit=Outfit.new()
			close_outfit.cameo(scare,1)
			close_outfit.wear(true)
		game.level.sound("window_catch",null,-9.)
		game.kit.hide_kit()
		actor.visible=false
		breath.volume_db=-60.
		game.note=false
		game.reading=-1
		game.torch.visible=false
	elapsed+=dt
	scare.visible=elapsed<.75
	if not scare.visible: return false
	var rush=smoothstep(.0,.176,elapsed)
	var soft=game.level.lighting.reduced or game.cotton
	if game.cotton:
		rush=smoothstep(0.,.35,elapsed)
		close_outfit.update(elapsed,rush)
	scare.position=Vector3(0,.014,-lerpf(1.26,.855,rush) if game.cotton else -lerpf(.88,.59 if soft else .49,rush))
	scare.rotation.z=.26-.41*rush+(.0 if soft else .037*sin(45*elapsed))
	face_mat.set_shader_parameter("gape",rush)
	face_mat.set_shader_parameter("bleach",.45)
	return true

const Outfit=preload("res://office/cotton.gd")
var outfit
var close_outfit

func dress(on):
	if on and not outfit:
		outfit=Outfit.new()
		outfit.window(self)
	if outfit: outfit.wear(on)
	lamp.light_color=Color("ffd391" if on else "ff643c")
	if on and scare and not close_outfit:
		close_outfit=Outfit.new()
		close_outfit.cameo(scare,1)
	if close_outfit: close_outfit.wear(on)
