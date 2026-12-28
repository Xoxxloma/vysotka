## Acceptance, rules §8яяг (docs/tasks/129_chamber_build.md, «Каморы»): thirty-one of the chambers' own passives in the
## played run, each taken by a choice, worked by the player's keys, at its three levels: what its card promises is what an
## enemy takes, what comes back of the recharge or how long it lasts.
extends "res://tests/qa/qa_base.gd"

const ARSON := preload("res://drum/effects/arson.gd")
const LINES := preload("res://drum/module_lines.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const BOSS := preload("res://enemies/boss.tscn")
## Nobody hurts the hero, nobody comes of himself, no crit of the fists by chance.
const CALM := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	&"crit/chance": 0.0, &"player/max_hp": 100000.0, &"boss/chair_damage": 0.0,
}
const HERO := Vector3(-3.0, 0.0, 0.75)
const TOUGH := 100000.0
const LEVELS: Array[int] = [1, 2, 3]
## §8яяг: the chambers' own numbers a passive's are counted from.
const LANE := 30.0
const BOLT := 25.0
const BEAM := 40.0
const WAVE := 25.0
const CANISTER := 25.0
## The hook, its bite and its catch by the hero; the canister down.
const PULLED := 1.0
const LANDED := 0.6
const FLOWN := 0.5
## A blow of the fists and what is left of its swing.
const BLOW := 0.45

