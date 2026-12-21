## Task 105.3 (docs/levels/tier4.md §1.0 «Люстра»): a crystal chandelier over a
## hall of tier 4, its spot of light on the floor (∅ 2.5 m) - set by the room at
## `centre` (the room's XZ), the 2-3 of a room in their `order`.
##
## Its fall: `t4/chandelier_first` (15 s) after the fight begins (the room's
## first wave; begin() for a room of no waves) the first of a room's starts to
## fall, the next `t4/chandelier_gap` (12 s) after the last. Only one over open
## floor falls: 2 m at least (CLEAR) from its spot's edge to a wall or a thing
## on every side (RoomLayout.is_free) - one over a narrow place only lights.
## Warned `t4/chandelier_warn` (1 s): the spot blinks, a red edge round it; an
## enemy thrown or knocked into it then lies there till the blow (the press's
## rule, §8с.12). The blow: `t4/chandelier_damage` (35) to everyone in the circle
## (not the hero: task 44 - the press's rule, tier4.md §5 answer 2), a brute's
## armour (the piano's) broken; whoever stood in it set out to its nearest edge.
##
## Fallen, it lies to the end of the fight: a low cover of its circle (a body
## of the world, a block of the room's layout - the nav anew) and a switchboard
## on the floor (EnvTarget, bare): a body flung or thrown into it is out, the
## enemies round it stunned, then it rests `env/recharge`; never the brute
## (§2.17). Its emitters light the floor round it. At most `t4/chandelier_max`
## (4) lie at once: the oldest beyond goes dark - no light, no shock, a cover
## still. Its look: chandelier_look.gd.
## No class_name: preload("res://rooms/palace/chandelier.gd").
extends Node3D

const GROUP := &"palace_chandeliers"
const TAG := &"env_chandelier"
## Its spot's radius (∅ 2.5 m) and the free floor round it it falls only over.
const RADIUS := 1.25
const CLEAR := 2.0
## Fallen: its cover's height; a body touches its shock this far past its edge.
const COVER_HIGH := 0.7
const SHOCK_REACH := 0.15
const SHAKE := 0.3
enum State { HANGING, WARNING, DOWN, DARK }

const PH := preload("res://rooms/palace/palace_hazards.gd")
const PF := preload("res://rooms/palace/palace_floor.gd")
const LOOK := preload("res://rooms/palace/chandelier_look.gd")

## Its place: the centre of its spot in the room's XZ.
var centre: Vector2 = Vector2.ZERO
## Its turn among the room's (lower first); -1: its index under its parent.
var order: int = -1
var state: State = State.HANGING
## Seconds since the fight began; below 0 not begun.
var clock: float = -1.0
## How many fell before it (its age among the fallen), -1 still up.
var fell_index: int = -1

var _warn_left: float = 0.0
var _look: LOOK
var _mark: Telegraph
var _body: StaticBody3D
var _panel: EnvTarget
## Where it lies in the layout (its arena's then; unblocked from that one).
var _arena: Arena
var _blocked: RoomLayout
var _rect: Rect2 = Rect2()
var _held: Dictionary = {}
var _flying: Dictionary = {}
static var _falls: int = 0


func setup(p_centre: Vector2, p_order: int = -1) -> Node3D:
	centre = p_centre
	order = p_order
	return self


static func first() -> float:
	return PH.tuned(&"t4/chandelier_first")


static func gap() -> float:
	return maxf(PH.tuned(&"t4/chandelier_gap"), 0.1)


static func warn_sec() -> float:
	return maxf(PH.tuned(&"t4/chandelier_warn"), 0.0)


static func damage() -> float:
	return PH.tuned(&"t4/chandelier_damage")


static func most_lying() -> int:
	return maxi(roundi(PH.tuned(&"t4/chandelier_max")), 1)


func _ready() -> void:
	add_to_group(GROUP)
	name = "Chandelier%d" % get_index()
	if order < 0:
		order = get_index()
	position = Vector3(centre.x, 0.0, centre.y)
	_look = LOOK.new()
	_look.name = "Look"
	add_child(_look)
	_mark = Telegraph.new()
	_mark.name = "Edge"
	add_child(_mark)
	# Its knobs known to F1 from the room on.
	for key: StringName in PH.TUNING:
		PH.tuned(key)
	if not Events.wave_started.is_connected(_on_wave_started):
		Events.wave_started.connect(_on_wave_started)


## The fight begins: its clock from now (the room's first wave does it).
func begin() -> void:
	if clock < 0.0:
		clock = 0.0


func _on_wave_started(_index: int, _total: int) -> void:
	begin()


