## «Лишние руки» (rules §8яф.24, the Conductor's, a branch of the crits): a crit of the fists lands - an arm out of the
## hero's back strikes the same enemy for `share` of that blow as the arm comes down, `delay` later; one the crit killed
## leaves it to the nearest within `near` m of him, none there - to nobody. Its blow is no crit, sets off nothing of a
## crit's (Events.player_crit never says it) and lays the hero's damage no second time.
extends TrophyEffect

const LOOK := preload("res://drum/trophies/extra_arms_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"trophy/arms/share": 0.35,
	&"trophy/arms/delay": 0.12,
	&"trophy/arms/near": 3.0,
}
## The arms on his back: the blows go to them by turn.
const ARMS := 4


## An arm on its way down.
class Blow:
	extends RefCounted

	var target: Actor
	## Where the crit landed: a dead one's neighbours are looked for round it.
	var at: Vector3
	var amount: float
	var left: float
	## The arm shown; null till the step after the crit (the crit's death is known then).
	var arm: LOOK


var _blows: Array[Blow] = []
var _arms: Array[LOOK] = []
var _turn: int = 0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	Events.player_crit.connect(_on_crit)


func leave_room() -> void:
	_blows.clear()
	for arm in _arms:
		if is_instance_valid(arm):
			arm.fold()


func warm(parent: Node, at: Vector3) -> void:
	LOOK.warm(parent, at)


func advance(delta: float) -> void:
	for arm in _arms:
		if is_instance_valid(arm):
			arm.advance(delta)
	for index in range(_blows.size() - 1, -1, -1):
		var blow := _blows[index]
		if not port.is_live() or not _aimed(blow):
			_blows.remove_at(index)
			continue
		if blow.arm == null:
			blow.arm = _next_arm()
			blow.arm.reach(port.hero, blow.target, blow.left)
		blow.left -= delta
		if blow.left <= 0.0:
			_blows.remove_at(index)
			_land(blow)


func _on_crit(body: Node3D, hit: HitInfo) -> void:
	var target := body as Actor
	if target == null or not held() or not port.by_hero(hit):
		return
	var blow := Blow.new()
	blow.target = target
	blow.at = Flat.of(target.global_position)
	blow.amount = hit.dealt() * maxf(tune(&"trophy/arms/share"), 0.0)
	blow.left = maxf(tune(&"trophy/arms/delay"), 0.0)
	_blows.append(blow)


## The blow has somebody to land on: its own target while he lives, else the nearest to where the crit landed.
func _aimed(blow: Blow) -> bool:
	var held_one: Variant = blow.target
	if is_instance_valid(held_one) and blow.target.is_inside_tree() and not blow.target.health.is_dead():
		return true
	blow.target = null
	var best := tune(&"trophy/arms/near")
	for enemy in port.targets():
		var far := Flat.distance(enemy.global_position, blow.at)
		if far <= best:
			best = far
			blow.target = enemy
	if blow.target != null and blow.arm != null:
		blow.arm.turn_to(blow.target)
	return blow.target != null


func _land(blow: Blow) -> void:
	var at := blow.target.global_position
	var way := Flat.of(at) - Flat.of(port.hero.global_position)
	if strike(blow.target, blow.amount, way.normalized()):
		blow.arm.land()
		Events.sfx.emit(&"trophy_arm", at)
		Events.trophy_worked.emit(id, PROC, 1.0)


## The arms by turn; four at once at most, the one longest out goes to the next blow.
func _next_arm() -> LOOK:
	if _arms.size() < ARMS:
		var made := LOOK.new()
		made.corner = _arms.size()
		port.stage.add_child(made)
		_arms.append(made)
	var arm := _arms[_turn % _arms.size()]
	_turn += 1
	return arm
