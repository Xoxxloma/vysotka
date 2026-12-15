## Task 10 (rules §8в.15, 85f78c6): the knobs of the tier's pressure - task 32,
## T1: by default the author's balance (task-10.cfg's), was the tier as it was. `tier/wave_next_share` - the next wave of a skirmish, a
## fight, an elite room at that share killed (the horde keeps its half);
## `tier/wave_timeout` - the next wave that long after the one before came, every
## wave of the tier; `tier/fight_healer` - a healer in the second wave of a fight
## from the middle on; `tier/late_specials` - registered, nothing till the jumper
## and the kamikaze come. And the WaveDirector's hook of the phantoms (§8в.12,
## game-developer2's): they come with the wave and count in it.
extends TestCase

const SOURCE := &"test_tier_loop"


func _stub_scene() -> PackedScene:
	var root := Node3D.new()
	root.name = "Stub"
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 10.0
	root.add_child(health)
	health.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


func _director() -> Array:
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
	return [director, arena, target]


func _roles(wave: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for enemy: Dictionary in wave:
		out.append(enemy["role"])
	return out


func test_the_knobs_and_their_defaults() -> bool:
	TierPlan.register()
	var expected: Dictionary[StringName, float] = {
		&"tier/wave_next_share": 0.6, &"tier/wave_timeout": 20.0, &"tier/late_specials": 1.0, &"tier/fight_healer": 0.0,
	}
	for key: StringName in expected:
		check_near(Tuning.default_of(key), expected[key], "§8в.15 with T1 `%s` by default the author's" % key)
	var cfg := ConfigFile.new()
	var path := ProjectSettings.globalize_path("res://").path_join("../docs/playtest/task-10.cfg").simplify_path()
	check_eq(cfg.load(path), OK, "task-10.cfg")
	check_near(float(cfg.get_value("tuning", "tier/wave_next_share", -1.0)), 0.6, "the playtest: 60 %")
	check_near(float(cfg.get_value("tuning", "tier/wave_timeout", -1.0)), 20.0, "the playtest: 20 s")
	check_near(float(cfg.get_value("tuning", "tier/fight_healer", -1.0)), 1.0, "the playtest: the healer")
	return true


## §8а.2, §8в.15: by default (task 32 T1: 0.6) the others' next at 40 % alive,
## the horde at its half; at the old 1 a wave waits for the whole one before.
func test_the_next_wave_at_the_share_killed() -> bool:
	Tuning.remove_modifiers(SOURCE)
	for type: StringName in [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.ELITE]:
		var rules := TierPlan.wave_rules(type, 2)
		check_near(float(rules[0].get("next_share", -1.0)), 0.4, "§8в.15 %s by default: 60 %% killed = 40 %% alive" % type)
	check_eq(TierPlan.wave_rules(TierPlan.HORDE, 3), [{"next_share": 0.5}, {"next_share": 0.5}, {"next_share": 0.5}], "§8а.2 the horde at half")
	Tuning.add_modifier(SOURCE, &"tier/wave_next_share", Tuning.Op.SET, 1.0)
	for type: StringName in [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.ELITE]:
		check_eq(TierPlan.wave_rules(type, 2), [{}, {}], "%s at the old 1: no rule, the whole wave" % type)
	check_eq(TierPlan.wave_rules(TierPlan.HORDE, 3)[0], {"next_share": 0.5}, "§8в.15 the horde keeps its half")
	Tuning.remove_modifiers(SOURCE)
	return true


## §8в.15: from the middle of the tier on a healer in the second wave of a fight.
func test_a_healer_in_the_fights_second_wave() -> bool:
	Tuning.remove_modifiers(SOURCE)
	var plain := TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.FLATS, LevelTable.CREEP)
	check(not _roles(plain[1]).has(LevelTable.SUPPORT), "by default: none")
	Tuning.add_modifier(SOURCE, &"tier/fight_healer", Tuning.Op.SET, 1.0)
	var late := TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.FLATS, LevelTable.CREEP)
	check_eq(_roles(late[1]).count(LevelTable.SUPPORT), 1, "§8в.15 the second half: one healer in the second wave")
	check(not _roles(late[0]).has(LevelTable.SUPPORT), "none in the first")
	var early := TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.FLATS, LevelTable.CREEP)
	check(not _roles(early[1]).has(LevelTable.SUPPORT), "the first half: none")
	var skirmish := TierPlan.waves_of(TierPlan.SKIRMISH, true, true, TierPlan.FLATS, LevelTable.CREEP)
	check(not _roles(skirmish[0]).has(LevelTable.SUPPORT), "a fight's only, not a skirmish's")
	Tuning.remove_modifiers(SOURCE)
	return true


## §8в.15: a wave's own timeout brings the next that long after it came, the
## others alive; without one `wave/timeout` as before.
func test_a_waves_own_timeout() -> bool:
	var parts := _director()
	var director: WaveDirector = parts[0]
	var scene := _stub_scene()
	var first := WaveDef.new().add(scene, 3)
	first.timeout = 20.0
	var waves: Array[WaveDef] = [first, WaveDef.new().add(scene, 2), WaveDef.new().add(scene, 1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	director.start(waves, parts[1], parts[2], rng)
	director.advance(19.5)
	check_eq(director.wave_index, 0, "19.5 s: the first still")
	director.advance(1.0)
	check_eq(director.wave_index, 1, "§8в.15 20 s after it came: the next")
	check_eq(director.last_start_reason, WaveDirector.REASON_TIMEOUT, "by the timeout")
	director.advance(30.0)
	check_eq(director.wave_index, 1, "the second has none of its own: wave/timeout 45")
	director.advance(16.0)
	check_eq(director.wave_index, 2, "45 s: the next")
	director.stop()
	return true


## §8в.12 (game-developer2): the extras of a wave come with it and count in its size.
func test_the_extras_come_with_the_wave() -> bool:
	var parts := _director()
	var director: WaveDirector = parts[0]
	var scene := _stub_scene()
	var asked: Array[int] = []
	director.extras = func(index: int) -> Array[PackedScene]:
		asked.append(index)
		return [scene, scene] as Array[PackedScene] if index == 1 else [] as Array[PackedScene]
	var waves: Array[WaveDef] = [WaveDef.new().add(scene, 2), WaveDef.new().add(scene, 3)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	director.start(waves, parts[1], parts[2], rng)
	check_eq(director.wave_size(), 2, "the first: its own two")
	for enemy in director.get_enemies():
		(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	director.advance(0.1)
	check_eq(director.wave_index, 1, "the second")
	check_eq(director.wave_size(), 5, "§8в.12 three and two extras in its size")
	check_eq(director.alive_count(), 5, "all of them here")
	check_eq(asked, [0, 1], "asked as each wave began")
	director.stop()
	return true
