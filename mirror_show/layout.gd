extends RefCounted
# Each bit is a traversable edge, from the vestibule northwards.
const ACROSS=["1111","0110","1011","0101","1010","0111","1101"]
const NORTH=["11011","10101","00000","10111","11011","10110"]
const UNIT=3.4
const STARS=[-2,0,2]
var paths=AStar3D.new()
var width=5
var depth=7
var start=2
var finish=32

func center(id):
	return point(id%width-width/2,id/width)

func point(x,r):
	return Vector3(x*UNIT,0,-r*UNIT)

func index_at(p):
	return width*clampi(roundi(-p.z/UNIT),0,depth-1)+clampi(roundi(p.x/UNIT)+width/2,0,width-1)

func build(hall):
	for i in 35:paths.add_point(i,point(i%5-2,i/5))
	for r in 7:
		for col in 5:
			var x=col-2
			var here=point(x,r)
			var i=5*r+col
			hall.tile(here,r,col)
			if col==0:hall.wall(here+Vector3.LEFT*UNIT*.5,PI*.5)
			if r==0:hall.wall(here+Vector3.BACK*UNIT*.5,PI)
			if col==4 or ACROSS[r][col]=="0":
				hall.wall(here+Vector3.RIGHT*UNIT*.5,-PI*.5)
			else:paths.connect_points(i,i+1)
			if r==6 or NORTH[r][col]=="0":
				var role="plain"
				if r==2:role="star" if x in STARS else "velvet"
				if r==6 and x==0:role="exit"
				if r==0 and x==0:role="entrance"
				hall.wall(here+Vector3.FORWARD*UNIT*.5,0.,role,x)
			else:paths.connect_points(i,i+5)
	hall.finish()

# Randomized spanning tree, plus shortcuts outside the closing run.
# Use a private seed so the route survives a checkpoint retry.
func maze(number):
	width=[5,9,11,9,11][number]
	depth=[7,11,11,11,13][number]
	start=width/2
	finish=width*(depth-1)+start
	var rng=RandomNumberGenerator.new()
	rng.seed=41070+number*148
	var links=[]
	for i in width*depth:
		paths.add_point(i,center(i))
		if i%width>0:links.append([i,i-1])
		if i>=width:links.append([i,i-width])
	var roots=range(width*depth)
	var extra=width if number!=4 else 1
	while not links.is_empty():
		var edge=links.pop_at(rng.randi_range(0,links.size()-1))
		var a=roots[edge[0]]
		var b=roots[edge[1]]
		if a==b:
			if extra<=0 or rng.randf()>.23:continue
			extra-=1
		else:
			for j in roots.size():
				if roots[j]==b:roots[j]=a
		paths.connect_points(edge[0],edge[1])
	# Keep the opening of the last run clear for a short head start.
	if number==4:
		for j in 2:paths.connect_points(start+width*j,start+width*(j+1))

func render(hall,stations):
	for i in width*depth:
		var p=center(i)
		var col=i%width
		hall.tile(p,i/width,col)
		if col<width-1 and not paths.are_points_connected(i,i+1):
			hall.wall(p+Vector3.RIGHT*UNIT*.5,-PI*.5)
		if i<width*(depth-1) and not paths.are_points_connected(i,i+width):
			hall.wall(p+Vector3.FORWARD*UNIT*.5,0.)
		if col==0:boundary(hall,stations,i,PI*.5)
		if col==width-1:boundary(hall,stations,i,-PI*.5)
		if i<width:boundary(hall,stations,i,PI)
		if i>=width*(depth-1):boundary(hall,stations,i,0.)

func boundary(hall,stations,i,yaw):
	var p=center(i)+Vector3.FORWARD.rotated(Vector3.UP,yaw)*UNIT*.5
	var role="exit" if i==finish else ("booth" if stations.has(i) else "plain")
	var pane=hall.wall(p,yaw,role)
	if role=="booth":
		var st=stations[i]
		st.xf=Transform3D(Basis(Vector3.UP,yaw),p)
		st.pane=pane
		st.at=p+Vector3.UP*1.43
		hall.counter(st)
	elif role=="exit":hall.marker(Transform3D(Basis.IDENTITY,p),"离场")

func unlock(x):
	paths.connect_points(12+x,17+x)

func next_point(from,goal):
	var path=paths.get_point_path(index_at(from),index_at(goal))
	if path.size()<2:return goal
	# Turn only after clearing a corner with both shoulders.
	var center=path[0]
	var direction=(path[1]-center).normalized()
	var offset=from-center
	if absf(offset.cross(direction).y)>.54:return center
	return path[1]
