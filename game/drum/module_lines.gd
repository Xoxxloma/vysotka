## An augment's card line at its level: ModuleDb's words with that level's numbers from the knobs (its row's
## `numbers` and `extras`, ModuleDef: the number's kind; ModuleLevels: the key's own at 1, `_l2`/`_l3` above). The
## same words at every level, so a rise reads as a change (ui/card_level.gd rise_line). No class_name: preload it (augment_line, card_level).
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")

## The line of an augment's card (§8б.21): ModuleDb's words of `id` (augment_words), in the wheel's mode its
## words, with `level`'s numbers (1-3; 0 the words alone); a boss's trophy's words as they are.
static func augment_line(id: StringName, level: int = 0) -> String:
	var words := ModuleDb.augment_words(id)
	if ModuleDb.is_trophy(id) or words.is_empty():
		return words
	return line(id, words, level)


## An augmentation's card (RunOverlay's choice) with its level - ui/card_level.gd's
## keys: the one it brings («ур. N+1» for one `drum` holds), the one held, the ceiling,
## the top, its line at the level it brings and, a rise, at the held one (augment_line
## by level: «было → станет»); none for a boss's trophy.
static func card_level(card: Dictionary, drum: Drum, id: StringName) -> void:
	if ModuleDb.is_trophy(id) or drum == null:
		return
	var level := LEVELS.offered_level(drum, id)
	var held := drum.level_of(id)
	card["level"] = level
	card["level_from"] = held
	card["level_cap"] = LEVELS.cap(id)
	card["level_top"] = LEVELS.TOP
	card["line"] = augment_line(id, level)
	if held >= 1 and held < level:
		card["line_from"] = augment_line(id, held)


## `words` (ModuleDb's line of `id`) in the wheel's mode (its row's `wheel_text`), and with `level`'s numbers
## (`level` 0: the words alone).
static func line(id: StringName, words: String, level: int) -> String:
	var def := ModuleDb.get_def(id)
	var out: String = def.wheel_text if WHEEL.is_on() and def != null and not def.wheel_text.is_empty() else words
	if level <= 0 or def == null or def.numbers.is_empty():
		return out
	out += " " + _say(id, def.numbers[0], def.numbers[1], level)
	for extra: Array in def.extras:
		if level >= int(extra[0]):
			out += " " + _say(id, extra[1], extra[2], level)
	return out


static func _say(id: StringName, words: String, numbers: Array, level: int) -> String:
	if numbers.is_empty():
		return words
	var values := []
	for spec: Array in numbers:
		values.append(_number(id, spec, level))
	return words % values


static func _number(id: StringName, spec: Array, level: int) -> String:
	var value := value_at(spec[0], level)
	var kind := StringName(spec[1])
	if kind == ModuleDef.WHOLE:
		return str(roundi(value))
	if kind == ModuleDef.PERCENT:
		return "%d%%" % roundi(value * 100.0)
	if kind == ModuleDef.DAMAGE:
		return str(roundi(value * damage_factor(id, level)))
	if kind == ModuleDef.PER_SECOND:
		return str(roundi(value / maxf(value_at(spec[2], level), 0.01) * damage_factor(id, level)))
	# Hundredths kept: a level's 1.25 s must not read 1.3 (Strings.decimal writes «1,25»).
	return Strings.decimal(snappedf(value, 0.01))


## Knob `key` at `level`: its own number (no modifier) at 1, its `_l2`/`_l3` above.
static func value_at(key: StringName, level: int) -> float:
	return LEVELS.value_at(key, level, Tuning.base(key, LEVELS.default_of(key)))


## An active module's damage factor at `level` (ModuleLevels.damage's); a passive one's 1.
static func damage_factor(id: StringName, level: int) -> float:
	if ModuleDb.is_passive(id):
		return 1.0
	match level:
		2:
			return maxf(LEVELS.tuned(&"module/level_damage_l2"), 0.0)
		3:
			return maxf(LEVELS.tuned(&"module/level_damage_l3"), 0.0)
	return 1.0
