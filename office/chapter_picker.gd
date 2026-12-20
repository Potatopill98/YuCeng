extends RefCounted
## Zero-based selection and layout. Numbering, names, scenes and access live in ChapterCatalog.
const Catalog = preload("res://office/chapter_catalog.gd")
const LEGACY_COUNT := 8
const AIRWELL_INDEX := LEGACY_COUNT
const AIRWELL_NUMBER := 9
const MIRROR_NUMBER := 10
const MIRROR_ROOM := "res://mirror_show/room.tscn"
const MIRROR_META := "mirror_room_entry"
const FIRST_PREVIEW := AIRWELL_INDEX+2
const PREVIEW_RETURN := "office_solo_preview_return"
const FLOODWORKS_DEV_SCENE := "res://airwell/floodworks_dev_room.tscn"
const FLOODWORKS_DEV_DRIVER := "res://airwell/floodworks_crew_room.gd"
const FLOODWORKS_DEV_META := "floodworks_dev_entry_v1"

# Compatibility projections for the existing UI and diagnostic tools, not authored lists.
const HostRoute = Catalog.HostRoute
const SoloRoute = Catalog.SoloRoute
static var TITLES: Array[String] = Catalog.titles()
static var PREVIEW_SCENES: Array[String] = Catalog.preview_paths()
static var COUNT: int = Catalog.count()
static var VISIBLE_INDICES: Array[int] = Catalog.menu_indices()
static var VISIBLE_COUNT: int = VISIBLE_INDICES.size()
const PAGE_SIZE := 6
static var PAGE_COUNT: int = ceili(float(VISIBLE_COUNT)/PAGE_SIZE)
const FIRST_ROW := 263
const ROW_HEIGHT := 56
const PREVIOUS := Rect2(50,211,109,38)
const NEXT := Rect2(383,211,109,38)
const BACK := Rect2(50,627,152,49)
const CONFIRM := Rect2(316,627,176,49)
enum Hit { NONE = -1, PREV = -2, NEXT_PAGE = -3, EXIT = -4, SELECT = -5 }

var opened := false
var focus := 0

static func sanitize(index: int) -> int:
	return clampi(index,0,COUNT-1)

static func menu_default(index: int) -> int:
	var clamped:=sanitize(index)
	for candidate in VISIBLE_INDICES:
		if candidate>=clamped: return candidate
	return VISIBLE_INDICES[-1]

static func menu_step(index: int, direction: int, wraps:=false) -> int:
	var offset:=VISIBLE_INDICES.find(index)
	if offset<0:
		var first_live:=VISIBLE_INDICES.find(menu_default(index))
		return VISIBLE_INDICES[maxi(first_live-1,0)] if direction<0 else VISIBLE_INDICES[first_live]
	var next:=offset+signi(direction)
	return VISIBLE_INDICES[posmod(next,VISIBLE_COUNT) if wraps else clampi(next,0,VISIBLE_COUNT-1)]

static func menu_title(index: int) -> String:
	return title(menu_default(index))

static func host_route(index: int) -> Catalog.HostRoute:
	return Catalog.host_at(index)

static func solo_route(index: int) -> Catalog.SoloRoute:
	return Catalog.solo_at(index)

static func preview_scene(index: int) -> String:
	if solo_route(index)==SoloRoute.DEVELOPMENT_PREVIEW: return Catalog.scene_at(index)
	return ""

static func standalone_scene(index: int) -> String:
	if solo_route(index) in [SoloRoute.AIRWELL,SoloRoute.MIRROR,SoloRoute.DEVELOPMENT_PREVIEW]:
		return Catalog.scene_at(index)
	return ""

static func selectable(index: int) -> bool:
	return solo_route(index)!=SoloRoute.UNAVAILABLE or host_route(index)!=HostRoute.UNAVAILABLE

static func floodworks_dev_available(index: int) -> bool:
	return index==AIRWELL_INDEX and Catalog.number_at(index)==AIRWELL_NUMBER and ResourceLoader.exists(FLOODWORKS_DEV_SCENE,"PackedScene") and ResourceLoader.exists(FLOODWORKS_DEV_DRIVER,"GDScript")

static func access_label(index: int) -> String:
	if floodworks_dev_available(index): return "单人 / 联机"
	if host_route(index)!=HostRoute.UNAVAILABLE: return "单人 / 联机"
	match solo_route(index):
		SoloRoute.AIRWELL, SoloRoute.MIRROR: return "单人可玩"
		SoloRoute.DEVELOPMENT_PREVIEW: return "开发试玩"
	return "未开放"

static func title(index: int) -> String:
	var selected:=sanitize(index)
	return "第 %d 关   %s" % [Catalog.number_at(selected),Catalog.title_at(selected)]

static func legacy_titles() -> Array[String]:
	var result: Array[String] = []
	for index in FIRST_PREVIEW:
		result.append("%02d   %s" % [Catalog.number_at(index),Catalog.title_at(index)])
	result.make_read_only()
	return result

func open(index: int) -> void:
	focus=menu_default(index)
	opened=true

func page() -> int:
	return floori(float(VISIBLE_INDICES.find(menu_default(focus)))/PAGE_SIZE)

func first() -> int:
	return VISIBLE_INDICES[page()*PAGE_SIZE]

func page_entries() -> Array[int]:
	var offset:=page()*PAGE_SIZE
	return VISIBLE_INDICES.slice(offset,mini(offset+PAGE_SIZE,VISIBLE_COUNT))

func turn(direction: int) -> void:
	var current:=VISIBLE_INDICES.find(menu_default(focus))
	var destination:=clampi(page()+signi(direction),0,PAGE_COUNT-1)
	focus=VISIBLE_INDICES[mini(destination*PAGE_SIZE+posmod(current,PAGE_SIZE),VISIBLE_COUNT-1)]

func move(direction: int) -> void:
	focus=menu_step(focus,direction)

func hit(point: Vector2) -> int:
	if PREVIOUS.has_point(point): return Hit.PREV
	if NEXT.has_point(point): return Hit.NEXT_PAGE
	if BACK.has_point(point): return Hit.EXIT
	if CONFIRM.has_point(point): return Hit.SELECT
	if not Rect2(50,FIRST_ROW,442,PAGE_SIZE*ROW_HEIGHT).has_point(point): return Hit.NONE
	var slot:=page()*PAGE_SIZE+floori((point.y-FIRST_ROW)/ROW_HEIGHT)
	return VISIBLE_INDICES[slot] if slot<VISIBLE_COUNT else Hit.NONE
