## A rest room's choice of two (§8м.3) as an offer (docs/engineering.md §14 П11): with «Перемена» (§8л.13) and
## «Перестановка» both open, which of them; the one chosen is offered next, closed - none.
## No class_name: preload("res://run/director/rest_offer.gd").
extends Offer

const KIND := &"rest"
const SWAP := &"swap"
const REORDER := &"reorder"


func _init() -> void:
	super(KIND)
	ids = [SWAP, REORDER] as Array[StringName]
