## The psychosis scale on the HUD: a 0..100 bar with the two glitch thresholds
## (signed with what a glitch does from there: "ток", "ярость"), the mark of the
## base (signed "база" under it) and what psychosis gives: "урон и защита +4.5 %".
## It listens to Events.psychosis_changed and reads the bonus from the
## DrumController given to bind(). Everything is laid out from the control's `size`.
## Rules: docs/features/drum-brawl/design.md, section 10.4. In the drum's loop
## (rules §8в.12, R-51): 40 «фантомы», 70 «больше фантомов», 100 «срыв», no
## bonus line (no bonus there).
class_name PsychosisBar
extends Control

const SCALE_MAX := 100.0
const CAPTION := &"PSY_CAPTION"
const VALUE_TEXT := "%d"
const BONUS_TEXT := "+%s %%"
## The bonus raises the damage dealt and lowers the damage taken (section 5.4).
const BONUS_LABEL_TEXT := &"PSY_BONUS"
const MID_TEXT := &"PSY_MID"
const HIGH_TEXT := &"PSY_HIGH"
const LOOP_MID_TEXT := &"PSY_LOOP_MID"
const LOOP_HIGH_TEXT := &"PSY_LOOP_HIGH"
const LOOP_TOP_TEXT := &"PSY_LOOP_TOP"
const BASE_TEXT := &"PSY_BASE"
## Rules §8яа.1 (task 22): the floor - a dark fill under it, «дно» below.
const FLOOR_TEXT := &"PSY_FLOOR"
const COLOR_FLOOR_FILL := Color(0.0, 0.0, 0.02, 0.45)
## Rules §8яа.3 (task 22): «АМПУЛА ×N» under the bar with its key by the device,
## grey when it may not be pricked; the hold's ring by it.
const AMPOULE_TEXT := &"PSY_AMPOULE"
## Task 57: psychosis is static (art/static_look.gd), not violet.
const STATIC := preload("res://art/static_look.gd")
const AMPOULE_HINT := &"HINT_AMPOULE"
const COLOR_AMPOULE := Palette.GLITCH_PALE
const COLOR_AMPOULE_OFF := Color(0.55, 0.57, 0.6)
const RING_SIZE := 22.0
## The lead (the integration look, after task 22): a dark backing under the whole
## block - the caption, the thresholds, the bar, the floor, the ampoules' row - so
## it reads on a lit floor and over props; no colour of its own (no signal).
const COLOR_BACKING := Color(0.0, 0.0, 0.0, 0.5)
const BACKING_PAD := 8.0
## Rules §8яд (task 25, section 6): a rest's drain to the floor drawn this long.
const DRAIN_SEC := 1.0
## Task 58 (rules §8яу.36, 44): the psychosis ladder - the game's node in
## LADDER_GROUP (step() 0..4, step_changed(step, previous), swap_started(room)).
## Its four thresholds are the knobs STEP_KEYS, their defaults the ladder's
## («Порог» moves all four); `psychosis/ladder` 0 - no ladder, the scale as
## before task 58. Looked for every LADDER_LOOK_SEC (it may come after the HUD).
const LADDER_GROUP := &"psychosis_ladder"
const LADDER_KEY := &"psychosis/ladder"
const STEP_KEYS: Array[StringName] = [&"psychosis/step_noise", &"psychosis/step_double", &"psychosis/step_swap", &"psychosis/step_lie"]
const LADDER_LOOK_SEC := 0.5


## The hold's ring: the share of the hold, drawn as an arc.
class HoldRing:
	extends Control

	var share: float = 0.0

	func _draw() -> void:
		var centre := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - 2.0
		draw_arc(centre, radius, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.2), 3.0, true)
		if share > 0.0:
			draw_arc(centre, radius, -PI / 2.0, -PI / 2.0 + TAU * share, 32, Palette.GLITCH_PALE, 3.0, true)
const TICK_FONT := 14

