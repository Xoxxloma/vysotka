## Extension probe «a new time of the hero's attack» (docs/engineering.md §14 П8, П9): a weapon's knob with the trait
## Knob.ATTACK_SPEED beside it follows every source of the attack's speed (AttackSpeed.lay), no source edited.
## Green means: a card, a purchase of the shelter quicken it as they quicken the series; its other time stays; taken
## out (Knob.take), they lay nothing on it.
extends TestCase

const OWNER := preload("res://tests/extension/probe_weapon_knobs.gd")
const WINDUP := &"probe_weapon/windup"
const STUN := &"probe_weapon/stun"
const SERIES_KEY := &"fists/interval"


func cleanup() -> void:
	Upgrades.clear()
	MetaPerks.clear()
	Knob.take(OWNER)
	super()


func _series_tempo() -> float:
	return Fists.TUNING[SERIES_KEY] / Tuning.f(SERIES_KEY, Fists.TUNING[SERIES_KEY])


func test_a_new_weapon_s_windup_follows_every_source() -> bool:
	Knob.give(OWNER)
	Upgrades.apply({&"reflex": 1})
	var card := _series_tempo()
	check(card > 1.0, "control: the card quickens the series")
	check_near(OWNER.tuned(WINDUP), OWNER.TUNING[WINDUP] / card, "the card: the new windup by the same share")
	check_near(OWNER.tuned(STUN), OWNER.TUNING[STUN], "a time with no trait stays")
	MetaStore.set_steps(&"servo", 1)
	MetaPerks.apply()
	check(_series_tempo() > card, "control: the purchase quickens it more")
	check_near(OWNER.tuned(WINDUP), OWNER.TUNING[WINDUP] / _series_tempo(), "the purchase on it too")
	Upgrades.clear()
	MetaPerks.clear()
	check_near(OWNER.tuned(WINDUP), OWNER.TUNING[WINDUP], "taken off: its own")
	Knob.take(OWNER)
	Upgrades.apply({&"reflex": 1})
	check_near(OWNER.tuned(WINDUP), OWNER.TUNING[WINDUP], "out of the owners: no source touches it")
	return true
