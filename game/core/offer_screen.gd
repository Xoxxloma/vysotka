## A screen of the interface's registry (ui/screens.gd, docs/engineering.md §14 П11): RunOverlay shows on it an Offer
## of its kind, and the screen answers by the offer's own methods (choose, close). While it is up and on the frame it
## shut and the next it holds the input (its ModalHold, §8л.5): what lies under it asks ModalHold.holds(tree); the
## overlay asks its screens is_open().
class_name OfferScreen
extends Control

const MODAL_HOLD := preload("res://core/modal_hold.gd")

var _hold: MODAL_HOLD


func _init() -> void:
	_hold = MODAL_HOLD.new(is_visible)
	add_child(_hold)


## Shows `offer` (its kind this screen's): true - the screen took it and answers it later; false - nothing shown (the
## offer passes by).
func show_offer(_offer: Offer) -> bool:
	return false


func is_open() -> bool:
	return visible


## Its key of going back (Esc, the pad's B) as pressed: it closes, declines its choice or steps back - or nothing, where
## the choice is still to be made. Whatever shuts a window in one action (the bot, the chaos) asks this.
func back() -> void:
	pass


## True when, while it is up, what lies under it (the HUD, the talk's panel, the task's banner) is not seen.
func covers() -> bool:
	return true


## True when, while it is up, the world's words (a pickup's title, a door's sign, a name, the frozen caption) are
## hidden: nothing of the world reads as a part of its choice.
func mutes_world() -> bool:
	return false


## True when its keys' line sits where the HUD's controls hint is: the hint is off while it is up.
func over_hint() -> bool:
	return false


## The screen shut now: its hold keeps the next frame too.
func _shut_hold() -> void:
	_hold.shut()
