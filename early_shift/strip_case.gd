extends RefCounted

# The tape is the raw evidence, not a waypoint pointing to the correct answer.
# A muted player has the same reference as one listening at the two phones.
const MOSS=Color("b4f5d6")
const INK=Color("112121f5")
const OCHRE=Color("ffd397")
const GRAY=Color("c4d3ca")
const MAP_GREEN=Color("016255")
const A=preload("res://office/annex.gd")

static func door(p,going_to):
	# Keep the compass aimed through real doors, never through the 3 m wall.
	if going_to==1:
		if p.x<7.8: return Vector3(8.94,0,2.24)
		if p.x<12.89:
			if p.z<7.17: return Vector3(9.23,0,7.75)
			return Vector3(16.82,0,7.76)
		return Vector3(16.96,0,3.08)
	var side=1 if p.x>=0. else -1
	if absf(p.x)>12.36:
		if p.z<7.12: return Vector3(side*16.65,0,7.72)
		if p.z>8.5: return Vector3(side*16.65,0,7.72)
		return Vector3(side*9.88,0,7.72)
	if going_to==2:
		if p.z>11.8: return Vector3(0,0,13.03)
		if absf(p.x)<7.84: return Vector3(side*9.04,0,2.24)
		return Vector3(side*9.04,0,13.03)
	if p.z>8. and absf(p.x)<8.1: return Vector3(side*9.05,0,13.01)
	if p.z>3.14 and absf(p.x)>7.5: return Vector3(side*9.05,0,2.23)
	return Vector3.ZERO

static func guide(b,u,g,p,t):
	if not g.guidance: return
	var target=-1
	var cabinet=-1
	match b.phase:
		b.CHECKIN,b.MASKED: target=b.CHECK
		b.WAITING: target=b.EXIT
		b.READY:
			if b.wired==b.zone: cabinet=b.zone
			elif b.left(t)<=0.: target=b.RING
		b.HOLD:
			if b.left(t)<=0.: target=b.RING
	if target<0 and cabinet<0: return
	if cabinet>=0 and g.focus_id>=6: return
	if target>=0 and target==g.focus_id: return
	var at=door(p,cabinet)
	if at==Vector3.ZERO and target>=0: at=b.POINTS[target]
	if cabinet>=0 and p.distance_to(at)<.65: at=A.point(2,10+cabinet*9)
	var delta=(at-p).rotated(Vector3.UP,-g.game.local_yaw)
	var d=Vector2(delta.x,delta.z).normalized()
	var tip=Vector2(800,450)+d*113.
	for side in [-1,1]: u.draw_line(tip,tip-d.rotated(.64*side)*16.,MOSS,3.,true)

static func tape(b,u,t,focus):
	var age=clampf(t-b.ring_at,0.,6.) if b.ring_at>=0. else 0.
	var x=149.
	var span=269.
	u.bar(39,171,397,168,INK)
	u.bar(39,171,4,168,MOSS)
	u.letters(57,202,"现场比对    /    "+["A","B","C"][b.zone],20,MOSS,u.g.level.heavy)
	u.letters(418,202,"%.1f  /  6 s"%age,17,GRAY,u.mono,1.)
	u.stroke(57,214,418,214,Color("536c64"))
	for i in 7:
		var tx=x+span*i/6.
		u.stroke(tx,220,tx,326,Color("49615b"))
	# A is the untimed-by-patrol example. Use only recorded field pulses as
	# vertical column markers; never color a line by the hidden correct answer.
	if b.zone==0:
		for field in b.BEATS[0]:
			if field>age: continue
			var guide_x=x+span*field/6.
			for y in range(224,327,11): u.stroke(guide_x,y,guide_x,mini(y+5,326),Color("d8a86ca0"),1.4)
	for j in 3:
		var y=238.+35.*j
		var tone=OCHRE if j==0 else MOSS
		if j==focus and j!=0: u.bar(48,y-15,385,31,Color("89c6ad29"))
		u.letters(56,y+7,"现场" if j==0 else b.line(j),20,tone,u.g.level.heavy)
		u.stroke(x,y,x+span,y,Color("81938f"))
		for k in b.BEATS[b.zone].size():
			var beat=b.mark(j,k)
			if beat>age: continue
			var px=x+span*beat/6.
			u.stroke(px-3,y,px-1,y-9,tone,2.3)
			u.stroke(px-1,y-9,px+1,y+9,tone,2.3)
			u.stroke(px+1,y+9,px+4,y,tone,2.3)
	if age>0. and age<6.: u.stroke(x+span*age/6.,218,x+span*age/6.,325,u.WHITE,1.4)

static func first_tape_hint(b,u,t):
	u.bar(39,349,397,78,INK)
	u.bar(39,349,4,78,OCHRE)
	u.letters(57,376,"同一竖线 = 同一拍",20,MOSS,u.g.level.heavy)
	u.letters(418,376,"余铃 %.1f 秒"%maxf(0.,b.left(t)),16,GRAY,u.g.level.font,1.)
	var next="等「现场」的两拍记完，再比较下两行。"
	if b.proof(t): next="两拍都对齐，才接那一路分机。"
	if b.left(t)<=0.: next="这轮铃停了，去右端「空台」再试铃。"
	u.letters(57,405,next,17,GRAY,u.g.level.font)

