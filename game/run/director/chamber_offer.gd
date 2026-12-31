## The choice of a chamber on the drum's circle as an offer (docs/engineering.md §14 П11): the augmentation chosen on
## its card (§8б.9, §8б.21; the storekeeper's exchange, §8ш.3) or the module bought before the climb (§8б.17) goes into
## one of the chambers `allowed` (put); Esc goes back (close) only where `can_back`. No class_name:
## preload("res://run/director/chamber_offer.gd").
extends Offer

## The chamber chosen (0-based, one of `allowed`); the offer is answered.
signal put(chamber: int)

const KIND := &"chamber"

## The module put in, the drum whose circle is shown, the chambers it may go into now.
var module: StringName
var drum: Drum
var allowed: Array[int] = []
## Esc: back to its cards (the offer closed).
var can_back: bool = false
## What a replaced one brings (the note «… +N»); the storekeeper's exchange (§8ш.3: its own note, nothing for the old).
var scrap: int = 0
var exchange: bool = false
## The card of `module` came flashed (AugmentDraw.flashed).
var module_flashed: bool = false


func _init(p_module: StringName, p_drum: Drum, p_allowed: Array[int], p_can_back: bool, p_scrap: int, p_exchange: bool = false) -> void:
	super(KIND)
	module = p_module
	drum = p_drum
	allowed = p_allowed
	can_back = p_can_back
	scrap = p_scrap
	exchange = p_exchange


## The module into `chamber`; false (nothing said) for a chamber not allowed or an offer answered already.
func put_in(chamber: int) -> bool:
	if answered() or not allowed.has(chamber):
		return false
	_answered = true
	put.emit(chamber)
	return true
