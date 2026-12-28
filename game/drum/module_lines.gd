## An augment's card line at its level: ModuleDb's words with that level's numbers from the knobs (its texts NUM and
## LEVEL<n> with its row's `numbers` and `extras`, ModuleDef; ModuleLevels: the key's own at 1, `_l2`/`_l3` above; a
## chamber's own passive's are its script's, PassiveEffect). The
## same words at every level, so a rise reads as a change (ui/card_level.gd rise_line). No class_name: preload it (augment_line, card_level).
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")

## The line of an augment's card (§8б.21): ModuleDb's words of `id` (augment_words), with `level`'s numbers (1-3; 0 the words alone); a boss's trophy's words as they are.
static func augment_line(id: StringName, level: int = 0) -> String:
	var words := ModuleDb.augment_words(id)
	if ModuleDb.is_trophy(id) or words.is_empty():
		return words
	return line(id, words, level)


## An augmentation's card (RunOverlay's choice) with its level - ui/card_level.gd's
## keys: the one it brings («ур. N+1» for one `drum` holds), the one held, the ceiling,
## the top, its line at the level it brings and, a rise, at the held one (augment_line
## by level: «было → станет»); none for one that has no levels.
static func card_level(card: Dictionary, drum: Drum, id: StringName) -> void:
	if drum == null or not LEVELS.has_levels(id):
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


## `card` filled as module `id`'s (CardChoiceScreen's form) as a choice of `drum`'s brings it: a new one, or the next
## level of one it holds, «было → станет» (card_level).
static func offered_card(card: Dictionary, drum: Drum, id: StringName) -> void:
	var def := ModuleDb.get_def(id)
	card["id"] = id
	card["kind"] = CardKind.PASSIVE if def != null and def.passive else CardKind.ACTIVE
	card["title"] = def.title if def != null else String(id)
	card["line"] = augment_line(id)
	card["overclocked"] = drum != null and drum.is_overclocked(id)
	card_level(card, drum, id)


## `card` filled as module `id`'s as `drum` holds it: its level held, its line with that level's numbers, no rise in it.
static func held_card(card: Dictionary, drum: Drum, id: StringName) -> void:
	offered_card(card, drum, id)
	if card.has("level"):
		card["level"] = card["level_from"]
		card["line"] = augment_line(id, drum.level_of(id))
		card.erase("line_from")


## `words` (ModuleDb's line of `id`) with `level`'s numbers (`level` 0: the words alone).
static func line(id: StringName, words: String, level: int) -> String:
	var def := ModuleDb.get_def(id)
	if level <= 0 or def == null or def.numbers.is_empty():
		return words
	var out := PackedStringArray([words, _say(def, "NUM", def.numbers, level)])
	for from: int in def.extras:
		if level >= from:
			out.append(_say(def, "LEVEL%d" % from, def.extras[from] as Dictionary, level))
	return Strings.sentences(out)


## `def`'s text `part` with `numbers` (name -> [key, kind(, key2)]) at `level`.
static func _say(def: ModuleDef, part: String, numbers: Dictionary, level: int) -> String:
	var values := {}
	for name: String in numbers:
		values[name] = _number(def.id, numbers[name] as Array, level)
	return Strings.fill(def.text_key(part), values)


## A number of a card as its kind writes it: whole ones whole, metres and seconds by the hundredths (a level's 1.25 s
## must not read 1.3).
static func _number(id: StringName, spec: Array, level: int) -> float:
	var value := value_at(id, spec[0], level)
	match StringName(spec[1]):
		ModuleDef.WHOLE:
			return roundf(value)
		ModuleDef.PERCENT:
			return roundf(value * 100.0)
		ModuleDef.DAMAGE:
			return roundf(value * damage_factor(id, level))
		ModuleDef.PER_SECOND:
			return roundf(value / maxf(value_at(id, spec[2], level), 0.01) * damage_factor(id, level))
	return snappedf(value, 0.01)


## Knob `key` of augment `id` at `level`: its own number (no modifier) at 1, its `_l2`/`_l3` above.
static func value_at(id: StringName, key: StringName, level: int) -> float:
	var own := PassiveEffect.of(id)
	if own != null:
		return LEVELS.value_at(key, level, Tuning.base(key, own.tuning[key]), own.tuning)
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
