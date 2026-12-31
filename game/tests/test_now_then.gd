## The lines under a card, «now → then» (rules §8яяг.27): the number a card, a chamber's own passive or a trophy says is the
## one the hero has once it is taken - at each of its levels, at a limit, and given up. The chamber's shot by the hero's cards:
## test_card_words.gd.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const NOW_THEN := preload("res://run/now_then.gd")
const NUMBERS := preload("res://run/hero_numbers.gd")
const PSYCH := preload("res://run/psych_effects.gd")
const FIGHT := preload("res://run/director/fight.gd")
const SOURCE := &"test_now_then"
const ARROW := " → "
const TICK := 1.0 / 60.0
const TICKS_MAX := 300
## In the arc of the fists and of the strong strike.
const FACE := Vector3(0.0, 0.0, -1.3)
const HIT := 10.0
## The numbers of the hero's cards measured by another test, its file named: the shot's of his chamber.
const ELSEWHERE: Dictionary[StringName, String] = {
	&"chamber_damage": "test_card_words.gd", &"chamber_size": "test_card_words.gd",
	&"chamber_repeat": "test_card_words.gd", &"chamber_ricochet": "test_card_words.gd",
}

var _rig: Rig


func cleanup() -> void:
	Input.action_release(&"move_right")
	if _rig != null:
		_rig.close()
		_rig = null
	Tuning.remove_modifiers(SOURCE)
	Upgrades.clear()
	super()


func _levels(id: StringName) -> Array[int]:
	return [1, 2, 3] if Upgrades.LEVELS.has_levels(id) else [1]


func _drum() -> Drum:
	return _rig.rig.drum.drum


## The lines of card `id` offered at `level`, the level under it held.
func _offered(id: StringName, level: int, others: Dictionary = {}) -> PackedStringArray:
	_rig.run.upgrades.clear()
	_rig.run.upgrades.merge(others)
	if level > 1:
		_rig.run.upgrades[id] = level - 1
	Upgrades.apply(_rig.run.upgrades)
	Upgrades.offer_levels(_rig.run, {id: level})
	return NOW_THEN.taken(id, _rig.run, _drum()).split("\n", false)


func _take(id: StringName, level: int) -> void:
	_rig.run.upgrades[id] = level
	Upgrades.offer_levels(_rig.run, {})
	Upgrades.apply(_rig.run.upgrades)
	StyleCards.on_drum(id, _drum())


## The number a line comes to: after its arrow, after its colon with none.
func _then(line: String) -> float:
	var end := line.get_slice(ARROW, line.get_slice_count(ARROW) - 1).get_slice(": ", line.get_slice_count(": ") - 1 if not line.contains(ARROW) else 0)
	var number := RegEx.create_from_string("\\d+(,\\d+)?").search(end)
	return number.get_string().replace(",", ".").to_float() if number != null else NAN


# --- what the hero does ----------------------------------------------------------------------------------------------

## His blows on a new dummy at `at` while `act` goes on.
func _blows(at: Vector3, act: Callable) -> Array[HitInfo]:
	_rig.hero.teleport(Vector3.ZERO)
	var aimed := _rig.dummy(at)
	await _rig.wait(1.5)  # His pauses over, the series from its first.
	_rig.hits.clear()
	await act.call()
	var out: Array[HitInfo] = []
	for row in _rig.hits:
		if row[0] == aimed:
			out.append(row[1])
	aimed.free()
	check(not out.is_empty(), "control: it lands")
	return out if not out.is_empty() else [HitInfo.new()] as Array[HitInfo]


func _strike() -> void:
	check(_rig.hero.strike.try_strike(), "control: the strong strike starts")
	await _rig.wait(_rig.hero.strike.windup() + 0.1)


func _series() -> void:
	for punch in Fists.SERIES:
		await _until(_rig.hero.fists.is_ready_to_swing)
		await _rig.punch()


func _dash() -> void:
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: the dash")
	await _until(func() -> bool: return not _rig.hero.is_dashing())


## Seconds till `done`.
func _until(done: Callable) -> float:
	var ticks := 0
	while not done.call() and ticks < TICKS_MAX:
		await physics_frames(1)
		ticks += 1
	return ticks * TICK


func _fist_damage() -> float:
	return (await _blows(FACE, _rig.punch))[0].amount


func _fist_reach() -> float:
	return _rig.hero.fists.tune(&"fists/range")


func _strike_damage() -> float:
	return (await _blows(FACE, _strike))[0].amount


func _strike_push() -> float:
	return (await _blows(FACE, _strike))[0].knockback


