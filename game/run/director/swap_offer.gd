## «Перемена» (§8л.13: the rest's, the moonshiner's) as an offer (docs/engineering.md §14 П11): the upgrades taken, a
## card each (Upgrades.card with its "count"); the one chosen (choose) is given up for a choice of three, closed - none.
## No class_name: preload("res://run/director/swap_offer.gd").
extends Offer

const KIND := &"swap"

## The cards of the upgrades that may be given up, in the order of `ids`.
var cards: Array[Dictionary] = []


func _init(p_cards: Array[Dictionary]) -> void:
	super(KIND)
	cards = p_cards
	for card: Dictionary in cards:
		var id: StringName = card.get("id", &"")
		ids.append(id)
