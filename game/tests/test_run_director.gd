extends TestCase

const SOURCE := &"test_run_director"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _waves: WaveDirector
var _player: CharacterBody3D
var _player_health: Health


func _build() -> void:
	# No waiting in tests: enemies are killable at once and floors clear at once.
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	# The planned run from floor 50 to the boss; the run of levels has tests of its own.
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 0.0)

	var arena := Arena.new()
	add_node(arena)
	_player = CharacterBody3D.new()
	_player_health = Health.new()
	_player_health.name = "Health"
	_player_health.max_hp = 6.0
	_player.add_child(_player_health)
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)

	var stub := StubEnemy.make_scene()
	var scenes: Dictionary[StringName, PackedScene] = {
		RunPlanner.RAIDER: stub, RunPlanner.SHOOTER: stub,
		RunPlanner.HEAVY: stub, RunPlanner.MINIBOSS: stub, RunPlanner.SNITCH: stub,
	}
	_director.setup(arena, _player, _waves, scenes)


func _teardown() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers_with_prefix(ImplantDef.SOURCE_PREFIX)


## Kills every living enemy until the floor leaves the FIGHT state. Returns the kills made.
func _clear_floor() -> int:
	var killed := 0
	for step in 200:
		if _director.state != RunDirector.State.FIGHT:
			return killed
		for enemy in _waves.get_enemies():
			var health := enemy.get_node(^"Health") as Health
			if health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE)):
				killed += 1
		await physics_frames(2)
	return killed


func test_full_run_from_50_to_victory() -> bool:
	_build()
	var started: Array[int] = []
	_director.floor_started.connect(func(plan: FloorPlan) -> void: started.append(plan.number))
	var ended: Array[Dictionary] = []
	_director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))

	_director.begin(42)
	var expected_kills := 0
	for plan in _director.run.floors:
		expected_kills += plan.enemy_count()
	var kills := 0
	for floor_step in 10:
		kills += await _clear_floor()
		if _director.state != RunDirector.State.CHOOSING:
			break
		var offer := _director.current_offer()
		check_eq(offer.size(), 3, "floor %d offers three implants" % _director.run.current().number)
		check(_director.choose_index(0), "an offered implant can be taken")

	check_eq(_director.state, RunDirector.State.VICTORY, "clearing floor 41 wins the run")
	check_eq(started, [50, 49, 48, 47, 46, 45, 44, 43, 42, 41] as Array[int], "floors run from 50 down to 41")
	check_eq(kills, expected_kills, "every planned enemy was spawned and killed")
	check_eq(ended.size(), 1, "run_ended is emitted once")
	if ended.size() == 1:
		check(ended[0]["victory"], "summary says victory")
		check_eq(ended[0]["floor"], 41, "summary floor")
		check_eq(ended[0]["seed"], 42, "summary seed")
		check_eq(ended[0]["kills"], expected_kills, "summary kills")
		check_eq((ended[0]["implants"] as Array).size(), 9, "one implant per cleared floor except the last")
	_teardown()
	return true


func test_player_death_ends_the_run_with_floor_seed_and_killer() -> bool:
	_build()
	var ended: Array[Dictionary] = []
	_director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))
	_director.begin(7)
	await _clear_floor()
	check(_director.choose_index(1), "descend to floor 49")
	await physics_frames(2)
	var enemies := _waves.get_enemies()
	check(not enemies.is_empty(), "floor 49 has enemies")
	var killer: Node = enemies[0] if not enemies.is_empty() else null
	var hit := HitInfo.make(99.0, HitInfo.KIND_MELEE, killer)
	_player_health.apply_hit(hit)
	Events.player_died.emit(hit)
	await physics_frames(2)

	check_eq(_director.state, RunDirector.State.DEAD, "the run is over")
	check_eq(ended.size(), 1, "run_ended is emitted once")
	if ended.size() == 1:
		check(not ended[0]["victory"], "summary says defeat")
		check_eq(ended[0]["floor"], 49, "summary names the floor of death")
		check_eq(ended[0]["seed"], 7, "summary keeps the seed")
		check_eq(ended[0]["killer"], "Заглушка", "summary names the killer by its display name")
	check(not _director.choose_index(0), "a dead player cannot take implants")
	_teardown()
	return true


