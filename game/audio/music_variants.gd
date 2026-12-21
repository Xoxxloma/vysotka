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
## подходящий бумагам»): tier 3 («Учреждение») has its own tracks in place of tier 2's
## it played; the roof's stairs keep tier 2's (tier_of()).
## Task 76.2 (the author on them: «темный синт вообще не вписывается в мотив первых двух
## файтов / либо переделать либо в игре оставить только 1 и 2 / индастриал особенно
## хорощо будет смотреться в комнатах где очень много врагов»): tier 3 has two -
## tier3_fight and tier3_fight_industrial, no synth - and the room picks, not the seed:
## a crowded room (crowded(): OfficeForce's typists' or dense room, «Аврал») plays
## the industrial one, the rest tier3_fight; each goes on from where it stopped
## (MusicEntry), one fades into the other as any. `music/t3_crowd_industrial` 0 (or
## `music/variants` 0): tier3_fight everywhere. Tier 3 is no part of the seed's pick
## nor of «no kind twice in a row» (tiers 1-2 as they were).
## Task 76.5 (the author: «может быть версия картотеки б все таки лучше чем ничего и ее
## можно воткнуть третьей темой на уровень»; on the lead's «в обычных комнатах на каждый
## ран по сиду выбирается трек 1 или „Картотека b“» - «да давай так»): tier 3's third,
## tier3_fight_clockwork. Its rooms that are not crowded play one track for the whole
## tier - tier3_fight or tier3_fight_clockwork, picked by the run's seed as the run comes
## to the tier (pick(), STREAM) and kept (run.music[3]); no «not twice in a row» there,
## the seed alone, and tiers 1-2's memory untouched. The crowded rooms the industrial,
## as in 76.2. `music/variants` 0, or the file not there: tier3_fight.
class_name MusicVariants
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1: a tier's fight track is one of its three; 0: its first only.
	&"music/variants": 1.0,
	## Task 76.2: 1 - tier 3's crowded rooms play tier3_fight_industrial; 0 - tier3_fight.
	&"music/t3_crowd_industrial": 1.0,
}
## A tier's tracks, its first one first: the kinds (BASE, INDUSTRIAL, SYNTH) by index
## (tier 3 BASE, INDUSTRIAL - task 76.2 - and CLOCKWORK, task 76.5).
const TIER_1: Array[StringName] = [&"tier1_fight", &"tier1_fight_industrial", &"tier1_fight_synth"]
const TIER_2: Array[StringName] = [&"tier2_fight", &"tier2_fight_industrial", &"tier2_fight_synth"]
const TIER_3: Array[StringName] = [&"tier3_fight", &"tier3_fight_industrial", &"tier3_fight_clockwork"]
const BASE := 0
const INDUSTRIAL := 1
## Task 76.5: tier 3's third («Картотека b»), the other track of its plain rooms.
const CLOCKWORK := 2
## The tier whose fights the room picks (task 76.2): crowded or not; its plain rooms'
## track by the seed (task 76.5).
const BY_ROOM := 3
## Its own stream of the run's seed (RunState.rng's are by the room: this one is the tier's).
const STREAM := 5201

## This launch's memory: the kind picked last, and the last one of each tier (1, 2;
## tier 3 is no part of it - tasks 76.2, 76.5).
static var _last: int = -1
static var _last_of: Dictionary[int, int] = {}


static func is_on() -> bool:
	return Tuning.f(&"music/variants", TUNING[&"music/variants"]) >= 0.5


## The tier whose tracks `level` plays: 1, 2, or 3 (tier 3 itself when the run has
## it, run/tiers 3 - task 76; task 105.4: tier 4 tier 3's till its own music, 105.17);
## the roof's stairs past them 2's, as before.
static func tier_of(level: int) -> int:
	if level <= 1:
		return 1
	return 3 if level >= 3 and level <= Tiers.count() else 2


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
	return [TIER_1[1], TIER_1[2], TIER_2[1], TIER_2[2], TIER_3[INDUSTRIAL], TIER_3[CLOCKWORK]]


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
## Tier 3 (tasks 76.2, 76.5): the room's own - by `crowd` (crowded()) the industrial,
## else the tier's plain track (plain_of()).
static func enter(run: RunState, crowd: bool = false) -> StringName:
	var tier := tier_of(maxi(run.level, 1))
	var tracks := of_tier(run.level)
	if tier == BY_ROOM:
		return of_room(crowd, plain_of(run))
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


## Task 76.5: tier 3's plain rooms' track for `run` - tier3_fight or
## tier3_fight_clockwork (pick() outside INDUSTRIAL: by the seed alone, no launch's
## memory), picked at the first call on the tier and kept (run.music[3]). The knob off:
## tier3_fight, nothing kept.
static func plain_of(run: RunState) -> StringName:
	if not is_on():
		return TIER_3[BASE]
	if run.music.has(BY_ROOM):
		return run.music[BY_ROOM]
	var outside: Array[int] = [INDUSTRIAL]
	run.music[BY_ROOM] = TIER_3[pick(run.run_seed, BY_ROOM, outside)]
	return run.music[BY_ROOM]


## Task 76.2: the room is a crowded one of tier 3 - `office_crowd` (OfficeForce's
## typists' or dense room: its waves composed as one, OfficeForce.crowd_room) or its
## decree «Аврал» (`decree`, Decree.RUSH).
static func crowded(office_crowd: bool, decree: StringName) -> bool:
	return office_crowd or decree == Decree.RUSH


## Task 76.2: tier 3's track of a room - tier3_fight_industrial when `crowd` (both
## knobs on, its file there), else `plain` (task 76.5: tier3_fight_clockwork, the knob
## on, its file there; anything else tier3_fight).
static func of_room(crowd: bool, plain: StringName = TIER_3[BASE]) -> StringName:
	var on := crowd and is_on() and Tuning.f(&"music/t3_crowd_industrial", TUNING[&"music/t3_crowd_industrial"]) >= 0.5
	if on and MusicDirector.is_there(TIER_3[INDUSTRIAL]):
		return TIER_3[INDUSTRIAL]
	var clockwork := plain == TIER_3[CLOCKWORK] and is_on() and MusicDirector.is_there(plain)
	return TIER_3[CLOCKWORK] if clockwork else TIER_3[BASE]


## What a fight of the room of `info` (Events.tier_room_started) plays where its
## tier's first track is `base`: the room's variant (`music`) when it is this
## tier's and its file is there, the knob on; else `base`. Tier 3 (task 76.2): the
## room's own by its mark `crowd` (of_room()), a plain room's the track it names when
## that is tier3_fight_clockwork (task 76.5).
static func track(info: Dictionary, base: StringName) -> StringName:
	if tier_of(int(info.get("level", 1))) == BY_ROOM and base == TIER_3[BASE]:
		return of_room(bool(info.get("crowd", false)), info.get("music", &""))
	var id: StringName = info.get("music", &"")
	if id == &"" or id == base or not is_on():
		return base
	var tracks := of_tier(int(info.get("level", 1)))
	return id if tracks[BASE] == base and tracks.has(id) and MusicDirector.is_there(id) else base


## The launch's memory cleared (a test's).
static func forget() -> void:
	_last = -1
	_last_of.clear()
