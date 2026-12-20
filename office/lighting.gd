extends RefCounted

# Live tubes, emergency circuits and the room environment share a single envelope.
const ALERT = Color("ff2317")
var alarm = 0.
var night = 0.
var voltage = 1.
var reduced = false
var cotton=false
var brightness = 1.
var red_glass = StandardMaterial3D.new()
var tubes = {}
var was_chasing = false
var static_key = []
var day_tint := PackedColorArray()
var day_power := PackedFloat32Array()

# One profile per existing fitting, chosen at construction, never by camera distance.
# [phosphor, reflected pool]. Keep the counter bright; the trough is
# BETWEEN the signs and the switch. A lamp that is on must still read as on.
func _fitting_profile(pos:Vector3, normal:Color):
	var x = absf(pos.x)
	var west = pos.x < 0.
	if x<1.:
		if pos.z>8.: return [normal,1.]
		if pos.z>2.: return [Color("fff4cf"),1.03]
		if pos.z>-2.: return [Color("e5ebd6"),.66]
		if pos.z>-8.: return [Color("d4e7de"),.73]
		return [Color("c9d6ce"),.32]
	if absf(pos.z)<1.:
		if x<8.:
			return [Color("deede0"),.87] if west else [Color("fff0c2"),.78]
		if x<12.:
			return [Color("bed3cf"),.24] if west else [Color("ebd3a9"),.34]
		return [Color("d5e2db"),.49] if west else [Color("e9e3c8"),.57]
	if x<8. and pos.z>3.:
		return [Color("dfebdc"),.65] if west else [normal,.85]
	if x>12.:
		return [Color("d9dfce"),.54]
	return [normal,.74]

func fixture(g,mount,zone,pt):
	# Each fitting has a short caged pilot lamp fed from a separate circuit.
	var at = Vector3(0,-.107,.73)
	g.box(mount,at,Vector3(.553,.069,.21),"39382c")
	var lens = g.box(mount,at+Vector3(0,-.053,0),Vector3(.484,.062,.14),"872526",-1,false,.1)
	lens.material_override = red_glass
	for x in [-.216,-.108,0.,.108,.216]:
		g.box(mount,at+Vector3(x,-.063,0),Vector3(.012,.077,.158),"524638")
	if zone>=0:
		var emergency = g.light(g,pt+Vector3(0,-.395,.63),"ff240e",0.,6.4)
		emergency.omni_attenuation = 1.32
		emergency.visible = false
		g.warning_lights.append([emergency,zone])

func prepare(g):
	red_glass.emission_enabled = true
	red_glass.albedo_color = Color("65120d")
	red_glass.emission = ALERT
	red_glass.emission_energy_multiplier = .045
	day_tint.clear()
	day_power.clear()
	tubes.clear()
	for row in g.lights:
		var nominal:Color = row[4]
		var profile = _fitting_profile(row[0].position,nominal)
		day_tint.append(profile[0])
		day_power.append(profile[1])
		# Two nominal glass colors, each with at most one tired variant.
		# No change to the existing five-field lamp and circuit records.
		var tired:bool = profile[1]<.40
		var key = nominal.to_rgba32()*2+int(tired)
		if not tubes.has(key):
			var mat = row[1].get_child(0).material_override.duplicate()
			tubes[key] = [mat,nominal,.48 if tired else 1.]
		for mesh in row[1].get_children():
			mesh.material_override = tubes[key][0]
	apply(g,0.)

func update(g,r,dt):
	var awake = r.noise_count>0 and r.awake_at>=0.
	var age = maxf(0.,r.time_passed-r.awake_at)
	night = smoothstep(0.,.48,age) if awake else 0.
	var chase = r.alarm_on()
	if chase and not was_chasing:
		g.sound("relay",null,-14. if reduced else -9.)
	was_chasing = chase
	if not awake: alarm=0.
	var transition = (.54 if reduced or cotton else .116) if chase else 1.65
	alarm = move_toward(alarm,1. if chase else 0.,dt/transition)
	# One brief voltage sag at first appearance, then a steady dim scene. No strobe.
	voltage = 1.
	if awake and not reduced and not cotton and age<.85:
		voltage -= .58*smoothstep(0.,.135,age)*(1.-smoothstep(.16,.8,age))
	var key = [alarm,night,voltage,g.enabled_count,reduced,brightness]
	if key==static_key and (alarm==0. or reduced): return
	static_key = key
	apply(g,r.time_passed)

func apply(g,clock):
	var red = smoothstep(0.,1.,alarm)
	var hot = red*(.59 if cotton else .7 if reduced else 1.)
	var alert_tint=Color("ffb562") if cotton else ALERT
	red_glass.emission=alert_tint
	var breathe = 1. if reduced or cotton else 1.+.09*sin(clock*4.1)
	var energy = lerpf(.92,.68,night) if cotton else lerpf(.8,.265,night)*voltage
	g.env.ambient_light_energy = (.18 if cotton else lerpf(.049,.019,night))*brightness
	g.env.ambient_light_color = Color("ffe5ba").lerp(Color("c6cec9"),night).lerp(Color("ff9875"),hot)
	g.env.tonemap_exposure = (1.08 if cotton else .92)*brightness
	g.env.fog_density = (.022 if cotton else lerpf(.030,.043,night))
	g.env.fog_light_color = Color("a5ac91").lerp(Color("747867"),night).lerp(alert_tint if cotton else Color("e0301b"),hot)
	g.env.fog_light_energy = lerpf(.089,.069,night)+.027*red
	for i in g.lights.size():
		var row = g.lights[i]
		var bulb = row[0]
		# Fade the daytime imbalance out as night takes over. No extra
		# animation, movers or shadow maps; original alarm and power survive.
		var power = lerpf(day_power[i],1.,night)
		bulb.light_color = day_tint[i].lerp(row[4],night).lerp(alert_tint,hot)
		bulb.light_energy = row[3]*lerpf(energy*power,.94*breathe,red)
	for key in tubes:
		var glass = tubes[key]
		var mat = glass[0]
		var color = glass[1]
		mat.albedo_color = color.lerp(alert_tint if cotton else Color("ad0d09"),hot)
		mat.emission = color.lerp(alert_tint if cotton else Color("ff291a"),hot)
		mat.emission_energy_multiplier = lerpf(3.25*energy*lerpf(glass[2],1.,night),1.98*breathe,red)
	red_glass.emission_energy_multiplier = .04+red*3.3*breathe
	for item in g.warning_lights:
		var on = item[1]<g.enabled_count and red>.002
		item[0].visible = on
		item[0].light_color=alert_tint if cotton else Color("ff240e")
		if on: item[0].light_energy = .84*hot*breathe
	for i in g.switch_lights.size():
		var power = .16 if i<g.enabled_count else .46
		g.switch_lights[i].light_energy = lerpf(.51,power,night)
		g.switch_lights[i].light_color = Color("ffbb6c").lerp(Color("ff5739"),hot*.8)