## What a card says at levels 1, 2, 3 beside its chamber alone (docs/tasks/129_chamber_build.md, the tables).
const CARDS: Dictionary[StringName, Array] = {
	&"lunge_wide": ["3 м, взрыв 2,5 → 3,75 м", "3,24 м, взрыв 2,5 → 4,05 м", "3,5 м, взрыв 2,5 → 4,38 м"],
	&"lunge_ticket": ["Успеть за 0,5 с. Обратная полоса: 100% урона", "полоса: 115% урона", "полоса: 130% урона"],
	&"lunge_fists": ["Ударов: 3, урон +50%. Успеть за 3 с", "+65%", "+80%"],
	&"lunge_refund": ["40%. Если полёт задел босса, 12%", "48%. Если полёт задел босса, 16%", "56%. Если полёт задел босса, 20%"],
	&"lunge_after": ["50% урона полосы", "65% урона полосы", "80% урона полосы"],
	&"arson_wide": ["2 → 2,7 м", "2 → 2,9 м", "2 → 3,1 м"],
	&"arson_follow": ["Дольше на 0,5 с, ползёт 4 м/с", "Дольше на 1 с, ползёт 4 м/с", "Дольше на 1,5 с, ползёт 4 м/с"],
	&"arson_slow": ["на 40%, огонь сильнее на 15%", "на 45%, огонь сильнее на 25%", "на 50%, огонь сильнее на 35%"],
	&"arson_trail": ["8 урона рывком, полоса горит 3 с", "12 урона рывком, полоса горит 3,6 с", "16 урона рывком, полоса горит 4,2 с"],
	&"arson_two": ["на 20%", "на 40%", "на 60%"],
	&"harpoon_drag": ["Сбитым 24 и отброс. Боссу 18", "Сбитым 32 и отброс. Боссу 24", "Сбитым 40 и отброс. Боссу 30"],
	&"harpoon_weak": ["+25% урона, 4 с", "+30% урона, 4 с", "+35% урона, 4 с"],
	&"harpoon_reload": ["3 с. Снимет 70%, раз в 8 с. С босса 0,5 с", "70%, раз в 7 с. С босса 0,65 с", "70%, раз в 6 с. С босса 0,8 с"],
	&"harpoon_sling": ["за 1,5 с. Зацепленному и сбитым по 25", "по 35", "по 45"],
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

## Those standing in the grey room now.
var _stood: Array[Enemy] = []


# --- the scene ------------------------------------------------------------------------------

## The run of `chamber` in the grey room, its waves away.
func _run(chamber: StringName, knobs: Dictionary = {}) -> void:
	await start_main(12900, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await open_room()
	if not drum.drum.module_ids().has(chamber):
		check(drum.drum.replace_start(maxi(drum.drum.shot_chamber(), 0), chamber), "control: «%s» in the drum" % chamber)
	Events.drum_changed.emit()
	_stood = []


## `chamber` with `id` at `level` beside it (0: alone), charged; the hero at his place, those `at` metres off him anew.
func _anew(chamber: StringName, id: StringName, level: int, at: Array[Vector3]) -> void:
	# Alone first: what the last scene left in the passive goes with it.
	drum.drum.setup_augments([chamber] as Array[StringName])
	Events.drum_changed.emit()
	if level > 0:
		drum.drum.setup_augments([chamber, id] as Array[StringName])
	while level > 0 and drum.drum.level_of(id) < level:
		if not drum.drum.raise_level(id, level):
			break
	check(level == 0 or drum.drum.level_of(id) == level, "control: `%s` at level %d" % [id, level])
	Events.drum_changed.emit()
	effects.reset_history()
	release_all()
	await game_seconds(0.6)
	place_player(HERO)
	aim(Vector3.RIGHT)
	var old := _stood
	_stood = []
	for each in at:
		_stood.append(_bag(spawn(&"creep", HERO + each)))
	for enemy in old:
		if is_instance_valid(enemy):
			enemy.free()
	await _charged()
	await _all_up()


func _bag(enemy: Enemy, hp: float = TOUGH) -> Enemy:
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _all_up() -> void:
	var until := clock.now + 3.0
	while clock.now < until and _stood.any(func(enemy: Enemy) -> bool: return not enemy.is_active()):
		await physics_frames(1)
	check(_stood.all(func(enemy: Enemy) -> bool: return enemy.is_active()), "control: all are up")


func _charged() -> void:
	drum.advance(drum.cooldown_left() + 0.01)
	await physics_frames(2)
	check(drum.is_ready(), "control: the drum is charged")


## The real boss of tier 1 `ahead` m before the hero, in the place of all others, past her entrance.
func _boss(ahead: float) -> Boss:
	var boss := BOSS.instantiate() as Boss
	boss.setup(null, arena.nav)
	boss.position = HERO + Vector3(ahead, 0.0, 0.0)
	waves.add_child(boss)
	waves.track(boss)
	for enemy in _stood:
		if is_instance_valid(enemy):
			enemy.free()
	_stood = [boss]
	var until := clock.now + 6.0
	while clock.now < until and (not boss.is_active() or boss.is_glitching()):
		await physics_frames(1)
	check(boss.is_active(), "control: she is up")
	boss.health.set_max_hp(TOUGH)
	boss.health.reset()
	boss.global_position = HERO + Vector3(ahead, 0.0, 0.0)
	return boss


func _fire(sec: float) -> void:
	var before := fired.size()
	await tap(&"drum_fire")
	check_eq(fired.size(), before + 1, "control: F fires")
	await game_seconds(sec)


static func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## The amounts of the blows tagged `tag` on `enemy` since hit `from`.
func _blows(enemy: Enemy, tag: StringName, from: int = 0) -> Array[float]:
	var out: Array[float] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == tag:
			out.append(hit["amount"] as float)
	return out


func _first(blows: Array[float]) -> float:
	return blows[0] if not blows.is_empty() else 0.0


## The seconds of the recharge a shot had back `sec` after it, past those that ran.
func _back(sec: float) -> float:
	var at := fired_at[-1] if not fired_at.is_empty() else clock.now
	return drum.cooldown_total() - drum.cooldown_left() - (clock.now - at) if sec >= 0.0 else 0.0


static func _by(level: int, one: float, two: float, three: float) -> float:
	return [one, two, three][level - 1] as float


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


## What `enemy`, 1.5 m ahead of the hero, loses to a dash through him by the keys.
func _dash_through(enemy: Enemy) -> float:
	place_player(HERO)
	enemy.clear_knockback()
	enemy.global_position = HERO + Vector3(1.5, 0.0, 0.2)
	player.give_dash_charges(1)
	await physics_frames(2)
	var before := _lost(enemy)
	hold(&"move_right")
	await tap(&"dash")
	await game_seconds(0.5)
	release(&"move_right")
	check(player.global_position.x > HERO.x + 1.5, "control: he dashed through: %.1f m" % (player.global_position.x - HERO.x))
	await game_seconds(1.0)
	return _lost(enemy) - before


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


func _punch(enemy: Enemy, miss: bool = false) -> float:
	enemy.clear_knockback()
	enemy.global_position = player.global_position + (Vector3(0.0, 0.0, 6.0) if miss else Vector3(1.2, 0.0, 0.0))
	await physics_frames(2)
	var before := _lost(enemy)
	await tap(&"punch")
	await game_seconds(BLOW)
	return _lost(enemy) - before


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
		var radius := 2.0 if level == 0 else 2.0 * (1.0 + _by(level, 0.35, 0.45, 0.55))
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
			check_near(_at(pools[0]).distance_to(_at(pools[1])), 4.0, "level %d: edge to edge" % level, 0.1)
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


# --- «Гарпун» ----------------------------------------------------------------------------------

func test_the_trawl() -> bool:
	await _run(&"harpoon")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"harpoon", &"harpoon_drag", level, [Vector3(3.5, 0.0, 0.1), Vector3(5.5, 0.0, -0.1), Vector3(8.0, 0.0, 0.0)])
		var from := enemy_hits.size()
		await _fire(PULLED)
		var brought := _stood[0 if level == 0 else 2]
		check(flat_distance(brought.global_position, player.global_position) < 3.0, "level %d: the %s one is brought" % [level, "first" if level == 0 else "farthest"])
		for passed: Enemy in [_stood[0], _stood[1]]:
			var knocked := _blows(passed, &"harpoon_drag", from)
			check_eq(knocked.size(), 0 if level == 0 else 1, "level %d: knocked aside once" % level)
			if level > 0:
				check_near(_first(knocked), _by(level, 24.0, 32.0, 40.0), "level %d: the knock" % level, 0.1)
	for level in LEVELS:
		await _anew(&"harpoon", &"harpoon_drag", level, [])
		var boss := await _boss(7.0)
		await _charged()
		var from := enemy_hits.size()
		await _fire(PULLED)
		check_near(_first(_blows(boss, &"harpoon_drag", from)), _by(level, 18.0, 24.0, 30.0), "level %d: he slams into a boss" % level, 0.1)
		check(flat_distance(boss.global_position, player.global_position) < 3.5, "level %d: he flew to her" % level)
	await finish()
	return true


func test_the_winged_one() -> bool:
	await _run(&"harpoon")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"harpoon", &"harpoon_weak", level, [Vector3(5.0, 0.0, 0.0)])
		await _fire(PULLED)
		var more := 1.0 if level == 0 else 1.0 + _by(level, 0.25, 0.3, 0.35)
		check_near(_struck_for(_stood[0], 100.0), 100.0 * more, "level %d: a blow of 100 on the hooked one" % level, 0.1)
		await game_seconds(3.6)
		check_near(_struck_for(_stood[0], 100.0), 100.0, "level %d: over in 4 s" % level, 0.1)
	await finish()
	return true


