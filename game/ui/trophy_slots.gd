## Rules §8яф.2-6 (task 55; the author: «посередине барабана сделать … отсеки под …
## перка от боссов (вне камор)», «можно сделать 4 слота»): the bosses' trophies'
## slots as the interface draws them - on the HUD's drum (DrumWidget: a row of four
## in its middle, under the next chamber's name), in the pause's «Прокачка» and on
## the run's summary (View). A slot is a square socket, never a chamber's disc or
## nut; what it says is DrumController.trophy_slot's dictionary:
##  - LOCKED (the game has no boss of that tier yet): a dull grey plate, a screw's
##    slot across it;
##  - EMPTY (the boss is there, no trophy taken): a dark socket, a thin pale rim;
##  - HELD: its trophy's icon (art/ui/trophies/<id>: tools/art/trophy_icons.py) in
##    the trophies' cold white, a whole rim (§8яф.17: no trophy has a pause of its
##    own - `ready` is always 1, the waiting state task 55 drew is gone, task 58);
##  - PLAN («Встречный план»): filling by the plan's per cent, bright when full (over
##    100 % too: the plan has no top, its words under the row say how much);
##    §8яф.22 (task 101) «Личное дело» the same way by its sheets (`count` of
##    `count_most`), their number in its lower right corner.
## A trophy that went off flashes its slot (`flash` 1 → 0). Cold white and grey
## alone: no red (the enemies'), no teal (the hero's), no violet (the glitch's), no
## gold (the three's).
## No class_name: preload("res://ui/trophy_slots.gd").
extends RefCounted

const DIR := "res://art/ui/trophies/"
const SMALL_SUFFIX := "_small"
const SLOT_SUFFIX := "_slot"
## What a slot is drawn as.
const LOCKED := &"locked"
const EMPTY := &"empty"
const HELD := &"held"
const PLAN := &"plan"
const STATES: Array[StringName] = [LOCKED, EMPTY, HELD, PLAN]
## The trophies' cold white (their card's gear, ModuleDb.TROPHY_COLOR); a closed
## slot's dull grey - its plate and its rim; an open one's dark socket.
const COLOR := ModuleDb.TROPHY_COLOR
const COLOR_LOCKED := Color(0.34, 0.355, 0.385)
const COLOR_LOCKED_PLATE := Color(0.17, 0.18, 0.21)
const COLOR_SOCKET := Color(0.07, 0.08, 0.095)
const COLOR_FLASH := Color(1.0, 1.0, 1.0)
## The rim's share of white: an empty slot's; a filling plan's icon; the filling; a
## full plan's filling.
const RIM_EMPTY := 0.55
const ICON_DIM := 0.5
const FILL := 0.26
const FILL_FULL := 0.42
## Shares of the slot's side: its corners, its rim, its icon, the flash's halo.
const CORNER := 0.2
const RIM := 0.085
const ICON := 0.8
const HALO := 0.22
## How long a slot flashes as its trophy goes off (s).
const FLASH_SEC := 0.35
## §8яф.22: a count's letters, of the slot's side.
const COUNT_FONT := 0.5
const PLAN_FULL := 100.0
## The slots' heading on the screens: the scriptwriter's «Трофеи».
const HEAD_KEY := &"BUILD_TROPHIES"

static var _textures: Dictionary = {}
static var _box: StyleBoxFlat


## What `info` (DrumController.trophy_slot) is drawn as: one of STATES.
static func state_of(info: Dictionary) -> StringName:
	if bool(info.get("locked", true)):
		return LOCKED
	if StringName(info.get("id", &"")) == &"":
		return EMPTY
	if float(info.get("plan", -1.0)) >= 0.0 or int(info.get("count", -1)) >= 0:
		return PLAN
	return HELD


## How full the socket is drawn, 0..1: the plan's per cent (full from 100 on); 1 for
## another trophy, 0 for a slot with none.
static func fill_of(info: Dictionary) -> float:
	match state_of(info):
		PLAN:
			if int(info.get("count", -1)) >= 0:
				return clampf(float(info["count"]) / maxf(float(info.get("count_most", 0)), 1.0), 0.0, 1.0)
			return clampf(float(info.get("plan", 0.0)) / PLAN_FULL, 0.0, 1.0)
		HELD:
			return 1.0
	return 0.0


## The trophy whose icon `info`'s slot wears; &"" for a closed or an empty one.
static func icon_of(info: Dictionary) -> StringName:
	var state := state_of(info)
	return &"" if state == LOCKED or state == EMPTY else StringName(info.get("id", &""))


## The rim's colour of a slot in `state` (the tests' palette reads these).
static func rim_of(state: StringName) -> Color:
	match state:
		LOCKED:
			return COLOR_LOCKED
		EMPTY:
			return Color(COLOR, RIM_EMPTY)
	return COLOR


## The picture of trophy `id`: the slot's (the thickest line), the small one, or
## the large (`suffix` ""); null when it has none.
static func texture_of(id: StringName, suffix: String = SLOT_SUFFIX) -> Texture2D:
	if id == &"":
		return null
	var path := DIR + String(id) + suffix + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[path]


