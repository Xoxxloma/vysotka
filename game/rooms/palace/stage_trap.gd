## Task 105.3 (docs/levels/tier4.md §1.0 «Люки сцены и подъёмники»): a trap of
## the stage (2 x 2 m) or a lift of the hold (3 x 2 m, `lift`) - set by the room
## at `rect` (the room's XZ). Its cycle: shut `t4/trap_shut` (6 s), warned
## `t4/trap_warn` (0.6 s: a red edge round it), open `t4/trap_open` (3 s). Open, it
## is a pit as the chute's hatch (the layout's hatches, its rail): an enemy
## flung or thrown over it falls (Enemy's own fall, never the brute - §2.17), a
## walker is held at its edge; for the hero it is a wall (Layers.EDGE: no walk,
## no dash, no push takes him in). While the hero or an enemy stands on it, it
## does not open - its warning holds, `t4/trap_hold` (2 s) at most: then the
## cycle is skipped, its edge out, shut a new `t4/trap_shut`; only the flung falls. The room's nav
## changes as it opens and shuts (RoomNav.open over it; every enemy's route
## looked for again). Its edge a steel frame flush with the floor, as the
## hatch's; the lift's platform tier 4's «stage_lift» (task 105.2) when it comes.
## No class_name: preload("res://rooms/palace/stage_trap.gd").
extends Node3D

const GROUP := &"palace_traps"
enum State { SHUT, WARNING, OPEN }
const FRAME := 0.08
const OUTLINE := 0.1
const LEAF_SEC := 0.25
const LIFT_MODEL := "palace_stage_lift"
const COLOR_LEAF := Color(0.24, 0.2, 0.17)
const COLOR_SEAM := Color(0.1, 0.09, 0.08)
const COLOR_PIT := Color(0.025, 0.025, 0.03)
const COLOR_WELL := Color(0.09, 0.09, 0.1)
const PH := preload("res://rooms/palace/palace_hazards.gd")
const PF := preload("res://rooms/palace/palace_floor.gd")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")

var rect: Rect2 = Rect2(-1.0, -1.0, 2.0, 2.0)
var lift: bool = false
var state: State = State.SHUT
## Seconds in its state.
var clock: float = 0.0
## Times it opened (tests, the record).
var opened: int = 0

var _arena: Arena
var _layout: RoomLayout
var _edge_shape: CollisionShape3D
var _rail_shape: CollisionShape3D
var _mark: Telegraph
var _pit: Node3D
var _cover: Node3D
var _leaves: Array[Node3D] = []
var _since_change: float = 99.0


func setup(p_rect: Rect2, p_lift: bool = false, phase: float = 0.0) -> Node3D:
	rect = p_rect.abs()
	lift = p_lift
	clock = phase
	return self


static func shut_sec() -> float:
	return maxf(PH.tuned(&"t4/trap_shut"), 0.1)


static func warn_sec() -> float:
	return maxf(PH.tuned(&"t4/trap_warn"), 0.0)


static func hold_sec() -> float:
	return maxf(PH.tuned(&"t4/trap_hold"), 0.0)


static func open_sec() -> float:
	return maxf(PH.tuned(&"t4/trap_open"), 0.1)


func _ready() -> void:
	add_to_group(GROUP)
	name = ("Lift%d" if lift else "Trap%d") % get_index()
	for key: StringName in PH.TUNING:
		PH.tuned(key)
	_arena = PF.arena_of(self)
	_layout = _arena.layout if _arena != null else null
	# Its nodes in the room's space round the rect's centre.
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var local_rect := Rect2(-rect.size * 0.5, rect.size)
	var edge := PF.wall("HeroWall", local_rect, Arena.WALL_HEIGHT, Layers.EDGE)
	edge.position = Vector3(0.0, Arena.WALL_HEIGHT * 0.5, 0.0)
	_edge_shape = edge.get_node(^"Shape") as CollisionShape3D
	_edge_shape.disabled = true
	add_child(edge)
	var rail := PF.wall("Rail", local_rect, Arena.WALL_HEIGHT, Layers.RAIL)
	rail.position = Vector3(0.0, Arena.WALL_HEIGHT * 0.5, 0.0)
	_rail_shape = rail.get_node(^"Shape") as CollisionShape3D
	_rail_shape.disabled = true
	add_child(rail)
	_build_look(local_rect)
	_mark = Telegraph.new()
	_mark.name = "Edge"
	add_child(_mark)


