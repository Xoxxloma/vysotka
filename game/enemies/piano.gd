## Task 105.6 (docs/tasks/84_tier4_palace.md 84.1; the critic's plan .logs/critic/t105/plan.md
## §2.2, slice 105.6): Рояль, tier 4's heavy one - the accompanist grown into his piano on
## legs (his look: art/pianist_look.gd). The brute's heavy body - pushed four times weaker
## (`brute/knockback_scale`), never staggered by punches, never grabbed, a thrown enemy
## stops at it; a wide body (its radius past EntryPoints.WIDE_FROM: the director brings it
## by wide ways; PalaceForce puts it on open floor 8 x 8 m, never in a corridor) - on moves
## of its own, none of the brute's:
## - it turns slowly: its front follows the hero at `piano/turn_deg` 90°/s, so it is gone
##   round; the hero near it but out of its half-circle, it stands and turns;
## - armoured in front (Armour, EliteShield's logic and band): a blow of the fists from
##   within `elite/shield_arc_deg` 120° of its front deals nothing and pushes nothing; from
##   its side or its back it lands whole and the armour holds; a shot of the drum breaks it
##   for good (as the brute's armour, §8в.13). Always on: it is the piano's own, not the
##   drum loop's (no brute's armour and no elite's shield besides);
## - the bite (piano_bite.gd): the hero within its half-circle (`piano/bite_deg` 120°,
##   `piano/bite_reach` 2.2 m past its body), a clear line, `piano/cooldown` 2.5 s since its
##   last bite - the lid opens: for `piano/bite_windup` 0.8 s the half-circle fills red,
##   fixed as it began; then it throws itself `piano/lunge_m` 2 m forward in
##   `piano/lunge_sec` and the lid bites the hero in the half-circle - never its own (the
##   author, 21.12: «убрать френдли файер у крипов»); then it stands `piano/recovery`;
## - an elite's lid bites `piano/elite_bites` 2 times: the second's windup
##   `piano/elite_rebite` 0.5 s (the floor of blows by area, §7а.2), from where the lunge
##   took it, along its front then.
## Its knobs are the plan's numbers before tier 4's ×t4/* (Tiers: its role's /hp and
## damage keys). No class_name: preload("res://enemies/piano.gd"), its role ROLE.
extends Brute

enum Move { CHASE, WINDUP, LUNGE, RECOVERY }

const ROLE := &"piano"
const BITE := preload("res://enemies/piano_bite.gd")
const TUNING_OWN: Dictionary[StringName, float] = {
	&"piano/hp": 150.0,
	&"piano/speed": 3.0,
	&"piano/turn_deg": 90.0,
	&"piano/bite_damage": 26.0,
	&"piano/bite_windup": 0.8,
	&"piano/bite_reach": 2.2,
	&"piano/bite_deg": 120.0,
	## Not in the plan: the bite's push, the brute's slam's 8 less a quarter.
	&"piano/bite_knockback": 6.0,
	&"piano/lunge_m": 2.0,
	## Not in the plan: the lunge's time (the brute's «Наскок» 4 m in 0.28 s).
	&"piano/lunge_sec": 0.2,
	## Not in the plan: it stands after a bite (the brute's slam 0.8).
	&"piano/recovery": 0.6,
	&"piano/cooldown": 2.5,
	&"piano/elite_bites": 2.0,
	&"piano/elite_rebite": 0.5,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"piano/bite_damage"]
const TIMER_EPS := 0.00001
## The hero this much inside its reach and out of its half-circle: it stands and turns
## (nearer it would only push him with its body).
const STAND_SHARE := 0.8


## Its armour in front: EliteShield's band and its «ЩИТ», but a blow from its side or back
## lands and leaves it whole (84.1: «сбоку и сзади открыт»).
class Armour:
	extends EliteShield

	func guard_hit(hit: HitInfo) -> bool:
		if not is_intact():
			return true
		if Guards.is_shot(hit):
			break_now(Guards.shot_cause(hit))
			return true
		if not Guards.is_fist(hit) or not covers(_from(hit)):
			return true
		_clank()
		return false


var move: Move = Move.CHASE
var bite = BITE.new(self)
## Bites so far (tests, the record); of the elite's series in hand.
var bites: int = 0
var _series: int = 0
var _left: float = 0.0
var _total: float = 0.0
var _cooldown_left: float = 0.0
var _armour: Armour
var _piano_tuning: Dictionary[StringName, float] = {}


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_armour = Armour.new()
	_armour.name = "Armour"
	_armour._enemy = self
	(visual if visual != null else self).add_child(_armour)
	add_guard(_armour.guard_hit)


