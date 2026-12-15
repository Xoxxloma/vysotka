## Acceptance, rules 8b.11-12 (task 8, D-044; 33613db): the eight passive augments,
## each in a chamber of the drum of the rewards (Step 3, run/rewards 1, the tier).
## «Кинетик»: at the dash's start a wave - 2.5 m, 10, a push of 10 m/s. «Сопло
## Кораблева»: 2 s after a dash the run and the series +30 %; a new dash renews the
## term, does not stack. «Чапаев»: an enemy the hero pushed faster than 6 m/s knocks
## down whom it hits - 25, a push of 8 m/s, down 1 s; each once a flight; the brute
## not knocked down. «Утилизатор»: a kill by the surroundings where the hero sent
## the enemy heals 5 (the shaft too). «Срыв Неверова» («Эффект Неверова», §8яу.19, task 50):
## after an overclocked shot the next 3 swings double, no term; not oftener than once in 15 s. «Встречный»: a blow from close that
## would hit the hero in the dash's i-frames stuns that enemy 1.5 s (the brute too);
## not shots, not zones. «Заслон»: the first blow on the hero in each fighting room
## absorbed whole with the casing's 0.6 s. «Пятилетка»: each shot of an active
## module +10 % fists for 4 s, up to 3 times; a new shot renews all.
##
## The code (game-developer2's part C): Augments, knobs aug/<id>/...; Player
## has_screen(), is_dash_invulnerable(); Enemy stun, is_stunned(). Until the code
## holds `aug/kinetic/radius`, PENDING.
extends "res://tests/qa/qa_base.gd"

const CALM := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"creep/hp": 100000.0, &"brute/hp": 100000.0, &"module/lunge/speed": 1000.0,
}
## Rules 1.1, 2.1-2.3.
const SPEED := 7.0
const INTERVAL := 0.28
const CREEP_RADIUS := 0.4

var _keeper: Enemy


## `staged`: the room's own waves stopped (the room then never clears).
func _setup(run_seed: int, passive: StringName, knobs: Dictionary = {}, staged: bool = true) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	if staged:
		await stage()
	# Far off, out of a wave's 5 m: the drum and the fight go on while it lives.
	_keeper = spawn(&"creep", player.global_position + _inward() * 11.0)
	await physics_frames(3)
	if passive != &"":
		drum.install(1, passive)
	await physics_frames(2)


func _done() -> void:
	if is_instance_valid(_keeper):
		kill(_keeper)
	await finish()


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


## The point nearest the room's centre (local x, z) with `clear` metres free all round
## (no obstacle, shaft or hatch), on a grid of 0.25 m.
func _open_by_the_centre(clear: float) -> Vector2:
	var best := Vector2.ZERO
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var at := Vector2(x, z)
			if at.length() < best_length and arena.layout.is_free(at, clear):
				best = at
				best_length = at.length()
			z += 0.25
		x += 0.25
	return best


## An enemy of `role` at `at`, waited till it has stepped in (is_active).
func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return enemy


## The damage of one punch thrown now at `bag` (a first blow when the series has
## lapsed), -1 for none.
func _punch_at(bag: Enemy) -> float:
	aim(bag.global_position - player.global_position)
	var from := enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.2)
	for hit in hits_on(bag, from):
		if hit["kind"] == HitInfo.KIND_MELEE:
			return float(hit["amount"])
	return -1.0


## The hero's running speed now: a move held along `direction`, the way of its
## last 0.15 s of 0.3.
func _speed(direction: Vector3) -> float:
	var action := move_action(direction)
	hold(action)
	await game_seconds(0.15)
	var from := player.global_position
	await game_seconds(0.15)
	var speed := flat_distance(player.global_position, from) / 0.15
	release(action)
	await physics_frames(1)
	return speed


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)


## Fires the drum (ready first); the shot's record or {}.
func _shoot() -> Dictionary:
	_ready_drum()
	var before := fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	return fired[before] if fired.size() > before else {}


