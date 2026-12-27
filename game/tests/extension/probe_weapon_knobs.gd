## The stand-in owner of the extension probe «a new time of the attack» (test_extension_attack_speed.gd): a weapon's
## windup with its trait beside it (Knob.ATTACK_SPEED), and a time of its own the attack's speed does not touch.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"probe_weapon/windup": 0.4,
	&"probe_weapon/stun": 0.8,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"probe_weapon/windup": Knob.ATTACK_SPEED,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])
