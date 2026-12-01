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

## Chambers turned so far, as shown now (fractional while turning).
var turn: float = 0.0

var _goal: float = 0.0
var _speed: float = 0.0
var _top: int = 0


## Stands at once with `top` at the top (a new run, a drum of another size).
func reset(top: int) -> void:
	_top = top
	turn = float(top)
	_goal = turn
	_speed = 0.0


## Turns forward until `top` is at the top, in `seconds`, `whole_turns` whole
## turns more on the way (a spin). Nothing when `top` is at the top already and
## no whole turn is asked.
func follow(top: int, count: int, seconds: float = TURN_SEC, whole_turns: int = 0) -> void:
	var steps := posmod(top - _top, maxi(count, 1)) + whole_turns * count
	_top = top
	if steps <= 0:
		return
	_goal += steps
	_speed = (_goal - turn) / maxf(seconds, 0.001)


## Moves the shown turn by `delta` seconds; true when it moved.
func advance(delta: float) -> bool:
	if is_equal_approx(turn, _goal):
		turn = _goal
		return false
	turn = move_toward(turn, _goal, _speed * delta)
	return true


## True while the drum is still turning.
func is_turning() -> bool:
	return not is_equal_approx(turn, _goal)


## The chamber the last follow() or reset() put at the top.
func top() -> int:
	return _top
