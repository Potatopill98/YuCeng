extends RefCounted
## Bell lines start the wave. The shape follows the *walked* path, never a
## map projection across a locked grille. No player profile or random clock.
const START:=Vector3(0,0,3.924)
const WALK:=3.97
const RUN:=7.38
const OPEN:=3.163
const HEIGHT:=1.78
const RADIUS:=.294
const WIDE:=4.93
const MID:=2.57
const OFFSET:=39.
const N:=10
const BEGIN:=[13.,59.,105.]
const SPEED:=[5.59,5.86,6.18]
const CLOSE:=[1.,15.,28.]
const TRAVEL:=[13.,27.,39.]
const WRONG:=[1.,-1.,-1.,1.,1.,-1.]
const WARN:=.94
const FALL:=.898
const CHECK:=.505
const CAT:=Vector3(-.47,1.633,-151.88)
const END:=155.793
var heights:Array[float]=[]
var clocks:Array[float]=[]
var count:Array[int]=[]
var secured:=[false,false,false]
var sample_done:=false
var all_time:=0.
var stage:=0
var in_run:=false
var failures:=0
var rest:=0.
var respawn:=false
var seconds:=0.
var hunter:=Vector3.ZERO
var approach:=.0
var stride:=.0
var angle:=.0
var following:Array[Vector3]=[]
var cursor:=0
var events:Array[Array]=[]
var threshold_events:=0
var safety_ticks:=0
var rebounding:=false
var clockwork:=-1.
var twist:=0.
var paw:=0.
var sign_angle:=.0
var seen:=false
var witnessed:=.0
var finished:=false
var before:=.0
var saw_before:=false
var cue:=0
var steps:=0
func _init()->void:
	for i in N:
		heights.append(OPEN)
		clocks.append(-1.)
		count.append(0)
static func lane(i:int)->float:
	if i==0 or i%3==0:return 0.
	return WRONG[((i-1)/3)*2+(i-1)%3]*MID
static func line(i:int)->float:
	if i==0:return 5.
	return float(BEGIN[(i-1)/3])+float(TRAVEL[(i-1)%3])
static func width(i:int)->float:
	return 6.84 if i%3==0 else 4.62
static func latch(i:int)->Vector3:return Vector3(lane(i),0.,-line(i))
static func over(i:int,p:Vector3)->bool:
	var diff:=p-latch(i)
	return absf(diff.x)<width(i)*.5+.424 and absf(diff.z)<.778
static func advance_point(i:int)->Vector3:
	return Vector3(0.,0.,-float(BEGIN[i])+3.95)
func hit(index:int,point:Vector3)->void:
	events.append([index,point])
func strike(i:int)->void:
	if clocks[i]<.0:
		clocks[i]=.0
		count[i]=3
		hit(0,latch(i)+Vector3.UP*2.6)
func advance_gate(i:int,p:Vector3,dt:float)->void:
	if clocks[i]<0.:return
	if i==0 and sample_done:return
	var t:=clocks[i]
	var next:=t+dt
	var refuge:=i>0 and i%3==0
	var clamp_hold:=false
	# The refuge roller always retains a full standing aperture until the
	# whole body is downstream. No timed cutoff at any section exit.
	if refuge and not secured[i/3-1]:
		next=minf(next,WARN+FALL)
		clamp_hold=true
	var drop:=smoothstep(WARN,WARN+FALL,next)
	var bottom:=lerpf(OPEN,2.394 if refuge else 0.,drop)
	if refuge and next>WARN+FALL:
		bottom=lerpf(2.394,.0,smoothstep(WARN+FALL,WARN+FALL+.547,next))
	if i==0 and next>WARN+FALL+.64:
		bottom=OPEN*smoothstep(WARN+FALL+.64,WARN+FALL+1.461,next)
	if refuge and secured[i/3-1] and -p.z<line(i)-.778:
		# A player can *return* before the grille has landed. In that case
		# keep the same break available rather than marooning the player.
		next=WARN+FALL
		bottom=2.394
	if bottom<heights[i] and over(i,p):
		# Braking holds at true height; a runner who steps away does not
		# receive a jump in the animation. Gate resumes from its old phase.
		safety_ticks+=1
		if i==0 and t>=WARN and t<WARN+FALL:
			# The introductory curtain must never require deliberate retreat.
			# Reopen from contact instead of leaving an infinite wait.
			if not rebounding:hit(4,latch(i)+Vector3.UP*1.57)
			rebounding=true
		else:return
	if i==0 and rebounding:
		bottom=move_toward(heights[i],OPEN,dt*3.15)
		if bottom>=OPEN:next=WARN+FALL+1.462
	if i==0 and next>=WARN+FALL+1.461:
		sample_done=true
		bottom=OPEN
	if i==0 and not rebounding and t<WARN+FALL+.64 and next>=WARN+FALL+.64:hit(4,latch(i)+Vector3.UP*1.6)
	var remaining:=3 if next<.291 else (2 if next<.595 else (1 if next<WARN else 0))
	if count[i]>remaining and remaining>0:hit(1,latch(i)+Vector3.UP*3.)
	if t<WARN and next>=WARN:hit(2,latch(i)+Vector3.UP*2.8)
	if bottom<=.00001 and heights[i]>.00001 and not clamp_hold:hit(3,latch(i)+Vector3.UP*.19)
	count[i]=remaining
	heights[i]=maxf(0.,bottom)
	clocks[i]=next

