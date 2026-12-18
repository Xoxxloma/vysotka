## The run (rules, section 8): two levels of six rooms, doors, rest, healing, elites and loot.
extends TestCase

const SOURCE := &"test_run_director"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const MAIN_SCENE := preload("res://main.tscn")
const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"
## The table of the rules (section 8, D-038: the table the author chose in his
## blind session, `level/waves_set` = 1): WAVES[level - 1][room - 1] is the
## waves of a fight room as {role: count}. A shooter takes the place of one
## creep in every wave of 3 creeps or more, from 1·4 on and on all of level 2.
const WAVES: Array[Array] = [
	[
		[{C: 3}, {C: 4}],
		[{C: 4}, {C: 4}],
		[{B: 1}, {B: 1, C: 3}],
		[{C: 3, T: 1}, {B: 1, C: 2, T: 1}],
		[{S: 1, C: 2}, {S: 1, B: 1, C: 2, T: 1}],
		[{C: 4, T: 1}, {S: 1, B: 1, C: 3, T: 1}],
	],
	[
		[{S: 1, C: 3, T: 1}, {B: 1, C: 3, T: 1}],
		[{C: 4, T: 1}, {S: 1, B: 1, C: 2, T: 1}],
		[{B: 1, C: 2, T: 1}, {B: 1, S: 1, C: 3, T: 1}],
		[{S: 1, C: 4, T: 1}, {B: 2, C: 2, T: 1}],
		[{S: 2, C: 3, T: 1}, {B: 2, C: 2, T: 1}],
		[{S: 1, C: 5, T: 1}, {B: 1, S: 2, C: 2, T: 1}, {B: 2, S: 1, C: 3, T: 1}],
	],
]
## The first three elite places of each level, as "level.room.wave.role".
const ELITES: Array[String] = [
	"1.2.2.creep", "1.3.2.creep", "1.5.2.brute",
	"2.1.2.brute", "2.3.2.support", "2.5.1.creep",
]

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _drum: DrumController
var _states: Array[RunDirector.State] = []
var _rooms: Array[Dictionary] = []
var _ended: Array[Dictionary] = []
var _doors: Array = []
var _offers: Array[StringName] = []
var _log: PackedStringArray = []
var _wave_roles: Array[Dictionary] = []
var _elites_seen: Array[String] = []
## elites_ahead() when a module dropped, and what the rules expect then ("got/wanted").
var _ahead_at_drop: PackedStringArray = []
var _drop_expect: int = -1


## Stand-in for the player: a body with Health and the control switch.
class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		add_to_group(&"player")
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func _build(with_drum: bool = true) -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	Tuning.remove_modifiers(SOURCE)
	# No waiting in tests: enemies are killable at once and rooms clear at once.
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		C: StubEnemy.make_scene(C, "Крип"),
		B: StubEnemy.make_scene(B, "Громила"),
		S: StubEnemy.make_scene(S, "Поддержка"),
	}
	_director.setup(_arena, _player, _waves, scenes)
	_drum = null
	if with_drum:
		_drum = DrumController.new()
		add_node(_drum)
		_director.bind_drum(_drum)
	_states = []
	_rooms = []
	_ended = []
	_doors = []
	_offers = []
	_log = PackedStringArray()
	_wave_roles = []
	_elites_seen = []
	_ahead_at_drop = PackedStringArray()
	_drop_expect = -1
	_director.state_changed.connect(_on_state)
	_director.room_started.connect(_on_room)
	_director.run_ended.connect(_on_ended)
	_director.doors_opened.connect(_on_doors)
	_director.install_offered.connect(_on_offer)
	_waves.wave_started.connect(_on_wave)
	Events.module_resolved.connect(_on_resolved)
	Events.caption_requested.connect(_on_caption)
	Events.door_taken.connect(_on_door_taken)
	Events.player_healed.connect(_on_healed)
	Events.module_dropped.connect(_on_dropped)


func _teardown() -> void:
	Events.module_resolved.disconnect(_on_resolved)
	Events.caption_requested.disconnect(_on_caption)
	Events.door_taken.disconnect(_on_door_taken)
	Events.player_healed.disconnect(_on_healed)
	Events.module_dropped.disconnect(_on_dropped)
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)


# Methods, not lambdas stored on the test: a lambda that captures the test would
# keep it alive in a reference cycle.
func _on_state(state: RunDirector.State) -> void:
	_states.append(state)


func _on_room(info: Dictionary) -> void:
	_rooms.append(info)


func _on_ended(summary: Dictionary) -> void:
	_ended.append(summary)


func _on_doors(kinds: Array[StringName]) -> void:
	_doors.append(kinds.duplicate())


func _on_offer(id: StringName) -> void:
	_offers.append(id)


func _on_resolved(id: StringName, action: StringName, chamber: int) -> void:
	_log.append("resolved:%s:%s:%d" % [id, action, chamber])


func _on_caption(text: String, kind: StringName) -> void:
	_log.append("caption:%s:%s" % [text, kind])


func _on_door_taken(kind: StringName) -> void:
	_log.append("door:%s" % kind)


func _on_healed(amount: float) -> void:
	_log.append("healed:%d" % roundi(amount))


func _on_dropped(_pickup: Node3D) -> void:
	_log.append("dropped")
	if _drop_expect >= 0:
		_ahead_at_drop.append("%d/%d" % [_director.elites_ahead(), _drop_expect])


## What the wave that has just begun is made of, and which of its enemies are elites.
func _on_wave(index: int, _total: int) -> void:
	var roles: Dictionary = {}
	for enemy in _waves.get_enemies():
		var role: StringName = enemy.get(&"role")
		roles[role] = roles.get(role, 0) + 1
		if enemy.get(&"is_elite"):
			_elites_seen.append("%d.%d.%d.%s" % [_director.run.level, _director.run.room, index + 1, role])
	_wave_roles.append(roles)


