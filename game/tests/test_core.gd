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
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_THROW))
	var second := health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_THROW))
	check_near(health.hp, 0.0, "hp clamped at zero")
	check(health.is_dead(), "dead after lethal hit")
	check(not second, "hits on a dead actor are ignored")
	check_eq(died_count[0], 1, "died emitted once")
	return true


## A listener of `damaged` strikes the same body again (a passive on the fists' blow): one death, of the blow that took
## the last of hp, and none of a body raised again before its time.
func test_a_blow_inside_a_blow_kills_once() -> bool:
	var first := HitInfo.make(6.0, HitInfo.KIND_MELEE)
	var more := HitInfo.make(6.0, HitInfo.KIND_DRUM)
	for row: Array in [[6.0, first, "the first blow took the last"], [9.0, more, "the one inside it did"]]:
		var most: float = row[0]
		var health := _make_health(most)
		var killers: Array[HitInfo] = []
		health.died.connect(func(hit: HitInfo) -> void: killers.append(hit))
		health.damaged.connect(func(hit: HitInfo) -> void:
			if hit == first:
				health.apply_hit(more))
		health.apply_hit(first)
		check_eq(killers, [row[1]] as Array[HitInfo], "%s: one death, its own" % row[2])
		health.reset()
		health.apply_hit(first)
		check_eq(killers.size(), 2, "%s: raised, it dies again, once" % row[2])
	return true


## The owner's extra life (before_death) inside such a pair of blows: one life spent, no death; the next pair kills.
func test_a_blow_inside_a_blow_spends_one_life() -> bool:
	var health := _make_health(9.0)
	var tally: Dictionary[String, int] = {"lives": 1, "asked": 0, "deaths": 0}
	health.before_death = func(_hit: HitInfo) -> bool:
		tally["asked"] += 1
		if tally["lives"] <= 0:
			return false
		tally["lives"] -= 1
		health.restore_to(1.0)
		return true
	health.died.connect(func(_hit: HitInfo) -> void: tally["deaths"] += 1)
	health.damaged.connect(func(hit: HitInfo) -> void:
		if hit.kind == HitInfo.KIND_MELEE:
			health.apply_hit(HitInfo.make(6.0, HitInfo.KIND_DRUM)))
	health.apply_hit(HitInfo.make(6.0, HitInfo.KIND_MELEE))
	check(not health.is_dead(), "the extra life: he lives on")
	check_eq(tally["deaths"], 0, "no death told")
	check_near(health.hp, 9.0, "with what it gave him back, untouched by the blow it saved him from")
	health.apply_hit(HitInfo.make(6.0, HitInfo.KIND_MELEE))
	check(health.is_dead(), "none left: dead")
	check_eq(tally["asked"], 2, "his owner asked once a death")
	check_eq(tally["deaths"], 1, "one death")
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


# П7: hp stays in its bounds and every change is told by Health itself.
func test_a_write_to_hp_stays_in_bounds_and_is_told() -> bool:
	var health := _make_health(10.0)
	var told: Array[float] = []
	health.changed.connect(func(hp: float, _max: float) -> void: told.append(hp))
	health.hp = 4.0
	check_near(health.hp, 4.0, "a write inside the bounds lands")
	health.hp = 50.0
	check_near(health.hp, 10.0, "over the most: the most")
	health.hp = -3.0
	check_near(health.hp, 0.0, "under nothing: nothing")
	check(not health.is_dead(), "a write never kills")
	health.hp = 0.0
	check_eq(told, [4.0, 10.0, 0.0] as Array[float], "each move told once, a write that moves nothing - not")
	return true


func test_restore_to_raises_with_its_share() -> bool:
	var health := _make_health(10.0)
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	var told := [0]
	health.changed.connect(func(_hp: float, _max: float) -> void: told[0] += 1)
	health.restore_to(0.3)
	check(not health.is_dead(), "up again")
	check_near(health.hp, 3.0, "with its share of the most")
	check_eq(told[0], 1, "told once")
	health.restore_to(0.0, Health.NON_LETHAL_FLOOR)
	check_near(health.hp, Health.NON_LETHAL_FLOOR, "never under its least")
	health.restore_to(2.0)
	check_near(health.hp, 10.0, "never over the most")
	check(health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE)), "a raised actor takes hits again")
	return true