func is_open() -> bool:
	return state == State.OPEN


func is_warning() -> bool:
	return state == State.WARNING


## True when `world` is over it.
func covers(world: Vector3) -> bool:
	var at := PF.local(_arena, world)
	return rect.has_point(at)


## Somebody stands on it (the hero or an enemy, alive or lying - not one
## flying over it: a thrown or pushed body), so it does not open.
func occupied() -> bool:
	for node in get_tree().get_nodes_in_group(&"player") + get_tree().get_nodes_in_group(Enemy.GROUP):
		var body := node as Node3D
		if body == null or not is_instance_valid(body) or body.is_queued_for_deletion():
			continue
		var radius := Player.BODY_RADIUS
		if body is Enemy:
			var enemy := body as Enemy
			if enemy.is_held() or enemy.is_thrown() or enemy.knockback_velocity().length() > 1.0:
				continue
			radius = enemy.body_radius
		if rect.grow(radius * 0.5).has_point(PF.local(_arena, body.global_position)):
			return true
	return false


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	clock += delta
	_since_change += delta
	match state:
		State.SHUT:
			if clock >= shut_sec():
				clock -= shut_sec()
				state = State.WARNING
				Events.sfx.emit(&"pipe_hiss", global_position)
		State.WARNING:
			# Its warning holds while somebody stands on it - t4/trap_hold at most,
			# then this cycle is skipped: shut anew, its edge out.
			if clock >= warn_sec():
				if not occupied():
					clock = 0.0
					_open()
				elif clock >= warn_sec() + hold_sec():
					clock = 0.0
					state = State.SHUT
		State.OPEN:
			if clock >= open_sec():
				clock -= open_sec()
				_shut()
	if state == State.WARNING:
		var lines := outline()
		_mark.show_lines(lines[0], lines[1], OUTLINE, Telegraph.ALPHA_STRONG)
	else:
		_mark.clear()
	_move_look()


func _open() -> void:
	state = State.OPEN
	opened += 1
	_since_change = 0.0
	Events.sfx.emit(&"press_slam", global_position)
	_edge_shape.set_deferred(&"disabled", false)
	_rail_shape.set_deferred(&"disabled", false)
	if _layout != null and not _layout.hatches.has(rect):
		_layout.hatches.append(rect)
	if _arena != null and _arena.layout == _layout:
		PF.refresh(_arena, rect)


func _shut() -> void:
	state = State.SHUT
	_since_change = 0.0
	_edge_shape.set_deferred(&"disabled", true)
	_rail_shape.set_deferred(&"disabled", true)
	if _layout != null:
		_layout.hatches.erase(rect)
	if _arena != null and is_instance_valid(_arena) and _arena.layout == _layout:
		PF.refresh(_arena, rect)


func _exit_tree() -> void:
	if _layout != null:
		_layout.hatches.erase(rect)


## Its red edge as strips for Telegraph.show_lines ([starts, ends]): its four
## sides, their outer edges on its border.
func outline() -> Array[PackedVector3Array]:
	var inset := OUTLINE * 0.5
	var corners: Array[Vector3] = []
	var inner := rect.grow(-inset)
	for corner: Vector2 in [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]:
		var local := Vector3(corner.x, Telegraph.FLOOR_Y, corner.y)
		corners.append(_arena.to_global(local) if _arena != null else local)
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	for index in 4:
		var from := corners[index]
		var to := corners[(index + 1) % 4]
		var way := (to - from).normalized() * inset
		starts.append(from - way)
		ends.append(to + way)
	return [starts, ends]