func _kill_wave() -> int:
	var killed := 0
	for enemy in _waves.get_enemies():
		var health := enemy.get_node(^"Health") as Health
		if health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE)):
			killed += 1
	return killed


## Kills wave after wave until the room is no longer fought. Returns the kills.
func _clear_room() -> int:
	var killed := 0
	for step in 40:
		if _director.state != RunDirector.State.FIGHT:
			break
		killed += _kill_wave()
		await physics_frames(2)
	return killed


## Walks the player through the open door of `kind`.
func _take_door(kind: StringName) -> bool:
	for door in _arena.get_doors():
		if door.is_open() and door.kind == kind:
			door.entered.emit(kind)
			await physics_frames(2)
			return true
	failures.append("no open door of kind `%s`" % kind)
	return false


## Clears rooms and takes doors (the fight one at a choice) until `level`.`room` has begun.
func _go_to(level: int, room: int) -> void:
	for step in 12:
		if _director.run.level == level and _director.run.room == room:
			return
		await _clear_room()
		var kinds: Array = _doors[_doors.size() - 1]
		await _take_door(Door.KIND_FIGHT if kinds.has(Door.KIND_FIGHT) else Door.KIND_NEXT)
	failures.append("room %d.%d was never reached" % [level, room])


func _labels() -> PackedStringArray:
	var out := PackedStringArray()
	for door in _arena.get_doors():
		if door.is_open():
			out.append(door.get_label())
	return out


func _elite(role: StringName, at: Vector3 = Vector3.ZERO) -> Node3D:
	var enemy: Node3D = StubEnemy.new()
	enemy.set(&"role", role)
	enemy.call(&"make_elite")
	enemy.position = at
	add_node(enemy)
	return enemy


## Reports the death of a fresh elite of `role`; the director rolls its loot.
func _elite_dies(role: StringName, at: Vector3 = Vector3.ZERO, tag: StringName = &"") -> void:
	var enemy := _elite(role, at)
	Events.enemy_died.emit(enemy, HitInfo.make(999.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, tag))
	enemy.queue_free()


func test_run_is_two_levels_of_six_rooms_with_the_waves_of_the_rules() -> bool:
	_legacy_set()
	_build()
	check_eq(_director.state, RunDirector.State.IDLE, "idle before a run")
	_old_levels()
	_director.begin(42)
	var kills := 0
	var expected_kills := 0
	for level in [1, 2]:
		for room in [1, 2, 3, 4, 5, 6]:
			var label := "%d.%d" % [level, room]
			check_eq(_director.state, RunDirector.State.FIGHT, "%s: a fight" % label)
			var info := _director.room_info()
			check_eq(info["level"], level, "%s: level" % label)
			check_eq(info["room"], room, "%s: room" % label)
			check_eq(info["rooms"], 6, "%s: six rooms in a level" % label)
			check_eq(info["fight"], true, "%s: a fight room" % label)
			check(_arena.layout.has_shaft(), "%s: the room has a lift shaft" % label)
			var table: Array = WAVES[level - 1][room - 1]
			check_eq(info["waves"], table.size(), "%s: number of waves" % label)
			kills += await _clear_room()
			# The first wave was recorded when the room began, the others as they came.
			var seen := _wave_roles.duplicate()
			_wave_roles.clear()
			check_eq(seen.size(), table.size(), "%s: every wave came" % label)
			for index in mini(seen.size(), table.size()):
				var wanted_wave: Dictionary = table[index]
				check_eq(seen[index].size(), wanted_wave.size(), "%s: wave %d has the roles of the rules" % [label, index + 1])
				for role: StringName in wanted_wave:
					check_eq(seen[index].get(role, 0), wanted_wave[role], "%s: wave %d, %s" % [label, index + 1, role])
					expected_kills += wanted_wave[role]
			if level == 2 and room == 6:
				break
			check_eq(_director.state, RunDirector.State.CLEARED, "%s: cleared" % label)
			var kinds: Array = _doors[_doors.size() - 1]
			if room == 3:
				check_eq(kinds, [Door.KIND_REST, Door.KIND_FIGHT] as Array[StringName], "%s: two doors after the third room" % label)
				await _take_door(Door.KIND_FIGHT)
			else:
				check_eq(kinds, [Door.KIND_NEXT] as Array[StringName], "%s: one door" % label)
				await _take_door(Door.KIND_NEXT)
	check_eq(_director.state, RunDirector.State.VICTORY, "clearing 2.6 wins the run")
	check_eq(kills, expected_kills, "every enemy of the table was spawned and killed")
	check_eq(_rooms.size(), 12, "room_started twelve times")
	var unique: Array[String] = []
	for entry in _elites_seen:
		if not unique.has(entry):
			unique.append(entry)
	unique.sort()
	var wanted := ELITES.duplicate()
	wanted.sort()
	check_eq(unique, wanted, "three elites a level, where the rules put them")
	check_eq(_ended.size(), 1, "run_ended is emitted once")
	if _ended.size() == 1:
		var summary := _ended[0]
		for key: String in ["victory", "level", "room", "rooms", "seed", "killer", "time_sec", "kills", "scrap", "rest_taken"]:
			check(summary.has(key), "summary has `%s`" % key)
		check(summary["victory"], "summary says victory")
		check_eq(summary["level"], 2, "summary level")
		check_eq(summary["room"], 6, "summary room")
		check_eq(summary["rooms"], 6, "summary rooms")
		check_eq(summary["seed"], 42, "summary seed")
		check_eq(summary["kills"], expected_kills, "summary kills")
		check_eq(summary["rest_taken"], 0, "no rest was taken")
	check(not _player.control_enabled, "the player stands still on the end screen")
	_teardown()
	return true


