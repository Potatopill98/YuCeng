extends RefCounted
## Canonical first-person flashlight from the original Chapters 1-3 runtime.
## The owner mounts the returned light and controls its gameplay state.

static func make() -> SpotLight3D:
	var beam := SpotLight3D.new()
	beam.position = Vector3(.17,-.13,-.15)
	beam.spot_range = 16
	beam.spot_angle = 32
	beam.spot_angle_attenuation = 1.85
	beam.spot_attenuation = 1.18
	beam.light_color = Color("fff4d9")
	beam.light_energy = 4.75
	beam.shadow_enabled = true
	beam.visible = false
	return beam
