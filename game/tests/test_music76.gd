## Rules §13.11 (task 76, the author: «нужно сгенерить три музыкальные темы на этот
## уровень / более подходящий бумагам и тд»; task 76.2, the author on them: «кадровик
## обе прикольные, танго лучше но первую тему можно оставить и утащить например на
## мини-босса … темный синт вообще не вписывается в мотив первых двух файтов / либо
## переделать либо в игре оставить только 1 и 2 / индастриал особенно хорощо будет
## смотреться в комнатах где очень много врагов»):
## - tier 3 («Учреждение») has two fight tracks, tier3_fight and tier3_fight_industrial;
##   its synth is gone from the game;
## - the room picks, not the seed: a crowded room (the typists' room, the dense room of
##   task 75, «Аврал») plays the industrial one, the rest tier3_fight; each goes on
##   from where it stopped; `music/t3_crowd_industrial` 0 - tier3_fight everywhere;
## - task 76.5 (the author: «может быть версия картотеки б все таки лучше чем ничего и
##   ее можно воткнуть третьей темой на уровень»; on the lead's «в обычных комнатах на
##   каждый ран по сиду выбирается трек 1 или „Картотека b“» - «да давай так»): the
##   rooms that are not crowded play one track for the whole tier, tier3_fight or
##   tier3_fight_clockwork by the run's seed, kept to the tier's end; the crowded ones
##   the industrial as before; `music/variants` 0 or no file - tier3_fight;
## - the Kadrovik's hall plays his tango (kadrovik_boss), «Начальник отдела»'s room the
##   procession (chief_boss), each from its start; another elite room is a fight;
## - tiers 1 and 2 as they were: three tracks each, by the seed, no kind twice in a row;
## - the roof's stairs and the roof keep tier 2's.
## Each file there, looped, 75 s, brought to the fight's -18; hurt stands over its loud
## part (§13.4, 49.P1).
extends TestCase

const SOURCE := &"test_music76"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SEEDS := 60
const OUT := 3.1
const PLAIN := &"tier3_fight"
const INDUSTRIAL := &"tier3_fight_industrial"
const SYNTH := &"tier3_fight_synth"
const CLOCKWORK := &"tier3_fight_clockwork"
const KADROVIK := &"kadrovik_boss"
const CHIEF := &"chief_boss"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


## The variants on (TestCase pins 0) and a run of three tiers (TestCase pins 1).
func pinned() -> Dictionary:
	return {&"music/variants": 1.0, &"run/tiers": 3.0}


func cleanup() -> void:
	super.cleanup()
	var game := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	if game != null:
		game.set_process(true)
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	MusicVariants.forget()
	MusicEntry.forget()
	MusicDirector.missing.clear()


## The test's own director; the game's one stands still meanwhile (it hears the
## same events and would keep the tracks' places too).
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


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _run(seed: int, level: int) -> RunState:
	var run := RunState.start(seed)
	run.level = level
	return run


func _room(type: StringName, crowd: bool, more: Dictionary = {}) -> Dictionary:
	var info := {"level": 3, "type": type, "crowd": crowd}
	info.merge(more)
	return info


func test_tier_3_s_tracks_and_the_bosses_themes_are_there_looped_and_at_the_fight_s_loudness() -> bool:
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	check_eq(MusicVariants.of_tier(3), [PLAIN, INDUSTRIAL, CLOCKWORK] as Array[StringName], "§13.11 (76.2, 76.5) tier 3's three, tier3_fight first")
	check_eq(MusicVariants.of_tier(3)[0], MusicDirector.FIGHT_3, "MusicDirector's FIGHT_3 the same")
	check(MusicVariants.added().has(INDUSTRIAL) and MusicVariants.added().has(CLOCKWORK), "§13.11 (76.5) both of tier 3's others among the added")
	for id: StringName in [PLAIN, INDUSTRIAL, CLOCKWORK, KADROVIK, CHIEF]:
		check(MusicDirector.all_tracks().has(id), "`%s` among the tracks that may sound" % id)
		check(MusicDirector.is_there(id), "§13.11 (76.2) `%s`: its MP3" % id)
		if not MusicDirector.is_there(id):
			continue
		var stream := load(MusicDirector.DIR % id) as AudioStreamMP3
		check(stream != null, "`%s` reads as an MP3 stream" % id)
		if stream == null:
			continue
		check(stream.loop, "`%s` looped (its import)" % id)
		check_near(stream.get_length(), 75.0, "`%s` 75 s, as the tiers' before" % id, 1.0)
		check(own.has(id), "`%s` measured (tools/audio/levels.py --write)" % id)
		check_near(float(own.get(id, 0.0)) + MusicDirector.level_db(id), -18.0, "`%s` brought to the fight's -18" % id, 0.01)
	return true


