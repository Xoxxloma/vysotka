## «Перестановка» (§8м.3; §8ш.3 the off-shift's free one) as an offer (docs/engineering.md §14 П11): the drum's circle,
## two chambers at a time trade what they hold (trade) as often as the player likes; nothing is chosen, the screen shut
## closes it (the hammer then settles). No class_name: preload("res://run/director/reorder_offer.gd").
extends Offer

const KIND := &"reorder"

## The drum the circle shows.
var drum: Drum
## The run's trade of two chambers (0-based): true when it was done.
var _trade: Callable


func _init(p_drum: Drum, p_trade: Callable) -> void:
	super(KIND)
	drum = p_drum
	_trade = p_trade


## Chambers `a` and `b` (0-based) trade what they hold; false - not done (the offer answered, the run turned it down).
func trade(a: int, b: int) -> bool:
	if answered():
		return false
	var done: bool = _trade.call(a, b)
	return done
