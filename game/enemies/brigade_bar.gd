## The Brigade's one bar for all five (§8у.13): a hit on a worker tops its body up and takes from the bar what it adds
## to the most of its action - one action of the hero's takes its most on any worker once. The Brigade's part `bar`.
extends RefCounted

## Hits of one kind and tag within this make one action (a throw, a ram sweeping over ticks); a hit on a body
## already hit in it opens a new one.
const ACTION_SEC := 0.25

var brigade: Brigade
var _actions: Array[Action] = []
var _time: float = 0.0


## One action of the hero's: its kind and tag, its time and physics frame, its most taken so far, the bodies it hit.
class Action:
	var kind: StringName
	var tag: StringName
	var at: float
	var frame: int
	var most: float = 0.0
	var hit: Dictionary = {}

	func _init(first: HitInfo, time: float, physics_frame: int) -> void:
		kind = first.kind
		tag = first.tag
		at = time
		frame = physics_frame


func _init(owner_brigade: Brigade) -> void:
	brigade = owner_brigade


## Its clock (the world's step).
func tick(delta: float) -> void:
	_time += delta


## A hit on `worker` - its body topped up, the bar taking what this hit adds to the most of its action
## (Brigade.takes: t2boss/break_takes in a break, the foreman ×1.5 in the star); the plan cut by what it took.
func hit_on(hit: HitInfo, worker: BrigadeWorker) -> void:
	worker.refill()
	if not brigade.is_active():
		return
	var amount := amount_of(hit, worker, brigade.takes(worker))
	if amount > 0.0:
		brigade.health.apply_hit(HitInfo.make(amount, hit.kind, hit.source, hit.direction, 0.0, hit.tag))
		brigade.plan_boards.taken(amount)


## What a hit of `hit.amount` (× `scale`) on `worker` takes from the bar: its action (one kind and tag in this physics
## frame, or within ACTION_SEC, no body twice) takes its most once.
func amount_of(hit: HitInfo, worker: Node, scale: float = 1.0) -> float:
	var frame := Engine.get_physics_frames()
	var id := worker.get_instance_id()
	var amount := hit.amount * scale
	var found: Action = null
	for action in _actions:
		var same := action.kind == hit.kind and action.tag == hit.tag
		var near := action.frame == frame or (hit.kind != HitInfo.KIND_MELEE and _time - action.at <= ACTION_SEC)
		if same and near and not action.hit.has(id):
			found = action
			break
	if found == null:
		found = Action.new(hit, _time, frame)
		_actions.append(found)
	found.hit[id] = true
	var adds := maxf(amount - found.most, 0.0)
	found.most = maxf(found.most, amount)
	# The old actions go (a second is enough).
	_actions = _actions.filter(func(action: Action) -> bool: return _time - action.at <= 1.0)
	return adds