## The strong strike with no other before it for as long as «Торсион» gathers.
func _strike_rested() -> float:
	await _rig.wait(Strike.TUNING[&"strike/torsion_sec"] + 0.5)
	return await _strike_damage()


func _strike_ring() -> float:
	return (await _blows(Vector3(0.0, 0.0, 2.0), _strike))[0].amount


func _strike_every() -> float:
	await _rig.wait(1.5)
	check(_rig.hero.strike.try_strike(), "control: the strong strike starts")
	return await _until(_rig.hero.strike.is_ready)


func _third_damage() -> float:
	return (await _blows(FACE, _series)).back().amount


## The least of a wall's blow: a creep by the hero's push into a wall at its side, no faster than it takes.
func _wall_slam() -> float:
	const AT := Vector3(8.0, 0.0, 0.0)
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	creep.position = AT
	add_node(creep)
	creep.health.max_hp = Rig.TOUGH
	creep.health.reset()
	_rig.wall(AT + Vector3.RIGHT * (creep.body_radius + 0.55), Vector3(1.0, 2.0, 4.0))
	await physics_frames(3)
	_rig.hits.clear()
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.RIGHT, Enemy.BASE_TUNING[&"enemy/wall_slam_speed"] + 0.5))
	await physics_frames(10)
	var blows := _rig.blows(creep, Enemy.WALL_TAG)
	check_eq(blows.size(), 1, "control: one slam")
	creep.free()
	return blows[0] if not blows.is_empty() else NAN


func _third_push() -> float:
	return (await _blows(FACE, _series)).back().knockback


func _third_pause() -> float:
	await _rig.wait(1.5)
	for punch in Fists.SERIES:
		await _until(_rig.hero.fists.is_ready_to_swing)
		check(_rig.hero.fists.try_swing(), "control: a punch")
	return await _until(_rig.hero.fists.is_ready_to_swing)


## Punches a second over whole series.
func _fist_pace() -> float:
	const SERIES_OF_THEM := 4
	await _rig.wait(1.5)
	var from := Engine.get_physics_frames()
	for punch in Fists.SERIES * SERIES_OF_THEM:
		await _until(_rig.hero.fists.is_ready_to_swing)
		check(_rig.hero.fists.try_swing(), "control: a punch")
	await _until(_rig.hero.fists.is_ready_to_swing)
	return Fists.SERIES * SERIES_OF_THEM / ((Engine.get_physics_frames() - from) * TICK)


func _run_speed() -> float:
	Input.action_press(&"move_right")
	await _rig.wait(0.6)
	var out := _rig.hero.velocity.length()
	Input.action_release(&"move_right")
	return out


func _damage_taken() -> float:
	_rig.hero.health.reset()
	await _rig.wait(1.0)
	var before := _rig.hero.health.hp
	check(_rig.hero.hurtbox.take_hit(HitInfo.make(HIT, HitInfo.KIND_MELEE)), "control: he is hit")
	return (before - _rig.hero.health.hp) / HIT * 100.0


func _max_hp() -> float:
	return _rig.hero.health.max_hp


func _dash_charges() -> float:
	return _rig.hero.get_max_dash_charges()


func _dash_recharge() -> float:
	await _rig.wait(3.0)
	var full := _rig.hero.get_dash_charges()
	await _dash()
	return await _until(func() -> bool: return _rig.hero.get_dash_charges() == full)


func _dash_length() -> float:
	await _rig.wait(1.5)
	_rig.hero.teleport(Vector3.ZERO)
	await _dash()
	return _rig.hero.global_position.length()


func _dash_ram() -> float:
	return (await _blows(Vector3(0.4, 0.0, -2.0), _dash))[0].amount


func _dash_landing() -> float:
	var end := await _dash_length()
	return (await _blows(Vector3(0.0, 0.0, -end - 1.2), func() -> void:
		await _dash()
		await physics_frames(2)))[0].amount


func _crit_chance() -> float:
	return Crit.chance() * 100.0


func _crit_weakened() -> float:
	var aimed := _rig.dummy(FACE)
	aimed.stun(5.0)
	await physics_frames(2)
	check(aimed.is_weakened(), "control: weakened")
	var out := Crit.chance(aimed) * 100.0
	aimed.free()
	return out


func _recharge() -> float:
	_rig.rig.drum.start_cooldown(0.0)
	check(_rig.rig.drum.fire(), "control: a shot")
	return _rig.rig.drum.cooldown_total()


func _recharge_row() -> float:
	await _rig.wait(ShooterEffects.FLAGS_SEC + 0.1)
	for shot in 6:
		_recharge()
	return _recharge()


