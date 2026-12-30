## Which resident an event room draws (rules §8яяг.10): one with no deal to take as the drum stands now never comes; the
## tier always has another.
extends "res://tests/resident_case.gd"

const DRAWS := 200


func _tier() -> int:
	return 2


## The events of DRAWS rooms on `tier`, each by a seed of its own: how many times each came. Each one drawn has a deal
## to take.
func _draws(tier: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var events := _director.services.events
	_director.run.level = tier
	for run_seed in DRAWS:
		_director.run.run_seed = run_seed
		events.event_room()
		check(events.event_id != &"", "tier %d, seed %d: someone is always there" % [tier, run_seed])
		if events.event_id == &"":
			continue
		out[events.event_id] = out.get(events.event_id, 0) + 1
		check(events.event_rows().any(func(row: Dictionary) -> bool: return row["on"]), "tier %d, seed %d: %s has a deal to take" % [tier, run_seed, events.event_id])
	return out


func test_the_chamber_alone_draws_no_one_without_a_deal() -> bool:
	await _meet(&"foreman", 118400)
	check_eq(_drum().drum.module_ids().size(), 1, "control: the run's chamber alone in the drum")
	for tier in range(1, Tiers.MOST + 1):
		var came := _draws(tier)
		check(came.size() >= 3, "tier %d: more than one or two to meet: %s" % [tier, came])
		check(not came.has(&"storekeeper") and not came.has(&"chip_keeper"), "tier %d: nothing to give - neither of the two who take: %s" % [tier, came])
	return true


func test_a_passive_in_the_drum_brings_them_back() -> bool:
	await _meet(&"foreman", 118400)
	_drum().install(1, ModuleDb.own_passives(_drum().drum.own_chamber())[0])
	check_eq(_drum().drum.module_ids().size(), 2, "control: the chamber and its own passive in the drum")
	check(_draws(2).has(&"storekeeper"), "tier 2: the Storekeeper again")
	check(_draws(3).has(&"chip_keeper"), "tier 3: the Accountant again")
	return true


## Nothing left to give once he stands there: his talk and his grey row as they were (§8ш.11).
func test_given_away_by_his_room_he_stays() -> bool:
	await _meet(&"storekeeper", 118400)
	check(_director.resident() != null and not _open(), "he stands in it, his one row grey")
	check(_director.services.events.choose_event(ResidentEvents.LEAVE), "and is left")
	return true
