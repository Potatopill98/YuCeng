extends Node3D

const Swimming = preload("res://player/swimming.gd")
const BODY = preload("res://office/models/worker.glb")
const HAND = preload("res://office/models/hand.glb")
const SURFACE = preload("res://office/workwear.gdshader")
const FINISHES = ["Serge","Uniform","Rubber","Steel","Visor","Tape","Enamel","Lamp"]
const TINTS = [Vector3.ONE,Vector3(2.86,1.04,.46),Vector3(1.03,1.28,.57),Vector3(2.14,.61,.78)]
var rig: Skeleton3D
var bones = {}
var number
var beam_light: SpotLight3D
var lens_mat: ShaderMaterial
var head_tilt = 0.
var local_legs = false
var last_pos = Vector3.ZERO
var time = 0.
var stride = 0.
var movement = 0.
var running = 0.
var collapsed = 0.
# The local torch is mounted on the camera. The replica light remains
# off for a local body so that posing its arm cannot double the light.
var held_lit:=false
var raised = 0.
var inclination = 0.
var facing = Vector3.BACK
var demo = -1
var tucked=0.
var airborne=false
var landing=0.
var low_pose=0.

var self_view:=false
var swim := Swimming.new()

func set_water_pose(mode: int, water_y: float) -> void:
	swim.mode = mode
	swim.water_y = water_y

static func dress(root,level,slot,first_person=false):
	var lamp
	var finishes = {}
	for piece in root.find_children("*","MeshInstance3D",true,false):
		for i in piece.mesh.get_surface_count():
			var kind = FINISHES.find(piece.mesh.surface_get_material(i).resource_name)
			if not finishes.has(kind):
				var m = ShaderMaterial.new()
				m.shader = SURFACE
				m.set_shader_parameter("finish",kind)
				m.set_shader_parameter("grain",level.grain)
				m.set_shader_parameter("handheld",first_person)
				if kind==1: m.set_shader_parameter("tint",TINTS[slot])
				if kind==7: lamp=m
				finishes[kind] = m
			piece.set_surface_override_material(i,finishes[kind])
		if first_person: piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamp

func construct(level,slot,legs_only=false):
	local_legs = legs_only
	var model = BODY.instantiate()
	add_child(model)
	rig = model.get_node("Skeleton3D")
	for i in rig.get_bone_count(): bones[rig.get_bone_name(i)] = i
	if local_legs:
		rig.get_node("Coat").free()
		for part in rig.get_children():
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens_mat = dress(model,level,slot)
	last_pos = position
	if local_legs: return
	number = level.label(self,Vector3(0,1.96,0),"P"+str(slot+1),.00164,"ffdf98",true)
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	beam_light = SpotLight3D.new()
	add_child(beam_light)
	beam_light.spot_range = 9
	beam_light.spot_angle = 27
	beam_light.light_color = Color("fff4d9")
	beam_light.light_energy = 1.64
	beam_light.visible = false

