## The ways off a floor of a level: the lift and the hole in the floor.
## Rules and numbers: docs/features/levels/design.md.
##
## The lift: the player comes to the doors, the lift arrives after a wait, the
## doors stay open for a while and the lift leaves again. With the player in the
## cabin and no enemy in it or on the threshold the doors close and the floor is
## over. The hole: a weak slab the player breaks with bullets and steps into.
##
## Owns no visuals: the lift and the slab are scenes that only show their state
## (start_wait, open, close, set_cargo; is_broken). Where the player stands is
## read from his position, not from the scenes.
class_name ExitDirector
extends Node

## The player left the floor: ExitSpot.LIFT or ExitSpot.HOLE. Once per floor.
signal exit_taken(kind: StringName)

enum LiftState {
	## The floor has no lift.
	NONE,
	## Waits to be called.
	IDLE,
	## On its way.
	WAITING,
	## The doors are open.
	OPEN,
	## The player is inside and the threshold is clear: the doors are closing.
	CLOSING,
}

## The one place where the defaults of the exit Tuning keys live.
const TUNING: Dictionary[StringName, float] = {
	&"exit/lift_wait": 8.0,
	&"exit/lift_open_time": 6.0,
	&"exit/door_close": 1.5,
}
const DOOR_WIDTH := 4.0
## The lift is called from this far in front of its doors.
const CALL_DEPTH := 3.0
const CABIN_DEPTH := 2.0
## The player is inside once his centre is this far behind the door line.
const CABIN_STEP := 0.7
## An enemy this close in front of the doors holds them open.
const THRESHOLD_DEPTH := 2.5
## And this far to either side of the doorway.
const THRESHOLD_MARGIN := 1.0
## An enemy this close in front of the door line stands in the doorway: the lift does not leave.
const DOORWAY_DEPTH := 1.0
## Those who came by lift stand in the cabin, this far behind the door line...
const CARGO_DEPTH := 1.0
## ...and this far apart. With the player in the cabin they come out in front of the doors.
const CARGO_SPREAD := 1.3
const CARGO_STEP := 1.6
## The player falls once his centre is this close to the centre of a broken slab.
const HOLE_RADIUS := 0.9

var lift_state: LiftState = LiftState.NONE

var _arena: Arena
var _waves: WaveDirector
var _player: Node3D
var _lift_scene: PackedScene
var _slab_scene: PackedScene
var _enemy_scenes: Dictionary[StringName, PackedScene] = {}
var _lift: Node3D
var _lift_spot: ExitSpot
## Walking into this rectangle (layout coordinates) calls the lift: its hall.
## No area: the lift is called only at its doors.
var _call_hall: Rect2
var _slabs: Array[Node3D] = []
## Slabs already reported as broken.
var _broken: Array[Node3D] = []
var _wait: float = 0.0
var _wait_left: float = 0.0
var _open_left: float = 0.0
var _close_left: float = 0.0
## Who rides in the lift and steps out when the doors open.
var _cargo: Array[StringName] = []
var _floor_number: int = 0
var _active: bool = false


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING:
		_tuned(key)


func _physics_process(delta: float) -> void:
	advance(delta)


func _exit_tree() -> void:
	_free_exits()


## `enemy_scenes` maps the archetype ids used by RunPlanner to scenes.
func setup(
	arena: Arena, waves: WaveDirector, player: Node3D, lift_scene: PackedScene,
	slab_scene: PackedScene, enemy_scenes: Dictionary[StringName, PackedScene]
) -> void:
	_arena = arena
	_waves = waves
	_player = player
	_lift_scene = lift_scene
	_slab_scene = slab_scene
	_enemy_scenes = enemy_scenes


## Follows a run: the exits appear with every floor and stop when the fight does.
func bind(director: RunDirector) -> void:
	director.floor_started.connect(start_floor)
	director.state_changed.connect(_on_run_state_changed)


## Puts the exits of the floor in place. The arena must already be built for `plan`.
func start_floor(plan: FloorPlan) -> void:
	_free_exits()
	lift_state = LiftState.NONE
	_cargo = plan.lift_cargo.duplicate()
	_floor_number = plan.number
	_wait = plan.lift_wait if plan.lift_wait >= 0.0 else _tuned(&"exit/lift_wait")
	_active = false
	for spot in _arena.layout.exits:
		if spot.kind == ExitSpot.LIFT and _lift == null and _lift_scene != null:
			_lift = _place(_lift_scene, spot)
			_lift_spot = spot
			_call_hall = Rect2() if plan.lift_call_at_doors else _hall_of(spot)
			if _lift != null:
				lift_state = LiftState.IDLE
		elif spot.kind == ExitSpot.HOLE and _slab_scene != null:
			var slab := _place(_slab_scene, spot)
			if slab != null:
				_slabs.append(slab)
	_active = has_exits()


## The floor is over or the player is dead: the exits stay where they are and do nothing.
func stop() -> void:
	_active = false


