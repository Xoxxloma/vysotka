## §13.11: which fight track a room plays - its level's set (MusicSet, SETS): one of the set's ordinary tracks for the
## whole tier, picked by the run's seed and the set's memory, or the set's crowd track in a crowded room. A track with
## no file is not picked; `music/variants` 0 - the set's first only.
class_name MusicVariants
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1: a tier's fight track is one of its set's; 0: its first only.
	&"music/variants": 1.0,
	## 1 - a crowded room plays its set's crowd track; 0 - the ordinary one.
	&"music/crowd_track": 1.0,
}
## The fights' sets by number, a MusicSet's row each; a level plays the one its TierDef.music begins.
const SETS: Dictionary[int, Dictionary] = {
	1: {
		"plain": [&"tier1_fight", &"tier1_fight_industrial", &"tier1_fight_synth"], "crowd": &"",
		"memory": MusicSet.Memory.SHARED,
	},
	2: {
		"plain": [&"tier2_fight", &"tier2_fight_industrial", &"tier2_fight_synth"], "crowd": &"",
		"memory": MusicSet.Memory.SHARED,
	},
	3: {
		"plain": [&"tier3_fight", &"tier3_fight_clockwork"], "crowd": &"tier3_fight_industrial",
		"memory": MusicSet.Memory.NONE,
	},
	4: {
		"plain": [&"tier4_fight", &"tier4_fight_aria"], "crowd": &"tier4_crowd",
		"memory": MusicSet.Memory.OWN,
	},
}
## The set of a level whose TierDef.music begins none of SETS.
const OTHER := 2
## The track a fight plays when its set's first has no file (MusicDirector.track_for).
const FALLBACK := &"tier2_fight"
## Its own stream of the run's seed (RunState.rng's are by the room: this one is the tier's).
const STREAM := 5201
## Where a track's file lies (path_of): an MP3 as the generator gives it, an OGG for a track its fight moves about in
## (MusicLead.seek): an MP3 decodes all that is before the place it is moved to, and the frame waits for it.
const FILES: Array[String] = ["res://audio/music/%s.mp3", "res://audio/music/%s.ogg"]

## This launch's memory: the kind picked last in a SHARED set, and the last one of each set that remembers.
static var _last: int = -1
static var _last_of: Dictionary[int, int] = {}
## Tracks taken as having no file though it is there (tests); the game never fills it.
static var missing: Array[StringName] = []
## SETS as MusicSets, made once (the music asks its set every frame).
static var _sets_cache: Dictionary[int, MusicSet] = {}
## The registry of the sets given levels at run time (give), by level.
static var _given_registry: Dictionary[int, MusicSet] = {}


## `id`'s file; "" none.
static func path_of(id: StringName) -> String:
	for file: String in FILES:
		if ResourceLoader.exists(file % id):
			return file % id
	return ""


## `id`'s file is there (and `id` not among `missing`).
static func is_there(id: StringName) -> bool:
	return not missing.has(id) and path_of(id) != ""


static func is_on() -> bool:
	return Tuning.f(&"music/variants", TUNING[&"music/variants"]) >= 0.5


## The extension point of a new set (docs/engineering.md §14 П4): level `level` plays `given` in place of its own from
## now on; take() gives its own back. `given`'s number is one no row of SETS has.
static func give(level: int, given: MusicSet) -> void:
	_given_registry[level] = given


static func take(level: int) -> void:
	_given_registry.erase(level)


## The set `level` plays: the one given it, else the one its TierDef.music begins (the roof's and its stairs' tier 2's).
static func set_of(level: int) -> MusicSet:
	if _given_registry.has(level):
		return _given_registry[level]
	var first := Tiers.def(level).music
	var rows := _rows()
	for number: int in rows:
		if rows[number].first() == first:
			return rows[number]
	return rows[OTHER]


## SETS as MusicSets, by number.
static func _rows() -> Dictionary[int, MusicSet]:
	if _sets_cache.is_empty():
		for number: int in SETS:
			_sets_cache[number] = MusicSet.from_row(number, SETS[number])
	return _sets_cache