func test_the_knobs_of_the_passives() -> bool:
	await _setup(8500, &"kinetic")
	for row: Array in [[&"aug/kinetic/radius", 2.5], [&"aug/kinetic/damage", 10.0], [&"aug/kinetic/push", 10.0],
			[&"aug/nozzle/sec", 2.0], [&"aug/nozzle/boost", 0.3], [&"aug/chapaev/min_speed", 6.0],
			[&"aug/chapaev/damage", 25.0], [&"aug/chapaev/push", 8.0], [&"aug/chapaev/down", 1.0],
			[&"aug/utilizer/heal", 5.0], [&"aug/neverov_break/blows", 3.0], [&"aug/neverov_break/scale", 2.0],
			[&"aug/neverov_break/cooldown", 15.0],
			[&"aug/counter/stun", 1.5], [&"aug/five_year/bonus", 0.1], [&"aug/five_year/sec", 4.0], [&"aug/five_year/max", 3.0]]:
		check_near(Tuning.default_of(row[0]), float(row[1]), "§8b.11 %s is %s" % [row[0], row[1]])
	await _done()
	return true


## «Кинетик»: a creep within 2.5 m of the dash's start takes 10 and 10 m/s; one past
## it nothing; without it nobody. Measured from where they stood at the dash.
func test_kinetic_a_wave_where_the_dash_starts() -> bool:
	for passive: StringName in [&"kinetic", &""]:
		await _setup(8501, passive)
		# In the open by the room's centre: by the door the walls move the creeps.
		var open := _open_by_the_centre(3.2)
		var start := arena.to_global(Vector3(open.x, 0.0, open.y))
		place_player(start)
		await physics_frames(2)
		var side := _inward().cross(Vector3.UP)
		var near := await _enemy(&"creep", start + side * 2.2)
		var far := await _enemy(&"creep", start - side * 3.0)
		place_player(start)
		await physics_frames(2)
		var near_off := flat_distance(near.global_position, start)
		var far_off := flat_distance(far.global_position, start)
		check(near_off < 2.45 and far_off > 2.6, "control: the creeps stand %.2f and %.2f m from the start" % [near_off, far_off])
		var from := enemy_hits.size()
		aim(_inward())
		await tap(&"dash")
		await game_seconds(0.4)
		var on_near := hits_on(near, from).filter(func(h: Dictionary) -> bool: return h["tag"] != Enemy.WALL_TAG)
		var on_far := hits_on(far, from).filter(func(h: Dictionary) -> bool: return h["tag"] != Enemy.WALL_TAG)
		if passive == &"kinetic":
			check_eq(on_near.size(), 1, "§8b.11 «Кинетик»: the creep %.2f m from the start is hit" % near_off)
			if on_near.size() == 1:
				check_near(float(on_near[0]["amount"]), 10.0, "§8b.11 «Кинетик»: 10")
				check_near(float(on_near[0]["knockback"]), 10.0, "§8b.11 «Кинетик»: a push of 10 m/s")
			check(on_far.is_empty(), "§8b.11 «Кинетик»: the creep %.2f m off is not (2.5 m)" % far_off)
		else:
			check(on_near.is_empty() and on_far.is_empty(), "control: without «Кинетик» a dash hits nobody")
		await _done()
	return true


## «Сопло Кораблева»: after a dash 2 s of 9.1 m/s and a series 1.3 times faster; a
## dash within renews the 2 s, not 1.69 times; then 7 again.
func test_nozzle_2_s_of_plus_30_after_a_dash() -> bool:
	await _setup(8502, &"nozzle")
	var inward := _inward()
	check_near(await _speed(inward), SPEED, "control: 7 m/s before a dash", 0.1)
	await game_seconds(0.8)
	aim(inward)
	await tap(&"dash")
	var first := clock.now
	# From the dash's end (its length is the rules' 1.2: 0.16 s, 0.2 s by 8g.13): a fixed
	# 0.25 s from the press left the hero 0.05 s to turn round to 9.1 on the longer dash.
	var until := clock.now + 1.0
	while clock.now < until and player.is_dashing():
		await physics_frames(1)
	await game_seconds(0.09)
	check_near(await _speed(-inward), SPEED * 1.3, "§8b.11 «Сопло»: right after a dash 9.1 m/s", 0.15)
	check_near(Tuning.f(&"fists/interval", INTERVAL), INTERVAL / 1.3, "§8b.11 «Сопло»: the series 1.3 times faster (fists/interval)", 0.001)
	await game_seconds(first + 1.0 - clock.now)
	aim(-inward)
	await tap(&"dash")
	var second := clock.now
	await game_seconds(first + 2.4 - clock.now)
	check_near(await _speed(inward), SPEED * 1.3, "§8b.11 «Сопло»: 2.4 s after the first, 1.4 after the second - still 9.1, not 11.8", 0.15)
	await game_seconds(second + 2.3 - clock.now)
	check_near(await _speed(-inward), SPEED, "§8b.11 «Сопло»: 2.3 s after the last dash - 7 again", 0.1)
	check_near(Tuning.f(&"fists/interval", INTERVAL), INTERVAL, "§8b.11 «Сопло»: and the series as before", 0.001)
	await _done()
	return true


