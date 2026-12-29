## One table of the run's cards (rules §8б.13-16, §8яс.10-15; engineering §14 П5): its rows, its knobs and their
## traits, the numbers of the cards' lines and their modifiers. A table is one file under run/cards/ (a style's, the neutral ones, the
## crossings) and one entry of StyleCards' registry; the heirs give their data to _init and answer the hooks, the
## cards' readers (Upgrades, CardLevels, Styles) ask StyleCards, never a table by name.
class_name CardTable
extends RefCounted

# A row: {id, style (Styles.HEAVY... or &"" neutral)}, its words the strings table's (TEXTS);
#   "catalog": n - a card of the first step (offered from upgrade/styles_step 1 on), its place in the catalog's
#   order; "verb": true - its style's verb (open to 2 from the first run, CardLevels.cap); "cap": &"punch" / &"drum" -
#   no level more once it gives its cap's whole (§8б.15, Upgrades.at_cap), &"dash" - not offered for a charge past
#   the hero's most (Hero.dashes_full), with "beyond" - the knob of what it gives besides the charge, a factor (1:
#   nothing at that level); a crossing's "pair" [style, style]; a rung's "rung" true;
#   "no_flight": true - no choice brings it to a run whose chamber flies the hero (ModuleDef.flight);
#   "shelved": true - no choice brings it (rules §8яяд.2); its row and its deed stay, the key gone it is back.
#   "overclocked_only": true - it lives by psychosis over the floor, a breakdown or an overclocked shot: it comes only in a run whose chamber is
#     overclocked (rules §8яяд.3).
#   "says": the hero's numbers it changes (run/hero_numbers.gd), the ones that matter most first: its card says each
#     «now → then» (run/now_then.gd); a card of new behaviour, of no number the hero had, has no key;
#     nor has one whose line gives the hero's own number whole (its «вместо 2,2 м»).
#   "overclocks": true - it overclocks the run's chamber as it is taken.
#   "gives", "takes": the words of a build it makes and fires off (BuildWords, rules §8яяг.17); a card of none has no key.
# Knobs: TUNING at upgrade/power 1, a level's `<knob>_l2`, `<knob>_l3` (Upgrades.leveled); KNOB_TRAITS: a knob the
#   power grows (Knob.CARD_*: the card says the game's number, Upgrades.powered); whole things (charges, blows) none.

## A card's texts in the strings table, UPGRADE_<ID>_<part> (a teacher's perk's too): its TITLE, its LINE with its
## numbers' names in it, its poster's SLOGAN; RISE<n> - its line on the step to level n alone, where arrows in its LINE
## would not say what the level brings.
const TEXTS := &"UPGRADE"
## Before a number's name in RISE<n>: what it was a level lower («{was_every}»).
const WAS := "was_"

var _rows: Array[Dictionary] = []
var _tuning: Dictionary[StringName, float] = {}
var _traits: Dictionary[StringName, StringName] = {}


func _init(rows_of: Array[Dictionary] = [], tuning: Dictionary[StringName, float] = {},
		traits: Dictionary[StringName, StringName] = {}) -> void:
	_rows = rows_of
	_tuning = tuning
	_traits = traits


## The table's rows, in its order.
func rows() -> Array[Dictionary]:
	return _rows


func has_knob(key: StringName) -> bool:
	return _tuning.has(key)


## Knob `key`'s default (upgrade/power 1; has_knob first).
func knob_default(key: StringName) -> float:
	return _tuning.get(key, 0.0)


## Its knobs, the levels' too.
func knob_keys() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_tuning.keys())
	return out


## Knob `key`'s trait (Knob.CARD_*), Knob.NONE none.
func trait_of(key: StringName) -> StringName:
	return _traits.get(key, Knob.NONE)


## True when `taken` (id -> level) holds card `id`.
static func holds(taken: Dictionary, id: StringName) -> bool:
	var level: int = taken.get(id, 0)
	return level > 0


## Card `id`'s line with its knobs read at the levels `at` (id -> level; Upgrades.leveled); `from` - the levels a rise
## goes from, each number that moves «was → now», or the step's own words (RISE<n>); {} no rise.
func line(id: StringName, at: Dictionary, from: Dictionary = {}) -> String:
	var numbers := _numbers(id, at)
	var was := _numbers(id, from) if not from.is_empty() else {}
	var to: int = at.get(id, 0)
	var held: int = from.get(id, 0)
	var step := Strings.key_of(TEXTS, id, "RISE%d" % to)
	if held != to - 1 or not Strings.known(step):
		return Strings.fill(Strings.key_of(TEXTS, id, "LINE"), numbers, was)
	for name: String in was:
		numbers[WAS + name] = was[name]
	return Strings.fill(step, numbers)


## The numbers its line writes a rise of, from the levels `from` to `at` (Strings.rises).
func rises(id: StringName, at: Dictionary, from: Dictionary) -> Array[Vector2]:
	return Strings.rises(_numbers(id, at), _numbers(id, from))


## The numbers in card `id`'s line, name -> number, at the levels `at`; {} - none.
func _numbers(_id: StringName, _at: Dictionary) -> Dictionary:
	return {}


## The modifiers of its cards in `taken` (id -> level, the levels the knobs are read at), each through `add`
## (key, op, value).
func apply(_taken: Dictionary, _add: Callable) -> void:
	pass


## The table's cards that would give `run` nothing now: no choice of it brings them (Styles.held_back).
func held_back(_run: RunState) -> Array[StringName]:
	return []


## What card `id` does to `run` as it is taken (Styles.take, step 2).
func on_take(_run: RunState, _id: StringName) -> void:
	pass


## What card `id` does to `drum` as it is taken: the chamber it overclocked, -1 none.
func on_drum(_id: StringName, _drum: Drum) -> int:
	return -1
