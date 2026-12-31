## The stand-in resident's deal of test_extension_resident: scrap for a boost of the fists till his room is left, and
## the hooks he heard.
extends ResidentDeal

const PRICE := &"event/probe_resident/price"
const TUNING: Dictionary[StringName, float] = {
	PRICE: 7.0,
}

var calls: Array[StringName] = []
## Other rows after his own (test_a_grey_row_...).
var more: Array[Row] = []


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func entered() -> void:
	calls.append(&"entered")


func rows() -> Array[Row]:
	var price := roundi(tuned(PRICE))
	var out: Array[Row] = [row(&"opt_1", {"price": price}, port.run.scrap >= price)]
	out[0].short = not out[0].on
	out.append_array(more)
	return out


func take(choice: StringName, deal: EventDeal) -> void:
	calls.append(choice)
	pay_scrap(roundi(tuned(PRICE)), deal)
	port.after_talk(func() -> void: calls.append(&"talked"))


func left() -> void:
	calls.append(&"left")
