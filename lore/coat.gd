extends RefCounted

# Static visual reprise, not a pickup. +Z is the face of the baked fabric.
# These are the exposed ends of solid cabinet rows, never their door faces.
const FABRIC = preload("res://lore/three_stitches.res")
const KEY = ^"ThreeStitches"

static func hang(wall:Node3D, index:int) -> MeshInstance3D:
	if wall==null or index not in [2,4]: return null
	var existing=wall.get_node_or_null(KEY)
	if existing: return existing as MeshInstance3D
	var cloth:=MeshInstance3D.new()
	cloth.name="ThreeStitches"
	cloth.mesh=FABRIC
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if index==2:
		# East side of locker 121. Main camera sees layers 1+4, mirror 1+2.
		cloth.position=Vector3(-1.806,1.52,10.05)
		cloth.rotation.y=PI*.5
		cloth.layers=4
		cloth.visibility_range_end=5.4
	else:
		# First cabinet left of the basement entrance. A shorter range keeps
		# opposite-side vectors toward the return gate out of the sightline.
		cloth.position=Vector3(-5.48,1.52,-16.917)
		cloth.visibility_range_end=6.
	wall.add_child(cloth)
	return cloth

