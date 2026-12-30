## Acceptance, rules §8яяг (docs/tasks/129_chamber_build.md, «Каморы»): the own passives of «Гарпун», «Гиперболоид»,
## «Разрядник» and «Импульс Гарина» in the played run, as test_qa_chamber_perks tries those of the other two.
extends "res://tests/qa/qa_chamber.gd"

## §8яяг: the chambers' own numbers a passive's are counted from.
const BOLT := 23.0
const BEAM := 26.0
const WAVE := 23.0
## The hook, its bite and its catch by the hero.
const PULLED := 1.0


# --- «Гарпун» ----------------------------------------------------------------------------------

func test_the_trawl() -> bool:
	await _run(&"harpoon")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"harpoon", &"harpoon_drag", level, [Vector3(3.5, 0.0, 0.1), Vector3(5.5, 0.0, -0.1), Vector3(8.0, 0.0, 0.0)])
		var from := enemy_hits.size()
		await _fire(PULLED)
		check(flat_distance(_stood[1].global_position, player.global_position) < 3.0, "level %d: the one at the aim's point (5 m) is brought" % level)
		var knocked := _blows(_stood[0], &"harpoon_drag", from)
		check_eq(knocked.size(), 0 if level == 0 else 1, "level %d: the one before him knocked aside once" % level)
		if level > 0:
			check_near(_first(knocked), _by(level, 24.0, 32.0, 40.0), "level %d: the knock" % level, 0.1)
		check(hits_on(_stood[2], from).is_empty(), "level %d: the one behind him untouched" % level)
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
		check_near(_back(0.0), 0.0, "level %d: a boss hooked, as anyone, gives nothing" % level, 0.03)
	await finish()
	return true


func test_the_second_pull() -> bool:
	await _run(&"harpoon")
	for level in LEVELS:
		await _anew(&"harpoon", &"harpoon_sling", level, [Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 7.0)])
		await _fire(PULLED - 0.4)
		var hooked := _stood[0]
		await tap(&"grab")
		await game_seconds(0.5)
		var off := flat_distance(hooked.global_position, player.global_position)
		check(off > 3.0, "control: a strong strike sent him off: %.1f m" % off)
		_stood[1].global_position = player.global_position + Vector3(2.3, 0.0, 0.3)
		await physics_frames(2)
		var from := enemy_hits.size()
		await tap(&"drum_fire")
		await game_seconds(0.5)
		var damage := _by(level, 25.0, 32.0, 40.0)
		check_near(_first(_blows(hooked, &"harpoon_sling", from)), damage, "level %d: the hooked one" % level, 0.1)
		check(flat_distance(hooked.global_position, player.global_position) < 2.5, "level %d: he is by the hero again" % level)
		check_near(_first(_blows(_stood[1], &"harpoon_sling", from)), damage, "level %d: the one on his way" % level, 0.1)
	await _anew(&"harpoon", &"harpoon_sling", 1, [])
	var boss := await _boss(6.0)
	await _charged()
	await _fire(0.6)
	hold(&"move_left")
	await tap(&"dash")
	await game_seconds(0.4)
	release(&"move_left")
	var by := flat_distance(boss.global_position, player.global_position)
	var since := enemy_hits.size()
	await tap(&"drum_fire")
	await game_seconds(0.5)
	check_near(_first(_blows(boss, &"harpoon_sling", since)), 25.0, "a boss takes it", 0.1)
	check(by - flat_distance(boss.global_position, player.global_position) > 1.5, "and the hero flies to her: %.1f m → %.1f m" % [by, flat_distance(boss.global_position, player.global_position)])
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
		check(blows.all(func(each: float) -> bool: return is_equal_approx(each, _by(level, 8.0, 10.0, 11.0))), "level %d: %.0f each: %s" % [level, _by(level, 8.0, 10.0, 11.0), blows])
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
		check_near(_back(0.0), 0.0, "level %d: a boss alone on it, as anyone, gives nothing" % level, 0.04)
	await finish()
	return true


