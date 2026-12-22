## The Brigade's billets (§8ял.8, §8яц.9, §8у.15): outside a break, the hero farther than t2boss/throw_from from
## every worker, the next worker with a free hand throws at his spot - from phase t2boss/throw_pair_from two at
## once, the second where he runs to; one throw per t2boss/throw_period. The Brigade's child "Throws".
extends Node

## A billet leaves a worker's hand this high; a second one at once lands where the
## hero runs to (his velocity over its flight) or, him standing, THROW_SIDE beside him.
const THROW_HAND := 1.7
const THROW_SIDE := 2.2
const THROW_LEAD_FROM := 1.0

var brigade: Brigade
## Till the next may fly, whose hand next.
var _throw_left: float = 0.0
var _throw_next: int = 0


func _ready() -> void:
	name = "Throws"
	brigade = get_parent() as Brigade
	# Before the Brigade's step: a break ending this frame throws nothing till its formation has had its step.
	process_physics_priority = -1


func _physics_process(delta: float) -> void:
	if brigade == null or brigade.is_falling() or not brigade.is_active() or brigade.held:
		return
	_tick(WorldTime.delta(brigade, delta))


func _tick(delta: float) -> void:
	_throw_left = maxf(_throw_left - delta, 0.0)
	if brigade.form == Brigade.Form.BREAK or _throw_left > 0.0 or not is_instance_valid(brigade.target) or not brigade.is_inside_tree():
		return
	var hero := Brigade._flat(brigade.target.global_position)
	if brigade.nearest_to_hero() <= Brigade.tuned(&"t2boss/throw_from"):
		return
	var count := 2 if brigade.phase >= roundi(Brigade.tuned(&"t2boss/throw_pair_from")) else 1
	var thrown: Array[BrigadeWorker] = []
	var workers := brigade.workers
	for _try in workers.size():
		var worker := workers[_throw_next % workers.size()]
		_throw_next = (_throw_next + 1) % workers.size()
		if not can_throw(worker):
			continue
		throw_billet(worker, hero if thrown.is_empty() else second_spot(worker, hero))
		thrown.append(worker)
		if thrown.size() >= count:
			break
	if not thrown.is_empty():
		hold_period()


## The next throw a period off (t2boss/throw_period), as after a throw.
func hold_period() -> void:
	_throw_left = Brigade.tuned(&"t2boss/throw_period")


## `worker` has a hand free to throw: not stunned and no taut chain held (the line's two ends hold one and do
## throw). A formation gathering for its warning holds its chain taut too.
func can_throw(worker: BrigadeWorker) -> bool:
	if worker.is_stunned():
		return false
	if brigade.form == Brigade.Form.LINE:
		var at := brigade.workers.find(worker)
		if at == 0 or at == brigade.workers.size() - 1:
			return true
	for chain in brigade.chains:
		if (chain.a == worker or chain.b == worker) and chain.is_taut():
			return false
	return true


## The second billet's spot: where the hero runs to over its flight, or (him
## standing) THROW_SIDE beside him across the way from `worker`.
func second_spot(worker: BrigadeWorker, hero: Vector3) -> Vector3:
	var body := brigade.target as CharacterBody3D
	var run := Brigade._flat(body.velocity) if body != null else Vector3.ZERO
	if run.length() >= THROW_LEAD_FROM:
		return hero + run * Brigade.tuned(&"t2boss/throw_warn")
	var from := Brigade._flat(worker.global_position) - hero
	var side := from.cross(Vector3.UP).normalized() if from.length() > 0.01 else Vector3.RIGHT
	var rng: RandomNumberGenerator = brigade._rng
	return hero + side * THROW_SIDE * (1.0 if rng.randf() < 0.5 else -1.0)


## `worker` throws a billet from its hand at the floor at `at` (its red circle
## there till it lands).
func throw_billet(worker: BrigadeWorker, at: Vector3) -> BrigadeBillet:
	var billet := BrigadeBillet.new().setup(brigade, worker.global_position + Vector3(0.0, THROW_HAND, 0.0), Brigade._flat(at), Brigade.tuned(&"t2boss/throw_warn"), Brigade.tuned(&"t2boss/throw_radius"), Brigade.tuned(&"t2boss/throw_damage") * Enemy.damage_scale_of(null), Brigade.tuned(&"t2boss/throw_knockback"))
	billet.thrower = worker
	brigade.add_child(billet)
	brigade.throws += 1
	worker.look_at_way = brigade._toward_hero(worker.global_position)
	brigade.threw.emit(billet)
	return billet
