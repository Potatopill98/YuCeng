extends Control

var g
var paper=Color("e9e6d6")
var ink=Color("152225")
var gold=Color("efbe73")
var green=Color("8feac7")
var warn=Color("ff8869")
var veil=Color(.019,.036,.042,.88)
var mono=SystemFont.new()

func _ready():
 mono.font_names=["Bahnschrift","Consolas","Arial"]
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func txt(x,y,s,pt=23,c=Color("e9e6d6"),bold=false,align=0,tech=false):
 var own=mono if tech else (g.heavy if bold else g.font)
 var off=own.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align
 var p=Vector2(round(x-off),round(y))
 if c!=ink:draw_string_outline(own,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color(.01,.01,.01,.36))
 draw_string(own,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func rect(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func _draw():
 if g==null:return
 var sc=min(size.x/1600.,size.y/900.)
 var pad=(size-Vector2(1600,900)*sc)/2.
 draw_set_transform(pad,0,Vector2(sc,sc))
 var a=g.correct=="A"
 var mark="A   ○" if a else "B   △"
 if g.intro or g.paused or g.failed or g.over:
  if g.failed:rect(-2000,-1000,6000,4000,Color(.12,.012,.012,.62))
  for j in range(101):
   rect(-1000+20*j,-1000,20.1,4000,Color(.005,.018,.022,.94*clamp(1.-(j-45)/56.,.0,1.)))
  rect(102,192,56,5,gold)
  txt(104,245,"LINGCHUAN    /    LINE 04      +      B2",21,gold,true,0,true)
  var title="末班回执"
  var sub="LAST RECEIPT"
  var lines=["末班车开走以后，站里只剩下你。","闸机上有一张刚打印的回执。"]
  var go="Enter  进入车站       Esc  返回选层"
  if g.paused:
   title="暂停"
   sub="PAUSED"
   lines=[g.task(),"按 R 从头开始      /      按 Q 返回选层"]
   go="按  Esc  继续"
  if g.failed:
   title="票号已注销"
   sub="DUPLICATE   /   047"
   lines=["复核员收走了两张回执。","到西侧退票，把重复票退到「"+mark+"」窗口。"]
   go="按  Enter  从复核窗口重试"
  if g.over:
   title="已出站"
   sub="EXIT   /   "+g.correct+"      +      00:00"
   lines=["你走到了地面。口袋里，又多了一张票。","上面写着明天的日期，还有你的名字。"]
   if g.found.size()==3:
    title="交班完成"
    lines=["你把制服帽放回失物处。镜子里的人摘下了他的帽子。","00:01。闸机第一次没有吐出第 47 张票。"]
   go="按  Enter  再次进站"
  txt(97,357,title,80,paper,true)
  txt(104,408,sub,32,gold,false,0,true)
  for i in range(2):txt(106,488+i*43,lines[i],24,paper)
  rect(105,594,5,38,gold)
  txt(130,623,go,26,paper,true)
  if g.over or g.failed:
   txt(106,710,"用时  %02d:%02d      /      被捕  %d 次      /      Esc 返回选层"%[int(g.elapsed/60.),int(g.elapsed)%60,g.caught],20)
  else:
   txt(105,706,"WASD  移动      Shift  跑步      E  互动      F  手电",19)
   txt(105,747,"Tab  查看回执      H  路线提示      Esc  暂停",19)
   txt(105,795,"G  画质  "+["流畅","均衡","高"][g.quality]+"      M  声音  "+("开" if g.sound_on else "关")+"      − / +  灵敏度  "+str(roundi(g.pitch_mult*10000)),17,green)
  return
 var c=warn if g.phase==3 else gold
 rect(51,49,4,63,c)
 txt(72,71,"04   /   B2      "+("23:57" if g.phase<3 else "00:00"),19,c,true,0,true)
 txt(72,107,g.task(),23,paper,true)
 if g.phase>0:txt(1544,78,"047     "+mark+"      [Tab]",22,c,true,1)
 if g.effort<.98:
  rect(55,134,181,4,Color(0,0,0,.45))
  rect(55,134,g.effort*181.,4,c)
 if g.found.size()>0 and g.phase!=3:txt(1544,126,"遗失记录    %d / 3"%g.found.size(),18,paper,false,1)
 if g.phase==3:
  var width=clampf(1.-g.distance_to_enemy()/19.,0.,1.)
  rect(1365,105,180,4,Color(0,0,0,.45))
  rect(1545-180*width,105,180*width,4,warn)
 if g.memo!="":
  var record=g.history[int(g.memo.right(1))]
  rect(384,225,832,432,paper)
  rect(384,225,832,7,ink)
  txt(437,311,record[0],32,ink,true)
  rect(437,345,713,2,ink)
  for i in range(1,4):txt(437,365+i*58,record[i],24,ink)
  txt(437,615,"岭川站失物处       /       %d 份记录，共 3 份"%g.found.size(),19,ink)
  txt(800,721,"E  收起",22,paper,false,.5)
  return
 if g.pad_open:
  rect(517,274,566,350,veil)
  rect(517,274,566,5,gold)
  txt(800,341,"应 急 供 电",32,gold,true,.5)
  txt(800,393,"请输入 04 线末班车时间（四位数字）",21,paper,false,.5)
  txt(800,487,g.digits.rpad(4,"_"),57,paper,true,.5,true)
  txt(800,548,"数字键输入     退格删除     Esc 返回",18,paper,false,.5)
  txt(800,587,"提示    "+("轨道时钟以进站回执为准" if g.bad_code==0 else "时间不符。留意回执右上的时刻。"),18,warn if g.bad_code>0 else green,false,.5)
  return
 if g.ticket_open:
  var x=499
  rect(x+7,236,610,417,Color(.0,.0,.0,.45))
  rect(x,228,610,417,paper)
  rect(x,228,610,69,ink)
  txt(x+30,274,"岭川轨道     /     单程回执",26,paper,true)
  txt(x+578,275,"23:57",32,gold,true,1,true)
  txt(x+30,367,"04   换乘厅",37,ink,true)
  txt(x+30,412,"票号   047       缺口   "+mark,25,ink)
  txt(x+30,455,"末班时间   23 : 57       出口   "+g.correct,22,ink)
  for j in range(31):rect(x+19+j*18.6,489,10,1.8,ink)
  for j in range(52):
   rect(x+303+5*j,547,1+(j*17%3),53,ink)
  txt(x+28,551,"NO.  000  047",24,ink,true,0,true)
  txt(x+28,594,"请妥善保管存根",18,ink)
  if g.phase==3:txt(804,702,"发现同票号回执    /    00:00    /    退掉后打印的那张",23,warn,true,.5)
  else:txt(804,702,"Tab  收起回执",20,paper,false,.5)
  return
 draw_circle(Vector2(800,450),3.,Color(0,0,0,.62))
 draw_circle(Vector2(800,450),1.86,paper)
 if g.last_prompt!="":
  var w=g.font.get_string_size(g.last_prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+58
  rect(800-w/2,515,w,52,veil)
  txt(800,550,g.last_prompt,23,paper,false,.5)
 if g.show_timer>0.:
  var w=g.font.get_string_size(g.message,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+68
  rect(800-w/2,741,w,56,veil)
  txt(800,778,g.message,23,c,false,.5)
 if g.always_guide:
  txt(800,844,g.advice(),20,green,false,.5)
 elif g.elapsed<13 and g.phase<2:
  txt(800,844,"WASD 移动     E 互动     F 手电     H 路线提示",19,paper,false,.5)
