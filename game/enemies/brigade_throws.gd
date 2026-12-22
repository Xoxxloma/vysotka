## Rules §8ял.8 (task 31), §8яц.9 (the shooter's bottle and its fire), §8у.15 (task 68.5, the author 16 Dec: «может,
## заготовок летит многовато» - a third fewer: t2boss/throw_period 1 → 1.5 s): the Brigade's billets. Outside a
## break (gathering or running), the hero farther than t2boss/throw_from from every worker: the next of them with a
## free hand (can_throw) throws a billet at his spot - from phase t2boss/throw_pair_from two at once, the second
## where he runs to; one throw each t2boss/throw_period for the Brigade. Its knobs are the Brigade's (Brigade.TUNING).
## The Brigade's child "Throws" (moved out of brigade.gd in task 68.5, its line cap).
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
	# Before its Brigade's step, as when the Brigade threw itself: a break ending this
	# frame throws nothing till the formation it begins has had its step.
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


## 31.8b (the lead): `worker` has a hand free to throw - not stunned and no taut
## chain held (the line's two ends hold one: they throw). Task 68.5: gathering too - a
## formation formed and waiting its warning holds its chain taut (QA's test_qa_brigade31
## caught a line's middle one throwing so once the period was 1.5 s).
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
