## Acceptance of the playtest numbers of task 2, stage A in the run log
## (FightMetrics, d275cb9): an instrument, not a rule of the game. Each number is
## checked against what the test itself played. A number read from the file is
## checked to be there before it is compared (a missing one reads as NaN, and
## every comparison with NaN is false).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
## Weak creeps die of one blow of each kind; nothing hurts the hero by itself.
## grab/cooldown 0: the tests grab again and again (the recharge of rules 2.9 is the grab suite's).
const WEAK := {&"creep/hp": 15.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"psychosis/bonus_max": 0.0, &"grab/cooldown": 0.0}

var run_log: RunLog
var _dir: String = ""


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, WEAK.merged(knobs, true))
	no_hit_stop()
	_dir = OS.get_user_data_dir().path_join("qa_metrics_%d" % OS.get_process_id())
	run_log = main.get(&"run_log") as RunLog
	run_log.directory = _dir
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _end() -> void:
	await finish()
	if not _dir.is_empty():
		for file in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir.path_join(file))
		DirAccess.remove_absolute(_dir)


func _log() -> Dictionary:
	if is_instance_valid(run_log):
		run_log.flush()
	var path := run_log.file_path() if is_instance_valid(run_log) else ""
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _room0() -> Dictionary:
	var rooms: Array = _log().get("rooms", [])
	return rooms[0] if not rooms.is_empty() else {}


## `path` ("a/b") in `data`, or null when any step is missing.
static func dig(data: Dictionary, path: String) -> Variant:
	var at: Variant = data
	for key in path.split("/"):
		if at is not Dictionary or not (at as Dictionary).has(key):
			return null
		at = (at as Dictionary)[key]
	return at


## Checks a number of the file: there, and `wanted` within `tolerance`.
func check_number(data: Dictionary, path: String, wanted: float, label: String, tolerance: float = 0.001) -> void:
	var value: Variant = dig(data, path)
	if value is not float and value is not int:
		check(false, "%s: `%s` is in the log (got %s)" % [label, path, value])
		return
	check_near(float(value), wanted, "%s (%s)" % [label, path], tolerance)


func _punches(count: int, gap: float = 0.3) -> void:
	for i in count:
		await tap(&"punch")
		await game_seconds(gap)


func _dash() -> void:
	Input.action_press(&"dash")
	for i in 4:
		await physics_frames(1)
		if player.is_dashing():
			break
	Input.action_release(&"dash")
	while player.is_dashing():
		await physics_frames(1)


func _grab() -> Grab:
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	return grab