const COLOR_BACK := Color(0.55, 0.62, 0.72, 0.25)
## Task 57 (art bible §2): psychosis is static at every height - its grain
## harsher and faster as it grows (STATIC.set_power), never a colour of its own.
## Never red: red is the enemies.
const COLOR_FILL := STATIC.KEY
## The thresholds' signs: the static's cold white.
const COLOR_SIGN := Palette.GLITCH_PALE
const COLOR_THRESHOLD := Color(1.0, 1.0, 1.0, 0.9)
const COLOR_BASE := Palette.GLITCH_PALE

## Rows from the top, as shares of the height: the text line, the signs of the
## thresholds, the bar, the sign of the base.
const TEXT_SHARE := 0.3
const TICK_SHARE := 0.23
const BAR_SHARE := 0.2
const MARK_WIDTH := 3.0
## The caption takes this share of the width on the text line, the bonus the rest.
const CAPTION_SHARE := 0.38

var _controller: DrumController
var _backing: ColorRect
var _back: ColorRect
var _fill: ColorRect
var _mid_mark: ColorRect
var _high_mark: ColorRect
var _base_mark: ColorRect
var _top_mark: ColorRect
var _caption: Label
var _bonus: Label
var _mid_label: Label
var _high_label: Label
var _ampoule: Label
var _ring: HoldRing
var _floor_fill: ColorRect
var _floor: bool = false
var _base_label: Label
var _top_label: Label
var _loop: bool = false
var _total: float = 0.0
var _base: float = 0.0
## §8яд: a rest's drain drawn - from what, how long still.
var _drain_from: float = 0.0
var _drain_left: float = 0.0
var _ladder: Node
var _ladder_wait: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(360.0, 90.0)
	# Nothing to show until a controller is bound.
	visible = false


func _ready() -> void:
	# Task 57: what it draws in the static's key is static (its fill, its arc).
	STATIC.wear(self)
	# First, so everything of the block draws over it.
	_backing = _rect("Backing", COLOR_BACKING)
	_back = _rect("Back", COLOR_BACK)
	_fill = _rect("Fill", COLOR_FILL)
	_fill.use_parent_material = true
	_floor_fill = _rect("FloorFill", COLOR_FLOOR_FILL)
	_ampoule = UiStyle.label("", UiStyle.FONT_SMALL, COLOR_AMPOULE)
	_ampoule.name = "Ampoule"
	_ampoule.visible = false
	add_child(_ampoule)
	_ring = HoldRing.new()
	_ring.name = "AmpouleRing"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.size = Vector2(RING_SIZE, RING_SIZE)
	_ring.visible = false
	add_child(_ring)
	Settings.device_changed.connect(func(_gamepad: bool) -> void: refresh())
	_mid_mark = _rect("MidMark", COLOR_THRESHOLD)
	_high_mark = _rect("HighMark", COLOR_THRESHOLD)
	_base_mark = _rect("BaseMark", COLOR_BASE)
	_top_mark = _rect("TopMark", COLOR_THRESHOLD)
	_caption = UiStyle.label(tr(CAPTION), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_caption.name = "Caption"
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_caption)
	_bonus = UiStyle.label("", UiStyle.FONT_SMALL)
	_bonus.name = "Bonus"
	_bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bonus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_bonus)
	_mid_label = _tick_label("MidLabel", tr(MID_TEXT), COLOR_SIGN)
	_high_label = _tick_label("HighLabel", tr(HIGH_TEXT), COLOR_SIGN)
	_base_label = _tick_label("BaseLabel", tr(BASE_TEXT), COLOR_BASE)
	_top_label = _tick_label("TopLabel", tr(LOOP_TOP_TEXT), COLOR_SIGN)
	resized.connect(_layout)
	Events.psychosis_changed.connect(_on_psychosis_changed)
	Events.psychosis_drained.connect(_on_drained)
	Events.drum_changed.connect(refresh)
	refresh()


