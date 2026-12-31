## The drum on the HUD's dial (§10.1-10.3, §8як.8): the places of its passives on a circle with their icons and level
## notches, the trophies in the middle (§8яф.2-6), the jam and the seal over it; right of it the run's own chamber with
## its shots (hud_chamber.gd). Reads the DrumLive given to bind(); drawn anew only when what it shows changes; laid out from `size`.
class_name DrumWidget
extends Control

const LOOK := preload("res://ui/dial_chamber.gd")
const LEVEL := preload("res://ui/card_level.gd")
const TROPHY := preload("res://ui/trophy_slots.gd")
## §8яэ.4: the seal on F, its stamp over the drum.
const SEAL_STAMP := preload("res://ui/seal_stamp.gd")
const CHAMBER := preload("res://ui/hud_chamber.gd")
const PLAN_TEXT := &"DRUM_TROPHY_PLAN"
const JAMMED_TEXT := &"DRUM_JAMMED_TEXT"
## Opacity of the whole widget while there are no live enemies.
const DIM_ALPHA := 0.35
## The dial's pixels: its radius, the ring round the places, the circle their centres stand on, a place's radius
## (LOOK.DIAL_RADIUS), a trophy's side and the gap between two.
const DIAL_UNIT := 82.1
const RING := 78.0
const RING_WIDTH := 1.5
const RING_COLOR := Color(HudDial.COLOR_EDGE, 0.8)
const ORBIT := 56.0
const SLOT_SIDE := 24.0
const SLOT_GAP := 4.0
const SLOT_COLUMNS := 2
## The one line under the trophies, between the places at the foot: its baseline, its letters.
const LINE_BASE := 34.0
const LINE_FONT := 7.6
const LINE_FONT_MIN := 6
## The plan's line full (the next shot is the plan's) and filling.
const PLAN_ALPHA := 0.75

## The run's own chamber, apart from the places.
var own := CHAMBER.new()

var _controller: DrumLive
## The places and the four trophies' slots as read last (Drum.slots, DrumLive.trophy_slot), how long each slot still
## flashes (s).
var _places: Array[Drum.Slot] = []
var _slots: Array[Dictionary] = []
var _slot_flash: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _jammed: bool = false
var _center: Vector2 = Vector2.ZERO
var _radius: float = 0.0
## §8яэ.4: the seal's stamp over the drum while F is sealed (null none).
var _seal_stamp: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Nothing to show until a controller is bound.
	visible = false


func _ready() -> void:
	own.name = "OwnChamber"
	add_child(own)
	resized.connect(_layout)
	Events.drum_changed.connect(refresh)
	Events.trophy_slots_changed.connect(refresh)
	Events.trophy_worked.connect(_on_trophy_worked)
	_layout()
	refresh()


func _process(delta: float) -> void:
	advance(delta)


## The controller whose drum is shown.
func bind(controller: DrumLive) -> void:
	_controller = controller
	own.bind(controller)
	if is_node_ready():
		refresh()


## Moves the trophies' flashes by `delta` seconds; what changes with no word of it - the jam, the seal, the plan's per
## cent - is read here.
func advance(delta: float) -> void:
	for index in _slot_flash.size():
		if _slot_flash[index] > 0.0:
			_slot_flash[index] = maxf(_slot_flash[index] - delta, 0.0)
			queue_redraw()
	if not is_instance_valid(_controller):
		return
	if _controller.is_jammed() != _jammed:
		_jammed = _controller.is_jammed()
		queue_redraw()
	if _controller.is_sealed() != (_seal_stamp != null):
		_show_seal()
	_read_trophies()


## Rereads the drum: its places, the trophies, the dimming.
func refresh() -> void:
	if not is_node_ready() or not is_instance_valid(_controller):
		return
	visible = _controller.is_enabled()
	modulate.a = DIM_ALPHA if is_dimmed() else 1.0
	_jammed = _controller.is_jammed()
	_places = _controller.drum.slots()
	_read_trophies()
	queue_redraw()


## §8яф.6: the four slots as the controller says them now.
func _read_trophies() -> void:
	var now: Array[Dictionary] = []
	for index in Drum.TROPHY_SLOTS:
		now.append(_controller.trophy_slot(index))
	if now != _slots:
		_slots = now
		queue_redraw()


## §8т.8: the drum jammed in a fixer's field.
func is_jammed() -> bool:
	return _jammed


## True while the drum cannot be used for lack of enemies.
func is_dimmed() -> bool:
	return is_instance_valid(_controller) and not _controller.combat_active


## The seal's stamp on while F is sealed, off as it ends.
func _show_seal() -> void:
	if _seal_stamp == null:
		_seal_stamp = SEAL_STAMP.new()
		add_child(_seal_stamp)
	else:
		_seal_stamp.queue_free()
		_seal_stamp = null


