## Acceptance, rules §8яяг (docs/tasks/129_chamber_build.md, «Каморы»): the chambers' own passives in the played run, each
## taken by a choice, worked by the player's keys, at its three levels: what its card promises is what an enemy takes, what
## comes back of the recharge or how long it lasts. Here the cards of all and the passives of «Стриж» and «Керогаз»; the
## other chambers' - test_qa_chamber_perks_shots.
extends "res://tests/qa/qa_chamber.gd"

const ARSON := preload("res://drum/effects/arson.gd")
const LINES := preload("res://drum/module_lines.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const SAID := preload("res://tests/stubs/said.gd")
## §8яяг: the chambers' own numbers a passive's are counted from.
const LANE := 30.0
const CANISTER := 20.0
## The canister down; the flight done.
const LANDED := 0.6
const FLOWN := 0.5

## The numbers a card says at levels 1, 2, 3 beside its chamber alone, in its words' order («Размах»'s: _cards()).
const CARDS: Dictionary[StringName, Array] = {
	&"lunge_ticket": [["0,5", "100"], ["0,5", "115"], ["0,5", "130"]],
	&"lunge_fists": [["50", "3"], ["65", "3"], ["80", "3"]],
	&"lunge_refund": [["40"], ["48"], ["56"]],
	&"lunge_after": [["50"], ["65"], ["80"]],
	&"arson_wide": [["35"], ["45"], ["55"]],
	&"arson_follow": [["0,5"], ["1"], ["1,5"]],
	&"arson_slow": [["20", "15"], ["25", "25"], ["30", "35"]],
	&"arson_trail": [["6"], ["10"], ["13"]],
	&"arson_two": [["20"], ["40", "8"], ["60", "15"]],
	&"harpoon_drag": [["24"], ["32"], ["40"]],
	&"harpoon_weak": [["25", "4"], ["30", "4"], ["35", "4"]],
	&"harpoon_reload": [["0,8"], ["1"], ["1,2"]],
	&"harpoon_sling": [["1", "25"], ["1", "32"], ["1", "40"]],
	&"rail_fan": [["18"], ["21"], ["25"]],
	&"rail_burn": [["4"], ["5"], ["6,5"]],
	&"rail_hold": [["1", "8"], ["1", "10"], ["1", "11"]],
	&"rail_refund": [["1"], ["1,25"], ["1,5"]],
	&"rail_mark": [["20", "4"], ["25", "4"], ["30", "4"]],
	&"rail_focus": [["10", "22"], ["10", "27"], ["10", "32"]],
	&"chain_more": [["3", "16"], ["4", "22"], ["5", "28"]],
	&"chain_back": [["90"], ["105"], ["120"]],
	&"chain_fists": [["9", "3"], ["12", "3"], ["14", "3"]],
	&"chain_force": [["72"], ["84"], ["96"]],
	&"chain_rod": [["80", "6"], ["105", "6"], ["130", "6"]],
	&"wave_wide": [["40"], ["50"], ["60"]],
	&"wave_core": [["2,5", "100"], ["2,5", "120"], ["2,5", "140"]],
	&"wave_pull": [["1,6"], ["1,8"], ["2"]],
	&"wave_slow": [["20", "3"], ["25", "3,5"], ["30", "4"]],
	&"wave_refund": [["0,6", "2,4"], ["0,7", "2,4"], ["0,8", "2,4"]],
	&"wave_parry": [["120"], ["150"], ["180"]],
}


# --- the cards ------------------------------------------------------------------------------

## §8яяг.3, .5: each comes into the drum by the game's own choice; its card has the numbers of the level it gives.
func test_each_is_taken_and_its_card_has_its_numbers() -> bool:
	var chambers: Array[StringName] = [&"lunge", &"arson", &"harpoon", &"rail", &"chain", &"wave"]
	var cards := _cards()
	for chamber in chambers:
		await start_main(12900, CALM)
		no_hit_stop()
		await clear_room()
		check(drum.drum.module_ids().has(chamber) or drum.drum.choose_own(chamber), "control: «%s» in the drum" % chamber)
		for id: StringName in cards:
			if not String(id).begins_with(String(chamber) + "_"):
				continue
			drum.drum.setup_augments(chamber)
			Events.drum_changed.emit()
			for level in LEVELS:
				var says := LINES.augment_line(id, level, drum.drum)
				check_eq(SAID.numbers(says), cards[id][level - 1], "`%s` at level %d: «%s»" % [id, level, says])
				check(not says.contains("{"), "`%s`: no number left out: «%s»" % [id, says])
			var rewards := director.services.rewards
			rewards.open_augment_choice([id] as Array[StringName])
			var places := rewards.augment_chambers(id)
			check(not places.is_empty() and rewards.take_augment(id, places[0]), "`%s` is taken" % id)
			check(drum.drum.module_ids().has(id), "`%s` is in the drum" % id)
			await physics_frames(2)
		await finish()
	return true


## CARDS and «Размах»'s card: its knob's percents.
static func _cards() -> Dictionary[StringName, Array]:
	var out := CARDS.duplicate()
	out[&"lunge_wide"] = LEVELS.map(func(level: int) -> Array: return [str(roundi(_wider(level) * 100.0))])
	return out


## The share «Размах» widens by at `level`, by its knob.
static func _wider(level: int) -> float:
	var passive := PassiveEffect.of(&"lunge_wide")
	passive.supposed = level
	return passive.tune(&"lunge_wide/more")


# --- «Стриж» ---------------------------------------------------------------------------------

func test_the_swift_s_wider_lane_and_blast() -> bool:
	await _run(&"lunge")
	for level: int in [0, 1, 2, 3]:
		var more := 1.0 if level == 0 else 1.0 + _wider(level)
		await _anew(&"lunge", &"lunge_wide", level, [Vector3(4.0, 0.0, more - 0.08), Vector3(3.0, 0.0, -more - 0.08)])
		await _fire(FLOWN)
		check_near(_lost(_stood[0]), LANE, "level %d: struck within the lane's half, %.2f m" % [level, more], 0.1)
		check_near(_lost(_stood[1]), 0.0, "level %d: whole a hand past it" % level)
		var blast := 2.5 * more
		await _anew(&"lunge", &"lunge_wide", level, [Vector3(9.0, 0.0, blast - 0.1), Vector3(9.0, 0.0, -blast - 0.6)])
		await _fire(FLOWN)
		check_near(player.global_position.x, HERO.x + 9.0, "control: he landed 9 m on", 0.3)
		check(_lost(_stood[0]) > 0.0, "level %d: the blast reaches %.2f m" % [level, blast])
		check_near(_lost(_stood[1]), 0.0, "level %d: no farther" % level)
	await finish()
	return true


func test_the_dash_after_the_flight() -> bool:
	await _run(&"lunge")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"lunge", &"lunge_after", level, [Vector3(0.0, 0.0, 5.0)])
		await _fire(1.0)
		for time in 2:
			var share := 0.0 if level == 0 or time > 0 else _by(level, 0.5, 0.65, 0.8)
			check_near(await _dash_through(_stood[0]), LANE * share, "level %d, dash %d after the flight" % [level, time + 1], 0.1)
	await finish()
	return true


