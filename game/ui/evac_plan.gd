## The evacuation plan of a floor the player leaves instead of clearing: a small
## plan in the corner all the time, a large one while `show_plan` (Tab) is held.
## Walls, places and their names, the exits, the loudspeakers, the carriers and
## the cases of implants, the snitch and the player.
##
## Colours carry the meaning of the whole game (levels design, rule 12): green
## is an exit, yellow an alarm, blue an implant. Every kind of mark has its own
## shape as well, and the large plan names them.
##
## North is up, as on the screen. The plan is drawn from the layout of the arena
## once per floor; only the marks of living things are redrawn every frame.
## Shown only on a floor that has exits.
class_name EvacPlan
extends Control

const SHOW_ACTION := &"show_plan"
## The small plan fits into this box in the top left corner.
const MINI_BOX := Vector2(300.0, 210.0)
const MINI_MARGIN := 20.0
## The debug hint of the top left corner stays readable above the small plan.
const MINI_TOP := 44.0
## The large plan lies over the rest of the HUD.
const BIG_Z := 5
## Share of the screen the large plan may take.
const BIG_SHARE := Vector2(0.8, 0.7)
const PAD := 8.0
const BIG_PAD := 20.0

const COLOR_BACK := Color(0.02, 0.03, 0.05, 0.82)
## Solid: whatever of the HUD lies under the large plan must not show through its legend.
const COLOR_BACK_BIG := Color(0.02, 0.03, 0.05, 1.0)
const COLOR_FRAME := Color(0.58, 0.66, 0.76, 0.5)
## Floor is lit, walls are dark: what can be walked reads first.
const COLOR_FLOOR := Color(0.17, 0.2, 0.28)
const COLOR_PLACE := Color(0.27, 0.31, 0.42)
const COLOR_WALL := Color(0.03, 0.04, 0.07)
const COLOR_PROP := Color(0.03, 0.04, 0.07, 0.6)
const COLOR_PLAYER := Color(1.0, 1.0, 1.0)

## Kinds of mark (get_marks).
const MARK_LIFT := &"lift"
const MARK_HOLE := &"hole"
const MARK_SPEAKER := &"speaker"
const MARK_CARRIER := &"carrier"
const MARK_CASE := &"case"
const MARK_SNITCH := &"snitch"
const MARK_PLAYER := &"player"

const CARRIER_GROUP := &"carriers"
const ENEMY_GROUP := &"enemies"
const LIFT_CABIN := Vector2(4.0, 2.0)
const LEGEND: Array[Array] = [
	[MARK_LIFT, "выход"], [MARK_CARRIER, "носитель"], [MARK_CASE, "имплант"],
	[MARK_SPEAKER, "динамик"], [MARK_SNITCH, "стукач"], [MARK_PLAYER, "ты"],
]

var _arena: Arena
var _player: Node3D
var _layout: RoomLayout
var _heading: String = ""
var _big: bool = false
## Tests hold the large plan open without the key.
var _big_forced: bool = false
var _base: Control
var _marks: Control
## Covers exactly what the plan covers: the edge arrows keep out of it.
var _frame: Control
## Where the map lies in this control, and pixels per metre.
var _map_rect: Rect2 = Rect2()
var _scale: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base = Control.new()
	_base.name = "Base"
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.draw.connect(_draw_base)
	add_child(_base)
	_marks = Control.new()
	_marks.name = "Marks"
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_frame = Control.new()
	_frame.name = "Frame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_place)
	set_process(visible)


func _process(_delta: float) -> void:
	var want_big := _big_forced or Input.is_action_pressed(SHOW_ACTION)
	if want_big != _big:
		_big = want_big
		_place()
	_marks.queue_redraw()


## Whose floor is drawn and who the player is. Call once.
func bind(arena: Arena, player: Node3D) -> void:
	_arena = arena
	_player = player


## Reads the layout of the arena again: call when a floor has been built.
## `heading` is written above the large plan.
func show_floor(heading: String = "") -> void:
	_heading = heading
	_layout = _arena.layout if is_instance_valid(_arena) else null
	visible = _layout != null and not _layout.exits.is_empty()
	_big = false
	set_process(visible)
	_place()


func clear() -> void:
	_layout = null
	visible = false
	set_process(false)


func is_shown() -> bool:
	return visible


func is_big() -> bool:
	return visible and _big


## Holds the large plan open (true) or leaves it to the key (false).
func set_big_forced(forced: bool) -> void:
	_big_forced = forced
	if is_inside_tree() and visible:
		_process(0.0)


## Screen rectangle the plan covers, frame included; no area while it is hidden.
func get_plan_rect() -> Rect2:
	if not visible:
		return Rect2()
	var rect := _frame_rect()
	rect.position += global_position
	return rect


## Where a point of the world lies on the plan, in screen coordinates.
func to_plan(world: Vector3) -> Vector2:
	var local := _arena.to_local(world) if is_instance_valid(_arena) else world
	return _layout_to_plan(Vector2(local.x, local.z)) + global_position