## Seconds a punch that lands takes off the drum's recharge, the run's fight service listening as in the game.
func _swing_cut() -> float:
	var fight := _fight()
	_rig.hero.fists.swing_resolved.connect(fight.on_swing_resolved)
	var drum := _rig.rig.drum
	var spent: Array[float] = [0.0]
	await _blows(FACE, func() -> void:
		drum.start_cooldown(20.0)
		var from := Engine.get_physics_frames()
		var before := drum.cooldown_left()
		await _rig.punch()
		spent[0] = before - drum.cooldown_left() - (Engine.get_physics_frames() - from) * TICK)
	fight.free()
	drum.start_cooldown(0.0)
	return spent[0]


## The fight's service of the rig's run and drum.
func _fight() -> FIGHT:
	var port := FIGHT.FightPort.new()
	port.live = add_node(FIGHT.FightPort.LIVE.new()) as FIGHT.FightPort.LIVE
	port.live.run = _rig.run
	port.scene = FIGHT.FightPort.SCENE.new()
	port.scene.on_drum = func() -> DrumController: return _rig.rig.drum
	return add_node(FIGHT.new(port)) as FIGHT


## `measure` in a breakdown; it is over after.
func _in_breakdown(measure: Callable) -> float:
	_rig.rig.drum.set_psychosis_total(Psychosis.MAX)
	await physics_frames(2)
	check(_rig.rig.psychosis.is_breaking(), "control: a breakdown")
	var out: float = await measure.call()
	await _until(func() -> bool: return not _rig.rig.psychosis.is_breaking())
	return out


## `measure` with the psychosis as far over its floor as the card says it at.
func _at_psychosis(measure: Callable) -> float:
	var drum := _rig.rig.drum
	drum.set_psychosis_total(drum.psychosis_floor() + NUMBERS.PSYCHOSIS_AT)
	await physics_frames(2)
	var out: float = await measure.call()
	drum.set_psychosis_total(drum.psychosis_floor())
	await physics_frames(2)
	return out


func _fist_on_weakened() -> float:
	return (await _blows(FACE, func() -> void:
		(_rig.hero.get_tree().get_nodes_in_group(Groups.ENEMIES).back() as Enemy).stun(3.0)
		await physics_frames(1)
		await _rig.punch()))[0].amount


## Number id -> [how it is measured on the hero, the most it may differ by].
func _measures() -> Dictionary[StringName, Array]:
	return {
		&"max_hp": [_max_hp, 0.5], &"damage_taken": [_damage_taken, 0.5], &"run_speed": [_run_speed, 0.06],
		&"dash_charges": [_dash_charges, 0.0], &"dash_recharge": [_dash_recharge, 0.03], &"dash_length": [_dash_length, 0.06],
		&"dash_ram": [_dash_ram, 0.5], &"dash_landing": [_dash_landing, 0.5],
		&"fist_damage": [_fist_damage, 0.5], &"fist_pace": [_fist_pace, 0.25],
		&"wall_slam": [_wall_slam, 1.0], &"third_damage": [_third_damage, 0.5], &"third_push": [_third_push, 0.5], &"third_pause": [_third_pause, 0.03],
		&"strike_damage": [_strike_damage, 0.5], &"strike_rested": [_strike_rested, 0.5], &"strike_ring": [_strike_ring, 0.5],
		&"strike_every": [_strike_every, 0.04], &"strike_push": [_strike_push, 0.5],
		&"crit_chance": [_crit_chance, 0.5], &"crit_weakened": [_crit_weakened, 0.5],
		&"recharge": [_recharge, 0.005], &"recharge_row": [_recharge_row, 0.005], &"swing_cut": [_swing_cut, 0.02],
		&"psychosis_fist": [_at_psychosis.bind(_fist_damage), 0.5], &"psychosis_reach": [_at_psychosis.bind(_fist_reach), 0.05],
		&"psychosis_taken": [_at_psychosis.bind(_damage_taken), 0.5], &"psychosis_crit": [_at_psychosis.bind(_crit_chance), 0.5],
		&"psychosis_weakened": [_at_psychosis.bind(_fist_on_weakened), 0.5],
		&"breakdown_fist": [_in_breakdown.bind(_fist_damage), 0.5], &"breakdown_taken": [_in_breakdown.bind(_damage_taken), 0.5],
	}


# --- the hero's cards ------------------------------------------------------------------------------------------------