## Elites of `level` the rules' table (ELITES, three a level) still has for a player
## in `room` who has killed its first `waves_killed` waves: the ones of later waves
## of the room, and the ones of the rooms ahead, but not of the room behind the two
## doors before it is chosen.
func _elites_by_the_rules(level: int, room: int, waves_killed: int) -> int:
	var count := 0
	for entry in ELITES:
		var parts := entry.split(".")
		if int(parts[0]) != level:
			continue
		var at_room := int(parts[1])
		var at_wave := int(parts[2])
		if at_room == room and at_wave > waves_killed:
			count += 1
		elif at_room > room and at_room != 4:
			count += 1
	return count


func test_elites_ahead_counts_the_elites_of_the_level_not_killed_yet() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	check_eq(_director.elites_ahead(), 0, "no run, no elites")
	_old_levels()
	_director.begin(42)
	for level in [1, 2]:
		for room in [1, 2, 3, 4, 5, 6]:
			var label := "%d.%d" % [level, room]
			var waves: int = WAVES[level - 1][room - 1].size()
			for killed in waves:
				check_eq(_director.elites_ahead(), _elites_by_the_rules(level, room, killed),
					"%s with %d wave(s) killed" % [label, killed])
				_drop_expect = _elites_by_the_rules(level, room, killed + 1)
				_kill_wave()
				_drop_expect = -1
				await physics_frames(2)
			check_eq(_director.state, RunDirector.State.CLEARED if not (level == 2 and room == 6) else RunDirector.State.VICTORY,
				"control: %s is cleared" % label)
			check_eq(_director.elites_ahead(), _elites_by_the_rules(level, room, waves), "%s cleared" % label)
			if level == 2 and room == 6:
				break
			var kinds: Array = _doors[_doors.size() - 1]
			await _take_door(Door.KIND_FIGHT if kinds.has(Door.KIND_FIGHT) else Door.KIND_NEXT)
	check_eq(_ahead_at_drop.size(), 6, "control: each of the six elites dropped a module")
	for entry in _ahead_at_drop:
		var parts := entry.split("/")
		check_eq(parts[0], parts[1], "the elite that has just dropped a module is dead and not counted (got/wanted %s)" % entry)
	_teardown()
	return true


func test_elites_ahead_skips_the_rest_and_follows_level_elites() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, RunDirector.ELITES_KEY, Tuning.Op.SET, 5.0)
	_old_levels()
	_director.begin(42)
	# Rules §8, five places on the first level: 1·2 waves 1 and 2, 1·3 wave 2, 1·5 wave 2 twice.
	check_eq(_director.elites_ahead(), 5, "five elites on the first level at level/elites 5")
	await _go_to(1, 3)
	check_eq(_director.elites_ahead(), 3, "in 1·3: its own and the two of 1·5")
	await _clear_room()
	check_eq(_director.elites_ahead(), 2, "1·3 cleared: the two of 1·5; the room behind the doors is not counted")
	await _take_door(Door.KIND_REST)
	check_eq(_director.room_info()["kind"], LevelTable.REST, "control: the rest room")
	check_eq(_director.elites_ahead(), 2, "the rest room has none of its own")
	await _take_door(Door.KIND_NEXT)
	check_eq(_director.elites_ahead(), 2, "1·5: both still to come")
	await _clear_room()
	check_eq(_director.elites_ahead(), 0, "1·5 cleared: none left on the level")
	_waves.stop()
	_teardown()
	_build()
	_old_levels()
	_director.begin(42, 2)
	check_eq(_director.elites_ahead(), 3, "a run that starts on the second level counts the second level's three")
	_waves.stop()
	_teardown()
	return true


func test_states_and_signals_are_named_as_the_architecture_says() -> bool:
	_legacy_set()
	for state_name: String in ["FIGHT", "CLEARED", "INSTALL", "DEAD", "VICTORY"]:
		check(RunDirector.State.has(state_name), "state %s exists" % state_name)
	var director := RunDirector.new()
	for signal_name: StringName in [&"room_started", &"doors_opened", &"install_offered", &"run_ended", &"state_changed"]:
		check(director.has_signal(signal_name), "signal %s exists" % signal_name)
	for method: StringName in [&"install", &"scrap", &"leave", &"offered_module", &"is_install_used", &"bind_drum"]:
		check(director.has_method(method), "method %s exists" % method)
	director.free()
	return true


