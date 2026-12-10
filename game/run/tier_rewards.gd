## The rewards of the tier (rules §8а.9, task 6): not in every room, simple, no
## price. After a skirmish scrap or nothing, as often; on the flats a choice
## after a skirmish too; after a fight and the horde a choice of two (of three
## on the stairs); an elite room gives its module only; a rest heals.
## In a choice: never scrap (it is only a skirmish's pay), -psychosis only from
## REWARD psychosis_from on, and nothing past the caps of the run (the drum's
## recharge not under drum_floor(), the fists not over punch_cap(): 4 s and +30 %
## at upgrade/power 1). Two things of a choice are always different.
class_name TierRewards
extends RefCounted

const HEAL := &"heal"
const SCRAP := &"scrap"
const MAX_HP := &"max_hp"
const PUNCH := &"punch"
const PSYCHOSIS := &"psychosis"
const DRUM := &"drum_cooldown"
const CHOICES: Array[StringName] = [HEAL, MAX_HP, PUNCH, PSYCHOSIS, DRUM]
## drum_floor()'s least power to divide by (upgrade/power 0: the floor far past any recharge).
const POWER_LEAST := 0.01
## Rules §8н.13: keys of the strings table.
const TITLES: Dictionary[StringName, StringName] = {
	HEAL: &"REWARD_HEAL",
	SCRAP: &"REWARD_SCRAP",
	MAX_HP: &"REWARD_MAX_HP",
	PUNCH: &"REWARD_PUNCH",
	PSYCHOSIS: &"REWARD_PSYCHOSIS",
	DRUM: &"REWARD_DRUM",
}
const TUNING: Dictionary[StringName, float] = {
	## Rules §8б (task 8): 1 - the upgrades, the augmentations, the scrap of every
	## fighting room and the paths of §8б; 0 - the rewards, the modules and the
	## path hints of §8а as they were. §8б works only with the drum presets 3, 4А
	## and 7 «Петля» (rewards_on, §8в); with the others it is 0 whatever the knob.
	&"run/rewards": 1.0,
	&"reward/heal": 30.0,
	&"reward/scrap": 10.0,
	&"reward/max_hp": 15.0,
	## Shares: +10 % to the fists, -10 % to the drum's recharge.
	&"reward/punch": 0.1,
	&"reward/psychosis": 20.0,
	&"reward/drum_cooldown": 0.1,
	&"reward/module_scrap": 5.0,
	## §8яс.11 («Старьёвщик», neutral.gd): all the scrap the run gets this share more
	## (RunDirector._add_scrap); 0 - none.
	&"reward/scavenger": 0.0,
	## The caps of the run (rules §8а.9) at upgrade/power 1 (§8ян.7: punch_cap(), drum_floor()).
	&"reward/punch_max": 0.3,
	&"reward/drum_cooldown_min": 4.0,
	## -psychosis is offered from this much psychosis on.
	&"reward/psychosis_from": 30.0,
	## Rules §8а.14а: the screen before the climb (1 on), its prices in the meta
	## file's scrap and the health it gives for the run.
	&"meta/shop": 1.0,
	&"meta/module_price": 40.0,
	&"meta/hp_price": 25.0,
	&"meta/hp_bonus": 25.0,
	## Rules §8в.16в: how many of the two a run may buy (each once): 1 as §8а.14а;
	## with 2 the screen stays open after the first while scrap and a purchase are left.
	&"meta/purchases": 1.0,
	## Rules §8а.6: scrap on the stairs, the numbers of the rewards in the vents.
	&"path/stairs_scrap": 1.5,
	&"path/vent_rewards": 0.7,
	## Rules §8б.17: the scrap of a cleared fighting room by its type (no path multiplies it).
	&"reward/scrap_skirmish": 5.0,
	&"reward/scrap_fight": 10.0,
	&"reward/scrap_horde": 15.0,
	&"reward/scrap_elite": 20.0,
	## §8б.17 (task 44.4): each phase of the Trio or the Brigade crossed and its fall.
	&"reward/scrap_boss_phase": 25.0,
}
## Rules §8б.17: the knob of the scrap of each fighting type.
const SCRAP_KEYS: Dictionary[StringName, StringName] = {
	TierPlan.SKIRMISH: &"reward/scrap_skirmish",
	TierPlan.FIGHT: &"reward/scrap_fight",
	TierPlan.HORDE: &"reward/scrap_horde",
	TierPlan.ELITE: &"reward/scrap_elite",
}
## The modifiers of the run's rewards are this source's (Tuning.remove_modifiers at a new run).
const SOURCE := &"tier_rewards"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## True when the rewards of rules §8б hold for a run of the drum preset `preset`
## (DrumPresets): `run/rewards` 1, the tier (`run/structure` 1, R-39) and a
## preset that takes them (DrumPresets.takes_rewards: «Шаг 3», «Наган 4А», «Петля»
## of §8в) - only there the next chamber is seen and there are seven. False: §8а
## as it was (the two levels of §8 have neither).
static func rewards_on(preset: int) -> bool:
	return tuned(&"run/rewards") >= 0.5 and roundi(TierPlan.tuned(&"run/structure")) == 1 \
			and DrumPresets.takes_rewards(preset)


