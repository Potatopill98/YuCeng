extends RefCounted
## Canonical live first-person pose, shared by the existing office-family runtime.
## Callers still own simulation, input, and when chapter-authored poses take over.
## Return the eye offset for the existing authored overrides.
const FIRST_PERSON_FOV := 71.
const GROUND_PACE_PER_METRE := 4.68
var _body_tracking := false
var _body_position := Vector3.ZERO
var _body_in_air := false
var _body_impact := 0.
var _body_pace := 0.

static func landing_impact(impact: float, was_air: bool, air: bool, down: bool, dt: float) -> float:
	return 1. if was_air and not air and not down else move_toward(impact,0.,dt*5.5)

static func has_ground_stride(distance: float, down: bool, air: bool, input_strength: float) -> bool:
	return distance<.65 and not down and not air and input_strength>.1

static func ground_stride_distance(distance: float, fast: bool, wide_view: bool, dt: float) -> float:
	return minf(distance,dt*((8. if fast else 4.2) if wide_view else (5. if fast else 2.7)))

static func blend_fov(cam: Camera3D, target: float, dt: float) -> void:
	cam.fov = lerpf(cam.fov,target,minf(1,dt*6.))

func tracks_body_frame() -> bool:
	return _body_tracking

func end_body_tracking() -> bool:
	var before := _body_tracking
	_body_tracking=false
	_body_in_air=false
	_body_impact=0.
	return before

func apply_body_frame(cam: Camera3D, feet: Vector3, pitch: float, yaw: float, st: Dictionary,
		input_strength: float, screen_time: float, comfort: bool, dt: float) -> void:
	# The character parent already carries its actual height, including leaps,
	# slopes and high floors. Only the eye offset is local to that parent.
	var followed := _body_tracking and _body_position.distance_to(feet)<=1.
	var planar := Vector2(feet.x-_body_position.x,feet.z-_body_position.z)
	var air: bool=st.air and not st.down
	_body_impact=landing_impact(_body_impact if followed else 0.,followed and _body_in_air,air,st.down,dt)
	if followed and has_ground_stride(planar.length(),st.down,air,input_strength):
		_body_pace+=ground_stride_distance(planar.length(),st.fast,false,dt)*GROUND_PACE_PER_METRE
	_body_position=feet
	_body_in_air=air
	_body_tracking=true
	apply_playing_frame(cam,Vector3.ZERO,0.,pitch,yaw,st,air,_body_impact,_body_pace,screen_time,false,comfort,dt)

static func apply_playing_frame(cam: Camera3D, current: Vector3, foot_height: float, pitch: float,
		look_yaw: float, st: Dictionary, air: bool, impact: float, pace: float, screen_time: float,
		wide_view: bool, comfort: bool, dt: float) -> float:
	var bob=0. if air or comfort else .017*sin(pace)*(1.-.77*st.crouch)
	var eye=1.598+foot_height-.47*st.crouch-.053*impact+bob+.003*cos(screen_time*2)
	cam.position = current+Vector3(0,foot_height+.54 if st.down else eye,0)
	cam.rotation = Vector3(pitch,look_yaw,-.29 if st.down else 0. if comfort else .003*cos(pace*.5))
	blend_fov(cam,(81. if comfort else 91. if st.fast else 81.) if wide_view else (76. if st.fast else FIRST_PERSON_FOV),dt)
	return eye