## The numbers of the lines said, in their order: the ones of the row that have a line now.
func _said_of(lines: PackedStringArray, says: Array[StringName]) -> Dictionary[StringName, String]:
	var out: Dictionary[StringName, String] = {}
	var build := NUMBERS.Build.new({}, _drum())
	for id in says:
		var round_it := NUMBERS.line(id, build, "{n}").split("{n}")
		for line in lines:
			if line.trim_suffix(Strings.of(NOW_THEN.CAP_TEXT).get_slice("{line}", 1)).ends_with(round_it[1]) and line.begins_with(round_it[0]):
				out[id] = line
	return out


## The cards whose numbers are the hero's own, each number on the hero himself; one that neither this test nor ELSEWHERE's
## measures is a promise nobody checks.
func test_the_number_said_is_the_hero_s_once_taken() -> bool:
	_rig = Rig.new(self, &"wave", [])
	var measures := _measures()
	var seen: Dictionary[StringName, bool] = {}
	for id in StyleCards.all_ids():
		if StyleCards.row(id).get("shelved", false):
			continue
		for level in _levels(id):
			var said := _said_of(_offered(id, level), StyleCards.says(id))
			_take(id, level)
			await physics_frames(2)
			for number in said:
				seen[number] = true
				if not measures.has(number):
					check(ELSEWHERE.has(number), "%s: `%s` «%s» is measured by some test" % [id, number, said[number]])
					continue
				var real: float = await (measures[number][0] as Callable).call()
				check_near(_then(said[number]), real, "%s at %d: «%s»" % [id, level, said[number]], (measures[number][1] as float) + 0.001)
	for number: StringName in measures.keys() + ELSEWHERE.keys():
		check(seen.has(number), "control: some card says `%s`" % number)
	return true


## Number `id` as the hero's build has it now, nothing supposed.
func _now(id: StringName) -> float:
	return NUMBERS.row(id).count.call(NUMBERS.Build.new(_rig.run.upgrades, _drum()))


## Every card, on every chamber: the number a line comes to is the count of the build with the card in it.
func test_every_line_comes_to_the_build_taken() -> bool:
	_rig = Rig.new(self, ModuleDb.NONE, [])
	for id in StyleCards.all_ids():
		for chamber in ModuleDb.start_chambers():
			for level in _levels(id):
				_rig.hold(chamber, [])
				var lines := _offered(id, level)
				_take(id, level)
				check(lines.size() <= NOW_THEN.MOST, "%s: %d lines" % [id, lines.size()])
				var said := _said_of(lines, StyleCards.says(id))
				check_eq(said.size(), lines.size(), "%s at %d on %s: each line is a number of its row: %s" % [id, level, chamber, lines])
				for number in said:
					check_near(_then(said[number]), _now(number), "%s at %d on %s: «%s»" % [id, level, chamber, said[number]], NUMBERS.row(number).step * 0.51)
	return true


func test_a_row_names_numbers_there_are() -> bool:
	var says: Dictionary[StringName, Array] = {}
	for id in StyleCards.all_ids():
		says[id] = StyleCards.says(id)
	for id in ModuleDb.module_ids():
		says[id] = ModuleDb.get_def(id).says
	for id in says:
		for number: StringName in says[id]:
			check(NUMBERS.row(number) != null, "%s: `%s`" % [id, number])
			check(not Strings.word(Strings.key_of(NUMBERS.TEXTS, number)).is_empty(), "%s: the words of `%s`" % [id, number])
	return true


## What a level up says «now» is what the level held gives, not the hero's own.
func test_a_level_up_starts_from_the_level_held() -> bool:
	_rig = Rig.new(self, &"wave", [])
	_take(&"serum", 1)
	var held := _max_hp()
	var line := _offered(&"serum", 2)[0]
	_take(&"serum", 2)
	check(_max_hp() > held, "control: it grows")
	check(line.contains("%d%s%d" % [roundi(held), ARROW, roundi(_max_hp())]), "«%s»" % line)
	return true


## A rise the card's text writes itself, with the hero's very numbers, has no line under it; it has one as they part.
func test_a_rise_is_not_said_twice() -> bool:
	_rig = Rig.new(self, &"wave", [])
	check_eq(_offered(&"keen_eye", 1).size(), 1, "new: what he has now and what he will")
	check(_offered(&"keen_eye", 2).is_empty(), "a rise: «%s» says it" % Upgrades.line(&"keen_eye", 2, 1))
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.ADD, 0.05)
	check_eq(_offered(&"keen_eye", 2).size(), 1, "a chance from elsewhere: his own is another")
	return true


