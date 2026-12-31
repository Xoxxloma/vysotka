## Rules §13.11: a tier's fight goes on from where its track stopped in the fight before (its last 8 s
## begin it anew, an entry within 4 s goes half a track on); bosses, the roof, the stand-in and the
## shelter from the start; `music/room_entry` 0 - from the start. The director is stepped by hand.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SOURCE := &"test_music_rooms52"
const LOG_DIR := "user://test_music_rooms52"
## The come-out after a clear (music/fade_out 3 s) and a frame more.
const OUT := 3.1
## Room lengths from play records: the median 32 s, the quartiles 22 and 52.
const ROOMS: Array[float] = [24.0, 31.0, 44.0, 21.0, 35.0, 52.0, 26.0, 32.0]
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: HeroStub
var _log: RunLog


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
	music._process(seconds)


## A fighting room of `seconds` with the tier's track `id`, as the director lays it
## (the entry fixed as the room begins), cleared and the music out: the second its
## fight began the track at.
func _fight(music: MusicDirector, id: StringName, seconds: float, level: int = 1) -> float:
	Events.tier_room_started.emit(Contracts.room({"level": level, "type": Tiers.FIGHT, "music": id, "music_at": MusicEntry.enter(id)}))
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
	return MusicVariants.set_of(1).tracks() + MusicVariants.set_of(2).tracks()


func test_the_knob_is_on_and_at_0_every_fight_begins_the_track_anew() -> bool:
	check_near(Tuning.default_of(&"music/room_entry") if Tuning.has_key(&"music/room_entry") else MusicEntry.TUNING[&"music/room_entry"], 1.0, "§13.11 (52.2) `music/room_entry` 1 by default", 0.0001)
	Tuning.add_modifier(SOURCE, &"music/room_entry", Tuning.Op.SET, 0.0)
	var music := _music()
	await frames(1)
	for room in 3:
		check_near(_fight(music, &"tier1_fight", 30.0), 0.0, "`music/room_entry` 0, room %d: from the start, as before" % (room + 1), 0.001)
	return true


## The seconds `id` goes round in.
func _round(id: StringName) -> float:
	return MusicDirector.round_of(load(MusicVariants.path_of(id)) as AudioStream)


func test_a_fight_goes_on_from_where_the_track_stopped() -> bool:
	var music := _music()
	await frames(1)
	for id: StringName in _tracks():
		check(MusicDirector.is_there(id), "control: `%s`'s file" % id)
		var level := 1 if MusicVariants.set_of(1).plain.has(id) else 2
		check_near(_fight(music, id, 30.0, level), 0.0, "§13.11 (52.2) `%s`, its first fight: from the start" % id, 0.001)
		var stopped := MusicEntry.place(id)
		check_near(stopped, 30.0 + OUT, "`%s` stopped 30 s and its fade on" % id, 0.2)
		var second := _fight(music, id, 20.0, level)
		check_near(second, stopped, "`%s`, the next room: from where it stopped (%.1f s)" % [id, stopped], 0.05)
		check_near(MusicEntry.place(id), fposmod(second + 20.0 + OUT, _round(id)), "and on from there", 0.2)
	return true


func test_rooms_in_a_row_begin_apart_and_a_tier_sounds_the_whole_track() -> bool:
	var music := _music()
	await frames(1)
	for id: StringName in [&"tier1_fight", &"tier2_fight_industrial"]:
		var level := 1 if MusicVariants.set_of(1).plain.has(id) else 2
		var heard: Array[bool] = []
		var length := _round(id)
		heard.resize(ceili(length))
		heard.fill(false)
		var before := -1.0
		var begans: Array[float] = []
		for seconds: float in ROOMS:
			var began := _fight(music, id, seconds, level)
			begans.append(began)
			check(before < 0.0 or MusicEntry.apart(began, before, length) >= MusicEntry.SAME_SEC, "§13.11 (52.2) `%s`: a room begins apart from the one before (%.1f after %.1f)" % [id, began, before])
			check(began < length - MusicEntry.TAIL_SEC, "`%s`: no room begins in the track's last 8 s (%.1f)" % [id, began])
			before = began
			for step in ceili(seconds + OUT) + 1:
				heard[int(fposmod(began + step, length))] = true
		var missed: Array[int] = []
		for second in int(length):
			if not heard[second]:
				missed.append(second)
		check(missed.is_empty(), "§13.11 (52.2) `%s`: %d rooms sound the whole track (not heard: %s; began at %s)" % [id, ROOMS.size(), missed, begans])
	return true


func test_the_track_s_end_begins_it_anew_and_never_the_same_place_twice() -> bool:
	var music := _music()
	await frames(1)
	var id := &"tier1_fight"
	var length := _round(id)
	# A room that leaves the track in its last 8 s: the next from the start.
	check_near(_fight(music, id, 16.9), 0.0, "control: the first from the start", 0.001)
	var second := _fight(music, id, length - 28.0)
	check_near(second, 20.0, "control: the second from 20 s", 0.2)
	check(MusicEntry.place(id) >= length - MusicEntry.TAIL_SEC, "control: left in its last 8 s (%.1f)" % MusicEntry.place(id))
	check_near(_fight(music, id, length - 8.0), 0.0, "§13.11 (52.2) a place in the track's last 8 s: the next room from its start", 0.001)
	# That room ran into the ending again: the start would be the same place twice.
	check(MusicEntry.place(id) >= length - MusicEntry.TAIL_SEC, "control: left in its last 8 s again (%.1f)" % MusicEntry.place(id))
	check_near(_fight(music, id, 30.0), length * 0.5, "§13.11 (52.2) not the start twice in a row: half a track on", 0.01)
	# A room a whole track long: the same place again - half a track on too.
	MusicEntry.forget()
	check_near(_fight(music, id, 10.0), 0.0, "control: anew", 0.001)
	var from := _fight(music, id, length - OUT)
	check_near(MusicEntry.place(id), from, "control: a room a whole track long ends where it began", 0.2)
	var after := _fight(music, id, 30.0)
	check_near(after, fposmod(from + length * 0.5, length), "a room a whole track long: the next half a track on", 0.3)
	return true


