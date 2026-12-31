## Extension probe «a new screen»: a stand-in choice screen (an OfferScreen) for offers of its own kind - a row each
## id, the game standing still while it is up; a row answers offer.choose(id), Esc (back) closes the offer with no
## choice. It names no screen, no overlay and no director.
extends OfferScreen

var _offer: Offer
var _frozen_before: bool = false
var _rows: VBoxContainer


func _ready() -> void:
	name = "ProbeScreen"
	visible = false
	_rows = VBoxContainer.new()
	add_child(_rows)


func show_offer(offer: Offer) -> bool:
	if offer.ids.is_empty():
		return false
	if not visible:
		_frozen_before = get_tree().paused
	_offer = offer
	for child in _rows.get_children():
		child.queue_free()
	for at: int in offer.ids.size():
		var row := Button.new()
		row.text = offer.lines[at] if at < offer.lines.size() else String(offer.ids[at])
		row.pressed.connect(choose.bind(offer.ids[at]))
		_rows.add_child(row)
	visible = true
	get_tree().paused = true
	return true


## Row `id` chosen: shut, its offer answered by it. False when shut or no such row.
func choose(id: StringName) -> bool:
	if not visible or _offer == null or not _offer.ids.has(id):
		return false
	var offer := _shut()
	offer.choose(id)
	return true


## Esc: shut with no choice.
func back() -> void:
	if visible:
		_shut().close()


func _shut() -> Offer:
	var offer := _offer
	_offer = null
	visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false
	_shut_hold()
	return offer