## The controller whose psychosis is shown.
func bind(controller: DrumController) -> void:
	_controller = controller
	if is_node_ready():
		refresh()


## Rereads psychosis from the controller.
func refresh() -> void:
	if not is_node_ready():
		return
	if is_instance_valid(_controller):
		# Rules §3а.9: no scale in the presets without psychosis (DrumPresets.has_psychosis).
		visible = _controller.is_enabled() and _controller.psychosis_shown()
		_total = _controller.psychosis_total()
		# §8яа.1: with the floor its mark and sign are the floor's.
		_floor = _controller.floor_on()
		_base = _controller.psychosis_floor() if _floor else _controller.psychosis_base()
		_loop = _controller.is_loop()
	_base_label.text = tr(FLOOR_TEXT if _floor else BASE_TEXT)
	_floor_fill.visible = _floor and _base > 0.0
	_show_ampoule()
	_caption.text = "%s %s" % [tr(CAPTION), VALUE_TEXT % roundi(drawn_total())]
	_bonus.text = "" if _loop else bonus_label_text()
	_bonus.visible = not _loop
	_mid_label.text = tr(LOOP_MID_TEXT if _loop else MID_TEXT)
	_high_label.text = tr(LOOP_HIGH_TEXT if _loop else HIGH_TEXT)
	_top_mark.visible = _loop
	_top_label.visible = _loop
	_fill.color = fill_color()
	STATIC.set_power(_total)
	_layout()


## §8яа.3: «АМПУЛА ×N · C — ампула: психоз до дна», grey when it may not be pricked.
func _show_ampoule() -> void:
	var on := _floor and is_instance_valid(_controller)
	_ampoule.visible = on
	_ring.visible = on
	if not on:
		return
	_ampoule.text = "%s   %s" % [tr(AMPOULE_TEXT) % _controller.ampoules_left(), Settings.hint(tr(AMPOULE_HINT), Settings.is_gamepad())]
	_ampoule.add_theme_color_override(&"font_color", COLOR_AMPOULE if _controller.can_use_ampoule() else COLOR_AMPOULE_OFF)


func _process(delta: float) -> void:
	_ladder_wait -= delta
	if _ladder_wait <= 0.0:
		_ladder_wait = LADDER_LOOK_SEC
		ladder()
	if _drain_left > 0.0:
		_drain_left = maxf(_drain_left - delta, 0.0)
		_caption.text = "%s %s" % [tr(CAPTION), VALUE_TEXT % roundi(drawn_total())]
		_layout()
	if _ring == null or not _ring.visible or not is_instance_valid(_controller):
		return
	var share := _controller.ampoule_hold_share()
	if not is_equal_approx(share, _ring.share):
		_ring.share = share
		_ring.queue_redraw()


## The ampoules' line now ("" none shown).
func ampoule_text() -> String:
	return _ampoule.text if _ampoule != null and _ampoule.visible else ""


## Psychosis shown, 0..100.
func shown_total() -> float:
	return _total


## What the bar draws now: psychosis, or on its way down to the floor in a
## rest's drain (§8яд, section 6).
func drawn_total() -> float:
	if _drain_left <= 0.0:
		return _total
	return lerpf(_total, _drain_from, _drain_left / DRAIN_SEC)


func is_draining() -> bool:
	return _drain_left > 0.0


## §8яд: a rest took psychosis down - the bar drains it in DRAIN_SEC.
func _on_drained(from: float, _to: float) -> void:
	_drain_from = from
	_drain_left = DRAIN_SEC


func shown_base() -> float:
	return _base


## The bonus as written next to the scale: "+4.5 %", "+50 %".
func bonus_text() -> String:
	var percent := 0.0
	if is_instance_valid(_controller):
		percent = _controller.psychosis_bonus() * 100.0
	var whole := roundf(percent)
	if absf(percent - whole) < 0.05:
		return BONUS_TEXT % ("%d" % int(whole))
	return BONUS_TEXT % ("%.1f" % percent)


