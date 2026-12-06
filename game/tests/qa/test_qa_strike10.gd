## Acceptance, rules 8c.1-2 and 8c.4 (task 10, D-045; 823cab3, 58b3cbc, 3ab9ddb,
## df8b51d, fb3dfe3): the strong strike instead of the grab.
## 1: RMB; the hero stands `strike/windup` 0.25 s, a blow on him breaks it off;
##    «Разгон» cuts it by a third. Arc 110 deg, 2.4 m to the body, everyone in it;
##    20 and 16 m/s; the brute pushed x0.5 (8 m/s), the finisher still x0.25.
## 2 (fb3dfe3, R-47): with `grab/enabled` 0 outside preset 7 the strike is whole
##    (20, 16 m/s), not tied to the drum (F fires it, the fists do not charge it),
##    and waits `strike/uncharged_cooldown` 1.2 s.
## 4 (R-46): the sign at the boss's door says «отбрось в неё крипа» when there is a
##    strike; «Разгон» is offered then and only then (R-47).
## The uncharged strike of the loop (x0.6) and the shot with the blow are rules
## 8c.2, 5-8 at preset 7: test_qa_loop10.
##
## The code (game-developer's slice 10.1): Strike under the player's WeaponMount
## (is_winding_up(), struck), `grab/enabled`, Upgrades «windup». Until the code
## holds `strike/windup`, PENDING.
extends "res://tests/qa/qa_base.gd"