## What a blow of `amount` takes of `enemy`.
func _struck_for(enemy: Enemy, amount: float) -> float:
	var before := _lost(enemy)
	enemy.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, player))
	return _lost(enemy) - before


func test_the_catch() -> bool:
	await _run(&"harpoon")
	for level in LEVELS:
		await _anew(&"harpoon", &"harpoon_reload", level, [Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 7.0)])
		await _fire(PULLED)
		check_near(_back(0.0), 0.0, "level %d: the hook alone gives nothing" % level, 0.03)
		var total := drum.cooldown_total()
		var left := drum.cooldown_left()
		kill(_stood[0])
		check_near(left - drum.cooldown_left(), minf(total * 0.7, left), "level %d: he is finished off" % level, 0.05)
		var paid_at := clock.now
		var every := _by(level, 8.0, 7.0, 6.0)
		for late: bool in [false, true]:
			while late and clock.now < paid_at + every:
				await physics_frames(1)
			_stood = [_bag(spawn(&"creep", HERO + Vector3(5.0, 0.0, 0.0))), _stood[1]] as Array[Enemy]
			await _all_up()
			place_player(HERO)
			await _charged()
			await _fire(PULLED)
			left = drum.cooldown_left()
			kill(_stood[0])
			check(clock.now - paid_at < every or late, "control: within %.0f s" % every)
			check_near(left - drum.cooldown_left(), minf(total * 0.7, left) if late else 0.0, "level %d: the next one %s %.0f s" % [level, "after" if late else "within", every], 0.05)
	for level in LEVELS:
		await _anew(&"harpoon", &"harpoon_reload", level, [])
		await _boss(6.0)
		await _charged()
		await _fire(PULLED)
		check_near(_back(0.0), _by(level, 0.5, 0.65, 0.8), "level %d: a boss hooked" % level, 0.03)
	await finish()
	return true