## No charge of the brute's: its body's blow is none of its (rules §7).
func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or (key != &"brute/charge_damage" and super.deals(key))


func _tuning() -> Dictionary[StringName, float]:
	if _piano_tuning.is_empty():
		_piano_tuning.merge(super._tuning())
		_piano_tuning.merge(TUNING_OWN, true)
	return _piano_tuning


func _max_hp() -> float:
	return tune(&"piano/hp")


## Its armour in front (null before it is in the tree).
func armour() -> EliteShield:
	return _armour


## Its own armour only: no brute's plates in the drum's loop.
func wears_armor() -> bool:
	return false


## No elite's shield over its armour.
func takes_shield() -> bool:
	return false


## Its scene's size; an elite's the brute's elite growth.
func grown_scale() -> float:
	return tune(&"elite/brute_scale") if is_elite else 1.0


func is_biting() -> bool:
	return move == Move.WINDUP or move == Move.LUNGE


func cooldown_left() -> float:
	return _cooldown_left


func _interrupt() -> void:
	_enter_move(Move.CHASE)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_cooldown_left = maxf(_cooldown_left - WorldTime.delta(self, delta), 0.0)


func _tick(delta: float) -> void:
	if not has_live_target():
		if move != Move.CHASE:
			_enter_move(Move.CHASE)
		stop()
		return
	match move:
		Move.CHASE:
			_chase(delta)
		Move.WINDUP:
			_left -= delta
			if _left <= TIMER_EPS:
				_enter_move(Move.LUNGE)
			else:
				bite.draw(1.0 - _left / maxf(_total, 0.001))
		Move.LUNGE:
			_left -= delta
			if _left <= TIMER_EPS:
				_bite()
		Move.RECOVERY:
			_left -= delta
			if _left <= TIMER_EPS:
				_enter_move(Move.CHASE)


## Turns at him; bites when he is in its half-circle and it may; else walks at him, or
## stands and turns when he is near it but out of its front.
func _chase(delta: float) -> void:
	turn_to(direction_to_target(), delta)
	if _cooldown_left <= 0.0 and bite.may():
		_enter_move(Move.WINDUP)
		return
	if distance_to_target() <= bite.radius() * STAND_SHARE:
		stop()
		return
	walk_to(target.global_position, tune(&"piano/speed") * pace(), delta)


## Its front turned towards `direction` by `piano/turn_deg` a second at most.
func turn_to(direction: Vector3, delta: float) -> void:
	var to := Flat.of(direction)
	if to.length_squared() < 0.0001:
		return
	var angle := facing.signed_angle_to(to.normalized(), Vector3.UP)
	var most := deg_to_rad(tune(&"piano/turn_deg")) * delta * pace()
	face(facing.rotated(Vector3.UP, clampf(angle, -most, most)))


func _enter_move(next: Move) -> void:
	move = next
	match next:
		Move.CHASE:
			stop()
			bite.clear()
			separation_enabled = true
			_series = 0
		Move.WINDUP:
			stop()
			separation_enabled = false
			_total = tune(&"piano/elite_rebite") if _series > 0 else tune(&"piano/bite_windup")
			_left = _total
			bite.begin()
			bite.draw(0.0)
			Events.sfx.emit(&"brute_slam_windup", global_position)  # Its own sound: a task of the sound.
			var look := _look()
			if look != null:
				look.windup(_total)
		Move.LUNGE:
			var sec := maxf(tune(&"piano/lunge_sec"), 0.01)
			_left = sec
			bite.draw(1.0)
			move_velocity = bite.direction * tune(&"piano/lunge_m") / sec
		Move.RECOVERY:
			stop()
			bite.clear()
			separation_enabled = true
			_left = tune(&"piano/recovery") * rest_scale()


## The lid bites at the lunge's end; an elite's series goes on from where it stands.
func _bite() -> void:
	stop()
	bite.land()
	bites += 1
	_series += 1
	_cooldown_left = tune(&"piano/cooldown")
	var look := _look()
	if look != null:
		look.strike(-1.0)
	if is_elite and _series < int(tune(&"piano/elite_bites")):
		_enter_move(Move.WINDUP)
		return
	_series = 0
	_enter_move(Move.RECOVERY)


## Its look's clips (windup, strike); null with no model of the tiers' looks.
func _look() -> Tier3Look:
	return visual.get_node_or_null(^"Look") as Tier3Look if visual != null else null
