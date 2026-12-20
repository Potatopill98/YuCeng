extends RefCounted
const R=preload("res://frostscreen/rules.gd")
const T=preload("res://frostscreen/fixtures.gd")
const FIXED="res://frostscreen/fixed.scn"
var screens:Array[AnimatableBody3D]=[]
var shutters:Array[MeshInstance3D]=[]
var shadows:Array[Node3D]=[]
var silhouettes:Array[StandardMaterial3D]=[]
var placards:Array[Label3D]=[]
var names:Array[String]=[]
var texts:Array[Array]=[]
var gate:AnimatableBody3D
var water:MeshInstance3D
var damp:ShaderMaterial
var ceramic_height:=.764
var fringe:Node3D
var hand:Node3D
var solid_fixed:Node3D
var reflections:Array[Node3D]=[]
var fixture_lights:Array[OmniLight3D]=[]
var reduced:=false
var opening_frost:ShaderMaterial

func m(i:int)->StandardMaterial3D:return T.mat(i)

func make_room(hub:Node3D,eye:Camera3D)->bool:
	if not ResourceLoader.exists(FIXED):return false
	var packed:=load(FIXED) as PackedScene
	if packed==null:return false
	solid_fixed=packed.instantiate()
	hub.add_child(solid_fixed)
	placard(hub,"front",["岭川市绿化养护站","LINGCHUAN NURSERY"],Vector3(.68,2.358,15.346),0.,.00235,108,Color("#d8b884"))
	placard(hub,"notice",["夜班请走内侧","NIGHT SHIFT   /   KEEP INSIDE"],Vector3(.68,2.098,15.346),0.,.00149,91,Color("#e2d3b0"))
	brace(hub,Vector3(.68,2.222,15.224),Vector3(3.16,.63,.12))
	var sample:=body(hub,Vector3(-2.861,1.378,13.56),Vector3(1.972,2.381,.081),"OldGlazedVestibule")
	sample.rotation.y=.158
	opening_frost=T.glaz(6.62)
	opening_frost.set_shader_parameter("vestibule",true)
	var leaf:=MeshInstance3D.new()
	var grime:=QuadMesh.new()
	grime.size=Vector2(1.887,1.850)
	leaf.mesh=grime
	leaf.position=Vector3(0.,.218,.047)
	leaf.material_override=opening_frost
	leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sample.add_child(leaf)
	for edge in [-1.,1.]:
		T.cube(sample,"AgedJamb",Vector3(.971*edge,.0,.009),Vector3(.098,2.42,.149),m(T.STEEL))
		T.cube(sample,"Sill",Vector3(.0,.218+.943*edge,.009),Vector3(1.96,.061,.139),m(T.SHINE))
	T.cube(sample,"LowerPlinth",Vector3(.0,-.926,.004),Vector3(1.927,.502,.118),m(T.GUTTER))
	T.cube(sample,"NarrowRail",Vector3(.0,-.345,.049),Vector3(1.926,.043,.05),m(T.STEEL))
	T.cube(sample,"RailPawl",Vector3(.702,-.285,.085),Vector3(.136,.086,.068),m(T.BRASS))
	placard(hub,"A",["育苗架 · 北窗","SEED RACKS   /   NORTH"],Vector3(-.59,1.647,11.433),0.,.00138,98,Color("#d8c69d"))
	brace(hub,Vector3(-.59,1.595,11.348),Vector3(1.44,.32,.058))
	placard(hub,"B",["低苗床 · 南窗","SEED TROUGH   /   SOUTH"],Vector3(1.574,1.65,-2.587),0.,.00130,98,Color("#d4c9a7"))
	brace(hub,Vector3(1.574,1.595,-2.665),Vector3(1.44,.32,.051))
	placard(hub,"cabinet",["扣柜　17","SEALED   17"],R.POT+Vector3(.0,.731,.366),0.,.00148,101,Color("#e4c29a"))
	placard(hub,"south",["南门 · 交班","SOUTH DOOR   /   RELIEF"],Vector3(.61,2.688,-24.62),0.,.00193,102,Color("#decbbb"))
	brace(hub,Vector3(.61,2.672,-24.752),Vector3(2.66,.48,.087))
	for i in 2:
		var v:Vector3=R.STOP[i]
		var pane:=body(hub,Vector3(v.x,1.131,v.z),Vector3(.091,2.078,6.37),"RollingScreen%d"%i)
		var metal:=m(T.SHUTTER)
		metal.albedo_color=Color("#475754") if i==0 else Color("#5b5750")
		shutters.append(T.cube(pane,"SolidShutter",Vector3.ZERO,Vector3(.085,2.076,6.35),metal))
		for s in [-1.,1.]:
			T.cube(pane,"MechCap",Vector3(.0,.0,3.176*s),Vector3(.14,2.108,.045),m(T.EDGE))
			T.cube(pane,"SafeSideHandle",Vector3(.074,-.124,2.831*s),Vector3(.106,.232,.05),m(T.BRASS))
			T.cube(pane,"TrackBearing",Vector3(.0,1.077,2.814*s),Vector3(.148,.144,.147),m(T.STEEL))
			for j in 7:
				T.cube(pane,"RolledFold",Vector3(.0,-.94+float(j)*.302,0.),Vector3(.103,.015,6.312),m(T.STEEL if j%2==0 else T.SHINE))
		for j in 5:T.cube(pane,"Rivet",Vector3(.059,-.36+j*.16,3.097),Vector3(.016,.017,.017),m(T.EDGE))
		placard(pane,"panel%d"%i,["不透挡帘","SOLID SCREEN"],Vector3(.056,.321,1.81),PI*.5,.00149,97,Color("#c8b997"))
		screens.append(pane)
		watch(hub,i)
	gate=body(hub,Vector3(.612,1.104,-24.839),Vector3(2.234,2.232,.143),"SouthDoor")
	for s in [-1.,1.]:
		T.cube(gate,"DoorSkin",Vector3(.545*s,.0,.006),Vector3(1.079,2.22,.11),m(T.MATTE))
		T.cube(gate,"MetalStile",Vector3(1.102*s,.0,.026),Vector3(.072,2.25,.113),m(T.SHINE))
		T.cube(gate,"PushBar",Vector3(.544*s,-.073,.122),Vector3(.904,.053,.123),m(T.EDGE))
		T.cube(gate,"Pane",Vector3(.541*s,.378,.066),Vector3(.413,.606,.028),m(T.NIGHT))
		T.cube(hub,"FixedFrame",Vector3(.612+1.17*s,1.366,-24.821),Vector3(.14,2.74,.263),m(T.STEEL))
	T.cube(hub,"AboveDoor",Vector3(.612,2.462,-24.863),Vector3(2.44,.45,.272),m(T.GUTTER))
	water=solid_fixed.get_node("MoisturePot") as MeshInstance3D
	damp=water.material_override.duplicate()
	water.material_override=damp
	var light:=OmniLight3D.new()
	light.name="FixedCabinetPearl"
	light.position=Vector3(2.02,2.167,-16.93)
	light.light_color=Color("#ffd29d")
	light.light_energy=.78
	light.omni_range=5.0
	light.omni_attenuation=1.25
	hub.add_child(light)
	fixture_lights.append(light)
	var extra:=OmniLight3D.new()
	extra.position=Vector3(.58,2.92,15.59)
	extra.light_color=Color("#ffe8bc")
	extra.light_energy=.89
	extra.omni_range=7.2
	hub.add_child(extra)
	fixture_lights.append(extra)
	var fill:=OmniLight3D.new()
	fill.position=Vector3(.61,2.637,-23.56)
	fill.light_color=Color("#bdc9cf")
	fill.light_energy=.61
	fill.omni_range=6.22
	hub.add_child(fill)
	fixture_lights.append(fill)
	hand=Node3D.new()
	hand.name="FieldSleeve"
	eye.add_child(hand)
	hand.position=Vector3(.31,-.295,-.593)
	hand.rotation.z=-.19
	var sleeve:=m(T.SLATE)
	sleeve.albedo_color=Color("#58615d")
	var jacket:=T.cube(hand,"Cuff",Vector3(.016,-.129,.088),Vector3(.123,.244,.12),sleeve)
	jacket.rotation.x=-.46
	for i in 3:
		T.cube(jacket,"Seam",Vector3(-.034+.027*i,.057,-.064),Vector3(.014,.007,.007),m(T.EDGE))
	var glove:=m(T.BLACK)
	glove.albedo_color=Color("#5b4936")
	var fist:=T.cube(hand,"GlovedHand",Vector3(.0,-.01,.014),Vector3(.100,.11,.094),glove)
	fist.rotation.x=-.26
	return true

