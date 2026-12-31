## §12.7, the profile's record: a room's counters R1-R7 agree with its own sums, the overkill apart; its
## events E1-E9 one valid JSON line a room in run_<stamp>_seed<seed>_ev.jsonl; an enemy's attack State an attempt
## with its distance; the strike's row its own blows; the tier's records carry level and t.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")
const PROFILE := preload("res://run/run_log_profile.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

var _dir: String = ""
var _log: RunLog
var _player: Player
var _director: DirectorStub
var _others: Array[Node] = []


## What the run director is to the log (test_run_summary36's few signals).
class DirectorStub:
	extends "res://run/run_live.gd"

	signal run_ended(summary: RunSummary)
	signal restart_requested(run_seed: int)

	func enter(room: int) -> void:
		run.room = room
		room_started.emit(Contracts.room({"level": 1, "room": room, "rooms": 6, "levels": 2, "fight": true, "kind": &"fight", "choice": false, "layout": &"open", "waves": 2}))


func cleanup() -> void:
	if is_instance_valid(_log):
		_log.free()
	for node in _others:
		if is_instance_valid(node):
			node.free()
	_others.clear()
	if _dir != "" and DirAccess.dir_exists_absolute(_dir):
		for file in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir.path_join(file))
		for sub in DirAccess.get_directories_at(_dir):
			for file in DirAccess.get_files_at(_dir.path_join(sub)):
				DirAccess.remove_absolute(_dir.path_join(sub).path_join(file))
			DirAccess.remove_absolute(_dir.path_join(sub))
		DirAccess.remove_absolute(_dir)
	super()


func _begin() -> void:
	_dir = ProjectSettings.globalize_path("user://test_run_log_profile63_%d" % Time.get_ticks_usec())
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var controller := DrumController.new()
	add_node(controller)
	_director = DirectorStub.new()
	_director.run = RunState.start(6363)
	add_node(_director)
	_log = RunLog.new()
	_log.directory = _dir
	add_node(_log)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6363
	controller.setup(rng)
	_log.setup(_director, controller, _player)
	_director.enter(1)


## An enemy of `role` (out of the tree) with `hp` of `most`, a blow's source or its victim.
func _enemy(role: StringName, hp: float = 100.0, most: float = 100.0, script: GDScript = null) -> Enemy:
	var enemy: Enemy = script.new() if script != null else Enemy.new()
	enemy.role = role
	enemy.health = Health.new()
	enemy.health.max_hp = most
	enemy.health.hp = hp
	_others.append(enemy)
	_others.append(enemy.health)
	return enemy


## A creep in the room standing still far off, `role` and `hp` of `most` (a blow's victim: the
## hero's look reads where it stands).
func _victim(role: StringName, hp: float, most: float) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	add_node(enemy)
	enemy.global_position = Vector3(8.0, 0.0, 8.0)
	enemy.set_physics_process(false)
	enemy.role = role
	enemy.health.max_hp = most
	enemy.health.hp = hp
	return enemy


func _blow(victim: Enemy, amount: float, left: float, tag: StringName = &"", kind: StringName = HitInfo.KIND_MELEE) -> void:
	victim.health.hp = left
	Events.enemy_hit.emit(victim, HitInfo.make(amount, kind, _player if kind == HitInfo.KIND_MELEE else null, Vector3.FORWARD, 0.0, tag))


func _lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var path: String = _log._profile.ev_path()
	check(FileAccess.file_exists(path), "§12.7 the events' file beside the run's: %s" % path.get_file())
	var text := FileAccess.get_file_as_string(path)
	check(not text.contains("\t"), "no tabs")
	for line in text.strip_edges().split("\n"):
		var parsed: Variant = JSON.parse_string(line)
		check(parsed is Dictionary, "§12.7 each line valid JSON: %s" % line.left(60))
		if parsed is Dictionary:
			out.append(parsed)
	return out