func test_numbers_come_from_the_rules() -> bool:
	_legacy_set()
	_build()
	var expected: Dictionary[StringName, float] = {
		&"room/heal": 0.0, &"level/heal": 25.0, &"rest/heal": 0.0,  # 79.8: rest/heal 0 (was 30).
		&"loot/module_chance": 0.6, &"run/start_level": 1.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	_teardown()
	return true


func test_cleared_room_heals_nothing_and_opens_the_door() -> bool:
	_legacy_set()
	_build()
	_old_levels()
	_director.begin(7)
	for door in _arena.get_doors():
		check(not door.is_open(), "doors are closed while the room is fought")
	check(_arena.get_doors().size() >= 2, "the room has two door places")
	_player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	await _clear_room()
	check_eq(_director.state, RunDirector.State.CLEARED, "the room is cleared")
	# Rules (D-038): a cleared fight room heals nothing.
	check_near(_player.health.hp, 50.0, "50 hp, nothing added")
	var healed := false
	for line in _log:
		healed = healed or line.begins_with("healed:")
	check(not healed, "no Events.player_healed")
	check_eq(_doors, [[Door.KIND_NEXT]], "doors_opened names one door further")
	check_eq(_labels(), PackedStringArray(["ДАЛЬШЕ"]), "it is signed ДАЛЬШЕ")
	check(_arena.get_doors()[0].is_open() and not _arena.get_doors()[1].is_open(), "the single door stands on the first place")
	check(_player.control_enabled, "the player walks on by himself")
	await physics_frames(10)
	check_eq(_director.run.room, 1, "nothing happens until he walks into the door")
	await _take_door(Door.KIND_NEXT)
	check(_log.has("door:next"), "Events.door_taken(next)")
	check_eq(_director.run.room, 2, "the second room begins")
	check_eq(_director.state, RunDirector.State.FIGHT, "with a fight")
	check(_player.global_position.is_equal_approx(_arena.get_player_spawn()), "the player stands at its entrance")
	check_near(_player.health.hp, 50.0, "walking through a door heals nothing")
	_teardown()
	return true


func test_two_doors_after_the_third_room_and_the_rest_takes_psychosis_off() -> bool:
	_legacy_set()
	_build()
	_old_levels()
	_director.begin(7)
	await _go_to(1, 3)
	_drum.add_psychosis(40.0)
	var before := _drum.psychosis_accumulated()
	check_near(before, 40.0, "control: 40 of psychosis is accumulated")
	_player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	await _clear_room()
	check_eq(_doors[_doors.size() - 1], [Door.KIND_REST, Door.KIND_FIGHT] as Array[StringName], "two doors: a rest and a fight")
	check_eq(_labels(), PackedStringArray(["ОТДЫХ: психоз −25", "БОЙ"]), "signed as the rules say (§8.4; 79.8: rest/heal 0)")
	var hp := _player.health.hp
	_log.clear()
	await _take_door(Door.KIND_REST)
	check(_log.has("door:rest"), "Events.door_taken(rest)")
	var info := _director.room_info()
	check_eq(info["room"], 4, "the fourth room")
	check_eq(info["fight"], false, "is a rest")
	check_eq(info["kind"], &"rest", "of kind rest")
	check_eq(info["waves"], 0, "without waves")
	check_eq(_director.state, RunDirector.State.CLEARED, "nobody to fight")
	check_eq(_waves.alive_count(), 0, "no enemies")
	check(not _arena.layout.has_shaft(), "and no shaft")
	# Rules: accumulated psychosis -25 on entering; task 79.8: no health (rest/heal 0).
	check_near(_drum.psychosis_accumulated(), before - 25.0, "accumulated psychosis went down by 25")
	# Rules §8с.13: the caption says what the rest did - the health it healed too.
	check(Array(_log).any(func(entry: String) -> bool: return entry.begins_with("caption:ОТДЫХ:") and entry.contains("психоз −25")), "and a caption says so: %s" % [_log])
	check_near(_player.health.hp, hp, "79.8 the rest room heals nothing (rest/heal 0)")
	check(not Array(_log).any(func(entry: String) -> bool: return entry.begins_with("healed:")), "79.8 no Events.player_healed")
	check_eq(_labels(), PackedStringArray(["ДАЛЬШЕ"]), "one door leads on")
	check(not _drum.combat_active, "the drum sleeps in a room without enemies")
	await _take_door(Door.KIND_NEXT)
	check_eq(_director.run.room, 5, "then the fifth room")
	check_eq(_director.state, RunDirector.State.FIGHT, "a fight again")
	check_eq(_director.summary()["rest_taken"], 1, "the summary counts the rest")
	_teardown()
	return true


func test_rest_never_takes_psychosis_below_zero_and_the_sign_follows_the_knob() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"rest/psychosis_relief", Tuning.Op.SET, 30.0)
	Tuning.add_modifier(SOURCE, &"rest/heal", Tuning.Op.SET, 5.0)
	_old_levels()
	_director.begin(7)
	await _go_to(1, 3)
	_drum.add_psychosis(10.0)
	_player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	await _clear_room()
	check_eq(_labels(), PackedStringArray(["ОТДЫХ: здоровье +5, психоз −30", "БОЙ"]), "the sign shows rest/heal and rest/psychosis_relief")
	var hp := _player.health.hp
	await _take_door(Door.KIND_REST)
	check_near(_drum.psychosis_accumulated(), 0.0, "10 accumulated: all of it is taken, not more")
	check(_log.has("caption:ОТДЫХ: здоровье +5, психоз −10:info"), "§8с.13 the caption tells what was really healed and taken: %s" % [_log])
	check_near(_player.health.hp, hp + 5.0, "rest/heal is given when the knob says so")
	_teardown()
	return true


func test_fight_door_leads_to_the_fourth_fight() -> bool:
	_legacy_set()
	_build()
	_old_levels()
	_director.begin(7)
	await _go_to(1, 3)
	await _clear_room()
	await _take_door(Door.KIND_FIGHT)
	check(_log.has("door:fight"), "Events.door_taken(fight)")
	var info := _director.room_info()
	check_eq(info["room"], 4, "the fourth room")
	check_eq(info["fight"], true, "is a fight")
	check_eq(info["choice"], true, "and it is the room behind the choice")
	check_eq(_waves.alive_count(), 4, "four creeps in its first wave")
	check_eq(_director.summary()["rest_taken"], 0, "no rest was taken")
	_teardown()
	return true


func test_no_rest_door_without_the_drum() -> bool:
	_legacy_set()
	for bound: bool in [true, false]:
		_build(bound)
		# Rules, 3.8: with the drum switched off the fourth room is always a fight.
		Tuning.add_modifier(SOURCE, &"drum/enabled", Tuning.Op.SET, 0.0)
		_old_levels()
		_director.begin(7)
		await _go_to(1, 3)
		await _clear_room()
		check_eq(_doors[_doors.size() - 1], [Door.KIND_NEXT] as Array[StringName], "drum bound %s: one door after the third room" % bound)
		await _take_door(Door.KIND_NEXT)
		check_eq(_director.room_info()["room"], 4, "drum bound %s: the fourth room" % bound)
		check_eq(_director.room_info()["fight"], true, "drum bound %s: is a fight" % bound)
		# And an elite drops nothing.
		Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
		_elite_dies(B)
		check_eq(_director.get_pickups().size(), 0, "drum bound %s: no loot without the drum" % bound)
		_teardown()
		_waves.stop()
		await physics_frames(2)
	return true


