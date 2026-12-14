## Rules §13.11 (task 52, point 2, the author: «замерить примерное время на комнату
## и сделать из этих мелодий более короткие нарезки (или что то такое) чтобы музыка не
## становилась 30 секундным однотонным куском в каждой комнате»): a fighting room goes
## 20-50 s (the median 32 s in his records, 47 % under 30 s) and a tier's track 75 s,
## each fight began it anew - he heard its first half-minute room after room (13 %
## of the rooms reached its 60th second). Now a tier's fight goes on from where its track stopped in
## the fight before (no cuts: the place in the one file).
## - A track's place is kept while it sounds (MusicDirector, keep()): the next room's
##   fight comes in there, over `music/fade_in` as before (from silence: no click).
## - A place in the track's last TAIL_SEC (its ending, a fade to silence) - from the
##   track's start instead: no fight opens on a dying phrase.
## - Never the same place twice in a row: an entry within SAME_SEC of the last one
##   (a room a whole track long; the ending met twice) - half a track on from it.
## - The room's info carries the second (`music_at`; -1 a room with no tier's fight)
##   to MusicDirector and to the run's record.
## - The places are the launch's memory (as MusicVariants'): a new run goes on from
##   where the track was left, not from its first bars again.
## - A boss's room, the roof, tier 2's stand-in, the shelter, the menu: from the
##   start, as they were. `music/room_entry` 0: every fight from the start, as before.
class_name MusicEntry
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1: a tier's fight goes on from where its track stopped; 0: from its start.
	&"music/room_entry": 1.0,
}
## An entry this near the track's end starts the track anew.
const TAIL_SEC := 8.0
## Two entries of a track in a row stand at least this far apart.
const SAME_SEC := 4.0

## Each track's place now (s), its length, where its last fight began, and the
## seconds it has sounded since then.
static var _at: Dictionary[StringName, float] = {}
static var _length: Dictionary[StringName, float] = {}
static var _entry: Dictionary[StringName, float] = {}
static var _heard: Dictionary[StringName, float] = {}


static func is_on() -> bool:
	return Tuning.f(&"music/room_entry", TUNING[&"music/room_entry"]) >= 0.5


## `id` is a tier's fight track (the ones whose place is kept).
static func follows(id: StringName) -> bool:
	return MusicVariants.TIER_1.has(id) or MusicVariants.TIER_2.has(id)


## MusicDirector, while `id` sounds: its place `at` of `length`, `real` seconds on.
static func keep(id: StringName, at: float, length: float, real: float) -> void:
	_at[id] = at
	_length[id] = length
	_heard[id] = float(_heard.get(id, 0.0)) + maxf(real, 0.0)


## Where `id` is now (0 never played).
static func place(id: StringName) -> float:
	return float(_at.get(id, 0.0))


## The second a room's fight begins `id` at, fixed as the room begins: its place;
## the start when that is in the track's last TAIL_SEC; half a track on from the
## last entry when it would come within SAME_SEC of it. 0 with the knob off or for a
## track never played.
static func enter(id: StringName) -> float:
	var length := float(_length.get(id, 0.0))
	if not is_on() or length <= 0.0:
		return 0.0
	var at := _past_tail(place(id), length)
	if float(_heard.get(id, 0.0)) > 0.0 and _entry.has(id) and apart(at, _entry[id], length) < SAME_SEC:
		at = _past_tail(fposmod(_entry[id] + length * 0.5, length), length)
	at = snappedf(at, 0.01)
	_entry[id] = at
	_at[id] = at
	_heard[id] = 0.0
	return at


## `at`, or the start when it is in the last TAIL_SEC of `length`.
static func _past_tail(at: float, length: float) -> float:
	return 0.0 if at >= length - TAIL_SEC else at


## How far apart two places of a looped track of `length` are.
static func apart(a: float, b: float, length: float) -> float:
	var gap := absf(a - b)
	return minf(gap, length - gap) if length > 0.0 else gap


## The launch's memory cleared (a test's).
static func forget() -> void:
	_at.clear()
	_length.clear()
	_entry.clear()
	_heard.clear()
