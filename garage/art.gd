extends RefCounted

# Municipal garage graphics, separate from route and multiplayer state.
static func pump_plate(g, x: float, number: int) -> void:
	var plate = g.box(g.stage, Vector3(x, 1.77, 7.028), Vector3(.42, .16, .02), "334945", 4)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glyph = g.label(g.stage, Vector3(x, 1.77, 7.041), "03 / P%d" % number, .00104, "d4cbb0", true, false)
	glyph.name = "PumpSerial_%d" % number

# The 221 recesses per grate are seen only from above. Reuse one
# top-face mesh instead of creating 442 full boxes and batching them later.
static func drains(g) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-110, 111):
		var center := x * .244
		var a := Vector3(center - .0185, 0., -.11)
		var b := Vector3(center + .0185, 0., -.11)
		var c := Vector3(center + .0185, 0., .11)
		var d := Vector3(center - .0185, 0., .11)
		for point in [a, b, c, a, c, d]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
	tool.index()
	var mesh := tool.commit()
	for z in [12.0, -9.6]:
		var slots := MeshInstance3D.new()
		slots.name = "DrainGrateSlots"
		slots.mesh = mesh
		slots.material_override = g.material(g.BLACK)
		slots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.stage.add_child(slots)
		slots.position = Vector3(0., .0105, z)