## §12.7: a room's blows by tag sum to its damage_dealt; the attacks' hits to its
## hits_taken_by; the blocked and the i-frames' apart; the events' file - its head
## and a line for the room, the rows as many as the blows.
func test_the_counters_agree_and_the_events_are_written() -> bool:
	_begin()
	await physics_frames(2)
	var creep := _victim(&"creep", 100.0, 100.0)
	_blow(creep, 12.0, 88.0)
	_blow(creep, 15.0, 73.0, Fists.FINISHER_TAG)
	var weak := _victim(&"shooter", 40.0, 40.0)
	_blow(weak, 30.0, 10.0)
	_blow(weak, 25.0, 0.0, Fists.FINISHER_TAG)
	_blow(creep, 40.0, 33.0, &"wave", HitInfo.KIND_DRUM)
	# A wall's blow the hero's push dealt: melee, his, no fist's.
	_blow(creep, 30.0, 3.0, &"wall")
	var striker := _enemy(&"creep")
	for amount in [10.0, 6.0]:
		_player.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, striker))
		_player.health.invulnerable = false
	Events.hit_blocked.emit(HitInfo.make(9.0, HitInfo.KIND_MELEE, striker), &"casing")
	await physics_frames(2)
	_director.enter(2)
	await physics_frames(1)
	var room: Dictionary = _log.snapshot()["rooms"][0]
	var by_tag: Dictionary = room["by_tag"]
	var summed := 0.0
	for tag: String in by_tag:
		summed += float(by_tag[tag][1])
	var dealt := 0.0
	for source: String in room["damage_dealt"]:
		dealt += float(room["damage_dealt"][source])
	check_near(summed, dealt, "§12.7 R2 the blows by tag sum to damage_dealt: %s" % by_tag, 0.01)
	check_eq(by_tag.get("punch", [])[0] if by_tag.has("punch") else 0, 2, "R2 two of the series' punches (no tag: punch)")
	check_near(float(by_tag.get("finisher", [0, 0.0, 0.0])[2]), 15.0, "R2 the overkill apart: 25 on 10 left", 0.01)
	check_eq(by_tag.get("wave", [])[0] if by_tag.has("wave") else 0, 1, "R2 the drum's by its module's tag")
	var attacks: Dictionary = room["attacks"]
	check_eq(int(attacks.get("creep_lunge", [0, 0])[1]), int(room["hits_taken_by"].get("creep_lunge", -1)), "§12.7 R5 the attacks' hits are hits_taken_by's")
	check_eq(room["blocked"]["casing"], [1, 9.0], "R4 «Панцирь» took one of 9")
	check(room.has("held") and room["held"].has("scales"), "R1 what he held as the room began")
	check(room.has("sec") and room.has("dash") and room.has("swings_hit_recharging") and room.has("drum_denied"), "R3, R6, R7 there")
	var lines := _lines()
	check_eq(lines.size(), 2, "§12.7 the head and one line for the closed room")
	if lines.size() == 2:
		check_eq(int(lines[0].get("ev_format", 0)), PROFILE.FORMAT, "the head: its format")
		check(lines[0]["cols"].has("fist") and lines[0]["cols"].has("hit_in"), "the head: the streams' columns")
		var rows: Dictionary = lines[1]["rows"]
		var codes: Array = lines[1]["codes"]
		check_eq((rows["fist"] as Array).size(), 4, "§12.7 E1 a row a fist's blow (the drum's not)")
		check_eq((rows["hit_in"] as Array).size(), 3, "E5 a row a blow on him, the blocked one too")
		var bys: Array = (rows["hit_in"] as Array).map(func(row: Array) -> int: return int(row[5]))
		check_eq(bys, [PROFILE.BY_HEALTH, PROFILE.BY_HEALTH, PROFILE.BY_CASING], "E5 what took each")
		var attack: Array = rows["hit_in"][0]
		check_eq(codes[int(attack[1])], "creep_lunge", "a code is its word's place in codes")
		check_eq(int(lines[1]["room"]), 1, "the line of room 1")
		check(not (rows["psy"] as Array).is_empty(), "E7 psychosis and its floor every second")
		var blows: Array = rows.get("blow", [])
		check_eq(blows.size(), 2, "task 63.4: the drum's blow in its own stream, with its time; task 65.3: the wall's too")
		if blows.size() == 2:
			check_eq(codes[int(blows[0][1])], "wave", "its tag")
			check_near(float(blows[0][2]), 40.0, "its damage", 0.01)
			check_eq(codes[int(blows[1][1])], "wall", "task 65.3: a wall's blow of the hero's push - no row of E1's")
			check_near(float(blows[1][2]), 30.0, "its damage", 0.01)
	return true


## R1: a room's `held` says of each augment of the drum how many times it was taken flashed and what a shot costs for
## all of them - a place flashed by no choice of a card (a chrome lover's card does it) is seen from the next room on.
func test_the_flashed_takings_of_a_room() -> bool:
	_begin()
	var drum := _log.drum_controller.drum
	var passive := ModuleDb.own_passives(&"rail")[0]
	check(drum.choose_own(&"rail") and _log.drum_controller.install(0, passive) == ModuleDb.NONE, "control: a chamber and a passive")
	await physics_frames(2)
	check(drum.flash(&"rail") and drum.flash(passive) and drum.flash(passive), "control: flashed in the room")
	_director.enter(2)
	await physics_frames(2)
	_director.enter(3)
	await physics_frames(1)
	var rooms: Array = _log.snapshot()["rooms"]
	var clean: Dictionary = rooms[0]["held"]
	var held: Dictionary = rooms[1]["held"]
	check_eq([clean["chambers"], clean["flash_price"]], [[["rail", false, 0], [String(passive), false, 0]], 0.0], "the room began clean")
	check_eq(held["chambers"], [["rail", false, 1], [String(passive), false, 2]], "the next one: each its takings")
	var price: float = held["flash_price"]
	check_near(price, PsychosisLoop.flash_price(3), "the price of a shot, all three", 0.001)
	return true