func test_tier_3_never_plays_the_synth() -> bool:
	check(not MusicDirector.is_there(SYNTH), "§13.11 (76.2) tier3_fight_synth's file gone")
	check(not MusicDirector.all_tracks().has(SYNTH), "not among the tracks that may sound")
	check(not SfxPlayer.LEVEL_TABLE.MUSIC_LUFS.has(SYNTH), "nor among the measured")
	for seed in range(1, SEEDS + 1):
		MusicVariants.forget()
		for crowd: bool in [false, true]:
			var id := MusicVariants.enter(_run(seed, 3), crowd)
			check(id != SYNTH, "§13.11 (76.2) seed %d, crowd %s: not the synth" % [seed, crowd])
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, false, {"music": SYNTH})), PLAIN, "a room naming the synth: tier3_fight")
	return true


func test_a_crowded_room_plays_the_industrial_a_plain_one_tier3_fight() -> bool:
	check(MusicVariants.crowded(true, &""), "§13.11 (76.2) the typists' or the dense room: crowded")
	check(MusicVariants.crowded(false, Decree.RUSH), "«Аврал»: crowded")
	check(not MusicVariants.crowded(false, &""), "a plain room: not")
	check(not MusicVariants.crowded(false, Decree.AUDIT), "another decree: not")
	for seed in range(1, 21):
		var run := _run(seed, 3)
		check_eq(MusicVariants.enter(run, true), INDUSTRIAL, "§13.11 (76.2) seed %d, a crowded room: the industrial" % seed)
		var plain := MusicVariants.enter(run, false)
		check(plain == PLAIN or plain == CLOCKWORK, "§13.11 (76.5) seed %d, a plain room: tier3_fight or tier3_fight_clockwork (%s)" % [seed, plain])
	for type: StringName in [TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE]:
		check_eq(MusicDirector.track_for(false, true, null, _room(type, true)), INDUSTRIAL, "§13.11 (76.2) a crowded %s: the industrial" % type)
		check_eq(MusicDirector.track_for(false, true, null, _room(type, false)), PLAIN, "a plain %s naming none: tier3_fight" % type)
		check_eq(MusicDirector.track_for(false, true, null, _room(type, false, {"music": CLOCKWORK})), CLOCKWORK, "§13.11 (76.5) a plain %s naming tier3_fight_clockwork: it" % type)
		check_eq(MusicDirector.track_for(false, true, null, _room(type, true, {"music": CLOCKWORK})), INDUSTRIAL, "a crowded %s naming it: the industrial (the room's mark decides)" % type)
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, false, {"music": INDUSTRIAL})), PLAIN, "a plain room naming the industrial: tier3_fight (the room's mark decides)")
	check_eq(MusicDirector.track_for(false, false, null, _room(TierPlan.FIGHT, true)), &"", "out of a fight: none, as before")
	return true


func test_the_knob_at_0_plays_tier3_fight_everywhere() -> bool:
	check_near(Tuning.default_of(&"music/t3_crowd_industrial") if Tuning.has_key(&"music/t3_crowd_industrial") else MusicVariants.TUNING[&"music/t3_crowd_industrial"], 1.0, "§13.11 (76.2) `music/t3_crowd_industrial` 1 by default", 0.0001)
	_knob(&"music/t3_crowd_industrial", 0.0)
	for seed in range(1, 21):
		var run := _run(seed, 3)
		var plain := MusicVariants.enter(run, false)
		check_eq(MusicVariants.enter(run, true), plain, "§13.11 (76.2, 76.5) the knob 0, seed %d, a crowded room: the tier's plain track (%s)" % [seed, plain])
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, true)), PLAIN, "the knob 0: a crowded room's fight tier3_fight")
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.HORDE, true)), PLAIN, "and a horde's")
	Tuning.remove_modifiers(SOURCE)
	_knob(&"music/variants", 0.0)
	check_eq(MusicVariants.enter(_run(1, 3), true), PLAIN, "`music/variants` 0: tier3_fight too")
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, true)), PLAIN, "`music/variants` 0: a crowded room's fight tier3_fight")
	for seed in range(1, 21):
		var run := _run(seed, 3)
		check_eq(MusicVariants.enter(run, false), PLAIN, "§13.11 (76.5) `music/variants` 0, seed %d, a plain room: tier3_fight" % seed)
		check(not run.music.has(3), "seed %d: nothing kept with the knob 0" % seed)
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, false, {"music": CLOCKWORK})), PLAIN, "`music/variants` 0: a plain room naming tier3_fight_clockwork plays tier3_fight")
	return true


