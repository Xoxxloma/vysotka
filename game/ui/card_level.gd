## Task 67 (the cards' levels; the lead's items 1-3, 6): what a card's level says on
## the screens - the choice's card, the pause's «Прокачка», the exchange, the drum.
## The contract with the levels' core (game-developer's 67.3а-б): the card's
## dictionary (Upgrades.card, an augmentation's card) carries
##   "level"      - the level shown: the one it brings in a choice, the held one
##                  elsewhere (1..3); none or -1: a card with no levels (a trophy, a
##                  rung, a crossing, a teacher's perk) - nothing drawn;
##   "level_from" - the level held before this card (0: a new card; a choice's
##                  card only);
##   "level_cap"  - this run's ceiling (the opening curve, meta/unlock_stage);
##                  none: the top;
##   "level_top"  - the card's top (3 for every card);
##   "line_from"  - its line at "level_from" (a rise: what it adds, the numbers
##                  «было → станет»).
## Till the core lands an upgrade's old "rarity" (0/1/2) reads as level 1/2/3 and a
## taken one's copies as its level (the critic's transfer: copies and rarity become
## levels, .logs/critic/t67/levels.html §1).
## No class_name: preload("res://ui/card_level.gd").
extends RefCounted

const PIPS := preload("res://ui/level_pips.gd")
const NEW_KEY := &"LEVEL_NEW"
const NEW_AT_KEY := &"LEVEL_NEW_AT"
const UP_KEY := &"LEVEL_UP"
const LOCKED_KEY := &"LEVEL_LOCKED"
const SHORT_KEY := &"LEVEL_SHORT"
const ARROW := " → "
## Drum's ways to say a chamber's module's level (the core's 67.3б; the first found).
const LEVEL_METHODS: Array[StringName] = [&"level_at", &"module_level", &"chamber_level"]
const CAP_METHODS: Array[StringName] = [&"level_cap_at", &"module_level_cap"]
## A number of a card's line: a sign, digits, a decimal comma or point.
const NUMBER := "[+\\-−]?\\d+(?:[.,]\\d+)?"


## The level of `card`: {"level", "from", "cap", "top"}; {} for a card with none.
## `times`: the copies a taken card has (the old runs' «×2»), 0 unknown.
static func info(card: Dictionary, times: int = 0) -> Dictionary:
	var old := not card.has("level")
	var level := _old_level(card, times) if old else int(card["level"])
	if level < 1:
		return {}
	var top := maxi(int(card.get("level_top", PIPS.TOP)), 1)
	level = mini(level, top)
	# A held card (the pause, the exchange's rows): its level held; a choice's card
	# says what it held. The old cards: a taken one held, an offered one new.
	var from := (level if times > 0 else 0) if old else int(card.get("level_from", level))
	from = clampi(from, 0, level)
	var cap := clampi(int(card.get("level_cap", top)), level, top)
	return {"level": level, "from": from, "cap": cap, "top": top}


## The old card's level: its rarity + 1, or its copies (a taken one), whichever is
## higher; 0 for none (an augmentation, a teacher's perk, a card with no rarity).
static func _old_level(card: Dictionary, times: int) -> int:
	if card.get("kind", CardFrame.UPGRADE) != CardFrame.UPGRADE or card.get("teacher", false):
		return 0
	var rarity := int(card.get("rarity", -1))
	if rarity < 0:
		return 0
	return maxi(rarity + 1, times)


## The marks `level_info` draws (LevelPips.Mark each): held, brought, open, locked.
static func marks(level_info: Dictionary) -> Array[int]:
	if level_info.is_empty():
		return []
	return PIPS.marks_of(int(level_info["from"]), int(level_info["level"]), int(level_info["cap"]), int(level_info["top"]))


## The words by the marks: «новая» (a new card at 1), «новая, сразу ур. 2» (a new
## one higher: the exchange's, a risky room's), «ур. 2 → 3» (a rise); «ур. 2» for a
## held card (the pause, the exchange's rows).
static func caption(level_info: Dictionary) -> String:
	if level_info.is_empty():
		return ""
	var level := int(level_info["level"])
	var from := int(level_info["from"])
	if from >= level:
		return _word(SHORT_KEY, "ур. %d") % level
	if from <= 0:
		return _word(NEW_KEY, "новая") if level <= 1 else _word(NEW_AT_KEY, "новая, сразу ур. %d") % level
	return _word(UP_KEY, "ур. %d → %d") % [from, level]


## «ур. 3 откроется позже» when the card reaches this run's ceiling under its top;
## "" otherwise.
static func locked_caption(level_info: Dictionary) -> String:
	if level_info.is_empty():
		return ""
	var cap := int(level_info["cap"])
	if int(level_info["level"]) < cap or cap >= int(level_info["top"]):
		return ""
	return _word(LOCKED_KEY, "ур. %d откроется позже") % (cap + 1)


## A rise's line: `before`'s and `after`'s words the same but for their numbers -
## the numbers that grow written «было → станет» («урон удара +23 → +45%»: the unit
## once, after the new number); `after`
## as it is when the words differ (a card whose rise adds a clause) or there is no
## `before`.
static func rise_line(before: String, after: String) -> String:
	if before.is_empty() or before == after:
		return after
	var number := RegEx.create_from_string(NUMBER)
	var was := number.search_all(before)
	var now := number.search_all(after)
	if was.size() != now.size() or was.is_empty() or number.sub(before, "#", true) != number.sub(after, "#", true):
		return after
	var out := ""
	var last := 0
	for index in now.size():
		var match_now: RegExMatch = now[index]
		out += after.substr(last, match_now.get_start() - last)
		var old_text := (was[index] as RegExMatch).get_string()
		out += match_now.get_string() if old_text == match_now.get_string() else old_text + ARROW + match_now.get_string()
		last = match_now.get_end()
	return out + after.substr(last)


## The line a card shows: a rise's «было → станет» (its "line_from"), else its own.
static func line_of(card: Dictionary) -> String:
	var level_info := info(card)
	var line := str(card.get("line", ""))
	if level_info.is_empty() or int(level_info["from"]) <= 0 or int(level_info["from"]) >= int(level_info["level"]):
		return line
	return rise_line(str(card.get("line_from", "")), line)


## Task 67.3б: the level of the module in `drum`'s `chamber` (1..3), 0 for an empty
## one, a trophy or while the modules' levels are not in (the core's Drum asked by
## the name it gives them).
static func chamber_level(drum: Drum, chamber: int) -> int:
	if drum == null or chamber < 0 or chamber >= drum.chamber_count() or drum.module_at(chamber) == ModuleDb.NONE:
		return 0
	for method: StringName in LEVEL_METHODS:
		if drum.has_method(method):
			return clampi(int(drum.call(method, chamber)), 0, PIPS.TOP)
	return 0


## Task 67: this run's ceiling of the module in `drum`'s `chamber` (the opening
## curve), the top while the core says none.
static func chamber_level_cap(drum: Drum, chamber: int) -> int:
	if drum != null:
		for method: StringName in CAP_METHODS:
			if drum.has_method(method):
				return clampi(int(drum.call(method, chamber)), 1, PIPS.TOP)
	return PIPS.TOP


static func _word(key: StringName, fallback: String) -> String:
	var text := Strings.of(key)
	return fallback if text == String(key) else text