func test_the_sling() -> bool:
	await _run(&"harpoon")
	for level in LEVELS:
		await _anew(&"harpoon", &"harpoon_sling", level, [Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 7.0)])
		await _fire(PULLED)
		var hooked := _stood[0]
		var side := flat(hooked.global_position) - flat(player.global_position)
		_stood[1].global_position = hooked.global_position + Vector3(2.5, 0.0, 0.0)
		await physics_frames(2)
		aim(Vector3.RIGHT)
		var from := enemy_hits.size()
		var at := hooked.global_position.x
		await tap(&"drum_fire")
		await game_seconds(0.6)
		var damage := _by(level, 25.0, 35.0, 45.0)
		check_near(_first(_blows(hooked, &"harpoon_sling", from)), damage, "level %d: the hooked one (%.1f m by him)" % [level, side.length()], 0.1)
		check(hooked.global_position.x - at > 2.0, "level %d: he flew along the aim: %.1f m" % [level, hooked.global_position.x - at])
		check_near(_first(_blows(_stood[1], &"harpoon_sling", from)), damage, "level %d: the one on his way" % level, 0.1)
	await _anew(&"harpoon", &"harpoon_sling", 1, [Vector3(5.0, 0.0, 0.0)])
	await _fire(PULLED + 1.7)
	var late := enemy_hits.size()
	await tap(&"drum_fire")
	await game_seconds(0.5)
	check(_blows(_stood[0], &"harpoon_sling", late).is_empty(), "past 1.5 s no throw")
	await _anew(&"harpoon", &"harpoon_sling", 1, [])
	var boss := await _boss(6.0)
	await _charged()
	await _fire(0.6)
	var by := flat_distance(boss.global_position, player.global_position)
	var since := enemy_hits.size()
	await tap(&"drum_fire")
	await game_seconds(0.6)
	check_near(_first(_blows(boss, &"harpoon_sling", since)), 25.0, "a boss takes it", 0.1)
	check(flat_distance(boss.global_position, player.global_position) - by > 3.0, "and the hero flies off her: %.1f m → %.1f m" % [by, flat_distance(boss.global_position, player.global_position)])
	await finish()
	return true


# --- «Гиперболоид» ------------------------------------------------------------------------------