func initiate(p:Vector3)->void:
	in_run=true
	seconds=.0
	stride=.0
	steps=0
	approach=6.02
	angle=.0
	hunter=Vector3(p.x,.0,p.z+approach)
	following.clear()
	cursor=0
	following.append(Vector3(p.x,.0,p.z))
	hit(5,Vector3(.0,3.28,-float(BEGIN[stage])))
func pursue(dt:float,p:Vector3)->void:
	seconds+=dt
	var contact:=Vector3(p.x,.0,p.z)
	var to:=following[-1]
	var add:=to.distance_to(contact)
	if add>.008:
		following.append(contact)
		approach+=add
	var budget:float=dt*lerpf(float(SPEED[stage]),9.42,smoothstep(8.5,12.,seconds))
	var was:=stride
	while budget>.0 and cursor<following.size():
		var dest:=following[cursor]
		var dist:=hunter.distance_to(dest)
		if dist>.0001:
			var motion:=dest-hunter
			angle=lerp_angle(angle,atan2(-motion.x,-motion.z),minf(1.,dt*15.))
		var travel:=minf(dist,budget)
		if dist<.00001 or dist<=budget:
			hunter=dest
			cursor+=1
		else:hunter=hunter.move_toward(dest,budget)
		budget-=travel
		approach-=travel
		stride+=travel
	if int(stride/1.793)>int(was/1.793):
		hit(6+steps%2,hunter+Vector3.UP*.16)
		steps+=1
	# Proximity and the traversed length both have to agree; no captures
	# across a thin stall wall, or past the edge of a different lane.
	if approach<=.56 and hunter.distance_to(contact)<.71:caught(contact)
	if cursor>1024:
		following=following.slice(cursor)
		cursor=0
func caught(p:Vector3)->void:
	if not in_run:return
	failures+=1
	rest=1.568
	in_run=false
	hit(8,p+Vector3.UP*1.42)
func rewind()->void:
	for j in 3:
		var i:=1+3*stage+j
		clocks[i]=-1.
		heights[i]=OPEN
		count[i]=0
	rest=0.
	seconds=0.
	approach=0.
	following.clear()
	respawn=true
func story(dt:float,s:float)->void:
	if clockwork<0.:
		if s<147.617:return
		clockwork=0.
		hit(10,CAT+Vector3.UP*.35)
	clockwork+=dt
	twist=smoothstep(.535,1.682,clockwork)
	sign_angle=smoothstep(1.786,2.399,clockwork)
	paw=0.
	if clockwork>=1.891:
		# A small stutter in the second beckon; no repeated invitation loop.
		var x:=clampf((clockwork-1.891)/1.12,0.,2.)
		paw=sin(x*PI)*sin(x*PI)*.916
	if clockwork>=1.728 and cue==0:
		hit(11,CAT+Vector3.RIGHT*1.168)
		cue=1
	if clockwork>=2.334 and cue==1:
		hit(12,CAT)
		cue=2
	if clockwork>=3.451 and cue==2:
		hit(12,CAT)
		cue=3
func observe(dt:float,unobstructed:bool)->void:
	if clockwork<0. or seen:return
	if clockwork<.535:
		before=before+dt if unobstructed else 0.
		if before>=.085:saw_before=true
	if unobstructed and twist>.97 and paw>.27:witnessed+=dt
	else:witnessed=0.
	if saw_before and witnessed>.112:seen=true
func advance(dt:float,p:Vector3)->void:
	if finished or respawn:return
	all_time+=dt
	if rest>.0:
		rest=maxf(.0,rest-dt)
		if rest==0.:rewind()
		return
	var s:=-p.z
	if clocks[0]<.0 and s>=-3.247:strike(0)
	if stage<3:
		var d:float=s-float(BEGIN[stage])
		if not in_run and d>=0.:initiate(p)
		if in_run:
			for j in 3:
				if d>=float(CLOSE[j]):strike(1+3*stage+j)
			if d>OFFSET+.797:
				secured[stage]=true
				in_run=false
				threshold_events+=1
				hit(9,latch(3*stage+3)+Vector3.UP*1.427)
				stage+=1
			else:pursue(dt,p)
	else:
		story(dt,s)
		if s>END and p.x>2.07:finished=true
	for i in N:
		if clocks[i]>=0.:advance_gate(i,p,dt)