## Task 76.5: over seeds 1-20 the plain rooms get both tracks; one run's tier keeps
## its track whatever its rooms (crowded between, many calls); the same seed the same
## track, launch after launch (no «not twice in a row»: the seed alone).
func test_tier_3_s_plain_rooms_one_track_by_the_seed() -> bool:
	var met := {PLAIN: 0, CLOCKWORK: 0}
	var by_seed := {}
	for seed in range(1, 21):
		var run := _run(seed, 3)
		var first := MusicVariants.enter(run, false)
		check(met.has(first), "§13.11 (76.5) seed %d: tier3_fight or tier3_fight_clockwork (%s)" % [seed, first])
		met[first] = int(met.get(first, 0)) + 1
		by_seed[seed] = first
		check_eq(run.music.get(3, &""), first, "seed %d: kept for the tier (run.music)" % seed)
		for room in 12:
			var crowd := room % 3 == 1
			var id := MusicVariants.enter(run, crowd)
			check_eq(id, INDUSTRIAL if crowd else first, "§13.11 (76.5) seed %d room %d (crowded %s): the tier's track holds" % [seed, room, crowd])
			check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, crowd, {"music": id})), id, "seed %d room %d: its fight plays it" % [seed, room])
	for seed in range(1, 21):
		check_eq(MusicVariants.enter(_run(seed, 3), false), by_seed[seed], "§13.11 (76.5) seed %d again in this launch: the same track (the seed alone)" % seed)
	MusicVariants.forget()
	for seed in range(1, 21):
		check_eq(MusicVariants.enter(_run(seed, 3), true), INDUSTRIAL, "seed %d: a crowded first room the industrial" % seed)
		var run := _run(seed, 3)
		MusicVariants.enter(run, true)
		check_eq(MusicVariants.enter(run, false), by_seed[seed], "seed %d, the tier begun by a crowded room: the same plain track" % seed)
	check(int(met[PLAIN]) > 0, "§13.11 (76.5) over seeds 1-20 tier3_fight met (%s)" % met)
	check(int(met[CLOCKWORK]) > 0, "over seeds 1-20 tier3_fight_clockwork met (%s)" % met)
	print("NOTE 76.5 tier 3's plain track over seeds 1-20: tier3_fight %d, tier3_fight_clockwork %d" % [met[PLAIN], met[CLOCKWORK]])
	return true


## Task 76.5: tier3_fight_clockwork's file not there - every plain room tier3_fight.
func test_no_clockwork_file_plays_tier3_fight() -> bool:
	MusicDirector.missing.append(CLOCKWORK)
	for seed in range(1, 21):
		var run := _run(seed, 3)
		check_eq(MusicVariants.enter(run, false), PLAIN, "§13.11 (76.5) no file, seed %d: tier3_fight" % seed)
		check_eq(MusicVariants.enter(run, true), INDUSTRIAL, "no file, seed %d: a crowded room the industrial as before" % seed)
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.FIGHT, false, {"music": CLOCKWORK})), PLAIN, "no file: a room naming it plays tier3_fight")
	return true


