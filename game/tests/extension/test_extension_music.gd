## Extension probe «a level's own fight music» (docs/engineering.md §14 П4, П8): a stand-in set of tracks is given to a
## tier through the extension point alone (MusicVariants.give) and plays through its rooms. Green means, with no file of
## the game edited:
## 1. the set is one row (MusicSet.from_row): its ordinary rooms' tracks, its crowded rooms' track, its memory;
## 2. a run of the director on that tier names one ordinary track in every ordinary room and the crowd's in a crowded
##    one, and the music plays them; the row with no crowd track plays the ordinary one there;
## 3. taken back, the tier has its own set again.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const TIER := 3
const NUMBER := 90
const SOURCE := &"test_extension_music"
## Files of the game's in places that are not theirs.
const ROW := {
	"plain": [&"trio_boss", &"brigade_boss"], "crowd": &"kadrovik_boss", "memory": MusicSet.Memory.OWN,
}
## Straight to tier 3, every room of it from the second a dense one: crowded.
const KNOBS: Dictionary[StringName, float] = {
	&"run/start_tier": 3.0, &"t3/dense_room": 1.0, &"t3/typist_room": 0.0,
	&"wave/spawn_telegraph": 0.0, &"wave/clear_beat": 0.0,
}

var _arena: Arena
var _waves: WaveDirector


func cleanup() -> void:
	MusicVariants.take(TIER)
	MusicVariants.forget()
	MusicEntry.forget()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func test_a_row_of_a_set_is_checked() -> bool:
	check(MusicSet.row_errors(ROW).is_empty(), "the stand-in's row a MusicSet's: %s" % [MusicSet.row_errors(ROW)])
	for number: int in MusicVariants.SETS:
		check(MusicSet.row_errors(MusicVariants.SETS[number]).is_empty(), "set %d a MusicSet's row" % number)
	check_eq(MusicSet.row_errors({"plain": [&"x"], "crowd": &"", "crowds": 1}), PackedStringArray(["missing memory", "unknown crowds"]), "a key missing, a key more: told")
	check_eq(MusicSet.row_errors({"plain": [], "crowd": &"", "memory": MusicSet.Memory.NONE}), PackedStringArray(["no plain track"]), "no ordinary track: told")
	return true


func test_a_new_set_plays_through_its_tier() -> bool:
	var before := MusicVariants.set_of(TIER).number
	var given := MusicSet.from_row(NUMBER, ROW)
	MusicVariants.give(TIER, given)
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	var music := add_node(MusicDirector.new()) as MusicDirector
	var director := await _run()
	check_eq(director.run.level, TIER, "control: the tier given the set")
	var plain: StringName = director.run.music.get(NUMBER, &"")
	check(given.plain.has(plain), "one of its ordinary tracks picked (`%s`)" % plain)
	var met: Dictionary[bool, int] = {false: 0, true: 0}
	for _step: int in 8:
		var info := director.room_info()
		if director.state == RunDirector.State.FIGHT and not info.chief:
			var expected := given.crowd if info.crowd else plain
			check_eq(info.music, expected, "room %d (crowded %s) names it" % [info.room, info.crowd])
			await frames(2)
			check_eq(music.playing(), expected, "room %d: its fight plays it" % info.room)
			met[info.crowd] += 1
			await _clear(director)
		if met[true] > 0 and met[false] > 0 or not await _next_door(director):
			break
	check(met[true] > 0 and met[false] > 0, "control: an ordinary and a crowded room met (%s)" % met)
	MusicVariants.take(TIER)
	check_eq(MusicVariants.set_of(TIER).number, before, "taken back: the tier's own set")
	return true


## Runs in a row: each of its two ordinary tracks in turn, whatever tiers 1-2 played between.
func test_its_memory_is_its_own() -> bool:
	MusicVariants.give(TIER, MusicSet.from_row(NUMBER, ROW))
	var last := &""
	for run_seed: int in range(1, 21):
		var run := RunState.start(run_seed)
		run.level = 1
		MusicVariants.enter(run)
		run.level = TIER
		var id := MusicVariants.enter(run)
		check(id != last, "seed %d: not the track of the run before (`%s`)" % [run_seed, id])
		last = id
	return true


## The row with no crowd track: the crowd plays the ordinary one; the one key filled: its own.
func test_a_crowd_track_is_one_key_of_the_row() -> bool:
	var row := ROW.duplicate()
	row["crowd"] = &""
	for crowd: StringName in [&"", &"kadrovik_boss"]:
		row["crowd"] = crowd
		MusicVariants.give(TIER, MusicSet.from_row(NUMBER, row))
		var run := RunState.start(7)
		run.level = TIER
		var plain := MusicVariants.enter(run, false)
		check_eq(MusicVariants.enter(run, true), plain if crowd == &"" else crowd, "crowd `%s`: a crowded room" % crowd)
	return true


## A run of the director with stand-in enemies, begun at the tier's first room.
func _run() -> RunDirector:
	MetaPerks.open_tier(TIER)
	_arena = add_node(Arena.new()) as Arena
	var hero := add_node(HeroStub.new(100000.0)) as HeroStub
	_waves = add_node(WaveDirector.new()) as WaveDirector
	var director := add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in Roles.TABLE:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(_arena, hero, _waves, scenes)
	director.begin(7620)
	await physics_frames(3)
	if director.on_stairs():
		RunSteps.answer_finds(director)
		director.basement_talk().exit_asked.emit()
		await RunSteps.room_built(director)
	return director


func _clear(director: RunDirector) -> void:
	for _step: int in 1200:
		if director.state != RunDirector.State.FIGHT:
			return
		for enemy: Node3D in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d was never cleared" % director.run.room)


func _next_door(director: RunDirector) -> bool:
	RunSteps.answer_finds(director)
	for door: Door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await RunSteps.room_built(director)
			return true
	return false
