## Task 78.2-78.3 (docs/tasks/78_difficulty_length.md; the critic's 78, point 5 - the
## counterweight 67.5 of task 67, «дом помнит больше, чем игрок открыл», never made
## till now; the author: «это точно надо так делать», the trouble is «и в количестве
## врагов в том числе»): the house grows with the stage of the wins (§8яю; task 80.4,
## the author: «дом не должен крепнуть только из за забегов» - CardLevels.house_stage():
## 0-4, the Trio, the Brigade, the Kadrovik, tier 4's boss won; the 10th / 15th / 20th
## run opens the cards' levels, not this; the run's as fixed at the shelter's door, a
## run of one style 2, `meta/unlock_stage` over it). At stage s -
## - every enemy's and every boss's health ×(1 + `stage/hp_step` × s) (the roles'
##   <role>/hp of Tiers.ROLE_SCRIPTS and BOSS_HP);
## - the waves of a fighting room: `wave/count_scale` + `stage/count_step` × s - the
##   cut below 1 as ever (WaveThinning), above 1 more in the creeps' places (the
##   director's _tier_waves reads count_scale(), TierPlan.waves_of's density; not
##   a modifier on the knob: the waves made in code scale their entries by it);
## - the next wave sooner, more of them on the floor at once:
##   `tier/wave_next_share` − `stage/overlap_step` × s (the horde's half as it is).
## Stage 0 is the game as it was. The run's first fighting room is the
## introduction (the author: «хотя бы одна ознакомительная комната должна быть ( но
## не прямо 2-3 врага)»): tier 1's fighting room k of its first `stage/ramp_rooms`
## takes (k − 1) / ramp_rooms of the growth - the first none, the room as it was -
## the rooms after all of it: no jump at the soft start's end nor at a tier's door.
## Tuning modifiers of SOURCE, laid anew as each room begins (enter(), the director's).
## Not a class (tools/code_rules_classes.txt): the director's HOUSE_STAGE.
extends RefCounted

const SOURCE := &"house:stage"
const TUNING: Dictionary[StringName, float] = {
	&"stage/hp_step": 0.1,
	&"stage/count_step": 0.125,
	&"stage/overlap_step": 0.05,
	&"stage/ramp_rooms": 3.0,
}
## The bosses' health (the Trio, the Brigade, the Kadrovik, the chief of «Отдел», the roof's core).
const BOSS_HP: Array[StringName] = [&"boss/hp", &"t2boss/hp", &"kadr/hp", &"chief/hp", &"roof/core_hp"]
const COUNT_KEY := &"wave/count_scale"
const NEXT_KEY := &"tier/wave_next_share"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The stage of the wins the house remembers now (0-4; task 80.4: the wins' alone).
static func stage() -> int:
	return maxi(Upgrades.LEVELS.house_stage(), 0)


## The share of the growth fighting room `ordinal` (from 1; 0 a rest, a boss, the
## stairs) of tier `level` takes: tier 1's first `stage/ramp_rooms` (k − 1) / that, the rest 1.
static func share(level: int, ordinal: int) -> float:
	var rooms := roundi(tuned(&"stage/ramp_rooms"))
	if level != 1 or ordinal <= 0 or rooms <= 0 or ordinal > rooms:
		return 1.0
	return float(ordinal - 1) / float(rooms)


## The health multiplier at stage `at` with `part` of the growth.
static func hp_scale(at: int, part: float = 1.0) -> float:
	return 1.0 + maxf(tuned(&"stage/hp_step"), 0.0) * float(at) * part


## What `wave/count_scale` gains at stage `at` with `part` of the growth.
static func count_gain(at: int, part: float = 1.0) -> float:
	return maxf(tuned(&"stage/count_step"), 0.0) * float(at) * part


## How much sooner the next wave comes (off `tier/wave_next_share`) at stage `at`.
static func overlap_gain(at: int, part: float = 1.0) -> float:
	return maxf(tuned(&"stage/overlap_step"), 0.0) * float(at) * part


## The waves' scale of fighting room `ordinal` of tier `level` now: `wave/count_scale`
## with the stage's gain (the director's _tier_waves: below 1 the cut, above 1 more).
static func count_scale(level: int, ordinal: int) -> float:
	return Tuning.f(COUNT_KEY, WaveDirector.TUNING_DEFAULTS[COUNT_KEY]) + count_gain(stage(), share(level, ordinal))


## The keys of health it grows: the roles' (Tiers.enemy_keys' <role>/hp) and the bosses'.
static func hp_keys() -> Array[StringName]:
	var out: Array[StringName] = []
	for key: StringName in Tiers.enemy_keys():
		if String(key).ends_with("/hp"):
			out.append(key)
	out.append_array(BOSS_HP)
	return out


## A room begins (the director's _start_room): the growth of fighting room
## `ordinal` of tier `level` at the stage now - its modifiers laid anew.
static func enter(level: int, ordinal: int) -> void:
	clear()
	var at := stage()
	if at <= 0:
		return
	var part := share(level, ordinal)
	var hp := hp_scale(at, part)
	if hp > 1.0 + 0.0001:
		for key: StringName in hp_keys():
			Tuning.add_modifier(SOURCE, key, Tuning.Op.MUL, hp)
	var sooner := overlap_gain(at, part)
	if sooner > 0.0001:
		Tuning.add_modifier(SOURCE, NEXT_KEY, Tuning.Op.ADD, -sooner)


## The growth off (a test's cleanup; a room with none).
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)
