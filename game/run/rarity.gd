## Rules §8яу.25-30 (task 50, slice 2): the upgrades' rarity - three steps, numbers
## only: common ×1, «отлаженная» (rare) ×1.5, «эталонная» (special) ×2 on the card's
## gain (Upgrades.powered: the power ×this for the card's own knobs); the soft
## ladders - defence (role 7) ×1 / ×1.15 / ×1.25, pace (role 2) ×1 / ×1.25 / ×1.5.
## None for the whole things, the sure crits, the shooter's drum pace, the scrap's
## lever, «Модернизация», the rungs, the crossings, the teacher's perks (NONE).
## The chance by the tier (t1 80/17/3 %, t2 60/30/10 %), a step up in a risky room
## (rarity/risk_step), the stash's card (§8с.14, after a boss) at least rare; «Допуск» (the
## teacher's, rarity/blat_step a step) moves that much from common to rare. Gifts
## with no choice («Фора», the queue's) common. The words are the scriptwriter's
## (strings.csv RARITY_1, RARITY_2; the author's names, task 50).
## No class_name: preload("res://run/rarity.gd") (Upgrades.RARITY).
extends RefCounted

const COMMON := 0
const RARE := 1
const SPECIAL := 2
const WORDS: Array[StringName] = [&"", &"RARITY_1", &"RARITY_2"]
const TUNING: Dictionary[StringName, float] = {
	&"upgrade/rarity_rare": 1.5,
	&"upgrade/rarity_special": 2.0,
	&"upgrade/rarity_defence_rare": 1.15,
	&"upgrade/rarity_defence_special": 1.25,
	&"upgrade/rarity_pace_rare": 1.25,
	&"upgrade/rarity_pace_special": 1.5,
	&"rarity/t1_rare": 0.17,
	&"rarity/t1_special": 0.03,
	&"rarity/t2_rare": 0.3,
	&"rarity/t2_special": 0.1,
	&"rarity/risk_step": 1.0,
	&"rarity/blat_step": 0.05,
}
## Role 2 (the pace) and role 7 (the defence): the soft ladders. Task 51: «Тяга»
## (the run's speed) on the pace's too - +15 % / +19 % / +22.5 % at the power 1.5.
const PACE: Array[StringName] = [&"windup", &"reflex", &"n7", &"thrust"]
const DEFENCE: Array[StringName] = [&"damper", &"dodge", &"cover", &"numb"]
## §8яу.26: no rarity (and the dash's two - no gain of theirs grows: §8яо.4-5).
## Task 51 (§8яс.11а): «Торсион», in «Довесок»'s place, has one.
const NONE: Array[StringName] = [
	&"synapse", &"clip", &"request", &"overload", &"opening", &"execute",
	&"tsiatim", &"bolt", &"recuperator", &"scavenger", &"refine", &"chronotrail", &"hard_landing",
]


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## True for an upgrade a rarity may be: not of NONE, no rung, no crossing, no perk.
static func has_rarity(id: StringName) -> bool:
	if NONE.has(id) or TeacherTasks.is_perk(id) or StyleCards.is_rung(id) or StyleCards.crossings().has(id):
		return false
	return Upgrades.ALL.has(id) or StyleCards.has(id)


## The factor of `level` on `id`'s gain (1 common, or for one with no rarity).
static func factor(id: StringName, level: int) -> float:
	if level <= COMMON or not has_rarity(id):
		return 1.0
	var kind := "defence_" if DEFENCE.has(id) else ("pace_" if PACE.has(id) else "")
	return tuned(StringName("upgrade/rarity_%s%s" % [kind, "special" if level >= SPECIAL else "rare"]))


## A card's level drawn by `rng` on tier `tier` (2 and over: tier 2's weights),
## `risky` a step up, never under `at_least`; «Допуск»'s `blat` steps.
static func roll(id: StringName, tier: int, risky: bool, rng: RandomNumberGenerator, blat: int = 0, at_least: int = COMMON) -> int:
	if not has_rarity(id):
		return COMMON
	var rare := tuned(&"rarity/t2_rare" if tier >= 2 else &"rarity/t1_rare") + tuned(&"rarity/blat_step") * maxi(blat, 0)
	var special := tuned(&"rarity/t2_special" if tier >= 2 else &"rarity/t1_special")
	var draw := rng.randf()
	var level := SPECIAL if draw < special else (RARE if draw < special + rare else COMMON)
	if risky:
		level += roundi(tuned(&"rarity/risk_step"))
	return clampi(maxi(level, at_least), COMMON, SPECIAL)


## The player's word of `level` ("" for a common card).
static func word(level: int) -> String:
	return Strings.of(WORDS[level]) if level > COMMON and level < WORDS.size() else ""
