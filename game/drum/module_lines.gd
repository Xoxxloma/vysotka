## An augment's card line at its level: its TEXT with that level's numbers from the knobs in it, its row's `numbers`
## (ModuleDef), then a sentence more for a level's new thing (LEVEL<n>, `extras`). A level's numbers: ModuleLevels - the
## key's own at 1, `_l2`/`_l3` above; a chamber's own passive's are its script's, PassiveEffect. A rise is told in the same
## words, each number that moves «was → now» (Strings.fill). No class_name: preload it (augment_line, card_level).
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")

## The line of an augment's card (§8б.21): the words of `id` with `level`'s numbers (1-3) as `drum` would have it (its
## chamber's strength now; null - with nothing else held). `from` - the level held, where the card tells a rise: only
## there is a level's sentence said whose numbers the text has told already.
static func augment_line(id: StringName, level: int = 1, drum: Drum = null, from: int = 0) -> String:
	var def := ModuleDb.get_def(id)
	if def == null:
		return ""
	var at := maxi(level, 1)
	var out := PackedStringArray([_say(def, "TEXT", def.numbers, at, drum, from)])
	for since: int in def.extras:
		var more := def.extras[since] as Dictionary
		if at >= since and (from > 0 or not _told(def, more)):
			out.append(_say(def, "LEVEL%d" % since, more, at, drum, from if from >= since else 0))
	return Strings.sentences(out)


## `more`, a level's numbers, are all among those of `def`'s text; a sentence of no numbers is never told by it.
static func _told(def: ModuleDef, more: Dictionary) -> bool:
	return not more.is_empty() and more.keys().all(func(name: String) -> bool: return def.numbers.get(name) == more[name])


## The numbers that line writes a rise of, from the level held, `from`, to `level`; none for a new thing.
static func rises(id: StringName, level: int, drum: Drum, from: int) -> Array[Vector2]:
	var def := ModuleDb.get_def(id)
	var none: Array[Vector2] = []
	if def == null or from < 1 or from >= level:
		return none
	return Strings.rises(_numbers(def, def.numbers, level, drum), _numbers(def, def.numbers, from, drum))


## An augmentation's card (RunOverlay's choice) with its level - ui/card_level.gd's
## keys: the one it brings («ур. N+1» for one `drum` holds), the one held, the ceiling,
## the top, its line at the level it brings, a rise told in it («было → станет»); none for one that has no levels.
static func card_level(card: Dictionary, drum: Drum, id: StringName) -> void:
	if drum == null or not LEVELS.has_levels(id):
		return
	var level := LEVELS.offered_level(drum, id)
	var held := drum.level_of(id)
	card["level"] = level
	card["level_from"] = held
	card["level_cap"] = drum.level_cap
	card["level_top"] = LEVELS.TOP
	card["line"] = augment_line(id, level, drum, held)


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


## `def`'s text `part` with `numbers` (name -> [key, kind(, key2)]) at `level` in `drum`, a rise from level `from` in it.
static func _say(def: ModuleDef, part: String, numbers: Dictionary, level: int, drum: Drum, from: int) -> String:
	var was := _numbers(def, numbers, from, drum) if from >= 1 and from < level else {}
	return Strings.fill(def.text_key(part), _numbers(def, numbers, level, drum), was)


static func _numbers(def: ModuleDef, numbers: Dictionary, level: int, drum: Drum) -> Dictionary:
	var out := {}
	for name: String in numbers:
		out[name] = _number(def, numbers[name] as Array, level, drum)
	return out


## A number of a card as its kind writes it: whole ones whole, metres by the tenths, seconds by the hundredths (a
## level's 1.25 s must not read 1.3).
static func _number(def: ModuleDef, spec: Array, level: int, drum: Drum) -> float:
	var value := value_at(def.id, spec[0], level)
	match StringName(spec[1]):
		ModuleDef.WHOLE:
			return roundf(value)
		ModuleDef.PERCENT:
			return roundf(value * 100.0)
		ModuleDef.METRES:
			return snappedf(value, 0.1)
		ModuleDef.DAMAGE:
			return roundf(value * _damage_factor(def, level, drum))
		ModuleDef.BURN:
			return snappedf(value * _damage_factor(def, level, drum), 0.5)
		ModuleDef.PER_SECOND:
			return roundf(value / maxf(value_at(def.id, spec[2], level), 0.01) * _damage_factor(def, level, drum))
	return snappedf(value, 0.01)


## Knob `key` of augment `id` at `level`: its own number (no modifier) at 1, its `_l2`/`_l3` above.
static func value_at(id: StringName, key: StringName, level: int) -> float:
	var own := PassiveEffect.of(id)
	if own != null:
		return LEVELS.value_at(key, level, Tuning.base(key, own.tuning[key]), own.tuning)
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