## The hero stands here and aims along +X; the floor ahead is open in room 1·1
## (test_qa_fists).
const HERO := Vector3(-3.0, 0.0, 2.0)
## The creep's body (rules 2.1: the fists reach the body).
const CREEP_RADIUS := 0.4
## Rules 2.14 / 8c.1: the enemies' friction, m/s per s.
const FRICTION := 30.0
## Rules 8c.1-2.
const WINDUP := 0.25
const DAMAGE := 20.0
const KNOCKBACK := 16.0
const COOLDOWN := 1.2
## The strike: no grab, preset 1 (the drum of step 1, no psychosis), exact numbers.
const STRIKE := {&"grab/enabled": 0.0, &"drum/preset": 1.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"env/count_max": 0.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, STRIKE.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func _ahead(distance: float, degrees: float) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


## The player's weapon that has `method` (the strike: is_winding_up; the grab: is_holding).
func _weapon(method: StringName) -> Node:
	for node in player.find_children("*", "", true, false):
		if node.has_method(method):
			return node
	return null


func _strike_node() -> Node:
	return _weapon(&"is_winding_up")


## An enemy of `role` at `at`, waited till it has stepped in.
func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## RMB once; waits past the windup until the blow has landed (or not).
func _strike() -> void:
	await tap(&"grab")
	await game_seconds(WINDUP + 0.1)


## The strike's hits on `enemy` since `from`.
func _strike_hits(enemy: Node3D, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == &"strike":
			out.append(hit)
	return out


## RMB, then the speed `enemy` set off at: the largest one-tick step after the blow
## times 60 (friction takes 0.5 m/s a tick, so it reads 0-0.5 m/s low).
func _launch_speed(enemy: Node3D) -> float:
	var from := enemy_hits.size()
	await tap(&"grab")
	var hit_seen := false
	var after := 0
	var best := 0.0
	var last := enemy.global_position
	for tick in 60:
		await physics_frames(1)
		var now := enemy.global_position
		if hit_seen:
			best = maxf(best, flat_distance(now, last))
			after += 1
			if after >= 8:
				break
		elif not hits_on(enemy, from).is_empty():
			hit_seen = true
			best = flat_distance(now, last)
		last = now
	return best / TICK


## 1: the windup - 0.25 s from the press taken to the blow, the hero stands though
## a move is held; a blow on him meanwhile breaks it off and nothing lands.
func test_the_windup_is_0_25_s_the_hero_stands_and_a_blow_breaks_it() -> bool:
	if not awaits("strike/windup", "rules 8c.1: the strong strike"):
		return true
	await _setup(10101, {&"creep/hp": 500.0, &"player/max_hp": 1000.0})
	var strike := _strike_node()
	check(strike != null, "§8c.1 the hero has a strong strike")
	if strike == null:
		await finish()
		return true
	var bag := await _enemy(&"creep", _ahead(1.5, 0.0))
	hold(&"move_up")
	Input.action_press(&"grab")
	var began := -1.0
	var stood_at := Vector3.ZERO
	var moved := 0.0
	for tick in 60:
		await physics_frames(1)
		if began < 0.0 and bool(strike.call(&"is_winding_up")):
			began = clock.now
			stood_at = player.global_position
		if began >= 0.0 and bool(strike.call(&"is_winding_up")):
			moved = maxf(moved, flat_distance(player.global_position, stood_at))
		if not _strike_hits(bag).is_empty():
			break
	Input.action_release(&"grab")
	release(&"move_up")
	check(began >= 0.0, "§8c.1 RMB starts the windup")
	var hits := _strike_hits(bag)
	check_eq(hits.size(), 1, "§8c.1 the blow lands once")
	if began >= 0.0 and not hits.is_empty():
		check_near(float(hits[0]["t"]) - began, WINDUP, "§8c.1 the windup is 0.25 s (strike/windup)", 2.0 * TICK)
	check(moved < 0.05, "§8c.1 the hero stands through the windup though a move is held (moved %.2f m)" % moved)
	# Task 25 §1 with 8ya-d.5b (the critic): a creep's light blow (no push) in the windup - he is
	# hurt, the strike still lands; a blow that pushes him 6 m/s or more breaks it - nothing lands,
	# «СОРВАН» by the hero (it was: any blow broke it, §8c.1).
	await game_seconds(COOLDOWN + 0.2)
	bag.global_position = _ahead(1.5, 0.0)
	bag.clear_knockback()
	await physics_frames(2)
	var from := enemy_hits.size()
	await tap(&"grab")
	check(bool(strike.call(&"is_winding_up")), "control: the second windup began")
	await game_seconds(0.08)
	player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, bag))
	await game_seconds(WINDUP + 0.2)
	check_eq(_strike_hits(bag, from).size(), 1, "§8яд.1 a light blow (a creep's, no push) in the windup: the strike still lands")
	await game_seconds(COOLDOWN + 0.2)
	bag.global_position = _ahead(1.5, 0.0)
	bag.clear_knockback()
	await physics_frames(2)
	from = enemy_hits.size()
	var heard := captions.size()
	var broken := [0]
	if Events.has_signal(&"strike_broken"):
		Events.connect(&"strike_broken", func(_reason: Variant = null) -> void: broken[0] += 1, CONNECT_ONE_SHOT)
	await tap(&"grab")
	check(bool(strike.call(&"is_winding_up")), "control: the third windup began")
	await game_seconds(0.08)
	player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, bag, Vector3.LEFT, 8.0))
	await game_seconds(WINDUP + 0.2)
	check(_strike_hits(bag, from).is_empty(), "§8яд.5б a blow that pushes the hero 8 m/s (6 and more) breaks the strike off: nothing lands")
	check(not bool(strike.call(&"is_winding_up")), "§8c.1 the windup is over")
	check_eq(broken[0], 1, "§8яд.1 its break told (Events.strike_broken)")
	var said := false
	for label in player.find_children("HeroCaption", "", true, false):
		said = said or (label is Label3D and (label as Label3D).text.contains("СОРВАН"))
	for i in range(heard, captions.size()):
		said = said or captions[i].contains("СОРВАН")
	check(said, "§8яд.1 «СОРВАН» by the hero")
	await finish()
	return true


