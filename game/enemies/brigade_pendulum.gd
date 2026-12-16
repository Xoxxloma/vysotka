## Rules §8у.15 (task 68.5, the author 16 Dec: «возьми маятник и ножницы и добавь обе, а там посмотрим»): the
## Brigade's «Маятник». The foreman goes to the middle of the hall's long wall nearer the hero (its pivot, on the
## open floor) and holds there; the four on the chain stretched out from him (ROD: the first t2boss/pendulum_hub
## off him on a slack piece - his circle the safe one; the others t2boss/line_gap apart, taut) swing across the
## hall through t2boss/pendulum_arc (150°) to and fro as a pendulum - slow at its ends, fastest in the middle:
## t2boss/pendulum_passes passes of t2boss/pendulum_pass seconds (÷ the Brigade's pace), the first toward the
## hero's side. The taut moving chain strikes by the chain's rules (§8у.2, §8у.13, 64.13). Safe: by the foreman,
## behind a thing (the rod is drawn in to it, as the star's spokes), past its tip, or a dash through the chain.
## Its telegraph while it gathers: the arc its tip will go and the two edges of its sweep.
extends "res://enemies/brigade_form.gd"

const TUNING: Dictionary[StringName, float] = {
	&"t2boss/pendulum_arc": 150.0,
	&"t2boss/pendulum_passes": 3.0,
	&"t2boss/pendulum_pass": 1.6,
	&"t2boss/pendulum_hub": 2.5,
	&"t2boss/pendulum_warn_min": 0.9,
}
## The rod's workers from the foreman out (their indices in Brigade.workers).
const ROD: Array[int] = [1, 0, 3, 4]
## The foreman's piece this much longer than the hub: slack whatever the swing, harmless.
const HUB_SLACK := 1.6

## The pivot (the foreman's place), the way into the hall from its wall, the swing now
## off that way (rad, + turns from x toward z), the passes done, this pass's share, its way.
var pivot: Vector3 = Vector3.ZERO
var inward: Vector3 = Vector3.BACK
var swing: float = 0.0
var passes: int = 0
var _share: float = 0.0
var _way: float = 1.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	super()
	name = "Pendulum"
	form = Brigade.Form.PENDULUM
	for key: StringName in TUNING:
		tuned(key)


## Half its sweep (rad).
static func half() -> float:
	return deg_to_rad(clampf(tuned(&"t2boss/pendulum_arc"), 10.0, 350.0)) * 0.5


## How far the rod's `slot`-th worker stands off the pivot.
static func reach_of(slot: int) -> float:
	return maxf(tuned(&"t2boss/pendulum_hub"), 0.5) + float(slot) * Brigade.tuned(&"t2boss/line_gap")


## Its pivot: the middle of the long wall nearer the hero, the foreman's body off it,
## on the open floor; the first pass from the end away from the hero's side (it comes at him).
func begin() -> void:
	var room := brigade.arena()
	var hero := Brigade._flat(brigade.target.global_position) if is_instance_valid(brigade.target) else Brigade._flat(brigade.global_position)
	var middle := room.get_center()
	var body := brigade._body_of(Brigade.FOREMAN_AT)
	if room.size.x >= room.size.y:
		var north := hero.z < middle.y
		pivot = Vector3(middle.x, 0.0, (room.position.y + body) if north else (room.end.y - body))
		inward = Vector3.BACK if north else Vector3.FORWARD
	else:
		var west := hero.x < middle.x
		pivot = Vector3((room.position.x + body) if west else (room.end.x - body), 0.0, middle.y)
		inward = Vector3.RIGHT if west else Vector3.LEFT
	pivot = brigade._open_point(pivot)
	brigade._middle = pivot
	var side := angle_difference(angle_of(inward), angle_of(hero - pivot))
	_way = 1.0 if side >= 0.0 else -1.0
	swing = -_way * half()
	passes = 0
	_share = 0.0
	var tip := reach_of(ROD.size() - 1)
	var base := angle_of(inward)
	var lines: Array[PackedVector3Array] = [arc(pivot, tip, base - half(), base + half())]
	for end: float in [-1.0, 1.0]:
		lines.append(PackedVector3Array([pivot + way(base + end * half()) * reach_of(0), pivot + way(base + end * half()) * tip]))
	draw(lines)


func warn() -> float:
	return tuned(&"t2boss/pendulum_warn_min")


## The foreman's slack piece to the first, then neighbours out along the rod.
func link() -> void:
	var workers := brigade.workers
	brigade.chains.append(brigade._chain(workers[Brigade.FOREMAN_AT], workers[ROD[0]], reach_of(0) * HUB_SLACK))
	for slot in range(1, ROD.size()):
		brigade.chains.append(brigade._chain(workers[ROD[slot - 1]], workers[ROD[slot]], Brigade.tuned(&"t2boss/line_gap")))


func places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(Brigade.COUNT)
	out[Brigade.FOREMAN_AT] = pivot
	var along := way(angle_of(inward) + swing)
	for slot in ROD.size():
		out[ROD[slot]] = pivot + along * reach_of(slot)
	return out


## A pendulum's swing: from one end to the other in t2boss/pendulum_pass (÷ pace), the
## angle by a cosine; done after t2boss/pendulum_passes passes. The rod's taut pieces as
## long as their places apart (drawn in by a thing: shorter, the rest slack).
func advance(step: float) -> bool:
	_share += step / maxf(tuned(&"t2boss/pendulum_pass"), 0.1)
	if _share >= 1.0:
		passes += 1
		if passes >= maxi(roundi(tuned(&"t2boss/pendulum_passes")), 1):
			return true
		_share -= 1.0
		_way = -_way
	swing = -_way * half() * cos(PI * _share)
	var spots := brigade._places()
	var gap := Brigade.tuned(&"t2boss/line_gap")
	for slot in range(1, ROD.size()):
		var chain := brigade.chains[slot] if slot < brigade.chains.size() else null
		if chain != null:
			fit(chain, Brigade._flat(spots[ROD[slot - 1]]).distance_to(Brigade._flat(spots[ROD[slot]])), Brigade.RING_LINK_MIN, gap)
	return false


## The tip's top speed (the middle of a pass) at the Brigade's pace.
func drive() -> float:
	return half() * PI / maxf(tuned(&"t2boss/pendulum_pass"), 0.1) * reach_of(ROD.size() - 1) * brigade.pace()
