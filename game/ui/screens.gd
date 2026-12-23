## The interface's registry of screens (docs/engineering.md §14 П11): an Offer's kind -> the script of the screen that
## shows it (an OfferScreen), one row a screen. RunOverlay makes them as it is made and opens each by its offer.
## No class_name: preload("res://ui/screens.gd").
extends RefCounted

const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const NOTE_OFFER := preload("res://run/director/note_offer.gd")

const TABLE: Dictionary[StringName, String] = {
	CARD_OFFER.KIND: "res://ui/card_choice_screen.gd",
	CHAMBER_OFFER.KIND: "res://ui/chamber_choice_screen.gd",
	REORDER_OFFER.KIND: "res://ui/chamber_reorder_screen.gd",
	EVENT_OFFER.KIND: "res://ui/event_choice_screen.gd",
	ALLY_OFFER.KIND: "res://ui/perk_shop_screen.gd",
	NOTE_OFFER.KIND: "res://ui/note_reader.gd",
}