## 1: «Разгон» - the windup two thirds (0.167 s); offered only with the strike (R-47).
func test_razgon_cuts_the_windup_by_a_third_and_comes_only_with_the_strike() -> bool:
	if not awaits("strike/windup", "rules 8c.1: «Разгон»"):
		return true
	var up := global_script(&"Upgrades")
	await _setup(10102, {&"creep/hp": 500.0})
	check((up.call(&"candidates", {}) as Array).has(&"windup"), "§8c.1/R-47 with the strike «Разгон» is offered")
	up.call(&"apply", {&"windup": 1})
	await physics_frames(2)
	var strike := _strike_node()
	var bag := await _enemy(&"creep", _ahead(1.5, 0.0))
	Input.action_press(&"grab")
	var began := -1.0
	for tick in 40:
		await physics_frames(1)
		if began < 0.0 and bool(strike.call(&"is_winding_up")):
			began = clock.now
		if not _strike_hits(bag).is_empty():
			break
	Input.action_release(&"grab")
	check(began >= 0.0, "control: the windup began")
	var hits := _strike_hits(bag)
	check_eq(hits.size(), 1, "control: the blow lands")
	if not hits.is_empty():
		check_near(float(hits[0]["t"]) - began, WINDUP * 2.0 / 3.0, "§8c.1 «Разгон»: the windup a third shorter, 0.167 s", 2.0 * TICK)
	up.call(&"clear")
	await finish()
	# With the grab: no strike, no «Разгон» (8b.12).
	await start_main(10103, {&"drum/preset": 1.0})
	check(not (up.call(&"candidates", {}) as Array).has(&"windup"), "§8b.12/R-47 with the grab «Разгон» is not offered")
	await finish()
	return true


## 1: the arc 110 deg and 2.4 m to the body; all in it; not through a wall.
func test_the_arc_is_110_deg_2_4_m_to_the_body_and_takes_everyone_in_it() -> bool:
	if not awaits("strike/windup", "rules 8c.1: the strike's arc"):
		return true
	await _setup(10104, {&"creep/hp": 5000.0})
	var probe := await _enemy(&"creep", _ahead(1.5, 0.0))
	# Distance to the creep's centre, degrees off the aim, hit.
	var cases: Array[Array] = [
		[1.5, 0.0, true], [2.4 + CREEP_RADIUS - 0.1, 0.0, true], [2.4 + CREEP_RADIUS + 0.1, 0.0, false],
		[1.5, 50.0, true], [1.5, -50.0, true], [1.5, 60.0, false], [1.5, -60.0, false], [1.5, 150.0, false],
	]
	for row: Array in cases:
		probe.global_position = _ahead(row[0], row[1])
		probe.clear_knockback()
		place_player(HERO)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		var from := enemy_hits.size()
		await _strike()
		check_eq(not _strike_hits(probe, from).is_empty(), row[2], "§8c.1 a creep %.1f m away (body %.1f m) %+.0f deg off the aim is %s" % [row[0], row[0] - CREEP_RADIUS, row[1], "struck" if row[2] else "missed"])
		await game_seconds(COOLDOWN + 0.1)
	probe.queue_free()
	# Three in the arc: one blow takes all three.
	var three: Array[Enemy] = []
	for degrees: float in [-40.0, 0.0, 40.0]:
		three.append(await _enemy(&"creep", _ahead(1.6, degrees)))
	place_player(HERO)
	await physics_frames(2)
	var from := enemy_hits.size()
	await _strike()
	for enemy in three:
		check_eq(_strike_hits(enemy, from).size(), 1, "§8c.1 every enemy in the arc is struck once")
	await finish()
	# Through a wall (room 1·1's block, test_qa_fists): nothing.
	await _setup(10105, {&"creep/hp": 5000.0})
	place_player(Vector3(4.55, 0.0, -2.0))
	var hidden := await _enemy(&"creep", Vector3(5.6, 0.0, -3.0))
	aim_at(hidden.global_position)
	await physics_frames(1)
	await _strike()
	check(_strike_hits(hidden).is_empty(), "§8c.1/§2.4 the strike does not reach through the corner of a block")
	await game_seconds(COOLDOWN + 0.1)
	hidden.global_position = Vector3(3.6, 0.0, -3.0)
	hidden.clear_knockback()
	await physics_frames(2)
	aim_at(hidden.global_position)
	await physics_frames(1)
	await _strike()
	check(not _strike_hits(hidden).is_empty(), "control: in the open the same strike lands")
	await finish()
	return true