func test_the_kadrovik_and_the_chief_their_own_themes() -> bool:
	var kadrovik := {"level": 3, "type": TierPlan.BOSS, "layout": OfficeRooms.BOSS_HALL_ID, "crowd": true, "music": INDUSTRIAL}
	check_eq(MusicDirector.track_for(false, true, null, kadrovik), KADROVIK, "§13.11 (76.2) the Kadrovik's hall: his tango")
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.ELITE, false, {"chief": true})), CHIEF, "«Начальник отдела»'s room: the procession")
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.ELITE, true, {"chief": true})), CHIEF, "his room crowded or not: his")
	check_eq(MusicDirector.track_for(false, true, null, _room(TierPlan.ELITE, false, {"chief": false})), PLAIN, "another elite room of tier 3: a fight, tier3_fight")
	check_eq(MusicDirector.track_for(false, false, null, _room(TierPlan.ELITE, false, {"chief": true})), &"", "his room out of the fight: none")
	# The other bosses as they were.
	check_eq(MusicDirector.track_for(false, true, null, {"level": 1, "type": TierPlan.BOSS, "layout": &"boss_hall"}), MusicDirector.TRIO, "the Triple-Faced: hers")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.BOSS, "layout": AssemblyHall.ID}), MusicDirector.BRIGADE, "the Brigade: its")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.BOSS, "layout": RoomTemplates.TIER2_BOSS}), MusicDirector.FIGHT_2, "tier 2's stand-in: tier2_fight")
	# The roof past three tiers (run/roof 1: level 4) and its stairs: tier 2's, as before.
	_knob(&"run/roof", 1.0)
	var roof_level := Tiers.roof_level()
	check_eq(roof_level, 4, "control: the roof is level 4 past three tiers")
	check_eq(MusicDirector.track_for(false, true, null, {"level": roof_level, "type": TierPlan.BOSS, "layout": &"roof"}), MusicDirector.FIGHT_2, "the roof: tier2_fight, as before")
	check_eq(MusicVariants.of_tier(roof_level), MusicVariants.TIER_2, "the roof's stairs: tier 2's tracks, as before")
	# Two tiers only (run/tiers 2): level 3 is the roof's - no Kadrovik there.
	_knob(&"run/tiers", 2.0)
	check_eq(MusicDirector.track_for(false, true, null, {"level": 3, "type": TierPlan.BOSS, "layout": &"roof"}), MusicDirector.FIGHT_2, "run/tiers 2: level 3's boss room the roof's, tier2_fight")
	check_eq(MusicVariants.of_tier(3), MusicVariants.TIER_2, "run/tiers 2: level 3 is the roof's, tier 2's tracks")
	return true


func test_the_bosses_themes_play_from_their_start() -> bool:
	var music := _music()
	await frames(1)
	_fight(music, _room(TierPlan.FIGHT, false), 30.0)
	check(MusicEntry.place(PLAIN) > 30.0, "control: tier3_fight's place kept (%.1f)" % MusicEntry.place(PLAIN))
	for room: Dictionary in [_room(TierPlan.ELITE, false, {"chief": true, "music": PLAIN, "music_at": -1.0}), {"level": 3, "type": TierPlan.BOSS, "layout": OfficeRooms.BOSS_HALL_ID, "music": PLAIN, "music_at": -1.0}]:
		Events.tier_room_started.emit(room)
		Events.wave_started.emit(0, 1)
		_step(music, 0.1)
		var id := music.playing()
		check(id == CHIEF or id == KADROVIK, "control: a boss's theme (%s)" % id)
		check_near(music.began_at(id), 0.0, "§13.11 (76.2) `%s` from its start" % id, 0.001)
		check(music.player_of(PLAIN) == null, "not tier3_fight with it")
		Events.room_cleared.emit()
		_step(music, OUT)
	return true


## A fight as the director lays it (the entry fixed as the room begins), cleared and
## the music out: the second its track began at.
func _fight(music: MusicDirector, room: Dictionary, seconds: float, plain: StringName = PLAIN) -> float:
	var id := MusicVariants.of_room(bool(room.get("crowd", false)), plain)
	var info := room.duplicate()
	info["music"] = id
	info["music_at"] = MusicEntry.enter(id)
	Events.tier_room_started.emit(info)
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), id, "control: the fight plays `%s`" % id)
	var began := music.began_at(id)
	_step(music, seconds - 0.1)
	Events.room_cleared.emit()
	_step(music, OUT)
	check(music.player_of(id) == null, "control: `%s` out after the clear" % id)
	return began


