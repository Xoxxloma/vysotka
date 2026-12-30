## Rules §8яь.3: the choice of upgrades of a risky room (a decree's, the flats' extra elite) and of the stairs after a
## boss has a card more, on every tier; «Переброс» gives as many again. With «Выбор из четырёх» bought - a reroll for
## nothing instead, this choice's alone. The residents' and an easter's - test_residents_palace, test_easter83.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const META := "user://test_more_cards_meta.cfg"
const TIERS := 4

var _director: RunDirector


## The four tiers whole, their roof past them (§8яэ.1); the basement's way out is a rule of its own.
func pinned() -> Dictionary:
	return {&"run/tiers": float(TIERS), &"run/basement": 0.0}


func cleanup() -> void:
	tree.paused = false
	Upgrades.clear()
	Tiers.clear_numbers()
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	super()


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
	_director.begin(1371)
	await physics_frames(3)


## The choice of a ration laid in the room now, opened as E by it opens it.
func _open() -> Array[StringName]:
	var rewards := _director.services.rewards
	rewards.drop_upgrades()
	_director.set_state(RunDirector.State.CLEARED)
	rewards.lay_upgrades(1)
	var lying := rewards.get_upgrade_pickups()
	check_eq(lying.size(), 1, "control: one ration")
	lying[0].taken.emit(lying[0])
	return rewards.offered_upgrades()


## The tier's room 1 as the run's room, with nothing of a risk in its plan but `row`.
func _room(row: Dictionary = {}) -> void:
	_director.run.room = 1
	var room: Dictionary = _director.plan().rooms[0]
	room.merge({"type": Tiers.SKIRMISH, "by_path": &"", "decree": &""}, true)
	room.merge(row, true)


## Every place of `tier` that pays with a card more: its words -> the laying of it.
func _places(tier: int) -> Dictionary[String, Callable]:
	var out: Dictionary[String, Callable] = {}
	if tier > 1:
		out["the stairs"] = func() -> void:
			_director.services.rooms.enter_tier(tier)
			check(_director.on_stairs(), "control: tier %d's stairs" % tier)
	if not Tiers.is_roof(tier):
		out["a decree"] = _room.bind({"decree": &"test"})
		out["the flats' elite"] = _room.bind({"type": Tiers.ELITE, "by_path": Tiers.FLATS})
	return out


func test_a_risky_room_and_the_stairs_have_a_card_more() -> bool:
	await _build()
	for tier in range(1, TIERS + 2):
		var places := _places(tier)
		for place in places:
			places[place].call()
			var ids := _open()
			check_eq(ids.size(), 4, "§8яь.3 tier %d, %s: four" % [tier, place])
			check(ids.all(func(id: StringName) -> bool: return ids.count(id) == 1), "different: %s" % [ids])
			check(not ids.any(StyleCards.is_rung), "§8яь.6 no style's rung among them")
			check_eq(_director.rerolls_left(), 0, "no reroll of his own, none for it")
		if not Tiers.is_roof(tier):
			_room()
			check_eq(_open().size(), 3, "tier %d, an ordinary room: three" % tier)
	return true


## The boss's card lies on the stairs by itself, as the run comes to them.
func test_the_card_of_the_stairs_is_of_four() -> bool:
	await _build()
	_director.services.rooms.enter_tier(2)
	_director.set_state(RunDirector.State.CLEARED)
	var lying := _director.services.rewards.get_upgrade_pickups()
	check_eq(lying.size(), 1, "control: the card of the stairs")
	lying[0].taken.emit(lying[0])
	check_eq(_director.services.rewards.offered_upgrades().size(), 4, "§8яь.3 of four")
	return true


func test_a_reroll_gives_as_many_again() -> bool:
	await _build()
	MetaStore.buy_step(&"reroll", 0)
	for tier: int in [2, 3]:
		var places := _places(tier)
		for place in places:
			_director.services.purchases.rerolls_used = 0
			places[place].call()
			var ids := _open()
			check_eq(_director.rerolls_left(), 1, "control: the bought one")
			check(_director.services.purchases.reroll_upgrades(), "rerolled")
			var others := _director.services.rewards.offered_upgrades()
			check_eq(others.size(), 4, "§8л tier %d, %s: four again" % [tier, place])
			check(not others.any(ids.has), "none of those before: %s, %s" % [ids, others])
		_director.services.purchases.rerolls_used = 0
		_room()
		_open()
		check(_director.services.purchases.reroll_upgrades(), "an ordinary room's, rerolled")
		check_eq(_director.services.rewards.offered_upgrades().size(), 3, "three again")
	return true


## A fifth has no room on the screen: four and a reroll for nothing; it goes before the bought ones, and what is left
## of it is gone with the choice.
func test_with_four_bought_a_free_reroll() -> bool:
	await _build()
	MetaStore.buy_step(&"choice_four", 0)
	MetaStore.buy_step(&"reroll", 0)
	check_eq([Upgrades.choice_size(), _director.rerolls_left()], [4, 1], "control: four cards and a reroll bought")
	for tier in range(1, TIERS + 2):
		var places := _places(tier)
		for place in places:
			var where := "tier %d, %s" % [tier, place]
			var purchases := _director.services.purchases
			places[place].call()
			var ids := _open()
			check_eq([ids.size(), _director.rerolls_left()], [4, 2], "§8яь.3 %s: four, a reroll more" % where)
			check(purchases.reroll_upgrades(), "the free one")
			var others := _director.services.rewards.offered_upgrades()
			check_eq([others.size(), _director.rerolls_left(), purchases.rerolls_used], [4, 1, 0], "%s: four others, the bought one still there" % where)
			check(not others.any(ids.has), "none of those before: %s, %s" % [ids, others])
			check_eq([_open().size(), _director.rerolls_left()], [4, 2], "%s: the next such choice has one of its own" % where)
			if Tiers.is_roof(tier):
				continue
			_room()
			check_eq([_open().size(), _director.rerolls_left()], [4, 1], "%s: not spent, it does not stay for an ordinary choice" % where)
	check(_director.services.purchases.reroll_upgrades() and _director.services.purchases.reroll_upgrades(), "the free one, then the bought one")
	check_eq([_director.rerolls_left(), _director.services.purchases.rerolls_used], [0, 1], "both gone, one of them bought")
	return true