## The verbs: punches, a dash, a grab and a throw. Five changes of verb, the
## longest stretch of punches alone, and the first use of each verb (counted
## from the start of the run, the first of two). The death: who stood near and
## how much health went in the last 3 s.
func test_verbs_switches_the_punch_only_stretch_first_uses_and_the_death() -> bool:
	await _start(3601, {&"creep/hp": 500.0})
	var started := clock.now
	var bag := spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0))
	await physics_frames(2)
	# Punch, punch, punch (0.6 s from the first to the last), a dash, punch, punch.
	await _punches(3)
	await game_seconds(0.4)
	place_player(HERO)
	aim(Vector3.LEFT)
	await _dash()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await game_seconds(0.3)
	await _punches(2)
	await game_seconds(0.5)
	# A grab and a throw, twice: the first use is the first time.
	var first_grab := -1.0
	var first_throw := -1.0
	for i in 2:
		bag.global_position = player.global_position + Vector3(1.3, 0.0, 0.0)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		var grab := await _grab()
		check(grab.is_holding(), "control: grab %d took the creep" % (i + 1))
		if first_grab < 0.0:
			first_grab = clock.now - started
		await game_seconds(0.3)
		await tap(&"grab")
		if first_throw < 0.0:
			first_throw = clock.now - started
		await game_seconds(1.0)
		place_player(HERO)
	var room := _room0()
	check_number(room, "actions/punch", 5.0, "the punches")
	check_number(room, "actions/dash", 1.0, "the dash")
	check_number(room, "actions/grab", 2.0, "the grabs")
	check_number(room, "actions/throw", 2.0, "the throws")
	# punch -> dash -> punch -> grab -> throw -> grab -> throw: 6 changes.
	check_number(room, "switches", 6.0, "the changes of verb")
	# The first stretch: from the first punch to the third (the times they landed).
	var landed := hits_on(bag)
	var stretch: float = landed[2]["t"] - landed[0]["t"] if landed.size() >= 5 else -1.0
	check(landed.size() >= 5, "control: the five punches landed")
	check_number(room, "punch_only_longest_sec", stretch, "the longest stretch of punches alone: the first three", 2.0 * TICK + 0.01)
	# The death: the bag gone; two creeps within 3 m and the killer, one at 5 m;
	# two blows of half the health.
	bag.global_position = Vector3(10.0, 0.0, 5.0)
	await physics_frames(2)
	for at: Vector3 in [Vector3(2.0, 0.0, 0.0), Vector3(0.0, 0.0, 2.5), Vector3(5.0, 0.0, 0.0)]:
		spawn(&"creep", player.global_position + at)
	await physics_frames(2)
	var killer := spawn(&"creep", player.global_position + Vector3(-1.5, 0.0, 0.0))
	await physics_frames(2)
	var hp := player.health.hp
	for i in 2:
		player.hurtbox.take_hit(HitInfo.make(hp / 2.0, HitInfo.KIND_CONTACT, killer))
		if not player.health.is_dead():
			await game_seconds(0.3)
	check(player.health.is_dead(), "control: the hero died")
	await frames(3)
	var log := _log()
	var death: Dictionary = {}
	for event: Dictionary in log.get("events", []):
		if event.get("type", "") == "death":
			death = event
	# Q-9, closed in afea35b: the enemies the run director queued away still count.
	check_number(death, "enemies_within_3m", 3.0, "at the death, the enemies within 3 m (two creeps and the killer)")
	check_number(death, "hp_lost_3s", hp, "the health lost in the last 3 s", 0.01)
	var result: Dictionary = log.get("result", {})
	check_number(result, "first_use_sec/grab", first_grab, "the first grab, from the start of the run", 3.0 * TICK + 0.01)
	check_number(result, "first_use_sec/throw", first_throw, "the first throw", 3.0 * TICK + 0.01)
	check_number(result, "first_use_sec/dash_strike", -1.0, "never a strike out of a dash")
	check_number(result, "first_use_sec/shield", -1.0, "never a living shield")
	await _end()
	return true


