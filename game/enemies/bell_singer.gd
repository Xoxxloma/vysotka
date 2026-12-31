## A singer of «Колокол», tier 4's support: three in bell robes, one knot led by BellTrio, which holds the dome's
## rules. Her own: `bell/hp` (three «Импульс» shots kill the three on tier 4), pushed as little as the brute
## (`bell/knockback_scale`), a hit never stops her song, never an elite, no healer's aura or rage.
class_name BellSinger
extends Support

const ROLE := &"bell_singer"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"bell/hp": 55.0,
	&"bell/speed": 2.5,
	&"bell/stand": 4.5,
	&"bell/breath": 4.0,
	&"bell/r_max": 5.0,
	&"bell/r_lost": 1.0,
	&"bell/r_min": 2.5,
	&"bell/heal_min": 0.015,
	&"bell/heal_max": 0.08,
	&"bell/heal_cap": 6.0,
	&"bell/forte_damage": 20.0,
	&"bell/forte_band": 1.0,
	&"bell/piano_damage": 25.0,
	&"bell/piano_r": 2.5,
	&"bell/warn": 0.6,
	&"bell/knockback_scale": 0.25,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"bell/hp": Knob.TIER_HP,
	&"bell/forte_damage": Knob.TIER_DAMAGE,
	&"bell/piano_damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"bell/forte_damage", &"bell/piano_damage"]

## The three she sings with.
var trio: BellTrio


func _init() -> void:
	super()
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	trio = BellTrio.join(self, get_parent())


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if trio != null:
		trio.tick(WorldTime.delta(self, delta))


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Support.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## Her blows scaled as an enemy's own role's are (Enemy.tune reads the role's prefix: «Злые»,
## §8яу.39); never an elite's.
func _max_hp() -> float:
	return tune(&"bell/hp")


## Not the healer's aura: the dome is the trio's.
func has_aura() -> bool:
	return false


## Never an elite.
func make_elite() -> void:
	pass


func push_scale() -> float:
	return tune(&"bell/knockback_scale")


func _strike_knockback_scale() -> float:
	return Tuning.f(&"strike/brute_knockback_scale", Strike.TUNING[&"strike/brute_knockback_scale"])


## A hit never stops her song (not the inspector's stun).
func _on_hit(_hit: HitInfo) -> void:
	pass


## Her death narrows the dome's peak; the last one's tears it.
func _on_died(hit: HitInfo) -> void:
	super._on_died(hit)
	if trio != null:
		trio.lose()


## Walks to her place in the knot; stands with her back to it while it sings a blow and there.
func _tick(delta: float) -> void:
	if trio == null:
		stop()
		return
	if trio.singing() != BellTrio.NONE:
		stop()
		face(trio.outward(self))
		return
	var spot := trio.spot_of(self)
	var near := BellTrio.FOLLOW_M if trio.walking() and trio.leader() != self else BellTrio.ARRIVED
	if Flat.distance(spot, global_position) > near:
		walk_to(spot, tune(&"bell/speed") * pace(), delta)
		_face_the_way()
	else:
		stop()
		face(trio.outward(self))
