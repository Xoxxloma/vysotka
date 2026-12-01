## What guards an enemy in the drum's loop (rules §8в.13-14, task 10): the
## brute's armour (BruteArmor) and an elite's shield (EliteShield). Both hold
## only under the loop's preset (`drum/preset` 7, as all of §8в): with the
## defaults the brute and the elites are as they were.
##
## A guard is a node under its enemy (Enemy.add_guard) with guard_hit(hit) ->
## bool, asked by the enemy's Health.pre_hit: it may change the amount; false
## takes the hit whole (no damage, no push). Broken, it says so with
## Events.guard_broken(enemy, ARMOR or SHIELD, cause).
class_name Guards
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## §8в.13: the fists (the punches and the strong strike) on an armoured brute.
	&"brute/armor_fist_scale": 0.25,
	## §8в.14: the share of the elites with a shield in front.
	&"elite/shield_share": 0.5,
	## The arc in front it covers, degrees.
	&"elite/shield_arc_deg": 120.0,
	## An enemy knocked into it this fast breaks it (as the concierge's, §7а.4).
	&"elite/shield_break_speed": 6.0,
}
## The loop's preset (game-developer2's DrumPresets.LOOP).
const LOOP_PRESET := DrumPresets.LOOP
const PRESET_KEY := &"drum/preset"
## Events.guard_broken: which guard, and what broke it.
const ARMOR := &"armor"
const SHIELD := &"shield"
## A shot of the drum touched it (a module's damage, push or stun; the cursed blast).
const CAUSE_SHOT := &"shot"
## Knocked by the hero into a hazard, an edge or a pit (the armour).
const CAUSE_HAZARD := &"hazard"
## A blow of the fists from outside the shield's arc.
const CAUSE_BEHIND := &"behind"
## An enemy knocked into it (the shield).
const CAUSE_KNOCKED := &"knocked"
## The hits of the fists: the punches, the finisher, the strike out of a dash, the strong strike.
const FIST_TAGS: Array[StringName] = [&"", Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG, Strike.TAG]


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The drum's loop is on: §8в's enemies hold.
static func loop_on() -> bool:
	return DrumPresets.is_loop(DrumPresets.of(Tuning.f(PRESET_KEY, DrumController.TUNING[PRESET_KEY])))


## Whether the elite being spawned comes shielded (§8в.14): `elite/shield_share`
## of them, drawn from `rng`; outside the loop never, and `rng` untouched.
static func shield_drawn(rng: RandomNumberGenerator) -> bool:
	if not loop_on() or rng == null:
		return false
	return rng.randf() < tuned(&"elite/shield_share")


## A shot of the drum (game-developer2: KIND_DRUM, and not a passive augment's
## own effect - «Кинетик»'s wave is no shot).
static func is_shot(hit: HitInfo) -> bool:
	return hit.kind == HitInfo.KIND_DRUM and not ModuleDb.is_passive(hit.tag)


## A blow of the fists: a punch, the finisher, the strike out of a dash or the
## strong strike - not the wall's blow, the shaft or a hazard of a push of theirs.
static func is_fist(hit: HitInfo) -> bool:
	return hit.kind == HitInfo.KIND_MELEE and FIST_TAGS.has(hit.tag)