func test_the_lens() -> bool:
	await _run(&"rail", {&"crit/chance_max": 1.0})
	for level: int in [0, 1, 2, 3]:
		for crits: int in [0, 1, 4]:
			await _anew(&"rail", &"rail_focus", level, [Vector3(1.2, 0.0, 0.0)])
			knob(&"crit/chance", 1.0)
			for blow in crits:
				check(await _punch(_stood[0]) > 0.0, "control: a punch lands")
			knob(&"crit/chance", 0.0)
			var from := enemy_hits.size()
			_stood[0].clear_knockback()
			_stood[0].global_position = player.global_position + Vector3(4.0, 0.0, 0.0)
			await physics_frames(2)
			await _fire(0.1)
			var share := 0.0 if level == 0 else _by(level, 0.22, 0.27, 0.32) * mini(crits, 3)
			check_near(_first(_blows(_stood[0], &"rail", from)), BEAM * (1.0 + share), "level %d: the beam after %d crits of real fists" % [level, crits], 0.1)
	await finish()
	return true


func test_the_cutter() -> bool:
	await _run(&"rail")
	for level in LEVELS:
		await _anew(&"rail", &"rail_hold", level, [Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0)])
		var from := enemy_hits.size()
		await _fire(1.3)
		# The beam's own burn has its tag, 2 a tick.
		var blows := _blows(_stood[0], &"rail", from).filter(func(each: float) -> bool: return each > 5.0)
		check_eq(blows.size(), 4, "level %d: four blows: %s" % [level, blows])
		check(blows.all(func(each: float) -> bool: return is_equal_approx(each, _by(level, 13.0, 15.0, 17.0))), "level %d: %.0f each: %s" % [level, _by(level, 13.0, 15.0, 17.0), blows])
		# Turned a quarter aside in the first half second, the beam is on the other one.
		await _anew(&"rail", &"rail_hold", level, [Vector3(5.0, 0.0, 0.0), Vector3(3.5, 0.0, 3.5)])
		from = enemy_hits.size()
		await _fire(0.05)
		aim(Vector3(1.0, 0.0, 1.0))
		await game_seconds(1.2)
		check(not _blows(_stood[0], &"rail", from).is_empty() and not _blows(_stood[1], &"rail", from).is_empty(), "level %d: it follows the aim" % level)
		await _charged()
		await _fire(0.05)
		hold(&"move_up")
		await game_seconds(0.6)
		release(&"move_up")
		check(player.global_position.z < HERO.z - 1.0, "level %d: he walks under it" % level)
	await finish()
	return true


func test_the_brand() -> bool:
	await _run(&"rail")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"rail", &"rail_mark", level, [Vector3(5.0, 0.0, 0.0)])
		await _fire(0.1)
		var more := 1.0 if level == 0 else 1.0 + _by(level, 0.2, 0.25, 0.3)
		check_near(_struck_for(_stood[0], 100.0), 100.0 * more, "level %d: a blow of 100 after the beam" % level, 0.1)
		await game_seconds(4.1)
		check_near(_struck_for(_stood[0], 100.0), 100.0, "level %d: over in 4 s" % level, 0.1)
	await finish()
	return true


func test_the_photocell() -> bool:
	await _run(&"rail")
	for level in LEVELS:
		await _anew(&"rail", &"rail_refund", level, [Vector3(4.0, 0.0, 0.0)])
		await _fire(0.1)
		check_near(_back(0.0), 0.0, "level %d: one on the beam gives nothing" % level, 0.04)
		await _anew(&"rail", &"rail_refund", level, [Vector3(4.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0), Vector3(8.0, 0.0, 0.0)])
		await _fire(0.1)
		check_near(_back(0.0), _by(level, 1.0, 1.25, 1.5), "level %d: three on it" % level, 0.04)
	for level in LEVELS:
		await _anew(&"rail", &"rail_refund", level, [])
		await _boss(5.0)
		await _charged()
		await _fire(0.1)
		check_near(_back(0.0), _by(level, 0.8, 1.0, 1.2), "level %d: a boss" % level, 0.04)
	await finish()
	return true