func test_a_number_at_its_limit_says_so() -> bool:
	_rig = Rig.new(self, &"wave", [])
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.ADD, 1.0)
	var line := _offered(&"keen_eye", 1)[0]
	check(line.contains("это предел") and not line.contains(ARROW), "«%s»" % line)
	check_near(_then(line), _crit_chance(), "the limit itself", 0.5)
	return true


## A question only: the hero and his knobs are as they were, and nobody hears of a change.
func test_asking_changes_nothing() -> bool:
	_rig = Rig.new(self, &"wave", [])
	_take(&"serum", 1)
	var heard: Array[StringName] = []
	var hear := func(key: StringName, _value: float) -> void: heard.append(key)
	var before := [_max_hp(), Fists.blow(), Crit.chance(), _drum().has_overclocked()]
	Tuning.value_changed.connect(hear)
	for id in StyleCards.all_ids():
		NOW_THEN.taken(id, _rig.run, _drum())
		NOW_THEN.given_up(id, _rig.run, _drum())
	Tuning.value_changed.disconnect(hear)
	check_eq(heard, [] as Array[StringName], "nobody told")
	check_eq([_max_hp(), Fists.blow(), Crit.chance(), _drum().has_overclocked()], before, "as it was")
	return true


func test_giving_a_card_up_says_what_is_left() -> bool:
	_rig = Rig.new(self, &"wave", [])
	_take(&"serum", 2)
	_take(&"hammer", 1)
	var with_it := _max_hp()
	var line := NOW_THEN.given_up(&"serum", _rig.run, _drum())
	check_eq(NOW_THEN.given_up(&"hammer", _rig.run, _drum()), "", "a blow of the card's own has nothing left")
	_rig.run.upgrades.erase(&"serum")
	Upgrades.apply(_rig.run.upgrades)
	check(line.contains("%d%s%d" % [roundi(with_it), ARROW, roundi(_max_hp())]), "«%s»" % line)
	return true


# --- the chambers' own passives and the trophies ---------------------------------------------------------------------

## What `chamber`'s shot does to one it goes through first, hardest.
func _hardest(chamber: StringName) -> float:
	var out := 0.0
	for hit in await _blows(Vector3(0.0, 0.0, -4.0), func() -> void:
			_rig.fire(chamber)
			await _rig.wait(0.7)):
		out = maxf(out, hit.amount)
	return out


func test_a_passive_s_number_is_the_shot_s_with_it() -> bool:
	_rig = Rig.new(self, ModuleDb.NONE, [])
	for id in ModuleDb.own_passives():
		var def := ModuleDb.get_def(id)
		for level: int in [1, 2, 3] if not def.says.is_empty() else []:
			var before: Array[StringName] = [Drum.EMPTY]  # Room for it.
			if level > 1:
				before = [id]
			_rig.hold(def.chamber, before, level - 1)
			_rig.run.upgrades = {}
			var lines := NOW_THEN.module(id, _rig.run, _drum()).split("\n", false)
			var said := _said_of(lines, def.says)
			_rig.hold(def.chamber, [id], level)
			check((level > 1 or not said.is_empty()) and said.size() == lines.size(), "%s at %d: %s" % [id, level, lines])
			for number in said:
				check_near(_then(said[number]), _now(number), "%s at %d: «%s»" % [id, level, said[number]], NUMBERS.row(number).step * 0.51)
			if said.has(&"chamber_damage"):
				check_near(_then(said[&"chamber_damage"]), await _hardest(def.chamber), "%s at %d on a body: «%s»" % [id, level, said[&"chamber_damage"]], 0.5)
	return true


## A card of the shot's strength beside a passive that gives the beam blows of its own.
func test_a_card_counts_the_shot_as_its_passives_turn_it() -> bool:
	_rig = Rig.new(self, ModuleDb.NONE, [])
	for passives: Array[StringName] in [[&"rail_hold"] as Array[StringName], [&"rail_hold", &"rail_prey"] as Array[StringName]]:
		_rig.hold(&"rail", passives)
		var line := _offered(&"caliber", 1)[0]
		_take(&"caliber", 1)
		check_near(_then(line), await _hardest(&"rail"), "%s: «%s»" % [passives, line], 0.5)
		await _rig.wait(1.0)  # The beam that stands gone: it leaves none of the next ones weakened.
	return true


func test_the_loop_s_trophy_says_the_chance() -> bool:
	_rig = Rig.new(self, &"wave", [])
	var line := NOW_THEN.module(Trophies.THERMO_LOOP, _rig.run, _drum())
	_rig.rig.drum.take_trophy(Trophies.THERMO_LOOP)
	await physics_frames(2)
	check_near(_then(line), _crit_chance(), "«%s»" % line, 0.5)
	return true