func test_the_fists_after_the_flight() -> bool:
	await _run(&"lunge")
	var plain: Array[float] = []
	for level: int in [0, 1, 2, 3]:
		await _anew(&"lunge", &"lunge_fists", level, [Vector3(1.2, 0.0, 4.0)])
		await _fire(FLOWN)
		var took: Array[float] = []
		for blow in 5:
			# The first at nobody: a miss spends none.
			took.append(await _punch(_stood[0], blow == 0))
		if level == 0:
			plain = took
			check(plain.slice(1).all(func(each: float) -> bool: return each > 0.0), "control: four blows land: %s" % [plain])
			continue
		check_near(took[0], 0.0, "control: a miss")
		for blow in range(1, 5):
			var more := _by(level, 1.5, 1.65, 1.8) if blow <= 3 else 1.0
			check_near(took[blow] / maxf(plain[blow], 0.01), more, "level %d: blow %d" % [level, blow], 0.02)
	await finish()
	return true


func test_the_flight_s_kill_gives_the_recharge_back() -> bool:
	await _run(&"lunge")
	for level in LEVELS:
		await _anew(&"lunge", &"lunge_refund", level, [Vector3(4.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0)])
		await _fire(FLOWN)
		check_near(_back(0.0), 0.0, "level %d: a blow gives nothing" % level, 0.05)
		await _anew(&"lunge", &"lunge_refund", level, [Vector3(3.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0)])
		_bag(_stood[0], 20.0)
		_bag(_stood[1], 20.0)
		await _fire(FLOWN)
		check_near(_back(0.0) / drum.cooldown_total(), _by(level, 0.4, 0.48, 0.56), "level %d: two killed, paid once" % level, 0.03)
	for level in LEVELS:
		await _anew(&"lunge", &"lunge_refund", level, [])
		await _boss(4.0)
		await _charged()
		await _fire(FLOWN)
		check(_lost(_stood[0]) > 0.0, "control: the flight struck her")
		check_near(_back(0.0), 0.0, "level %d: a boss struck, as anyone, gives nothing" % level, 0.05)
	await finish()
	return true