func test_a_boss_the_stand_in_and_the_shelter_begin_at_the_start() -> bool:
	var music := _music()
	await frames(1)
	_fight(music, &"tier1_fight", 30.0)
	_fight(music, &"tier2_fight", 30.0, 2)
	check(MusicEntry.place(&"tier2_fight") > 30.0, "control: tier2_fight's place kept (%.1f)" % MusicEntry.place(&"tier2_fight"))
	# The Triple-Faced: her own, from the start (her room tells it: RoomInfo.boss_track, BossRoom.track()).
	Events.tier_room_started.emit(Contracts.room({"level": 1, "type": Tiers.BOSS, "layout": &"boss_hall", "music": &"tier1_fight", "music_at": -1.0, "boss_track": TierDef.boss_def(TierDef.TRIO).track}))
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), &"trio_boss", "§13.11 (52) the boss's room: trio_boss")
	check_near(music.began_at(&"trio_boss"), 0.0, "§13.11 (52.2) from its start", 0.001)
	Events.room_cleared.emit()
	_step(music, OUT)
	# Tier 2's stand-in (and the roof): tier2_fight from the start, whatever its place.
	Events.tier_room_started.emit(Contracts.room({"level": 2, "type": Tiers.BOSS, "layout": RoomTemplates.TIER2_BOSS, "music": &"tier2_fight", "music_at": -1.0}))
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), &"tier2_fight", "control: the stand-in plays tier2_fight")
	check_near(music.began_at(&"tier2_fight"), 0.0, "§13.11 (52.2) tier 2's stand-in: from the start, as before", 0.001)
	Events.room_cleared.emit()
	_step(music, OUT)
	# A neighbour's room: the shelter's calm from its start every time.
	for visit in 2:
		Events.tier_room_started.emit(Contracts.room({"level": 1, "type": Tiers.EVENT, "music": &"tier1_fight", "music_at": -1.0}))
		_step(music, 20.0)
		check_eq(music.playing(), MusicDirector.SHELTER, "control: a neighbour's room plays shelter_calm")
		check_near(music.began_at(MusicDirector.SHELTER), 0.0, "§13.11 (52.2) the shelter's calm from its start (visit %d)" % (visit + 1), 0.001)
		Events.tier_room_started.emit(Contracts.room({"level": 1, "type": Tiers.REST, "music": &"tier1_fight", "music_at": -1.0}))
		_step(music, OUT)
	return true


func _build() -> void:
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = add_node(Arena.new()) as Arena
	_player = add_node(HeroStub.new(100000.0)) as HeroStub
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая")}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER, Roles.KAMIKAZE]:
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


## False with no open door: the walk stops there (a loop on it would spin without a frame and grow).
func _next_door() -> bool:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await RunSteps.room_built(_director)
			return true
	failures.append("no open door after room %d" % _director.run.room)
	return false


## A run of real rooms through the director: each fighting room's info names the
## second its fight begins the tier's track at - where the fight before left it;
## the music begins there; the run's record keeps it; a room with no fight says -1.
func test_a_run_s_rooms_name_the_second_and_the_record_keeps_it() -> bool:
	_build()
	var music := _music()
	await frames(1)
	_director.begin(520021)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var track: StringName = _director.room_info().music
	check(MusicVariants.set_of(1).plain.has(track), "control: tier 1's track (`%s`)" % track)
	var named: Array[float] = []
	var fights := 0
	var others := 0
	while fights < 4 and _director.run.room <= _director.plan().size():
		var info := _director.room_info()
		var at := float(info.music_at)
		if _director.state == RunDirector.State.FIGHT:
			fights += 1
			_step(music, 0.1)
			check_eq(music.playing(), track, "control: room %d's fight plays the tier's track" % info.room)
			check_near(music.began_at(track), at, "§13.11 (52.2) room %d's fight begins the track at the room's `music_at`" % info.room, 0.001)
			if not named.is_empty():
				check(MusicEntry.apart(at, named[-1], _round(track)) >= MusicEntry.SAME_SEC, "room %d begins apart from the fight before (%.1f after %.1f)" % [info.room, at, named[-1]])
			named.append(at)
			_step(music, 26.0)
			var left := music.place_of(track)
			await _clear_room()
			_step(music, OUT)
			check_near(MusicEntry.place(track), fposmod(left + OUT, _round(track)), "control: its place kept as it goes out", 0.2)
		else:
			others += 1
			check_near(at, -1.0, "room %d (%s), no fight: `music_at` -1" % [info.room, info.type], 0.001)
		if not await _next_door():
			break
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
