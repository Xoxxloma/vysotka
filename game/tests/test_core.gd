extends TestCase


func _make_health(max_hp: float) -> Health:
	var health := Health.new()
	health.max_hp = max_hp
	add_node(health)
	return health


func test_health_starts_full() -> bool:
	var health := _make_health(10.0)
	check_near(health.hp, 10.0, "hp equals max_hp after _ready")
	check(not health.is_dead(), "alive at start")
	return true


func test_hit_reduces_hp_and_reports() -> bool:
	var health := _make_health(10.0)
	var damaged_count := [0]
	health.damaged.connect(func(_hit: HitInfo) -> void: damaged_count[0] += 1)
	var applied := health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_MELEE))
	check(applied, "hit applied")
	check_near(health.hp, 7.0, "hp after 3 damage")
	check_eq(damaged_count[0], 1, "damaged emitted once")
	return true


func test_death_is_emitted_exactly_once() -> bool:
	var health := _make_health(5.0)
	var died_count := [0]
	health.died.connect(func(_hit: HitInfo) -> void: died_count[0] += 1)
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_BULLET))
	var second := health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_BULLET))
	check_near(health.hp, 0.0, "hp clamped at zero")
	check(health.is_dead(), "dead after lethal hit")
	check(not second, "hits on a dead actor are ignored")
	check_eq(died_count[0], 1, "died emitted once")
	return true


func test_invulnerable_ignores_hits() -> bool:
	var health := _make_health(5.0)
	health.invulnerable = true
	check(not health.apply_hit(HitInfo.make(2.0, HitInfo.KIND_MELEE)), "hit ignored")
	check_near(health.hp, 5.0, "hp unchanged")
	return true


func test_heal_clamps_and_skips_dead() -> bool:
	var health := _make_health(5.0)
	health.apply_hit(HitInfo.make(2.0, HitInfo.KIND_MELEE))
	health.heal(10.0)
	check_near(health.hp, 5.0, "heal clamps at max_hp")
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	health.heal(3.0)
	check_near(health.hp, 0.0, "dead actor is not healed")
	health.reset()
	check(not health.is_dead(), "reset revives")
	check_near(health.hp, 5.0, "reset restores hp")
	return true


func test_set_max_hp_heals_gain_and_clamps_loss() -> bool:
	var health := _make_health(6.0)
	health.apply_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE))
	var changes := [0]
	health.changed.connect(func(_hp: float, _max: float) -> void: changes[0] += 1)
	health.set_max_hp(8.0)
	check_near(health.max_hp, 8.0, "maximum raised")
	check_near(health.hp, 4.0, "raising the maximum heals by the gain (2 + 2)")
	check_eq(changes[0], 1, "changed emitted once")
	health.set_max_hp(10.0, false)
	check_near(health.hp, 4.0, "heal_gain = false raises only the maximum")
	health.set_max_hp(3.0)
	check_near(health.hp, 3.0, "lowering the maximum clamps hp")
	check(not health.is_dead(), "clamping does not kill")
	health.set_max_hp(3.0)
	check_eq(changes[0], 3, "setting the same maximum emits nothing")
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	health.set_max_hp(9.0)
	check_near(health.hp, 0.0, "a dead actor is not healed by a higher maximum")
	return true


func test_hurtbox_forwards_to_health() -> bool:
	var health := _make_health(4.0)
	var hurtbox := Hurtbox.new()
	hurtbox.health = health
	add_node(hurtbox)
	var received := [0]
	hurtbox.hit_received.connect(func(_hit: HitInfo) -> void: received[0] += 1)
	check(hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE)), "hurtbox applies the hit")
	check_near(health.hp, 3.0, "health changed through hurtbox")
	health.invulnerable = true
	check(not hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE)), "blocked hit returns false")
	check_eq(received[0], 1, "hit_received only for applied hits")
	return true


func test_tuning_registers_defaults_and_overrides() -> bool:
	var key := &"test/tuning_value"
	check_near(Tuning.f(key, 2.5), 2.5, "first read returns the default")
	check(Tuning.has_key(key), "first read registers the key")
	Tuning.set_value(key, 4.0)
	check_near(Tuning.f(key, 2.5), 4.0, "override wins over the default")
	Tuning.reset_all()
	check_near(Tuning.f(key, 2.5), 2.5, "reset_all restores the default")
	return true


func test_input_actions_exist() -> bool:
	for action: String in [
		"move_left", "move_right", "move_up", "move_down",
		"dash", "melee", "shoot", "restart", "pause", "debug_toggle",
		"choose_1", "choose_2", "choose_3", "new_run", "quit_game", "toggle_fullscreen",
	]:
		check(InputMap.has_action(action), "input action `%s` is in project.godot" % action)
	return true
