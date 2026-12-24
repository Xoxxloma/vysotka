## The rewards of a tier's rooms (rules §8б.17): the scrap of a cleared fighting room by its type and of a boss's
## phase, the scrap of a module or an augmentation put in nowhere, «Старьёвщик»'s share, the caps of §8б.15.
class_name TierRewards
extends RefCounted

const SCRAP := &"scrap"
## drum_floor()'s least power to divide by (upgrade/power 0: the floor far past any recharge).
const POWER_LEAST := 0.01
const TUNING: Dictionary[StringName, float] = {
	## Rules §8б.9: the scrap of a module or an augmentation put in nowhere.
	&"reward/module_scrap": 5.0,
	## §8яс.11 («Старьёвщик», neutral.gd): all the scrap the run gets this share more
	## (RunDirector.add_scrap); 0 - none.
	&"reward/scavenger": 0.0,
	## The caps of the run (rules §8б.15) at upgrade/power 1 (§8ян.7: punch_cap(), drum_floor()).
	&"reward/punch_max": 0.3,
	&"reward/drum_cooldown_min": 4.0,
	## Rules §8б.17: the scrap of a cleared fighting room by its type (no path multiplies it).
	&"reward/scrap_skirmish": 5.0,
	&"reward/scrap_fight": 10.0,
	&"reward/scrap_horde": 15.0,
	&"reward/scrap_elite": 20.0,
	## §8б.17: each phase of the Trio or the Brigade crossed and its fall.
	&"reward/scrap_boss_phase": 25.0,
}
## Rules §8б.17: the knob of the scrap of each fighting type.
const SCRAP_KEYS: Dictionary[StringName, StringName] = {
	Tiers.SKIRMISH: &"reward/scrap_skirmish",
	Tiers.FIGHT: &"reward/scrap_fight",
	Tiers.HORDE: &"reward/scrap_horde",
	Tiers.ELITE: &"reward/scrap_elite",
}
## The modifiers of the run's rewards are this source's (Tuning.remove_modifiers at a new run).
const SOURCE := &"tier_rewards"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## Rules §8б.17: the scrap of a cleared room of `type`; 0 for a rest and the boss.
static func scrap_for(type: StringName) -> int:
	return maxi(roundi(tuned(SCRAP_KEYS[type])), 0) if SCRAP_KEYS.has(type) else 0


## Rules §8ян.7: the caps of §8б.15 grow with upgrade/power - the fists' share
## reward/punch_max × the power, the drum's floor reward/drum_cooldown_min ÷ it; at power 1
## the knobs (the catalog's). One measure for all who meet them: «Карепин», «Циатим-46»,
## «Рекуператор», «Наладчик в отгуле» (§8ш.6).
## Rules §8яс.10 (step 2, `upgrade/styles_step` 2): no caps - each card's «Раз» is
## its limit; the fists' cap none (INF), the drum's floor none (0).
static func punch_cap() -> float:
	if CardMarks.step() >= 2:
		return INF
	return maxf(tuned(&"reward/punch_max"), 0.0) * CardMarks.power()


## See punch_cap(); a power of 0 leaves no floor to divide by: POWER_LEAST.
static func drum_floor() -> float:
	if CardMarks.step() >= 2:
		return 0.0
	return maxf(tuned(&"reward/drum_cooldown_min"), 0.0) / maxf(CardMarks.power(), POWER_LEAST)
