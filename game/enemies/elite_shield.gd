## An elite's front shield (§8в.14): an arc `elite/shield_arc_deg` in front; fists from within it do nothing.
## Breaks for good by a drum shot (CAUSE_SHOT), a fist from outside the arc (CAUSE_BEHIND, that blow lands) or an
## enemy knocked into it faster than `elite/shield_break_speed` (CAUSE_KNOCKED, as the concierge's, §7а.4).
## §8яц.3 (the foreman's «Норма»): with `regrow_sec` set it stands again that long after it broke.
##
## Seen as a bent pane of armoured glass (art/shield_glass.gd) as wide as its arc.
class_name EliteShield
extends Node3D

const GLASS := preload("res://art/shield_glass.gd")
## The glass: this far out of the body, m.
const OUT := 0.45
## An enemy this near beyond the two bodies hits it (as at the concierge's).
const KNOCK_REACH := 0.3
## §8яц.3: the glass rises for the last of its wait, whole as it holds again.
const RISE_SEC := 0.35
## Off the glass: a few at each blow it held, this many as it breaks, from the middle of its height.
const SPARKS := preload("res://art/guard_sparks.gd")
const BREAK_SPARKS := 26
const MIDDLE := 0.8

## This one's glass out of its body, m, set before it is in the tree.
var out: float = OUT
var _enemy: Enemy
var _intact: bool = true
var _glass: GLASS
## §8яц.3: seconds after a break it stands again (0 or less: never) and those left.
var regrow_sec: float = -1.0
var _regrow_left: float = -1.0
## The room's enemies, walked each tick (engineering §11.2).
var _enemies: GroupList


## §8в.14: the spawner's draw - a shield in front of `enemy`, given before or after add_child; none on one that
## takes none (Enemy.takes_shield: the piano). The shield, null then.
static func give(enemy: Enemy) -> EliteShield:
	if enemy == null or not enemy.takes_shield():
		return null
	return attach(enemy)


## Puts a shield on `enemy`, whatever it takes (a foreman's rival, §8ш).
static func attach(enemy: Enemy) -> EliteShield:
	var shield := EliteShield.new()
	shield.name = "Shield"
	shield._enemy = enemy
	# Under the body that turns to its facing: the glass stays in front.
	(enemy.visual if enemy.visual != null else enemy).add_child(shield)
	enemy.add_guard(shield.guard_hit)
	return shield


func _ready() -> void:
	Guards.register()
	_enemies = GroupList.new(get_tree(), Groups.ENEMIES)
	_glass = GLASS.new(_enemy.body_radius + out, deg_to_rad(Guards.tuned(&"elite/shield_arc_deg")) * 0.5)
	add_child(_glass)


func is_intact() -> bool:
	return _intact


## The glass is seen (tests, the probe).
func is_shown() -> bool:
	return _glass != null and _glass.visible


## True when a blow comes within the arc in front.
func covers(hit: HitInfo) -> bool:
	return Guards.in_front(hit, _enemy, Guards.tuned(&"elite/shield_arc_deg"))


## Health.pre_hit of its elite: a shot breaks it (its damage whole); a blow of
## the fists from the front is taken whole; from behind it breaks it and lands.
func guard_hit(hit: HitInfo) -> bool:
	if not _intact:
		return true
	if Guards.is_shot(hit):
		break_now(Guards.shot_cause(hit))
		return true
	if not Guards.is_fist(hit):
		return true
	if covers(hit):
		_clank(hit)
		return false
	break_now(Guards.CAUSE_BEHIND)
	return true


## A blow of the fists taken: the glass clanks and sparks; the ring lights it no oftener than its body may light up
## (Actor.flash_pace).
func _clank(hit: HitInfo) -> void:
	Events.sfx.emit(&"shield_block", global_position)
	var side := Guards.side_of(hit, _enemy)
	if _enemy.flash_pace.begins():
		_glass.ring(side)
	SPARKS.blow(_enemy, side, _enemy.body_radius + out)


## Breaks it by `cause`: the glass cracks and falls in shards, sparks fly, Events.guard_broken.
func break_now(cause: StringName) -> void:
	if not _intact:
		return
	_intact = false
	_regrow_left = regrow_sec
	_glass.shatter(_enemy.get_parent())
	var sparks := SPARKS.system(BREAK_SPARKS, SPARKS.LIFE)
	sparks.name = "ShieldSparks"
	var front := Flat.of(_enemy.facing).normalized() * (_enemy.body_radius + out)
	SPARKS.throw(sparks, _enemy, _enemy.global_position + front + Vector3.UP * MIDDLE)
	Events.guard_broken.emit(_enemy, Guards.SHIELD, cause)


func _physics_process(delta: float) -> void:
	if not _intact and _regrow_left > 0.0:
		_regrow_left -= WorldTime.delta(self, delta)
		if _regrow_left < RISE_SEC:
			_glass.rise(1.0 - maxf(_regrow_left, 0.0) / RISE_SEC)
		_intact = _regrow_left <= 0.0
	if _intact and is_instance_valid(_enemy) and _enemy.is_active() and _knocked_into():
		break_now(Guards.CAUSE_KNOCKED)


## Another enemy knocked into it faster than `elite/shield_break_speed`.
func _knocked_into() -> bool:
	var here := Flat.of(_enemy.global_position)
	var speed := Guards.tuned(&"elite/shield_break_speed")
	for node in _enemies.nodes():
		var other := node as Enemy
		if other == null or other == _enemy:
			continue
		var push := other.knockback_velocity()
		if push.length() < speed:
			continue
		var to_it := here - Flat.of(other.global_position)
		if to_it.length() <= _enemy.body_radius + other.body_radius + KNOCK_REACH and push.dot(to_it) > 0.0:
			return true
	return false
