## The Guest's deal (§8ш.9): a chair in the immersion beside his - psychosis does not grow till the tier's end; then all
## of it at once. It comes on the stairs after the tier's boss, once their rest is over: no enemy near, and never the
## breakdown.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/guest/debt": 40.0,
}
## The debt stops this far short of the breakdown.
const SHORT_OF_BREAK := 1.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"debt": roundi(tuned(&"event/guest/debt"))}, port.drum != null and port.drum.floor_on())]


func take(_choice: StringName, _deal: EventDeal) -> void:
	port.drum.psychosis.hold(true)
	last_till_tier_end()


func term_over(goes_on: bool) -> void:
	super(goes_on)
	if port.drum == null:
		return
	port.drum.psychosis.hold(false)
	if not goes_on:
		return
	var deal := EventDeal.new()
	deal.event = def.id
	deal.choice = PAID
	psychosis(minf(tuned(&"event/guest/debt"), maxf(Psychosis.MAX - SHORT_OF_BREAK - port.drum.psychosis_total(), 0.0)), deal)
	Events.caption_requested.emit(words("DEBT", {"psychosis": roundi(deal.psychosis)}), Drum.OUT_GLITCH)
	port.told(deal)