## 1, 2 (fb3dfe3): outside preset 7 the strike is whole - 20 and 16 m/s (about 4.3 m
## of slide); the brute 8 m/s (x0.5), his finisher still 3 m/s; «Гидравлика» 22.4.
func test_the_strike_deals_20_pushes_16_mps_the_brute_8() -> bool:
	if not awaits("strike/windup", "rules 8c.1: the strike's numbers"):
		return true
	await _setup(10106, {&"creep/hp": 500.0})
	var creep := await _enemy(&"creep", _ahead(1.5, 0.0))
	var start := creep.global_position
	var speed := await _launch_speed(creep)
	var hits := _strike_hits(creep)
	check_eq(hits.size(), 1, "control: the strike lands")
	if not hits.is_empty():
		check_near(float(hits[0]["amount"]), DAMAGE, "§8c.1 the strike deals 20", 0.001)
		check_eq(hits[0]["kind"], HitInfo.KIND_MELEE, "§8c.1 a blow of the fists")
	check_near(speed, KNOCKBACK - 0.25, "§8c.1 the creep flies off at 16 m/s (%.1f)" % speed, 0.6)
	await game_seconds(1.0)
	check_near(flat_distance(creep.global_position, start), KNOCKBACK * KNOCKBACK / (2.0 * FRICTION), "§8c.1 about 4 m of slide (16^2 / 60 = 4.27)", 0.35)
	await game_seconds(COOLDOWN)
	creep.queue_free()
	var brute := await _enemy(&"brute", _ahead(1.7, 0.0))
	place_player(HERO)
	await physics_frames(2)
	var brute_speed := await _launch_speed(brute)
	check_near(brute_speed, KNOCKBACK * 0.5 - 0.25, "§8c.1 the brute is pushed x0.5: 8 m/s (%.1f)" % brute_speed, 0.6)
	await game_seconds(COOLDOWN + 0.3)
	# His finisher: x0.25 as before (12 -> 3 m/s, 0.15 m).
	brute.global_position = _ahead(1.7, 0.0)
	brute.clear_knockback()
	place_player(HERO)
	await physics_frames(2)
	for i in 2:
		await tap(&"punch")
		await game_seconds(0.3)
	var before := brute.global_position
	await tap(&"punch")
	await game_seconds(0.5)
	check_near(flat_distance(brute.global_position, before), 0.15, "§2.14/§8c.1 the finisher still pushes the brute 3 m/s (0.15 m)", 0.06)
	await finish()
	# «Гидравлика» (the catalog: «отброшенный враг летит вдвое дальше»; df8b51d): 16 x 1.4.
	var up := global_script(&"Upgrades")
	await _setup(10107, {&"creep/hp": 500.0})
	up.call(&"apply", {&"hydraulics": 1})
	await physics_frames(2)
	var far := await _enemy(&"creep", _ahead(1.5, 0.0))
	var far_speed := await _launch_speed(far)
	check_near(far_speed, KNOCKBACK * 1.4 - 0.25, "§8c.1/§8b.16 «Гидравлика»: the strike's push 22.4 m/s (%.1f)" % far_speed, 0.6)
	up.call(&"clear")
	await finish()
	return true


## 2 (fb3dfe3): the next strike comes 1.2 s after the blow, not sooner.
func test_the_next_strike_waits_1_2_s() -> bool:
	if not awaits("strike/windup", "rules 8c.2: the strike's pause"):
		return true
	await _setup(10108, {&"creep/hp": 5000.0})
	var strike := _strike_node()
	var bag := await _enemy(&"creep", _ahead(1.5, 0.0))
	await _strike()
	var hits := _strike_hits(bag)
	check_eq(hits.size(), 1, "control: the first strike lands")
	if hits.is_empty():
		await finish()
		return true
	var blow := float(hits[0]["t"])
	await game_seconds(0.3)
	bag.global_position = _ahead(1.5, 0.0)
	bag.clear_knockback()
	# RMB every other tick from 0.5 s after the blow: the windup begins at 1.2 s.
	var began := -1.0
	while clock.now - blow < 2.0 and began < 0.0:
		Input.action_press(&"grab")
		await physics_frames(1)
		if bool(strike.call(&"is_winding_up")):
			began = clock.now
		Input.action_release(&"grab")
		await physics_frames(1)
		if bool(strike.call(&"is_winding_up")) and began < 0.0:
			began = clock.now
	check(began >= 0.0, "control: a second strike began")
	if began >= 0.0:
		check(began - blow >= COOLDOWN - TICK, "§8c.2 no strike sooner than 1.2 s after the blow (%.3f)" % (began - blow))
		check(began - blow <= COOLDOWN + 3.0 * TICK, "§8c.2 the strike is ready at 1.2 s (%.3f)" % (began - blow))
	await finish()
	return true