func has_exits() -> bool:
	return lift_state != LiftState.NONE or not _slabs.is_empty()


func has_lift() -> bool:
	return lift_state != LiftState.NONE


func get_lift() -> Node3D:
	return _lift if is_instance_valid(_lift) else null


func get_slabs() -> Array[Node3D]:
	return _slabs.duplicate()


## Seconds until the doors open; 0 unless the lift is on its way.
func wait_left() -> float:
	return maxf(_wait_left, 0.0) if lift_state == LiftState.WAITING else 0.0


## Seconds until the lift leaves without the player; 0 unless the doors are open.
func open_left() -> float:
	return maxf(_open_left, 0.0) if lift_state == LiftState.OPEN else 0.0


## Seconds until the doors close behind the player; 0 unless they are closing.
func close_left() -> float:
	return maxf(_close_left, 0.0) if lift_state == LiftState.CLOSING else 0.0


## Enemies that ride in the lift and have not stepped out yet.
func cargo_count() -> int:
	return _cargo.size()


## The player stands in the open cabin and an enemy holds the doors.
func blocked() -> bool:
	return lift_state == LiftState.OPEN and _player_in_cabin() and not _threshold_clear()


## The house sends `ids` by lift: the doors open at once and they step out.
## Returns how many came; 0 when the floor has no lift or the fight is over.
func bring_lift(ids: Array[StringName]) -> int:
	if not _active or lift_state == LiftState.NONE or not _waves.is_running():
		return 0
	_cargo.append_array(ids)
	Events.house_said.emit("Вызов принят. Лифт на %d-м, встречайте." % _floor_number)
	if lift_state == LiftState.OPEN or lift_state == LiftState.CLOSING:
		return _unload()
	return _open_lift()


## One step of game time. Called from _physics_process; tests call it directly.
func advance(delta: float) -> void:
	if not _active or not is_instance_valid(_player) or not _waves.is_running():
		return
	match lift_state:
		LiftState.IDLE:
			if _player_at_doors():
				_call_lift()
		LiftState.WAITING:
			_wait_left -= delta
			if _wait_left <= 0.0:
				_open_lift()
		LiftState.OPEN:
			if not _player_in_cabin():
				# The doors do not shut on somebody standing in them: not on an enemy,
				# and not on the player, who would be locked in a lift that has left.
				if not _player_in_doorway():
					_open_left -= delta
					if _open_left <= 0.0 and _doorway_empty():
						_send_lift_away()
			elif _threshold_clear():
				lift_state = LiftState.CLOSING
				_close_left = _tuned(&"exit/door_close")
		LiftState.CLOSING:
			if not _player_in_cabin() or not _threshold_clear():
				lift_state = LiftState.OPEN
			else:
				_close_left -= delta
				if _close_left <= 0.0:
					_lift.call(&"close")
					_take(ExitSpot.LIFT)
					return
	for slab in _slabs:
		if not is_instance_valid(slab) or not slab.call(&"is_broken"):
			continue
		if not _broken.has(slab):
			_broken.append(slab)
			Events.exit_slab_broken.emit(slab)
			Events.house_said.emit("Перекрытие %d-го этажа нарушено. Этажу ниже: к вам гость." % _floor_number)
		if _flat_distance(slab.global_position, _player.global_position) <= HOLE_RADIUS:
			_take(ExitSpot.HOLE)
			return


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _place(scene: PackedScene, spot: ExitSpot) -> Node3D:
	var node := scene.instantiate() as Node3D
	if node == null:
		push_error("ExitDirector: the scene of exit `%s` is not a Node3D" % spot.kind)
		return null
	# Placed before add_child, so physics interpolation starts in place. A lift
	# looks out of its cabin along local -Z.
	node.position = Vector3(spot.position.x, 0.0, spot.position.y)
	if spot.facing != Vector2.ZERO:
		node.rotation.y = atan2(-spot.facing.x, -spot.facing.y)
	_arena.add_child(node)
	return node


func _free_exits() -> void:
	if is_instance_valid(_lift):
		_lift.queue_free()
	_lift = null
	_lift_spot = null
	for slab in _slabs:
		if is_instance_valid(slab):
			slab.queue_free()
	_slabs.clear()
	_broken.clear()


func _call_lift() -> void:
	lift_state = LiftState.WAITING
	_wait_left = _wait
	_lift.call(&"set_cargo", _cargo.size())
	_lift.call(&"start_wait", _wait)
	Events.exit_lift_called.emit(_lift, _wait)
	Events.exit_cargo_changed.emit(_cargo.size())
	Events.house_said.emit("Лифт вызван на %d-й. Жильцы, он у лифта." % _floor_number)
	if _wait <= 0.0:
		_open_lift()


## Opens the doors and lets out whoever rode in the lift. Returns how many came out.
func _open_lift() -> int:
	lift_state = LiftState.OPEN
	_open_left = _tuned(&"exit/lift_open_time")
	_lift.call(&"open")
	var riding := _cargo.size()
	var count := _unload()
	Events.exit_lift_opened.emit(_lift, riding)
	return count


