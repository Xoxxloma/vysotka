## §13.11: a tier's fight tracks - tiers 1-2: the first, an industrial and a synth one, picked by the run's seed per
## tier, no kind twice in a row in a launch; tier 3: the industrial in its crowded rooms, else tier3_fight or
## tier3_fight_clockwork by the seed. A variant with no file is not picked; `music/variants` 0 - the first only.
class_name MusicVariants
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1: a tier's fight track is one of its three; 0: its first only.
	&"music/variants": 1.0,
	## 1 - tier 3's crowded rooms play tier3_fight_industrial; 0 - tier3_fight.
	&"music/t3_crowd_industrial": 1.0,
}
## A tier's tracks, its first one first: the kinds (BASE, INDUSTRIAL, SYNTH) by index (tier 3: BASE, INDUSTRIAL,
## CLOCKWORK).
const TIER_1: Array[StringName] = [&"tier1_fight", &"tier1_fight_industrial", &"tier1_fight_synth"]
const TIER_2: Array[StringName] = [&"tier2_fight", &"tier2_fight_industrial", &"tier2_fight_synth"]
const TIER_3: Array[StringName] = [&"tier3_fight", &"tier3_fight_industrial", &"tier3_fight_clockwork"]
## The fights' sets in their numbers' order (tier_of: 1 the first); a level names its set by its first track
## (TierDef.music).
const SETS: Array[Array] = [TIER_1, TIER_2, TIER_3]
## The set of a level whose first track is none of SETS' (tier_of): tier 2's.
const OTHER := 2
## The track a fight plays when its set's first has no file (MusicDirector.track_for): tier 2's first.
const FALLBACK := &"tier2_fight"
const BASE := 0
const INDUSTRIAL := 1
## Tier 3's third, the other track of its plain rooms.
const CLOCKWORK := 2
## The tier whose fights the room picks: crowded or not; its plain rooms' track by the seed.
const BY_ROOM := 3
## Its own stream of the run's seed (RunState.rng's are by the room: this one is the tier's).
const STREAM := 5201
## Every track's file (MusicDirector plays them from it): a variant with no file is never picked.
const DIR := "res://audio/music/%s.mp3"

## This launch's memory: the kind picked last, and the last one of each tier (1, 2; tier 3 is no part of it).
static var _last: int = -1
static var _last_of: Dictionary[int, int] = {}
## Tracks taken as having no file though it is there (tests); the game never fills it.
static var missing: Array[StringName] = []


## `id`'s file is there (and `id` not among `missing`).
static func is_there(id: StringName) -> bool:
	return not missing.has(id) and ResourceLoader.exists(DIR % id)


static func is_on() -> bool:
	return Tuning.f(&"music/variants", TUNING[&"music/variants"]) >= 0.5


## The number of the set `level` plays (SETS, 1 the first: the launch's memory's and the seed's key) - the set its
## TierDef.music begins (tier 3's when the run has it, tier 4 tier 3's till its own music; the roof's stairs 2's).
static func tier_of(level: int) -> int:
	var first := Tiers.def(level).music
	for at in SETS.size():
		if SETS[at][BASE] == first:
			return at + 1
	return OTHER


## The tracks of the set of `level` (tier_of()).
static func of_tier(level: int) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(SETS[tier_of(level) - 1])
	return out


## Every variant beside the sets' first tracks (their files, levels, the tests'), set by set.
static func added() -> Array[StringName]:
	var out: Array[StringName] = []
	for tracks: Array in SETS:
		out.append_array(tracks.slice(1))
	return out


## Every fight track, set by set, the first of each first (MusicDirector.all_tracks).
static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	for tracks: Array in SETS:
		out.append_array(tracks)
	return out


## `id` is one of the tiers' fight tracks.
static func is_fight(id: StringName) -> bool:
	for tracks: Array in SETS:
		if tracks.has(id):
			return true
	return false


## The kinds (the indices in of_tier()) of `level`'s tier with a file, outside `avoid`.
static func kinds(level: int, avoid: Array[int] = []) -> Array[int]:
	var tracks := of_tier(level)
	var out: Array[int] = []
	for kind in tracks.size():
		if not avoid.has(kind) and is_there(tracks[kind]):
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
## Tier 3: the room's own - by `crowd` (crowded()) the industrial,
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


## Tier 3's plain rooms' track for `run` - tier3_fight or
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


## The room is a crowded one of tier 3 - `office_crowd` (OfficeForce's typists' or dense room: its waves composed
## as one, TierComposer.crowded) or its rush decree (`decree`, Decree.RUSH).
static func crowded(office_crowd: bool, decree: StringName) -> bool:
	return office_crowd or decree == Decree.RUSH


## Tier 3's track of a room - tier3_fight_industrial when `crowd` (both knobs on, its file there), else `plain`
## (tier3_fight_clockwork, the knob on, its file there; anything else tier3_fight).
static func of_room(crowd: bool, plain: StringName = TIER_3[BASE]) -> StringName:
	var on := crowd and is_on() and Tuning.f(&"music/t3_crowd_industrial", TUNING[&"music/t3_crowd_industrial"]) >= 0.5
	if on and is_there(TIER_3[INDUSTRIAL]):
		return TIER_3[INDUSTRIAL]
	var clockwork := plain == TIER_3[CLOCKWORK] and is_on() and is_there(plain)
	return TIER_3[CLOCKWORK] if clockwork else TIER_3[BASE]


## What a fight of the room of `info` (Events.tier_room_started) plays where its
## tier's first track is `base`: the room's variant (`music`) when it is this
## tier's and its file is there, the knob on; else `base`. Tier 3: the room's own by its mark `crowd` (of_room()),
## a plain room's the track it names when that is tier3_fight_clockwork.
static func track(info: RoomInfo, base: StringName) -> StringName:
	if tier_of(info.level) == BY_ROOM and base == TIER_3[BASE]:
		return of_room(info.crowd, info.music)
	var id := info.music
	if id == &"" or id == base or not is_on():
		return base
	var tracks := of_tier(info.level)
	return id if tracks[BASE] == base and tracks.has(id) and is_there(id) else base


## The launch's memory cleared (a test's).
static func forget() -> void:
	_last = -1
	_last_of.clear()
