## The net under the hero's body: his middle in the room's outer walls or behind them for longer than the knob says,
## and by no door - the hero (Player) puts himself back, and what he was doing is told with it (the run's log), so the
## cause can be found. It moves nothing itself and mends no cause. No class_name: preload it.
extends RefCounted

## He was put back from `from` to `to`; `left` his last point inside (INF before one), `moves` his last moves up to there.
signal put_back(left: Vector3, from: Vector3, to: Vector3, moves: Array[StringName])

const TUNING: Dictionary[StringName, float] = {
	## Seconds out of the walls before he is put back.
	&"hero/out_of_walls_sec": 0.5,
}
## His last moves kept.
const MOVES := 4
## The move of one somebody holds: the holder puts his body where it wants it.
const HELD := &"held"

var _moves: Array[StringName] = []
var _left := Vector3.INF
var _out_for: float = 0.0


func _init() -> void:
	_seconds()  # Its knob in the debug list from the first frame.


## One tick: he is at `at`, `out` of the walls or not, having just made the move `move`. True when it is time to put
## him back; never while he is held, wherever that is - but a point out of the walls is then no point inside either.
func tick(at: Vector3, out: bool, move: StringName, delta: float) -> bool:
	if not out:
		_left = at
	var astray := out and move != HELD
	if not astray:
		_out_for = 0.0
	if _out_for <= 0.0 and (_moves.is_empty() or _moves.back() != move):
		_moves.append(move)
		if _moves.size() > MOVES:
			_moves.pop_front()
	if not astray:
		return false
	_out_for += delta
	return _out_for >= _seconds()


## He was put back to `to` from `from`.
func told(from: Vector3, to: Vector3) -> void:
	_out_for = 0.0
	put_back.emit(_left, from, to, _moves.duplicate())


static func _seconds() -> float:
	return Tuning.f(&"hero/out_of_walls_sec", TUNING[&"hero/out_of_walls_sec"])