## How the killing blow was dealt: one room per method, one kill in it.
func test_kills_by_method() -> bool:
	# The punch: two of 10.
	await _start(3602)
	spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0))
	await physics_frames(2)
	await _punches(2)
	await game_seconds(0.3)
	_check_kill("punch")
	await _end()
	# The strike out of a dash: 15.
	await _start(3603)
	spawn(&"creep", HERO + Vector3(5.0, 0.0, 0.0))
	await physics_frames(2)
	Input.action_press(&"dash")
	for i in 30:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if player.is_dashing():
			await tap(&"punch")
			break
	Input.action_release(&"dash")
	await game_seconds(0.6)
	_check_kill("dash_strike")
	await _end()
	# The throw: 25 on landing.
	await _start(3604)
	spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0))
	await physics_frames(2)
	await _grab()
	await tap(&"grab")
	await game_seconds(1.0)
	_check_kill("throw")
	await _end()
	# The shaft (room 1·1: the shaft x 7.5..10.5, z -7..-4): thrown down it.
	await _start(3605, {&"creep/hp": 500.0})
	place_player(Vector3(9.0, 0.0, -0.5))
	aim(Vector3.FORWARD)
	spawn(&"creep", Vector3(9.0, 0.0, -1.8))
	await physics_frames(2)
	await _grab()
	await tap(&"grab")
	await game_seconds(1.2)
	_check_kill("shaft")
	await _end()
	# The wall: a punch of 10 at 12 m/s into the west wall, the slam's 30+ kills (§8яш.1; was 15).
	await _start(3606, {&"fists/knockback": 12.0})
	var by_wall := spawn(&"creep", Vector3(-12.0 + 0.4 + 0.3, 0.0, 2.0))
	place_player(by_wall.global_position + Vector3.RIGHT * 1.8)
	aim(Vector3.LEFT)
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.6)
	_check_kill("wall")
	await _end()
	# The brute's circle on its own (25 to a creep of 15). Since task 60.2 the brute spares its own
	# by default («Громила задания 60», p. 6): its friendly fire named on (`brute/friendly_fire` 1, «как
	# было») - the record's method is the subject here.
	await _start(3607, {&"brute/damage": 25.0, &"brute/friendly_fire": 1.0})
	var brute := spawn(&"brute", HERO + Vector3(2.0, 0.0, 0.0), true) as Brute
	spawn(&"creep", HERO + Vector3(2.0, 0.0, 2.2))
	for i in 120:
		await physics_frames(1)
		if brute.state == Brute.State.RECOVERY:
			break
	await game_seconds(0.3)
	_check_kill("friendly_brute")
	await _end()
	# The drum: a wave (30).
	await _start(3608)
	spawn(&"creep", HERO + Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	effects.cast(&"wave")
	await game_seconds(0.5)
	_check_kill("drum")
	await _end()
	return true


func _check_kill(method: String) -> void:
	var room := _room0()
	check(deaths.size() == 1, "control: one enemy died (%s): %d" % [method, deaths.size()])
	check_number(room, "kills_by_method/%s" % method, 1.0, "a kill by %s" % method)
	var kills: Variant = room.get("kills_by_method", {})
	var total := 0.0
	if kills is Dictionary:
		for key: String in kills:
			total += float(kills[key])
	check_near(total, 1.0, "and no other method counted it (%s)" % [kills])


## How each grab ended: thrown, held out (3 s), and the rivets the one held took.
func test_grab_fates_and_the_rivets_of_the_shield() -> bool:
	await _start(3609, {&"creep/hp": 500.0, &"shooter/rivet_damage": 1.0})
	var creep := spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0))
	await physics_frames(2)
	await _grab()
	await game_seconds(0.3)
	await tap(&"grab")
	await game_seconds(1.0)
	# Held out: 2.5 s (rules 2.9, D-040).
	creep.global_position = player.global_position + Vector3(1.3, 0.0, 0.0)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var grab := await _grab()
	check(grab.is_holding(), "control: the second grab holds")
	await game_seconds(3.5)
	check(not grab.is_holding(), "control: the hold ran out")
	var room := _room0()
	check_number(room, "grab_fates/throw", 1.0, "one grab ended in a throw")
	check_number(room, "grab_fates/timeout", 1.0, "one ran out")
	await _end()
	# The shield: a held creep turned to a shooter takes its rivets.
	await _start(3610, {&"creep/hp": 500.0, &"shooter/rivet_damage": 1.0})
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var shield := spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0))
	await physics_frames(2)
	while not shooter.is_aiming():
		await physics_frames(1)
	await _grab()
	var until := clock.now + 2.5
	while clock.now < until:
		aim(flat(shooter.muzzle() - player.global_position).normalized())
		await physics_frames(1)
	var took := hits_on(shield).filter(func(h: Dictionary) -> bool: return h["tag"] == Rivet.SHIELD_TAG).size()
	check(took > 0, "control: the shield took rivets: %d" % took)
	room = _room0()
	# Q-11, closed in ffd7ef9: the shield's rivets are counted by their own tag.
	check_number(room, "shield_rivets", took, "the rivets the one held took")
	check_number(room, "shooters/rivets_shield", took, "the shooters' rivets on a shield")
	await _end()
	return true