func placard(parent:Node3D,k:String,lines:Array,p:Vector3,yaw:float,pixel:float,size:int,color:Color)->void:
	var a:=Label3D.new()
	a.name="Sign"+k
	a.position=p
	a.rotation.y=yaw
	a.pixel_size=pixel
	a.font_size=size
	a.modulate=color
	a.outline_size=1
	a.outline_modulate=Color("#312d23")
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.double_sided=false
	parent.add_child(a)
	texts.append(lines)
	names.append(k)
	placards.append(a)

func brace(p:Node3D,at:Vector3,size:Vector3)->void:
	T.cube(p,"Enamel",at,size,m(T.PLANTBOX))
	for xx in [-1.,1.]:
		T.cube(p,"Rim",at+Vector3(xx*(size.x*.5-.014),.0,size.z*.504),Vector3(.019,size.y*.9,.009),m(T.BRASS))

func body(hub:Node3D,p:Vector3,s:Vector3,label:String)->AnimatableBody3D:
	var a:=AnimatableBody3D.new()
	a.name=label
	a.collision_layer=3
	a.collision_mask=0
	a.sync_to_physics=false
	var c:=CollisionShape3D.new()
	var block:=BoxShape3D.new()
	block.size=s
	c.shape=block
	a.add_child(c)
	hub.add_child(a)
	a.position=p
	return a