static func has_icon(id: StringName) -> bool:
	return texture_of(id, "") != null


## The four slots' squares in a row: `side` each, `gap` apart, the row's top
## middle at `top`.
static func row(top: Vector2, side: float, gap: float, count: int = Drum.TROPHY_SLOTS) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var width := side * count + gap * (count - 1)
	for index in count:
		out.append(Rect2(top.x - width * 0.5 + (side + gap) * index, top.y, side, side))
	return out


## The slots' heading («Трофеи»).
static func heading() -> String:
	return Strings.of(HEAD_KEY)


## The run's summary for its end's plate and screen (RunCards): "trophies" - the
## four slots' ids as the run ended, read off the drum (kept when said already).
static func into_summary(summary: Dictionary, tree: SceneTree) -> void:
	if summary.has("trophies") or tree == null:
		return
	var controller := tree.get_first_node_in_group(Groups.DRUM_CONTROLLER) as DrumController
	if controller != null and controller.rewards():
		summary["trophies"] = controller.trophy_slots()


## Slot `index` of a summary's "trophies" as DrumController.trophy_slot says one, at
## rest: its trophy, or empty, or closed (no boss of that tier yet).
static func info_of(ids: Array, index: int) -> Dictionary:
	var id := StringName(ids[index]) if index >= 0 and index < ids.size() else &""
	var boss := ModuleDb.slot_boss(index)
	return {"id": id, "boss": boss, "locked": boss == &"" and id == &"", "ready": 1.0, "plan": -1.0}


## Draws the slot `info` on `canvas` in `rect` (a square); `flash` 1..0 - its trophy
## went off; `suffix` - its icon's picture (the slot's own for a small one).
static func draw(canvas: CanvasItem, rect: Rect2, info: Dictionary, flash: float = 0.0, suffix: String = SLOT_SUFFIX) -> void:
	var side := minf(rect.size.x, rect.size.y)
	if side <= 2.0:
		return
	var state := state_of(info)
	var rim := maxf(side * RIM, 1.0)
	if flash > 0.0:
		_plate(canvas, rect.grow(side * HALO * flash), Color(COLOR_FLASH, 0.3 * flash), Color.TRANSPARENT, 0.0, side)
	_plate(canvas, rect, COLOR_LOCKED_PLATE if state == LOCKED else COLOR_SOCKET, rim_of(state), rim, side)
	if state == LOCKED:
		# A blank plate: a screw's slot across it.
		var middle := rect.get_center()
		canvas.draw_line(middle - Vector2(side * 0.22, 0.0), middle + Vector2(side * 0.22, 0.0), COLOR_LOCKED, maxf(side * 0.11, 1.0), true)
		return
	var fill := fill_of(info)
	if state == PLAN and fill > 0.0:
		var inner := rect.grow(-rim)
		var full := state == PLAN and fill >= 0.999
		var height := inner.size.y * fill
		canvas.draw_rect(Rect2(inner.position.x, inner.end.y - height, inner.size.x, height), Color(COLOR, FILL_FULL if full else FILL))
	var texture := texture_of(icon_of(info), suffix)
	if texture != null:
		var dim := state == PLAN and fill < 0.999
		var size := side * ICON
		canvas.draw_texture_rect(texture, Rect2(rect.get_center() - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(COLOR, ICON_DIM if dim else 1.0))
	if int(info.get("count", -1)) >= 0:
		_count(canvas, rect, int(info["count"]), side)
	if flash > 0.0:
		_plate(canvas, rect, Color(COLOR_FLASH, 0.8 * flash), Color.TRANSPARENT, 0.0, side)


## §8яф.22: a count (the sheets of «Личное дело») in the slot's lower right corner - cold
## white over a dark outline, COUNT_FONT of the side high.
static func _count(canvas: CanvasItem, rect: Rect2, count: int, side: float) -> void:
	var font := ThemeDB.fallback_font
	var size := maxi(roundi(side * COUNT_FONT), 6)
	var at := Vector2(rect.position.x, rect.end.y - side * 0.08)
	canvas.draw_string_outline(font, at, str(count), HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - side * 0.1, size, maxi(roundi(size * 0.25), 1), COLOR_SOCKET)
	canvas.draw_string(font, at, str(count), HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - side * 0.1, size, COLOR)


## A rounded square of `fill` rimmed `rim` `width` wide; its corners by `side`.
static func _plate(canvas: CanvasItem, rect: Rect2, fill: Color, rim: Color, width: float, side: float) -> void:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.anti_aliasing = true
	_box.bg_color = fill
	_box.border_color = rim
	_box.set_border_width_all(roundi(width))
	_box.set_corner_radius_all(maxi(roundi(side * CORNER), 1))
	canvas.draw_style_box(_box, rect)


## A slot as a Control (the pause's «Прокачка», the run's summary): `info` drawn in
## its box, its icon the small picture.
class View:
	extends Control

	var info: Dictionary = {}:
		set(value):
			info = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var look := load("res://ui/trophy_slots.gd") as GDScript
		var side := minf(size.x, size.y)
		look.call(&"draw", self, Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side), info, 0.0, "_small")
