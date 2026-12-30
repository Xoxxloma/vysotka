## The first tier's choices bring cards and augmentations at level 1 alone (rules §8яь.3): a taken one comes no more by
## any way of drawing, nothing raises it - a risky room, «Допуск», an elite's container; past the first boss they rise.
extends TestCase

const SOURCE := &"test_first_tier_cards"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const META := "user://test_first_tier_cards_meta.cfg"
const TAKEN: Array[StringName] = [&"karepin", &"serum", &"servo", &"hammer"]
const SEEDS := 150

var _director: RunDirector
var _drum: DrumController


## The levels grow up to the opening's stage (§8яь.5): every one open, so the first tier alone holds them.
func pinned() -> Dictionary:
	return {&"meta/unlock_stage": 4.0, &"run/basement": 0.0}


func cleanup() -> void:
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _build() -> void:
	MetaStore.path = META
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(arena, player, waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_director.begin(1191)
	await physics_frames(3)
	for id in TAKEN:
		_director.run.upgrades[id] = 1


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## The taken cards the draws of `run` bring over SEEDS of them - a choice's, and a gift's («Фора», the queue).
func _come_again(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	for seed_value in SEEDS:
		var ids := Styles.draw_upgrades(run, _rng(seed_value))
		ids.append_array(Upgrades.draw(run.upgrades, _rng(seed_value), [], Styles.held_back(run, true)))
		for id in ids:
			if TAKEN.has(id) and not out.has(id):
				out.append(id)
	return out


## The levels a choice opened now brings: a taken card's, a new one's.
func _levels() -> Array[int]:
	var ids: Array[StringName] = [TAKEN[0], &"torsion"]
	_director.services.rewards.offer_upgrades(ids)
	_director.services.rewards.roll_levels(ids)
	return [Upgrades.offered_level(_director.run, ids[0]), Upgrades.offered_level(_director.run, ids[1])]


func test_a_taken_card_comes_no_more_on_the_first_tier() -> bool:
	await _build()
	var run := _director.run
	check_eq(run.level, 1, "control: the first tier")
	check_eq(_come_again(run), [] as Array[StringName], "§8яь.3 none of the taken")
	var posters := _director.services.rewards.make_upgrade_pickup()
	add_node(posters)
	check(not posters.poster_ids.is_empty() and not TAKEN.any(func(id: StringName) -> bool: return posters.poster_ids.has(id)), "nor on the ration's posters")
	for seed_value in SEEDS:
		if Styles.draw_upgrades(run, _rng(seed_value)).size() < Upgrades.CHOICE:
			check(false, "a choice is whole (seed %d)" % seed_value)
			break
	_director.services.rooms.enter_tier(2)
	check_eq(_come_again(run).size(), TAKEN.size(), "past the first boss each comes again")
	return true


func test_nothing_raises_a_card_on_the_first_tier() -> bool:
	await _build()
	_director.run.room = 1
	_director.plan().rooms[0]["decree"] = &"test"
	check(_director.services.rewards.risky_room(), "control: a risky room")
	check_eq(_levels()[1], 1, "§8яь.3 a risky room: a new card at 1")
	_director.plan().rooms[0].erase("decree")
	MetaStore.buy_step(&"blat", 0)
	_knob(&"level/blat_step", 1.0)
	check_eq(MetaPerks.steps_acting(&"blat"), 1, "control: «Допуск» acts, each time")
	check_eq(_levels()[1], 1, "«Допуск»: at 1")
	_director.services.rooms.enter_tier(2)
	_knob(&"level/blat_step", 0.0)
	check_eq(_levels(), [2, 1], "§8яь.3 the stairs after her, the second tier's already: a taken one a level up, a new one at 1")
	return true


## The cards of the choice a ration of the room opens now, its «Перебросить» left with them; the choice is still open.
func _open_ration() -> Array[StringName]:
	_director.set_state(RunDirector.State.CLEARED)
	var pickup := UpgradePickup.new()
	add_node(pickup)
	_director.services.rewards.add_upgrade_pickup(pickup)
	_director.services.rewards.on_upgrade_pickup_taken(pickup)
	return _director.services.rewards.offered_upgrades()


## A risky room there pays with a card more; past the first boss its choice is an ordinary one.
func test_a_risky_room_of_the_first_tier_has_a_card_more() -> bool:
	await _build()
	_director.run.room = 1
	check_eq(_open_ration().size(), 3, "control: an ordinary room")
	_director.plan().rooms[0]["decree"] = &"test"
	var ids := _open_ration()
	check_eq(ids.size(), 4, "§8яь.3 a risky room: four")
	check(ids.all(func(id: StringName) -> bool: return Upgrades.offered_level(_director.run, id) == 1), "each at level 1")
	check_eq(_director.rerolls_left(), 0, "no reroll of his own, none for it")
	_director.services.rooms.enter_tier(2)
	_director.run.room = 1
	_director.plan().rooms[0]["decree"] = &"test"
	check(_director.services.rewards.risky_room(), "control: risky on the second tier")
	check_eq(_open_ration().size(), 3, "a later tier: three")
	return true


## «Выбор из четырёх» bought: a fifth has no room on the screen - four and a reroll for nothing, this choice's alone;
## it goes before the bought ones.
func test_a_risky_room_with_four_bought_has_a_free_reroll() -> bool:
	await _build()
	MetaStore.buy_step(&"choice_four", 0)
	MetaStore.buy_step(&"reroll", 0)
	check_eq([Upgrades.choice_size(), _director.rerolls_left()], [4, 1], "control: four cards and a reroll bought")
	_director.run.room = 1
	check_eq([_open_ration().size(), _director.rerolls_left()], [4, 1], "an ordinary room: as bought")
	_director.plan().rooms[0]["decree"] = &"test"
	var ids := _open_ration()
	check_eq([ids.size(), _director.rerolls_left()], [4, 2], "§8яь.3 a risky one: four, a reroll more")
	check(_director.services.purchases.reroll_upgrades(), "the free one")
	var others := _director.services.rewards.offered_upgrades()
	check_eq([others.size(), _director.rerolls_left()], [4, 1], "four others, the bought one still there")
	check(not others.any(func(id: StringName) -> bool: return ids.has(id)), "none of those before: %s, %s" % [ids, others])
	check(_director.services.purchases.reroll_upgrades(), "the bought one")
	check_eq(_director.rerolls_left(), 0, "both gone")
	check_eq([_open_ration().size(), _director.rerolls_left()], [4, 1], "the next risky choice: a free one again")
	_director.plan().rooms[0].erase("decree")
	_open_ration()
	check_eq(_director.rerolls_left(), 0, "not taken, it does not stay")
	return true


## An elite's container: no held augmentation's next level there, past the first boss - as ever.
func test_a_container_raises_nothing_on_the_first_tier() -> bool:
	await _build()
	var rewards := _director.services.rewards
	_drum.install(1, AugmentDraw.fresh(_drum.drum)[0])
	var raised: Dictionary[int, int] = {1: 0, 2: 0}
	for level: int in [1, 2]:
		if level == 2:
			_director.services.rooms.enter_tier(2)
		var held := _drum.drum.module_ids()
		check(not held.is_empty(), "control: the drum holds one")
		for turn in 40:
			_director.set_state(RunDirector.State.CLEARED)
			var pickup := AugmentPickup.new()
			add_node(pickup)
			rewards.add_augment_pickup(pickup)
			rewards.on_augment_pickup_taken(pickup)
			var offered := rewards.offered_augments()
			check_eq(offered.size(), 3, "control: three on tier %d" % level)
			raised[level] += offered.filter(func(id: StringName) -> bool: return held.has(id)).size()
			rewards.scrap_augments()
	check_eq(raised[1], 0, "§8яь.3 tier 1: none of the held")
	check(raised[2] > 0, "tier 2: the held come a level up")
	return true


## The knob at the top level: the first tier as the others; the debug start's draws are the tier's it starts on.
func test_the_limit_is_the_first_tier_s_knob() -> bool:
	var run := RunState.new()
	run.upgrades[&"karepin"] = 1
	check_eq(Upgrades.LEVELS.tier_cap(run), roundi(Knob.default_of(&"level/tier1_cap")), "the first tier's")
	_knob(&"level/tier1_cap", float(Upgrades.LEVELS.TOP))
	check(not Styles.held_back(run).has(&"karepin"), "lifted")
	Tuning.remove_modifiers(SOURCE)
	run.level = 3
	check_eq(Upgrades.LEVELS.tier_cap(run), Upgrades.LEVELS.TOP, "a later tier has none")
	run.level = 1
	_knob(&"run/start_tier", 3.0)
	check_eq(Upgrades.LEVELS.tier_cap(run), Upgrades.LEVELS.TOP, "a run laid onto a later one: none")
	return true
