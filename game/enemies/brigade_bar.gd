## The Brigade's one bar for all five (§8у.13): a hit on a worker tops its body up and takes from the bar what it adds
## to the most of its action (shared_bar.gd) - one action of the hero's takes its most on any worker once. The Brigade's
## part `bar`.
extends RefCounted

const SHARED := preload("res://enemies/shared_bar.gd")

var brigade: Brigade
var _shared := SHARED.new()


func _init(owner_brigade: Brigade) -> void:
	brigade = owner_brigade


## Its clock (the world's step).
func tick(delta: float) -> void:
	_shared.tick(delta)


## A hit on `worker` - its body topped up, the bar taking what this hit adds to the most of its action
## (Brigade.takes: t2boss/break_takes in a break, the foreman ×1.5 in the star); the plan cut by what it took.
func hit_on(hit: HitInfo, worker: BrigadeWorker) -> void:
	worker.refill()
	if not brigade.is_active():
		return
	var amount := _shared.takes(hit, worker, hit.amount * brigade.takes(worker))
	if amount <= 0.0:
		return
	var blow := HitInfo.make(amount, hit.kind, hit.source, hit.direction, 0.0, hit.tag)
	blow.trophy = hit.trophy
	blow.card = hit.card
	brigade.health.apply_hit(blow)
	# What it has taken: the bar stops it at its phase's end.
	brigade.plan_boards.taken(blow.amount)


## The bar has stopped a blow at its phase's end (Brigade._pre_hit): the rest of that action takes nothing more.
func phase_ended() -> void:
	_shared.spend()
