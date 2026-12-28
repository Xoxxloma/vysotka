## The number of a hero's card for the chamber of this run (rules §8яяг.27): what its shot does now and what it will with
## the card, «Керогаз: лужа 2 → 2,3 м». The knobs the card lays say which numbers it has, no card is known here by name;
## each number is the shot's own count with the knob as the card would lay it (Tuning.value_if), its caps in it. No
## class_name: preload("res://run/shot_card.gd").
extends RefCounted

const LINES := preload("res://drum/module_lines.gd")
const RECHARGE := preload("res://drum/recharge.gd")
const DAMAGE_TEXT := &"SHOT_CARD_DAMAGE"
const SIZE_TEXT := &"SHOT_CARD_SIZE"
const RECHARGE_TEXT := &"SHOT_CARD_RECHARGE"
## Round a number the card does not move, its cap reached.
const CAP_TEXT := &"SHOT_CARD_CAP"
## The part of the text of a card that brings a blow or a shot of its own (CardTable's "blow_share", "repeats_at").
const OWN_TEXT := "SHOT"
## What a chamber's metres are of (ModuleDef.size).
const SIZE_PART := "SIZE"

var _drum: Drum
var _chamber: ModuleDef
var _id: StringName
## The run holds the card already: it comes a level up.
var _held: bool
## The modifiers of the run's cards as they are, with the card as it comes, the card's own: key -> [{op, value}].
var _now: Dictionary
var _then: Dictionary
var _own: Dictionary


## The lines of card `id` of a choice of `run` for the chamber in `drum`, one under another; "" for a card that leaves the
## shot alone and with no chamber.
static func lines(id: StringName, run: RunState, drum: Drum) -> String:
	var chamber := ModuleEffects.striker(drum) if drum != null else null
	if run == null or chamber == null or not StyleCards.has(id):
		return ""
	return "\n".join(new(run, drum, chamber, id)._lines())


func _init(run: RunState, drum: Drum, chamber: ModuleDef, id: StringName) -> void:
	_drum = drum
	_chamber = chamber
	_id = id
	_held = run.card_level(id) >= 1
	var with_it := run.upgrades.duplicate()
	with_it[id] = Upgrades.offered_level(run, id)
	_now = _laid(run.upgrades)
	_then = _laid(with_it)
	_own = _laid({id: with_it[id]})


static func _laid(taken: Dictionary) -> Dictionary:
	var out := {}
	StyleCards.apply(taken, func(key: StringName, op: Tuning.Op, value: float) -> void:
		(out.get_or_add(key, []) as Array).append({"op": op, "value": value}))
	return out


func _lines() -> PackedStringArray:
	var out := PackedStringArray()
	if _own.has(ShooterEffects.DAMAGE_KEY):
		out.append(_line(DAMAGE_TEXT, ShooterEffects.DAMAGE_KEY, 1.0, _blow))
	if _own.has(ShooterEffects.REACH_KEY) and _chamber.size != &"":
		out.append(_line(SIZE_TEXT, ShooterEffects.REACH_KEY, 0.01, _metres))
	if _own.has(DrumController.CARDS_SHARE):
		out.append(_line(RECHARGE_TEXT, DrumController.CARDS_SHARE, 0.01, _recharge))
	var row := StyleCards.row(_id)
	var outer := _knob(ShooterEffects.DAMAGE_KEY, _then)
	var blow_share: StringName = row.get("blow_share", &"")
	if blow_share != &"":
		out.append(_own_line(blow_share, func(share: float) -> float: return _blow(outer) * share))
	var repeats_at: StringName = row.get("repeats_at", &"")
	if repeats_at != &"":
		out.append(_own_line(repeats_at, func(share: float) -> float: return _blow(outer, share)))
	return out


## The line of a blow of the card's own, by knob `key` of it: what it was is said of a held card alone.
func _own_line(key: StringName, count: Callable) -> String:
	return _line(Strings.key_of(CardTable.TEXTS, _id, OWN_TEXT), key, 1.0, count, _held)


## Text `text` with the number `count` (knob's value -> number) makes of knob `key`, to the `step`: «now → then», the now
## only when it `was`; at a cap - said so.
func _line(text: StringName, key: StringName, step: float, count: Callable, was: bool = true) -> String:
	var from := _knob(key, _now)
	var to := _knob(key, _then)
	var now: float = count.call(from)
	var then: float = count.call(to)
	var said := Strings.decimal(then, step)
	var before := Strings.decimal(now, step)
	var line := Strings.fill(text, {"chamber": _chamber.short, "what": Strings.word(_chamber.text_key(SIZE_PART)),
		"n": before + LINES.ARROW + said if was and before != said else said})
	var capped := was and is_equal_approx(now, then) and not is_equal_approx(from, to)
	return Strings.fill(CAP_TEXT, {"line": line}) if capped else line


## Knob `key` with the run's cards laying `laid`, the modifiers of others on it as they are.
func _knob(key: StringName, laid: Dictionary) -> float:
	var modifiers: Array = laid.get(key, [])
	return Tuning.value_if(key, Upgrades.default_of(key), Upgrades.SOURCE, modifiers)


func _blow(outer: float, by: float = 1.0) -> float:
	return ModuleEffects.blow_in(_drum, _chamber, maxf(outer, 0.0), by)


func _recharge(cards: float) -> float:
	return RECHARGE.of_shot(maxf(cards, 0.0), DrumController.SETUP_MODULES.has(_chamber.id), DrumController.TUNING)


func _metres(far: float) -> float:
	return LINES.metres_at(_drum, _chamber.id, _chamber.size, maxf(far, 0.0))
