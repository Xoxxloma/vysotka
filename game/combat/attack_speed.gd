## The speed of the hero's attack (§8ящ.7): one tempo for the series and the strong strike. A source of it (a card, a
## purchase, an augment, the psychosis) names no knob: lay() shortens every knob of the hero's weapons that has the
## trait Knob.ATTACK_SPEED beside it, all by the same share.
class_name AttackSpeed
extends RefCounted

const LEAST := 0.01


## Lays «the attack `tempo` times faster» through the source's own `add` (key, op, value): a MUL of 1 / `tempo` on
## each knob. The source takes it off with the rest of its modifiers.
static func lay(add: Callable, tempo: float) -> void:
	# The hero's weapons; an owner the game names nowhere (a test's) joins by Knob.give().
	var weapons: Array[Script] = [Fists, Strike]
	weapons.append_array(Knob.given())
	for weapon: Script in weapons:
		for key: StringName in Knob.keys_with(weapon, [Knob.ATTACK_SPEED]):
			add.call(key, Tuning.Op.MUL, 1.0 / maxf(tempo, LEAST))
