extends RefCounted
## Scene-local bilingual labels; world-space text fits the same physical boards.
var english:=false
var world_labels:Dictionary={}
const LINES:= {
	"换气层 · 值守通道":"VENTILATION / SHIFT ACCESS",
	"试风带垂下时通过｜阵风中按 Alt 扶稳":"Flag down: cross  |  Alt: brace",
	"停机记录：\n全班只有一名值班员。":"SHIFT LOG\nOnly one worker on duty.",
	"落水找浅色梯档":"Pale rungs lead out",
	"人员清退口":"SHIFT EXIT",
	"本班清退人数":"Workers out",
	"01  换向手轮":"01  AIR REVERSAL",
	"02 停机手轮":"02 SHUTDOWN",
	"检修旁道":"SERVICE PASSAGE",
	"检修侧道 · 只在低压时开门":"SERVICE ROUTE / LOW PRESSURE ONLY",
	"泄压开关":"BLEED SWITCH",
	"压力锁定":"PRESSURE LOCK",
	"低压 · 可打开":"LOW / READY",
	"正在开门":"OPENING",
	"旁道已开":"PASSAGE OPEN",
	"先完成 01 风机换向":"Reverse the fans at 01 first",
	"风压过高 · 等待泄压":"Pressure high. Wait for the door to vent.",
	"E 扳下泄压开关":"E Flip bleed switch",
	"气流把你吹离了走台。按住 %s 扶稳。":"The gust pushed you off. Hold %s to brace.",
	"02 无法转动：先把 01 风机换向":"02 locked: reverse the fans at 01 first",
	"%s 转动手轮":"%s Turn wheel",
	"左摇杆移动  ·  右摇杆观察  ·  A 跳跃  ·  LB 扶稳":"Left stick move · Right stick look · A jump · LB brace",
	"出口已通过  ·  %s 返回":"Exit reached · %s return",
	"菜单键 / B 继续  ·  查看键 返回  ·  Y 画质：":"Menu / B resume · View quit · Y quality: ",
	"Esc 继续  ·  R 重试  ·  Q 返回  ·  F2 画质：":"Esc resume · R retry · Q quit · F2 quality: ",
	"  ·  F3 语言":"  ·  F3 language",
	"  ·  LB 语言":"  ·  LB language",
	"压差平衡室":"BALANCE ROOM",
	"返回旁道":"TO SERVICE PASSAGE",
	"泄压支路":"BLEED LINE",
	"泄压支路  →  压差闩":"BLEED LINE > LATCH",
	"低  ·  压差  ·  高":"LOW / HIGH",
	"旁路闩":"RELIEF LATCH",
	"压差锁定":"PRESSURE LOCKED",
	"压差已平衡":"PRESSURE BALANCED",
	"平衡旁路已开":"RELIEF ROUTE OPEN",
	"%s 打开泄压支路":"%s Open bleed line",
	"压差过高 · 先打开泄压支路":"Pressure high. Open the bleed line first.",
	"%s 解开旁路闩":"%s Release relief latch",
	"低":"Low",
	"原":"Default",
}

func word(zh:String)->String:
	return str(LINES.get(zh,zh)) if english else zh

func set_english(flag:bool)->void:
	english=flag
	for n in world_labels.keys():
		if not is_instance_valid(n):
			world_labels.erase(n)
			continue
		apply(n)

func put(label:Label3D, zh:String)->void:
	if not world_labels.has(label):
		world_labels[label]={"original_size":label.pixel_size,"source":zh}
	else:
		world_labels[label].source=zh
	apply(label)

func apply(label:Label3D)->void:
	var entry:Dictionary=world_labels[label]
	var source:String=entry.source
	var phrase:=word(source)
	label.text=phrase
	var base:float=entry.original_size
	if not english or source==phrase:
		label.pixel_size=base
		return
	var available:=width(label,source)*1.03
	var needed:=width(label,phrase)
	label.pixel_size=base*minf(1.0,available/maxf(needed,1.0))

func width(label:Label3D,s:String)->float:
	var f:Font=label.font if label.font else ThemeDB.fallback_font
	var longest:=0.0
	for line in s.split("\n"):
		longest=maxf(longest,f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x)
	return longest