func _unload() -> int:
	if _cargo.is_empty():
		return 0
	var wave := WaveDef.new()
	for id in _cargo:
		var scene: PackedScene = _enemy_scenes.get(id)
		if scene == null:
			push_error("ExitDirector has no scene for enemy `%s`" % id)
			continue
		wave.add(scene, 1)
	_cargo.clear()
	_lift.call(&"set_cargo", 0)
	Events.exit_cargo_changed.emit(0)
	var came := _waves.reinforce_at(wave, _cargo_points())
	# Whoever steps out keeps the doors from closing on him: the lift waits its full time again.
	_open_left = _tuned(&"exit/lift_open_time")
	return came.size()


func _send_lift_away() -> void:
	lift_state = LiftState.IDLE
	_lift.call(&"close")
	Events.exit_lift_left.emit(_lift)
	Events.house_said.emit("Лифт с %d-го ушёл пустым. Жильцы, он ещё на этаже." % _floor_number)


func _take(kind: StringName) -> void:
	_active = false
	Events.exit_taken.emit(kind)
	exit_taken.emit(kind)


## Where the player stands relative to the doors: x across the doorway, y out of
## the cabin into the hall (negative: inside the cabin).
func _from_doors(world_point: Vector3) -> Vector2:
	var local := _arena.to_local(world_point)
	var offset := Vector2(local.x, local.z) - _lift_spot.position
	var facing := _lift_spot.facing
	return Vector2(offset.dot(Vector2(-facing.y, facing.x)), offset.dot(facing))


## In the hall of the lift (or, on a floor that asks for it, right in front of
## the doors), or behind them: a player who got shut in calls the lift from inside.
func _player_at_doors() -> bool:
	var at := _from_doors(_player.global_position)
	if absf(at.x) <= DOOR_WIDTH * 0.5 and at.y >= -CABIN_DEPTH and at.y <= CALL_DEPTH:
		return true
	if not _call_hall.has_area():
		return false
	var local := _arena.to_local(_player.global_position)
	return _call_hall.has_point(Vector2(local.x, local.z))


## The lift hall the doors of `spot` open into, or no area when the level names none.
func _hall_of(spot: ExitSpot) -> Rect2:
	var front := spot.position + spot.facing * 1.0
	for hall in _arena.layout.halls:
		if hall.kind == RoomHall.LIFT and hall.rect.has_point(front):
			return hall.rect
	return Rect2()


## Between the hall and the cabin: past the door line, or about to cross it.
func _player_in_doorway() -> bool:
	var at := _from_doors(_player.global_position)
	return absf(at.x) <= DOOR_WIDTH * 0.5 and at.y >= -CABIN_DEPTH and at.y <= DOORWAY_DEPTH


func _player_in_cabin() -> bool:
	var at := _from_doors(_player.global_position)
	return absf(at.x) <= DOOR_WIDTH * 0.5 and at.y <= -CABIN_STEP and at.y >= -CABIN_DEPTH


## True when no living enemy stands in the cabin or right in front of the doors.
func _threshold_clear() -> bool:
	for enemy in _waves.get_enemies():
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		if health != null and health.is_dead():
			continue
		var at := _from_doors(enemy.global_position)
		if absf(at.x) <= DOOR_WIDTH * 0.5 + THRESHOLD_MARGIN and at.y >= -CABIN_DEPTH and at.y <= THRESHOLD_DEPTH:
			return false
	return true


## True when no living enemy stands in the cabin or in the doorway itself.
func _doorway_empty() -> bool:
	for enemy in _waves.get_enemies():
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		if health != null and health.is_dead():
			continue
		var at := _from_doors(enemy.global_position)
		if absf(at.x) <= DOOR_WIDTH * 0.5 + THRESHOLD_MARGIN and at.y >= -CABIN_DEPTH and at.y <= DOORWAY_DEPTH:
			return false
	return true


## Three places in a row inside the cabin, in world space: the doors open and
## there they stand. With the player in the cabin, in front of the doors instead.
func _cargo_points() -> Array[Vector3]:
	var facing := _lift_spot.facing
	var across := Vector2(-facing.y, facing.x)
	var step := CARGO_STEP if _from_doors(_player.global_position).y < 0.0 else -CARGO_DEPTH
	var points: Array[Vector3] = []
	for side: float in [0.0, -1.0, 1.0]:
		var point := _lift_spot.position + facing * step + across * CARGO_SPREAD * side
		points.append(_arena.to_global(Vector3(point.x, 0.0, point.y)))
	return points


func _on_run_state_changed(run_state: RunDirector.State) -> void:
	# A choice of implant in the middle of a floor is a pause, not an end.
	if run_state == RunDirector.State.DEAD or run_state == RunDirector.State.VICTORY:
		stop()


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
