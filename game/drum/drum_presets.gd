## The drum presets of the autonomous run 1 (rules §3а): the drum is built up
## step by step, each preset a variant for the playtest, chosen by `drum/preset`
## (the F1 panel). Pure data: which chambers, which fires, what Q and R do.
##
## -1 is the drum as it was before the presets: roulette or revolver by
## `drum/mode` and `drum/peek` (the old session buttons choose it).
class_name DrumPresets
extends RefCounted

const LEGACY := -1
const NONE := 0
const STEP_1 := 1
const STEP_2 := 2
const STEP_3 := 3
## 4А: the revolver of the brief.
const REVOLVER := 4
## 4Б: any of the seven at random.
const RANDOM := 5
const CONCEPT := 6
## Task 10 (rules §8в): the loop - the fists charge the drum, the strong strike
## fires it; with `run/rewards` 1 the drum of the rewards (§8б).
const LOOP := 7
const FIRST := NONE
const LAST := LOOP

## What a chamber of a preset holds besides a module.
const EMPTY := &"empty"
const CURSED := &"cursed"

## What Q does: nothing, a step one chamber on (no cooldown), the revolver's dry click.
const Q_NONE := &""
const Q_STEP := &"step"
const Q_DRY_CLICK := &"dry_click"
## The loop's Q (rules §8в.9): the chamber under the hammer turned past, unfired,
## for a recharge of its own.
const Q_LOOP := &"loop"

const NAMES: Dictionary[int, String] = {
	LEGACY: "как раньше",
	NONE: "Без барабана",
	STEP_1: "Шаг 1",
	STEP_2: "Шаг 2",
	STEP_3: "Шаг 3",
	REVOLVER: "Шаг 4А — наган",
	RANDOM: "Шаг 4Б — случайно",
	CONCEPT: "Концепт целиком",
	LOOP: "Петля",
}

## Q-15: the numbers a preset 1-6 puts on the knobs as it begins; the knobs'
## own defaults (10, 3, 0.6) are the drum as it was (-1). Preset 0 and 1-6 drop
## no modules from elites either.
const NUMBERS: Dictionary[StringName, float] = {
	&"drum/cooldown": 6.0,
	&"drum/spin_cooldown": 1.5,
	&"loot/module_chance": 0.0,
}

## The drum of the rewards (rules §8б.2): the wave in chamber 1, five empty,
## the cursed one (sealed at the start, §8б.3).
const REWARDS_CHAMBERS: Array[StringName] = [&"wave", EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, CURSED]

## Task 33.8 (rules §8ян.7; the author on build task-31d: «…и снижать кд барабана»):
## the loop's recharge `drum/cooldown` × this as each one begins (DrumController._tune)
## - the shot of the strong strike, Q, a jammed misfire; outside the cap of §8б.15,
## as the fists' charge; its Q's own `drum/q_recharge` and the other presets as they are.
const COOLDOWN_SCALE := &"drum/cooldown_scale"
const COOLDOWN_SCALE_DEFAULT := 0.75
const COOLDOWN_SCALE_LEAST := 0.05

const STEP_1_2: Array[StringName] = [&"wave", &"lunge", &"stun"]
const STEP_3_UP: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", CURSED]
const CONCEPT_CHAMBERS: Array[StringName] = [&"wave", &"lunge", EMPTY, &"stun", EMPTY, &"heartburst", CURSED]


## `drum/preset` as a preset number (an unknown one is step 1).
static func of(value: float) -> int:
	var preset := roundi(value)
	return preset if preset >= LEGACY and preset <= LAST else STEP_1


static func title(preset: int) -> String:
	return NAMES.get(preset, "?")


## The chambers in order: a module id, EMPTY or CURSED. Empty for none and the old drum.
static func chambers(preset: int) -> Array[StringName]:
	match preset:
		STEP_1, STEP_2:
			return STEP_1_2.duplicate()
		STEP_3, REVOLVER, RANDOM, LOOP:
			# The loop without the rewards (`run/rewards` 0): step 3's seven.
			return STEP_3_UP.duplicate()
		CONCEPT:
			return CONCEPT_CHAMBERS.duplicate()
	return []


## Any chamber at random (4Б, the concept); otherwise the one under the hammer, in order.
static func is_random(preset: int) -> bool:
	return preset == RANDOM or preset == CONCEPT


static func q_mode(preset: int) -> StringName:
	match preset:
		STEP_2, STEP_3:
			return Q_STEP
		REVOLVER:
			return Q_DRY_CLICK
		LOOP:
			return Q_LOOP
	return Q_NONE


## R spins only in 4А.
static func can_spin(preset: int) -> bool:
	return preset == REVOLVER


## The next chamber is lit on the circle (steps 1-4А, the loop: §8в.7).
static func highlights(preset: int) -> bool:
	return (preset >= STEP_1 and preset <= REVOLVER) or preset == LOOP


## The tax of the strong modules (only the concept).
static func misfires(preset: int) -> bool:
	return preset == CONCEPT


## The rewards of task 8 (rules §8б, `run/rewards`) work with these: the next
## chamber is seen and there are seven chambers; the loop of task 10 too (§8в).
static func takes_rewards(preset: int) -> bool:
	return preset == STEP_3 or preset == REVOLVER or preset == LOOP


## The cursed chamber, and with it psychosis (3-6, the loop).
static func has_cursed(preset: int) -> bool:
	return (preset >= STEP_3 and preset <= CONCEPT) or preset == LOOP


## The loop of task 10 (rules §8в).
static func is_loop(preset: int) -> bool:
	return preset == LOOP


## Task 33.8: the loop's recharge factor, drum/cooldown_scale (never under
## COOLDOWN_SCALE_LEAST).
static func cooldown_scale() -> float:
	return maxf(Tuning.f(COOLDOWN_SCALE, COOLDOWN_SCALE_DEFAULT), COOLDOWN_SCALE_LEAST)


## Puts `preset`'s numbers on the knobs (Q-15): NUMBERS for 1-7, no loot for 0,
## the knobs' defaults back for -1 (the drum as it was). A knob not registered
## yet takes its value when it comes (Tuning keeps it).
static func apply_numbers(preset: int) -> void:
	# Task 33.8: its knob known (F1) from the first run, not only from the first shot.
	cooldown_scale()
	for key: StringName in NUMBERS:
		var value: float = NUMBERS[key]
		if preset == LEGACY:
			if not Tuning.has_key(key):
				continue
			value = Tuning.default_of(key)
		elif preset == NONE and key != &"loot/module_chance":
			continue
		Tuning.set_value(key, value)


## The concept's cursed chamber holds a glitch only after its recharge (§5.5);
## in 3-4Б it fires one always (`drum/cursed_always`).
static func cursed_by_recharge(preset: int) -> bool:
	return preset == CONCEPT