func _physics_process(delta: float) -> void:
	if clock < 0.0:
		return
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	clock += delta
	match state:
		State.HANGING:
			if _my_turn():
				_warn()
		State.WARNING:
			_warn_left -= delta
			PF.hold_the_thrown(self, covers, maxf(_warn_left, 0.0), _held, _flying)
			_look.warn(_warn_left, warn_sec())
			if _warn_left <= 0.0:
				_fall()
	if state == State.WARNING:
		_mark.show_circle(global_position, RADIUS, 0.0)
	else:
		_mark.clear()
	if state == State.DOWN:
		_look.spark(_panel != null and is_instance_valid(_panel) and _panel.is_ready())


## True when `world` is in its circle.
func covers(world: Vector3) -> bool:
	return Enemy.flat(world - global_position).length() <= RADIUS


## Only over open floor (tier4.md §1.0 «Где падает»): CLEAR from its spot's edge
## to the walls, the things, the pits and what lies (the other fallen ones).
func may_fall() -> bool:
	var arena := PF.arena_of(self)
	if arena == null or arena.layout == null:
		return true
	return arena.layout.is_free(PF.local(arena, global_position), RADIUS + CLEAR)


## Its turn now: the room's next fall is due (first, then a gap after each one
## begun) and it is the first in order of those still up that may fall.
func _my_turn() -> bool:
	var begun := 0
	var mine := true
	for node in get_tree().get_nodes_in_group(GROUP):
		if node == self or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var other := node as Node3D
		var other_state: int = other.get(&"state")
		if other_state != State.HANGING:
			begun += 1
		elif _before(other) and other.call(&"may_fall"):
			mine = false
	if clock < first() + gap() * begun:
		return false
	return mine and may_fall()


func _before(other: Node3D) -> bool:
	var other_order: int = other.get(&"order")
	if other_order != order:
		return other_order < order
	return other.get_instance_id() < get_instance_id()


func _warn() -> void:
	state = State.WARNING
	_warn_left = warn_sec()
	_held.clear()
	_flying.clear()
	Events.sfx.emit(&"press_hiss", global_position)
	if _warn_left <= 0.0:
		_fall()


## The blow: everyone in the circle hurt (not the hero), set out to its edge; it
## lies - a cover, a shock on the floor, its light; the oldest beyond the most go dark.
func _fall() -> void:
	state = State.DOWN
	_warn_left = 0.0
	_mark.clear()
	fell_index = _falls
	_falls += 1
	_held.clear()
	_flying.clear()
	Events.sfx.emit(&"press_slam", global_position)
	Events.camera_shake_requested.emit(SHAKE)
	PF.strike(PF.hurtboxes(self, global_position, RADIUS + 0.6, covers), damage(), TAG)
	PF.set_out_of_circle(self, global_position, RADIUS)
	_lie()
	_look.fall()
	_too_many()


func _lie() -> void:
	_body = StaticBody3D.new()
	_body.name = "Cover"
	_body.collision_layer = Layers.WORLD
	_body.collision_mask = 0
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = COVER_HIGH
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, COVER_HIGH * 0.5, 0.0)
	_body.add_child(collision)
	add_child(_body)
	_arena = PF.arena_of(self)
	_rect = footprint()
	_blocked = _arena.layout if _arena != null else null
	PF.block(_arena, _rect)
	_panel = EnvTarget.new().setup(EnvTarget.KIND_PANEL, Vector2.ZERO, Vector2(0.0, 1.0))
	_panel.bare = true
	_panel.reach = RADIUS + SHOCK_REACH
	_panel.name = "Shock"
	add_child(_panel)


## Its square in the room's XZ (the layout's block of it).
func footprint() -> Rect2:
	var arena := PF.arena_of(self)
	var at := PF.local(arena, global_position) if arena != null else centre
	return Rect2(at - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0)


## t4/chandelier_max: the oldest lying beyond it goes dark.
func _too_many() -> void:
	var lying: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(GROUP):
		if is_instance_valid(node) and node.get(&"state") == State.DOWN:
			lying.append(node as Node3D)
	lying.sort_custom(func(a: Node3D, b: Node3D) -> bool: return int(a.get(&"fell_index")) < int(b.get(&"fell_index")))
	while lying.size() > most_lying():
		lying.pop_front().call(&"go_dark")


## Out: its light and its shock gone, a cover still.
func go_dark() -> void:
	if state != State.DOWN:
		return
	state = State.DARK
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
	_look.go_dark()


## The shock on its floor (a bare EnvTarget; null while up or dark).
func shock() -> EnvTarget:
	return _panel if _panel != null and is_instance_valid(_panel) else null


func _exit_tree() -> void:
	if _blocked != null and _rect.has_area():
		PF.unblock(_arena, _rect, _blocked)
		_blocked = null