func test_second_level_heals_twenty_five() -> bool:
	_legacy_set()
	_build()
	_old_levels()
	_director.begin(7)
	await _go_to(1, 6)
	_director.run.install_used = true
	_player.health.apply_hit(HitInfo.make(70.0, HitInfo.KIND_AREA))
	await _clear_room()
	check_near(_player.health.hp, 30.0, "30 hp, nothing for the room")
	check_eq(_labels(), PackedStringArray(["ДАЛЬШЕ"]), "one door after the sixth room")
	check_eq(_director.state, RunDirector.State.CLEARED, "the first level is no victory")
	_log.clear()
	await _take_door(Door.KIND_NEXT)
	check_eq(_director.run.level, 2, "the second level")
	check_eq(_director.run.room, 1, "its first room")
	# Rules (D-038): +25 on entering the second level; the install of the level is free again.
	check_near(_player.health.hp, 55.0, "30 hp + 25")
	check(_log.has("healed:25"), "Events.player_healed(25)")
	check(not _director.is_install_used(), "the install of the level is free again")
	check_eq(_ended.size(), 0, "the run goes on")
	_teardown()
	return true


func test_run_can_start_on_the_second_level() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"run/start_level", Tuning.Op.SET, 2.0)
	_old_levels()
	_director.begin(7)
	check_eq(_director.run.level, 2, "run/start_level 2: the second level")
	check_eq(_director.run.room, 1, "its first room")
	check_near(_player.health.hp, 100.0, "no healing for a start")
	# 2.1, wave 1: a support and four creeps.
	check_eq(_waves.alive_count(), 5, "with the first wave of 2.1")
	_waves.stop()
	Tuning.remove_modifiers(SOURCE)
	_old_levels()
	_director.begin(7, 2)
	check_eq(_director.run.level, 2, "begin(seed, 2) does the same")
	_waves.stop()
	_old_levels()
	_director.begin(7, 9)
	check_eq(_director.run.level, 2, "there is no level past the second")
	_teardown()
	return true


func test_player_death_ends_the_run_where_it_happened() -> bool:
	_legacy_set()
	_build()
	_old_levels()
	_director.begin(7)
	await _go_to(1, 2)
	var enemies := _waves.get_enemies()
	var killer: Node = enemies[0] if not enemies.is_empty() else null
	var hit := HitInfo.make(999.0, HitInfo.KIND_CONTACT, killer)
	_player.health.apply_hit(hit)
	Events.player_died.emit(hit)
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.DEAD, "the run is over")
	check_eq(_ended.size(), 1, "run_ended is emitted once")
	if _ended.size() == 1:
		check(not _ended[0]["victory"], "summary says defeat")
		check_eq(_ended[0]["seed"], 7, "summary keeps the seed")
		check_eq(_ended[0]["killer"], "Крип", "summary names the killer by its display name")
		check_eq(_ended[0]["level"], 1, "summary level")
		check_eq(_ended[0]["room"], 2, "summary room")
	check(not _waves.is_running(), "the waves are stopped")
	check(not _player.control_enabled, "a dead player has no control")
	check(not _drum.input_enabled, "and the drum does not listen to him")
	_waves.cleared.emit()
	check_eq(_director.state, RunDirector.State.DEAD, "a dead run is never won")
	var nameless := HitInfo.make(999.0, HitInfo.KIND_AREA)
	check_eq(_director._killer_name(nameless), "area", "nobody to blame: the kind of the hit")
	_teardown()
	return true


func test_director_drives_the_drum() -> bool:
	_legacy_set()
	_build()
	_old_levels()
	_director.begin(7)
	await physics_frames(2)
	# Rules, 3.1 and 3.2: three starting modules; the drum works while enemies live.
	check_eq(_drum.drum.module_ids().size(), 3, "begin() starts the drum with its starting modules")
	check(_drum.combat_active, "enemies are alive: the drum works")
	check(_drum.input_enabled, "and listens to the player")
	_kill_wave()
	await physics_frames(2)
	check(_drum.combat_active, "the second wave came: it still works")
	_kill_wave()
	await physics_frames(3)
	check_eq(_director.state, RunDirector.State.CLEARED, "the room is cleared")
	check(not _drum.combat_active, "no enemies: the drum stands")
	check(not _drum.input_enabled, "and takes no keys")
	_teardown()
	return true


