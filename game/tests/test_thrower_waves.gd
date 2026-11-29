## The thrower in the waves (rules §8, D-038): in every wave with 3 creeps or
## more, from room `thrower/from_room` (4) of level 1 on and on all of level 2,
## `thrower/per_wave` (1) of the creeps is a thrower, never an elite one; 0
## switches them off; `wave/count_scale` does not multiply them.
extends TestCase

const SOURCE := &"test_thrower_waves"
const CREEP := &"creep"
const THROWER := &"thrower"
const THROWER_SCENE := preload("res://enemies/thrower.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _count(wave: Array, role: StringName) -> int:
	var count := 0
	for enemy: Dictionary in wave:
		if enemy["role"] == role:
			count += 1
	return count


func _throwers(level: int, index: int, elites: int = 0) -> Array[int]:
	var out: Array[int] = []
	for wave: Array in LevelTable.room(level, index, true, elites)["waves"]:
		out.append(_count(wave, THROWER))
	return out


func test_the_knobs_are_the_rules() -> bool:
	Tuning.remove_modifiers(SOURCE)
	check_near(LevelTable.DEFAULTS[&"thrower/per_wave"], 1.0, "thrower/per_wave")
	check_near(LevelTable.DEFAULTS[&"thrower/from_room"], 4.0, "thrower/from_room")
	check(LevelTable.UNSCALED_ROLES.has(THROWER), "wave/count_scale does not multiply the thrower")
	check(RunDirector.DEFAULT_SCENES[RunDirector.THROWER] == THROWER_SCENE, "the director knows its scene")
	return true


func test_one_thrower_in_a_wave_of_three_creeps_from_1_4() -> bool:
	Tuning.remove_modifiers(SOURCE)
	for index in [1, 2, 3]:
		check_eq(_throwers(1, index), [0, 0] as Array[int], "1·%d: none before room 4" % index)
	check_eq(_throwers(1, 4), [1, 1] as Array[int], "1·4: 4 creeps and B + 3 creeps: one in each")
	check_eq(_throwers(1, 5), [0, 1] as Array[int], "1·5: S + 2 creeps has none")
	for index in range(1, 7):
		for count in _throwers(2, index):
			check_eq(count, 1, "2·%d: one in every wave (all have 3 creeps or more)" % index)
	return true


func test_the_thrower_is_never_an_elite() -> bool:
	Tuning.remove_modifiers(SOURCE)
	# 2·5 wave 1 holds an elite creep from the fifth elite place on.
	for level: int in [1, 2]:
		for index in range(1, 7):
			for wave: Array in LevelTable.room(level, index, true, 5)["waves"]:
				for enemy: Dictionary in wave:
					if enemy["role"] == THROWER:
						check(not enemy["elite"], "%d·%d: the thrower is no elite" % [level, index])
	var elites := 0
	for wave: Array in LevelTable.room(2, 5, true, 3)["waves"]:
		for enemy: Dictionary in wave:
			if enemy["elite"] and enemy["role"] == CREEP:
				elites += 1
	check_eq(elites, 1, "the elite creep of 2·5 stays an elite creep")
	return true


func test_the_knobs_move_and_switch_off_the_thrower() -> bool:
	Tuning.remove_modifiers(SOURCE)
	_knob(&"thrower/per_wave", 0.0)
	check_eq(_throwers(1, 4), [0, 0] as Array[int], "per_wave 0: none")
	check_eq(_throwers(2, 6), [0, 0, 0] as Array[int], "anywhere")
	Tuning.remove_modifiers(SOURCE)
	_knob(&"thrower/from_room", 1.0)
	check_eq(_throwers(1, 1), [1, 1] as Array[int], "from_room 1: in 1·1 already")
	_knob(&"thrower/from_room", 6.0)
	check_eq(_throwers(1, 5), [0, 0] as Array[int], "from_room 6: not in 1·5")
	check_eq(_throwers(2, 1), [1, 1] as Array[int], "level 2 has them all the same")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_count_scale_does_not_multiply_the_thrower() -> bool:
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
	var wave := WaveDef.new().add(CREEP_SCENE, 3).add(THROWER_SCENE, 1, 0, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	director.start([wave] as Array[WaveDef], arena, target, rng)
	var creeps := 0
	var throwers := 0
	for node in director.get_enemies():
		if node is Thrower:
			throwers += 1
		elif node is Creep:
			creeps += 1
	check_eq(creeps, 6, "count_scale 2: three creeps are six")
	check_eq(throwers, 1, "the thrower stays one")
	director.stop()
	Tuning.remove_modifiers(SOURCE)
	return true