func test_the_side_beams_and_the_burn() -> bool:
	await _run(&"rail")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"rail", &"rail_fan", level, [Vector3(6.0, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(-20.0))])
		var from := enemy_hits.size()
		await _fire(0.1)
		check_near(_first(_blows(_stood[0], &"rail", from)), 0.0 if level == 0 else _by(level, 28.0, 33.0, 38.0), "level %d: 20 deg aside" % level, 0.1)
		await _anew(&"rail", &"rail_burn", level, [Vector3(5.0, 0.0, 0.0)])
		await _fire(6.0)
		check_near(_lost(_stood[0]), BEAM + 5.0 * (4.0 if level == 0 else _by(level, 6.0, 8.0, 10.0)), "level %d: the beam and its burn of 5 s" % level, 0.2)
	await finish()
	return true


# --- «Разрядник» --------------------------------------------------------------------------------

func test_the_longer_chain() -> bool:
	await _run(&"chain")
	var row: Array[Vector3] = []
	for index in 12:
		row.append(Vector3(1.4 + 1.0 * index * 0.7, 0.0, 0.6 if index % 2 == 0 else -0.6))
	for level: int in [0, 1, 2, 3]:
		await _anew(&"chain", &"chain_more", level, row)
		var from := enemy_hits.size()
		await _fire(0.5)
		var struck := _stood.filter(func(enemy: Enemy) -> bool: return not _blows(enemy, &"chain", from).is_empty())
		check_eq(struck.size(), 5 if level == 0 else 5 + int(_by(level, 3.0, 4.0, 5.0)), "level %d: the struck" % level)
		check_near(_first(_blows(struck[0], &"chain", from)) if not struck.is_empty() else 0.0, BOLT * (1.0 if level == 0 else _by(level, 1.16, 1.22, 1.28)), "level %d: the bolt" % level, 0.1)
	await finish()
	return true


func test_the_bolt_that_comes_back() -> bool:
	await _run(&"chain")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"chain", &"chain_back", level, [Vector3(3.0, 0.0, 0.0)])
		await _fire(0.6)
		check_near(_lost(_stood[0]), BOLT * (1.0 if level == 0 else 1.0 + _by(level, 0.9, 1.05, 1.2)), "level %d: there and back" % level, 0.1)
	await finish()
	return true


func test_the_charged_fists() -> bool:
	await _run(&"chain")
	for level in LEVELS:
		await _anew(&"chain", &"chain_fists", level, [Vector3(1.2, 0.0, 0.0), Vector3(1.2, 0.0, 2.0)])
		await _fire(0.3)
		var from := enemy_hits.size()
		_stood[1].clear_knockback()
		_stood[1].global_position = player.global_position + Vector3(1.6, 0.0, 2.2)
		await _punch(_stood[0])
		check_near(_first(_blows(_stood[1], &"chain_fists", from)), _by(level, 10.0, 13.0, 16.0), "level %d: the neighbour" % level, 0.1)
		check(_blows(_stood[0], &"chain_fists", from).is_empty(), "level %d: not the struck one beside him" % level)
		_stood[1].global_position = HERO + Vector3(0.0, 0.0, 6.5)
		from = enemy_hits.size()
		await _punch(_stood[0])
		check_near(_first(_blows(_stood[0], &"chain_fists", from)), _by(level, 5.0, 7.0, 9.0), "level %d: one alone" % level, 0.1)
		await game_seconds(2.5)
		from = enemy_hits.size()
		await _punch(_stood[0])
		check(_blows(_stood[0], &"chain_fists", from).is_empty(), "level %d: over in 3 s" % level)
	await finish()
	return true


func test_the_force_of_empty_jumps() -> bool:
	await _run(&"chain")
	for level: int in [0, 1, 2, 3]:
		for count: int in [1, 3]:
			var row: Array[Vector3] = [Vector3(3.0, 0.0, 0.0), Vector3(4.2, 0.0, 0.0), Vector3(5.4, 0.0, 0.0)]
			await _anew(&"chain", &"chain_force", level, row.slice(0, count))
			var from := enemy_hits.size()
			await _fire(0.5)
			var share := 0.0 if level == 0 else minf(_by(level, 0.18, 0.21, 0.24) * (5 - count), _by(level, 0.72, 0.84, 0.96))
			check_near(_first(_blows(_stood[0], &"chain", from)), BOLT * (1.0 + share), "level %d: %d jumps for nobody" % [level, 5 - count], 0.1)
	await finish()
	return true


