extends RefCounted
## In-fiction airflow schedule; sectors are spatial, and signs use the physics clock.
const PERIOD := 6.0
const GUST_MAX := 7.15
const RANGES := [Vector2(.15,7.7), Vector2(-12.85,-5.35)]
var clock := 0.0
var valve_state := [false,false]

func update(dt:float) -> void:
	if is_finite(dt) and dt>0.0:
		clock = fposmod(clock+dt,PERIOD)

func phase(sector:int) -> float:
	return fposmod(clock+float(sector)*2.2,PERIOD)

func pulse(sector:int) -> float:
	var t := phase(sector)
	return smoothstep(.72,1.28,t)*(1.0-smoothstep(2.17,2.87,t))

func exposed(at:Vector3) -> bool:
	if valve_state[1] or absf(at.x)>6.8: return false
	for span:Vector2 in RANGES:
		if at.z>=span.x-.12 and at.z<=span.y+.12: return true
	return false

func sample(z:float) -> float:
	if valve_state[1]: return 0.0
	for i in RANGES.size():
		if z>RANGES[i].x and z<RANGES[i].y:
			var edge := smoothstep(0.0,.30,minf(z-RANGES[i].x,RANGES[i].y-z))
			var direction := (1.0 if i == 0 else -1.0) * (-1.0 if valve_state[0] else 1.0)
			return pulse(i)*edge*direction*GUST_MAX
	return 0.0

func accept(i:int) -> bool:
	if i<0 or i>1 or valve_state[i] or (i==1 and not valve_state[0]):
		return false
	valve_state[i] = true
	return true

func open() -> bool:
	return valve_state[0] and valve_state[1]