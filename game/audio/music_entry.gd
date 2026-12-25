## §13.11: a tier's fight goes on from where its track stopped in the fight before, so a short room does not replay
## the track's first half-minute; never from its dying ending (TAIL_SEC), in a later turn never from its quiet
## beginning (the import's `loop_offset`), nor twice from one place (SAME_SEC).
## The places are the launch's memory; bosses, the roof, the shelter and the menu start from the start.
class_name MusicEntry
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1: a tier's fight goes on from where its track stopped; 0: from its start.
	&"music/room_entry": 1.0,
}
## An entry this near the track's end begins the next turn.
const TAIL_SEC := 8.0
## Two entries of a track in a row stand at least this far apart.
const SAME_SEC := 4.0

## Each track's place now (s), its turn (the seconds it goes on from and turns back at), where its last fight began,
## and the seconds it has sounded since then.
static var _at: Dictionary[StringName, float] = {}
static var _turn: Dictionary[StringName, Vector2] = {}
static var _entry: Dictionary[StringName, float] = {}
static var _heard: Dictionary[StringName, float] = {}


static func is_on() -> bool:
	return Tuning.f(&"music/room_entry", TUNING[&"music/room_entry"]) >= 0.5


## `id` is a tier's fight track (the ones whose place is kept).
static func follows(id: StringName) -> bool:
	return MusicVariants.is_fight(id)


## MusicDirector, while `id` sounds: its place `at`, its `turn`, `real` seconds on.
static func keep(id: StringName, at: float, turn: Vector2, real: float) -> void:
	_at[id] = at
	_turn[id] = turn
	_heard[id] = float(_heard.get(id, 0.0)) + maxf(real, 0.0)


## Where `id` is now (0 never played).
static func place(id: StringName) -> float:
	return float(_at.get(id, 0.0))


## The second a room's fight begins `id` at, fixed as the room begins: its place;
## the turn's beginning when that is in the track's last TAIL_SEC; half a turn on from the
## last entry when it would come within SAME_SEC of it. 0 with the knob off or for a
## track never played.
static func enter(id: StringName) -> float:
	var turn: Vector2 = _turn.get(id, Vector2.ZERO)
	var length := turn.y - turn.x
	if not is_on() or length <= 0.0:
		return 0.0
	var at := _past_tail(place(id), turn)
	if float(_heard.get(id, 0.0)) > 0.0 and _entry.has(id) and apart(at, _entry[id], length) < SAME_SEC:
		at = _past_tail(turn.x + fposmod(_entry[id] + length * 0.5 - turn.x, length), turn)
	at = snappedf(at, 0.01)
	_entry[id] = at
	_at[id] = at
	_heard[id] = 0.0
	return at


## `at`, or the turn's beginning when it is in the last TAIL_SEC before the track turns back.
static func _past_tail(at: float, turn: Vector2) -> float:
	return turn.x if at >= turn.y - TAIL_SEC else at


## How far apart two places of a track with turns of `length` are.
static func apart(a: float, b: float, length: float) -> float:
	var gap := absf(a - b)
	return minf(gap, length - gap) if length > 0.0 else gap


## The launch's memory cleared (a test's).
static func forget() -> void:
	_at.clear()
	_turn.clear()
	_entry.clear()
	_heard.clear()