## The places drawn now, in order.
func places() -> Array[Drum.Slot]:
	return _places


## Place `index`'s centre: on the circle, clockwise, two of them level on top; on whole pixels, so the small icons and
## letters come out equally sharp in every place.
func place_center(index: int) -> Vector2:
	var angle := -PI * 0.5 + TAU * (float(index) + 0.5) / float(maxi(_places.size(), 1))
	return (_center + Vector2.from_angle(angle) * ORBIT * _unit()).round()


func place_radius() -> float:
	return LOOK.DIAL_RADIUS * _unit()


## What place `index` is drawn as: &"passive" or &"empty" (LOOK.kind_of).
func place_kind(index: int) -> StringName:
	return LOOK.kind_of(_controller.drum, _places[index].place)


## The icon place `index` wears (ChamberIcon's id).
func place_icon(index: int) -> StringName:
	return ChamberIcon.icon_of(place_kind(index), _places[index].module)


## The level's notches on place `index`; 0 none.
func place_level(index: int) -> int:
	return LEVEL.chamber_level(_controller.drum, _places[index].place)


## What slot `index` says now (DrumLive.trophy_slot's dictionary; {} none).
func trophy_slot_info(index: int) -> Dictionary:
	return _slots[index] if index >= 0 and index < _slots.size() else {}


## 1..0 while slot `index` flashes (its trophy went off); 0 at rest.
func trophy_slot_flash(index: int) -> float:
	return _slot_flash[index] / TROPHY.FLASH_SEC


## Slot `index`'s square in the dial's middle, two by two (the first top left: tier 1's boss's).
func trophy_slot_rect(index: int) -> Rect2:
	var side := SLOT_SIDE * _unit()
	var step := side + SLOT_GAP * _unit()
	var cell := Vector2(float(index % SLOT_COLUMNS), floorf(float(index) / SLOT_COLUMNS))
	return Rect2(_center + (cell - Vector2.ONE) * step + Vector2.ONE * SLOT_GAP * _unit() * 0.5, Vector2.ONE * side)


## A trophy went off (Events.trophy_worked): its slot flashes.
func _on_trophy_worked(id: StringName, what: StringName, _amount: float) -> void:
	if what != Trophies.PROC:
		return
	for index in _slots.size():
		if StringName(_slots[index]["id"]) == id:
			_slot_flash[index] = TROPHY.FLASH_SEC
			queue_redraw()


## The per cent of «Встречный план» in a slot; -1 with none.
func plan() -> float:
	var out := -1.0
	for info in _slots:
		out = maxf(out, float(info["plan"]))
	return out


## The line under the trophies: the jam's word (§8т.8), else «ПЛАН N %» (§8щ.3), else nothing.
func line_text() -> String:
	if _jammed:
		return Strings.of(JAMMED_TEXT)
	return Strings.of(PLAN_TEXT) % roundi(plan()) if plan() >= 0.0 else ""


## Centre and radius of the drum's circle inside the control.
func circle_center() -> Vector2:
	return _center


func circle_radius() -> float:
	return _radius


## The dial's pixel in this control.
func _unit() -> float:
	return _radius / DIAL_UNIT


func _layout() -> void:
	_radius = minf(size.x, size.y) * 0.5
	_center = size * 0.5
	own.position = _center + CHAMBER.PLACE.position - HudDial.CENTRE
	queue_redraw()


func _draw() -> void:
	if _radius <= 0.0 or not is_instance_valid(_controller):
		return
	draw_arc(_center, RING * _unit(), 0.0, TAU, 96, RING_COLOR, RING_WIDTH * _unit(), true)
	var drum := _controller.drum
	for index in _places.size():
		LOOK.draw(self, drum, _places[index].place, place_center(index), place_radius(), false, _jammed)
		LOOK.draw_notches(self, place_center(index), place_radius(), place_level(index), drum.level_cap, _jammed)
	for index in _slots.size():
		TROPHY.draw(self, trophy_slot_rect(index), _slots[index], trophy_slot_flash(index))
	_draw_line()


## The line under the trophies, centred; brighter for a full plan.
func _draw_line() -> void:
	var text := line_text()
	if text.is_empty():
		return
	var font := HudDial.plate_font(false, false)
	var px := maxi(roundi(LINE_FONT * _unit()), LINE_FONT_MIN)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var ink := Color(TROPHY.COLOR, 1.0 if _jammed or plan() >= TROPHY.PLAN_FULL - 0.001 else PLAN_ALPHA)
	draw_string(font, _center + Vector2(-width * 0.5, LINE_BASE * _unit()), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
