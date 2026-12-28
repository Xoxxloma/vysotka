## The Brigade's «Маятник» (§8у.15): the foreman holds at the middle of the long wall nearer the hero, the four
## on the chain swing across the hall through t2boss/pendulum_arc, slow at the ends (§8у.2, §8у.13: the taut chain
## strikes, from the foreman's own hands out). Safe: behind a thing, past the tip, or a dash through. Telegraph: the
## edge of all the chain strikes in its sweep - a hero who touches the floor inside it is hit.
extends "res://enemies/brigade_form.gd"

const TUNING: Dictionary[StringName, float] = {
	# Wider, its workers would run into the machines by the foreman's own wall: the rod would fold.
	&"t2boss/pendulum_arc": 150.0,
	&"t2boss/pendulum_passes": 3.0,
	&"t2boss/pendulum_pass": 1.6,
	&"t2boss/pendulum_hub": 2.5,
	# Its chain bites this much further than the other formations' (BrigadeChain.REACH), else the hero flat to the
	# foreman's own wall is out of the whole swing; much more, and a dash by the foreman saves no longer.
	&"t2boss/pendulum_reach": 0.45,
	&"t2boss/pendulum_warn_min": 0.9,
}
## The rod's workers from the foreman out (their indices in Brigade.workers).
const ROD: Array[int] = [1, 0, 3, 4]
## The foreman this far off his pivot with the hero this much past touching him: the hero holds his place, he is
## shoved off it - behind the foreman at the wall he was out of the whole swing.
const OFF_PIVOT := 0.4
const SHOVE_ROOM := 0.25
## His pivot this much inside the open floor's edge: on the edge itself the far wall's side counts as shut and he
## was moved half a metre into the hall, off the wall's middle.
const IN_FLOOR := 0.01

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
	var hero := brigade.hero_flat()
	var middle := room.get_center()
	var body := brigade.open_floor.body_of(Brigade.FOREMAN_AT) + IN_FLOOR
	if room.size.x >= room.size.y:
		var north := hero.z < middle.y
		pivot = Vector3(middle.x, 0.0, (room.position.y + body) if north else (room.end.y - body))
		inward = Vector3.BACK if north else Vector3.FORWARD
	else:
		var west := hero.x < middle.x
		pivot = Vector3((room.position.x + body) if west else (room.end.x - body), 0.0, middle.y)
		inward = Vector3.RIGHT if west else Vector3.LEFT
	pivot = brigade.open_floor.open_point(pivot)
	brigade._middle = pivot
	var side := angle_difference(angle_of(inward), angle_of(hero - pivot))
	_way = 1.0 if side >= 0.0 else -1.0
	swing = -_way * half()
	passes = 0
	_share = 0.0
	draw([edge()])


## How far off its line its chain strikes the hero's middle.
static func bite() -> float:
	return BrigadeChain.REACH + maxf(tuned(&"t2boss/pendulum_reach"), 0.0)


## The edge of what it strikes in its sweep, closed: this far off its rod the hero's body is touched (his middle his
## own radius further) - round the foreman, along the sweep's two ends, round the tip; kept in the room.
func edge() -> PackedVector3Array:
	var off := bite() - Hero.BODY_RADIUS
	var tip := reach_of(ROD.size() - 1)
	var base := angle_of(inward)
	var from := base - half()
	var to := base + half()
	var out := arc(pivot + way(from) * tip, off, from - PI * 0.5, from)
	out.append_array(arc(pivot, tip + off, from, to))
	out.append_array(arc(pivot + way(to) * tip, off, to, to + PI * 0.5))
	out.append_array(arc(pivot, off, to + PI * 0.5, from + PI * 1.5))
	out.append(out[0])
	var room := brigade.arena()
	for index in out.size():
		out[index].x = clampf(out[index].x, room.position.x, room.end.x)
		out[index].z = clampf(out[index].z, room.position.y, room.end.y)
	return out


func warn() -> float:
	return tuned(&"t2boss/pendulum_warn_min")


## The one the rod's `slot`-th piece runs from (its index in Brigade.workers): the foreman, then each before it.
static func before(slot: int) -> int:
	return ROD[slot - 1] if slot > 0 else Brigade.FOREMAN_AT


## The rod's `slot`-th piece's length in the open.
static func piece(slot: int) -> float:
	return Brigade.tuned(&"t2boss/line_gap") if slot > 0 else reach_of(0)


## The foreman to the first, then neighbours out along the rod: all of it taut.
func link() -> void:
	var workers := brigade.workers
	for slot in ROD.size():
		var worker := workers[ROD[slot]]
		var chain := brigade._chain(workers[before(slot)], worker, piece(slot))
		chain.bump = worker.body_radius + Brigade.BUMP_PAST
		chain.reach = bite()
		brigade.chains.append(chain)


func places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(Brigade.COUNT)
	out[Brigade.FOREMAN_AT] = pivot
	var along := way(angle_of(inward) + swing)
	for slot in ROD.size():
		out[ROD[slot]] = pivot + along * reach_of(slot)
	return out


## Only the chain passes there: with a body's width what stands by the foreman's own wall stopped the way to every
## place at once, and the rod folded up to him at the ends of its sweep.
func way_room() -> float:
	return BrigadeChain.LINK_RADIUS


func shove_from() -> float:
	var boss := brigade.foreman()
	if Brigade.flat(boss.global_position).distance_to(pivot) <= OFF_PIVOT:
		return 0.0
	return boss.body_radius + Hero.BODY_RADIUS + SHOVE_ROOM


## Along the wall: straight off the foreman coming from the hall would drive him onto the pivot.
func shove_way(away: Vector3) -> Vector3:
	var along := inward.cross(Vector3.UP)
	return along if away.dot(along) >= 0.0 else -along


## A pendulum's swing: from one end to the other in t2boss/pendulum_pass (÷ pace), the
## angle by a cosine; done after t2boss/pendulum_passes passes. The rod's pieces as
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
	var spots := brigade.form_places()
	for slot in ROD.size():
		var chain := brigade.chains[slot] if slot < brigade.chains.size() else null
		if chain == null:
			continue
		fit(chain, Brigade.flat(spots[before(slot)]).distance_to(Brigade.flat(spots[ROD[slot]])), Brigade.RING_LINK_MIN, piece(slot))
	return false


## The tip's top speed (the middle of a pass) at the Brigade's pace.
func drive() -> float:
	return half() * PI / maxf(tuned(&"t2boss/pendulum_pass"), 0.1) * reach_of(ROD.size() - 1) * brigade.pace()
