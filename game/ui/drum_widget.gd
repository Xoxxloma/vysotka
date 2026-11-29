## The drum on the HUD: seven chambers on a circle, the cooldown ring around
## them, the misfire number in the middle and the "install spent" mark below.
## It reads the DrumController given to bind() and redraws on Events.drum_changed;
## only the ring and the pulse of a loaded glitch move every frame.
## Everything is laid out from the control's own `size`.
## Rules: docs/features/drum-brawl/design.md, sections 10.1-10.3.
class_name DrumWidget
extends Control

## Colour of a module chamber by ModuleDef.category. Gold is not here: it belongs to elites.
const CATEGORY_COLORS: Dictionary[StringName, Color] = {
	&"impact": Color(1.0, 0.55, 0.2),
	&"elemental": Color(0.3, 0.7, 1.0),
	&"body": Color(0.4, 0.95, 0.5),
	&"mad": Color(1.0, 0.3, 0.8),
	&"rare": Color(0.72, 0.55, 1.0),
}
## One or two letters on a chamber by module id.
const ICONS: Dictionary[StringName, String] = {
	&"wave": "УВ",
	&"ram": "Т",
	&"uppercut": "А",
	&"chain": "ЦР",
	&"arson": "П",
	&"stim": "С",
	&"casing": "К",
	&"heartburst": "ВС",
	&"rage": "Я",
	&"rewind": "ПМ",
}
const COLOR_EMPTY := Color(0.42, 0.45, 0.5)
const COLOR_BLACK := Color(0.04, 0.04, 0.07)
const COLOR_BLACK_RIM := Color(0.8, 0.82, 0.9)
const COLOR_GLITCH := Color(1.0, 0.15, 0.15)
const COLOR_RIM := Color(0.0, 0.0, 0.0, 0.7)
const COLOR_HAMMER := Color(1.0, 1.0, 1.0)
const COLOR_RING_BACK := Color(0.55, 0.62, 0.72, 0.3)
const COLOR_RING := Color(0.1, 0.9, 1.0)
const COLOR_RING_FLASH := Color(1.0, 1.0, 1.0)

const MISFIRE_TEXT := "%d %%"
const GLITCH_TEXT := "СБОЙ"
const INSTALL_USED_TEXT := "УСТАНОВКА ПОТРАЧЕНА"

## Opacity of the whole widget while there are no live enemies.
const DIM_ALPHA := 0.35
const FLASH_SEC := 0.25
const PULSE_HZ := 2.0
## Shares of the circle radius.
const ORBIT_SHARE := 0.62
const CHAMBER_SHARE := 0.4
const RING_SHARE := 0.95
const RING_WIDTH_SHARE := 0.06
## Height kept under the circle for the install mark, as a share of the height.
const MARK_SHARE := 0.12

var _controller: DrumController
var _chambers: Array[Panel] = []
var _boxes: Array[StyleBoxFlat] = []
var _letters: Array[Label] = []
var _misfire: Label
var _mark: Label
var _install_used: bool = false
var _flash_left: float = 0.0
var _pulse: float = 0.0
var _center: Vector2 = Vector2.ZERO
var _radius: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240.0, 272.0)


func _ready() -> void:
	for chamber in Drum.CHAMBERS:
		var box := StyleBoxFlat.new()
		box.anti_aliasing = true
		var panel := Panel.new()
		panel.name = "Chamber%d" % chamber
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override(&"panel", box)
		add_child(panel)
		var letters := UiStyle.label("", UiStyle.FONT_SMALL)
		letters.name = "Letters"
		letters.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(letters)
		_chambers.append(panel)
		_boxes.append(box)
		_letters.append(letters)
	_misfire = UiStyle.label("", UiStyle.FONT_BODY)
	_misfire.name = "Misfire"
	_misfire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_misfire.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_misfire)
	_mark = UiStyle.label(INSTALL_USED_TEXT, UiStyle.FONT_SMALL, UiStyle.COLOR_DEATH)
	_mark.name = "InstallMark"
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mark.visible = _install_used
	add_child(_mark)
	resized.connect(_layout)
	Events.drum_changed.connect(refresh)
	Events.drum_ready.connect(_on_drum_ready)
	_layout()
	refresh()


func _process(delta: float) -> void:
	advance(delta)


## The controller whose drum is shown.
func bind(controller: DrumController) -> void:
	_controller = controller
	if is_node_ready():
		refresh()


