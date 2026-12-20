extends RefCounted

# A shallow silvered strip inside the 047 door. The gloved hand, unmarked
# pocket and delayed image are separate pieces behind the plane of the fare.
# No second live mirror, light, collider, player, ticket item or prompt.
const PROP = preload("res://bath/cabinet_silver.scn")
const HANGER = Vector3(0,.474,0)
const END = 2.82
var panel: Node3D
var tray: Node3D
var film: ShaderMaterial
var fare: Node3D
var echo: Node3D
var glove: Node3D
var cuff: Node3D
var coat: Node3D
var rest: Transform3D
var previous := -1.
var last_age := -1.

func build(g,x,z):
	panel=PROP.instantiate()
	g.add_child(panel)
	panel.position=Vector3(x,1.55,z+.353)
	film=ShaderMaterial.new()
	film.shader=preload("res://bath/silver.gdshader")
	film.set_shader_parameter("grain",g.grain)
	film.set_shader_parameter("centre",Vector2(panel.global_position.x,panel.global_position.y))
	for m in panel.get_children():
		m.layers=4
		if m.name not in [&"Tray",&"Fare"]: m.material_override=film
	tray=panel.get_node("Tray")
	echo=panel.get_node("Afterimage")
	glove=panel.get_node("Glove")
	cuff=panel.get_node("Cuff")
	fare=panel.get_node("Fare")
	var mark=g.label(fare,Vector3(.012,.003,.007),"04  岭川",.0008,"362d20",true)
	mark.layers=4
	mark.visibility_range_end=6.
	panel.visible=false
	fare.visible=false

func update(g,b,now:float,soft:bool):
	# The 121 coat is added by enter_floor *after* the room is built.
	# Swing the original fabric about its fixed hook, never a copy in glass.
	if not coat:
		coat=g.stage.get_node_or_null(^"ThreeStitches")
		if coat: rest=coat.transform
	if coat and (now<3.8 or previous<3.8 or now<previous-.3):
		var draft=smoothstep(.32,1.05,now)-smoothstep(1.05,2.03,now)
		draft+=.39*(smoothstep(2.03,2.62,now)-smoothstep(2.62,3.77,now))
		var lean=Basis(Vector3.RIGHT,-draft*(.082 if soft else .171))
		coat.transform=rest*Transform3D(lean,HANGER-lean*HANGER)
	previous=now
	if b.stage!=4:
		# A delayed ordinary update must not replay the pickup after LAN progress.
		if b.stage==3 and last_age>=0.: return
		if last_age>=0.:
			last_age=-1.
			panel.visible=false
			fare.visible=false
		var loose=b.stage==3 and b.released==3
		var crack=-.053*smoothstep(.07,.37,now-b.steam_at) if loose else 0.
		if g.cabinet.rotation.y!=crack: g.cabinet.rotation.y=crack
		return
	var age=clampf(now-b.opened_at,0.,END)
	if age<=last_age: return
	last_age=age
	g.cabinet.rotation.y=lerpf(-.053,-1.89,smoothstep(0.,.79,age))
	panel.visible=age>.24
	var slide=smoothstep(.32,.69,age)
	tray.position=Vector3(0,-.47,-.25*(1.-slide))
	film.set_shader_parameter("cleared",smoothstep(.47,1.,age)-.62*smoothstep(2.39,END,age))
	# The real stub leaves first. Its red band is on the opposite side of
	# the one behind the glass. Walking away never delays the transfer gate.
	fare.visible=age>.42 and age<1.54
	var take=smoothstep(.48,.99,age)
	var lower=smoothstep(1.05,1.54,age)
	fare.position=Vector3(-.011-.042*take+.18*lower,-.35+.277*take-.646*lower,.042+.083*slide+.122*take+.119*lower)
	fare.rotation=Vector3(-.12+.29*take-1.73*lower,.26*lower,-.058-.12*take+.31*lower)
	# The reflection hesitates, lifts a corner, then deliberately pockets
	# its paper. The pocket lip occludes it instead of a visibility pop.
	var raise_card=smoothstep(1.12,1.77,age)
	var across=smoothstep(1.64,2.03,age)
	var stow=smoothstep(1.97,2.41,age)
	var release=smoothstep(2.4,END,age)
	var x=.035+.065*raise_card-.226*across
	var y=-.223+.343*raise_card-.141*stow
	echo.position=Vector3(x,y,.0193-.0054*across)
	echo.rotation.z=.042+.24*raise_card-.32*across+.038*stow
	var grip=Vector2(x,y)+Vector2(.079,-.006).rotated(echo.rotation.z)
	grip=grip.lerp(Vector2(.191,-.216),release)
	glove.position=Vector3(grip.x,grip.y,.022)
	glove.rotation.z=.16*raise_card-.26*across-.35*release
	var wrist=grip+Vector2(.048,-.003).rotated(glove.rotation.z)
	var span=Vector2(.235,-.131)-wrist
	cuff.position=Vector3(wrist.x,wrist.y,.0202)
	cuff.rotation.z=span.angle()
	cuff.scale.x=span.length()