func test_choose_rejects_what_is_not_on_offer() -> bool:
	_build()
	_director.begin(42)
	check(not _director.choose_index(0), "nothing can be chosen while fighting")
	await _clear_floor()
	check_eq(_director.state, RunDirector.State.CHOOSING, "floor cleared: choosing")
	var offered: Array[StringName] = []
	for implant in _director.current_offer():
		offered.append(implant.id)
	var not_offered := &""
	for id in ImplantDb.ids():
		if not offered.has(id):
			not_offered = id
			break
	check(not _director.choose(not_offered), "an implant that is not on offer is rejected")
	check(not _director.choose_index(5), "an index outside the offer is rejected")
	check_eq(_director.state, RunDirector.State.CHOOSING, "still choosing after bad picks")
	check(_director.choose(offered[2]), "an offered implant is accepted")
	check_eq(_director.state, RunDirector.State.FIGHT, "the next floor starts")
	check_eq(_director.run.current().number, 49, "on floor 49")
	check(_director.run.owned.has(offered[2]), "the implant is owned")
	_teardown()
	return true


func test_clearing_a_floor_removes_enemy_shots_in_flight() -> bool:
	_build()
	_director.begin(42)
	var shot := Node3D.new()
	shot.add_to_group(RunDirector.ENEMY_PROJECTILE_GROUP)
	add_node(shot)
	await physics_frames(2)
	check(is_instance_valid(shot), "a shot lives while the fight goes on")
	await _clear_floor()
	await frames(2)
	check_eq(_director.state, RunDirector.State.CHOOSING, "floor cleared")
	check(not is_instance_valid(shot), "a shot still in the air is removed when the floor is cleared")
	check_eq(RunDirector.ENEMY_PROJECTILE_GROUP, EnemyProjectile.GROUP, "the director uses the projectile's own group")
	_teardown()
	return true


func test_clock_runs_only_while_fighting() -> bool:
	_build()
	_director.begin(42)
	await physics_frames(10)
	var fighting := _director.elapsed
	check(fighting > 0.0, "the clock runs during a fight")
	await _clear_floor()
	var at_choice := _director.elapsed
	await physics_frames(10)
	check_near(_director.elapsed, at_choice, "the clock stops while choosing an implant")
	_teardown()
	return true


func test_a_big_floor_puts_a_garrison_in_every_hall() -> bool:
	_build()
	Tuning.add_modifier(SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 1.0)
	_director.begin(42)
	var plan := _director.run.current()
	check(plan.is_big(), "the run starts on a big floor")
	check_eq(_waves.garrison_count(), FloorComposer.hall_count(), "one garrison per hall")
	check_eq(_waves.alive_count(), plan.enemy_count(), "every planned enemy stands on the floor from the start")
	var layout := plan.make_layout()
	for enemy in _waves.get_enemies():
		var at := Vector2(enemy.global_position.x, enemy.global_position.z)
		var inside := false
		for hall in layout.halls:
			inside = inside or hall.rect.has_point(at)
		check(inside, "the enemy at %s stands in a hall" % at)
	check(layout.halls[plan.start_hall].rect.has_point(Vector2(_player.global_position.x, _player.global_position.z)),
		"the player is in the start hall")
	var kills := await _clear_floor()
	check_eq(kills, plan.enemy_count(), "killing every garrison clears the floor")
	check_eq(_director.state, RunDirector.State.CHOOSING, "and the implant choice opens")
	check(_director.choose_index(0), "descend")
	check(_director.run.current().is_big(), "the next floor is big as well")
	_teardown()
	return true