func test_elite_drops_a_module_of_its_role_that_the_drum_lacks() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	_old_levels()
	_director.begin(7)
	# The starting drum: the shock wave, the chain and the stimulator.
	var by_role: Dictionary[StringName, Array] = {
		B: [&"ram", &"uppercut"], S: [&"casing", &"rewind"], C: [&"arson", &"heartburst", &"rage"],
	}
	var dropped: Array[StringName] = []
	for role: StringName in [B, S, C]:
		_elite_dies(role, Vector3(2.0, 0.0, 3.0))
		var pickups := _director.get_pickups()
		check_eq(pickups.size(), dropped.size() + 1, "an elite %s drops a module" % role)
		if pickups.size() != dropped.size() + 1:
			continue
		var pickup := pickups[pickups.size() - 1]
		check(by_role[role].has(pickup.module_id), "%s drops one of its own: %s" % [role, pickup.module_id])
		check(not _drum.drum.module_ids().has(pickup.module_id), "not one the drum has")
		check(pickup.global_position.is_equal_approx(Vector3(2.0, 0.0, 3.0)), "it lies where the elite died")
		check(pickup.is_in_group(ModulePickup.GROUP), "and is a module pickup")
		dropped.append(pickup.module_id)
	check_eq(_log.count("dropped"), 3, "Events.module_dropped for each")
	# Seven modules are not in the drum: seven drops, all different, and then nothing.
	for i in 12:
		_elite_dies(B)
	var ids: Array[StringName] = []
	for pickup in _director.get_pickups():
		check(not ids.has(pickup.module_id), "no module lies in the room twice: %s" % pickup.module_id)
		ids.append(pickup.module_id)
	check_eq(ids.size(), 7, "when the role's modules are out, any missing one drops; when none is missing, nothing")
	# An ordinary enemy drops nothing.
	var plain: Node3D = StubEnemy.new()
	add_node(plain)
	Events.enemy_died.emit(plain, HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_eq(_director.get_pickups().size(), 7, "only elites drop")
	_teardown()
	return true


func _drop_pattern(run_seed: int, rolls: int) -> String:
	_build()
	_old_levels()
	_director.begin(run_seed)
	var pattern := ""
	for i in rolls:
		_elite_dies(C)
		var pickups := _director.get_pickups()
		pattern += "1" if not pickups.is_empty() else "0"
		for pickup in pickups:
			pickup.free()
	_waves.stop()
	_teardown()
	return pattern


func test_loot_chance_is_sixty_percent_and_comes_from_the_seed() -> bool:
	_legacy_set()
	# Rules §3а: no loot in the drum presets; the old chance of 60 %, set here.
	Tuning.add_modifier(&"test_loot_chance", &"loot/module_chance", Tuning.Op.SET, 0.6)
	seed(1)
	var first := _drop_pattern(1234, 200)
	seed(2)  # the global generator must not matter
	check_eq(_drop_pattern(1234, 200), first, "the same seed gives the same drops")
	check(_drop_pattern(1235, 200) != first, "another seed gives other drops")
	var drops := first.count("1")
	# Rules: 60 %. 200 rolls: 120 expected, 14 is two standard deviations.
	check(drops >= 100 and drops <= 140, "about 60 %% of 200 elites drop a module, got %d" % drops)
	Tuning.remove_modifiers(&"test_loot_chance")
	return true


func test_module_of_an_elite_that_fell_lies_at_the_edge_of_the_shaft() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	_old_levels()
	_director.begin(7)
	var shaft := _arena.get_shaft()
	check(shaft.has_area(), "control: the room has a shaft")
	var centre := shaft.get_center()
	_elite_dies(C, Vector3(centre.x, 0.0, centre.y), &"shaft")
	var pickups := _director.get_pickups()
	check_eq(pickups.size(), 1, "the elite that fell still drops its module")
	if pickups.size() == 1:
		var at := pickups[0].global_position
		check(not _arena.shaft_at(at), "not down the shaft")
		check(shaft.grow(1.5).has_point(Vector2(at.x, at.z)), "but at its edge, at %s" % at)
		check(_arena.layout.is_free(Vector2(at.x, at.z), 0.4), "where the player can stand")
	_teardown()
	return true


func _drop(role: StringName) -> ModulePickup:
	_elite_dies(role, Vector3(1.0, 0.0, 2.0))
	var pickups := _director.get_pickups()
	return pickups[pickups.size() - 1] if not pickups.is_empty() else null


func test_pickup_pauses_the_game_for_the_install() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	_old_levels()
	_director.begin(7)
	var pickup := _drop(B)
	var id := pickup.module_id
	check_eq(_director.offered_module(), &"", "nothing is offered before the pickup")
	check(not _director.install(1), "and nothing can be installed")
	pickup.picked.emit(pickup)
	check_eq(_director.state, RunDirector.State.INSTALL, "picking a module up opens the install")
	check(tree.paused, "the game stands still")
	check_eq(_offers, [id] as Array[StringName], "install_offered names the module")
	check_eq(_director.offered_module(), id, "offered_module() too")
	check(not _player.control_enabled, "the player does not act")
	check(not _director.install(6), "the black chamber takes no module")
	check_eq(_director.state, RunDirector.State.INSTALL, "a refused chamber changes nothing")
	# Chamber 1 (the second) is empty in the starting drum.
	check(_director.install(1), "an empty chamber takes it")
	check(not tree.paused, "the game goes on")
	check_eq(_director.state, RunDirector.State.FIGHT, "in the fight it was in")
	check(_player.control_enabled, "with the player in control")
	check_eq(_drum.drum.module_at(1), id, "the module is in the drum")
	check(_director.is_install_used(), "the install of the level is spent")
	check_eq(_director.run.scrap, 0, "an empty chamber gives no scrap")
	check(_log.has("resolved:%s:install:1" % id), "Events.module_resolved(install, 1)")
	await frames(2)
	check(not is_instance_valid(pickup), "the module is gone from the floor")
	check_eq(_director.get_pickups().size(), 0, "nothing lies in the room")
	_teardown()
	return true


func test_replaced_module_is_scrap_and_the_next_pickups_hit_the_limit() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	_old_levels()
	_director.begin(7)
	var pickup := _drop(B)
	var id := pickup.module_id
	pickup.picked.emit(pickup)
	# Chamber 0 holds the shock wave.
	check(_director.install(0), "an occupied chamber takes the module too")
	check_eq(_drum.drum.module_at(0), id, "the new module is there")
	check(not _drum.drum.module_ids().has(&"wave"), "the old one is out")
	check_eq(_director.run.scrap, 1, "and is one scrap")
	# Rules, 8.12: after the install E on a module sends it to scrap at once.
	var second := _drop(S)
	var second_id := second.module_id
	_log.clear()
	second.picked.emit(second)
	check_eq(_director.state, RunDirector.State.FIGHT, "no install screen")
	check(not tree.paused, "no pause")
	check_eq(_director.run.scrap, 2, "the module is scrap")
	var module_title := ModuleDb.get_def(second_id).title
	check(_log.has("caption:В ЛОМ: %s (лимит яруса):info" % module_title), "a caption names the module and says why")
	check(_log.has("resolved:%s:limit:-1" % second_id), "Events.module_resolved(limit)")
	check(not _drum.drum.module_ids().has(second_id), "it is not in the drum")
	check_eq(_offers.size(), 1, "nothing was offered")
	check_eq(_director.summary()["scrap"], 2, "the summary counts the scrap")
	_teardown()
	return true


func test_scrap_and_leave_on_the_install_screen() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	_old_levels()
	_director.begin(7)
	var first := _drop(B)
	var first_id := first.module_id
	first.picked.emit(first)
	check(_director.scrap(), "scrap() on the install screen")
	check(not tree.paused, "the game goes on")
	check_eq(_director.run.scrap, 1, "+1 scrap")
	check(not _director.is_install_used(), "the install of the level is still free")
	check(_log.has("resolved:%s:scrap:-1" % first_id), "Events.module_resolved(scrap)")
	check(not _director.scrap() and not _director.leave(), "outside the install screen they do nothing")

	var second := _drop(S)
	var second_id := second.module_id
	second.picked.emit(second)
	_log.clear()
	check(_director.leave(), "leave() on the install screen")
	check(not tree.paused, "the game goes on")
	check_eq(_director.state, RunDirector.State.FIGHT, "in the fight")
	check_eq(_director.get_pickups(), [second] as Array[ModulePickup], "the module still lies there")
	check_eq(_log.size(), 0, "nothing is announced yet")
	second.picked.emit(second)
	check_eq(_director.state, RunDirector.State.INSTALL, "it can be picked up again")
	_director.leave()
	# Leaving the room: what lies there is gone, and not as scrap.
	await _clear_room()
	await _take_door(Door.KIND_NEXT)
	check(_log.has("resolved:%s:leave:-1" % second_id), "Events.module_resolved(leave) when the player leaves the room")
	check_eq(_director.run.scrap, 1, "a module left behind is no scrap")
	check_eq(_director.get_pickups().size(), 0, "and nothing lies in the next room")
	await frames(2)
	check(not is_instance_valid(second), "the pickup is gone")
	_teardown()
	return true


func test_install_in_a_cleared_room_returns_to_the_cleared_room() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	_old_levels()
	_director.begin(7)
	var pickup := _drop(C)
	await _clear_room()
	check_eq(_director.state, RunDirector.State.CLEARED, "the room is cleared, the module lies")
	pickup.picked.emit(pickup)
	check_eq(_director.state, RunDirector.State.INSTALL, "it can be picked up before leaving")
	check(_director.install(3), "into the fourth chamber")
	check_eq(_director.state, RunDirector.State.CLEARED, "and the room is cleared as it was")
	check(_arena.get_doors()[0].is_open(), "its door still open")
	_teardown()
	return true


func _record(run_seed: int) -> String:
	_build()
	_old_levels()
	_director.begin(run_seed)
	var parts := PackedStringArray([String(_arena.layout.id)])
	for enemy in _waves.get_enemies():
		parts.append("%.2f,%.2f" % [enemy.global_position.x, enemy.global_position.z])
	_waves.stop()
	_teardown()
	return "|".join(parts)


func test_same_seed_gives_the_same_spawns() -> bool:
	_legacy_set()
	seed(1)
	var first := _record(1234)
	seed(2)  # the global generator must not matter
	check_eq(_record(1234), first, "the same seed gives the same spawn points")
	var different := false
	for other in [1235, 1236, 1237, 1238, 1239]:
		different = different or _record(other) != first
	check(different, "other seeds change the spawns")
	return true


func test_restart_is_asked_with_the_same_seed_or_a_fresh_one() -> bool:
	_legacy_set()
	_build()
	var asked: Array[int] = []
	_director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	_old_levels()
	_director.begin(555)
	_director.request_restart(false)
	_director.request_restart(true)
	check_eq(asked, [555, 0] as Array[int], "the same run again keeps its seed; a new run asks for a seed of the scene's choice")
	_teardown()
	return true


func test_main_scene_assembles_the_run() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", 31337)
	_old_levels()
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await physics_frames(3)
	var director: RunDirector = scene.get(&"director")
	var waves: WaveDirector = scene.get(&"waves")
	var player: Player = scene.get(&"player")
	var overlay: RunOverlay = scene.get(&"overlay")
	var drum: DrumController = scene.get(&"drum")
	var arena: Arena = scene.get(&"arena")
	check_eq(main_script.get(&"pending_seed"), 0, "the pending seed is taken once")
	check_eq(director.run.run_seed, 31337, "and the run uses it")
	check_eq(director.state, RunDirector.State.FIGHT, "the run starts in a fight")
	check_eq(director.run.level, 1, "on the first level")
	check_near(player.health.max_hp, 120.0, "the player has 120 hp (task 32 T1: the author's balance)")
	check(player.weapon_mount.get_node_or_null(^"Fists") is Fists, "fists")
	check(player.weapon_mount.get_node_or_null(^"Grab") is Grab, "and the grab")
	check(director.has_drum(), "the director has the drum")
	check_eq(drum.drum.module_ids().size(), 3, "started with its three modules")
	check(drum.combat_active, "and told that there is a fight")
	check_eq(waves.alive_count(), 3, "the first wave of 1.1 is three enemies")
	for enemy in waves.get_enemies():
		check(enemy is Creep, "%s is a creep" % enemy.name)
		check(not (enemy as Enemy).is_active(), "under its spawn mark at first")
	check(arena.layout.has_shaft(), "the room has a lift shaft")
	check_eq(arena.get_doors().size(), 2, "and two closed doors")
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 1/6 · волна 1/2", "the room line")
	check_eq(overlay.hud.get_health_text(), "120 / 120", "the health bar shows the number")
	var asked: Array[int] = []
	director.restart_requested.disconnect(scene.restart)
	director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	director.request_restart(false)
	check_eq(asked, [31337] as Array[int], "a restart of the same run carries its seed")
	return true


## Task 2 step 4: the playtest of stage A - three rooms a level, every one a
## fight with one door on, three waves each by the table of the stream; the
## enemies come in from the world (B2): each one is at a way in when it is first
## seen.
func test_stage_a_three_rooms_of_the_stream() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"level/rooms", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"level/waves_set", Tuning.Op.SET, 2.0)
	var planned: Array[Dictionary] = []
	var on_wave := func(index: int, _total: int) -> void:
		var wave: WaveDef = (_waves.get(&"_waves") as Array)[index]
		var roles := {}
		for entry in wave.entries:
			var probe := entry.scene.instantiate()
			var role: StringName = probe.get(&"role")
			probe.free()
			roles[role] = roles.get(role, 0) + entry.count
		planned.append(roles)
	_waves.wave_started.connect(on_wave)
	_old_levels()
	_director.begin(42)
	for level in [1, 2]:
		for room in [1, 2, 3]:
			var label := "%d.%d" % [level, room]
			check_eq(_director.state, RunDirector.State.FIGHT, "%s: a fight" % label)
			var info := _director.room_info()
			check_eq([info["level"], info["room"], info["rooms"]], [level, room, 3], "%s: of three rooms" % label)
			check_eq(info["waves"], 3, "%s: three waves" % label)
			check(not info["choice"], "%s: no room behind two doors" % label)
			check(_arena.entry_points().size() >= 4, "%s: the room has its ways in" % label)
			# A second brute comes 5 s after the first: the room waits for it.
			var came := {}
			var seen_ids := {}
			var at_a_way := 0
			var ways: Array[Vector3] = []
			for way in _arena.entry_points():
				ways.append(way["at"])
			for step in 900:
				if _director.state != RunDirector.State.FIGHT:
					break
				for enemy in _waves.get_enemies():
					if seen_ids.has(enemy.get_instance_id()):
						continue
					seen_ids[enemy.get_instance_id()] = true
					var role: StringName = enemy.get(&"role")
					came[role] = came.get(role, 0) + 1
					for way in ways:
						if Vector2(enemy.global_position.x - way.x, enemy.global_position.z - way.z).length() < 0.6:
							at_a_way += 1
							break
				_kill_wave()
				await physics_frames(2)
			var seen := planned.duplicate()
			planned.clear()
			check_eq(seen.size(), 3, "%s: every wave came" % label)
			var table: Array = LevelTable.TASK2_ROOMS[level - 1][room - 1]
			var wanted_in_room := {}
			for index in mini(seen.size(), 3):
				var wanted := {}
				for group: Array in table[index]:
					wanted[group[0]] = group[1]
					wanted_in_room[group[0]] = wanted_in_room.get(group[0], 0) + group[1]
				check_eq(seen[index], wanted, "%s wave %d: the roles of the table" % [label, index + 1])
			check_eq(came, wanted_in_room, "%s: every one of the table came into the room" % label)
			check_eq(at_a_way, seen_ids.size(), "%s: each at a way in when first seen" % label)
			if level == 2 and room == 3:
				break
			check_eq(_director.state, RunDirector.State.CLEARED, "%s: cleared" % label)
			check_eq(_doors[_doors.size() - 1], [Door.KIND_NEXT] as Array[StringName], "%s: one door, never two" % label)
			await _take_door(Door.KIND_NEXT)
	check_eq(_director.state, RunDirector.State.VICTORY, "clearing 2.3 wins the run")
	check_eq(_rooms.size(), 6, "six rooms in all")
	_waves.wave_started.disconnect(on_wave)
	Tuning.remove_modifiers(SOURCE)
	_teardown()
	return true