## Everything marked on the plan now: {kind, at (screen), color}. The player is last.
func get_marks() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	if _layout == null or not visible or not is_inside_tree():
		return marks
	for spot in _layout.exits:
		var kind := MARK_LIFT if spot.kind == ExitSpot.LIFT else MARK_HOLE
		marks.append(_mark(kind, _layout_to_plan(spot.position) + global_position, UiStyle.COLOR_EXIT, spot.facing))
	for speaker in _layout.speakers:
		marks.append(_mark(MARK_SPEAKER, _layout_to_plan(speaker) + global_position, UiStyle.COLOR_ALARM))
	for node in get_tree().get_nodes_in_group(CARRIER_GROUP):
		if is_alive(node):
			marks.append(_mark(MARK_CARRIER, to_plan((node as Node3D).global_position), UiStyle.COLOR_IMPLANT))
	for node in get_tree().get_nodes_in_group(ImplantCase.GROUP):
		var case := node as Node3D
		if case != null and not case.is_queued_for_deletion():
			marks.append(_mark(MARK_CASE, to_plan(case.global_position), UiStyle.COLOR_IMPLANT))
	for node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		if node is Snitch and is_alive(node):
			marks.append(_mark(MARK_SNITCH, to_plan((node as Node3D).global_position), UiStyle.COLOR_ALARM))
	if is_instance_valid(_player) and _player.is_inside_tree():
		var aim := Vector2.ZERO
		if _player.has_method(&"get_aim_direction"):
			var direction: Vector3 = _player.call(&"get_aim_direction")
			aim = Vector2(direction.x, direction.z)
		marks.append(_mark(MARK_PLAYER, to_plan(_player.global_position), COLOR_PLAYER, aim))
	return marks


## Names of the places written on the plan; only the large plan has room for them.
func get_place_names() -> PackedStringArray:
	var names := PackedStringArray()
	if _layout != null and is_big():
		for hall in _layout.halls:
			if not hall.title.is_empty():
				names.append(hall.title)
	return names


## Where the name of place `index` is written on the large plan, in this
## control's coordinates: centred on the place, as wide as the whole name (a name
## longer than its room runs over the walls instead of being cut), inside the map.
func get_place_label_rect(index: int) -> Rect2:
	if _layout == null or index < 0 or index >= _layout.halls.size():
		return Rect2()
	var hall := _layout.halls[index]
	var text_size := get_theme_default_font().get_string_size(
		hall.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.FONT_SMALL
	)
	var centre := _rect_to_plan(hall.rect).get_center()
	var corner := centre - text_size * 0.5
	corner.x = clampf(corner.x, _map_rect.position.x, maxf(_map_rect.end.x - text_size.x, _map_rect.position.x))
	return Rect2(corner, text_size)


func get_heading_text() -> String:
	return _heading if is_big() else ""


static func mark_color(kind: StringName) -> Color:
	match kind:
		MARK_LIFT, MARK_HOLE:
			return UiStyle.COLOR_EXIT
		MARK_CARRIER, MARK_CASE:
			return UiStyle.COLOR_IMPLANT
		MARK_SPEAKER, MARK_SNITCH:
			return UiStyle.COLOR_ALARM
	return COLOR_PLAYER


func _mark(kind: StringName, at: Vector2, color: Color, facing: Vector2 = Vector2.ZERO) -> Dictionary:
	return {"kind": kind, "at": at, "color": color, "facing": facing}


## True for a body that is in the game and not dead.
static func is_alive(node: Node) -> bool:
	var body := node as Node3D
	if body == null or not body.is_inside_tree() or body.is_queued_for_deletion():
		return false
	var health := body.get_node_or_null(^"Health") as Health
	return health == null or not health.is_dead()


func _layout_to_plan(point: Vector2) -> Vector2:
	if _layout == null:
		return _map_rect.position
	return _map_rect.position + (point - _layout.bounds().position) * _scale


## Fits the map into its box: the corner, or the middle of the screen.
func _place() -> void:
	if _layout == null or not is_inside_tree():
		return
	var floor_size := _layout.size.max(Vector2.ONE)
	var box := size * BIG_SHARE if _big else MINI_BOX
	_scale = minf(box.x / floor_size.x, box.y / floor_size.y)
	var map_size := floor_size * _scale
	if _big:
		_map_rect = Rect2((size - map_size) * 0.5, map_size)
	else:
		_map_rect = Rect2(Vector2(MINI_MARGIN + PAD, MINI_TOP + PAD), map_size)
	z_index = BIG_Z if _big else 0
	var frame := _frame_rect()
	_frame.position = frame.position
	_frame.size = frame.size
	_base.queue_redraw()
	_marks.queue_redraw()


## The map with its border, and on the large plan the heading and the legend.
func _frame_rect() -> Rect2:
	if _big:
		return _map_rect.grow(BIG_PAD).grow_individual(0.0, 34.0, 0.0, 34.0)
	return _map_rect.grow(PAD)