## Moves the ready flash and the glitch pulse by `delta` seconds.
func advance(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	if is_black_pulsing() and not _boxes.is_empty():
		_pulse += delta
		_boxes[Drum.BLACK].bg_color = black_color()
	queue_redraw()


## The run director tells whether the install of this level is spent.
func set_install_used(used: bool) -> void:
	_install_used = used
	if _mark != null:
		_mark.visible = used


func is_install_used() -> bool:
	return _install_used


## Rereads the drum: colours, letters, the hammer, the number, dimming.
func refresh() -> void:
	if not is_node_ready() or not is_instance_valid(_controller):
		return
	visible = _controller.is_enabled()
	modulate.a = DIM_ALPHA if is_dimmed() else 1.0
	var hammer := highlighted_chamber()
	for chamber in Drum.CHAMBERS:
		var box := _boxes[chamber]
		box.bg_color = chamber_color(chamber)
		var under_hammer := chamber == hammer
		box.border_color = COLOR_HAMMER if under_hammer else _rim_color(chamber)
		box.set_border_width_all(_rim_width(under_hammer))
		_letters[chamber].text = chamber_text(chamber)
	if not is_black_pulsing():
		_pulse = 0.0
	_misfire.text = misfire_text()
	queue_redraw()


## The fill colour of a chamber now: the category of its module, grey when empty,
## the black one dark, moving towards the glitch colour and back while loaded.
func chamber_color(chamber: int) -> Color:
	if chamber == Drum.BLACK:
		return black_color()
	if not is_instance_valid(_controller):
		return COLOR_EMPTY
	var def := ModuleDb.get_def(_controller.drum.module_at(chamber))
	if def == null:
		return COLOR_EMPTY
	return CATEGORY_COLORS.get(def.category, COLOR_EMPTY)


func black_color() -> Color:
	if not is_black_pulsing():
		return COLOR_BLACK
	return COLOR_BLACK.lerp(COLOR_GLITCH, 0.5 - 0.5 * cos(_pulse * TAU * PULSE_HZ))


## The letters on a chamber: the module's icon, nothing for an empty or the black one.
func chamber_text(chamber: int) -> String:
	if not is_instance_valid(_controller):
		return ""
	var id := _controller.drum.module_at(chamber)
	if id == ModuleDb.NONE:
		return ""
	if ICONS.has(id):
		return ICONS[id]
	var def := ModuleDb.get_def(id)
	return def.title.left(1).to_upper() if def != null else "?"


## The chamber node, for layout checks: 0..6.
func chamber_node(chamber: int) -> Panel:
	return _chambers[chamber]


## The chamber shown under the hammer, -1 when the hammer is not shown.
func highlighted_chamber() -> int:
	if is_instance_valid(_controller) and _controller.hammer_visible():
		return _controller.drum.hammer
	return -1


## True while a glitch sits in the black chamber: it pulses.
func is_black_pulsing() -> bool:
	return is_instance_valid(_controller) and _controller.drum.glitch_loaded


## True while the drum cannot be used for lack of enemies.
func is_dimmed() -> bool:
	return is_instance_valid(_controller) and not _controller.combat_active


## How full the cooldown ring is: 0 right after a shot, 1 when the drum is ready.
func ring_fill() -> float:
	if not is_instance_valid(_controller):
		return 1.0
	var total := _controller.cooldown_total()
	if total <= 0.0:
		return 1.0
	return clampf(1.0 - _controller.cooldown_left() / total, 0.0, 1.0)


## True for a moment after the drum became ready.
func is_flashing() -> bool:
	return _flash_left > 0.0


## The misfire chance of the next shot as the widget writes it: "57 %" over the
## whole drum, or the truth about the chamber under a visible hammer.
func misfire_text() -> String:
	if not is_instance_valid(_controller):
		return ""
	var forecast := _controller.forecast()
	if forecast["exact"] and forecast["glitch"]:
		return GLITCH_TEXT
	var chance: float = forecast["chance"]
	return MISFIRE_TEXT % roundi(chance * 100.0)


func get_misfire_label() -> Label:
	return _misfire


func get_install_mark() -> Label:
	return _mark


## Centre and radius of the drum circle inside the control.
func circle_center() -> Vector2:
	return _center


func circle_radius() -> float:
	return _radius


func _draw() -> void:
	if _radius <= 0.0:
		return
	var ring_radius := _radius * RING_SHARE
	var width := maxf(_radius * RING_WIDTH_SHARE, 2.0)
	draw_arc(_center, ring_radius, 0.0, TAU, 64, COLOR_RING_BACK, width, true)
	var fill := ring_fill()
	if fill > 0.0:
		var color := COLOR_RING_FLASH if is_flashing() else COLOR_RING
		var line := width * (1.6 if is_flashing() else 1.0)
		# From twelve o'clock, clockwise.
		draw_arc(_center, ring_radius, -PI / 2.0, -PI / 2.0 + TAU * fill, 64, color, line, true)


func _layout() -> void:
	if _chambers.is_empty():
		return
	var mark_height := size.y * MARK_SHARE
	var circle_height := size.y - mark_height
	_radius = minf(size.x, circle_height) / 2.0
	_center = Vector2(size.x / 2.0, circle_height / 2.0)
	var dot := _radius * CHAMBER_SHARE
	var orbit := _radius * ORBIT_SHARE
	for chamber in Drum.CHAMBERS:
		# Chamber 1 at twelve o'clock, the rest clockwise.
		var angle := -PI / 2.0 + TAU * chamber / Drum.CHAMBERS
		var panel := _chambers[chamber]
		panel.position = _center + Vector2(cos(angle), sin(angle)) * orbit - Vector2(dot, dot) / 2.0
		panel.size = Vector2(dot, dot)
		_boxes[chamber].set_corner_radius_all(ceili(dot / 2.0))
	var inner := (orbit - dot / 2.0) * 2.0
	_misfire.position = _center - Vector2(inner, inner) / 2.0
	_misfire.size = Vector2(inner, inner)
	_mark.position = Vector2(0.0, circle_height)
	_mark.size = Vector2(size.x, mark_height)
	# Rim widths follow the radius.
	refresh()
	queue_redraw()


func _rim_color(chamber: int) -> Color:
	return COLOR_BLACK_RIM if chamber == Drum.BLACK else COLOR_RIM


func _rim_width(under_hammer: bool) -> int:
	return maxi(roundi(_radius * (0.05 if under_hammer else 0.02)), 4 if under_hammer else 2)


func _on_drum_ready() -> void:
	_flash_left = FLASH_SEC
	queue_redraw()
