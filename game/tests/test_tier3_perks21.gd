## Rules §8у.13: the Brigade's victory opens tier 3's lines - «Выбор из четырёх» (a choice of 4 upgrades)
## sold and acting; «Стартовый выбор» (the starting chamber the player's pick of the run's pool).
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


func test_start_pick_the_starting_chamber_the_player_s_of_the_pool() -> bool:
	MetaStore.reach_tier(3)
	MetaStore.set_steps(&"start_pick", 1)
	var director := _director_in_the_shelter()
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.BASEMENT, "control: the shelter")
	var offered: Array = []
	director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.MODULE_CHOICE:
			offered.append(offer.options()))
	check(director.start_pick_due(), "§8у.13 «Стартовый выбор» bought: due")
	director.services.doors.on_door_entered(&"next")
	check(director.services.talks.start_pick_open and director.state == RunDirector.State.INSTALL, "§8у.13 at the shelter's door: the choice")
	check(not offered.is_empty(), "the module choice screen asked")
	if offered.is_empty():
		return true
	var pool: Array = offered[0]
	check_eq(pool[0], RunDirector.Services.TalksPart.IMPULSE, "«Импульс Гарина» in it, first")
	for id: StringName in pool:
		var def := ModuleDb.get_def(id)
		check(def != null and not def.passive, "§8у.13 actives only: %s" % id)
	var other: StringName = pool[1] if pool.size() > 1 else &""
	check(other != &"", "control: another module to pick")
	var chamber: int = director.services.talks.impulse_chamber()
	director.install_carried(other, 0)
	check(not director.services.talks.start_pick_open, "chosen")
	var drum: DrumController = director.ctx.drum
	check_eq(drum.drum.module_at(chamber), other, "§8у.13 the starting chamber the player's pick in place of «Импульс»")
	check(director.state != RunDirector.State.INSTALL, "and out of the shelter")
	check(not director.start_pick_due(), "once a run")
	return true


func test_start_pick_scrap_or_esc_keeps_impulse() -> bool:
	MetaStore.reach_tier(3)
	MetaStore.set_steps(&"start_pick", 1)
	var director := _director_in_the_shelter()
	await physics_frames(3)
	var drum: DrumController = director.ctx.drum
	var before := drum.drum.module_ids()
	director.services.doors.on_door_entered(&"next")
	check(director.services.talks.start_pick_open, "control: the choice")
	director.services.purchases.scrap_carried()
	check(not director.services.talks.start_pick_open, "§8у.13 Esc / scrap: none chosen")
	check_eq(drum.drum.module_ids(), before, "«Импульс Гарина» kept")
	return true


func test_no_start_pick_without_the_perk() -> bool:
	var director := _director_in_the_shelter()
	await physics_frames(3)
	check(not director.start_pick_due(), "not bought: no choice")
	return true
