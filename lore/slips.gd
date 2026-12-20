extends RefCounted

# Old papers attached to the work order. These are claims, not instructions.
# The separate 本班核对 line comes solely from the current round.
const BOARD = [
	"岭川市总务处 · 夜班",
	"检修员：按总台通知熄灯",
	"这层上月就从楼册上划掉了。",
]
const _MARGIN = [
	"楼号已撤，检修单还在送。",
	"车牌栏空着，乘员栏没空。",
	"左袖口上缝了三针白线。",
	"失主和拾得人签了同一个名。",
	"谁把那件工装又送来洗了？",
	"七中传达室又来过电话。",
	"家长签名那一格擦破了。",
	"出门须填去向。",
]
const _SLIPS = [
	["值字047  /  夜班派工单", "23:57　上一班：已派工，记作缺勤。", "楼号没了，工单照来。我们叫余层。许平"],
	["车场01  /  收费亭电话笺", "七中门卫来电，找夜班的许师傅。", "告诉小满，爸下班就去接她。　许平"],
	["浴室02  /  缝补条", "夜班工装一件，左袖有旧补丁。", "爸，白线那三针是我缝的。　小满"],
	["车站03  /  失物簿", "车票一张　失主：许平　拾得人：许平", "两个「许」字，连写歪的那一笔都一样。"],
	["院字04  /  洗衣票背面", "未领：夜班工装。左袖三针白线。", "小满说，她爸这会儿正穿着它。"],
	["总台05  /  来电抄件", "七中传达室代转　来电人：小满", "我爸明明去上班了，怎么记他缺勤？"],
	["校字06  /  七中接送簿", "等候学生：小满　接送人：许平", "签名那格擦破了，背面还有铅笔印。"],
	["疏字07  /  疏散图背面", "出门须填去向。经办人：______", "爸，你就写「回家」。　小满"],
]
# The pencil rubbing becomes readable only after everyone has left.
const _RUBBING = "爸，我只替你喊过一声「到」。　小满"

static func chapter(r) -> int:
	# g.chapter is the menu choice. It may differ from the host's actual room.
	if r.late_floor()==4: return 7
	if r.in_school: return 6
	if r.early: return 5
	if r.courtyard: return 4
	if r.rail: return 3
	if r.bath: return 2
	if r.garage: return 1
	return 0

static func margin(index:int) -> String:
	return _MARGIN[index] if index>=0 and index<_MARGIN.size() else ""

static func slip(index:int, finished:bool=false) -> Array:
	if index<0 or index>=_SLIPS.size(): return []
	var rows:Array=_SLIPS[index].duplicate()
	if index==6 and finished:
		rows[0]="校字06  /  接送簿背面"
		rows[2]=_RUBBING
	return rows

