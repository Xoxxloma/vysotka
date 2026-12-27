## The radio ham's deals (§8ш.3): the head tuned - health for psychosis off, with none to take off the
## guards overheard - scrap for the next elite with no shield; a wave caught - health for a passive
## augmentation of the ones the drum has not got.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/radio/tune_hp": 10.0,
	&"event/radio/tune_psychosis": 20.0,
	## The elites to come bare for the guards overheard, and its price in scrap (the snitch's of the same whisper).
	&"event/radio/bare": 1.0,
	&"event/radio/bare_price": 20.0,
	&"event/radio/wave_hp": 20.0,
	&"event/radio/wave_choice": 2.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var tune := row(&"opt_1", {"health": roundi(tuned(&"event/radio/tune_hp")), "psychosis": roundi(tuned(&"event/radio/tune_psychosis"))})
	if not can_relieve():
		tune = scrap_row(&"opt_1", roundi(tuned(&"event/radio/bare_price")), {}, "BARE")
	var free := mini(_fresh().size(), roundi(tuned(&"event/radio/wave_choice")))
	return [tune, row(&"opt_2", {"health": roundi(tuned(&"event/radio/wave_hp")), "choice": free}, free > 0)]


func take(choice: StringName, deal: EventDeal) -> void:
	if choice == &"opt_1" and not can_relieve():
		pay_scrap(roundi(tuned(&"event/radio/bare_price")), deal)
		port.run.bare_elites += roundi(tuned(&"event/radio/bare"))
		return
	if choice == &"opt_1":
		pay_hp(tuned(&"event/radio/tune_hp"), deal)
		psychosis(-tuned(&"event/radio/tune_psychosis"), deal)
		return
	pay_hp(tuned(&"event/radio/wave_hp"), deal)
	port.offer_augments(_new_augments(roundi(tuned(&"event/radio/wave_choice"))), [] as Array[StringName], false)


## The augmentations the drum has not got.
func _fresh() -> Array[StringName]:
	if port.drum == null:
		return []
	return AugmentDraw.fresh(port.drum.drum, Styles.modules_only(port.run))  # §8яс.18: a run of one style.
