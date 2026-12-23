## Extension probe «a new card» (test_extension_card.gd): the stand-in card's behaviour - its own file that listens
## (Events.player_swung) and asks the run whether it holds the card; no knob of its own, no state of the cards.
extends Node

const TABLE := preload("res://tests/extension/probe_card_table.gd")

## The swings it acted on (the run holding the card).
var acted: int = 0
## () -> RunState: the run whose card it is.
var _run_of: Callable


func setup(run_of: Callable) -> void:
	_run_of = run_of


func _ready() -> void:
	Events.player_swung.connect(_on_swung)


func _on_swung() -> void:
	var run: RunState = _run_of.call() if _run_of.is_valid() else null
	if run != null and run.has_card(TABLE.ID):
		acted += 1
