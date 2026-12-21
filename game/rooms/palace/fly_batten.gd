## Task 105.3 (docs/levels/tier4.md §1.0 «Штанкет колосников»): a robotic fly
## batten over the floor with its scenery hanging from it - set by the room at
## `centre` (the room's XZ) along an axis of the room (`along`), its strip on the
## floor LENGTH x WIDTH (10 x 1.2 m). Every `t4/batten_period` (8 s): a red strip
## on the floor `t4/batten_warn` (0.8 s), then it falls - `t4/batten_damage` (30)
## to everyone on the strip (not the hero: task 44, as the press - tier4.md §5
## answer 2), a brute's armour broken; it lies `t4/batten_down` (1.5 s) a wall
## (a body of the world, a block of the layout: the ballerina and the courier
## run into it as into any wall) and goes up. Whoever stands where its scenery
## comes down is set out by its nearest side. An enemy thrown or knocked onto the
## strip in its warning lies there till the blow (the press's rule, §8с.12). Its
## model tier 4's «fly_batten» (task 105.2, art/props/fly_batten), a stand-in of
## Godot's till then.
## No class_name: preload("res://rooms/palace/fly_batten.gd").
extends Node3D

const GROUP := &"palace_battens"
const TAG := &"env_batten"
const LENGTH := 10.0
const WIDTH := 1.2
## Lying, the wall its scenery makes: this thick, this high.
const WALL := 0.5
const HIGH := 2.5
const HANG := 6.5
const FALL_SEC := 0.15
const RISE_SEC := 1.0
const SHAKE := 0.2
const MODEL := "palace_fly_batten"
const COLOR_FLAT := Color(0.22, 0.22, 0.24)
const PH := preload("res://rooms/palace/palace_hazards.gd")
const PF := preload("res://rooms/palace/palace_floor.gd")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")

var centre: Vector2 = Vector2.ZERO
## Along the room's X (Vector2.RIGHT) or Z (Vector2.DOWN).
var along: Vector2 = Vector2.RIGHT
## Seconds into its period: the fall at its end.
var clock: float = 0.0
## Falls so far (tests, the record).
var falls: int = 0

var _down_left: float = 0.0
var _since_up: float = 99.0
var _hissed: bool = false
var _body: StaticBody3D
var _shape: CollisionShape3D
var _model: Node3D
var _mark: Telegraph
var _held: Dictionary = {}
var _flying: Dictionary = {}
var _arena: Arena
var _blocked: RoomLayout
var _rect: Rect2 = Rect2()


func setup(p_centre: Vector2, p_along: Vector2 = Vector2.RIGHT, phase: float = 0.0) -> Node3D:
	centre = p_centre
	along = Vector2.RIGHT if absf(p_along.x) >= absf(p_along.y) else Vector2.DOWN
	clock = phase
	return self


static func period() -> float:
	return maxf(PH.tuned(&"t4/batten_period"), 0.2)


static func warn_sec() -> float:
	return clampf(PH.tuned(&"t4/batten_warn"), 0.0, period())


static func damage() -> float:
	return PH.tuned(&"t4/batten_damage")


static func down_sec() -> float:
	return maxf(PH.tuned(&"t4/batten_down"), 0.0)


func _ready() -> void:
	add_to_group(GROUP)
	name = "Batten%d" % get_index()
	position = Vector3(centre.x, 0.0, centre.y)
	rotation.y = 0.0 if along == Vector2.RIGHT else PI * 0.5
	for key: StringName in PH.TUNING:
		PH.tuned(key)
	_body = PF.wall("Wall", Rect2(-LENGTH * 0.5, -WALL * 0.5, LENGTH, WALL), HIGH, Layers.WORLD)
	_shape = _body.get_node(^"Shape") as CollisionShape3D
	_shape.disabled = true
	add_child(_body)
	_model = _build_model()
	_model.position.y = HANG
	_model.visible = false
	add_child(_model)
	_mark = Telegraph.new()
	_mark.name = "Strip"
	add_child(_mark)
	_arena = PF.arena_of(self)


## True while its strip is red: the fall comes next.
func is_warning() -> bool:
	return _down_left <= 0.0 and clock >= period() - warn_sec()


## True while it lies a wall.
func is_down() -> bool:
	return _down_left > 0.0


func time_to_fall() -> float:
	return maxf(period() - clock, 0.0)


## True when `world` is on its strip.
func covers(world: Vector3) -> bool:
	var at := to_local(world)
	return absf(at.x) <= LENGTH * 0.5 and absf(at.z) <= WIDTH * 0.5


