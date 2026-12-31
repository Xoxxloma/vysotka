## Which cards of a choice of the drum come flashed (AugmentDraw.flashed): each with `aug/flash_chance`, one of them
## always clean, a boss's trophy and what is given with no choice never; the cards themselves are the seed's as ever, the
## same choice shown again is the same. Taken, a flashed card is one flashed taking more in the drum, a new one or a
## level; the run's record has it. Every way a choice is offered: a container, the residents' deals.
extends "res://tests/resident_case.gd"

const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const SOURCE := &"test_flash_draw"
const CHOICES := 1000
## So many choices one after another have a flashed card and a clean one of each kind among them.
const TURNS := 60
const SEED := 138200

var _circle: CHAMBER_OFFER


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	_circle = null
	super()


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _start(id: StringName = &"chip_keeper") -> void:
	await _meet(id, SEED)
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer is CHAMBER_OFFER:
			_circle = offer as CHAMBER_OFFER)


## A container opened in the cleared room; its cards in `_offer`.
func _open_container(trophy: bool = false) -> void:
	_director.set_state(RunDirector.State.CLEARED)
	var pickup := AugmentPickup.new()
	pickup.trophy = trophy
	pickup.apart = true
	add_node(pickup)
	_director.services.rewards.add_augment_pickup(pickup)
	_director.services.rewards.on_augment_pickup_taken(pickup)


## Containers opened one after another, each left for scrap, till one has a card that is flashed or not (`flashed`) and
## a level of a held one or a new one (`rise`); that card, its choice open.
func _find(flashed: bool, rise: bool) -> StringName:
	for turn in TURNS:
		_open_container()
		for id in _offer.options():
			if _offer.flashed().has(id) == flashed and _director.services.rewards.is_raise(id) == rise:
				return id
		check(_offer.choose(CARD_OFFER.SCRAP), "control: left for scrap")
	check(false, "control: such a card in %d choices" % TURNS)
	return ModuleDb.NONE


## The last choice of an augmentation in the run's record.
func _record() -> Dictionary:
	var out := {}
	for item: Dictionary in _scene.run_log.tier_snapshot()["choices"]:
		if item["kind"] == "augment":
			out = item
	return out


func _one() -> float:
	return PsychosisLoop.tuned(&"psychosis/flash_shot")


func test_a_card_in_two_is_flashed_and_one_is_always_clean() -> bool:
	var chance: float = AugmentDraw.TUNING[&"aug/flash_chance"]
	var drum := Drum.new()
	drum.setup_augments(&"rail", ModuleDb.own_passives(&"rail").slice(0, 3))
	drum.open_levels(Tiers.def(_tier()).drum_level)
	for count: int in [2, 3]:
		var found := 0
		var places := PackedInt32Array()
		places.resize(count)
		for seed_value in CHOICES:
			var ids := AugmentDraw.offer(drum, _rng(seed_value), count)
			var flashed := AugmentDraw.flashed(ids, _rng(seed_value + CHOICES))
			check(flashed.size() < count and flashed.all(ids.has), "seed %d: a clean one in %s" % [seed_value, ids])
			found += flashed.size()
			for id in flashed:
				places[ids.find(id)] += 1
		# All of them flashed gives one back.
		var share := (chance * count - pow(chance, count)) / count
		check_near(float(found) / (CHOICES * count), share, "of %d cards flashed" % count, 0.03)
		for place in count:
			check_near(float(places[place]) / CHOICES, share, "card %d of %d as often as another" % [place + 1, count], 0.05)
	for seed_value in CHOICES:
		var alone := AugmentDraw.flashed(ModuleDb.own_passives(&"rail").slice(0, 1), _rng(seed_value))
		check(alone.is_empty(), "a single card is clean")
		check(AugmentDraw.flashed(ModuleDb.all_trophies(), _rng(seed_value)).is_empty(), "a boss's trophies are clean")
	return true


## Every choice of the run on SEED with the chance as `chance` (-1: the game's): [its cards, the flashed of them] each.
func _run_of_choices(chance: float) -> Array:
	if chance >= 0.0:
		Tuning.add_modifier(SOURCE, &"aug/flash_chance", Tuning.Op.SET, chance)
	await _start()
	var out := []
	for turn in 12:
		_open_container()
		out.append([_offer.options(), _offer.flashed()])
		check(_offer.choose(CARD_OFFER.SCRAP), "control: left for scrap")
	Tuning.remove_modifiers(SOURCE)
	tree.paused = false
	_scene.get_parent().remove_child(_scene)
	_scene.free()
	return out


func test_the_cards_are_the_seeds_as_without_it() -> bool:
	var clean: Array = await _run_of_choices(0.0)
	var flashed: Array = await _run_of_choices(-1.0)
	var again: Array = await _run_of_choices(-1.0)
	var cards := func(choice: Array) -> Array: return choice[0]
	check(clean.all(func(choice: Array) -> bool: return (choice[1] as Array).is_empty()), "control: none flashed with no chance")
	check(flashed.any(func(choice: Array) -> bool: return not (choice[1] as Array).is_empty()), "control: some flashed")
	check_eq(flashed.map(cards), clean.map(cards), "the same cards in the same order")
	check_eq(again, flashed, "the same flashed of them on the same seed")
	return true


