extends RefCounted
const PathLine:=preload("res://airwell/floodworks_path.gd")
const Wet:=preload("res://airwell/floodworks_more_rules.gd")
const EDGES:=[13.,-25.,-88.,-153.,-220.]
const AXES:=[0.,7.2,10.28,5.]
const SEA:=Color("42757832")
const TEAL:=Color("186760")

static func band(z:float)->int:
	for i in 3:
		if z>EDGES[i+1]:return i
	return 3

static func point(i:int,x:float,z:float)->Vector2:
	return Vector2(388+158*i+clampf((x-AXES[i])*6.6,-62.,62.),662-354*clampf(inverse_lerp(EDGES[i],EDGES[i+1],z),0.,1.))

static func draw(u,info:Dictionary):
	u.map_paper("换气层    /    回水管廊疏散图")
	var here:int=band(info.pos.z)
	var marks:Array=info.marks
	for i in 4:
		var mid:=388+158*i
		var ink:Color=u.SEAL if here==i else u.INK
		u.bar(mid-68,227,136,35,ink)
		u.letters(mid,252,["进风段","A   西塔","B   折返塔","C   泄压塔"][i],20,u.WHITE,u.song,.5)
		u.letters(mid,294,["至 A  ↑","至 B  ↑","至 C  ↑","清退门 ↑"][i],17,ink,u.book,.5)
		u.bar(mid-66,305,132,362,SEA)
		for j in 8:u.stroke(mid-66,314+j*48,mid+66,314+j*48,u.RULE)
		var line:=PackedVector2Array()
		line.append(point(i,AXES[i],EDGES[i]))
		if i>0:
			for v in PathLine.RUNS[i-1]:line.append(point(i,v.x,v.y))
		line.append(point(i,AXES[i],EDGES[i+1]))
		u.draw_polyline(line,ink,8.,true)
		if i==0:
			for z in [10.,-2.35,-16.,-22.]:
				var p:=point(0,0,z)
				u.bar(p.x-29,p.y-7,58,14,ink)
		if i==2:
			var bay:=point(i,11.74,-118.34)
			u.bar(bay.x-9,bay.y-13,22,26,TEAL)
			u.letters(bay.x+15,bay.y+5,"避风",16,TEAL,u.song)
		if i==3:
			for start in Wet.FEEDS:
				var flow:=point(i,start.x,start.z)
				u.letters(flow.x-34,flow.y,"↑",24,TEAL,u.song)
		u.letters(mid,699,["起点","↑  3.9 m","↑  7.25 m","↑  10.75 m"][i],17,ink,u.mono,.5)
	for j in 20:
		var at:Vector3=info.wet.ladder_top(j)
		var i:=band(at.z)
		var p:=point(i,at.x,at.z)
		var side:=signf(at.x-AXES[i])
		var x:=p.x+side*12.
		u.stroke(p.x,p.y,x,p.y,TEAL,1.5)
		for dx in [-4,4]:u.stroke(x+dx,p.y-8,x+dx,p.y+8,TEAL,2.)
		for dy in [-5,0,5]:u.stroke(x-4,p.y+dy,x+4,p.y+dy,TEAL,1.6)
	for i in 3:
		var pos:Vector3=marks[i]
		var p:=point(band(pos.z),pos.x,pos.z)
		var x:=p.x+(-36 if i==0 else 35)
		var key:Color=u.SEAL if info.guided and i==info.count else u.INK
		u.bar(x-16,p.y-13,32,25,key)
		u.letters(x,p.y+6,"0"+str(i+1),17,u.WHITE,u.mono,.5)
		if i<info.count:u.stroke(x-19,p.y+14,x+18,p.y-13,u.SEAL,3)
	for peer in info.people:
		var p:=point(band(peer.p.z),peer.p.x,peer.p.z)
		var col:Color=u.SEAL if peer.down else (TEAL if peer.mine else Color("375c95"))
		u.draw_circle(p,9,u.WHITE)
		u.draw_circle(p,7,col)
		u.draw_line(p,p+Vector2(-sin(peer.yaw),-cos(peer.yaw))*18,col,3,true)
		u.letters(p.x-12,p.y+22,("× " if peer.down else "")+"P"+str(peer.slot+1),17,col,u.mono,1.)
	u.stroke(953,227,953,710,u.RULE)
	u.letters(984,257,"检修须知",30,u.SEAL,u.song)
	var lines=["每栏从下往上走，依次向右换段。","绿点是自己，蓝点是队友。","红叉为落水待救，梯形为上岸点。","","风带垂下时通过，强风按 Alt。","B 塔中段右侧可避风。","C 塔水下箭头指向顺流出口。","","按住空格上浮，Ctrl 下潜。","对准浅色梯档按 E 上岸。"]
	lines[5]="B 塔旁通已开，后段风力减弱。" if info.wet.bypass else "B 塔右侧黄板可开启旁通。"
	lines[7]="C 塔喷汽亮黄灯时蹲下。"
	if info.online:lines[8]="绞车旁按住 E 抛圈收绳，"
	if info.online:lines[9]="到岸松开，再对准队友按 E。"
	for i in lines.size():u.letters(982,309+i*41,lines[i],20,u.INK,u.book,0,false,309.)
	u.stroke(309,730,1290,730,u.RULE)
	u.letters(310,770,info.summary,22,u.INK,u.song,0,false,753.)
	u.letters(1290,770,"Tab  收起",20,u.DIM,u.book,1.)