## The strip's corners in the world (its Telegraph).
func strip() -> PackedVector3Array:
	var out := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		out.append(to_global(Vector3(corner.x * LENGTH * 0.5, Telegraph.FLOOR_Y, corner.y * WIDTH * 0.5)))
	return out


## The layout's rect of its wall lying (the room's XZ): the strip.
func footprint() -> Rect2:
	var size := Vector2(LENGTH, WIDTH) if along == Vector2.RIGHT else Vector2(WIDTH, LENGTH)
	var at := PF.local(_arena, global_position) if _arena != null else centre
	return Rect2(at - size * 0.5, size)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _down_left > 0.0:
		_down_left -= delta
		if _down_left <= 0.0:
			_rise()
	else:
		clock += delta
		_since_up += delta
		if is_warning():
			if not _hissed:
				_hissed = true
				Events.sfx.emit(&"press_hiss", global_position)
			PF.hold_the_thrown(self, covers, time_to_fall(), _held, _flying)
			_mark.show_polygon(strip(), Telegraph.ALPHA_ZONE)
		if clock >= period():
			clock -= period()
			_fall()
	if not is_warning():
		_mark.clear()
	_move_model()


func _fall() -> void:
	falls += 1
	_hissed = false
	_held.clear()
	_flying.clear()
	Events.sfx.emit(&"press_slam", global_position)
	Events.camera_shake_requested.emit(SHAKE)
	PF.strike(PF.hurtboxes(self, global_position, LENGTH * 0.5 + 1.0, covers), damage(), TAG)
	_down_left = down_sec()
	if _down_left <= 0.0:
		_since_up = 0.0
		return
	_rect = footprint()
	var wall_rect := _wall_rect()
	PF.set_out_of_rect(self, wall_rect)
	_shape.set_deferred(&"disabled", false)
	_blocked = _arena.layout if _arena != null else null
	PF.block(_arena, _rect)


func _rise() -> void:
	_down_left = 0.0
	_since_up = 0.0
	_shape.set_deferred(&"disabled", true)
	if _blocked != null:
		PF.unblock(_arena, _rect, _blocked)
		_blocked = null


## Its wall's rect in the room's XZ (WALL thick, in the strip's middle).
func _wall_rect() -> Rect2:
	var size := Vector2(LENGTH, WALL) if along == Vector2.RIGHT else Vector2(WALL, LENGTH)
	return Rect2(_rect.get_center() - size * 0.5, size)


func _exit_tree() -> void:
	if _blocked != null:
		PF.unblock(_arena, _rect, _blocked)
		_blocked = null


## Up out of the frame; down in its warning's last FALL_SEC; lying; up again in RISE_SEC.
func _move_model() -> void:
	var height := HANG
	if is_down():
		height = 0.0
	elif is_warning() and time_to_fall() < FALL_SEC:
		var down := 1.0 - time_to_fall() / FALL_SEC
		height = lerpf(HANG, 0.0, down * down)
	elif _since_up < RISE_SEC:
		height = lerpf(0.0, HANG, _since_up / RISE_SEC)
	_model.position.y = height
	# Up, it is over the frame (the camera sees no ceiling): not drawn.
	_model.visible = height < HANG - 0.01


func _build_model() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Model"
	var model := EnvTarget._model(MODEL, Vector3(LENGTH, HIGH, WALL))
	if model != null:
		PropLight.lift(model)
		holder.add_child(model)
		return holder
	# The stand-in: a steel bar on top, motor blocks at its ends, a painted flat.
	var stand_in := Node3D.new()
	stand_in.name = STAND_INS.NAME
	stand_in.add_child(STAND_INS.box("Bar", Vector3(LENGTH, 0.14, 0.14), Vector3(0.0, HIGH - 0.07, 0.0), STAND_INS.COLOR_STEEL))
	for end: float in [-1.0, 1.0]:
		stand_in.add_child(STAND_INS.box("Motor", Vector3(0.35, 0.3, 0.3), Vector3(end * (LENGTH * 0.5 - 0.17), HIGH - 0.15, 0.0), STAND_INS.COLOR_GRAPHITE))
	stand_in.add_child(STAND_INS.box("Flat", Vector3(LENGTH - 0.9, HIGH - 0.3, 0.08), Vector3(0.0, (HIGH - 0.3) * 0.5, 0.0), COLOR_FLAT))
	holder.add_child(stand_in)
	return holder