func test_each_of_tier_3_s_tracks_goes_on_from_where_it_stopped() -> bool:
	_knob(&"music/room_entry", 1.0)
	var music := _music()
	await frames(1)
	for id: StringName in [PLAIN, INDUSTRIAL, CLOCKWORK]:
		check(MusicEntry.follows(id), "§13.11 (76, 76.5) `%s`'s place kept as the tiers' before" % id)
	check_near(_fight(music, _room(TierPlan.FIGHT, false), 30.0), 0.0, "control: tier3_fight's first room from the start", 0.001)
	var plain_stopped := MusicEntry.place(PLAIN)
	check_near(_fight(music, _room(TierPlan.FIGHT, true), 20.0), 0.0, "§13.11 (76.2) the first crowded room: the industrial from its start", 0.001)
	var industrial_stopped := MusicEntry.place(INDUSTRIAL)
	check(industrial_stopped > 20.0, "control: the industrial's place kept (%.1f)" % industrial_stopped)
	check_near(_fight(music, _room(TierPlan.FIGHT, false), 25.0), plain_stopped, "§13.11 (52.2, 76.2) a plain room after it: tier3_fight from where it stopped", 0.05)
	check_near(_fight(music, _room(TierPlan.HORDE, true), 20.0), industrial_stopped, "a crowded room again: the industrial from where it stopped", 0.05)
	# Task 76.5: tier3_fight_clockwork (a run whose seed picked it) the same.
	check_near(_fight(music, _room(TierPlan.FIGHT, false), 30.0, CLOCKWORK), 0.0, "§13.11 (76.5) tier3_fight_clockwork's first room from the start", 0.001)
	var clockwork_stopped := MusicEntry.place(CLOCKWORK)
	check(clockwork_stopped > 30.0, "control: its place kept (%.1f)" % clockwork_stopped)
	_fight(music, _room(TierPlan.FIGHT, true), 20.0)
	check_near(_fight(music, _room(TierPlan.FIGHT, false), 20.0, CLOCKWORK), clockwork_stopped, "§13.11 (76.5) after a crowded room: tier3_fight_clockwork from where it stopped", 0.05)
	return true


func test_tiers_1_and_2_as_they_were() -> bool:
	check_eq(MusicVariants.of_tier(1), [&"tier1_fight", &"tier1_fight_industrial", &"tier1_fight_synth"] as Array[StringName], "§13.11 (76.2) tier 1's three as before")
	check_eq(MusicVariants.of_tier(2), [&"tier2_fight", &"tier2_fight_industrial", &"tier2_fight_synth"] as Array[StringName], "tier 2's three as before")
	var met := {1: {}, 2: {}}
	var last := -1
	var last_of := {1: -1, 2: -1}
	for seed in range(1, SEEDS + 1):
		var run := _run(seed, 1)
		for level: int in [1, 2, 3]:
			run.level = level
			var id := MusicVariants.enter(run, true)
			if level == 3:
				check_eq(id, INDUSTRIAL, "seed %d: tier 3 by its room" % seed)
				continue
			met[level][id] = true
			var kind := MusicVariants.of_tier(level).find(id)
			check(kind >= 0, "seed %d tier %d: the tier's own (%s)" % [seed, level, id])
			check(kind != last, "§13.11 (52, 76.2) seed %d tier %d: not the kind before (%d), tier 3 between none of it" % [seed, level, kind])
			check(kind != int(last_of[level]), "seed %d tier %d: not this tier's of the run before (%d)" % [seed, level, kind])
			last = kind
			last_of[level] = kind
	for level: int in [1, 2]:
		check_eq((met[level] as Dictionary).size(), 3, "over %d seeds tier %d met all three" % [SEEDS, level])
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.FIGHT, "music": MusicVariants.TIER_2[2], "crowd": true}), MusicVariants.TIER_2[2], "tier 2: the room's variant, its mark no matter")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 1, "type": TierPlan.FIGHT, "music": MusicVariants.TIER_1[1]}), MusicVariants.TIER_1[1], "tier 1: the room's variant")
	return true


