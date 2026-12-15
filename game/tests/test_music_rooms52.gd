## Rules §13.11 (task 52, point 2, the author: «чтобы музыка не становилась 30
## секундным однотонным куском в каждой комнате»): a tier's fight goes on from where
## its track stopped in the fight before, not from its start - two rooms in a row
## never begin at one place, a tier's rooms sound the whole track; a place in the
## track's last 8 s begins it anew, an entry within 4 s of the last one goes half a
## track on; the room's info and the run's record name the second (`music_at`); a
## boss's room, the roof, tier 2's stand-in and the shelter from the start;
## `music/room_entry` 0 - every fight from the start, as before the task.
## The director is stepped by hand (no sound device here: the place is counted).
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_music_rooms52"
const LOG_DIR := "user://test_music_rooms52"
const LENGTH := 75.0
## The come-out after a clear (music/fade_out 3 s) and a frame more.
const OUT := 3.1
## The author's rooms (his records: the median 32 s, the quartiles 22 and 52).
const ROOMS: Array[float] = [24.0, 31.0, 44.0, 21.0, 35.0, 52.0, 26.0, 32.0]

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _log: RunLog


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


## The tiers' variants on (TestCase pins 0): the rule is all six tracks'.
func pinned() -> Dictionary:
	return {&"music/variants": 1.0}


func cleanup() -> void:
	if is_instance_valid(_log):
		_log.free()
	super.cleanup()
	var game := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	if game != null:
		game.set_process(true)
	Tuning.remove_modifiers(SOURCE)
	MusicEntry.forget()
	MusicVariants.forget()
	if DirAccess.dir_exists_absolute(LOG_DIR):
		for file in DirAccess.get_files_at(LOG_DIR):
			DirAccess.remove_absolute(LOG_DIR.path_join(file))
		DirAccess.remove_absolute(LOG_DIR)


## The test's own director; the game's one (under the root once any test made an
## AudioDirector) stands still meanwhile - it hears the same events and would keep
## the tracks' places too.
func _music() -> MusicDirector:
	var game := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	if game != null:
		game.set_process(false)
	MusicEntry.forget()
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music.call(&"_process", seconds)


## A fighting room of `seconds` with the tier's track `id`, as the director lays it
## (the entry fixed as the room begins), cleared and the music out: the second its
## fight began the track at.
func _fight(music: MusicDirector, id: StringName, seconds: float, level: int = 1) -> float:
	Events.tier_room_started.emit({"level": level, "type": TierPlan.FIGHT, "music": id, "music_at": MusicEntry.enter(id)})
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), id, "control: the fight plays `%s`" % id)
	var began := music.began_at(id)
	_step(music, seconds - 0.1)
	Events.room_cleared.emit()
	_step(music, OUT)
	check(music.player_of(id) == null, "control: `%s` out after the clear" % id)
	return began


func _tracks() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(MusicVariants.TIER_1)
	out.append_array(MusicVariants.TIER_2)
	return out


func test_the_knob_is_on_and_at_0_every_fight_begins_the_track_anew() -> bool:
	check_near(Tuning.default_of(&"music/room_entry") if Tuning.has_key(&"music/room_entry") else MusicEntry.TUNING[&"music/room_entry"], 1.0, "§13.11 (52.2) `music/room_entry` 1 by default", 0.0001)
	Tuning.add_modifier(SOURCE, &"music/room_entry", Tuning.Op.SET, 0.0)
	var music := _music()
	await frames(1)
	for room in 3:
		check_near(_fight(music, MusicDirector.FIGHT, 30.0), 0.0, "`music/room_entry` 0, room %d: from the start, as before" % (room + 1), 0.001)
	return true


func test_a_fight_goes_on_from_where_the_track_stopped() -> bool:
	var music := _music()
	await frames(1)
	for id: StringName in _tracks():
		check(MusicDirector.is_there(id), "control: `%s`'s file" % id)
		var level := 1 if MusicVariants.TIER_1.has(id) else 2
		check_near(_fight(music, id, 30.0, level), 0.0, "§13.11 (52.2) `%s`, its first fight: from the start" % id, 0.001)
		var stopped := MusicEntry.place(id)
		check_near(stopped, 30.0 + OUT, "`%s` stopped 30 s and its fade on" % id, 0.2)
		var second := _fight(music, id, 20.0, level)
		check_near(second, stopped, "`%s`, the next room: from where it stopped (%.1f s)" % [id, stopped], 0.05)
		check_near(MusicEntry.place(id), fposmod(second + 20.0 + OUT, LENGTH), "and on from there", 0.2)
	return true


