## The stand-in owner of the extension probe «a new knob» (test_extension_knob.gd): an enemy's health in its TUNING,
## its trait beside it (Knob.TIER_HP: a tier scales it as every enemy's health), read where it is used.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"probe_knob/hp": 44.0,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"probe_knob/hp": Knob.TIER_HP,
}


## Its reading of the knob, as an enemy reads its health.
static func hp() -> float:
	return Tuning.f(&"probe_knob/hp", TUNING[&"probe_knob/hp"])
