## The speed of the hero's attack (§8ящ.7): one tempo for the series and the strong strike. A source of it (a card, a
## purchase, an augment, the psychosis) names no knob: lay() shortens every knob of the hero's weapons that has the
## trait Knob.ATTACK_SPEED beside it, all by the same share.
class_name AttackSpeed
extends RefCounted

const LEAST := 0.01


## Lays «the attack `tempo` times faster» through the source's own `add` (key, op, value): a MUL of 1 / `tempo` on
## each knob. The source takes it off with the rest of its modifiers. `only` - the weapons it is of; none named - all.
static func lay(add: Callable, tempo: float, only: Array[Script] = []) -> void:
	var weapons := only
	if weapons.is_empty():
		# The hero's weapons; an owner the game names nowhere (a test's) joins by Knob.give().
		weapons = [Fists, Strike]
		weapons.append_array(Knob.given())
	for weapon: Script in weapons:
		for key: StringName in Knob.keys_with(weapon, [Knob.ATTACK_SPEED]):
			add.call(key, Tuning.Op.MUL, 1.0 / maxf(tempo, LEAST))
