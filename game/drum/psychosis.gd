## Psychosis (rules §8яа, design sections 5-6; §8яу.1: it grows by overclocked shots): the modules' base plus the run's pile,
## never below its floor. A model without nodes or time; every question takes the installed module ids (Drum.module_ids()).
## Its pure functions of a total - the ladder's step (§8яу.36), the level 0-2, the screen's glitch - are what every layer reads.
class_name Psychosis
extends RefCounted

## The top of the scale.
const MAX := 100.0
## A run's peak (the run's end facts, the three's lines after it): under PEAK_LOW low,
## from PEAK_HIGH high, at the breakdown (MAX) a breakdown; between, none.
const PEAK_LOW := 40.0
const PEAK_HIGH := 70.0
## The ladder's steps (§8яу.36): «Шум», «Двоение», «Подмена», «Ложь»; 0 - none.
const NOISE := 1
const DOUBLE := 2
const SWAP := 3
const LIE := 4
const STEP_KEYS: Array[StringName] = [&"psychosis/step_noise", &"psychosis/step_double", &"psychosis/step_swap", &"psychosis/step_lie"]
const LADDER_KEY := &"psychosis/ladder"
const SCREEN_KEY := &"psychosis/screen_glitch"
## Psychosis never above this (the neighbours' tour: short of the breakdown at
## MAX, NeighbourTour.PSYCHOSIS_TOP); MAX in the game. RunDirector's F1Part sets it.
static var ceiling: float = MAX

const DEFAULTS: Dictionary[StringName, float] = {
	## Rules §8яа.1: no base of the modules - psychosis is the shots'.
	&"psychosis/base_normal": 0.0,
	&"psychosis/base_handmade": 0.0,
	&"psychosis/glitch_mid": 40.0,
	&"psychosis/glitch_high": 70.0,
	&"psychosis/start_accumulated": 0.0,
	## Rules §8б.16 (upgrades «Препарат Н-7», «Без тормозов»): what add() puts on the
	## accumulated.
	&"psychosis/gain_scale": 1.0,
	## §8яу.36: 1 the ladder; 0 the two levels of §8в.12 instead.
	&"psychosis/ladder": 1.0,
	&"psychosis/step_noise": 20.0,
	&"psychosis/step_double": 40.0,
	&"psychosis/step_swap": 60.0,
	&"psychosis/step_lie": 80.0,
	## The screen's glitches (§8н.15б, the settings): 1 as the rules say, 0 none, more stronger.
	&"psychosis/screen_glitch": 1.0,
}

## The part of psychosis that the shots and mad modules add and a rest room takes
## down to the floor. Never below 0 and never above MAX minus the base. Change it through
## setup(), add(), relieve() and fit().
var accumulated: float = 0.0
## Rules §8яа.1: the floor - the accumulated part never below it; only up in a run.
var floor_level: float = 0.0
## True while it does not grow (hold): add() puts nothing on; the floor still lifts it.
var _held: bool = false


## Reads every key once so that the debug HUD lists them before they are used.
static func register_tuning() -> void:
	for key in DEFAULTS:
		_t(key)


## The base of a set of installed modules: handmade ones weigh more.
static func base(module_ids: Array[StringName]) -> float:
	var total := 0.0
	for id in module_ids:
		var def := ModuleDb.get_def(id)
		if def == null:
			push_error("unknown module `%s` in the psychosis base" % id)
			continue
		total += _t(&"psychosis/base_handmade") if def.handmade else _t(&"psychosis/base_normal")
	return total


## The ladder is on (`psychosis/ladder`).
static func ladder_on() -> bool:
	return _t(LADDER_KEY) >= 0.5


## The psychosis step `step` (1-4) begins at: its knob, «Порог»'s shift on it.
static func threshold(step: int) -> float:
	return _t(STEP_KEYS[clampi(step, 1, 4) - 1]) + PsychosisLive.threshold_shift()


## The four thresholds (the look's marks on the arc).
static func thresholds() -> Array[float]:
	var out: Array[float] = []
	for step in range(1, 5):
		out.append(threshold(step))
	return out


