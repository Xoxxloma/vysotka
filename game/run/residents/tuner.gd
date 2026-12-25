## The Tuner's deal (§8ш.9): one of the drum's firing chambers, by choice, stuffed with felt - silent till the tier's
## end, the hammer passes it by; the others hit harder as long.
extends ResidentDeal

const DAMAGE := &"module/damage_scale"
const WHEEL := preload("res://drum/drum_wheel.gd")
const LINES := preload("res://drum/module_lines.gd")
const TUNING: Dictionary[StringName, float] = {
	## The damage of the other chambers' modules, the share more.
	&"event/tuner/damage": 0.25,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if _firing().size() < 2:
		return [row(&"opt_1", {}, false, "OPT_1_NONE")]
	return [row(&"opt_1", {"damage": roundi(tuned(&"event/tuner/damage") * 100.0)})]


func take(_choice: StringName, _deal: EventDeal) -> void:
	var cards: Array[Dictionary] = []
	for id in _firing():
		cards.append(_card(id))
	port.choose(cards, _mute)


## Module `id`'s card as it stands in the drum: at the level held, no rise in it.
func _card(id: StringName) -> Dictionary:
	var card := {"id": id, "kind": CardKind.ACTIVE, "title": ModuleDb.get_def(id).title, "line": LINES.augment_line(id)}
	LINES.card_level(card, port.drum.drum, id)
	if card.has("level"):
		var held := port.drum.drum.level_of(id)
		card["level"] = held
		card["level_from"] = held
		card["line"] = LINES.augment_line(id, held)
		card.erase("line_from")
	return card


func _mute(id: StringName) -> void:
	port.drum.drum.muted = id
	port.drum.settle_hammer()
	Events.drum_changed.emit()
	knob(DAMAGE, Tuning.Op.MUL, 1.0 + tuned(&"event/tuner/damage"))
	last_till_tier_end()
	var deal := picked()
	deal.gift = id
	port.told(deal)


func term_over(goes_on: bool) -> void:
	if port.drum != null:
		port.drum.drum.muted = ModuleDb.NONE
		Events.drum_changed.emit()
	super(goes_on)


## The modules that fire, in the order of their chambers.
func _firing() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.drum != null and port.drum.is_enabled():
		for chamber in WHEEL.firing(port.drum.drum):
			out.append(port.drum.drum.module_at(chamber))
	return out
