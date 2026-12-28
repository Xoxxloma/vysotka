## An augment's card line at its level: ModuleDb's words with that level's numbers from the knobs (its texts NUM and
## LEVEL<n> with its row's `numbers` and `extras`, ModuleDef; ModuleLevels: the key's own at 1, `_l2`/`_l3` above; a
## chamber's own passive's are its script's, PassiveEffect). The
## same words at every level, so a rise reads as a change (ui/card_level.gd rise_line). No class_name: preload it (augment_line, card_level).
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
## Between what a number is and what it comes to.
const ARROW := " → "

## The line of an augment's card (§8б.21): ModuleDb's words of `id` (augment_words), with `level`'s numbers (1-3; 0 the
## words alone) as `drum` would have it (its chamber's metres; null - with nothing else held); a boss's trophy's words
## as they are.
static func augment_line(id: StringName, level: int = 0, drum: Drum = null) -> String:
	var words := ModuleDb.augment_words(id)
	if ModuleDb.is_trophy(id) or words.is_empty():
		return words
	return line(id, words, level, drum)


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
	card["level_cap"] = drum.level_cap
	card["level_top"] = LEVELS.TOP
	card["line"] = augment_line(id, level, drum)
	if held >= 1 and held < level:
		card["line_from"] = augment_line(id, held, drum)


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


## `card` filled as a new module `id`'s as it would stand in `chamber` of `drum`: at that chamber's level (§8яяг.5).
static func placed_card(card: Dictionary, drum: Drum, id: StringName, chamber: int) -> void:
	offered_card(card, drum, id)
	if card.has("level"):
		card["level"] = drum.level_at(chamber)
		card["line"] = augment_line(id, drum.level_at(chamber), drum)


## `card` filled as module `id`'s as `drum` holds it: its level held, its line with that level's numbers, no rise in it.
static func held_card(card: Dictionary, drum: Drum, id: StringName) -> void:
	offered_card(card, drum, id)
	if card.has("level"):
		card["level"] = card["level_from"]
		card["line"] = augment_line(id, drum.level_of(id), drum)
		card.erase("line_from")


## `words` (ModuleDb's line of `id`) with `level`'s numbers (`level` 0: the words alone), in `drum` (augment_line).
static func line(id: StringName, words: String, level: int, drum: Drum = null) -> String:
	var def := ModuleDb.get_def(id)
	if level <= 0 or def == null or def.numbers.is_empty():
		return words
	var out := PackedStringArray([words, _say(def, "NUM", def.numbers, level, drum)])
	for from: int in def.extras:
		if level >= from:
			out.append(_say(def, "LEVEL%d" % from, def.extras[from] as Dictionary, level, drum))
	return Strings.sentences(out)


## `def`'s text `part` with `numbers` (name -> [key, kind(, key2)]) at `level` in `drum`.
static func _say(def: ModuleDef, part: String, numbers: Dictionary, level: int, drum: Drum) -> String:
	var values := {}
	for name: String in numbers:
		var spec: Array = numbers[name]
		values[name] = _metres(def, spec[0], level, drum) if spec[1] == ModuleDef.METRES else _number(def, spec, level, drum)
	return Strings.fill(def.text_key(part), values)


## Knob `key` in metres of the chamber of its own passive `def` with it at `level` in `drum`, by the shot's own count
## (drum/shot_size.gd): «2 → 2,7», one number where the drum has it so already or there is no drum.
static func _metres(def: ModuleDef, key: StringName, level: int, drum: Drum) -> String:
	var size := _sizes(drum, def.chamber)
	PassiveEffect.grow(size, drum, def.chamber, def.id, level)
	var with_it := Strings.decimal(size.tune(key, LEVELS.default_of(key)), 0.01)
	PassiveEffect.grow(size, drum, def.chamber)
	var now := Strings.decimal(size.tune(key, LEVELS.default_of(key)), 0.01)
	return with_it if drum == null or now == with_it else now + ARROW + with_it


## Knob `key` in metres of chamber `id` as its shot has it in `drum`, with «Дальнобой»'s factor at `far`.
static func metres_at(drum: Drum, id: StringName, key: StringName, far: float) -> float:
	var size := _sizes(drum, id)
	size.far = far
	PassiveEffect.grow(size, drum, id)
	return size.tune(key, LEVELS.default_of(key))


## How the metres of a shot of chamber `id` in `drum` grow, its passives' part apart.
static func _sizes(drum: Drum, id: StringName) -> LEVELS.SIZE:
	var overclocked := drum != null and drum.is_overclocked(id)
	return LEVELS.sizes(OVERCLOCK.scale(&"overclock/area", id) if overclocked else 1.0)


## A number of a card as its kind writes it: whole ones whole, metres and seconds by the hundredths (a level's 1.25 s
## must not read 1.3).
static func _number(def: ModuleDef, spec: Array, level: int, drum: Drum) -> float:
	var value := value_at(def.id, spec[0], level)
	match StringName(spec[1]):
		ModuleDef.WHOLE:
			return roundf(value)
		ModuleDef.PERCENT:
			return roundf(value * 100.0)
		ModuleDef.DAMAGE:
			return roundf(value * _damage_factor(def, level, drum))
		ModuleDef.PER_SECOND:
			return roundf(value / maxf(value_at(def.id, spec[2], level), 0.01) * _damage_factor(def, level, drum))
	return snappedf(value, 0.01)


## Knob `key` of augment `id` at `level`: its own number (no modifier) at 1, its `_l2`/`_l3` above.
static func value_at(id: StringName, key: StringName, level: int) -> float:
	var own := PassiveEffect.of(id)
	if own != null:
		# A knob of its own file, or one that holds for all the passives together (PassivePort).
		var table := own.tuning if own.tuning.has(key) else PassivePort.TUNING
		return LEVELS.value_at(key, level, Tuning.base(key, table[key]), table)
	return LEVELS.value_at(key, level, Tuning.base(key, LEVELS.default_of(key)))


## What the damage on `def`'s card is times by: an active module's its own `level`'s (ModuleLevels.damage), a chamber's own
## passive's what its chamber's blows are in `drum` now, a common one's 1.
static func _damage_factor(def: ModuleDef, level: int, drum: Drum) -> float:
	if def.chamber != ModuleDb.NONE:
		var outer := ShooterEffects.damage_scale(def.chamber)
		return LEVELS.strength_now(drum, def.chamber, outer) * outer
	if def.passive:
		return 1.0
	match level:
		2:
			return maxf(LEVELS.tuned(&"module/level_damage_l2"), 0.0)
		3:
			return maxf(LEVELS.tuned(&"module/level_damage_l3"), 0.0)
	return 1.0