func test_a_flashed_card_taken_has_its_price_a_clean_one_none() -> bool:
	await _start()
	var drum := _drum().drum
	var clean := _find(false, false)
	check(_offer.choose(clean) and _circle.put_in(0), "control: a clean one taken")
	check_eq([drum.module_at(0), drum.flashed_total()], [clean, 0], "a clean one costs nothing")
	check_eq(_record()["taken_flashed"], false, "the record: clean")
	var first := _find(true, false)
	var shown := _offer.flashed()
	check(_offer.cards.all(func(card: Dictionary) -> bool: return card.get("flashed", false) == shown.has(card["id"])), "each flashed card says so")
	check(_offer.choose(first) and _circle.module_flashed, "the circle knows it is flashed")
	_circle.close()
	check_eq(_offer.flashed(), shown, "back from the circle: the same flashed")
	check(_offer.choose(first) and _circle.put_in(1), "control: it is taken")
	check_eq([drum.flashed_of(first), drum.flashed_total()], [1, 1], "one flashed taking")
	check_near(_drum().flash_price(), _one(), "its price a shot")
	var item := _record()
	check_eq([item["taken"], item["flashed"], item["taken_flashed"]], [String(first), shown.map(func(id: StringName) -> String: return String(id)), true], "the record: the flashed on offer, the taken one of them")
	check(_offer.choose(_find(false, true)), "control: a clean level taken")
	check_eq(drum.flashed_total(), 1, "a clean level costs nothing")
	var raised := _find(true, true)
	var before := drum.flashed_of(raised)
	check(_offer.choose(raised), "control: a flashed level taken")
	check_eq([drum.flashed_of(raised), drum.flashed_total()], [before + 1, 2], "a flashed level is one more")
	check_near(_drum().flash_price(), _one() * 2.0, "both prices a shot")
	return true


func test_what_comes_with_no_choice_and_the_trophies_are_clean() -> bool:
	Tuning.add_modifier(SOURCE, &"run/start_augments", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"aug/flash_chance", Tuning.Op.SET, 1.0)
	await _start()
	var drum := _drum().drum
	check_eq(drum.module_ids().size(), 4, "control: three given beside the run's chamber")
	_open_container(true)
	check(_offer.options().size() > 1 and _offer.options().all(ModuleDb.is_trophy), "control: a boss's trophies")
	check(_offer.flashed().is_empty(), "none of them flashed")
	check(_offer.choose(_offer.options()[0]), "control: one taken")
	check_eq(drum.flashed_total(), 0, "nothing in the drum is flashed")
	return true


## The radio's wave and the storekeeper's exchange: a choice of new ones as a container's.
func test_the_deals_choices_come_flashed() -> bool:
	Tuning.add_modifier(SOURCE, &"aug/flash_chance", Tuning.Op.SET, 1.0)
	await _start(&"radio")
	check(_director.services.events.choose_event(&"opt_2"), "control: the radio's wave")
	check_eq(_offer.flashed().size(), _offer.options().size() - 1, "the wave's: all but one")
	var wave := _offer.flashed()[0]
	check(_offer.choose(wave) and _circle.put_in(0), "control: taken")
	check_eq(_drum().drum.flashed_of(wave), 1, "the wave's flashed one")
	await _enter_his_room(ResidentEvents.STOREKEEPER)
	_take()
	check_eq(_offer.flashed().size(), _offer.options().size() - 1, "the exchange's: all but one")
	var other := _offer.flashed()[0]
	check(_offer.choose(other) and _circle.put_in(0), "control: exchanged")
	check_eq([_drum().drum.flashed_of(other), _drum().drum.flashed_total()], [1, 1], "the old one's price gone, the new one's come")
	return true


## The Accountant: the module given up is chosen as it stands, the level for it comes flashed or clean.
func test_the_accountants_level_comes_flashed() -> bool:
	await _start()
	var own := ModuleDb.own_passives(_drum().drum.own_chamber())
	for place in Drum.CHAMBERS:
		_drum().install(place, own[place])
	_take()
	check(_offer.flashed().is_empty(), "the ones to give up are as they stand")
	check(_offer.choose(own[0]), "control: one given")
	var flashed := _offer.flashed()
	check(not flashed.is_empty() and flashed.size() < _offer.options().size(), "some of the levels flashed: %s" % [flashed])
	var deal := _pick(flashed[0])
	check_eq([_drum().drum.level_of(flashed[0]), _drum().drum.flashed_of(flashed[0]), _drum().drum.flashed_total()], [2, 1, 1], "a flashed level")
	check_eq(deal.flashed, flashed, "told")
	var events: Array = _scene.run_log.snapshot()["events"]
	check(events.any(func(event: Dictionary) -> bool: return event.get("gift", "") == String(flashed[0]) and event.get("taken_flashed", false)), "in the run's record")
	return true