## For each hit the hero took, how many came within 0.3 s up to it: three at
## once - 1, 2, 3; one alone a second later - 1.
func test_hits_together() -> bool:
	await _start(3611)
	var creep := spawn(&"creep", HERO + Vector3(5.0, 0.0, 0.0))
	await physics_frames(2)
	for i in 3:
		player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT, creep))
	await game_seconds(1.0)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT, creep))
	await physics_frames(2)
	var room := _room0()
	check_number(room, "hits_together/1", 2.0, "two hits came alone (the first of the three, the last)")
	check_number(room, "hits_together/2", 1.0, "one came second of a pair")
	check_number(room, "hits_together/3+", 1.0, "one came third")
	check_number(room, "hits_together_max", 3.0, "three at most at once")
	await _end()
	return true


## The roles: a healer seen, what it healed, the hero's hit on it in its aura; a
## brute hit in its windup and in its jam; a shooter's bursts and rivets.
func test_the_roles() -> bool:
	await _start(3612, {&"creep/hp": 200.0})
	var healer := spawn(&"support", HERO + Vector3(8.0, 0.0, 0.0)) as Support
	var wounded := spawn(&"creep", HERO + Vector3(8.0, 0.0, 3.0))
	await physics_frames(2)
	wounded.health.apply_hit(HitInfo.make(100.0, HitInfo.KIND_AREA))
	await game_seconds(1.0)
	# Rules 8як.18 (3544a65): the beam replaced by an aura (game-developer) - the metric a hit of the
	# hero's on the healer while its aura holds someone (healers/hits_in_aura), was the beam broken.
	check(int(healer.call(&"aura_count")) > 0, "control: the healer's aura holds the wounded one")
	place_player(healer.global_position + Vector3(-1.4, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.3)
	var healed := healer.healed_total
	var room := _room0()
	check_number(room, "healers/seen", 1.0, "one healer seen")
	check_number(room, "healers/hits_in_aura", 1.0, "the hero hit it once while its aura held one")
	check_number(room, "healers/healed", healed, "what it healed", 0.02)
	await _end()
	# The brute: two punches in its jam after «Наскок», one in its circle's windup (task 60.9, «Громила
	# задания 60.9»: no piston of the brute's; its jam is the 0.8 s open after the leap).
	await _start(3613, {&"brute/hp": 2000.0, &"brute/leap_damage": 0.0})
	var brute := spawn(&"brute", HERO + Vector3(4.5, 0.0, 0.0), true) as Brute
	for i in 240:
		await physics_frames(1)
		if brute.state == Brute.State.JAMMED:
			break
	check_eq(brute.state, Brute.State.JAMMED, "control: its «Наскок» landed, it stands open")
	place_player(brute.global_position + Vector3(0.0, 0.0, 1.8))
	aim(Vector3.FORWARD)
	await physics_frames(1)
	await _punches(2)
	check_eq(hits_on(brute).size(), 2, "control: two punches landed while it stood open")
	var spot := player.global_position
	for i in 240:
		place_player(spot)
		await physics_frames(1)
		if brute.state == Brute.State.TELEGRAPH:
			break
	check_eq(brute.state, Brute.State.TELEGRAPH, "control: the hero at its side - it winds up its circle")
	place_player(brute.global_position + flat(spot - brute.global_position).normalized() * 1.8)
	aim_at(brute.global_position)
	await physics_frames(1)
	await tap(&"punch")
	var landed_by := clock.now + 0.5
	while hits_on(brute).size() < 3 and clock.now < landed_by:
		await physics_frames(1)
	check_eq(hits_on(brute).size(), 3, "control: three punches landed (the last %.2f m off it, in its %d)" % [flat_distance(player.global_position, brute.global_position), brute.state])
	room = _room0()
	check_number(room, "brutes/seen", 1.0, "one brute seen")
	check_number(room, "brutes/hits_in_windup", 1.0, "one punch in its windup")
	check_number(room, "brutes/hits_in_jam", 2.0, "two in its jam")
	await _end()
	# The shooter: one burst of 6 at a hero standing still.
	await _start(3614, {&"shooter/rivet_damage": 1.0})
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	while shooter.state != Shooter.State.RELOAD:
		await physics_frames(1)
	await game_seconds(1.0)
	room = _room0()
	check_number(room, "shooters/seen", 1.0, "one shooter seen")
	check_number(room, "shooters/bursts", 1.0, "one burst")
	check_number(room, "shooters/rivets_hero", 6.0, "6 rivets on the hero")
	check_number(room, "shooters/rivets_own", 0.0, "none on its own")
	await _end()
	return true


## The flow: four enemies on their feet; the hero alone, far from all, idles.
func test_the_flow_and_the_idle_time() -> bool:
	await _start(3615, {&"creep/hp": 500.0})
	for i in 4:
		spawn(&"creep", Vector3(6.0 + float(i), 0.0, -5.0))
	place_player(Vector3(-10.0, 0.0, 5.0))
	await game_seconds(1.5)
	var idle: Variant = dig(_room0(), "flow/idle_sec")
	check(idle is float or idle is int, "control: idle_sec is in the log")
	await game_seconds(3.0)
	var room := _room0()
	check_number(room, "flow/alive_max", 4.0, "four enemies on their feet at most")
	check_number(room, "flow/alive_median", 4.0, "and four through the fight")
	# No enemy within 6 m and no action for over a second: 3 s more of idling.
	check_number(room, "flow/idle_sec", float(idle) + 3.0, "idle: 3 s far from all, after the first second", 0.1)
	# Punching the air every 0.5 s: no idle time.
	idle = dig(room, "flow/idle_sec")
	for i in 6:
		await tap(&"punch")
		await game_seconds(0.5)
	check_number(_room0(), "flow/idle_sec", float(idle), "punching the air is no idling", 0.1)
	# An enemy within 6 m: no idle time either.
	spawn(&"creep", player.global_position + Vector3(4.0, 0.0, 0.0))
	await game_seconds(0.5)
	idle = dig(_room0(), "flow/idle_sec")
	await game_seconds(2.0)
	check_number(_room0(), "flow/idle_sec", float(idle), "an enemy within 6 m: no idling", 0.1)
	await _end()
	return true


## Rules 2.18 (d8a03e5): a kill by an object of the room is «the surroundings»
## with the object's name - env_took {panel, pipe, hatch}, a kill by throw_env,
## a grab that ended there.
func test_a_throw_into_a_switchboard_is_counted_with_its_name() -> bool:
	var target: EnvTarget = null
	for run_seed in range(3810, 3830):
		await _start(run_seed, {&"env/count_min": 3.0, &"creep/hp": 500.0})
		for found in EnvTargets.targets(arena):
			if found.kind == EnvTarget.KIND_PANEL:
				target = found
		if target != null:
			break
		await _end()
	check(target != null, "control: a room with a switchboard")
	if target == null:
		return true
	var inward := Vector3(target.inward.x, 0.0, target.inward.y).normalized()
	var spot := Vector3(target.global_position.x, 0.0, target.global_position.z)
	place_player(spot + inward * 4.0)
	aim(-inward)
	spawn(&"creep", spot + inward * 2.7)
	await physics_frames(2)
	await _grab()
	await tap(&"grab")
	await game_seconds(0.8)
	check_eq(deaths.size(), 1, "control: the switchboard took the creep")
	var room := _room0()
	check_number(room, "env_took/panel", 1.0, "§2.18 counted under the object's name")
	check_number(room, "env_took/pipe", 0.0, "not under another")
	check_number(room, "kills_by_method/throw_env", 1.0, "§2.18 a kill by the surroundings")
	check_number(room, "kills_by_method/throw", 0.0, "not a plain throw")
	check_number(room, "grab_fates/throw_env", 1.0, "the grab ended in the surroundings")
	await _end()
	return true