## The strong strike's blows land before Strike.struck - their damage is its own row's, not the row
## before (nor lost).
func test_the_strike_row_has_its_blows() -> bool:
	_begin()
	await physics_frames(2)
	var creep := _victim(&"creep", 100.0, 100.0)
	_blow(creep, 20.0, 80.0, Strike.TAG)
	_blow(creep, 12.0, 68.0, Strike.TAG)
	_log._profile._on_struck(2, 0)
	_blow(creep, 5.0, 63.0, Strike.TAG)
	_log._profile._on_struck(1, 0)
	await physics_frames(2)
	_director.enter(2)
	await physics_frames(1)
	var lines := _lines()
	check_eq(lines.size(), 2, "the head and the room")
	if lines.size() != 2:
		return true
	var strikes: Array = lines[1]["rows"].get("strike", [])
	check_eq(strikes.size(), 2, "two strikes")
	# The row's columns by the head's names (§12.7: the head says each stream's columns).
	var cols: Array = lines[0]["cols"].get("strike", [])
	var damage := cols.find("damage")
	var crowd := cols.find("crowd")
	check(damage >= 0 and crowd >= 0, "control: the head names the strike's damage and crowd")
	if strikes.size() == 2 and damage >= 0 and crowd >= 0:
		check_near(float(strikes[0][damage]), 32.0, "§12.7 E4 the first strike's damage: its two blows", 0.01)
		check_near(float(strikes[1][damage]), 5.0, "the second's: its one", 0.01)
		check(strikes[0][crowd] is Array, "E4 the crowd as it struck")
	return true


## §8яу.54: a click of the wheel - its row in `click` (by Q or by itself, the chamber that stood, how long,
## F's shots on it); the room's `wheel` [clicks, by Q]; a settling off a passive chamber no click; a room
## with none has no `wheel`.
func test_the_wheel_s_clicks_are_written() -> bool:
	_begin()
	await physics_frames(2)
	var drum: DrumController = _log.drum_controller
	drum.wheel_clicked.emit({"from": 0, "to": 2, "module": &"wave", "stood": 14.5, "shots": 2, "q": false})
	drum.wheel_clicked.emit({"from": 1, "to": 2, "settled": true})
	drum.wheel_clicked.emit({"from": 2, "to": 0, "module": &"chain", "stood": 3.25, "shots": 0, "q": true})
	_director.enter(2)
	await physics_frames(2)
	_director.enter(3)
	await physics_frames(1)
	var rooms: Array = _log.snapshot()["rooms"]
	check_eq(rooms[0].get("wheel", []), [2, 1], "§8яу.54 the room's clicks: 2, of them 1 by Q")
	check(rooms.size() > 1 and not rooms[1].has("wheel"), "a room with no click: no key")
	var lines := _lines()
	check(lines.size() >= 2 and lines[0]["cols"].has("click"), "the head names the stream")
	if lines.size() < 2:
		return true
	var codes: Array = lines[1]["codes"]
	var rows: Array = lines[1]["rows"].get("click", [])
	check_eq(rows.size(), 2, "§8яу.54 a row a click, the settling none")
	if rows.size() == 2:
		check_eq([int(rows[0][1]), codes[int(rows[0][2])], float(rows[0][3]), int(rows[0][4])], [0, "wave", 14.5, 2], "by itself: the wave stood 14.5 s, 2 shots")
		check_eq([int(rows[1][1]), codes[int(rows[1][2])], int(rows[1][4])], [1, "chain", 0], "by Q: «chain», no shot")
	return true


## An attempt carries the attacker's way to the hero.
func test_an_attempt_carries_its_distance() -> bool:
	_begin()
	await physics_frames(2)
	_log._profile._tried("creep_lunge", 3.5)
	_director.enter(2)
	await physics_frames(1)
	var lines := _lines()
	check_eq(lines.size(), 2, "the head and the room")
	if lines.size() == 2:
		var tries: Array = lines[1]["rows"].get("try", [])
		check_eq(tries.size(), 1, "one attempt")
		if tries.size() == 1:
			check_near(float(tries[0][2]), 3.5, "E9 its distance", 0.01)
	return true