func test_drain_takes_hp_without_a_blow_and_never_kills() -> bool:
	var health := _make_health(10.0)
	health.max_armor = 5.0
	health.refill_armor()
	var blows := [0]
	health.damaged.connect(func(_hit: HitInfo) -> void: blows[0] += 1)
	health.died.connect(func(_hit: HitInfo) -> void: blows[0] += 100)
	var told := [0]
	health.changed.connect(func(_hp: float, _max: float) -> void: told[0] += 1)
	health.drain(4.0)
	check_near(health.hp, 6.0, "drained by its amount")
	check_near(health.armor, 5.0, "the armour is not touched")
	health.drain(99.0)
	check_near(health.hp, Health.NON_LETHAL_FLOOR, "never under the floor")
	health.drain(1.0)
	check_eq(told[0], 2, "told by each drain that moved hp")
	check(not health.is_dead(), "never kills")
	check_eq(blows[0], 0, "no blow, no death told")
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
		"aim_left", "aim_right", "aim_up", "aim_down",
		"punch", "grab", "dash", "drum_fire", "drum_click", "drum_spin", "interact",
		"pause", "confirm", "debug_toggle",
		"quit_game", "toggle_fullscreen",
	]:
		check(InputMap.has_action(action), "input action `%s` is in project.godot" % action)
	for action: String in [
		"melee", "shoot", "restart", "new_run", "choose_1", "choose_2", "choose_3", "show_plan",
	]:
		check(not InputMap.has_action(action), "the old action `%s` is gone" % action)
	return true


func test_actions_have_keyboard_mouse_and_gamepad_bindings() -> bool:
	# Rules, section 9: every fight action is on the keyboard or mouse and on the gamepad.
	for action: StringName in [
		&"move_left", &"move_right", &"move_up", &"move_down",
		&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin", &"interact", &"pause",
	]:
		var desk := false
		var pad := false
		for event in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				desk = true
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				pad = true
		check(desk, "`%s` has a key or a mouse button" % action)
		check(pad, "`%s` has a gamepad binding" % action)
	var enter := false
	for event in InputMap.action_get_events(&"confirm"):
		var key := event as InputEventKey
		if key != null and key.physical_keycode == KEY_ENTER:
			enter = true
	check(enter, "confirm is Enter")
	var punch_is_left_button := false
	for event in InputMap.action_get_events(&"punch"):
		var button := event as InputEventMouseButton
		if button != null and button.button_index == MOUSE_BUTTON_LEFT:
			punch_is_left_button = true
	check(punch_is_left_button, "punch is the left mouse button")
	return true


func test_hit_info_carries_tag_and_flags() -> bool:
	var plain := HitInfo.make(3.0, HitInfo.KIND_DRUM)
	check_eq(plain.tag, &"", "no tag by default")
	check(not plain.true_damage, "not true damage by default")
	check(not plain.non_lethal, "lethal by default")
	check(not plain.from_afar, "a blow from close by unless its maker says")
	var far := HitInfo.make(3.0, HitInfo.KIND_AREA)
	check(far.afar() == far and far.from_afar, "§8яо.3 afar() marks a blow from a distance on the same hit")
	var tagged := HitInfo.make(3.0, HitInfo.KIND_THROW, null, Vector3.RIGHT, 2.0, &"shaft")
	check_eq(tagged.tag, &"shaft", "make() takes the tag")
	check_eq(tagged.kind, &"throw", "the kind of a throw")
	var kinds: Array[StringName] = [
		HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM,
		HitInfo.KIND_CONTACT, HitInfo.KIND_AREA,
	]
	var seen: Dictionary[StringName, bool] = {}
	for kind in kinds:
		seen[kind] = true
	check_eq(seen.size(), kinds.size(), "the six kinds are six different names")
	return true


func _halve(hit: HitInfo) -> bool:
	hit.amount *= 0.5
	return true


func _absorb(_hit: HitInfo) -> bool:
	return false


var _asked: int = 0


func _count_and_pass(_hit: HitInfo) -> bool:
	_asked += 1
	return true


func test_pre_hit_can_change_the_amount() -> bool:
	var health := _make_health(10.0)
	health.pre_hit = _halve
	var hit := HitInfo.make(4.0, HitInfo.KIND_CONTACT)
	check(health.apply_hit(hit), "the hit lands")
	check_near(health.hp, 8.0, "pre_hit halved 4 damage")
	check_near(hit.amount, 2.0, "listeners read the changed amount")
	return true


func test_pre_hit_can_absorb_the_hit() -> bool:
	var health := _make_health(10.0)
	health.pre_hit = _absorb
	var damaged := [0]
	health.damaged.connect(func(_hit: HitInfo) -> void: damaged[0] += 1)
	var hurtbox := Hurtbox.new()
	hurtbox.health = health
	add_node(hurtbox)
	check(not hurtbox.take_hit(HitInfo.make(4.0, HitInfo.KIND_AREA)), "an absorbed hit reports false")
	check_near(health.hp, 10.0, "hp untouched")
	check_eq(damaged[0], 0, "damaged is not emitted")
	return true