static func proof(r) -> String:
	if r.outcome==r.LOST: return ""
	match chapter(r):
		0:
			if r.carbon&1: return "A 区复写联：有人早一分钟签退。"
			if r.chosen.size()==3: return "三处灯都灭了。广播说梯里有人。"
			if not r.reported: return "总台还没报灯。" if r.chosen.is_empty() else "总台还没报下一个灯位。"
			return "总台报过灯了。已熄灯 %d / 3 处。"%r.chosen.size()
		1:
			var n:=int(bool(r.carbon&2))+int(bool(r.carbon&4))+int(bool(r.carbon&8))
			if n==3: return "拼齐的第二联：车上坐的是前一班。"
			if r.outcome==r.WON: return "离场凭条：车牌空白，乘员壹名。"
			return "车场的三张存根，已找到 %d 张。"%n
		2:
			if r.carbon&16: return "柜背复写联：镜子那头也有人值班。"
			if r.ritual.stage>=4: return "047 柜里，取出一张潮湿的车票。"
			if r.ritual.released==3: return "三根绳都拉过了。047 柜锁已开。"
			return "047 柜还锁着。已开隔间 %d / 3。"%r.ritual.stage
		3:
			var train=r.service
			if r.outcome==r.WON: return "车门关上了。窗外还举着一张 047。"
			if train.phase>=train.REFUND:
				return "存根：先印 %d，后印 %d。"%[train.serial[1-train.later],train.serial[train.later]]
			if train.phase>=train.CHECK: return "南闸打出两张票，工号都是 047。"
			return "南闸还没打票。"
		4:
			var yard=r.yard
			if yard.delivered:
				var mark:String=yard.spare_mark()
				if yard.found==7: return "三件胸牌都没有「%s」。047 钥匙上有。"%mark
				return "从 047 工装口袋找到钥匙，刻着「%s」。"%mark
			if yard.inside(): return "047 被取下了。走回收衣架。" if yard.carrier>=0 else "照一照胸牌，工号藏在反光布下面。"
			return "座位全空着。银幕上却有我们的影子。"
		5:
			if r.outcome==r.WON:
				return "交班表：夜班缺勤已撤销。" if r.copies()==3 else "交班表：早班登记 01，实到 00。"
			if r.shift.phone:
				var ph=r.shift.phone
				if ph.signed or ph.phase>=ph.SIGNING: return "外勤已回到窗内，打印台待签退。"
				if ph.repaired: return "窗后线已接回，外勤正在回程。"
				if ph.completed>0: return "第一道白线已确认，窗后通话中断。"
				if ph.blackout: return "窗后照明已熄，正在电话引路。"
				return "单席电梯停在东侧，外勤尚未进窗。"
			return "玻璃后的外勤，已交接 %d / 3 处。"%r.shift.zone
		6:
			var school=r.school
			if r.outcome==r.WON: return "撤了 %s 的重号，门外又响了一声。"%school.serial(2)
			if school.phase>=school.LEAVE: return "205 退掉了 %s 的一段录音。"%school.serial(2)
			return "已录 %d / 3 间。点名用的是工号。"%school.count()
		7:
			return "出门联：23:58　经办人：未到。" if r.outcome==r.WON else "样本复核舱：047　上次开舱：23:57。"
	return ""

# Called only by the pause/result sheet. No per-frame nodes, textures, updates,
# save data or network fields. The source page and its copy have separate inks.
static func draw_slip(u,r) -> void:
	if r.outcome==r.LOST: return
	var index:=chapter(r)
	var won:bool=r.outcome==r.WON
	var rows:=slip(index,won)
	var ink:=Color("182f34")
	var biro:=Color("234a67")
	var line:=Color("54767880")
	var stamp:=Color("873d31")
	var at:=Vector2(842,235)
	u.sheet(at+Vector2(-6,14),-.031)
	u.bar(6,9,575,377,Color("00000073"))
	u.bar(0,0,575,377,Color("8b9c98"))
	u.sheet(at,.021)
	u.bar(6,8,578,378,Color("111c1c5c"))
	u.bar(0,0,578,378,Color("d6ddc9"))
	if u.paper_grain:
		u.draw_texture_rect(u.paper_grain,Rect2(0,0,578,378),false,Color(.63,.73,.66,.18))
	# Perforation, wire staple, retained-copy stamp.
	for i in 20:
		u.bar(0,7+i*19,6,6,Color("879993"))
	u.bar(28,0,1,378,line)
	u.bar(44,0,27,20,Color("5b645d66"))
	u.bar(46,-3,23,19,Color("626f69"))
	u.bar(47,-2,21,3,Color("bfc4ae"))
	u.letters(50,56,"岭川市总务处　/　随单旧件",21,ink,u.book)
	u.draw_rect(Rect2(426,26,111,39),stamp,false,2.)
	u.letters(481,53,"夜班留存",21,stamp,u.song,.5)
	u.bar(49,78,490,2,ink)
	u.letters(49,127,rows[0],32,ink,u.song)
	u.letters(49,177,rows[1],25,ink,u.book)
	u.bar(49,192,490,1,line)
	u.letters(49,230,rows[2],25,biro,u.pen)
	u.bar(49,243,490,1,line)
	for i in 35:
		u.bar(49+i*14,266,8,1,line)
	u.letters(49,302,"本班核对",21,stamp,u.song)
	var source:="现场抄记"
	if index==7 and won:
		source="出口盖讫"
		u.draw_rect(Rect2(437,277,107,33),stamp,false,1.8)
	u.letters(530,302,source,20,stamp if index==7 and won else biro,u.book,1.)
	u.letters(49,345,proof(r),23,ink,u.book)
	u.sheet()

