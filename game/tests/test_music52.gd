## Rules §13.11 (task 52, the author: «еще по 2 варианта музыкального сопровождения
## уровней 1 и 2 (НЕ БОССОВ) хочу разнообразить музыку… один индастриал с ломаным
## ритмом и запилами, второй на твой вкус»): each tier's fights have three tracks -
## its first (tier1_fight, tier2_fight), `_industrial` and `_synth`. One is picked as
## the run comes to the tier, by the run's seed, and kept for the tier; no kind twice
## in a row (not the tier before's, nor this tier's of the run before); the room's
## info and the run's record name it; a boss's room, the roof and tier 2's stand-in
## play what they did; `music/variants` 0 - the tier's first only. The new files are
## there, looped, brought to the fight's loudness; hurt stands over their loud part
## as over the first tracks' (§13.4, 49.P1).
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_music52"
const LOG_DIR := "user://test_music52"
const SEEDS := 60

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


## TestCase pins `music/variants` 0 (the tests of before: the tier's first track).
func pinned() -> Dictionary:
	return {&"music/variants": 1.0}


func cleanup() -> void:
	if is_instance_valid(_log):
		_log.free()
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	MusicVariants.forget()
	if DirAccess.dir_exists_absolute(LOG_DIR):
		for file in DirAccess.get_files_at(LOG_DIR):
			DirAccess.remove_absolute(LOG_DIR.path_join(file))
		DirAccess.remove_absolute(LOG_DIR)


func _music() -> MusicDirector:
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music.call(&"_process", seconds)


func _run(seed: int, level: int = 1) -> RunState:
	var run := RunState.start(seed)
	run.level = level
	return run


func test_the_new_tracks_are_there_looped_and_at_the_fight_s_loudness() -> bool:
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	check_eq(MusicVariants.added().size(), 6, "§13.11 (52, 76, 76.2, 76.5) two more for tier 1, two for tier 2, two for tier 3 (its synth gone, «Картотека b» in)")
	check_eq(MusicVariants.of_tier(1)[0], MusicDirector.FIGHT, "tier 1's first: tier1_fight")
	check_eq(MusicVariants.of_tier(2)[0], MusicDirector.FIGHT_2, "tier 2's first: tier2_fight")
	for id: StringName in MusicVariants.added():
		check(MusicDirector.is_there(id), "§13.11 (52) `%s`: its MP3" % id)
		if not MusicDirector.is_there(id):
			continue
		var stream := load(MusicDirector.DIR % id) as AudioStreamMP3
		check(stream != null, "`%s` reads as an MP3 stream" % id)
		if stream == null:
			continue
		check(stream.loop, "`%s` looped (its import)" % id)
		check_near(stream.get_length(), 75.0, "`%s` 75 s, as the tier's first" % id, 1.0)
		check(own.has(id), "`%s` measured (tools/audio/levels.py --write)" % id)
		check_near(float(own.get(id, 0.0)) + MusicDirector.level_db(id), -18.0, "`%s` brought to the fight's -18" % id, 0.01)
	return true


func test_a_tier_s_track_is_one_of_its_three_by_the_seed() -> bool:
	var met := {1: {}, 2: {}}
	for seed in range(1, SEEDS + 1):
		for level: int in [1, 2]:
			MusicVariants.forget()
			var run := _run(seed, level)
			var id := MusicVariants.enter(run)
			check(MusicVariants.of_tier(level).has(id), "§13.11 (52) seed %d, tier %d: one of the tier's (%s)" % [seed, level, id])
			met[level][id] = true
			check_eq(MusicVariants.enter(run), id, "seed %d, tier %d: kept for the tier" % [seed, level])
			MusicVariants.forget()
			check_eq(MusicVariants.enter(_run(seed, level)), id, "seed %d, tier %d: the same seed, the same track" % [seed, level])
	for level: int in [1, 2]:
		check_eq((met[level] as Dictionary).size(), 3, "over %d seeds tier %d met all three" % [SEEDS, level])
	return true


func test_no_kind_twice_in_a_row() -> bool:
	# A run up both tiers, then the next: never the kind just heard, never this tier's last.
	var last := -1
	var last_of := {1: -1, 2: -1}
	for seed in range(1, SEEDS + 1):
		var run := _run(seed)
		for level: int in [1, 2]:
			run.level = level
			var kind := MusicVariants.of_tier(level).find(MusicVariants.enter(run))
			check(kind != last, "§13.11 (52) seed %d tier %d: not the kind before (%d)" % [seed, level, kind])
			check(kind != int(last_of[level]), "seed %d tier %d: not this tier's of the run before (%d)" % [seed, level, kind])
			last = kind
			last_of[level] = kind
	# Runs that end on tier 1: its track changes every run.
	MusicVariants.forget()
	var before := &""
	for seed in range(1, SEEDS + 1):
		var id := MusicVariants.enter(_run(seed))
		check(id != before, "seed %d, a run after a fall on tier 1: another track (%s)" % [seed, id])
		before = id
	return true


