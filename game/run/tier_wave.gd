## Task 68.2 (the author, 16 December: «была достаточно плотная комната и вот
## после комната где я всех убиваю секунд за 10 ... волны не ощущается»; his
## answer: the fighting rooms grow towards the boss, the breathers are the rest,
## the event and the stairs only, the skirmish an ambush - short and fierce):
## the tier's wave.
## - The ramp: the k-th of the N fighting rooms of the tier as the path stands
##   (the director's _fighting_ordinal) has its waves `tier/ramp_from` +
##   (`tier/ramp_to` - `tier/ramp_from`) * (k - 1) / (N - 1) times larger, the
##   more in creeps' places (TierPlan.waves_of's density); on tier 2 in place of
##   the step of t2/late_density. Both 1: off, the tier as before.
## - The ambush (`tier/ambush` 1): a skirmish is one wave - its two at once, a
##   creep's place `tier/ambush_shooters` shooters and `tier/ambush_heavies`
##   brutes more (tier 1's roles/brute_share on them; tier 2's workers by its
##   mix) - out of the ways in nearest the hero (WaveDef.ambush, the vents' §8а.6),
##   R-105 (the lead, 16 December): of them the `tier/ambush_doors` 2 nearest only
##   (WaveDef.ambush_ways; one way in - that one; 0 - all of them, each in turn).
## - The full elite (`tier/elite_full` 1): an elite room has its third wave in
##   the tier's first half too (§8ж.1 gave it the second half only).
## Not a class (tools/code_rules_classes.txt): the director's TIER_WAVE.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"tier/ramp_from": 1.0,
	&"tier/ramp_to": 1.2,
	&"tier/ambush": 1.0,
	&"tier/ambush_shooters": 1.0,
	&"tier/ambush_heavies": 1.0,
	&"tier/ambush_doors": 2.0,
	&"tier/elite_full": 1.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The ramp is on: either end of it off 1.
static func ramp_on() -> bool:
	return not (is_equal_approx(tuned(&"tier/ramp_from"), 1.0) and is_equal_approx(tuned(&"tier/ramp_to"), 1.0))


## The ramp's factor of fighting room `ordinal` (from 1) of `plan` as it stands.
static func ramp(plan: TierPlan, ordinal: int) -> float:
	var from := tuned(&"tier/ramp_from")
	var total := 0
	if plan != null:
		for room in plan.rooms:
			if TierPlan.FIGHTING.has(room["type"]):
				total += 1
	if ordinal <= 1 or total <= 1:
		return from
	return lerpf(from, tuned(&"tier/ramp_to"), clampf(float(ordinal - 1) / float(total - 1), 0.0, 1.0))


## The waves' density of fighting room `ordinal` of `plan`: the ramp's, or
## `late` (tier 2's step, the director's _late_density) with the ramp off.
static func density(plan: TierPlan, ordinal: int, late: float) -> float:
	return ramp(plan, ordinal) if ramp_on() else late


## A room of `type` is an ambush.
static func is_ambush(type: StringName) -> bool:
	return type == TierPlan.SKIRMISH and tuned(&"tier/ambush") >= 0.5


## R-105: how many of the ways in nearest the hero the ambush comes out of (0: all).
static func ambush_ways() -> int:
	return maxi(roundi(tuned(&"tier/ambush_doors")), 0)


## A room of `type` has its elite's third wave whatever the half.
static func full_elite(type: StringName) -> bool:
	return type == TierPlan.ELITE and tuned(&"tier/elite_full") >= 0.5


## `rows` (TierPlan.waves_of's) as an ambush on tier `tier`: one wave, all of
## them, creeps' places its shooters and brutes (never an elite's); the count as it was.
static func ambush(rows: Array, tier: int) -> Array:
	var wave: Array = []
	for row: Array in rows:
		wave.append_array(row)
	var more := {
		LevelTable.SHOOTER: maxi(roundi(tuned(&"tier/ambush_shooters")), 0),
		LevelTable.BRUTE: maxi(roundi(tuned(&"tier/ambush_heavies")), 0),
	}
	for role: StringName in more:
		for index in range(wave.size() - 1, -1, -1):
			if int(more[role]) <= 0:
				break
			var enemy: Dictionary = wave[index]
			if enemy["role"] == LevelTable.CREEP and not enemy.get("elite", false):
				wave[index] = {"role": role, "elite": false}
				more[role] = int(more[role]) - 1
	return BruteShare.apply([wave], tier)