## Every set: SETS' in their order, then the given ones.
static func _all_sets() -> Array[MusicSet]:
	var out: Array[MusicSet] = _rows().values()
	out.append_array(_given_registry.values())
	return out


## Every fight track, set by set (MusicDirector.all_tracks).
static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	for one: MusicSet in _all_sets():
		out.append_array(one.tracks())
	return out


## `id` is one of the sets' tracks.
static func is_fight(id: StringName) -> bool:
	for one: MusicSet in _all_sets():
		if one.crowd == id or one.plain.has(id):
			return true
	return false


## The kinds of `own` (the places in its `plain`) with a file, outside `avoid`.
static func kinds(own: MusicSet, avoid: Array[int] = []) -> Array[int]:
	var out: Array[int] = []
	for kind: int in own.plain.size():
		if not avoid.has(kind) and is_there(own.plain[kind]):
			out.append(kind)
	return out


## The kind of `own` for the run of `run_seed`: one of kinds() outside `avoid`, by the seed; the first when none is
## left.
static func pick(run_seed: int, own: MusicSet, avoid: Array[int] = []) -> int:
	var left := kinds(own, avoid)
	if left.is_empty():
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, own.number, STREAM])
	return left[rng.randi_range(0, left.size() - 1)]


## The track of the room `run` comes to: its set's crowd track when it is a crowded one (`crowd`: crowded()), else the
## tier's ordinary one - picked at the tier's first room, crowded or not.
static func enter(run: RunState, crowd: bool = false) -> StringName:
	var own := set_of(run.level)
	var plain := _plain_of(run, own)
	return own.crowd if crowd and _plays_crowd(own) else plain


## The ordinary rooms' track of `own` for `run`: picked at the first call and kept (run.music). The knob off: the first,
## nothing kept nor remembered.
static func _plain_of(run: RunState, own: MusicSet) -> StringName:
	if not is_on():
		return own.first()
	if not run.music.has(own.number):
		var kind := pick(run.run_seed, own, _avoided(own))
		_remember(own, kind)
		run.music[own.number] = own.plain[kind]
	return run.music[own.number]


## The kinds the launch's memory keeps from `own` now: as many of its rules as leave a track.
static func _avoided(own: MusicSet) -> Array[int]:
	var own_last: int = _last_of.get(own.number, -1)
	var tries: Array[Array] = []
	match own.memory:
		MusicSet.Memory.SHARED:
			tries = [[_last, own_last], [_last]]
		MusicSet.Memory.OWN:
			tries = [[own_last]]
	for one: Array in tries:
		var avoid: Array[int] = []
		avoid.assign(one)
		if not kinds(own, avoid).is_empty():
			return avoid
	return []


static func _remember(own: MusicSet, kind: int) -> void:
	if own.memory == MusicSet.Memory.NONE:
		return
	_last_of[own.number] = kind
	if own.memory == MusicSet.Memory.SHARED:
		_last = kind


## The room is a crowded one: `composed` so (TierComposer.crowded) or of the rush decree (`decree`, &"rush").
static func crowded(composed: bool, decree: StringName) -> bool:
	return composed or decree == &"rush"


## A crowded room of `own` plays its crowd track: it has one, its file there, both knobs on.
static func _plays_crowd(own: MusicSet) -> bool:
	if own.crowd == &"" or not is_on() or not is_there(own.crowd):
		return false
	return Tuning.f(&"music/crowd_track", TUNING[&"music/crowd_track"]) >= 0.5


## What a fight of the room of `info` (Events.tier_room_started) plays where its tier's first track is `base`: a crowded
## one its set's crowd track; else the ordinary one it names (`music`), its file there and the knob on; else `base`.
static func track(info: RoomInfo, base: StringName) -> StringName:
	var own := set_of(info.level)
	if own.first() != base:
		return base
	if info.crowd and _plays_crowd(own):
		return own.crowd
	return info.music if is_on() and own.plain.has(info.music) and is_there(info.music) else base


## The launch's memory cleared (a test's).
static func forget() -> void:
	_last = -1
	_last_of.clear()