func turn(bone,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(bones[bone],Quaternion.from_euler(Vector3(x,y,z)))

func animate(dt,level,down=false,fast=false,pitch=0.,crouch=0.,air=false):
	time += dt
	var delta_pos = position-last_pos
	last_pos = position
	down = down or swim.mode == Swimming.DOWN
	if not down and swim.active():
		swim.advance(basis.inverse()*delta_pos,position.y,dt)
		airborne = false
		landing = 0.
		tucked = 0.
		collapsed = 0.
		low_pose = 0.
		movement = 0.
		running = 0.
		if local_legs and not visible: return
		swim.pose(self,pitch)
		if not local_legs: _update_lamp(dt,false)
		return
	delta_pos.y=0.
	var d = delta_pos.length()
	if d>.65: d = 0.
	var direction = basis.inverse()*delta_pos.normalized()
	if demo>=0:
		fast = demo==2
		d = [0.,2.68,4.92,1.34,0.][demo]*dt
		direction = Vector3.BACK
	var t = 1.-exp(-dt*12.)
	if d>.0001: facing = facing.lerp(direction,t)
	if airborne and not air and not down:
		landing=1.
		if not self_view and not local_legs and demo<0:
			level.sound("step3",position+Vector3.UP*.2,-10.).pitch_scale=.68
	airborne=air and not down
	landing=move_toward(landing,0.,dt*5.7)
	low_pose=move_toward(low_pose,0. if down else crouch,dt*7.)
	tucked=lerpf(tucked,1. if air and not down else 0.,t)
	var low=low_pose*(1.-collapsed)
	var jump=tucked*(1.-collapsed)
	movement = lerpf(movement,0. if down else clampf(d/maxf(dt*1.83,.001),0.,1.),t)
	running = lerpf(running,1. if fast and not down else 0.,t)
	collapsed = lerpf(collapsed,1. if down else 0.,1.-exp(-dt*7.))
	var old_stride = stride
	if not down and not air: stride += d*(lerpf(4.2,3.13,running)+low*1.5)
	if not self_view and not local_legs and demo<0 and floori(old_stride/PI)!=floori(stride/PI):
		level.sound("step"+str(floori(stride/PI)%4),position+Vector3.UP*.3,-15.-17.*low)
	# Preserve gait phase while hidden; the first visible frame poses all leg bones.
	if local_legs and not visible: return
	var swing = sin(stride)*movement*(1.-jump)*(1.-.52*low)
	var breath = sin(time*2.18)
	var sink = collapsed
	var bob = -swing*swing*(.065+.039*running)+.002*breath
	var sway = .03*swing+.014*breath
	rig.set_bone_pose_position(bones.Hips,Vector3(.014*swing,.935+bob-.414*sink-.38*low-.066*landing,-.13*sink-.16*low))
	turn("Hips",0.,-.079*swing,sway*.35)
	for s in [-1,1]:
		var side = "L" if s==1 else "R"
		var flex = maxf(0.,cos(stride)*s)*movement*(1.-jump)*(1.-.63*low)
		var thigh = -s*swing*facing.z*(.43+.18*running)-.09-flex*(.2+.21*running)
		var knee = .13+flex*(.67+.55*running)
		thigh-=1.17*low+.35*landing+jump*(.92 if s==1 else .41)
		knee+=1.77*low+.55*landing+jump*(1.12 if s==1 else .94)
		var spread = (.05+.16*low)*s+s*swing*facing.x*.36
		turn("Leg"+side,lerpf(thigh,-.22 if s==1 else -1.41,sink),s*.04,spread+s*.095*sink)
		turn("Knee"+side,lerpf(knee,1.925 if s==1 else 1.56,sink))
		turn("Foot"+side,lerpf(-thigh-knee+flex*.42+.32*jump,-.185 if s==1 else -.15,sink),s*.08)
	if local_legs: return
	raised = lerpf(raised,1. if (held_lit or beam_light.visible) and not down else 0.,t)
	inclination = lerpf(inclination,clampf(pitch,-1.27,1.27),t)
	var lean = .046+.12*running+.63*sink+.38*low+.11*jump+.105*landing
	turn("Spine",lean,.134*swing,-sway)
	turn("Chest",-.017+.013*breath,.072*swing,-sway*.3)
	turn("Neck",-.2*inclination)
	turn("Head",-.65*inclination-.08*running+.34*sink-.34*low,-.118*swing+.05*sin(time*.91),head_tilt+sway*.64)
	turn("ArmL",.06+swing*(.43+.28*running)-.74*sink-.51*low-.69*jump,0.,.103+.215*sink+.34*jump+.14*low)
	turn("ElbowL",-.23-.64*running-.13*swing-.32*sink-.67*low-.52*jump)
	turn("WristL",.08,.08)
	var upper = lerpf(.04-swing*.32-.6*low-.39*jump,-.54-.58*inclination+.031*swing,raised)-.73*sink
	var elbow = lerpf(-.34-.5*running+.075*swing-.72*low-.32*jump,-1.034-.42*inclination-lean,raised)-.55*sink
	turn("ArmR",upper,-.13*swing,-.106-.28*raised-.17*sink-.12*low-.18*jump)
	turn("ElbowR",elbow)
	turn("WristR",.024*breath,.1*(1.-raised),.26*raised)
	number.position.y = 1.96-sink*.67-low*.46
	_update_lamp(dt,true)

func _update_lamp(dt: float, already_raised: bool) -> void:
	if not already_raised: raised = lerpf(raised,1. if held_lit or beam_light.visible else 0.,1.-exp(-dt*12.))
	lens_mat.set_shader_parameter("powered",raised)
	if beam_light.visible:
		var wrist = rig.get_bone_global_pose(bones.WristR)
		beam_light.transform = wrist*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(.046,-.28,.017))