func test_rooms_in_a_row_begin_apart_and_a_tier_sounds_the_whole_track() -> bool:
	var music := _music()
	await frames(1)
	for id: StringName in [MusicDirector.FIGHT, MusicVariants.TIER_2[1]]:
		var level := 1 if MusicVariants.TIER_1.has(id) else 2
		var heard: Array[bool] = []
		heard.resize(int(LENGTH))
		heard.fill(false)
		var before := -1.0
		var begans: Array[float] = []
		for seconds: float in ROOMS:
			var began := _fight(music, id, seconds, level)
			begans.append(began)
			check(before < 0.0 or MusicEntry.apart(began, before, LENGTH) >= MusicEntry.SAME_SEC, "§13.11 (52.2) `%s`: a room begins apart from the one before (%.1f after %.1f)" % [id, began, before])
			check(began < LENGTH - MusicEntry.TAIL_SEC, "`%s`: no room begins in the track's last 8 s (%.1f)" % [id, began])
			before = began
			for step in ceili(seconds + OUT) + 1:
				heard[int(fposmod(began + step, LENGTH))] = true
		var missed: Array[int] = []
		for second in int(LENGTH):
			if not heard[second]:
				missed.append(second)
		check(missed.is_empty(), "§13.11 (52.2) `%s`: %d rooms sound the whole track (not heard: %s; began at %s)" % [id, ROOMS.size(), missed, begans])
	return true


func test_the_track_s_end_begins_it_anew_and_never_the_same_place_twice() -> bool:
	var music := _music()
	await frames(1)
	var id := MusicDirector.FIGHT
	# A room that leaves the track in its last 8 s: the next from the start.
	check_near(_fight(music, id, 16.9), 0.0, "control: the first from the start", 0.001)
	var second := _fight(music, id, 47.0)
	check_near(second, 20.0, "control: the second from 20 s", 0.2)
	check(MusicEntry.place(id) >= LENGTH - MusicEntry.TAIL_SEC, "control: left in its last 8 s (%.1f)" % MusicEntry.place(id))
	check_near(_fight(music, id, 67.0), 0.0, "§13.11 (52.2) a place in the track's last 8 s: the next room from its start", 0.001)
	# That room ran into the ending again: the start would be the same place twice.
	check(MusicEntry.place(id) >= LENGTH - MusicEntry.TAIL_SEC, "control: left in its last 8 s again (%.1f)" % MusicEntry.place(id))
	check_near(_fight(music, id, 30.0), LENGTH * 0.5, "§13.11 (52.2) not the start twice in a row: half a track on", 0.001)
	# A room a whole track long: the same place again - half a track on too.
	MusicEntry.forget()
	check_near(_fight(music, id, 10.0), 0.0, "control: anew", 0.001)
	var from := _fight(music, id, LENGTH - OUT)
	check_near(MusicEntry.place(id), from, "control: a room a whole track long ends where it began", 0.2)
	var after := _fight(music, id, 30.0)
	check_near(after, fposmod(from + LENGTH * 0.5, LENGTH), "a room a whole track long: the next half a track on", 0.3)
	return true