## «Чапаев»: the finisher (12 m/s) sends a creep into another - 25, 8 m/s, down 1 s,
## once; the two first punches (3 m/s) do not; a brute takes the 25 but stays up.
func test_chapaev_a_pushed_enemy_knocks_down_whom_it_hits() -> bool:
	for row: Array in [[&"creep", true], [&"brute", false]]:
		await _setup(8503, &"chapaev")
		var ahead := _inward()
		var start := player.global_position
		var pushed := await _enemy(&"creep", start + ahead * 1.4)
		var struck := await _enemy(row[0], start + ahead * (1.4 + 1.5))
		place_player(start)
		aim(ahead)
		await physics_frames(2)
		var from := enemy_hits.size()
		await tap(&"punch")
		await game_seconds(0.32)
		await tap(&"punch")
		await game_seconds(0.32)
		check(hits_on(struck, from).is_empty(), "§8b.11 «Чапаев» (%s): pushes of 3 m/s knock nobody" % row[0])
		var finisher_at := enemy_hits.size()
		await tap(&"punch")
		var down := false
		var until := clock.now + 0.6
		while clock.now < until:
			await physics_frames(1)
			if not hits_on(struck, finisher_at).is_empty():
				down = down or struck.is_stunned()
		await game_seconds(0.4)
		# §8яш.1 (task 64.10): the flier's body hits it too (tag bumped) - «Чапаев»'s own blow apart.
		var got := hits_on(struck, finisher_at).filter(func(h: Dictionary) -> bool: return h["tag"] == &"chapaev")
		check_eq(got.size(), 1, "§8b.11 «Чапаев» (%s): the finisher's flight hits it once" % row[0])
		if got.size() >= 1:
			check_near(float(got[0]["amount"]), 25.0, "§8b.11 «Чапаев» (%s): 25" % row[0])
			check_near(float(got[0]["knockback"]), 8.0, "§8b.11 «Чапаев» (%s): a push of 8 m/s" % row[0])
		if row[1]:
			check(down, "§8b.11 «Чапаев»: the creep is knocked down")
			await game_seconds(0.8)
			check(not struck.is_stunned(), "§8b.11 «Чапаев»: down 1 s, not longer")
		# The brute: «Чапаев» does not knock it down, but the body's blow of §8яш.1 stuns any
		# enemy flown into for 1 s - not to be told apart here.
		await _done()
	return true


## «Утилизатор»: the finisher sends a creep over the shaft's rim - heal 5; a creep
## killed by the fists - nothing.
func test_utilizer_heals_5_for_a_kill_by_the_shaft() -> bool:
	await _setup(8504, &"utilizer")
	if not arena.layout.has_shaft():
		pending("rules 8b.11 «Утилизатор»: the first room has no shaft")
		await _done()
		return true
	var shaft := arena.layout.shaft
	var centre := arena.to_global(Vector3(shaft.get_center().x, 0.0, shaft.get_center().y))
	var outward := arena.global_position - centre
	outward.y = 0.0
	outward = outward.normalized()
	# The rim along `outward`: half the shaft's extent that way.
	var half := absf(outward.x) * shaft.size.x * 0.5 + absf(outward.z) * shaft.size.y * 0.5
	var creep := await _enemy(&"creep", centre + outward * (half + 0.7))
	place_player(centre + outward * (half + 0.7 + 1.4))
	player.health.hp = 40.0
	await physics_frames(2)
	var heals := healed.size()
	var hp := player.health.hp
	aim(-outward)
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.32)
	await game_seconds(0.5)
	check(fell.has(creep) or not is_instance_valid(creep), "control: the finisher sent the creep into the shaft")
	var got := healed.slice(heals)
	check_near(player.health.hp - hp, 5.0, "§8b.11 «Утилизатор»: a kill by the shaft heals 5 (events %s)" % [got])
	var other := await _enemy(&"creep", player.global_position + _inward() * 1.4)
	hp = player.health.hp
	kill(other)
	await physics_frames(3)
	check_near(player.health.hp, hp, "§8b.11 «Утилизатор»: a kill by the fists heals nothing")
	await _done()
	return true