func test_the_lightning_rod() -> bool:
	await _run(&"chain")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"chain", &"chain_rod", level, [Vector3(1.3, 0.0, 0.0), Vector3(0.0, 0.0, 6.0)])
		await tap(&"grab")
		await game_seconds(1.2)
		var marked := _stood[0]
		check(_lost(marked) > 0.0, "control: the strong strike lands")
		marked.clear_knockback()
		marked.global_position = HERO + Vector3(7.0, 0.0, 0.0)
		_stood[1].global_position = HERO + Vector3(0.0, 0.0, 2.0)
		place_player(HERO)
		await physics_frames(2)
		var from := enemy_hits.size()
		await _fire(0.4)
		check_near(_first(_blows(marked, &"chain", from)), 0.0 if level == 0 else BOLT * _by(level, 1.8, 2.05, 2.3), "level %d: the marked one 7 m off, past the nearest" % level, 0.1)
		await _charged()
		from = enemy_hits.size()
		await _fire(0.4)
		check_near(_first(_blows(_stood[1], &"chain", from)), BOLT, "level %d: the mark spent, the nearest again" % level, 0.1)
	await finish()
	return true


# --- «Импульс Гарина» ------------------------------------------------------------------------------

func test_the_wider_wave_and_its_middle() -> bool:
	await _run(&"wave")
	for level: int in [0, 1, 2, 3]:
		var reach := 5.0 if level == 0 else 5.0 * (1.0 + _by(level, 0.4, 0.5, 0.6))
		await _anew(&"wave", &"wave_wide", level, [Vector3(reach - 0.1, 0.0, 0.0), Vector3(0.0, 0.0, reach + 0.1)])
		await _fire(0.3)
		check_near(_lost(_stood[0]), WAVE, "level %d: struck at %.1f m" % [level, reach - 0.1], 0.1)
		check_near(_lost(_stood[1]), 0.0, "level %d: whole at %.1f m" % [level, reach + 0.1])
		await _anew(&"wave", &"wave_core", level, [Vector3(2.4, 0.0, 0.0), Vector3(-2.6, 0.0, 0.0)])
		var from := enemy_hits.size()
		await _fire(0.3)
		check_near(_first(_blows(_stood[0], &"wave", from)), WAVE * (1.0 if level == 0 else 1.0 + _by(level, 1.0, 1.2, 1.4)), "level %d: 2.4 m off" % level, 0.1)
		check_near(_first(_blows(_stood[1], &"wave", from)), WAVE, "level %d: 2.6 m off as ever" % level, 0.1)
	await finish()
	return true


func test_the_funnel() -> bool:
	await _run(&"wave")
	for level in LEVELS:
		await _anew(&"wave", &"wave_pull", level, [Vector3(4.0, 0.0, 0.0)])
		await _fire(0.3)
		var foe := _stood[0]
		check(flat_distance(foe.global_position, player.global_position) < 1.7, "level %d: drawn to him: %.2f m" % [level, flat_distance(foe.global_position, player.global_position)])
		check(foe.is_stunned(), "level %d: stunned" % level)
		var stood_from := clock.now
		while foe.is_stunned() and clock.now < stood_from + 3.0:
			await physics_frames(1)
		# The wave strikes as they come, a quarter of a second on.
		check_near(clock.now - fired_at[-1] - 0.25, _by(level, 0.4, 0.6, 0.8), "level %d: the stun" % level, 0.08)
		check(flat_distance(foe.global_position, player.global_position) < 1.9, "level %d: not thrown off" % level)
	for level in LEVELS:
		await _anew(&"wave", &"wave_pull", level, [])
		var boss := await _boss(3.0)
		await _charged()
		var from := enemy_hits.size()
		await _fire(0.5)
		check_near(_first(_blows(boss, &"wave_pull", from)), _by(level, 6.0, 9.0, 12.0), "level %d: a boss takes more" % level, 0.1)
	await finish()
	return true


