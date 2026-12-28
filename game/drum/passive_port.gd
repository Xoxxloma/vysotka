## What a chamber's own passive (PassiveEffect) works with: a trophy's port (the hero, his strong strike, the room, the
## live enemies, the node its looks go under) with the drum's recharge, the fists, psychosis and a shot of the chamber.
## Built once by the hero's passives (Passives) for all of them.
class_name PassivePort
extends TrophyPort

## The hero's fists (swing_resolved: hits, kills); null for a hero with none. His strong strike is `strike` (struck).
var fists: Fists

var _controller: DrumController
var _effects: ModuleEffects


func _init(p_hero: Hero, controller: DrumController, effects: ModuleEffects) -> void:
	super(p_hero, p_hero.get_node_or_null(^"WeaponMount/Strike") as Strike, effects)
	fists = p_hero.get_node_or_null(^"WeaponMount/Fists") as Fists
	_controller = controller
	_effects = effects


## The level the drum holds passive `id` at (1-3).
func level(id: StringName) -> int:
	return maxi(_controller.drum.level_of(id), 1)


# --- the recharge ---------------------------------------------------------------------

## `seconds` off the running recharge (never under the drum's own floor between two shots); how much was cut.
func cut_cooldown(seconds: float) -> float:
	return _controller.cut_cooldown(seconds)


## `share` (0-1) of the whole recharge of the last shot given back; how many seconds that cut.
func refund(share: float) -> float:
	return _controller.cut_cooldown(_controller.cooldown_total() * maxf(share, 0.0))


## The drum charged now.
func recharge() -> float:
	return _controller.cut_cooldown(INF)


func cooldown_left() -> float:
	return _controller.cooldown_left()


func add_psychosis(amount: float) -> void:
	_controller.add_psychosis(amount)


# --- the blows ------------------------------------------------------------------------

## A shot of `chamber` as it would be cast now (its level, «Накал», «Дальнобой») that goes off nowhere: its aim, its
## reach (tune), its floor's marks (traces), its arena. Its blows are heard by no passive.
func shot_of(chamber: StringName) -> Shot:
	return _effects.shot_of(chamber)


## A blow of passive `id` of `chamber` (PassiveEffect.strike): the hero's damage, with `shot` its scales and its crit.
func blow(id: StringName, chamber: StringName, enemy: Actor, amount: float, direction: Vector3, push: float, shot: Shot) -> bool:
	if not is_instance_valid(enemy) or amount <= 0.0 or not is_live():
		return false
	if shot != null:
		return shot.strike_beside(enemy, amount, direction, push, id)
	return Shot.land_blow(hero, enemy, amount * ShooterEffects.damage_scale(chamber), direction, push, id)


## `enemy` stunned for `seconds` as the drum stuns (never one shut to it).
func stun(enemy: Actor, seconds: float) -> void:
	if is_instance_valid(enemy) and seconds > 0.0:
		Shot.stun_body(enemy, seconds)