func test_the_way_back() -> bool:
	await _run(&"lunge")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"lunge", &"lunge_ticket", level, [Vector3(4.0, 0.0, 0.5)])
		await _fire(0.35)
		_stood[0].clear_knockback()
		_stood[0].global_position = HERO + Vector3(4.0, 0.0, 0.5)
		var there := _lost(_stood[0])
		await tap(&"drum_fire")
		await game_seconds(FLOWN)
		check_near(there, LANE, "level %d: there" % level, 0.1)
		check_near(_lost(_stood[0]) - there, 0.0 if level == 0 else LANE * _by(level, 1.0, 1.15, 1.3), "level %d: and back" % level, 0.1)
		check_near(player.global_position.x, HERO.x + (9.0 if level == 0 else 0.0), "level %d: where he stands" % level, 0.4)
	await finish()
	return true


# --- «Керогаз» --------------------------------------------------------------------------------

func _pools() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in main.find_children("*", "Node3D", true, false):
		if node is ARSON.FireZone and not node.is_queued_for_deletion():
			out.append(node as Node3D)
	return out


## A canister thrown, its pool down.
func _pool() -> Node3D:
	await _fire(LANDED)
	var pools := _pools()
	check(not pools.is_empty(), "control: the pool lies")
	return pools[0] if not pools.is_empty() else null


static func _at(pool: Node3D) -> Vector3:
	return flat((pool as ARSON.FireZone).origin)


func test_the_wider_pool() -> bool:
	await _run(&"arson")
	for level: int in [0, 1, 2, 3]:
		var radius := 1.6 if level == 0 else 1.6 * (1.0 + _by(level, 0.35, 0.45, 0.55))
		await _anew(&"arson", &"arson_wide", level, [Vector3(0.0, 0.0, 6.0), Vector3(1.0, 0.0, 6.0)])
		var pool := await _pool()
		if pool == null:
			continue
		_stood[0].global_position = _at(pool) + Vector3(0.0, 0.0, radius - 0.07)
		_stood[1].global_position = _at(pool) + Vector3(0.0, 0.0, -radius - 0.07)
		await game_seconds(0.6)
		check(_lost(_stood[0]) > 0.0, "level %d: %.2f m from its middle he burns" % [level, radius - 0.07])
		check_near(_lost(_stood[1]), 0.0, "level %d: %.2f m from it he does not" % [level, radius + 0.07])
	await finish()
	return true


## The hero 6 m aside of the pool, one at his feet: only a pool that creeps after him burns that one.
func test_the_pool_that_creeps() -> bool:
	await _run(&"arson")
	var alone := 0.0
	for level: int in [0, 1, 2, 3]:
		await _anew(&"arson", &"arson_follow", level, [Vector3(0.0, 0.0, 6.0)])
		var pool := await _pool()
		if pool == null:
			continue
		var down := clock.now
		place_player(_at(pool) + Vector3(0.0, 0.0, 5.0))
		_stood[0].global_position = flat(player.global_position) + Vector3(0.5, 0.0, 0.0)
		while not _pools().is_empty() and clock.now < down + 9.0:
			await physics_frames(1)
		var lasted := clock.now - down
		if level == 0:
			alone = lasted
			check(alone > 3.5 and alone < 4.1, "without it 4 s: %.2f" % alone)
			check_near(_lost(_stood[0]), 0.0, "and nobody burns 5 m aside")
			continue
		check_near(lasted - alone, _by(level, 0.5, 1.0, 1.5), "level %d: burns longer" % level, 0.1)
		check(_lost(_stood[0]) > 0.0, "level %d: it came and burns" % level)
	await finish()
	return true


func test_the_mire() -> bool:
	await _run(&"arson")
	var plain := 0.0
	for level: int in [0, 1, 2, 3]:
		await _anew(&"arson", &"arson_slow", level, [Vector3(0.0, 0.0, 6.0)])
		var elite := spawn(&"creep", HERO + Vector3(1.0, 0.0, 6.0), false, true)
		_stood.append(elite)
		await _all_up()
		var pool := await _pool()
		if pool == null:
			continue
		var foe := _stood[0]
		foe.global_position = _at(pool)
		elite.global_position = _at(pool) + Vector3(0.8, 0.0, 0.0)
		await game_seconds(1.0)
		check_near(WorldTime.of(foe), 1.0 if level == 0 else 1.0 - _by(level, 0.2, 0.25, 0.3), "level %d: his pace in it" % level, 0.001)
		check_near(WorldTime.of(elite), WorldTime.of(foe), "level %d: an elite's as his" % level, 0.001)
		foe.global_position = _at(pool) + Vector3(0.0, 0.0, 3.5)
		var left := _lost(foe)
		await game_seconds(0.3)
		check_near(WorldTime.of(foe), 1.0, "level %d: out of it at once he is himself" % level, 0.001)
		await game_seconds(4.0)
		var after := _lost(foe) - left
		if level == 0:
			plain = after
			check(plain > 0.0, "control: he burns on: %.1f" % plain)
			continue
		check_near(after / maxf(plain, 0.01), 1.0 + _by(level, 0.15, 0.25, 0.35), "level %d: the fire on him is stronger" % level, 0.02)
	await finish()
	return true


