## Acceptance, rules §8яяг (docs/tasks/129_chamber_build.md, «Каморы»): the chambers' own passives in the played run, each
## taken by a choice, worked by the player's keys, at its three levels: what its card promises is what an enemy takes, what
## comes back of the recharge or how long it lasts. Here the cards of all and the passives of «Стриж» and «Керогаз»; the
## other chambers' - test_qa_chamber_perks_shots.
extends "res://tests/qa/qa_chamber.gd"

const ARSON := preload("res://drum/effects/arson.gd")
const LINES := preload("res://drum/module_lines.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
## §8яяг: the chambers' own numbers a passive's are counted from.
const LANE := 30.0
const CANISTER := 25.0
## The canister down; the flight done.
const LANDED := 0.6
const FLOWN := 0.5

## What a card says at levels 1, 2, 3 beside its chamber alone (docs/tasks/129_chamber_build.md, the tables).
const CARDS: Dictionary[StringName, Array] = {
	&"lunge_wide": ["3 м, взрыв 2,5 → 3,75 м", "3,24 м, взрыв 2,5 → 4,05 м", "3,5 м, взрыв 2,5 → 4,38 м"],
	&"lunge_ticket": ["Успеть за 0,5 с. Обратная полоса: 100% урона", "полоса: 115% урона", "полоса: 130% урона"],
	&"lunge_fists": ["Ударов: 3, урон +50%. Успеть за 3 с", "+65%", "+80%"],
	&"lunge_refund": ["40%. Если полёт задел босса, 12%", "48%. Если полёт задел босса, 16%", "56%. Если полёт задел босса, 20%"],
	&"lunge_after": ["50% урона полосы", "65% урона полосы", "80% урона полосы"],
	&"arson_wide": ["1,6 → 2,16 м", "1,6 → 2,32 м", "1,6 → 2,48 м"],
	&"arson_follow": ["Дольше на 0,5 с, ползёт 4 м/с", "Дольше на 1 с, ползёт 4 м/с", "Дольше на 1,5 с, ползёт 4 м/с"],
	&"arson_slow": ["на 40%, огонь сильнее на 15%", "на 45%, огонь сильнее на 25%", "на 50%, огонь сильнее на 35%"],
	&"arson_trail": ["8 урона рывком, полоса горит 3 с", "12 урона рывком, полоса горит 3,6 с", "16 урона рывком, полоса горит 4,2 с"],
	&"arson_two": ["на 20%", "на 40%", "на 60%"],
	&"harpoon_drag": ["Сбитым 24 и отброс. Боссу 18", "Сбитым 32 и отброс. Боссу 24", "Сбитым 40 и отброс. Боссу 30"],
	&"harpoon_weak": ["+25% урона, 4 с", "+30% урона, 4 с", "+35% урона, 4 с"],
	&"harpoon_reload": ["3 с. Снимет 70%, раз в 8 с. С босса 0,5 с", "70%, раз в 7 с. С босса 0,65 с", "70%, раз в 6 с. С босса 0,8 с"],
	&"harpoon_sling": ["за 1 с. Зацепленному и сбитым по 25", "по 32", "по 40"],
	&"rail_fan": ["По 28 урона каждый", "По 33 урона каждый", "По 38 урона каждый"],
	&"rail_burn": ["Ожог 6 в секунду", "Ожог 8 в секунду", "Ожог 10 в секунду"],
	&"rail_hold": ["Ударов 4, по 13, за 1 с", "Ударов 4, по 15, за 1 с", "Ударов 4, по 17, за 1 с"],
	&"rail_refund": ["Двое: 1 с, босс: 0,8 с", "Двое: 1,25 с, босс: 1 с", "Двое: 1,5 с, босс: 1,2 с"],
	&"rail_mark": ["+20% урона, 4 с", "+25% урона, 4 с", "+30% урона, 4 с"],
	&"rail_focus": ["+22% за крит, до трёх. Шанс крита +10%", "+27% за крит", "+32% за крит"],
	&"chain_more": ["Врагов +3, урон +16%", "Врагов +4, урон +22%", "Врагов +5, урон +28%"],
	&"chain_back": ["Второй удар: 90% урона", "Второй удар: 105% урона", "Второй удар: 120% урона"],
	&"chain_fists": ["3 с. Соседу 10, одиночке 5", "Соседу 13, одиночке 7", "Соседу 16, одиночке 9"],
	&"chain_force": ["+18% урона за каждый лишний прыжок, до +72%", "+21% урона за каждый лишний прыжок, до +84%", "+24% урона за каждый лишний прыжок, до +96%"],
	&"chain_rod": ["+80% урона, метка на 6 с", "+105% урона, метка на 6 с", "+130% урона, метка на 6 с"],
	&"wave_wide": ["5 → 7 м", "5 → 7,5 м", "5 → 8 м"],
	&"wave_core": ["Ближе 2,5 м: +100% урона", "Ближе 2,5 м: +120% урона", "Ближе 2,5 м: +140% урона"],
	&"wave_pull": ["Оглушение 0,4 с. Боссу ещё 6 урона", "Оглушение 0,6 с. Боссу ещё 9 урона", "Оглушение 0,8 с. Боссу ещё 12 урона"],
	&"wave_slow": ["Замедление 3 с. Элите и боссу ещё 10 урона", "Замедление 3,5 с. Элите и боссу ещё 14 урона", "Замедление 4 с. Элите и боссу ещё 18 урона"],
	&"wave_refund": ["Враг: 0,25 с, босс: 0,9 с. До 1,2 с", "Враг: 0,3 с, босс: 1,05 с. До 1,4 с", "Враг: 0,35 с, босс: 1,2 с. До 1,6 с"],
	&"wave_parry": ["+120% урона", "+150% урона", "+180% урона"],
}


# --- the cards ------------------------------------------------------------------------------

## §8яяг.3, .5: each comes into the drum by the game's own choice; its card has the numbers of the level it gives.
func test_each_is_taken_and_its_card_has_its_numbers() -> bool:
	var chambers: Array[StringName] = [&"lunge", &"arson", &"harpoon", &"rail", &"chain", &"wave"]
	for chamber in chambers:
		await start_main(12900, CALM)
		no_hit_stop()
		await clear_room()
		check(drum.drum.module_ids().has(chamber) or drum.drum.replace_start(maxi(drum.drum.shot_chamber(), 0), chamber), "control: «%s» in the drum" % chamber)
		for id: StringName in CARDS:
			if not String(id).begins_with(String(chamber) + "_"):
				continue
			var layout: Array[StringName] = [chamber, Drum.EMPTY, Drum.EMPTY]
			drum.drum.setup_augments(layout)
			Events.drum_changed.emit()
			for level in LEVELS:
				var says := LINES.augment_line(id, level, drum.drum)
				check(says.contains(str(CARDS[id][level - 1])), "`%s` at level %d says «%s»: «%s»" % [id, level, CARDS[id][level - 1], says])
				check(not says.contains("{"), "`%s`: no number left out: «%s»" % [id, says])
			var rewards := director.services.rewards
			rewards.open_augment_choice([id] as Array[StringName])
			var places := rewards.augment_chambers(id)
			check(not places.is_empty() and rewards.take_augment(id, places[0]), "`%s` is taken" % id)
			check(drum.drum.module_ids().has(id), "`%s` is in the drum" % id)
			await physics_frames(2)
		await finish()
	return true


# --- «Стриж» ---------------------------------------------------------------------------------

func test_the_swift_s_wider_lane_and_blast() -> bool:
	await _run(&"lunge")
	for level: int in [0, 1, 2, 3]:
		var more := 1.0 if level == 0 else 1.0 + _by(level, 0.5, 0.62, 0.75)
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
		check_near(_back(0.0) / drum.cooldown_total(), _by(level, 0.12, 0.16, 0.2), "level %d: a boss" % level, 0.03)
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
		check_near(WorldTime.of(foe), 1.0 if level == 0 else 1.0 - _by(level, 0.4, 0.45, 0.5), "level %d: his pace in it" % level, 0.001)
		check(not elite.is_slowed(), "level %d: an elite is not slowed" % level)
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
		check_near(_first(blows), 0.0 if level == 0 else _by(level, 8.0, 12.0, 16.0), "level %d: the dash's blow" % level, 0.1)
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
