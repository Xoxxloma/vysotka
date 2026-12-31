## A choice of cards as an offer (docs/engineering.md §14 П11): an upgrade's (§8б.13), an augmentation's (§8б.7), a
## boss's trophies (§8щ.1), the storekeeper's exchange (§8ш.3). Its cards are the run's (Upgrades.card's form: "id",
## "kind", "title", "line", "note"...), one id each; the extra answer under them («Перебросить (N)», «В ЛОМ») is one
## id more (`extra`); Esc declines (close) only where `can_leave`. No class_name:
## preload("res://run/director/card_offer.gd").
extends Offer

const KIND := &"cards"
## The extra answers' ids: «Перебросить» (§8л) and «В ЛОМ» (§8б.9) - no card's id begins so.
const REROLL := &"@reroll"
const SCRAP := &"@scrap"

## The cards shown, in order; their ids are the offer's (and the extra's after them).
var cards: Array[Dictionary] = []
## The line under its title ("" none).
var under_title: String = ""
## Cards in a row (0: all of them in one).
var columns: int = 0
## The extra answer's id (&"" none) and its button's words.
var extra: StringName = &""
var extra_text: String = ""
## Esc declines the choice: the offer closed with no card.
var can_leave: bool = false


func _init(p_title: String, p_cards: Array[Dictionary], p_extra: StringName = &"", p_extra_text: String = "", p_can_leave: bool = false) -> void:
	super(KIND)
	title = p_title
	cards = p_cards
	extra = p_extra
	extra_text = p_extra_text
	can_leave = p_can_leave
	for card: Dictionary in cards:
		ids.append(card.get("id", &""))
	if extra != &"":
		ids.append(extra)


## The ids of its cards that come flashed (AugmentDraw.flashed), in their order.
func flashed() -> Array[StringName]:
	return options().filter(func(id: StringName) -> bool: return cards[ids.find(id)].get("flashed", false))


## The cards' ids, the extra answer not among them.
func options() -> Array[StringName]:
	var out := ids.duplicate()
	if extra != &"":
		out.erase(extra)
	return out
