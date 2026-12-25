## The radio ham's deals (§8ш.3): the head tuned - health for psychosis off, with none to take off the
## guards overheard - scrap for the next elite with no shield; a wave caught - health for a passive
## augmentation of the ones the drum has not got.
extends ResidentDeal

## Rules §8яу.5: a choice of augmentations - each card overclocked by the chance.
const OVERCLOCK := preload("res://drum/overclock.gd")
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
	var free := mini(_passives_free().size(), roundi(tuned(&"event/radio/wave_choice")))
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
	var passives := _passives_free()
	var rng := port.augment_rng()
	var ids: Array[StringName] = []
	while ids.size() < roundi(tuned(&"event/radio/wave_choice")) and not passives.is_empty():
		ids.append(passives.pop_at(rng.randi_range(0, passives.size() - 1)))
	var chance := port.overclock_chance()
	var hot: Array[StringName] = []
	if chance > 0.0:
		hot = OVERCLOCK.roll(ids, chance, rng)
	port.offer_augments(ids, hot, false)


## The passive augmentations the drum has not got.
func _passives_free() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.drum == null:
		return out
	var held := port.drum.drum.module_ids()
	var only := Styles.modules_only(port.run)  # §8яс.18: a run of one style.
	for id in ModuleDb.passive_ids():
		if not held.has(id) and id != Augments.NEVEROV_BREAK and (only == &"" or Styles.style_of(id) in [&"", only]):
			out.append(id)
	return out