func test_a_boss_the_stand_in_and_the_shelter_begin_at_the_start() -> bool:
	var music := _music()
	await frames(1)
	_fight(music, MusicDirector.FIGHT, 30.0)
	_fight(music, MusicDirector.FIGHT_2, 30.0, 2)
	check(MusicEntry.place(MusicDirector.FIGHT_2) > 30.0, "control: tier2_fight's place kept (%.1f)" % MusicEntry.place(MusicDirector.FIGHT_2))
	# The Triple-Faced: her own, from the start.
	Events.tier_room_started.emit({"level": 1, "type": TierPlan.BOSS, "layout": &"boss_hall", "music": MusicDirector.FIGHT, "music_at": -1.0})
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), MusicDirector.TRIO, "§13.11 (52) the boss's room: trio_boss")
	check_near(music.began_at(MusicDirector.TRIO), 0.0, "§13.11 (52.2) from its start", 0.001)
	Events.room_cleared.emit()
	_step(music, OUT)
	# Tier 2's stand-in (and the roof): tier2_fight from the start, whatever its place.
	Events.tier_room_started.emit({"level": 2, "type": TierPlan.BOSS, "layout": RoomTemplates.TIER2_BOSS, "music": MusicDirector.FIGHT_2, "music_at": -1.0})
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), MusicDirector.FIGHT_2, "control: the stand-in plays tier2_fight")
	check_near(music.began_at(MusicDirector.FIGHT_2), 0.0, "§13.11 (52.2) tier 2's stand-in: from the start, as before", 0.001)
	Events.room_cleared.emit()
	_step(music, OUT)
	# A neighbour's room: the shelter's calm from its start every time.
	for visit in 2:
		Events.tier_room_started.emit({"level": 1, "type": TierPlan.EVENT, "music": MusicDirector.FIGHT, "music_at": -1.0})
		_step(music, 20.0)
		check_eq(music.playing(), MusicDirector.SHELTER, "control: a neighbour's room plays shelter_calm")
		check_near(music.began_at(MusicDirector.SHELTER), 0.0, "§13.11 (52.2) the shelter's calm from its start (visit %d)" % (visit + 1), 0.001)
		Events.tier_room_started.emit({"level": 1, "type": TierPlan.REST, "music": MusicDirector.FIGHT, "music_at": -1.0})
		_step(music, OUT)
	return true


func _build() -> void:
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = add_node(Arena.new()) as Arena
	_player = add_node(PlayerStub.new()) as PlayerStub
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая")}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, _player, _waves)


func _clear_room() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d was never cleared" % _director.run.room)


func _next_door() -> void:
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await physics_frames(3)
			return
	failures.append("no open door after room %d" % _director.run.room)


## A run of real rooms through the director: each fighting room's info names the
## second its fight begins the tier's track at - where the fight before left it;
## the music begins there; the run's record keeps it; a room with no fight says -1.
func test_a_run_s_rooms_name_the_second_and_the_record_keeps_it() -> bool:
	_build()
	var music := _music()
	await frames(1)
	_director.begin(520021)
	await physics_frames(3)
	var track: StringName = _director.room_info().get("music", &"")
	check(MusicVariants.TIER_1.has(track), "control: tier 1's track (`%s`)" % track)
	var named: Array[float] = []
	var fights := 0
	var others := 0
	while fights < 4 and _director.run.room <= _director.run.tier.size():
		var info := _director.room_info()
		var at := float(info.get("music_at", -9.0))
		if _director.state == RunDirector.State.FIGHT:
			fights += 1
			_step(music, 0.1)
			check_eq(music.playing(), track, "control: room %d's fight plays the tier's track" % info.get("room"))
			check_near(music.began_at(track), at, "§13.11 (52.2) room %d's fight begins the track at the room's `music_at`" % info.get("room"), 0.001)
			if not named.is_empty():
				check(MusicEntry.apart(at, named[-1], LENGTH) >= MusicEntry.SAME_SEC, "room %d begins apart from the fight before (%.1f after %.1f)" % [info.get("room"), at, named[-1]])
			named.append(at)
			_step(music, 26.0)
			var left := music.place_of(track)
			await _clear_room()
			_step(music, OUT)
			check_near(MusicEntry.place(track), fposmod(left + OUT, LENGTH), "control: its place kept as it goes out", 0.2)
		else:
			others += 1
			check_near(at, -1.0, "room %d (%s), no fight: `music_at` -1" % [info.get("room"), info.get("type")], 0.001)
		await _next_door()
	check_eq(fights, 4, "control: four fights met")
	check_near(named[0], 0.0, "the run's first fight: from the start", 0.001)
	check_near(named[1], 26.1 + OUT, "the second: where the first left it", 0.3)
	var kept: Array[float] = []
	for room: Dictionary in _log.snapshot()["rooms"]:
		check(room.has("music_at"), "§13.11 (52.2) the record's room %s has `music_at`" % room.get("tier_room", "?"))
		if room.get("kind") == "fight":
			kept.append(float(room.get("music_at", -9.0)))
	check_eq(kept.slice(0, 4), named, "§13.11 (52.2) the record's fighting rooms: the seconds their fights began at")
	return true
