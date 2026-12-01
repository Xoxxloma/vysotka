## The drum on the HUD: seven chambers on a circle, the cooldown ring around
## them, the chances of the next shot in the middle ("осечка 43 % · сбой 14 %")
## and the "install spent" mark below. The chamber that just fired flashes in the
## colour of what it did; a thin arc by the black chamber fills while its glitch
## recharges. It reads the DrumController given to bind() and redraws on
## Events.drum_changed; the rings, the flash and the pulse move every frame.
## Everything is laid out from the control's own `size`.
## Rules: docs/features/drum-brawl/design.md, sections 10.1-10.3.
class_name DrumWidget
extends Control

## Art bible, section 2: the chambers are the hero's, so a loaded one is his
## teal; its category is told by the colour of its letters and of a thin rim
## (ModuleDb.CATEGORY_COLORS, neutral colours). An empty one is grey. The black
## chamber is violet and square, the others round: it differs in shape too, for
## players who do not tell colours apart; a glitch in it pulses towards hot violet.
const CATEGORY_COLORS := ModuleDb.CATEGORY_COLORS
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
	&"lunge": "БК",
	&"stun": "ОГ",
}
const COLOR_EMPTY := Color(0.42, 0.45, 0.5)
## Palette.HERO, dimmed so the letters read on it.
const COLOR_LOADED := Color(0.18, 0.47, 0.46)
const COLOR_BLACK := Palette.GLITCH_DEEP
const COLOR_BLACK_RIM := Palette.GLITCH_PALE
const COLOR_GLITCH := Palette.GLITCH_HOT
const COLOR_RIM := Color(0.0, 0.0, 0.0, 0.7)
const COLOR_HAMMER := Color(1.0, 1.0, 1.0)
const COLOR_RING_BACK := Color(0.55, 0.62, 0.72, 0.3)
const COLOR_RING := Palette.HERO
const COLOR_RING_FLASH := Color(1.0, 1.0, 1.0)
const COLOR_RECHARGE := Color(Palette.GLITCH, 0.85)

## The chances of the next shot (section 10.3): over the whole drum, or the
## truth about the chamber under a visible hammer.
const MISFIRE_TEXT := "осечка %d %%"
const GLITCH_SHARE_TEXT := "сбой %d %%"
const FORECAST_SEPARATOR := " · "
const GLITCH_TEXT := "СБОЙ"
const INSTALL_USED_TEXT := "УСТАНОВКА ПОТРАЧЕНА"
const FORECAST_FONT := 14