func test_the_waves_of_the_stream_carry_their_rules() -> bool:
	_legacy_set()
	_build()
	Tuning.add_modifier(SOURCE, &"level/waves_set", Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, &"level/rooms", Tuning.Op.SET, 3.0)
	var room := LevelTable.room(2, 1, true, 0)
	var waves: Array[WaveDef] = _director.call(&"_make_waves", room["waves"], room["wave_rules"], room["scaled"])
	check_eq(waves.size(), 3, "three waves")
	if waves.size() == 3:
		check_near(waves[0].next_share, 0.5, "the second at half of the first")
		check_eq(waves[1].next_alive_max, 3, "the third once 3 of the second are left")
		check_eq(waves[1].next_without.size(), 1, "with no shooter among them")
		if waves[1].next_without.size() == 1:
			check_eq(waves[1].next_without[0].resource_path, "res://enemies/shooter.tscn", "the shooter")
		var apart := 0
		for entry in waves[1].entries:
			check(not entry.scaled, "wave/count_scale stays out of the stream")
			if entry.apart:
				apart += 1
		check_eq(apart, 2, "2.1 wave 2: its two shooters come apart")
	var later := LevelTable.room(2, 3, true, 0)
	var third: Array[WaveDef] = _director.call(&"_make_waves", later["waves"], later["wave_rules"], later["scaled"])
	var delays: Array[float] = []
	for entry in third[2].entries:
		if entry.delay > 0.0:
			delays.append(entry.delay)
	check_eq(delays, [5.0] as Array[float], "2.3 wave 3: the second brute 5 s later")
	Tuning.remove_modifiers(SOURCE)
	_teardown()
	return true


## The wave set is 3 by default since task 4; the tests here were written for
## set 1 (the default of D-038) and pin it for themselves. A test that sets
## another set adds its own SET later: the last SET wins.
const LEGACY_SET := &"legacy_waves_set"


func _legacy_set() -> void:
	Tuning.add_modifier(LEGACY_SET, &"level/waves_set", Tuning.Op.SET, 1.0)


func cleanup() -> void:
	Tuning.remove_modifiers(LEGACY_SET)
	Tuning.remove_modifiers(OLD_LEVELS)
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)


## These tests are of the two levels of rules §8: `run/structure` 0 (task 6 made
## the tier the default), for this test only (cleanup takes it off).
const OLD_LEVELS := &"old_levels"


func _old_levels() -> void:
	Tuning.add_modifier(OLD_LEVELS, &"run/structure", Tuning.Op.SET, 0.0)
