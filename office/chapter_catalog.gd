extends RefCounted
## Authored campaign rows. This file owns displayed chapters and access metadata;
## ordinary Round simulation, wire IDs and networking remain with game/round/wire.

enum HostRoute { UNAVAILABLE, LEGACY_ROUND, MIRROR, AIRWELL }
enum SoloRoute { UNAVAILABLE, LEGACY_ROUND, AIRWELL, DEVELOPMENT_PREVIEW, MIRROR }

class Entry extends RefCounted:
	var number: int
	var title: String
	var scene_path: String
	var solo: SoloRoute
	var host: HostRoute

	func _init(id: int, text: String, path: String, solo_route: SoloRoute, host_route: HostRoute) -> void:
		number=id
		title=text
		scene_path=path
		solo=solo_route
		host=host_route

const ROUND_SCENE := "res://office.tscn"
const ROUND_SOLO := SoloRoute.LEGACY_ROUND
const ROUND_HOST := HostRoute.LEGACY_ROUND
const PREVIEW := SoloRoute.DEVELOPMENT_PREVIEW
const NO_HOST := HostRoute.UNAVAILABLE

# The first eight keep their original immutable index -> wire ID mapping.
# ROUND_SCENE already hosts the Round: it is not reloaded on old-chapter start.
static var _entries: Array[Entry] = [
	Entry.new( 1, "留灯办公室", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 2, "负一层没有车", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 3, "职工浴室", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 4, "末班回执", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 5, "借影场", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 6, "早班已到", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 7, "铃停以后", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 8, "样本离位", ROUND_SCENE, ROUND_SOLO, ROUND_HOST),
	Entry.new( 9, "换气层", "res://airwell/bridge.tscn", SoloRoute.AIRWELL, HostRoute.AIRWELL),
	Entry.new(10, "镜中加演", "res://mirror_show/show.tscn", SoloRoute.MIRROR, HostRoute.MIRROR),
	# Later prototypes keep their authored display numbers, independent of array position.
	Entry.new(12, "静载", "res://staticload/hall.tscn", PREVIEW, NO_HOST),
	Entry.new(13, "底片", "res://imprint/studio.tscn", PREVIEW, NO_HOST),
	Entry.new(14, "墙里下雨", "res://wallrain/street.tscn", PREVIEW, NO_HOST),
	Entry.new(15, "请勿闭门", "res://ajar/dorm.tscn", PREVIEW, NO_HOST),
	Entry.new(16, "空场灯", "res://ghostlamp/theatre.tscn", PREVIEW, NO_HOST),
	Entry.new(17, "天台没有风", "res://roofline/rooftop.tscn", PREVIEW, NO_HOST),
	Entry.new(18, "最后一辆车", "res://coldaisle/market.tscn", PREVIEW, NO_HOST),
	Entry.new(19, "替我值班", "res://secondshift/gym.tscn", PREVIEW, NO_HOST),
	Entry.new(20, "背面库", "res://turnbay/vault.tscn", PREVIEW, NO_HOST),
	Entry.new(21, "旧水位", "res://watermark/service.tscn", PREVIEW, NO_HOST),
	Entry.new(22, "余温", "res://afterheat/switch.tscn", PREVIEW, NO_HOST),
	Entry.new(23, "闭馆铃", "res://closingshift/mall.tscn", PREVIEW, NO_HOST),
	Entry.new(24, "退件口", "res://returntube/preview.tscn", PREVIEW, NO_HOST),
	Entry.new(25, "多出来的一段", "res://servicelead/preview.tscn", PREVIEW, NO_HOST),
	Entry.new(26, "花房关窗", "res://frostscreen/preview.tscn", PREVIEW, NO_HOST),
	Entry.new(27, "逆行带", "res://counterbelt/preview.tscn", PREVIEW, NO_HOST),
	Entry.new(28, "结构缝", "res://expansionjoint/preview.tscn", PREVIEW, NO_HOST),
	Entry.new(29, "回读", "res://dialtone/preview.tscn", PREVIEW, NO_HOST),
	Entry.new(30, "另一面楼梯", "res://crossgrade/preview.tscn", PREVIEW, NO_HOST),
]

static func _static_init() -> void:
	_entries.make_read_only()

static func _entry(index: int) -> Entry:
	if index<0 or index>=_entries.size(): return null
	return _entries[index]

static func count() -> int:
	return _entries.size()

static func number_at(index: int) -> int:
	var row:=_entry(index)
	return row.number if row!=null else 0

static func title_at(index: int) -> String:
	var row:=_entry(index)
	return row.title if row!=null else ""

static func scene_at(index: int) -> String:
	var row:=_entry(index)
	return row.scene_path if row!=null else ""

static func index_of(number:int) -> int:
	for i in _entries.size():
		if _entries[i].number==number:return i
	return -1

static func menu_indices() -> Array[int]:
	var result: Array[int] = []
	for index in _entries.size():
		result.append(index)
	result.make_read_only()
	return result

static func solo_at(index: int) -> SoloRoute:
	var row:=_entry(index)
	return row.solo if row!=null else SoloRoute.UNAVAILABLE

static func host_at(index: int) -> HostRoute:
	var row:=_entry(index)
	return row.host if row!=null else HostRoute.UNAVAILABLE

static func titles() -> Array[String]:
	var result: Array[String] = []
	for row in _entries: result.append(row.title)
	result.make_read_only()
	return result

static func preview_paths() -> Array[String]:
	var result: Array[String] = []
	for row in _entries:
		if row.solo==SoloRoute.DEVELOPMENT_PREVIEW: result.append(row.scene_path)
	result.make_read_only()
	return result
