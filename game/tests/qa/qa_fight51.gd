## Shared stage of the acceptance of tasks 50-51 (not a test file: the suites extend it by path): the
## real game (main.tscn) on the drum's loop as the author plays it (preset 7, the rewards of §8б), a
## room's fight held by enemies that stand and do no harm, the hero on open floor. The helpers are
## those of test_qa_aim25 / test_qa_loop10 (the open spot, the open way, a standing enemy, the hammer
## put on a chamber, the mouse and the pad's events).
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"run/rewards": 1.0,
	&"env/count_max": 0.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}
## The strong strike's windup (rules 8c.1: 0.25 s) and its blow out.
const STRIKE_OUT := 0.6

var _centre := Vector3.ZERO
var _strike: Strike


## `real_stops`: the freeze frames as the game has them (a test of the feel); else off (game time
## runs with the frames).
func _setup(run_seed: int, knobs: Dictionary = {}, real_stops: bool = false) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	if not real_stops:
		no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [4.0, 3.0, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	aim(Vector3.RIGHT)
	_strike = player.get_node_or_null(^"WeaponMount/Strike") as Strike
	check(_strike != null, "control: the strong strike on the hero")
	await physics_frames(2)


## The grey room's open floor (qa_base.open_room()) for a scene that needs more of it than a tier's room
## may have: the hero again at its centre.
func _to_open_room() -> void:
	await open_room()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [4.0, 3.0, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it.
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


## The direction of `length` m of open floor from the centre, or ZERO; tried every `step` degrees
## (90: along the keys' own ways).
func _open_way(length: float, step: int = 15) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	for degrees in range(0, 360, step):
		var way := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(degrees)))
		var to := _centre + way * length
		var query := PhysicsRayQueryParameters3D.create(_centre + Vector3.UP * 0.6, to + Vector3.UP * 0.6, Layers.WORLD)
		query.exclude = [player.get_rid()]
		if space.intersect_ray(query).is_empty() and arena.layout.is_free(Vector2(arena.to_local(to).x, arena.to_local(to).z), 0.6):
			return way
	return Vector3.ZERO


## An enemy of `role` standing (no chase) at `at`, past its spawn mark: the fight is on.
func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## `id` into `chamber`, whatever it holds (an install into an empty one, the storekeeper's exchange
## into a loaded one), `reflashed`: overclocked. True with it there.
func _put(chamber: int, id: StringName, reflashed: bool = false) -> bool:
	if drum.drum.module_at(chamber) == ModuleDb.NONE:
		drum.install(chamber, id, reflashed)
	elif drum.drum.module_at(chamber) != id:
		drum.exchange(chamber, id, reflashed)
	elif reflashed and not drum.drum.is_overclocked_chamber(chamber):
		# The chamber's own module reflashed where it sits (as the card of the fourth style does it).
		drum.drum.overclock(id)
		Events.drum_changed.emit()
	await physics_frames(2)
	return drum.drum.module_at(chamber) == id and (drum.drum.is_overclocked_chamber(chamber) or not reflashed)


## An enemy of the scene `path` at `at` (a role with no scene among qa_base's), past its spawn mark;
## `chase`: it hunts the hero.
func _enemy_of(path: String, at: Vector3, chase: bool) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(player if chase else null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	waves.call(&"_track", enemy)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## Charged (the drum's pause waited out).
func _charge() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(3)


## The hammer put on `id`'s chamber, the drum charged. True with `id` the next shot.
func _to(id: StringName) -> bool:
	for chamber in drum.drum.chamber_count():
		if drum.drum.module_at(chamber) == id:
			drum.drum.hammer = chamber
			await _charge()
			return drum.drum.module_at(drum.drum.shot_chamber(true)) == id
	return false


## The shots of `id` fired since `from` (an index into `fired`).
func _shots_of(id: StringName, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(from, fired.size()):
		if StringName(fired[i].get("outcome", &"")) == Drum.OUT_MODULE and StringName(fired[i].get("module", &"")) == id:
			out.append(fired[i])
	return out


## The blows of the strong strike's fist landed on `enemy` since `from`.
func _strike_hits(enemy: Node3D, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == &"strike":
			out.append(hit)
	return out


## The mouse over `target`: the hero's aim point under it.
func _mouse_over(target: Vector3) -> void:
	var camera := main.get_viewport().get_camera_3d()
	var at := tree.root.get_final_transform() * camera.unproject_position(target)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await physics_frames(2)


## A pad's control: ["axis", axis, value] or ["button", index].
func _pad(spec: Array, pressed: bool) -> void:
	var event: InputEvent
	if spec[0] == "button":
		var button := InputEventJoypadButton.new()
		button.button_index = spec[1]
		button.pressed = pressed
		button.pressure = 1.0 if pressed else 0.0
		event = button
	else:
		var motion := InputEventJoypadMotion.new()
		motion.axis = spec[1]
		motion.axis_value = float(spec[2]) if pressed else 0.0
		event = motion
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## The room's record: the room the hero is in.
func _room_record() -> Dictionary:
	var rooms: Array = (main.get(&"run_log") as RunLog).snapshot().get("rooms", [])
	return rooms[-1] if not rooms.is_empty() else {}


## The hero's health set to `hp` (a test's setup, not a hit).
func _hurt_to(hp: float) -> void:
	player.health.hp = hp
	player.health.changed.emit(player.health.hp, player.health.max_hp)