func test_true_damage_skips_pre_hit() -> bool:
	var health := _make_health(10.0)
	health.pre_hit = _absorb
	var hit := HitInfo.make(4.0, HitInfo.KIND_AREA)
	hit.true_damage = true
	check(health.apply_hit(hit), "true damage lands past the owner's say")
	check_near(health.hp, 6.0, "the whole amount")
	health.pre_hit = _halve
	var second := HitInfo.make(4.0, HitInfo.KIND_AREA)
	second.true_damage = true
	health.apply_hit(second)
	check_near(health.hp, 2.0, "and it is not scaled either")
	return true


func test_pre_hit_is_not_asked_while_invulnerable_or_dead() -> bool:
	var health := _make_health(10.0)
	_asked = 0
	health.pre_hit = _count_and_pass
	health.invulnerable = true
	health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_eq(_asked, 0, "not asked for a hit the i-frames ignore")
	health.invulnerable = false
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	check_eq(_asked, 1, "asked for a hit that can land")
	health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_eq(_asked, 1, "not asked for a hit on the dead")
	return true


func test_non_lethal_hit_leaves_one_hp() -> bool:
	var health := _make_health(10.0)
	var died := [0]
	health.died.connect(func(_hit: HitInfo) -> void: died[0] += 1)
	var shock := HitInfo.make(4.0, HitInfo.KIND_AREA)
	shock.non_lethal = true
	check(health.apply_hit(shock), "a non-lethal hit with room to land does its damage")
	check_near(health.hp, 6.0, "the whole 4")
	var big := HitInfo.make(50.0, HitInfo.KIND_AREA)
	big.non_lethal = true
	check(health.apply_hit(big), "a hit that would kill still lands")
	check_near(health.hp, 1.0, "and leaves 1 hp")
	check(not health.is_dead(), "alive")
	var again := HitInfo.make(50.0, HitInfo.KIND_AREA)
	again.non_lethal = true
	check(not health.apply_hit(again), "at 1 hp a non-lethal hit does nothing")
	check_near(health.hp, 1.0, "still 1 hp")
	check_eq(died[0], 0, "died was never emitted")
	check(health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "an ordinary hit kills from 1 hp")
	check_eq(died[0], 1, "dead now")
	return true


func test_non_lethal_hit_below_one_hp_does_not_heal() -> bool:
	var health := _make_health(10.0)
	health.apply_hit(HitInfo.make(9.5, HitInfo.KIND_CONTACT))
	var shock := HitInfo.make(5.0, HitInfo.KIND_AREA)
	shock.non_lethal = true
	check(not health.apply_hit(shock), "nothing to take")
	check_near(health.hp, 0.5, "hp is not raised to the floor")
	return true


func test_player_damage_scales_what_the_player_deals() -> bool:
	var source := &"test_core"
	var plain := PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 3.0)
	check_near(plain.amount, 10.0, "scale 1 by default")
	check_eq(plain.kind, HitInfo.KIND_MELEE, "kind is passed on")
	check(plain.direction.is_equal_approx(Vector3.RIGHT), "direction is passed on")
	check_near(plain.knockback, 3.0, "knockback is not scaled")
	check_eq(plain.tag, &"", "no tag by default")
	check(Tuning.has_key(&"player/damage_scale"), "the key is registered by the first hit")
	Tuning.add_modifier(source, &"player/damage_scale", Tuning.Op.MUL, 1.5)
	var boosted := PlayerDamage.hit(10.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"wave")
	check_near(boosted.amount, 15.0, "the modifier of psychosis multiplies the amount")
	check_eq(boosted.tag, &"wave", "the tag is passed on")
	Tuning.remove_modifiers(source)
	check_near(PlayerDamage.hit(10.0, HitInfo.KIND_THROW, null, Vector3.ZERO, 0.0).amount, 10.0, "back to 1")
	return true


func test_layers_are_seven_separate_bits() -> bool:
	var bits: Array[int] = [
		Layers.WORLD, Layers.PLAYER_BODY, Layers.ENEMY_BODY, Layers.PLAYER_HURTBOX,
		Layers.ENEMY_HURTBOX, Layers.PICKUP, Layers.RAIL,
	]
	for index in bits.size():
		check_eq(bits[index], 1 << index, "bit %d" % (index + 1))
		var layer_name: String = ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % (index + 1), "")
		check(not layer_name.is_empty(), "layer %d is named in project.godot" % (index + 1))
	check_eq(ProjectSettings.get_setting("layer_names/3d_physics/layer_7", ""), "rail", "bit 7 is the rail")
	return true
