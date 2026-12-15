## The shooter in the waves (rules §8, D-039): in every wave with 3 creeps or
## more, from room `shooter/from_room` (4) of level 1 on and on all of level 2,
## `shooter/per_wave` (1; 2 for the test wave of two shooters) of the creeps are
## shooters, never an elite one; 0 switches them off; `wave/count_scale` does not
## multiply them.
extends TestCase

const SOURCE := &"test_shooter_waves"
const CREEP := &"creep"
const SHOOTER := &"shooter"
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _count(wave: Array, role: StringName) -> int:
	var count := 0
	for enemy: Dictionary in wave:
		if enemy["role"] == role:
			count += 1
	return count


func _shooters(level: int, index: int, elites: int = 0) -> Array[int]:
	var out: Array[int] = []
	for wave: Array in LevelTable.room(level, index, true, elites)["waves"]:
		out.append(_count(wave, SHOOTER))
	return out


func test_the_knobs_are_the_rules() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	check_near(LevelTable.DEFAULTS[&"shooter/per_wave"], 1.0, "shooter/per_wave")
	check_near(LevelTable.DEFAULTS[&"shooter/from_room"], 4.0, "shooter/from_room")
	check(LevelTable.UNSCALED_ROLES.has(SHOOTER), "wave/count_scale does not multiply the shooter")
	check(RunDirector.DEFAULT_SCENE_PATHS[RunDirector.SHOOTER] == SHOOTER_SCENE.resource_path, "the director knows its scene")
	return true


func test_one_shooter_in_a_wave_of_three_creeps_from_1_4() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	for index in [1, 2, 3]:
		check_eq(_shooters(1, index), [0, 0] as Array[int], "1·%d: none before room 4" % index)
	check_eq(_shooters(1, 4), [1, 1] as Array[int], "1·4: 4 creeps and B + 3 creeps: one in each")
	check_eq(_shooters(1, 5), [0, 1] as Array[int], "1·5: S + 2 creeps has none")
	for index in range(1, 7):
		for count in _shooters(2, index):
			check_eq(count, 1, "2·%d: one in every wave (all have 3 creeps or more)" % index)
	return true


func test_two_shooters_for_the_test_wave() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	_knob(&"shooter/per_wave", 2.0)
	check_eq(_shooters(1, 4), [2, 2] as Array[int], "per_wave 2: two shooters in 1·4's waves")
	var wave: Array = LevelTable.room(1, 4, true, 0)["waves"][0]
	check_eq(_count(wave, CREEP) + _count(wave, SHOOTER), 4, "out of its four creeps")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_the_shooter_is_never_an_elite() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	for level: int in [1, 2]:
		for index in range(1, 7):
			for wave: Array in LevelTable.room(level, index, true, 5)["waves"]:
				for enemy: Dictionary in wave:
					if enemy["role"] == SHOOTER:
						check(not enemy["elite"], "%d·%d: the shooter is no elite" % [level, index])
	var elites := 0
	for wave: Array in LevelTable.room(2, 5, true, 3)["waves"]:
		for enemy: Dictionary in wave:
			if enemy["elite"] and enemy["role"] == CREEP:
				elites += 1
	check_eq(elites, 1, "the elite creep of 2·5 stays an elite creep")
	return true


func test_the_knobs_move_and_switch_off_the_shooter() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	_knob(&"shooter/per_wave", 0.0)
	check_eq(_shooters(1, 4), [0, 0] as Array[int], "per_wave 0: none")
	check_eq(_shooters(2, 6), [0, 0, 0] as Array[int], "anywhere")
	Tuning.remove_modifiers(SOURCE)
	_knob(&"shooter/from_room", 1.0)
	check_eq(_shooters(1, 1), [1, 1] as Array[int], "from_room 1: in 1·1 already")
	_knob(&"shooter/from_room", 6.0)
	check_eq(_shooters(1, 5), [0, 0] as Array[int], "from_room 6: not in 1·5")
	check_eq(_shooters(2, 1), [1, 1] as Array[int], "level 2 has them all the same")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_count_scale_does_not_multiply_the_shooter() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	var arena := Arena.new()
	add_node(arena)
	var target := Node3D.new()
	var health := Health.new()
	health.name = "Health"
	target.add_child(health)
	add_node(target)
	target.global_position = Vector3(0.0, 0.0, 4.5)
	var director := WaveDirector.new()
	add_node(director)
	_knob(&"wave/count_scale", 2.0)
	var wave := WaveDef.new().add(CREEP_SCENE, 3).add(SHOOTER_SCENE, 1, 0, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	director.start([wave] as Array[WaveDef], arena, target, rng)
	var creeps := 0
	var shooters := 0
	for node in director.get_enemies():
		if node is Shooter:
			shooters += 1
		elif node is Creep:
			creeps += 1
	check_eq(creeps, 6, "count_scale 2: three creeps are six")
	check_eq(shooters, 1, "the shooter stays one")
	director.stop()
	Tuning.remove_modifiers(SOURCE)
	return true


## The wave set is 3 by default since task 4; the tests here were written for
## set 1 (the default of D-038) and pin it for themselves. A test that sets
## another set adds its own SET later: the last SET wins.
const LEGACY_SET := &"legacy_waves_set"


func _legacy_set() -> void:
	Tuning.add_modifier(LEGACY_SET, &"level/waves_set", Tuning.Op.SET, 1.0)


func cleanup() -> void:
	Tuning.remove_modifiers(LEGACY_SET)
	super.cleanup()
