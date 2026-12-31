## The Guest's deals (§8ш.9): a chair in the immersion beside his - psychosis does not grow till the tier's end, while the
## drum has something it grows by; or his armour lent as long, for nothing. The immersion's debt is all at once: it
## comes on the stairs after the tier's boss, once their rest is over: no enemy near, and never the breakdown.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/guest/debt": 40.0,
	&"event/guest/armor": 15.0,
}
## The debt stops this far short of the breakdown.
const SHORT_OF_BREAK := 1.0
const ARMOR := &"player/max_armor"

## His immersion is on: the debt is owed.
var _immersed: bool = false


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var out: Array[Row] = []
	if _psychosis_grows():
		out.append(row(&"opt_1", {"debt": roundi(tuned(&"event/guest/debt"))}))
	var lent := row(&"opt_2", {"armor": roundi(tuned(&"event/guest/armor"))})
	if out.is_empty():
		lent.instead = ARMOR_ALONE
	out.append(lent)
	return out


func take(choice: StringName, deal: EventDeal) -> void:
	last_till_tier_end()
	if choice == &"opt_1":
		_immersed = true
		port.drum.psychosis.hold(true)
		return
	knob(ARMOR, Tuning.Op.ADD, tuned(&"event/guest/armor"))
	port.refill_armor()
	deal.armor = tuned(&"event/guest/armor")


## The drum holds what psychosis grows by: an overclocked chamber (its shots, §8яу.4), a flashed taking or «Обратная
## связь» (§8яу.19).
func _psychosis_grows() -> bool:
	if port.drum == null or not port.drum.floor_on():
		return false
	return port.drum.drum.has_overclocked() or port.drum.drum.flashed_total() > 0 or port.drum.drum.module_ids().has(Augments.WHISPER)


func term_over(goes_on: bool) -> void:
	super(goes_on)
	if not _immersed:
		return
	_immersed = false
	port.drum.psychosis.hold(false)
	if not goes_on:
		return
	var deal := EventDeal.new()
	deal.event = def.id
	deal.choice = PAID
	psychosis(minf(tuned(&"event/guest/debt"), maxf(Psychosis.MAX - SHORT_OF_BREAK - port.drum.psychosis_total(), 0.0)), deal)
	Events.caption_requested.emit(words("DEBT", {"psychosis": roundi(deal.psychosis)}), Drum.OUT_GLITCH)
	port.told(deal)