static func lane(b,u,t,y):
	var x=60.
	var w=354.
	var f=b.progress(t)
	var eta=b.scan_eta(t)
	var moving=b.phase==b.CROSS
	var safe=b.safe(t)
	var current=b.cover_at(f)
	var sweep=eta==0.
	var header="外勤    /    "+("棚内停留" if b.phase==b.HOLD and current>=0 else "原地待命" if b.phase==b.HOLD else "过廊中" if moving else "待发")
	u.bar(39,y,397,143,INK)
	u.bar(39,y,4,143,OCHRE if sweep else MOSS)
	u.letters(57,y+30,header,20,u.WHITE,u.g.level.heavy)
	u.letters(418,y+30,"余铃 %.1f 秒"%maxf(0.,b.left(t)),18,GRAY,u.g.level.font,1.)
	var tone=OCHRE if not safe or sweep else MOSS
	u.stroke(x,y+68,x+w,y+68,Color("8ca199"),2.)
	for j in b.COVERS[b.zone].size():
		var cover=b.COVERS[b.zone][j]
		var left=x+w*cover.x
		var span=w*(cover.y-cover.x)
		u.bar(left,y+44,span,32,Color("205c4a"))
		u.bar(left,y+41,span,3,MOSS)
		u.letters(left+span*.5,y+60,"%d 号棚"%(j+1),16,MOSS,u.g.level.font,.5)
	# Amber bracket = projected first/last positions during the next sweep.
	# Both tips under a single canopy means there is no need to hit HOLD.
	for win in b.SCANS[b.zone]:
		if t>b.ring_at+win.y: continue
		var a=f+maxf(0.,b.ring_at+win.x-t)/b.travel()
		var d=f+maxf(0.,b.ring_at+win.y-t)/b.travel()
		if a>=1.: break
		var x0=x+w*a
		var x1=x+w*minf(1.,d)
		u.stroke(x0,y+83,x1,y+83,OCHRE,2.)
		for edge in [x0,x1]: u.stroke(edge,y+78,edge,y+86,OCHRE,2.)
		break
	var pos=Vector2(x+w*f,y+68)
	u.draw_circle(pos,8,Color("0b1e1d"))
	u.draw_circle(pos,5.5,u.WHITE)
	var clock="灯已离开" if eta==INF else ("扫灯还剩 %.1f 秒"%b.scan_left(t) if sweep else "距扫灯 %.1f 秒"%eta)
	var line="等回灯" if not b.proof(t) else "等灯扫过" if sweep else "可以直行" if safe else "需进棚停留"
	if b.left(t)<(1.-f)*b.travel(): line="叫停后续铃"
	u.letters(56,y+112,clock,19,tone,u.g.level.heavy)
	u.letters(417,y+112,line,19,tone,u.g.level.heavy,1.)
	u.letters(56,y+134,"白点是外勤，黄线是直行时会被照到的路" if b.zone>0 else "白点是外勤。抵达右端，登记簿自动盖章",17,GRAY,u.g.level.font)

static func hud(b,u,g):
	var t=g.game.time_passed
	var p=g.game.peers[g.game.me].p
	u.text_on_screen(40,60,"05    /    早班已到    %d / 3"%b.zone,22,Color("ecd290"),0,g.level.heavy)
	guide(b,u,g,p,t)
	if b.phase in [b.CHECKIN,b.EVAC,b.WAITING,b.SIGNED]: return
	if b.phase==b.READY and b.wired==b.zone:
		if g.focus_id>=6:
			u.text_on_screen(800,205,"接通左侧「送」和右侧「收」    /    不必点亮每一格",21,MOSS)
		return
	if b.phase==b.READY:
		if b.ring_at>=0.:
			tape(b,u,t,g.focus_id)
			if b.zone==0: first_tape_hint(b,u,t)
			elif b.left(t)>0.: lane(b,u,t,349)
		return
	if b.phase in [b.CROSS,b.HOLD]:
		lane(b,u,t,171)
		return
	u.bar(39,173,397,92,Color("e3d8b9ef"))
	u.bar(39,173,6,92,u.SEAL)
	u.letters(56,207,b.NAMES[b.zone],22,u.INK,u.song)
	u.stroke(55,219,416,219,u.RULE)
	if b.phase==b.ECHO:
		u.letters(56,249,"听筒  "+b.echo_line()+"     /   现场未回灯",20,u.DIM,u.book)
	elif b.phase==b.MASKED:
		u.letters(56,249,"录像晚了三秒    /    左端断路",20,u.SEAL,u.song)
	else:
		u.letters(56,249,"本段退回    /    之前的印章仍有效",20,u.SEAL,u.song)

