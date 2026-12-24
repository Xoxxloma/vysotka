## The stand-in enemy of the extension probe «a new enemy» (test_extension_enemy.gd): the creep's body and lunge on
## numbers of its own, joined to the game only by its role's row (Roles.give). No class_name: preload it.
extends Creep

const ROLE := &"probe_enemy"
## Its numbers; its draw on its tier (its row names the weight's and the most's knobs: RoleDef.mix, RoleDef.most).
const TUNING_OWN: Dictionary[StringName, float] = {
	&"probe_enemy/hp": 44.0,
	&"probe_enemy/damage": 7.0,
	&"probe_enemy/mix": 40.0,
	&"probe_enemy/max": 3.0,
}
## How a tier scales its knobs (Knob, Tiers): its health and its blow.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"probe_enemy/hp": Knob.TIER_HP,
	&"probe_enemy/damage": Knob.TIER_DAMAGE,
}
## Its blow (Enemy.tune scales it by the elite and «Злые»).
const DEALT_OWN: Array[StringName] = [&"probe_enemy/damage"]
## The creep's keys read as these.
const KEY_MAP: Dictionary[StringName, StringName] = {&"creep/hp": &"probe_enemy/hp", &"creep/damage": &"probe_enemy/damage"}


func _init() -> void:
	super()
	role = ROLE


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Creep.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


func tune(key: StringName) -> float:
	var own: StringName = KEY_MAP.get(key, key)
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"probe_enemy/hp")