## The step of psychosis `value` (0-4); 0 with the ladder off.
static func step_of(value: float) -> int:
	if not ladder_on():
		return 0
	var step := 0
	var shift := PsychosisLive.threshold_shift()
	for index in range(1, 5):
		if value >= _t(STEP_KEYS[index - 1]) + shift - 0.001:
			step = index
	return step


## The level (0-2) psychosis `value` is on: the old rules' by 40 and 70
## (`psychosis/glitch_mid`, `glitch_high`), the ladder's by «Двоение» and «Подмена» (§8яу.39).
static func level_of(value: float) -> int:
	var mid := threshold(DOUBLE) if ladder_on() else _t(&"psychosis/glitch_mid")
	var high := threshold(SWAP) if ladder_on() else _t(&"psychosis/glitch_high")
	return 2 if value >= high - 0.001 else (1 if value >= mid - 0.001 else 0)


## A run's psychosis peak in a word, as the save keeps it: "low", "high", "break"; "" between.
static func peak_word(peak: float) -> String:
	if peak >= MAX - 0.001:
		return "break"
	if peak >= PEAK_HIGH:
		return "high"
	if peak < PEAK_LOW:
		return "low"
	return ""


## The screen's glitches' strength (`psychosis/screen_glitch`, never below 0): 0 - off, the still frame instead.
static func screen_glitch() -> float:
	return maxf(_t(SCREEN_KEY), 0.0)


## How much can be accumulated with these modules installed.
static func accumulated_cap(module_ids: Array[StringName]) -> float:
	return maxf(minf(ceiling, MAX) - base(module_ids), 0.0)


## A new run: accumulated psychosis starts from `psychosis/start_accumulated`.
func setup(module_ids: Array[StringName]) -> void:
	# §8яа.1: a new run (a death's too) - the floor 0.
	floor_level = 0.0
	_held = false
	accumulated = clampf(_t(&"psychosis/start_accumulated"), 0.0, accumulated_cap(module_ids))


## Call after the installed modules change: a larger base lowers the cap.
func fit(module_ids: Array[StringName]) -> void:
	accumulated = clampf(accumulated, minf(floor_level, accumulated_cap(module_ids)), accumulated_cap(module_ids))


## Psychosis on the 0..MAX scale: base plus accumulated.
func total(module_ids: Array[StringName]) -> float:
	return minf(base(module_ids) + accumulated, MAX)


## Adds accumulated psychosis up to the cap, `amount` times
## `psychosis/gain_scale` (`scaled` false: `amount` as it is). Returns how much
## was really added (none while held).
func add(amount: float, module_ids: Array[StringName], scaled: bool = true) -> float:
	if _held:
		return 0.0
	var gain := maxf(_t(&"psychosis/gain_scale"), 0.0) if scaled else 1.0
	var before := minf(accumulated, accumulated_cap(module_ids))
	accumulated = clampf(before + maxf(amount, 0.0) * gain, 0.0, accumulated_cap(module_ids))
	return accumulated - before


## Psychosis does not grow while `on` (§8ш.9: the Guest's immersion).
func hold(on: bool) -> void:
	_held = on


## Takes accumulated psychosis away, not below zero. Returns how much was taken.
func relieve(amount: float) -> float:
	var before := accumulated
	accumulated = maxf(accumulated - maxf(amount, 0.0), minf(floor_level, before))
	return before - accumulated


## §8яа.3: the accumulated part down to the floor. Returns how much was taken.
func to_floor() -> float:
	return relieve(accumulated)


## §8яа: the floor raised to `value` (never down; at most MAX), psychosis lifted
## to it if under it. Returns the floor now.
func raise_floor_to(value: float) -> float:
	floor_level = clampf(maxf(floor_level, value), 0.0, MAX)
	accumulated = maxf(accumulated, floor_level)
	return floor_level


static func _t(key: StringName) -> float:
	return Tuning.f(key, DEFAULTS[key])