func test_the_side_beams_and_the_burn() -> bool:
	await _run(&"rail")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"rail", &"rail_fan", level, [Vector3(6.0, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(-20.0))])
		var from := enemy_hits.size()
		await _fire(0.1)
		check_near(_first(_blows(_stood[0], &"rail", from)), 0.0 if level == 0 else _by(level, 18.0, 21.0, 25.0), "level %d: 20 deg aside" % level, 0.1)
		await _anew(&"rail", &"rail_burn", level, [Vector3(5.0, 0.0, 0.0)])
		await _fire(6.0)
		check_near(_lost(_stood[0]), BEAM + 5.0 * (2.5 if level == 0 else _by(level, 4.0, 5.0, 6.5)), "level %d: the beam and its burn of 5 s" % level, 0.2)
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
		var struck: Array[Enemy] = _stood.filter(func(enemy: Enemy) -> bool: return not _blows(enemy, &"chain", from).is_empty())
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
		check_near(_first(_blows(_stood[1], &"chain_fists", from)), _by(level, 9.0, 12.0, 14.0), "level %d: the neighbour" % level, 0.1)
		check(_blows(_stood[0], &"chain_fists", from).is_empty(), "level %d: not the struck one beside him" % level)
		_stood[1].global_position = HERO + Vector3(0.0, 0.0, 6.5)
		from = enemy_hits.size()
		await _punch(_stood[0])
		check_near(_first(_blows(_stood[0], &"chain_fists", from)), _by(level, 5.0, 6.0, 8.0), "level %d: one alone" % level, 0.1)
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
		check_near(clock.now - fired_at[-1] - 0.25, _by(level, 1.6, 1.8, 2.0), "level %d: the stun" % level, 0.08)
		check(flat_distance(foe.global_position, player.global_position) < 1.9, "level %d: not thrown off" % level)
	for level in LEVELS:
		await _anew(&"wave", &"wave_pull", level, [])
		var boss := await _boss(3.0)
		await _charged()
		var from := enemy_hits.size()
		await _fire(0.5)
		check(_blows(boss, &"wave_pull", from).is_empty(), "level %d: a boss takes no more than the wave" % level)
		while boss.is_slowed() and clock.now < fired_at[-1] + 4.0:
			await physics_frames(1)
		check_near(clock.now - fired_at[-1] - 0.25, _by(level, 1.6, 1.8, 2.0), "level %d: slowed for as long as anyone is stunned" % level, 0.08)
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
		for struck: Enemy in [foe, elite]:
			check_near(WorldTime.of(struck), 1.0 - _by(level, 0.2, 0.25, 0.3), "level %d: his pace, an elite's too" % level, 0.001)
		while foe.is_slowed() and clock.now < fired_at[-1] + 6.0:
			await physics_frames(1)
		check_near(clock.now - fired_at[-1], _by(level, 3.0, 3.5, 4.0), "level %d: the slow" % level, 0.05)
		check(_blows(foe, &"wave_slow", from).is_empty() and _blows(elite, &"wave_slow", from).is_empty(), "level %d: no more damage" % level)
	for level in LEVELS:
		await _anew(&"wave", &"wave_slow", level, [])
		var boss := await _boss(3.0)
		await _charged()
		var from := enemy_hits.size()
		await _fire(0.3)
		check(_blows(boss, &"wave_slow", from).is_empty(), "level %d: no more damage to a boss" % level)
		check_near(WorldTime.of(boss), 0.7, "level %d: the wave, that stuns no boss, slows him by 30 %%" % level, 0.001)
		while clock.now < fired_at[-1] + 1.4:
			await physics_frames(1)
		check_near(WorldTime.of(boss), 1.0 - _by(level, 0.2, 0.25, 0.3), "level %d: then slowed as anyone" % level, 0.001)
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
		check_near(_back(0.0), _by(level, 0.25, 0.3, 0.35), "level %d: a boss as anyone" % level, 0.04)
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