## «Срыв Неверова» as §8яу.19 (task 50) has it: after an overclocked shot three swings double (20 each,
## 10 s later still), the fourth 10; a plain shot starts nothing; another overclocked shot within 15 s of
## the last start starts nothing, one after 15 s does again.
func test_neverov_break_three_double_swings_after_an_overclocked_shot() -> bool:
	await _setup(8505, &"neverov_break")
	drum.install(2, &"stun", true)
	var bag := await _enemy(&"brute", player.global_position + _inward() * 1.7)
	var spot := bag.global_position
	await game_seconds(0.7)
	check_near(await _punch_at(bag), 10.0, "control: a first blow 10 before the overclocked shot")
	drum.drum.hammer = 0
	var plain := await _shoot()
	check(plain.get("module") == &"wave" and not bool(plain.get("overclocked", true)), "control: a plain shot (the wave)")
	await game_seconds(0.7)
	bag.global_position = spot
	bag.clear_knockback()
	check_near(await _punch_at(bag), 10.0, "§8яу.19 after a plain shot: 10")
	drum.drum.hammer = 2
	var hot := await _shoot()
	var began := clock.now
	check(hot.get("module") == &"stun" and bool(hot.get("overclocked", false)), "control: the overclocked «Помеха» fired: %s" % [hot])
	await game_seconds(10.0)
	bag.global_position = spot
	bag.clear_knockback()
	var blows: Array[float] = []
	for i in 4:
		await game_seconds(0.7)
		blows.append(await _punch_at(bag))
	check_eq(blows, [20.0, 20.0, 20.0, 10.0] as Array[float], "§8яу.19 «Эффект Неверова»: three swings double, no term (10 s later), then 10")
	# Within 15 s of the start: another overclocked shot starts nothing.
	drum.drum.hammer = 2
	await _shoot()
	check(clock.now - began < 15.0, "control: %.1f s after the start" % (clock.now - began))
	await game_seconds(0.7)
	bag.global_position = spot
	bag.clear_knockback()
	check_near(await _punch_at(bag), 10.0, "§8яу.19 not oftener than once in 15 s: 10")
	# After 15 s: again.
	await game_seconds(maxf(15.5 - (clock.now - began), 0.1))
	drum.drum.hammer = 2
	await _shoot()
	await game_seconds(0.7)
	bag.global_position = spot
	bag.clear_knockback()
	check_near(await _punch_at(bag), 20.0, "§8яу.19 an overclocked shot past the 15 s: double again")
	kill(bag)
	await _done()
	return true


## «Встречный»: a blow from 1.5 m in the dash's i-frames stuns the creep 1.5 s, the
## brute too; from 5 m, a rivet or fire - nobody stunned.
func test_counter_stuns_whom_the_dash_slipped() -> bool:
	await _setup(8506, &"counter")
	var ahead := _inward()
	var side := ahead.cross(Vector3.UP)
	for row: Array in [[&"creep", 1.5, &"", true], [&"brute", 1.8, &"", true], [&"creep", 5.0, &"", false],
			[&"creep", 1.5, &"rivet", false], [&"creep", 1.5, &"fire", false]]:
		await game_seconds(0.8)
		var start := player.global_position
		var enemy := await _enemy(row[0], start + side * float(row[1]))
		aim(ahead)
		await tap(&"dash")
		var slipped := player.is_dash_invulnerable()
		var hp := player.health.hp
		var away := player.global_position - enemy.global_position
		player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, enemy, away.normalized(), 0.0, row[2]))
		await physics_frames(1)
		var label := "%s %.1f m off%s" % [row[0], float(row[1]), " (%s)" % row[2] if row[2] != &"" else ""]
		check(slipped, "control (%s): the blow came in the dash's i-frames" % label)
		check_near(player.health.hp, hp, "control (%s): it did not land" % label)
		if row[3]:
			check(enemy.is_stunned(), "§8b.11 «Встречный»: %s - stunned" % label)
			await game_seconds(1.35)
			check(enemy.is_stunned(), "§8b.11 «Встречный»: %s - still stunned at 1.35 s" % label)
			await game_seconds(0.3)
			check(not enemy.is_stunned(), "§8b.11 «Встречный»: %s - up at 1.65 s (1.5 s)" % label)
		else:
			check(not enemy.is_stunned(), "§8b.11 «Встречный»: %s - not stunned" % label)
		kill(enemy)
		place_player(start)
	await _done()
	return true