## Shut: its leaves (or the lift's platform) flush with the floor, their seams;
## open: the dark well in its frame, the leaves swung down out of sight (the
## platform sunk), in LEAF_SEC.
func _move_look() -> void:
	var swing := clampf(_since_change / LEAF_SEC, 0.0, 1.0)
	var open := swing if state == State.OPEN else 1.0 - swing
	if state != State.OPEN and _since_change >= LEAF_SEC:
		open = 0.0
	_pit.visible = open > 0.01
	if lift:
		_cover.position.y = -open * 0.6
		_cover.visible = open < 0.99
		return
	for index in _leaves.size():
		var leaf := _leaves[index]
		leaf.rotation.z = (1.0 if index == 0 else -1.0) * -open * PI * 0.5
		leaf.visible = open < 0.99


func _build_look(local_rect: Rect2) -> void:
	var size := local_rect.size
	_pit = Node3D.new()
	_pit.name = "Pit"
	_pit.visible = false
	_pit.add_child(_plate("Well", Vector3(size.x, 0.01, size.y), Vector3(0.0, 0.008, 0.0), COLOR_WELL, true))
	_pit.add_child(_plate("Dark", Vector3(size.x - 0.5, 0.01, size.y - 0.5), Vector3(0.0, 0.012, 0.0), COLOR_PIT, true))
	add_child(_pit)
	# The steel frame round it, always (it reads as a trap shut too).
	for bar: Array in [
		[Vector3(size.x + FRAME * 2.0, 0.03, FRAME), Vector3(0.0, 0.015, -size.y * 0.5 - FRAME * 0.5)],
		[Vector3(size.x + FRAME * 2.0, 0.03, FRAME), Vector3(0.0, 0.015, size.y * 0.5 + FRAME * 0.5)],
		[Vector3(FRAME, 0.03, size.y), Vector3(-size.x * 0.5 - FRAME * 0.5, 0.015, 0.0)],
		[Vector3(FRAME, 0.03, size.y), Vector3(size.x * 0.5 + FRAME * 0.5, 0.015, 0.0)],
	]:
		add_child(_plate("Frame", bar[0], bar[1], STAND_INS.COLOR_STEEL, false))
	if lift:
		_cover = Node3D.new()
		_cover.name = "Platform"
		var model := EnvTarget._model(LIFT_MODEL, Vector3(size.x, 0.4, size.y))
		if model != null:
			model.position.y = -0.4 + 0.02
			PropLight.lift(model)
			_cover.add_child(model)
		else:
			_cover.add_child(_plate("Deck", Vector3(size.x, 0.03, size.y), Vector3(0.0, 0.015, 0.0), STAND_INS.COLOR_STEEL, false))
			_cover.add_child(_plate("Seam", Vector3(size.x - 0.2, 0.032, 0.04), Vector3(0.0, 0.016, 0.0), COLOR_SEAM, false))
		add_child(_cover)
		return
	# Two leaves hinged on the frame's sides along X, meeting in its middle.
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "Leaf%d" % (0 if side < 0.0 else 1)
		hinge.position = Vector3(side * size.x * 0.5, 0.0, 0.0)
		var plank := _plate("Plank", Vector3(size.x * 0.5 - 0.01, 0.03, size.y), Vector3(-side * size.x * 0.25, 0.015, 0.0), COLOR_LEAF, false)
		hinge.add_child(plank)
		hinge.add_child(_plate("Seam", Vector3(0.03, 0.032, size.y), Vector3(-side * (size.x * 0.5 - 0.02), 0.016, 0.0), COLOR_SEAM, false))
		add_child(hinge)
		_leaves.append(hinge)


static func _plate(node_name: String, size: Vector3, at: Vector3, color: Color, glow: bool) -> MeshInstance3D:
	var mesh := STAND_INS.box(node_name, size, at, color)
	if glow:
		mesh.material_override = STAND_INS.glow(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