## §12.7: an enemy entering a State of an attack tries it - named as attack_of names its blow.
func test_the_attempts_by_state() -> bool:
	var cases := [
		[Creep, &"creep", "WINDUP", "creep_lunge"], [Creep, &"creep", "CIRCLE", ""],
		[Shock, &"shock", "WINDUP", "shock_lunge"],
		[Brute, &"brute", "TELEGRAPH", "brute_circle"], [Brute, &"brute", "PISTON", "brute_piston"],
		[Brute, &"brute", "CHARGE_WINDUP", "brute_charge"], [Brute, &"brute", "CHARGE", ""],
		[Loader, &"loader", "CHARGE_WINDUP", "loader_ram"],
		[Shooter, &"shooter", "AIM", "shooter_rivet"], [Shooter, &"shooter", "WINDUP", "shooter_bottle"],
		[Typist, &"typist", "AIM", "typist_letter"],
		[Welder, &"welder", "AIM", "welder_beam"], [Jumper, &"jumper", "LEAP", "jumper_area"],
		[Kamikaze, &"kamikaze", "LIT", "kamikaze_kamikaze_blast"], [Kamikaze, &"kamikaze", "CHASE", ""],
	]
	for row: Array in cases:
		var enemy := _enemy(row[1], 10.0, 10.0, row[0])
		# It enters the state: the body names the attack it begins (Actor.attack_tried).
		var script: GDScript = row[0]
		var state_name: String = row[2]
		enemy.set(&"state", _state_value(script, state_name))
		check_eq(PROFILE.try_of(enemy, row[2]), row[3], "§12.7 R5 %s entering %s" % [row[1], row[2]])
	return true


## The value of State `name` of `script`'s enum (its own or its base's).
static func _state_value(script: GDScript, name: String) -> int:
	while script != null:
		var states: Variant = script.get_script_constant_map().get("State")
		if states is Dictionary:
			var value: int = (states as Dictionary)[name]
			return value
		script = script.get_base_script() as GDScript
	return -1


## The Trio's attempt is named by the blow she winds up, as attack_of names its hit - the mop tried and the
## mop landed are one row of attempts/hits. Red on the old code: «boss_windup» for each.
func test_the_trio_s_attempts_named_as_her_hits() -> bool:
	for row: Array in [[Boss.MOP, "WINDUP", HitInfo.TAG_MOP], [Boss.LADLE, "WINDUP", Boss.LADLE_TAG],
			[Boss.SLAM, "WINDUP", Boss.SLAM_TAG], [Boss.BOIL, "WINDUP", Boss.BOIL_TAG],
			[Boss.CHARGE, "CHARGE", HitInfo.TAG_CHARGE], [Boss.LUNGE, "LUNGE", &"lunge"],
			[Boss.KNIVES, "WINDUP", &"knife"], [Boss.COLLAPSE, "WINDUP", &"chunk"]]:
		var boss := _enemy(&"boss", 100.0, 100.0, Boss)
		(boss as Boss).attack = row[0]
		(boss as Boss).state = Boss.State[row[1]]
		var tried := PROFILE.try_of(boss, row[1])
		var landed := RunLog.attack_of(HitInfo.make(10.0, HitInfo.KIND_MELEE, boss, Vector3.FORWARD, 0.0, row[2]))
		check_eq(tried, landed, "63.4 her %s: tried and landed under one name" % row[0])
	var idle := _enemy(&"boss", 100.0, 100.0, Boss)
	check_eq(PROFILE.try_of(idle, "RECOVERY"), "", "no attempt out of a blow's state")
	return true


## The tier's choices carry their tier and game second.
func test_the_choices_carry_tier_and_time() -> bool:
	_begin()
	await physics_frames(3)
	var item: Dictionary = _log._choices._choice_item("upgrade", [&"serum"] as Array[StringName])
	check_eq(int(item.get("tier", -1)), 1, "§12.7 a choice's tier")
	check(float(item.get("t", -1.0)) > 0.0, "and its game second: %s" % item.get("t"))
	return true


## Engineering §11.4: the profile's tick is on the frame's path - with 12 enemies about it takes well
## under a millisecond a frame (a fight's frame is 16.7 ms).
func test_the_tick_is_cheap() -> bool:
	_begin()
	for index in 12:
		var enemy := _victim(&"creep", 30.0, 30.0)
		enemy.global_position = Vector3(index - 6.0, 0.0, 4.0)
		enemy.add_to_group(Groups.ENEMIES)
	await physics_frames(2)
	var started := Time.get_ticks_usec()
	for frame in 300:
		_log._profile.tick(1.0 / 60.0, true)
	var each := float(Time.get_ticks_usec() - started) / 300.0 / 1000.0
	check(each < 0.5, "§7.3 the profile's tick: %.3f ms a frame with 12 enemies" % each)
	print("profile tick: %.3f ms" % each)
	return true