## Opacity of the whole widget while there are no live enemies.
const DIM_ALPHA := 0.35
const FLASH_SEC := 0.25
## How long the chamber that fired glows in the colour of its outcome.
const SHOT_FLASH_SEC := 0.5
## Shares of the chamber's diameter: the glow around it, the recharge arc.
const SHOT_GLOW_SHARE := 0.85
const RECHARGE_ARC_SHARE := 0.68
const RECHARGE_ARC_WIDTH := 3.0
const PULSE_HZ := 2.0
## Shares of the circle radius.
const ORBIT_SHARE := 0.62
const CHAMBER_SHARE := 0.4
const RING_SHARE := 0.95
const RING_WIDTH_SHARE := 0.06
## Height kept under the circle for the install mark, as a share of the height.
## The mark wraps to two lines in the narrower widget (after 0d5d4fd).
const MARK_SHARE := 0.22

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
var _dot: float = 0.0
var _chamber_centers: Array[Vector2] = []
## The chamber that fired last (-1: none), how long it still glows, in which colour.
var _shot_chamber: int = -1
var _shot_left: float = 0.0
var _shot_color: Color = Color.WHITE
## A preset drum turns: the chamber under the hammer comes to the top (rules §3а),
## one chamber in DrumTurn.TURN_SEC, two turns and on at a spin.
var _turner := DrumTurn.new()
## The chamber that fired last (a drum fired at random turns it to the top).
var _last_fired: int = -1
## How many chambers the circle was laid out for.
var _laid_count: int = Drum.CHAMBERS


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A third smaller than it was (240 x 272): the circle covered the corner of the
	# field (the critic, after 0d5d4fd: a pipe's telegraph under it in the kitchen).
	custom_minimum_size = Vector2(160.0, 182.0)
	# Nothing to show until a controller is bound.
	visible = false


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
	_misfire = UiStyle.label("", FORECAST_FONT)
	_misfire.name = "Misfire"
	_misfire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_misfire.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_misfire)
	# Two lines: the words one under the other fit the narrower widget.
	_mark = UiStyle.label(INSTALL_USED_TEXT.replace(" ", "
"), UiStyle.FONT_SMALL, UiStyle.COLOR_WARN)
	_mark.name = "InstallMark"
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mark.visible = _install_used
	add_child(_mark)
	resized.connect(_layout)
	Events.drum_changed.connect(refresh)
	Events.drum_ready.connect(_on_drum_ready)
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_spun.connect(_on_drum_spun)
	_layout()
	refresh()


func _process(delta: float) -> void:
	advance(delta)


## The controller whose drum is shown.
func bind(controller: DrumController) -> void:
	_controller = controller
	if is_node_ready():
		refresh()


## Moves the ready flash, the glow of the chamber that fired and the glitch
## pulse by `delta` seconds.
func advance(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	_shot_left = maxf(_shot_left - delta, 0.0)
	var black := _black()
	if is_black_pulsing() and black >= 0 and black < _boxes.size():
		_pulse += delta
		_boxes[black].bg_color = black_color()
	if _turner.advance(delta):
		_place_chambers()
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
	if _shown_count() != _laid_count:
		_turner.reset(_top_now())
		_place_chambers()
	for chamber in Drum.CHAMBERS:
		_chambers[chamber].visible = chamber < _shown_count()
		if chamber >= _shown_count():
			continue
		var box := _boxes[chamber]
		box.bg_color = chamber_color(chamber)
		var under_hammer := chamber == hammer
		box.border_color = COLOR_HAMMER if under_hammer else _rim_color(chamber)
		box.set_border_width_all(_rim_width(under_hammer))
		_letters[chamber].text = chamber_text(chamber)
		_letters[chamber].add_theme_color_override(&"font_color", category_color(chamber))
	if not is_black_pulsing():
		_pulse = 0.0
	# One line in the rules, two lines in the middle of the drum.
	_misfire.text = misfire_text().replace(FORECAST_SEPARATOR, "\n")
	queue_redraw()


## The fill colour of a chamber now: the hero's teal with a module in it, grey
## when empty, the black one deep violet, moving towards hot violet and back
## while a glitch is loaded.
func chamber_color(chamber: int) -> Color:
	if chamber == _black():
		return black_color()
	return COLOR_LOADED if _category_of(chamber) != &"" else COLOR_EMPTY


## The colour of the category of the module in a chamber (its letters and rim);
## white for an empty chamber and the black one.
func category_color(chamber: int) -> Color:
	var category := _category_of(chamber) if chamber != _black() else &""
	return CATEGORY_COLORS.get(category, UiStyle.COLOR_TEXT)


## True for the round chambers; the black one is square.
func is_round(chamber: int) -> bool:
	return chamber != _black()


## How many chambers the drum shows: 3 or 7 for a preset, 7 for the old drum.
func chamber_count() -> int:
	return _shown_count()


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


## The chances of the next shot as the widget writes them: "осечка 43 % · сбой
## 14 %" over the whole drum (the glitch: a shot into the black chamber with a
## glitch in it); under a visible hammer the truth about that chamber:
## "осечка 100 %", "осечка 10 %" or "СБОЙ".
func misfire_text() -> String:
	if not is_instance_valid(_controller):
		return ""
	var forecast := _controller.forecast()
	var chance: float = forecast["chance"]
	if forecast["exact"]:
		return GLITCH_TEXT if forecast["glitch"] else MISFIRE_TEXT % roundi(chance * 100.0)
	var glitch: float = forecast.get("glitch_chance", 0.0)
	return "%s%s%s" % [
		MISFIRE_TEXT % roundi(chance * 100.0), FORECAST_SEPARATOR, GLITCH_SHARE_TEXT % roundi(glitch * 100.0),
	]


## The chamber that fired within the last SHOT_FLASH_SEC; -1 when none glows.
func glowing_chamber() -> int:
	return _shot_chamber if _shot_left > 0.0 else -1


## The colour of that glow: the colour of the outcome, as the caption has it.
func glow_color() -> Color:
	return _shot_color


## How far the black chamber has recharged: 0 right after a glitch went off, 1
## when a glitch is loaded (or nothing has started the recharge yet).
func recharge_fill() -> float:
	if not is_instance_valid(_controller) or _controller.drum.glitch_loaded:
		return 1.0
	var total := _controller.recharge_total()
	if total <= 0.0:
		return 1.0
	return clampf(1.0 - _controller.recharge_left() / total, 0.0, 1.0)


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
	# Drawn before the chambers, so the glow is a halo around the one that fired.
	var glowing := glowing_chamber()
	if glowing >= 0 and glowing < _chamber_centers.size():
		var strength := _shot_left / SHOT_FLASH_SEC
		draw_circle(_chamber_centers[glowing], _dot * SHOT_GLOW_SHARE, Color(_shot_color, strength))
	# The recharge of the black chamber: a thin arc that closes when the glitch is in.
	var recharge := recharge_fill()
	var black := _black()
	if recharge < 1.0 and black >= 0 and black < _chamber_centers.size():
		var at := _chamber_centers[black]
		draw_arc(at, _dot * RECHARGE_ARC_SHARE, -PI / 2.0, -PI / 2.0 + TAU * recharge, 32,
			COLOR_RECHARGE, RECHARGE_ARC_WIDTH, true)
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
	_dot = _radius * CHAMBER_SHARE
	_place_chambers()
	var orbit := _radius * ORBIT_SHARE
	var dot := _dot
	var inner := (orbit - dot / 2.0) * 2.0
	_misfire.position = _center - Vector2(inner, inner) / 2.0
	_misfire.size = Vector2(inner, inner)
	_mark.position = Vector2(0.0, circle_height)
	_mark.size = Vector2(size.x, mark_height)
	# Rim widths follow the radius.
	refresh()
	queue_redraw()


## The chambers round the circle: the first at twelve o'clock, the rest clockwise;
## a preset drum turned so that the chamber under the hammer is at twelve.
func _place_chambers() -> void:
	var count := _shown_count()
	_laid_count = count
	var orbit := _radius * ORBIT_SHARE
	var dot := _dot
	_chamber_centers.clear()
	for chamber in Drum.CHAMBERS:
		var angle := -PI / 2.0 + TAU * (float(chamber) - turned()) / count
		var panel := _chambers[chamber]
		_chamber_centers.append(_center + Vector2(cos(angle), sin(angle)) * orbit)
		panel.position = _chamber_centers[chamber] - Vector2(dot, dot) / 2.0
		panel.size = Vector2(dot, dot)
		_boxes[chamber].set_corner_radius_all(ceili(dot / 2.0) if is_round(chamber) else 0)


## The chambers shown: the bound drum's count, 7 before one is bound.
func _shown_count() -> int:
	if not is_instance_valid(_controller):
		return Drum.CHAMBERS
	return clampi(_controller.drum.chamber_count(), 1, Drum.CHAMBERS)


## How far the circle is turned now, in chambers: a preset drum turns, the old one stands.
func turned() -> float:
	if not is_instance_valid(_controller) or not _controller.drum.is_preset_drum():
		return 0.0
	return _turner.turn


## True while the circle is still turning.
func is_turning() -> bool:
	return _turner.is_turning()


## The chamber the circle turns to the top: the one under the hammer, or for a
## drum fired at random the one that fired last.
func _top_now() -> int:
	if not is_instance_valid(_controller):
		return 0
	if DrumPresets.is_random(_controller.preset()) and _last_fired >= 0:
		return _last_fired
	return _controller.drum.hammer


## The black (cursed) chamber of the drum shown; -1: none.
func _black() -> int:
	if not is_instance_valid(_controller):
		return Drum.BLACK
	return _controller.drum.black_chamber()


func _rim_color(chamber: int) -> Color:
	if chamber == _black():
		return COLOR_BLACK_RIM
	return category_color(chamber) if _category_of(chamber) != &"" else COLOR_RIM


## The category of the module in a chamber; empty when there is none.
func _category_of(chamber: int) -> StringName:
	if chamber == _black() or not is_instance_valid(_controller):
		return &""
	var def := ModuleDb.get_def(_controller.drum.module_at(chamber))
	return def.category if def != null else &""


func _rim_width(under_hammer: bool) -> int:
	return maxi(roundi(_radius * (0.05 if under_hammer else 0.02)), 4 if under_hammer else 2)


func _on_drum_ready() -> void:
	_flash_left = FLASH_SEC
	queue_redraw()


## F or Q turned the drum: the circle follows, a chamber in DrumTurn.TURN_SEC.
func _turn_to_top(fired: int) -> void:
	if not is_instance_valid(_controller) or not _controller.drum.is_preset_drum():
		return
	_last_fired = fired
	var count := _shown_count()
	var top := _top_now()
	if top == _turner.top():
		_turner.follow(top, count, DrumTurn.TURN_SEC * count, 1)
	else:
		_turner.follow(top, count, DrumTurn.TURN_SEC * posmod(top - _turner.top(), count))


func _on_drum_spun() -> void:
	if is_instance_valid(_controller) and _controller.drum.is_preset_drum():
		_turner.follow(_top_now(), _shown_count(), DrumTurn.SPIN_SEC, DrumTurn.SPIN_TURNS)


## Section 10.5: the chamber that went off flashes for half a second.
func _on_drum_fired(result: Dictionary) -> void:
	var chamber: int = result.get("chamber", -1)
	if chamber < 0 or chamber >= _shown_count():
		return
	_turn_to_top(chamber)
	if result.get("outcome", &"") == Drum.OUT_STEP:
		return
	_shot_chamber = chamber
	_shot_left = SHOT_FLASH_SEC
	_shot_color = ShotCaption.color_of(result.get("outcome", &""))
	queue_redraw()
