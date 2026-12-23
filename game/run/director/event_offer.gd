## A resident's deals (§8ш.2-3) as an offer (docs/engineering.md §14 П11): his name, his rows - an id, a line, open or
## grey (a grey one is not chosen) - and «Уйти» last. Its second step: a card a deal gave (§8ш.3, the queue's), set by
## the run as the deal is chosen and shown till taken. Taken by nobody it closes: his deals stay open in his room.
## No class_name: preload("res://run/director/event_offer.gd").
extends Offer

const KIND := &"event"

## Each id's row open (false: grey, not chosen).
var open: Array[bool] = []
## The card the deal chosen gave (Upgrades.card's), shown after it till taken; empty with none.
var card: Dictionary = {}


## `p_title` his name; `rows` [{id, text, on}] in order (the run's event_rows), «Уйти» added last.
func _init(p_title: String, rows: Array[Dictionary]) -> void:
	super(KIND)
	title = p_title
	for each: Dictionary in rows:
		var id: StringName = each["id"]
		var text: String = each["text"]
		var on: bool = each.get("on", true)
		ids.append(id)
		lines.append(text)
		open.append(on)
	ids.append(ResidentEvents.LEAVE)
	lines.append(Strings.of(ResidentEvents.LEAVE_KEY))
	open.append(true)


## The row `id` chosen; false (nothing said) for a grey row, one not offered or an offer answered already.
func choose(id: StringName) -> bool:
	var at := ids.find(id)
	if at < 0 or not open[at]:
		return false
	return super(id)