## Rules §8б.17: the scrap of a cleared room of `type`; 0 for a rest and the boss.
static func scrap_for(type: StringName) -> int:
	return maxi(roundi(tuned(SCRAP_KEYS[type])), 0) if SCRAP_KEYS.has(type) else 0


## How many things a choice after a room of `type` on `path` has: 0 for none.
static func choice_size(type: StringName, path: StringName) -> int:
	match type:
		TierPlan.FIGHT, TierPlan.HORDE:
			return 3 if path == TierPlan.STAIRS else 2
		TierPlan.SKIRMISH:
			return 2 if path == TierPlan.FLATS else 0
	return 0


## True when a skirmish off the flats pays scrap (else nothing): as often.
static func skirmish_pays(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < 0.5


## What a choice may offer now: CHOICES less -psychosis under its threshold and
## what is at its cap. `psychosis`: the hero's now; `punch`, `drum_cut`: the
## run's bonuses so far (shares); `drum_cooldown`: the drum's recharge before them, s.
static func candidates(psychosis: float, punch: float, drum_cut: float, drum_cooldown: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for kind in CHOICES:
		if kind == PSYCHOSIS and psychosis < tuned(&"reward/psychosis_from"):
			continue
		if kind == PUNCH and punch >= punch_cap() - 0.0001:
			continue
		if kind == DRUM and drum_cooldown * (1.0 - drum_cut) <= drum_floor() + 0.0001:
			continue
		out.append(kind)
	return out


## `count` different things drawn from `from`.
static func draw(from: Array[StringName], count: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var bag := from.duplicate()
	var out: Array[StringName] = []
	while out.size() < count and not bag.is_empty():
		out.append(bag.pop_at(rng.randi_range(0, bag.size() - 1)))
	return out


## How much `kind` gives on `path`: its knob, scrap x1.5 on the stairs, every
## number x0.7 in the vents (rules §8а.6).
static func amount(kind: StringName, path: StringName) -> float:
	var value := tuned(StringName("reward/" + String(kind)))
	if kind == SCRAP and path == TierPlan.STAIRS:
		value *= tuned(&"path/stairs_scrap")
	if path == TierPlan.VENT:
		value *= tuned(&"path/vent_rewards")
	return value


## The title of a thing of a choice, with its number.
static func title(kind: StringName, value: float) -> String:
	var shown := value * 100.0 if kind == PUNCH or kind == DRUM else value
	return (Strings.of(TITLES[kind]) if TITLES.has(kind) else String(kind) + " %d") % roundi(shown)


## The run's fists after `punch` (a share): +punch, never past punch_cap().
static func punch_after(punch: float, value: float) -> float:
	return minf(punch + value, punch_cap())


## The run's cut of the drum's recharge after `drum_cut` and `value` (shares):
## never under drum_floor() seconds of `drum_cooldown`.
static func drum_cut_after(drum_cut: float, value: float, drum_cooldown: float) -> float:
	var floor_cut := 1.0 - drum_floor() / maxf(drum_cooldown, 0.001)
	return clampf(drum_cut + value, 0.0, maxf(floor_cut, 0.0))


## Rules §8ян.7 (the author, 10 Dec: «поднять потолок урона вместе с силой» - «да»,
## «потолки всем перкам тоже поднять да»): the caps of §8б.15 grow with
## upgrade/power - the fists' share reward/punch_max × the power (+45 % at 1.5),
## the drum's floor reward/drum_cooldown_min ÷ it (2.67 s at 1.5); at power 1 the
## knobs (the catalog's). One measure for all who meet them: «Карепин», «Циатим-46»,
## «Рекуператор», the tier's rewards, «Наладчик в отгуле» (§8ш.6).
## Rules §8яс.10 (step 2, `upgrade/styles_step` 2): no caps - each card's «Раз» is
## its limit; the fists' cap none (INF), the drum's floor none (0).
static func punch_cap() -> float:
	if Styles.step() >= 2:
		return INF
	return maxf(tuned(&"reward/punch_max"), 0.0) * Upgrades.power()


## See punch_cap(); a power of 0 leaves no floor to divide by: POWER_LEAST.
static func drum_floor() -> float:
	if Styles.step() >= 2:
		return 0.0
	return maxf(tuned(&"reward/drum_cooldown_min"), 0.0) / maxf(Upgrades.power(), POWER_LEAST)