## R-47: with `grab/enabled` 0 RMB grabs nothing; with the grab on RMB grabs and
## does not strike. Outside preset 7 the drum is F's: RMB with the drum ready fires
## nothing, and the fists do not charge it.
func test_rmb_is_the_strike_or_the_grab_and_the_drum_stays_on_f() -> bool:
	if not awaits("strike/windup", "rules 8c.1, R-47: the button"):
		return true
	await _setup(10109, {&"creep/hp": 5000.0})
	var creep := await _enemy(&"creep", _ahead(1.5, 0.0))
	var grab := _weapon(&"is_holding")
	check(drum.is_ready(), "control: the drum is ready")
	var shots := fired.size()
	await _strike()
	check(not _strike_hits(creep).is_empty(), "§8c.1 RMB strikes")
	check(grab == null or not bool(grab.call(&"is_holding")), "§8c.1 RMB grabs nothing (grab/enabled 0)")
	check_eq(fired.size(), shots, "R-47 outside preset 7 the strike fires no chamber")
	check(drum.is_ready(), "R-47 the drum is still ready")
	# F fires; the fists do not shorten the recharge (no loop outside preset 7).
	await tap(&"drum_fire")
	await physics_frames(2)
	check_eq(fired.size(), shots + 1, "R-47 F fires the drum")
	var left := float(drum.cooldown_left())
	var fired_at := clock.now
	await game_seconds(COOLDOWN)
	creep.global_position = _ahead(1.5, 0.0)
	creep.clear_knockback()
	place_player(HERO)
	await physics_frames(2)
	var punched := hits_on(creep).size()
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.3)
	check_eq(hits_on(creep).size() - punched, 3, "control: three punches landed")
	check_near(float(drum.cooldown_left()), left - (clock.now - fired_at), "R-47 outside preset 7 the punches do not charge the drum", 3.0 * TICK)
	await finish()
	# The grab on (the default): RMB holds the creep, no strike.
	await start_main(10110, {&"drum/preset": 1.0, &"creep/hp": 5000.0, &"env/count_max": 0.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	var held := await _enemy(&"creep", _ahead(1.5, 0.0))
	await tap(&"grab")
	await game_seconds(0.4)
	var grabber := _weapon(&"is_holding")
	check(grabber != null and bool(grabber.call(&"is_holding")), "§2.5 with grab/enabled 1 RMB grabs, as before")
	check(_strike_hits(held).is_empty(), "§8c.1 with the grab no strike")
	await finish()
	return true


## 4 (R-46): the sign at the boss's door - «отбрось в неё крипа» with the strike.
func test_the_boss_door_says_knock_her_creep_into_her() -> bool:
	if not awaits("strike/windup", "rules 8c.4: the boss's sign"):
		return true
	await start_main(10111, {
		&"grab/enabled": 0.0, &"drum/preset": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0,
		&"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	})
	no_hit_stop()
	var seen := false
	for room in 14:
		await physics_frames(3)
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(5)
		var info: Dictionary = director.call(&"room_info")
		if info.get("type") == &"rest_boss":
			var sign := _boss_sign()
			check(sign.contains("Вахтёрша: крипы и щит — отбрось в неё крипа"), "§8c.4 the door to the boss: «Вахтёрша: крипы и щит — отбрось в неё крипа»: «%s»" % sign)
			check(not sign.contains("швырни"), "§8c.4 no «швырни» with the strike")
			seen = true
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(seen, "control: the walk reached the rest before the boss")
	await finish()
	return true


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## The text over the door that leads to the boss (test_qa_modules7).
func _boss_sign() -> String:
	var names := (Door as Script).get_script_constant_map()
	for key: String in names:
		if not key.begins_with("KIND_"):
			continue
		var door: Node = door_of(names[key])
		if door != null and door.has_method(&"get_label") and String(door.call(&"get_label")).contains("БОСС"):
			return String(door.call(&"get_label"))
	return ""