func test_the_knob_off_plays_the_tier_s_first() -> bool:
	Tuning.add_modifier(SOURCE, &"music/variants", Tuning.Op.SET, 0.0)
	for seed in range(1, SEEDS + 1):
		check_eq(MusicVariants.enter(_run(seed, 1)), MusicDirector.FIGHT, "§13.11 (52) `music/variants` 0, seed %d: tier1_fight" % seed)
		check_eq(MusicVariants.enter(_run(seed, 2)), MusicDirector.FIGHT_2, "seed %d: tier2_fight" % seed)
	var named := {"level": 1, "type": TierPlan.FIGHT, "music": MusicVariants.TIER_1[2]}
	check_eq(MusicDirector.track_for(false, true, null, named), MusicDirector.FIGHT, "a room naming a variant: the first all the same")
	Tuning.remove_modifiers(SOURCE)
	check_eq(MusicDirector.track_for(false, true, null, named), MusicVariants.TIER_1[2], "control: on, the room's variant")
	check_near(Tuning.default_of(&"music/variants"), 1.0, "the knob's default 1", 0.0001)
	return true


func test_the_track_by_the_room() -> bool:
	var industrial_1 := MusicVariants.TIER_1[1]
	var synth_2 := MusicVariants.TIER_2[2]
	check_eq(MusicDirector.track_for(false, true, null, {"level": 1, "type": TierPlan.FIGHT, "music": industrial_1}), industrial_1, "§13.11 (52) tier 1's fight: the room's variant")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.HORDE, "music": synth_2}), synth_2, "tier 2's the same")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 1, "type": TierPlan.FIGHT}), MusicDirector.FIGHT, "a room naming none: the tier's first")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.FIGHT, "music": industrial_1}), MusicDirector.FIGHT_2, "another tier's variant: the tier's first")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 1, "type": TierPlan.FIGHT, "music": &"no_such_track"}), MusicDirector.FIGHT, "an unknown one: the tier's first")
	check_eq(MusicDirector.track_for(false, false, null, {"level": 1, "type": TierPlan.FIGHT, "music": industrial_1}), &"", "out of a fight: none, as before")
	check_eq(MusicDirector.track_for(false, false, null, {"level": 1, "type": TierPlan.EVENT, "music": industrial_1}), MusicDirector.SHELTER, "a neighbour's room: the shelter's, as before")
	# The bosses, the stand-in and the roof: what they played before the task.
	var trio := {"level": 1, "type": TierPlan.BOSS, "layout": &"boss_hall", "music": industrial_1}
	var brigade := {"level": 2, "type": TierPlan.BOSS, "layout": AssemblyHall.ID, "music": synth_2}
	var stand_in := {"level": 2, "type": TierPlan.BOSS, "layout": RoomTemplates.TIER2_BOSS, "music": synth_2}
	var roof := {"level": 3, "type": TierPlan.BOSS, "layout": &"roof", "music": synth_2}
	check(MusicDirector.is_there(MusicDirector.TRIO) and MusicDirector.is_there(MusicDirector.BRIGADE), "control: the bosses' files")
	check_eq(MusicDirector.track_for(false, true, null, trio), MusicDirector.TRIO, "§13.11 (52) the Triple-Faced: her own")
	check_eq(MusicDirector.track_for(false, true, null, brigade), MusicDirector.BRIGADE, "the Brigade: its own")
	check_eq(MusicDirector.track_for(false, true, null, stand_in), MusicDirector.FIGHT_2, "tier 2's stand-in: tier2_fight, as before")
	check_eq(MusicDirector.track_for(false, true, null, roof), MusicDirector.FIGHT_2, "the roof: tier2_fight, as before")
	return true


