## The tier's wave: the fighting rooms grow towards the boss (the ramp), the skirmish is an ambush -
## short and fierce, and an elite room has its third wave in either half; the breathers are the rest,
## the event and the stairs. Not a class: the director's TIER_WAVE.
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


## The ramp's factor of fighting room `ordinal` (from 1) of `plan` as it stands: the k-th of N
## `tier/ramp_from` + (`tier/ramp_to` - `tier/ramp_from`) * (k - 1) / (N - 1), the more in
## creeps' places; on tier 2 in place of t2/late_density's step.
static func ramp(plan: TierPlan, ordinal: int) -> float:
	var from := tuned(&"tier/ramp_from")
	var total := 0
	if plan != null:
		for room in plan.rooms:
			if Tiers.FIGHTING.has(room["type"]):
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
	return type == Tiers.SKIRMISH and tuned(&"tier/ambush") >= 0.5


## How many of the ways in nearest the hero the ambush comes out of (0: all, each in turn).
static func ambush_ways() -> int:
	return maxi(roundi(tuned(&"tier/ambush_doors")), 0)


## A room of `type` has its elite's third wave whatever the half (`tier/elite_full`; §8ж.1
## gives it the second half only).
static func full_elite(type: StringName) -> bool:
	return type == Tiers.ELITE and tuned(&"tier/elite_full") >= 0.5


## `rows` (TierPlan.waves_of's) as an ambush on tier `tier`: one wave, all of
## them, creeps' places its shooters (`tier/ambush_shooters`) and brutes (`tier/ambush_heavies`;
## never an elite's); the count as it was. They come out of the ways in nearest the hero.
static func ambush(rows: Array, tier: int) -> Array:
	var wave: Array = []
	for row: Array in rows:
		wave.append_array(row)
	var more := {
		Roles.SHOOTER: maxi(roundi(tuned(&"tier/ambush_shooters")), 0),
		Roles.BRUTE: maxi(roundi(tuned(&"tier/ambush_heavies")), 0),
	}
	for role: StringName in more:
		for index in range(wave.size() - 1, -1, -1):
			if int(more[role]) <= 0:
				break
			var enemy: Dictionary = wave[index]
			if enemy["role"] == Roles.CREEP and not enemy.get("elite", false):
				wave[index] = {"role": role, "elite": false}
				more[role] = int(more[role]) - 1
	return BruteShare.apply([wave], tier)
