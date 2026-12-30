## A stage trap or a hold's lift (docs/levels/tier4.md §1.0 «Люки сцены и подъёмники»): shut, warned, open on its cycle;
## open it is a pit for a flung enemy (never the brute, §2.17) and a wall for the hero. It does not open while somebody
## stands on it (t4/trap_hold, then the cycle is skipped); the room's nav changes with it. No class_name: preload it.
extends Node3D

const GROUP := &"palace_traps"
enum State { SHUT, WARNING, OPEN }
const OUTLINE := 0.1
## The brass let into the floor round it and along its seam: how wide, how far its top stands over the floor
## (over a covering's 8-11 mm, no step to the eye).
const INLAY := 0.06
const SEAM := 0.02
const INLAY_TOP := 0.016
const INLAY_DEEP := 0.03
## A lift's second line, this far within the first: it is told from a trap.
const LIFT_INNER := 0.2
## The opening over the floor's covering, under the brass.
const WELL_OVER := 0.007
const PART_SEC := 0.25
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

var _arena: ArenaFrame
var _layout: RoomLayout
var _edge_shape: CollisionShape3D
var _rail_shape: CollisionShape3D
var _mark: Telegraph
var _pit: Node3D
var _well: PlaneMesh
var _seams: Array[Node3D] = []
var _inner: Node3D
var _since_change: float = 99.0
## How far it is parted now, 0..1 (its look moves only as this does).
var _parted: float = -1.0
## Who may stand on it (engineering §11.2: no search of the tree in a tick); made at the first read.
var _heroes: GroupList
var _enemies: GroupList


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
	var edge := PF.wall("HeroWall", local_rect, ArenaFrame.WALL_HEIGHT, Layers.EDGE)
	edge.position = Vector3(0.0, ArenaFrame.WALL_HEIGHT * 0.5, 0.0)
	_edge_shape = edge.get_node(^"Shape") as CollisionShape3D
	_edge_shape.disabled = true
	add_child(edge)
	var rail := PF.wall("Rail", local_rect, ArenaFrame.WALL_HEIGHT, Layers.RAIL)
	rail.position = Vector3(0.0, ArenaFrame.WALL_HEIGHT * 0.5, 0.0)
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
	if _heroes == null:
		_heroes = GroupList.new(get_tree(), Groups.PLAYER)
		_enemies = GroupList.new(get_tree(), Groups.ENEMIES)
	for node in _heroes.nodes() + _enemies.nodes():
		var body := node as Node3D
		if body == null or not is_instance_valid(body) or body.is_queued_for_deletion():
			continue
		var radius := Hero.BODY_RADIUS
		if body is Actor and body is not Hero:
			var enemy := body as Actor
			if enemy.knockback_velocity(true).length() > 1.0:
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
				Events.sfx.emit(&"trap_warn", global_position)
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
	Events.sfx.emit(&"trap_open", global_position)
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
	for index: int in 4:
		var from := corners[index]
		var to := corners[(index + 1) % 4]
		var way := (to - from).normalized() * inset
		starts.append(from - way)
		ends.append(to + way)
	return [starts, ends]


## Shut: the room's own floor, its brass alone; open: the floor parts from its seam to its edges in PART_SEC,
## the clean opening between.
func _move_look() -> void:
	var swing := clampf(_since_change / PART_SEC, 0.0, 1.0)
	var open := swing if state == State.OPEN else 1.0 - swing
	if is_equal_approx(open, _parted):
		return
	_parted = open
	_pit.visible = open > 0.01
	_well.size = Vector2(maxf(rect.size.x * open, 0.01), rect.size.y)
	for index: int in _seams.size():
		_seams[index].position.x = (-0.5 if index == 0 else 0.5) * rect.size.x * open
	if _inner != null:
		_inner.visible = open < 0.01


func _build_look(local_rect: Rect2) -> void:
	_pit = CapitalPit.make(local_rect, false)
	_pit.name = "Pit"
	_pit.position.y = WELL_OVER
	_well = (_pit.get_node(^"Well") as MeshInstance3D).mesh as PlaneMesh
	add_child(_pit)
	# Round it, outside its red edge.
	add_child(_inlay("Inlay", local_rect.grow(INLAY)))
	for side: int in 2:
		var seam := _brass(Vector2(SEAM, rect.size.y), Vector2.ZERO)
		seam.name = "Seam%d" % side
		add_child(seam)
		_seams.append(seam)
	if lift:
		_inner = _inlay("Inner", local_rect.grow(-LIFT_INNER))
		add_child(_inner)
	_move_look()


## Four lines of brass within `border`.
static func _inlay(node_name: String, border: Rect2) -> Node3D:
	var holder := Node3D.new()
	holder.name = node_name
	var half := border.size * 0.5 - Vector2.ONE * INLAY * 0.5
	for side: float in [-1.0, 1.0]:
		holder.add_child(_brass(Vector2(border.size.x, INLAY), Vector2(0.0, side * half.y)))
		holder.add_child(_brass(Vector2(INLAY, border.size.y - INLAY * 2.0), Vector2(side * half.x, 0.0)))
	return holder


static func _brass(size: Vector2, at: Vector2) -> MeshInstance3D:
	var mesh := STAND_INS.box("Brass", Vector3(size.x, INLAY_DEEP, size.y), Vector3(at.x, INLAY_TOP - INLAY_DEEP * 0.5, at.y), STAND_INS.COLOR_GILT)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
