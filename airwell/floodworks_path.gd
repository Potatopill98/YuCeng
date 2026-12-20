extends RefCounted
## Shared survey line in horizontal metres (x, z). The fixed landing points are
## straight. Both wind rules and construction sample the same centreline.
const RUNS := [
	[Vector2(7.20,-28.30),Vector2(7.20,-39.8),Vector2(7.20,-48.2),
	 Vector2(5.53,-52.6),Vector2(5.53,-58.0),Vector2(7.20,-62.2),
	 Vector2(7.20,-83.30)],
	[Vector2(10.06,-91.80),Vector2(10.28,-94.4),Vector2(8.52,-98.9),
	 Vector2(8.52,-105.9),Vector2(10.28,-110.6),Vector2(10.28,-121.8),
	 Vector2(12.01,-125.7),Vector2(12.01,-130.6),Vector2(10.28,-135.5),
	 Vector2(10.28,-148.25)],
	[Vector2(5.,-157.05),Vector2(5.,-160.6),Vector2(6.91,-164.3),
	 Vector2(6.91,-169.4),Vector2(5.,-173.5),Vector2(5.,-178.9),
	 Vector2(3.49,-182.8),Vector2(3.49,-185.7),Vector2(5.,-189.8),
	 Vector2(5.,-212.90)]
]

static func center_x(section:int,z:float) -> float:
	var points:Array = RUNS[section]
	for i in range(1,points.size()):
		var a:Vector2 = points[i-1]
		var b:Vector2 = points[i]
		if z >= b.y:
			return lerpf(a.x,b.x,clampf((z-a.y)/(b.y-a.y),0.,1.))
	return points[-1].x
