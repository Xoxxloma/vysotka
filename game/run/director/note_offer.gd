## A note picked up (§8ч.1) as an offer (docs/engineering.md §14 П11): its window shows it at once and its shutting
## closes the offer (the run marks it read). Nothing to choose. Taken by nobody it closes and the note stays unread.
## No class_name: preload("res://run/director/note_offer.gd").
extends Offer

const KIND := &"note"

## The note's number (Archive's).
var note: int


func _init(p_note: int) -> void:
	super(KIND)
	note = p_note