## The bonus line next to the scale: "урон и защита +4.5 %".
func bonus_label_text() -> String:
	return tr(BONUS_LABEL_TEXT) % bonus_text()


## Task 57: the static's key at every height (the grain's power tells the tier).
func fill_color() -> Color:
	return COLOR_FILL


func get_back() -> ColorRect:
	return _back


func get_fill() -> ColorRect:
	return _fill


func get_mid_mark() -> ColorRect:
	return _mid_mark


func get_high_mark() -> ColorRect:
	return _high_mark


func get_base_mark() -> ColorRect:
	return _base_mark


func get_bonus_label() -> Label:
	return _bonus


func get_caption_label() -> Label:
	return _caption


## The signs under and over the marks: "ток" at 40, "ярость" at 70, "база".
func get_mid_label() -> Label:
	return _mid_label


func get_high_label() -> Label:
	return _high_label


func get_base_label() -> Label:
	return _base_label


## The loop's sign at 100: «срыв» (hidden out of the loop).
func get_top_label() -> Label:
	return _top_label


func _layout() -> void:
	if _back == null:
		return
	var text_height := size.y * TEXT_SHARE
	var tick_height := size.y * TICK_SHARE
	var bar_height := size.y * BAR_SHARE
	var bar_top := text_height + tick_height
	var below := bar_top + bar_height
	_back.position = Vector2(0.0, bar_top)
	_back.size = Vector2(size.x, bar_height)
	_fill.position = _back.position
	_fill.size = Vector2(size.x * clampf(drawn_total() / SCALE_MAX, 0.0, 1.0), bar_height)
	_floor_fill.position = _back.position
	_floor_fill.size = Vector2(size.x * clampf(_base / SCALE_MAX, 0.0, 1.0), bar_height)
	var mid := _threshold(&"psychosis/glitch_mid")
	var high := _threshold(&"psychosis/glitch_high")
	_place_mark(_mid_mark, mid, bar_top, bar_height)
	_place_mark(_high_mark, high, bar_top, bar_height)
	# The base mark reaches down to its sign, so it reads apart from the thresholds.
	var drop := bar_height * 0.3
	_place_mark(_base_mark, _base, bar_top, bar_height + drop)
	# The thresholds are signed above the bar, the base below: the base can
	# stand close to 40 and the signs must not cover each other.
	_place_label(_mid_label, mid, text_height, tick_height)
	_place_label(_high_label, high, text_height, tick_height)
	_place_label(_base_label, _base, below, size.y - below)
	_place_mark(_top_mark, SCALE_MAX, bar_top, bar_height)
	_place_label(_top_label, SCALE_MAX, text_height, tick_height)
	_caption.position = Vector2.ZERO
	_caption.size = Vector2(size.x * CAPTION_SHARE, text_height)
	_bonus.position = Vector2(size.x * CAPTION_SHARE, 0.0)
	_bonus.size = Vector2(size.x * (1.0 - CAPTION_SHARE), text_height)
	# §8яа.3: the ampoules' row over the bar, by its right edge, its ring before it
	# (under the bar it lay on the controls' hint and ran off the screen's edge).
	_ampoule.reset_size()
	var row := _ampoule.get_minimum_size()
	_ampoule.size = row
	_ampoule.position = Vector2(size.x - row.x, -row.y - 2.0)
	_ring.position = Vector2(_ampoule.position.x - RING_SIZE - 6.0, _ampoule.position.y + (row.y - RING_SIZE) * 0.5)
	# The backing: from the ampoules' row (or the caption) down to the floor's sign,
	# from the ring (or the bar's left end) to its right end, a pad round it.
	var top := _ampoule.position.y if _ampoule.visible else 0.0
	var left := minf(0.0, _ring.position.x) if _ring.visible else 0.0
	_backing.position = Vector2(left - BACKING_PAD, top - BACKING_PAD)
	_backing.size = Vector2(size.x - left + BACKING_PAD * 2.0, size.y - top + BACKING_PAD * 2.0)


