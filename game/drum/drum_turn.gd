## How far a drum is turned as it is shown (rules §3а «Ощущение выстрела»): the
## circle of the HUD and the drum on the hero's forearm turn together, one
## chamber in TURN_SEC at every F and Q, SPIN_TURNS whole turns and on in SPIN_SEC
## on a spin. `turn` counts chambers turned since reset(), always forward: the
## chamber `top` of the last follow() comes to the top.
class_name DrumTurn
extends RefCounted

const TURN_SEC := 0.12
const SPIN_SEC := 0.5
const SPIN_TURNS := 2
## Task 64.3 (the author: «окей делаем так»; §8яу.12): Q's spin lands on the chamber
## that fired - Q_SPIN_TURNS whole turns in Q_SPIN_SEC - it flashes Q_HOLD_SEC, then a
## click of Q_CLICK_SEC on to the hammer's chamber; all of it within the hero's hold
## drum/skip_lock 0.35 s (Q_SEC).
const Q_SPIN_SEC := 0.12
const Q_SPIN_TURNS := 1
const Q_HOLD_SEC := 0.15
const Q_CLICK_SEC := 0.08
const Q_SEC := Q_SPIN_SEC + Q_HOLD_SEC + Q_CLICK_SEC

## Chambers turned so far, as shown now (fractional while turning).
var turn: float = 0.0

var _goal: float = 0.0
var _speed: float = 0.0
var _top: int = 0
## Task 64.3: a land() under way - the chamber its click goes on to (-1 none), the
## drum's size, the hold left once landed.
var _then: int = -1
var _then_count: int = 0
var _hold: float = 0.0


## Stands at once with `top` at the top (a new run, a drum of another size).
func reset(top: int) -> void:
	_then = -1
	_top = top
	turn = float(top)
	_goal = turn
	_speed = 0.0


## Turns forward until `top` is at the top, in `seconds`, `whole_turns` whole
## turns more on the way (a spin). Nothing when `top` is at the top already and
## no whole turn is asked.
func follow(top: int, count: int, seconds: float = TURN_SEC, whole_turns: int = 0) -> void:
	_then = -1
	var steps := posmod(top - _top, maxi(count, 1)) + whole_turns * count
	_top = top
	if steps <= 0:
		return
	_goal += steps
	_speed = (_goal - turn) / maxf(seconds, 0.001)


## Task 64.3: Q's spin - Q_SPIN_TURNS whole turns and on to `fired` (the chamber that
## fired) in Q_SPIN_SEC, held there Q_HOLD_SEC, then a click on to `next` (the
## hammer's; `fired` itself with one loaded) in Q_CLICK_SEC.
func land(fired: int, next: int, count: int) -> void:
	follow(fired, count, Q_SPIN_SEC, Q_SPIN_TURNS)
	_then = next
	_then_count = count
	_hold = Q_HOLD_SEC


## Task 64.3: the chamber a land() holds on now (landed, before its click); -1 none.
func held() -> int:
	return _top if _then >= 0 and is_equal_approx(turn, _goal) else -1


## Moves the shown turn by `delta` seconds; true when it moved.
func advance(delta: float) -> bool:
	if is_equal_approx(turn, _goal):
		turn = _goal
		if _then >= 0:
			_hold -= delta
			if _hold <= 0.0:
				var next := _then
				# The click: one chamber on (a whole turn round to the same one with one loaded).
				follow(next, _then_count, Q_CLICK_SEC, 1 if next == _top else 0)
		return false
	turn = move_toward(turn, _goal, _speed * delta)
	return true


## True while the drum is still turning (task 64.3: a land()'s hold before its click too).
func is_turning() -> bool:
	return not is_equal_approx(turn, _goal) or _then >= 0


## The chamber the last follow() or reset() put at the top.
func top() -> int:
	return _top
