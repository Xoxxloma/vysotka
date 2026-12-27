## Rules §8у.13: the Brigade's victory opens tier 3's lines - «Выбор из четырёх» (a choice of 4 upgrades)
## sold and acting; §8яяг the run's chamber chosen at the shelter's door.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")


func test_choice_four_four_cards_a_choice() -> bool:
	MetaStore.reach_tier(3)
	check_eq(MetaPerks.state(&"choice_four"), MetaPerks.SHORT if MetaStore.scrap() < MetaPerks.price_of(&"choice_four", 1) else MetaPerks.BUY, "§8у.13 sold from tier 3")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	check_eq(Upgrades.draw({}, rng).size(), 3, "control: three without it")
	MetaStore.set_steps(&"choice_four", 1)
	rng.seed = 5
	check_eq(Upgrades.choice_size(), 4, "bought: four")
	check_eq(Upgrades.draw({}, rng).size(), 4, "§8у.13 a choice of 4, not 3")
	return true


func test_choice_four_locked_before_tier_3() -> bool:
	MetaStore.reach_tier(2)
	check_eq(MetaPerks.state(&"choice_four"), MetaPerks.LOCKED, "locked before tier 3")
	return true


func _director_in_the_shelter() -> RunDirector:
	Tuning.set_value(&"run/basement", 1.0)
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var drum := DrumController.new()
	add_node(drum)
	var director := RunDirector.new()
	add_node(director)
	director.setup(arena, player, waves)
	director.bind_drum(drum)
	director.begin(6161)
	return director


## Rules §8яяг: every run, bought or not, asks for its chamber at the shelter's door.
func test_the_run_s_chamber_chosen_at_the_shelter_s_door() -> bool:
	var director := _director_in_the_shelter()
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.BASEMENT, "control: the shelter")
	check_eq(MetaPerks.steps_acting(&"start_pick"), 0, "control: «Стартовый выбор» not bought")
	var offers: Array[Offer] = []
	director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.MODULE_CHOICE:
			offer.take()
			offers.append(offer))
	director.services.doors.on_door_entered(&"next")
	check(director.state == RunDirector.State.INSTALL and tree.paused, "§8яяг the choice, the game standing still")
	check_eq(offers.size(), 1, "one choice asked")
	if offers.is_empty():
		tree.paused = false
		return true
	check_eq(offers[0].options(), [&"wave", &"lunge", &"harpoon", &"rail", &"chain", &"arson"] as Array[StringName], "§8яяг the six, all open")
	var drum: DrumController = director.ctx.drum
	check(offers[0].choose(&"rail"), "«Гиперболоид» chosen")
	check_eq(drum.drum.module_ids(), [&"rail"] as Array[StringName], "§8яяг the drum is played with it alone")
	check(director.state != RunDirector.State.INSTALL and not tree.paused, "and out of the shelter")
	check(not director.start_pick_due(), "once a run")
	return true


func test_no_chamber_chosen_keeps_the_drum_s_own() -> bool:
	var director := _director_in_the_shelter()
	await physics_frames(3)
	var drum: DrumController = director.ctx.drum
	var before := drum.drum.module_ids()
	director.services.doors.on_door_entered(&"next")
	check(director.services.talks.start_pick_open, "control: the choice")
	director.install_carried(&"", 0)
	check(not director.services.talks.start_pick_open and not tree.paused, "answered past the screen: none chosen")
	check_eq(drum.drum.module_ids(), before, "«Импульс Гарина» kept")
	return true
