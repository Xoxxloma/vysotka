## Test helper for the wave director (rules §8и.9, §8я): a room with its points, a target and a
## director on stub enemies; test_waves*.
extends TestCase

const DT := 1.0 / 60.0


## Stands in for an enemy by the spawner's contract of an Actor (setup / spawn_in /
## is_active) so these tests do not depend on the real enemies.
class WaveStubEnemy:
	extends Actor

	var target: Node3D
	var nav: RoomNav
	var spawn_duration: float = -1.0
	var set_up_before_tree: bool = false
	var in_tree_at_spawn_in: bool = false

	func setup(p_target: Node3D, p_nav: RoomNav) -> void:
		target = p_target
		nav = p_nav
		set_up_before_tree = not is_inside_tree()

	func spawn_in(duration: float) -> void:
		spawn_duration = duration
		in_tree_at_spawn_in = is_inside_tree()

	func is_active() -> bool:
		return true


## A stub that steps in from the world as Enemy.enter_from does: it only notes where from.
class WaveEnteringStub:
	extends WaveStubEnemy

	var entered_from: Dictionary = {}
	var enter_seconds: float = -1.0
	var at_step_in: Vector3 = Vector3.INF

	func enter_from(entry: Dictionary, seconds: float) -> void:
		entered_from = entry
		enter_seconds = seconds
		at_step_in = global_position


var _arena: Arena
var _target: Node3D
var _director: WaveDirector


func _stub_node(kind: StringName, entering: bool = false) -> WaveStubEnemy:
	var root: WaveStubEnemy = WaveEnteringStub.new() if entering else WaveStubEnemy.new()
	root.name = "Stub"
	root.set_meta(&"kind", kind)
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	return root


func _stub_scene(kind: StringName, entering: bool = false) -> PackedScene:
	var root := _stub_node(kind, entering)
	var scene := PackedScene.new()
	var error := scene.pack(root)
	root.free()
	if error != OK:
		failures.append("could not pack the stub enemy scene: %s" % error)
	return scene


func _wave(scene: PackedScene, count: int) -> WaveDef:
	return WaveDef.new().add(scene, count)


## Arena, a target with Health and a director. `layout` null means the default test room.
func _setup(target_at: Vector3, layout: RoomLayout = null) -> void:
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_target = Node3D.new()
	var health := Health.new()
	health.name = "Health"
	_target.add_child(health)
	add_node(_target)
	_target.global_position = target_at
	_director = WaveDirector.new()
	add_node(_director)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _kill(enemy: Node3D) -> void:
	var health := enemy.get_node(^"Health") as Health
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))


func _kill_all() -> void:
	for enemy in _director.get_enemies():
		_kill(enemy)


func _tuned(key: StringName) -> float:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` is not registered by the director" % key)
		return 0.0
	return Tuning.f(key, 0.0)


func _is_room_spawn(point: Vector3) -> bool:
	for spawn in _arena.get_enemy_spawns():
		if spawn.distance_to(point) < 0.001:
			return true
	return false


const KNOB_SOURCE := &"test_waves_knobs"
