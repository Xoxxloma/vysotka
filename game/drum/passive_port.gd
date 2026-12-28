## What a chamber's own passive (PassiveEffect) works with: a trophy's port (the hero, his strong strike, the room, the
## live enemies, the node its looks go under) with the drum's recharge, the fists, psychosis and a shot of the chamber.
## Built once by the hero's passives (Passives) for all of them: what they may do all together is counted here - how much of
## a recharge they give back, how often they stun one body (rules §8яяг.18).
class_name PassivePort
extends TrophyPort

const TUNING: Dictionary[StringName, float] = {
	## The most of one recharge all of them give back together, a share of the whole.
	&"passive/refund_most": 0.7,
	## One body is stunned by them no oftener than this, s.
	&"passive/stun_every": 4.0,
}

## The hero's fists (swing_resolved: hits, kills); null for a hero with none. His strong strike is `strike` (struck).
var fists: Fists
## The words of the build as they happen (PassiveEffect.hear).
var facts: BuildFacts

var _controller: DrumController
var _effects: ModuleEffects
## Seconds of the running recharge they have given back.
var _refunded: float = 0.0
var _clock: float = 0.0
## When each body (its instance id) may be stunned by them again.
var _stun_at: Dictionary[int, float] = {}


func _init(p_hero: Hero, controller: DrumController, effects: ModuleEffects) -> void:
	super(p_hero, p_hero.get_node_or_null(^"WeaponMount/Strike") as Strike, effects)
	fists = p_hero.get_node_or_null(^"WeaponMount/Fists") as Fists
	_controller = controller
	_effects = effects
	facts = BuildFacts.new(p_hero, effects.shot_judged)


static func _tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


# --- what its host tells it (Passives) --------------------------------------------------

func advance(delta: float) -> void:
	_clock += delta


func new_room() -> void:
	_stun_at.clear()


func new_recharge() -> void:
	_refunded = 0.0


## The level the drum holds passive `id` at (1-3).
func level(id: StringName) -> int:
	return maxi(_controller.drum.level_of(id), 1)


# --- the recharge ---------------------------------------------------------------------

## `seconds` off the running recharge: never under the drum's own floor between two shots, no more of one recharge by all
## the passives than `passive/refund_most`. How much was cut.
func cut_cooldown(seconds: float) -> float:
	var free := _controller.cooldown_total() * _tune(&"passive/refund_most") - _refunded
	var cut := _controller.cut_cooldown(clampf(seconds, 0.0, maxf(free, 0.0)))
	_refunded += cut
	return cut


## `share` (0-1) of the whole recharge of the last shot given back; how many seconds that cut.
func refund(share: float) -> float:
	return cut_cooldown(_controller.cooldown_total() * maxf(share, 0.0))


func cooldown_left() -> float:
	return _controller.cooldown_left()


func add_psychosis(amount: float) -> void:
	_controller.add_psychosis(amount)


# --- the blows ------------------------------------------------------------------------

## A shot of `chamber` as it would be cast now (its level, «Накал», «Дальнобой») that goes off nowhere: its aim, its
## reach (tune), its floor's marks (traces), its arena. Its blows are heard by no passive.
func shot_of(chamber: StringName) -> Shot:
	return _effects.shot_of(chamber)


## Passive `id`'s own wave or beam of `chamber` (PassiveEffect.let_off).
func let_off(id: StringName, chamber: StringName, share: float, knobs: Dictionary[StringName, float]) -> void:
	_effects.let_off(chamber, id, share, knobs)


## A blow of passive `id` of `chamber` (PassiveEffect.strike), at second hand: the hero's damage, with `shot` its scales and its crit.
func blow(id: StringName, chamber: StringName, enemy: Actor, amount: float, direction: Vector3, push: float, shot: Shot) -> bool:
	if not is_instance_valid(enemy) or amount <= 0.0 or not is_live():
		return false
	if shot != null:
		return shot.strike_beside(enemy, amount, direction, push, id)
	var hit := PlayerDamage.hit(amount * ShooterEffects.damage_scale(chamber), HitInfo.KIND_DRUM, hero, direction, push, id)
	hit.second_hand = true
	return Shot.land_blow(enemy, hit)


## `enemy` stunned for `seconds` as the drum stuns, no oftener by all the passives than every `passive/stun_every` s (the
## chamber's own stun is not among them). True when it took: a body nothing stuns or stunned lately - false.
func stun(enemy: Actor, seconds: float) -> bool:
	if not is_instance_valid(enemy) or seconds <= 0.0:
		return false
	var body := enemy.get_instance_id()
	if _clock < _stun_at.get(body, 0.0):
		return false
	Shot.stun_body(enemy, seconds)
	if not enemy.is_stunned():
		return false
	_stun_at[body] = _clock + _tune(&"passive/stun_every")
	return true


## `enemy`'s blow half made is off, he stands for `seconds`: no stun of stun()'s count, whose limit neither keeps it back
## nor begins by it. How often is its passive's own to say.
func break_windup(enemy: Actor, seconds: float) -> void:
	Shot.stun_body(enemy, seconds)