func watch(hub:Node3D,i:int)->void:
	var a:=Node3D.new()
	a.name="FrostShadow%d"%i
	var flat:=m(T.BLACK)
	flat.albedo_color=Color("#102026")
	flat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var edge:=m(T.SHUTTER)
	edge.albedo_color=Color("#27414a")
	edge.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var chest:=T.cube(a,"CoatShade",Vector3(.0,.037,.040),Vector3(.011,.937,.37),flat)
	chest.rotation.x=.047 if i==0 else -.056
	var bulb:=MeshInstance3D.new()
	var r:=SphereMesh.new()
	r.radial_segments=12
	r.rings=6
	r.radius=.5
	r.height=1.
	bulb.mesh=r
	bulb.position=Vector3(.02,.595,.015)
	bulb.scale=Vector3(.011,.344,.254)
	bulb.material_override=flat
	bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulb.name="ShadowHead"
	a.add_child(bulb)
	var neck:=T.cube(a,"Neck",Vector3(.002,.401,.026),Vector3(.013,.171,.191),flat)
	neck.rotation.x=.20
	for s in [-1.,1.]:
		var shoulder:=T.cube(a,"Shoulder",Vector3(.001,.325,.191*s+.027),Vector3(.012,.168,.208),flat)
		shoulder.rotation.x=s*.41
		var sleeve:=T.cube(a,"Sleeve",Vector3(.002,.095,.227*s+.054),Vector3(.013,.372,.13),flat)
		sleeve.rotation.x=-s*.249
		var shin:=T.cube(a,"Hem",Vector3(.0,-.476,.111*s+.052),Vector3(.01,.394,.135),flat)
		shin.rotation.x=s*.11
		T.cube(a,"WornCoatSeam",Vector3(.012,.11,.077*s),Vector3(.005,.341,.012),edge)
	hub.add_child(a)
	shadows.append(a)
	silhouettes.append(flat)

func language(en:bool)->void:
	for i in placards.size():placards[i].text=texts[i][int(en)]

func sync(q:R,tuck:float,ground_speed:float,crouch:bool)->void:
	opening_frost.set_shader_parameter("sweep",smoothstep(.81,2.91,q.time))
	for i in screens.size():
		var p:Vector3=R.STOP[i]
		p.y=1.131
		p.z+=6.33*(1.-q.opening(i))
		screens[i].position=p
		var age:=q.time
		var center:Vector3=R.LOOKER[i]
		var slide:float=(1.-smoothstep(.34,2.45,age))*-2.11 if i==0 else .0
		var press:=smoothstep(R.PEEK,R.TIMEOUT,q.heat) if q.look_at==i else .0
		shadows[i].position=Vector3(-4.955,1.223+.049*press,center.z+slide+.121*sin(age*.61+i))
		shadows[i].rotation.x=.043*sin(age*.69+i)-press*.112
		var from:=Color("#152229")
		var close:=Color("#071218") if not reduced else Color("#101e24")
		silhouettes[i].albedo_color=from.lerp(close,press)
		shadows[i].scale=Vector3(1.,1.+press*.136,1.+press*.218)
	ceramic_height=lerpf(.764,.132,q.sip())
	damp.set_shader_parameter("damp_height",ceramic_height)
	gate.position.y=1.104+2.46*q.gate()
	var enough:=minf(.017,ground_speed*.004)
	hand.position=Vector3(.311,-.284+sin(q.time*11.3)*enough-.207*tuck,-.593-(.105 if crouch else .0))
	if reduced:hand.position.y=-.284-.207*tuck
	hand.rotation.z=-.19+.409*tuck
