## Rules §8у.15 (task 68.5, the author 16 Dec: «возьми маятник и ножницы и добавь обе, а там посмотрим»): the
## Brigade's «Ножницы». Two pairs stand crosswise over the hero, the foreman in the cross's middle (the hero's
## spot, off the walls and the things as the ring's); each pair's blade is its two taut pieces from the foreman
## (t2boss/scissors_arm long). The blades shut: the angle between them closes from t2boss/scissors_from 90° to
## t2boss/scissors_to 10° in t2boss/scissors_close seconds (÷ the Brigade's pace), slow first and fast at the
## end; each blade turns half of it. Two opposite quarters are swept (but the thin wedge left between the shut
## blades); the other two the blades leave - the triangles to stand in. Each time at a new turn to the hall
## (TURN_APART from the last at least). Its telegraph while it gathers: where the blades will go - each piece's
## arc at its end and the line it stops on.
extends "res://enemies/brigade_form.gd"

const TUNING: Dictionary[StringName, float] = {
	&"t2boss/scissors_arm": 6.0,
	&"t2boss/scissors_from": 90.0,
	&"t2boss/scissors_to": 10.0,
	&"t2boss/scissors_close": 0.7,
	&"t2boss/scissors_warn_min": 1.0,
}
## The blades' workers (indices in Brigade.workers): [worker, its blade (0, 1), its end (1 along, -1 back)].
const ENDS: Array = [[0, 0, 1.0], [1, 0, -1.0], [3, 1, 1.0], [4, 1, -1.0]]
## A new turn to the hall at least this far from the last one (rad; the cross the same turned half round).
const TURN_APART := deg_to_rad(25.0)
## Shut, they hold this long before the break (their workers come to their places).
const HOLD := 0.15
## The telegraph's arcs from this far off the middle.
const TELL_FROM := 1.0

## The cross's middle, blade 0's turn to the hall as it opened (rad), how far it has shut (0..1).
var middle: Vector3 = Vector3.ZERO
var turn: float = 0.0
var shut: float = 0.0
var _held: float = 0.0
var _turned: bool = false


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	super()
	name = "Scissors"
	form = Brigade.Form.SCISSORS
	for key: StringName in TUNING:
		tuned(key)


static func arm() -> float:
	return maxf(tuned(&"t2boss/scissors_arm"), 1.0)


## The angle between the blades at `share` shut (rad): slow first, fast at the end.
static func opening(share: float) -> float:
	var eased := clampf(share, 0.0, 1.0) * clampf(share, 0.0, 1.0)
	return deg_to_rad(lerpf(tuned(&"t2boss/scissors_from"), tuned(&"t2boss/scissors_to"), eased))


## Each blade's angle to the hall at `share` shut: blade 0 turns on, blade 1 back - half each.
func blade(index: int, share: float) -> float:
	var from := deg_to_rad(tuned(&"t2boss/scissors_from"))
	var closed := (from - opening(share)) * 0.5
	return turn + closed if index == 0 else turn + from - closed


## Over the hero, a new turn to the hall.
func begin() -> void:
	middle = brigade._ring_middle()
	brigade._middle = middle
	var rng: RandomNumberGenerator = brigade._rng
	turn = wrapf((turn + TURN_APART + rng.randf() * (PI - 2.0 * TURN_APART)) if _turned else rng.randf() * PI, 0.0, PI)
	_turned = true
	shut = 0.0
	_held = 0.0
	var lines: Array[PackedVector3Array] = []
	for end: Array in ENDS:
		var back := 0.0 if float(end[2]) > 0.0 else PI
		var from := blade(int(end[1]), 0.0) + back
		var to := blade(int(end[1]), 1.0) + back
		lines.append(arc(middle, arm(), from, to))
		lines.append(PackedVector3Array([middle + way(to) * TELL_FROM, middle + way(to) * arm()]))
	draw(lines)


func warn() -> float:
	return tuned(&"t2boss/scissors_warn_min")


## Four pieces from the foreman, one to each end of the blades.
func link() -> void:
	var workers := brigade.workers
	for end: Array in ENDS:
		brigade.chains.append(brigade._chain(workers[Brigade.FOREMAN_AT], workers[int(end[0])], arm()))


func places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(Brigade.COUNT)
	out[Brigade.FOREMAN_AT] = middle
	for end: Array in ENDS:
		out[int(end[0])] = middle + way(blade(int(end[1]), shut)) * arm() * float(end[2])
	return out


## Shutting at its pace; shut, a short hold, then done. Its pieces as long as their
## places apart (drawn in by a wall or a thing: shorter, still taut).
func advance(step: float) -> bool:
	if shut >= 1.0:
		_held += step
		return _held >= HOLD
	shut = minf(shut + step / maxf(tuned(&"t2boss/scissors_close"), 0.05), 1.0)
	var spots := brigade._places()
	for chain in brigade.chains:
		var at := brigade.workers.find(chain.b)
		if at >= 0:
			fit(chain, Brigade._flat(spots[Brigade.FOREMAN_AT]).distance_to(Brigade._flat(spots[at])), Brigade.RING_LINK_MIN, arm())
	return false


## An end's top speed (as it shuts) at the Brigade's pace.
func drive() -> float:
	var swept := deg_to_rad(tuned(&"t2boss/scissors_from") - tuned(&"t2boss/scissors_to"))
	return swept / maxf(tuned(&"t2boss/scissors_close"), 0.05) * arm() * brigade.pace()
