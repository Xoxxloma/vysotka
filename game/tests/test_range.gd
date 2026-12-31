## The shooting range (range.tscn): a row of dummies, every enemy on a key, the drum always working, and the
## count of what a shot of the drum did.
extends TestCase

const RANGE := preload("res://range.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")
const HUNT_KEY := &"range/enemies_hunt"


func _open() -> ShootingRange:
	var scene: ShootingRange = RANGE.instantiate()
	add_node(scene)
	return scene


func _close() -> void:
	Tuning.set_value(HUNT_KEY, Tuning.default_of(HUNT_KEY))


func test_the_range_has_dummies_and_a_working_drum() -> bool:
	var scene := _open()
	await physics_frames(3)
	check_eq(scene.get_dummies().size(), ShootingRange.DUMMY_COUNT, "a row of dummies stands in front of the hero")
	check(scene.drum != null and scene.drum.combat_active, "the drum always has somebody to work on")
	check(scene.get_spawned().is_empty(), "no enemy before a key is pressed")
	_close()
	return true


func test_every_key_spawns_its_enemy() -> bool:
	var scene := _open()
	await physics_frames(2)
	for index in ShootingRange.SPAWNS.size():
		scene.spawn(index)
	await physics_frames(2)
	var roles: Dictionary = {}
	for enemy in scene.get_spawned():
		roles[String(enemy.role)] = int(roles.get(String(enemy.role), 0)) + 1
	check_eq(int(roles.get("brute", 0)), 1, "one brute")
	check_eq(int(roles.get("shooter", 0)), 1, "one shooter")
	check_eq(int(roles.get("support", 0)), 1, "one healer")
	check_eq(int(roles.get("creep", 0)), 9, "one creep and a crowd of eight")
	scene.clear_enemies()
	await physics_frames(2)
	check(scene.get_spawned().is_empty(), "0 removes every spawned enemy")
	check_eq(scene.get_dummies().size(), ShootingRange.DUMMY_COUNT, "the dummies stay")
	_close()
	return true


func test_a_drum_hit_is_counted_for_its_module() -> bool:
	var scene := _open()
	await physics_frames(2)
	var dummy: Dummy = scene.get_dummies()[0]
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"wave", "chamber": 0}))
	Events.enemy_hit.emit(dummy, HitInfo.make(25.0, HitInfo.KIND_DRUM, scene.player, Vector3.ZERO, 0.0, &"wave"))
	Events.enemy_hit.emit(dummy, HitInfo.make(10.0, HitInfo.KIND_MELEE, scene.player))
	var row: Dictionary = scene.get_totals().get("wave", {})
	check_eq(int(row.get("shots", 0)), 1, "the shot is counted")
	check_eq(int(row.get("hits", 0)), 1, "only the drum's hit is counted, not the fist's")
	check_eq(int(row.get("damage", 0)), 25, "with its damage")
	_close()
	return true