static func map(b,u,g):
	u.bar(-1800,-1200,5000,3400,Color(.013,.019,.012,.65))
	u.bar(277,125,1074,681,Color("100f0aa7"))
	u.bar(263,109,1074,681,Color("e6dfc8"))
	u.letters(309,181,"05    /    三秒回线",34,u.INK,u.song)
	u.letters(1290,179,"岭川市总务处    夜班专用",22,u.SEAL,u.book,1.)
	u.bar(309,198,980,2,u.SEAL)
	u.bar(309,203,980,1,u.SEAL)
	var o=Vector2(616,337)
	var px=11.3
	u.bar(351,244,530,463,Color("cfc6ad"))
	u.bar(350,337,532,225,Color("f1ead2"))
	for block in g.level.blocks:
		if block.position.y>=-.3: u.draw_rect(Rect2(o+block.position*px,block.size*px),Color(u.INK,.72))
	for j in 3:
		var v=A.point(2,10+j*9)
		var at=o+Vector2(v.x,v.z)*px
		var active=b.zone==j and b.phase==b.READY and b.wired==j
		u.bar(at.x-33,at.y-14,66,28,u.SEAL if active else MAP_GREEN if b.wired>j else u.INK)
		u.letters(at.x,at.y+6,["A 柜","B 柜","C 柜"][j],17,u.WHITE,u.song,.5)
	u.letters(616,615,"西侧回廊     /     总台背面     /     东侧回廊",20,u.INK,u.song,.5)
	u.letters(616,658,"交换机断线：旋转方片，接通左侧与右侧。",19,u.DIM,u.book,.5)
	u.letters(616,689,"A 柜常通。B 柜在东侧。C 柜从两边都能绕入。",18,u.DIM,u.book,.5)
	u.letters(616,275,"北    /    玻璃外是上一班，不计入联机人数",18,u.DIM,u.book,.5)
	for j in 3:
		var spot=Vector2(460+j*156,307)
		u.draw_circle(spot,17,u.SEAL if j==b.zone else u.DIM)
		u.letters(spot.x,313,["A","B","C"][j],20,u.WHITE,u.mono,.5)
		if j<b.zone: u.stroke(spot.x-23,324,spot.x+23,285,u.SEAL,3.)
	u.bar(532,335,168,4,u.INK)
	for i in b.POINTS.size():
		var p=o+Vector2((i-1.5)*72,12) if i<4 else o+Vector2(0,78)
		var here=(i==b.CHECK and b.phase in [b.CHECKIN,b.MASKED,b.ECHO]) or (i==b.EXIT and b.phase==b.WAITING)
		if b.phase==b.READY and b.wired>b.zone:
			here=i==b.RING if b.left(g.game.time_passed)<=0. else i in [b.WEST,b.EAST]
		if b.phase in [b.CROSS,b.HOLD]: here=i==b.correct()
		u.bar(p.x-34,p.y-15,68,30,u.SEAL if g.guidance and here else u.INK)
		u.letters(p.x,p.y+7,["监控","西 ○","东 △","空台","打印机"][i],18,u.WHITE,u.song,.5)
	for id in g.game.peers:
		var a=g.game.peers[id]
		var pt=o+Vector2(a.p.x,a.p.z)*px
		var tone=Color("00795b") if id==g.game.me else Color("336285")
		var yaw=g.game.local_yaw if id==g.game.me else a.yaw
		u.draw_circle(pt,8,u.WHITE)
		u.draw_circle(pt,6.2,tone)
		u.draw_line(pt,pt+Vector2(-sin(yaw),-cos(yaw))*17,tone,3.5,true)
		u.letters(pt.x+10,pt.y+18,"P"+str(a.slot+1),15,u.INK,u.mono)
	u.stroke(920,235,920,711,u.RULE)
	u.letters(952,265,"接线员交接簿",28,u.SEAL,u.song)
	var lines=["左端翻页，右端拨空台试铃。","两条录带，只有一条是现场。","对齐每一拍，再接对应分机。","若接到录像，去左端切断。","白点是外勤，青棚能挡巡灯。","黄线是照当前速度走，","灯扫过时外勤会走过的路。","原分机按 E 叫停，再按放行。","铃快停时，叫停后可先续铃。"]
	if not g.guidance:
		lines=["听筒能报号，录带能作证。","最后一拍也得对上。","分机管走停，空台引灯。","青棚挡灯，不挡脚步。","","交接簿    /    末页","昨晚我在玻璃外面。","我停下时，另一卷带子里，","我还在往前走。"]
	for i in lines.size(): u.letters(951,309+i*37,lines[i],20,u.INK,u.book)
	var summary="待登记"
	for i in b.zone:
		var j=(b.route>>i)&1
		summary=("印   " if i==0 else summary+"    ")+["A","B","C"][i]+" "+b.SIGNS[j]+b.LINES[i][j]
	u.letters(951,681,summary,20,u.SEAL,u.song)
	u.bar(309,733,980,1,u.INK)
	u.letters(310,771,b.task(g.game.time_passed,g.guidance),20,u.INK,u.song)
	u.letters(1290,771,"Tab 收起",20,u.INK,u.book,1.)