func test_a_fight_plays_the_room_s_variant_in_and_out() -> bool:
	var music := _music()
	await frames(1)
	var synth := MusicVariants.TIER_1[2]
	Events.tier_room_started.emit({"level": 1, "type": TierPlan.FIGHT, "music": synth})
	_step(music, 0.1)
	check_eq(music.playing(), &"", "before the waves: none")
	Events.wave_started.emit(0, 3)
	_step(music, 0.75)
	check_eq(music.playing(), synth, "§13.11 (52) the waves: the room's variant")
	check(music.player_of(MusicDirector.FIGHT) == null, "not the tier's first with it")
	var player := music.player_of(synth)
	check(player != null and player.bus == AudioBuses.MUSIC, "on the Music bus")
	check_near(music.fade_of(synth), 0.5, "coming in over 1.5 s, as the first", 0.01)
	_step(music, 1.0)
	check_near(player.volume_db, MusicDirector.level_db(synth), "full, at its level", 0.01)
	Events.room_cleared.emit()
	_step(music, 1.5)
	check_eq(music.playing(), &"", "the clear: going")
	check_near(music.fade_of(synth), 0.5, "half out at 1.5 s of 3", 0.01)
	_step(music, 1.6)
	check(music.player_of(synth) == null, "out of the fight no music")
	# The boss of the same tier: her own over the tier's variant.
	Events.tier_room_started.emit({"level": 1, "type": TierPlan.BOSS, "layout": &"boss_hall", "music": synth})
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), MusicDirector.TRIO, "§13.11 (52) the boss's room: trio_boss")
	return true


## Hurt's loudest 100 ms over each variant's loud tenth at the fight's loudness with
## the dip: no less than over the first tracks (test_fight_mix49: 7 dB).
func test_hurt_stands_over_the_variants_loud_part() -> bool:
	var table := SfxPlayer.LEVEL_TABLE
	var audio := add_node(AudioDirector.new()) as AudioDirector
	await frames(1)
	check(table.CUE_PEAK.has(&"hurt"), "control: hurt measured")
	var hurt := float(table.CUE_PEAK.get(&"hurt", 0.0)) + audio.files.heard_db(&"hurt")
	var margins: Array[String] = []
	for id: StringName in [MusicDirector.FIGHT, MusicDirector.FIGHT_2] + MusicVariants.added():
		check(table.MUSIC_LOUD.has(id), "`%s`'s loud tenth measured" % id)
		var loud := float(table.MUSIC_LOUD.get(id, 0.0)) + MusicDirector.level_db(id)
		var over := hurt - (loud + MusicDirector.tuned(&"music/hurt_duck_db"))
		margins.append("%s %+.1f" % [id, over])
		check(over >= 7.0, "§13.4 (49.P1) hurt %.1f dB over `%s`'s loud tenth with the dip" % [over, id])
	print("NOTE 52 hurt over the fight tracks' loud tenth at -18 with the dip: %s" % ", ".join(margins))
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


## A run of real rooms through the director: the room's info names the tier's track,
## the same in every room of the tier; the fight plays it; the run's record keeps it.
func test_a_run_s_rooms_name_the_tier_s_track_and_the_record_keeps_it() -> bool:
	_build()
	var music := _music()
	await frames(1)
	_director.begin(520014)
	await physics_frames(3)
	var picked: StringName = _director.room_info().get("music", &"")
	check(MusicVariants.TIER_1.has(picked), "§13.11 (52) tier 1's first room names one of its three: `%s`" % picked)
	check_eq(_director.run.music.get(1, &""), picked, "the run keeps it")
	var fights := 0
	while fights < 3 and _director.run.room <= _director.run.tier.size():
		var info := _director.room_info()
		check_eq(info.get("music", &""), picked, "room %d (%s): the tier's track still" % [info.get("room"), info.get("type")])
		if _director.state == RunDirector.State.FIGHT:
			fights += 1
			_step(music, 0.1)
			check_eq(music.playing(), picked, "room %d's fight plays it" % info.get("room"))
			await _clear_room()
			_step(music, 0.1)
			check_eq(music.playing(), &"", "cleared: going")
		await _next_door()
	check_eq(fights, 3, "control: three fights met")
	var rooms: Array = _log.snapshot()["rooms"]
	check(rooms.size() >= 3, "control: the record's rooms (%d)" % rooms.size())
	for room: Dictionary in rooms:
		check_eq(String(room.get("music", "?")), String(picked), "§13.11 (52) the record's room %s: its `music`" % room.get("tier_room", "?"))
	# The run after it: another track on the same tier.
	_director.begin(520015)
	await physics_frames(3)
	var next: StringName = _director.room_info().get("music", &"")
	check(MusicVariants.TIER_1.has(next) and next != picked, "the next run's tier 1: another of the three (`%s` after `%s`)" % [next, picked])
	return true
