## Rules §13.11 (task 52, the author: «еще по 2 варианта музыкального сопровождения
## уровней 1 и 2 (НЕ БОССОВ) хочу разнообразить музыку… один индастриал с ломаным
## ритмом и запилами, второй на твой вкус»): a tier's fights have three tracks - its
## first (tier1_fight, tier2_fight), an industrial one with a broken rhythm and
## guitar leads (`_industrial`) and a dark synth drive (`_synth`).
## - One is picked as the run comes to the tier (the tier's first room), by the
##   run's seed, and kept for the whole tier (RunState.music); the room's info
##   carries it (`music`) to MusicDirector and into the run's record.
## - No kind twice in a row where there is a choice: not the one of the tier before
##   (the last picked), nor the one this tier had in the run before - this game's
##   launch remembers them (a fresh launch picks by the seed alone).
## - A boss's room, the roof and tier 2's stand-in play what they did (MusicDirector).
## - `music/variants` 0: the tier's first track only, as before the task.
## - A variant with no file is not picked.
## Task 76 (the author: «нужно сгенерить три музыкальные темы на этот уровень / более
## подходящий бумагам»): tier 3 («Учреждение») has its own three - tier3_fight,
## tier3_fight_industrial, tier3_fight_synth - in place of tier 2's it played; the
## roof's stairs keep tier 2's (tier_of()).
class_name MusicVariants
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1: a tier's fight track is one of its three; 0: its first only.
	&"music/variants": 1.0,
}
## A tier's tracks, its first one first: the kinds (BASE, INDUSTRIAL, SYNTH) by index.
const TIER_1: Array[StringName] = [&"tier1_fight", &"tier1_fight_industrial", &"tier1_fight_synth"]
const TIER_2: Array[StringName] = [&"tier2_fight", &"tier2_fight_industrial", &"tier2_fight_synth"]
const TIER_3: Array[StringName] = [&"tier3_fight", &"tier3_fight_industrial", &"tier3_fight_synth"]
const BASE := 0
## Its own stream of the run's seed (RunState.rng's are by the room: this one is the tier's).
const STREAM := 5201

## This launch's memory: the kind picked last, and the last one of each tier (1, 2).
static var _last: int = -1
static var _last_of: Dictionary[int, int] = {}


static func is_on() -> bool:
	return Tuning.f(&"music/variants", TUNING[&"music/variants"]) >= 0.5


## The tier whose tracks `level` plays: 1, 2, or 3 (tier 3 itself when the run has
## it, run/tiers 3 - task 76); the roof's stairs past them 2's, as before.
static func tier_of(level: int) -> int:
	if level <= 1:
		return 1
	return 3 if level == 3 and Tiers.count() >= 3 else 2


## The tracks of the tier of `level` (tier_of()).
static func of_tier(level: int) -> Array[StringName]:
	match tier_of(level):
		1:
			return TIER_1
		3:
			return TIER_3
	return TIER_2


## Every variant beside the tiers' first tracks (their files, levels, the tests').
static func added() -> Array[StringName]:
	return [TIER_1[1], TIER_1[2], TIER_2[1], TIER_2[2], TIER_3[1], TIER_3[2]]


## `id` is one of the tiers' fight tracks.
static func is_fight(id: StringName) -> bool:
	return TIER_1.has(id) or TIER_2.has(id) or TIER_3.has(id)


## The kinds (the indices in of_tier()) of `level`'s tier with a file, outside `avoid`.
static func kinds(level: int, avoid: Array[int] = []) -> Array[int]:
	var tracks := of_tier(level)
	var out: Array[int] = []
	for kind in tracks.size():
		if not avoid.has(kind) and MusicDirector.is_there(tracks[kind]):
			out.append(kind)
	return out


## The kind for `level` of the run of `run_seed`: one of kinds() outside `avoid`, by
## the seed; BASE when none is left.
static func pick(run_seed: int, level: int, avoid: Array[int] = []) -> int:
	var left := kinds(level, avoid)
	if left.is_empty():
		return BASE
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, tier_of(level), STREAM])
	return left[rng.randi_range(0, left.size() - 1)]


## The track of `run`'s tier, picked at the first call there and kept (run.music):
## not the last picked kind nor this tier's last one (the last picked alone, then
## any, when that leaves none). The knob off: the tier's first, nothing remembered.
static func enter(run: RunState) -> StringName:
	var tier := tier_of(maxi(run.level, 1))
	var tracks := of_tier(run.level)
	if not is_on():
		return tracks[BASE]
	if run.music.has(tier):
		return run.music[tier]
	var avoid: Array[int] = [_last, int(_last_of.get(tier, -1))]
	if kinds(tier, avoid).is_empty():
		avoid = [_last]
	if kinds(tier, avoid).is_empty():
		avoid = []
	var kind := pick(run.run_seed, tier, avoid)
	_last = kind
	_last_of[tier] = kind
	run.music[tier] = tracks[kind]
	return tracks[kind]


## What a fight of the room of `info` (Events.tier_room_started) plays where its
## tier's first track is `base`: the room's variant (`music`) when it is this
## tier's and its file is there, the knob on; else `base`.
static func track(info: Dictionary, base: StringName) -> StringName:
	var id: StringName = info.get("music", &"")
	if id == &"" or id == base or not is_on():
		return base
	var tracks := of_tier(int(info.get("level", 1)))
	return id if tracks[BASE] == base and tracks.has(id) and MusicDirector.is_there(id) else base


## The launch's memory cleared (a test's).
static func forget() -> void:
	_last = -1
	_last_of.clear()