## Hurt's loudest 100 ms over tier 3's and its bosses' loud tenths at the fight's
## loudness with the dip: no less than over the tracks before (test_fight_mix49: 7 dB).
func test_hurt_stands_over_tier_3_s_loud_part() -> bool:
	var table := SfxPlayer.LEVEL_TABLE
	var audio := add_node(AudioDirector.new()) as AudioDirector
	await frames(1)
	var hurt := float(table.CUE_PEAK.get(&"hurt", 0.0)) + audio.files.heard_db(&"hurt")
	var margins: Array[String] = []
	for id: StringName in [PLAIN, INDUSTRIAL, CLOCKWORK, KADROVIK, CHIEF]:
		check(table.MUSIC_LOUD.has(id), "`%s`'s loud tenth measured" % id)
		var loud := float(table.MUSIC_LOUD.get(id, 0.0)) + MusicDirector.level_db(id)
		var over := hurt - (loud + MusicDirector.tuned(&"music/hurt_duck_db"))
		margins.append("%s %+.1f" % [id, over])
		check(over >= 7.0, "§13.4 (49.P1) hurt %.1f dB over `%s`'s loud tenth with the dip" % [over, id])
	print("NOTE 76 hurt over tier 3's tracks at -18 with the dip: %s" % ", ".join(margins))
	return true


func _build() -> void:
	_knob(&"run/structure", 1.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"run/start_at_boss", 0.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_arena = add_node(Arena.new()) as Arena
	var stub := add_node(PlayerStub.new()) as PlayerStub
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {}
	var roles: Array[StringName] = [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER,
		LevelTable.KAMIKAZE, Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED, ChiefRoom.ROLE]
	roles.append_array(OfficeForce.ROLES)
	for role: StringName in roles:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)


func _clear_room() -> void:
	for step in 1200:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d.%d was never cleared" % [_director.run.level, _director.run.room])


func _take_door() -> bool:
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await physics_frames(3)
			return true
	return false


## A run through tier 3 by the director, every room from the second a dense one
## (`t3/dense_room` 1, the typists' room 0): its info marks it crowded and names the
## industrial, the music plays it; the first room and «Пневмопочта»'s (tier 2's
## workers, no tier 3 composing) plain - the run's plain track (76.5: tier3_fight or
## tier3_fight_clockwork, the same in each); the chief's room marked, his theme from
## its start.
func test_a_run_through_tier_3_marks_the_crowded_rooms_and_the_chief_s() -> bool:
	_knob(&"t3/dense_room", 1.0)
	_knob(&"t3/typist_room", 0.0)
	_build()
	var music := _music()
	await frames(1)
	_director.begin(7620)
	await physics_frames(3)
	if _director.on_stairs():
		_director.basement_talk().exit_asked.emit()
		await physics_frames(4)
	check_eq(_director.run.level, 3, "control: tier 3")
	var seen := {"plain": 0, "crowd": 0, "chief": 0}
	var plain: StringName = _director.run.music.get(3, &"")
	check(plain == PLAIN or plain == CLOCKWORK, "§13.11 (76.5) the run's plain track picked as it came to tier 3 (%s)" % plain)
	for step in 14:
		var run := _director.run
		var type := run.tier.type_of(run.room)
		var info := _director.room_info()
		if _director.state == RunDirector.State.FIGHT and type != TierPlan.BOSS:
			var chief := ChiefRoom.is_chief(run.tier.rooms[run.room - 1])
			check_eq(bool(info.get("chief", false)), chief, "§13.11 (76.2) room %d: the chief's mark" % run.room)
			var expected := plain
			if chief:
				expected = CHIEF
				seen["chief"] += 1
				check_near(float(info.get("music_at", 0.0)), -1.0, "the chief's room: from its start (`music_at` -1)", 0.001)
			else:
				var dense := int(info.get("ordinal", 0)) >= OfficeForce.TYPIST_ROOM_FROM and run.path != TierPlan.VENT
				check_eq(bool(info.get("crowd", false)), dense, "§13.11 (76.2) room %d (ordinal %d, %s): crowded %s" % [run.room, info.get("ordinal"), run.path, dense])
				expected = INDUSTRIAL if dense else plain
				check_eq(info.get("music", &""), expected, "room %d: its info names `%s`" % [run.room, expected])
				seen["crowd" if dense else "plain"] += 1
			_step(music, 0.1)
			check_eq(music.playing(), expected, "§13.11 (76.2) room %d's fight plays `%s`" % [run.room, expected])
			await _clear_room()
			_step(music, OUT)
		if type == TierPlan.BOSS or seen["chief"] > 0 and seen["crowd"] > 0 and seen["plain"] > 0:
			break
		if not await _take_door():
			break
	check(seen["plain"] > 0, "control: a plain room met (%s)" % seen)
	check(seen["crowd"] > 0, "control: a dense room met (%s)" % seen)
	check(seen["chief"] > 0, "control: the chief's room met (%s)" % seen)
	return true
