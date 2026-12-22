## Rules §8ят (task 44.4, step 1; the author of his run: «на первом уровне мне
## было вначале очень тяжело»): the soft start of tier 1. Its first
## `tier/soft_rooms` fighting rooms in every run - counted by the fighting rooms
## of the path as it stands (the plan's order, the director's _fighting_ordinal:
## the rest, an event, the stairs not counted) - teach the fists, the dash and
## the drum with no blow that takes a quarter of his health:
## - only skirmishes and fights (TierPlan.allowed: no elite, no horde before the
##   one after them; a fork never turns one into an elite or takes one out);
## - creeps and shooters: the brute's, the jumper's and the kamikaze's places
##   creeps, the wave's count as it was; the healer as it is (roles/healer_from);
## - no decree (TierPlan.decree_places);
## - a fall `tier/soft_fall` (hero/fall_damage's modifier while the room lasts).
## Nothing on the screen says so. 0: off, as before §8ят; tier 2 has none.
## Not a class (tools/code_rules_classes.txt): TierPlan.SOFT_START.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"tier/soft_rooms": 3.0,
	&"tier/soft_fall": 10.0,
}
## The fall's modifier on hero/fall_damage while a soft room lasts.
const SOURCE := &"soft_start"
const FALL := &"hero/fall_damage"
## The roles a soft room has none of: their places creeps.
const HARD: Array[StringName] = [Roles.BRUTE, Roles.JUMPER, Roles.KAMIKAZE]
## §8ят.6: the fighting room of tier 1 whose entry health the run's result keeps.
const WATCHED := 4


static func register() -> void:
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])


## How many of tier 1's fighting rooms are soft (0: none).
static func rooms() -> int:
	return maxi(roundi(Tuning.f(&"tier/soft_rooms", TUNING[&"tier/soft_rooms"])), 0)


## True when fighting room `ordinal` (from 1, the director's _fighting_ordinal)
## of tier `tier` is soft (the run's first tier's: TierDef.base).
static func covers(tier: int, ordinal: int) -> bool:
	return Tiers.def(tier).base and ordinal >= 1 and ordinal <= rooms()


## True when room `index` (from 0) of `plan` is soft: a fighting room of tier 1
## among its first rooms() fighting rooms as the plan stands.
static func covers_index(plan: TierPlan, index: int) -> bool:
	if plan == null or not Tiers.def(plan.number).base or index < 0 or index >= plan.rooms.size():
		return false
	if not Tiers.FIGHTING.has(plan.rooms[index]["type"]):
		return false
	var ordinal := 0
	for at in index + 1:
		if Tiers.FIGHTING.has(plan.rooms[at]["type"]):
			ordinal += 1
	return covers(plan.number, ordinal)


## `rows` (TierPlan.waves_of's lists of {role, elite}) with the brutes, the
## jumpers and the kamikazes creeps - never an elite; the count as it was.
static func creeps_only(rows: Array) -> Array:
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if HARD.has(enemy["role"]) and not enemy.get("elite", false):
				enemy["role"] = Roles.CREEP
	return rows


## A tier room begins (the director's): a soft one's fall on, any other's off;
## tier 1's fighting room WATCHED keeps the health he came in with
## (run.hp_fight4, §8ят.6). True for a soft room.
static func enter(run: RunState, ordinal: int, hp: float) -> bool:
	clear()
	var soft := run != null and covers(run.level, ordinal)
	if soft:
		Tuning.add_modifier(SOURCE, FALL, Tuning.Op.SET, maxf(Tuning.f(&"tier/soft_fall", TUNING[&"tier/soft_fall"]), 0.0))
	if run != null and Tiers.def(run.level).base and ordinal == WATCHED:
		run.hp_fight4 = hp
	return soft


## The soft rooms' fall off (a new run).
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)
