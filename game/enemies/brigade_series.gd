## Task 78.6 (docs/tasks/78_difficulty_length.md; design.md §8у.16; the author on build task-77: «у бригады нужно
## будет вероятнее всего переработать следующее - не взяли в кольцо или игрок ускользнул - перестраиваемся / сейчас
## выскользнул из кольца и бьешь а потом еще перегрев и опять бьешь»; «у бригады перегрев после каждой атаки и
## опять таки не хватает комбинаций когда атаки в тебя летят по очереди а тебе нужно только защищаться»): the
## Brigade's series between its overheats (their count - its child Overheat).
## - Between two formations only the gather's short break (t2boss/break_sec 0.3, nothing more taken); in it the
##   chain's two ends throw a billet each at the hero (gather_throws) - its attacks one after another.
## - Regroup: its ring runs and the hero is out of its five (not caught, or slipped out) - at once a new formation
##   on him, no break: the ring again in phase 1, the scissors where he is from phase 2 («Кольцо → Ножницы»);
##   t2boss/regroup times a series, not counted in it.
## - Combos in the series (t2boss/combo_share of the formations that may start one, by the run's seed): the line
##   with the foreman's billets (one each t2boss/combo_throw_gap at the hero); the pendulum, then the line at once;
##   the star, then the ring at once. Each formation of a combo counts in the series.
## - A formation torn by two stunned: a short window t2boss/torn_sec, then the series goes on.
## The Brigade's child "Series"; the Brigade asks it as a formation is drawn, runs (the ring), ends.
extends Node

const THROWS := preload("res://enemies/brigade_throws.gd")
const TUNING: Dictionary[StringName, float] = {
	&"t2boss/regroup": 1.0,
	&"t2boss/combo_share": 0.5,
	&"t2boss/combo_throw_gap": 0.8,
	&"t2boss/torn_sec": 1.5,
}
## The hero this far (m) out past the ring's chain is out of it (a body's width: not a touch of the chain).
const OUT_BY := 0.6
## The ring is looked at from this long into its run (its five standing round him first).
const LOOK_FROM := 0.1

var brigade: Brigade
## The combo's second formation to come at the end of this one (Brigade.Form; BREAK none); the foreman throws in
## this line.
var follow: int = 0
var foreman_throws: bool = false
## Regroups this series; the record: regroups, combos begun, the gathers' throws.
var regroups: int = 0
var regrouped: int = 0
var combos: int = 0
var gather_billets: int = 0
var _throw_left: float = 0.0
var _ring_for: float = 0.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	name = "Series"
	brigade = get_parent() as Brigade
	for key: StringName in TUNING:
		tuned(key)
	if brigade != null:
		brigade.overheat_started.connect(func(_seconds: float) -> void: _new_series())
		brigade.formation_run.connect(func(_form: int) -> void: _ring_for = 0.0)


## A formation drawn in the series' order (not a follow, not a regroup): a combo begun with it or not.
func drawn(next: int) -> void:
	follow = Brigade.Form.BREAK
	foreman_throws = false
	_throw_left = 0.0
	if brigade._rng.randf() >= tuned(&"t2boss/combo_share"):
		return
	var second := follow_of(next)
	if next == Brigade.Form.LINE:
		foreman_throws = true
		combos += 1
	elif second != Brigade.Form.BREAK:
		follow = second
		combos += 1


## A combo's second formation after `first`, no break between («Маятник → Шеренга», «Звезда → Кольцо»); BREAK none.
static func follow_of(first: int) -> int:
	match first:
		Brigade.Form.PENDULUM:
			return Brigade.Form.LINE
		Brigade.Form.STAR:
			return Brigade.Form.RING
	return Brigade.Form.BREAK


## A formation ended (counted): the combo's second one to begin now, no break - or BREAK. In the overheat none.
func next_now(overheat: bool) -> int:
	var next := follow
	follow = Brigade.Form.BREAK
	foreman_throws = false
	return Brigade.Form.BREAK if overheat else next


## The formation now's run, the ring: the hero out of its five - a regroup begun (true), while the series has one.
func regroup() -> bool:
	if brigade.form != Brigade.Form.RING:
		_ring_for = 0.0
		return false
	_ring_for += get_physics_process_delta_time()
	if _ring_for < LOOK_FROM or regroups >= roundi(tuned(&"t2boss/regroup")) or hero_in_ring():
		return false
	regroups += 1
	regrouped += 1
	_ring_for = 0.0
	follow = Brigade.Form.BREAK
	foreman_throws = false
	brigade._begin(Brigade.Form.SCISSORS if brigade.phase >= 2 else Brigade.Form.RING)
	return true


## The hero inside the ring's five as they stand (or near enough its chain to be caught by it); by a wall, where
## its middle is out of the five, within its radius of the middle.
func hero_in_ring() -> bool:
	if not is_instance_valid(brigade.target):
		return true
	var five := PackedVector2Array()
	for worker in brigade.workers:
		five.append(Vector2(worker.global_position.x, worker.global_position.z))
	var hero := Vector2(brigade.target.global_position.x, brigade.target.global_position.z)
	if five.size() < 3 or Geometry2D.is_point_in_polygon(hero, five):
		return true
	var middle := Vector2(brigade.middle().x, brigade.middle().z)
	if not Geometry2D.is_point_in_polygon(middle, five) and hero.distance_to(middle) <= brigade.radius():
		return true
	for index in five.size():
		var near := Geometry2D.get_closest_point_to_segment(hero, five[index], five[(index + 1) % five.size()])
		if near.distance_to(hero) < OUT_BY:
			return true
	return false


## The gather's break between two formations: the chain's two ends throw at the hero, one where he stands, the
## other where he runs to (whatever his distance: the attacks one after another).
func gather_throws() -> void:
	var throws := brigade.get_node_or_null(^"Throws") as THROWS
	if throws == null or not is_instance_valid(brigade.target):
		return
	var hero := Brigade._flat(brigade.target.global_position)
	var ends: Array[BrigadeWorker] = [brigade.workers[0], brigade.workers[brigade.workers.size() - 1]]
	var first := true
	for worker in ends:
		if worker.is_stunned():
			continue
		throws.throw_billet(worker, hero if first else throws.second_spot(worker, hero))
		gather_billets += 1
		first = false
	# The formation's own throws a period after these (the gather's billets one more of them, not a heap).
	if not first:
		throws.hold_period()


## The line with the foreman's billets: his throw at the hero each t2boss/combo_throw_gap while it runs.
func _physics_process(delta: float) -> void:
	if brigade == null or not foreman_throws or brigade.form != Brigade.Form.LINE or not brigade.running:
		return
	if not brigade.is_active() or brigade.held or not is_instance_valid(brigade.target):
		return
	_throw_left -= WorldTime.delta(brigade, delta)
	if _throw_left > 0.0:
		return
	_throw_left = maxf(tuned(&"t2boss/combo_throw_gap"), 0.2)
	var throws := brigade.get_node_or_null(^"Throws") as THROWS
	var boss := brigade.foreman()
	if throws != null and is_instance_valid(boss) and not boss.is_stunned():
		throws.throw_billet(boss, Brigade._flat(brigade.target.global_position))


## The overheat: a new series - its regroups from nought.
func _new_series() -> void:
	regroups = 0
	follow = Brigade.Form.BREAK
	foreman_throws = false


## The record (the run's log, §8у.11): regroups, combos, the gathers' billets.
func record() -> Dictionary:
	return {"regroups": regrouped, "combos": combos, "gather_billets": gather_billets}