## «Заслон»: in the next fighting room the first blow is taken whole, then 0.6 s
## of i-frames; the next blow lands. (Installed in a cleared room, it arms with the
## next room - E works only in a cleared one, rules 8a.11.)
func test_screen_takes_the_first_blow_of_each_fighting_room() -> bool:
	await _setup(8507, &"screen", {&"player/max_hp": 1000.0}, false)
	await clear_room(120.0)
	var rooms := 0
	for attempt in 2:
		var door := _a_door()
		if door == &"" or not await walk_through(door):
			failures.append("control: no way to the next room")
			break
		await physics_frames(3)
		var type: StringName = director.call(&"room_type")
		if type == &"rest" or type == &"boss":
			continue
		rooms += 1
		check(player.has_screen(), "§8b.11 «Заслон»: armed in fighting room %s" % room_label())
		var creep := spawn(&"creep", player.global_position + _inward() * 1.5)
		var hp := player.health.hp
		var blow := func() -> void:
			player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, creep, _inward()))
		blow.call()
		await physics_frames(1)
		check_near(player.health.hp, hp, "§8b.11 «Заслон» %s: the first blow is taken whole" % room_label())
		check(not player.has_screen(), "§8b.11 «Заслон» %s: and is spent" % room_label())
		await game_seconds(0.4)
		blow.call()
		await physics_frames(1)
		check_near(player.health.hp, hp, "§8b.11 «Заслон» %s: 0.4 s later still the casing's i-frames (0.6 s)" % room_label())
		await game_seconds(0.4)
		blow.call()
		await physics_frames(1)
		check_near(player.health.hp, hp - 8.0, "§8b.11 «Заслон» %s: 0.8 s later a blow lands" % room_label())
		kill(creep)
		await clear_room(120.0)
	check(rooms >= 1, "control: a fighting room after the first")
	await _done()
	return true


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## «Пятилетка»: each wave +10 % for 4 s - 11, 12, 13, then 13 (three at most); a
## passive's misfire adds nothing; the last shot renews all; 4 s after it 10.
func test_five_year_plus_10_a_shot_up_to_3_for_4_s() -> bool:
	# §8яу.1: no cursed chamber in the sequence any more - the wave and «Пятилетка» in turn.
	await _setup(8508, &"five_year")
	var bag := await _enemy(&"brute", player.global_position + _inward() * 1.7)
	var spot := bag.global_position
	await game_seconds(0.7)
	check_near(await _punch_at(bag), 10.0, "control: a first blow 10")
	var wanted: Array[float] = [11.0, 11.0, 12.0, 12.0, 13.0, 13.0, 13.0]
	var outcomes: Array[String] = []
	var got: Array[float] = []
	var last_wave := 0.0
	for i in wanted.size():
		var shot := await _shoot()
		outcomes.append(String(shot.get("misfire_reason", shot.get("outcome", ""))))
		if shot.get("outcome") == Drum.OUT_MODULE:
			last_wave = clock.now
		await game_seconds(0.3)
		bag.global_position = spot
		bag.clear_knockback()
		await game_seconds(0.4)
		got.append(await _punch_at(bag))
	check_eq(got, wanted, "§8b.11 «Пятилетка»: wave, misfire, ... - %s" % [outcomes])
	await game_seconds(last_wave + 3.5 - clock.now)
	check_near(await _punch_at(bag), 13.0, "§8b.11 «Пятилетка»: 3.5 s after the last wave all three still on (renewed)")
	await game_seconds(last_wave + 4.3 - clock.now)
	check_near(await _punch_at(bag), 10.0, "§8b.11 «Пятилетка»: 4 s after the last wave gone")
	kill(bag)
	await _done()
	return true