## A dash through one 1.5 m ahead: nothing with no pool, a blow and fire while one burns 5 m away.
func test_the_dash_through_them_while_a_pool_burns() -> bool:
	await _run(&"arson")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"arson", &"arson_trail", level, [Vector3(0.0, 0.0, 6.0)])
		check_near(await _dash_through(_stood[0]), 0.0, "level %d: no pool, no blow" % level)
		place_player(HERO)
		aim(Vector3.RIGHT)
		_stood[0].global_position = HERO + Vector3(0.0, 0.0, 6.0)
		if await _pool() == null:
			continue
		var from := enemy_hits.size()
		await _dash_through(_stood[0])
		var blows := _blows(_stood[0], &"arson_trail", from)
		check_near(_first(blows), 0.0 if level == 0 else _by(level, 6.0, 10.0, 13.0), "level %d: the dash's blow" % level, 0.1)
		check_eq(blows.size(), mini(level, 1), "level %d: once a dash" % level)
		check_eq(ARSON.burns(_stood[0], &"arson"), level > 0, "level %d: he burns" % level)
	await finish()
	return true


func test_the_strip_behind_the_dash() -> bool:
	await _run(&"arson")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"arson", &"arson_trail", level, [Vector3(0.0, 0.0, 6.0)])
		var pool := await _pool()
		if pool == null:
			continue
		var from := _at(pool)
		place_player(from)
		player.give_dash_charges(1)
		await physics_frames(3)
		hold(&"move_right")
		await tap(&"dash")
		release(&"move_right")
		var laid := clock.now
		while _spots().is_empty() and clock.now < laid + 1.0:
			await physics_frames(1)
		laid = clock.now
		check_eq(_spots().size(), 0 if level == 0 else 1, "level %d: the strips" % level)
		if level == 0:
			continue
		_stood[0].global_position = flat(player.global_position)
		await game_seconds(0.6)
		check(ARSON.burns(_stood[0], &"arson"), "level %d: one where the dash ended burns" % level)
		while not _spots().is_empty() and clock.now < laid + 8.0:
			await physics_frames(1)
		check_near(clock.now - laid, _by(level, 3.0, 3.6, 4.2), "level %d: it burns" % level, 0.06)
	await finish()
	return true


func _spots() -> Array[Node]:
	return main.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is SPOT and not node.is_queued_for_deletion())


func test_the_two_canisters() -> bool:
	await _run(&"arson")
	await _anew(&"arson", &"arson_two", 0, [Vector3(0.0, 0.0, 6.0)])
	var pool := await _pool()
	if pool == null:
		await finish()
		return true
	var at := _at(pool) - HERO
	var plain := 0.0
	for level: int in [0, 1, 2, 3]:
		await _anew(&"arson", &"arson_two", level, [at])
		var from := enemy_hits.size()
		await _fire(LANDED)
		var more := 1.0 if level == 0 else 1.0 + _by(level, 0.2, 0.4, 0.6)
		check_near(_first(_blows(_stood[0], &"arson", from)), CANISTER * more, "level %d: the canister's hit" % level, 0.1)
		var pools := _pools()
		check_eq(pools.size(), 1 if level == 0 else 2, "level %d: the pools" % level)
		if pools.size() == 2:
			check_near(_at(pools[0]).distance_to(_at(pools[1])), 3.2, "level %d: edge to edge" % level, 0.1)
		_stood[0].global_position = HERO + Vector3(0.0, 0.0, -6.0)
		var left := _lost(_stood[0])
		await game_seconds(4.3)
		var after := _lost(_stood[0]) - left
		if level == 0:
			plain = after
			check(plain > 0.0, "control: he burns on: %.1f" % plain)
			continue
		check_near(after / maxf(plain, 0.01), 1.0 + _by(level, 0.0, 0.08, 0.15), "level %d: the fire on him" % level, 0.02)
	await finish()
	return true