## The dark backing under the block.
func get_backing() -> ColorRect:
	return _backing


## Centres a mark on `value` of the 0..100 scale.
func _place_mark(mark: ColorRect, value: float, top: float, height: float) -> void:
	var x := size.x * clampf(value / SCALE_MAX, 0.0, 1.0)
	mark.position = Vector2(x - MARK_WIDTH / 2.0, top)
	mark.size = Vector2(MARK_WIDTH, height)


## Centres a sign on `value` of the scale, kept inside the control.
func _place_label(label: Label, value: float, top: float, height: float) -> void:
	var width := maxf(label.get_minimum_size().x, 1.0)
	var x := size.x * clampf(value / SCALE_MAX, 0.0, 1.0) - width / 2.0
	label.position = Vector2(clampf(x, 0.0, maxf(size.x - width, 0.0)), top)
	label.size = Vector2(width, maxf(height, 1.0))


func _tick_label(node_name: String, text: String, color: Color) -> Label:
	var label := UiStyle.label(text, TICK_FONT, color)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _rect(node_name: String, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = node_name
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _threshold(key: StringName) -> float:
	return Tuning.f(key, Psychosis.DEFAULTS[key])


func _on_psychosis_changed(total: float, base: float, _accumulated: float) -> void:
	_total = total
	_base = base
	refresh()


# --- the ladder (task 58) ---------------------------------------------------

## The ladder's node in `tree` (null: none).
static func ladder_of(tree: SceneTree) -> Node:
	if tree == null:
		return null
	var node := tree.get_first_node_in_group(LADDER_GROUP)
	return node if node != null and node.has_method(&"step") else null


## True when the ladder `node` stands and `psychosis/ladder` is on.
static func ladder_on(node: Node) -> bool:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return false
	if node.has_method(&"on"):
		return bool(node.call(&"on"))
	return not Tuning.has_key(LADDER_KEY) or Tuning.f(LADDER_KEY, Tuning.default_of(LADDER_KEY)) > 0.5


## The step the ladder `node` stands on, 0..4 (0: none, or no ladder).
static func step_of(node: Node) -> int:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return 0
	# Read first: the ladder's reading registers its knobs.
	var step := clampi(int(node.call(&"step")), 0, STEP_KEYS.size())
	return step if ladder_on(node) else 0


## The four thresholds now («Порог»'s shift in them): the ladder's own when it
## gives them (thresholds()), else its knobs; [] until it has read them.
static func step_values(node: Node = null) -> Array[float]:
	var out: Array[float] = []
	if node != null and is_instance_valid(node) and node.has_method(&"thresholds"):
		out.assign(node.call(&"thresholds"))
		return out
	for key in STEP_KEYS:
		if not Tuning.has_key(key):
			return []
		out.append(Tuning.f(key, Tuning.default_of(key)))
	return out


## The ladder shown (looked up anew when the one known is gone).
func ladder() -> Node:
	if _ladder != null and is_instance_valid(_ladder) and _ladder.is_inside_tree():
		return _ladder
	_ladder = ladder_of(get_tree()) if is_inside_tree() else null
	if _ladder != null and _ladder.has_signal(&"step_changed") and not _ladder.is_connected(&"step_changed", _on_step_changed):
		_ladder.connect(&"step_changed", _on_step_changed)
		refresh.call_deferred()
	return _ladder


## The step the scale shows, 0..4.
func ladder_step() -> int:
	return step_of(ladder())


## The ladder's four marks on the scale ([]: no ladder - the marks as before it).
func ladder_marks() -> Array[float]:
	var node := ladder()
	step_of(node)
	if ladder_on(node):
		return step_values(node)
	var none: Array[float] = []
	return none


func _on_step_changed(_step: int, _previous: int) -> void:
	refresh()
