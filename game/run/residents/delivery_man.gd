## The Delivery Man's deal (§8ш.10): an urgent delivery - the enemies of the next fights run faster, his feet; the fights
## over, the hero runs faster till the run's end. The count and the gain are the run's (RunState): the tier's end takes
## neither.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	## The fights the delivery lasts, a boss's too.
	&"event/delivery_man/rooms": 3.0,
	## The enemies' run in them, a share more; their blows, dashes and pauses as ever.
	&"event/delivery_man/enemy_run": 0.25,
	## The hero's run after them, a share more.
	&"event/delivery_man/run": 0.15,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func _rooms() -> int:
	return maxi(roundi(tuned(&"event/delivery_man/rooms")), 1)


func rows() -> Array[Row]:
	return [row(&"opt_1", {
		"rooms": _rooms(), "enemies": Strings.percent(tuned(&"event/delivery_man/enemy_run")), "run": Strings.percent(tuned(&"event/delivery_man/run")),
	})]


func take(_choice: StringName, _deal: EventDeal) -> void:
	port.run.rush_fights = _rooms()
	port.run.enemy_rush = tuned(&"event/delivery_man/enemy_run")
	port.apply_rewards()


func acting() -> bool:
	return port.run.rush_fights > 0


func fight_cleared() -> void:
	port.run.rush_fights -= 1
	if port.run.rush_fights > 0:
		return
	var gain := tuned(&"event/delivery_man/run")
	port.run.run_speed += gain
	port.apply_rewards()
	port.say_after_room(words("DONE", {"run": Strings.percent(gain)}))
	var deal := EventDeal.new()
	deal.event = def.id
	deal.choice = PAID
	deal.speed = gain
	port.told(deal)


func boss_beaten() -> void:
	fight_cleared()