func test_the_concussion() -> bool:
	await _run(&"wave")
	for level in LEVELS:
		await _anew(&"wave", &"wave_slow", level, [Vector3(2.5, 0.0, 0.0)])
		var elite := spawn(&"creep", HERO + Vector3(0.0, 0.0, 2.5), false, true)
		_stood.append(elite)
		await _all_up()
		var from := enemy_hits.size()
		await _fire(0.1)
		var foe := _stood[0]
		check_near(WorldTime.of(foe), 0.5, "level %d: half his pace" % level, 0.001)
		while foe.is_slowed() and clock.now < fired_at[-1] + 6.0:
			await physics_frames(1)
		check_near(clock.now - fired_at[-1], _by(level, 3.0, 3.5, 4.0), "level %d: the slow" % level, 0.05)
		check(_blows(foe, &"wave_slow", from).is_empty(), "level %d: no more damage to the slowed" % level)
		check_near(_first(_blows(elite, &"wave_slow", from)), _by(level, 10.0, 14.0, 18.0), "level %d: an elite takes more" % level, 0.1)
	for level in LEVELS:
		await _anew(&"wave", &"wave_slow", level, [])
		var boss := await _boss(3.0)
		await _charged()
		var from := enemy_hits.size()
		await _fire(0.3)
		check_near(_first(_blows(boss, &"wave_slow", from)), _by(level, 10.0, 14.0, 18.0), "level %d: a boss takes more" % level, 0.1)
		check(not boss.is_slowed(), "level %d: and is not slowed" % level)
	await finish()
	return true


func test_the_dynamo() -> bool:
	await _run(&"wave")
	for level in LEVELS:
		for count: int in [1, 3, 8]:
			var ring: Array[Vector3] = []
			for index in count:
				ring.append(Vector3(2.5, 0.0, 0.0).rotated(Vector3.UP, TAU * index / count))
			await _anew(&"wave", &"wave_refund", level, ring)
			await _fire(0.05)
			check_near(_back(0.0), minf(_by(level, 0.25, 0.3, 0.35) * count, _by(level, 1.2, 1.4, 1.6)), "level %d: %d struck" % [level, count], 0.04)
	for level in LEVELS:
		await _anew(&"wave", &"wave_refund", level, [])
		await _boss(3.0)
		await _charged()
		await _fire(0.05)
		check_near(_back(0.0), _by(level, 0.9, 1.05, 1.2), "level %d: a boss" % level, 0.04)
	await finish()
	return true


func test_the_parry() -> bool:
	await _run(&"wave")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"wave", &"wave_parry", level, [Vector3(0.0, 0.0, -3.0)])
		var foe := _bag(spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0), true))
		_stood.append(foe)
		await _all_up()
		var until := clock.now + 8.0
		while not foe.is_winding() and clock.now < until:
			await physics_frames(1)
		check(foe.is_winding(), "control: his blow is half made")
		var from := enemy_hits.size()
		var was_hit := player_hits.size()
		await _fire(0.05)
		check_near(_first(_blows(foe, &"wave", from)), WAVE * (1.0 if level == 0 else _by(level, 2.2, 2.5, 2.8)), "level %d: in his windup" % level, 0.1)
		check_near(_first(_blows(_stood[0], &"wave", from)), WAVE, "level %d: one at rest" % level, 0.1)
		if level > 0:
			check(foe.is_stunned() and not foe.is_winding(), "level %d: stunned, his blow is off" % level)
			await game_seconds(0.4)
			check_eq(player_hits.size(), was_hit, "level %d: and it never lands" % level)
	await finish()
	return true