func _draw_base() -> void:
	if _layout == null:
		return
	if _big:
		# The fight goes on under the large plan; it is dimmed, not hidden.
		_base.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.02, 0.5))
	var frame := _frame_rect()
	_base.draw_rect(frame, COLOR_BACK_BIG if _big else COLOR_BACK)
	_base.draw_rect(frame, COLOR_FRAME, false, 1.0)
	_base.draw_rect(_map_rect, COLOR_FLOOR)
	for hall in _layout.halls:
		_base.draw_rect(_rect_to_plan(hall.rect), COLOR_PLACE)
	for index in _layout.obstacles.size():
		var is_wall := _layout.obstacle_kind(index) == RoomLayout.KIND_WALL
		_base.draw_rect(_rect_to_plan(_layout.obstacles[index]), COLOR_WALL if is_wall else COLOR_PROP)
	if not _big:
		return
	var font := get_theme_default_font()
	for index in _layout.halls.size():
		var title := _layout.halls[index].title
		if title.is_empty():
			continue
		var label := get_place_label_rect(index)
		# draw_string takes the baseline of the text.
		var at := Vector2(label.position.x, label.position.y + font.get_ascent(UiStyle.FONT_SMALL))
		_base.draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.FONT_SMALL, 4, Color(0.0, 0.0, 0.0, 0.85))
		_base.draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT)
	if not _heading.is_empty():
		_base.draw_string(
			font, Vector2(frame.position.x, frame.position.y + 26.0), _heading,
			HORIZONTAL_ALIGNMENT_CENTER, frame.size.x, UiStyle.FONT_BODY, UiStyle.COLOR_TEXT
		)
	# The legend: a mark of every kind and its name.
	var step := frame.size.x / float(LEGEND.size())
	for index in LEGEND.size():
		var kind: StringName = LEGEND[index][0]
		var at := Vector2(frame.position.x + step * (float(index) + 0.5) - 50.0, frame.end.y - 17.0)
		_draw_shape(_base, kind, at, mark_color(kind), Vector2.UP if kind == MARK_PLAYER else Vector2.ZERO)
		_base.draw_string(
			font, at + Vector2(16.0, 6.0), LEGEND[index][1], HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM
		)


func _draw_marks() -> void:
	if _layout == null:
		return
	for mark in get_marks():
		var at: Vector2 = mark["at"] - global_position
		_draw_shape(_marks, mark["kind"], at, mark["color"], mark["facing"])


## One mark. Every kind has a shape of its own, so colour is not the only signal.
func _draw_shape(canvas: Control, kind: StringName, at: Vector2, color: Color, facing: Vector2) -> void:
	var unit := 7.0 if _big else 4.0
	match kind:
		MARK_LIFT:
			# The cabin behind the doorway, to scale: the one thing the plan is for.
			var across := Vector2(-facing.y, facing.x)
			var half := LIFT_CABIN * 0.5 * _scale
			if facing == Vector2.ZERO or canvas == _base:
				canvas.draw_rect(Rect2(at - Vector2(unit, unit), Vector2(unit, unit) * 2.0), color)
				return
			var centre := at - facing * half.y
			var corners := PackedVector2Array([
				centre - across * half.x - facing * half.y, centre + across * half.x - facing * half.y,
				centre + across * half.x + facing * half.y, centre - across * half.x + facing * half.y,
			])
			canvas.draw_colored_polygon(corners, color)
		MARK_HOLE:
			canvas.draw_arc(at, unit, 0.0, TAU, 16, color, 2.0)
			canvas.draw_line(at - Vector2(unit, unit) * 0.6, at + Vector2(unit, unit) * 0.6, color, 2.0)
			canvas.draw_line(at - Vector2(unit, -unit) * 0.6, at + Vector2(unit, -unit) * 0.6, color, 2.0)
		MARK_SPEAKER:
			canvas.draw_rect(Rect2(at - Vector2(unit, unit) * 0.5, Vector2(unit, unit)), color)
		MARK_CARRIER:
			canvas.draw_colored_polygon(PackedVector2Array([
				at + Vector2(0.0, -unit), at + Vector2(unit, 0.0), at + Vector2(0.0, unit), at + Vector2(-unit, 0.0),
			]), color)
		MARK_CASE:
			canvas.draw_rect(Rect2(at - Vector2(unit, unit) * 0.8, Vector2(unit, unit) * 1.6), color, false, 2.0)
			canvas.draw_rect(Rect2(at - Vector2(unit, unit) * 0.3, Vector2(unit, unit) * 0.6), color)
		MARK_SNITCH:
			canvas.draw_colored_polygon(PackedVector2Array([
				at + Vector2(0.0, -unit), at + Vector2(unit, unit * 0.8), at + Vector2(-unit, unit * 0.8),
			]), color)
		_:
			canvas.draw_circle(at, unit + 1.5, Color(0.0, 0.0, 0.0, 0.8))
			canvas.draw_circle(at, unit, color)
			if facing.length_squared() > 0.0001:
				canvas.draw_line(at, at + facing.normalized() * unit * 2.2, color, 2.0)


func _rect_to_plan(rect: Rect2) -> Rect2:
	return Rect2(_layout_to_plan(rect.position), rect.size * _scale)
