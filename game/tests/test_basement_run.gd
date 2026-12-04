## The basement in the run (rules §8з.3, task 15): with `run/basement` 1 a run of
## the tier begins in it - no fight, no enemy, its door open to the tier's first
## room; the purchases before the climb (§8в.16в: the same knobs, two a run) at
## the engineer's bench (the module: its install screen, then the basement
## again) and the doctor's seat (the health); spent or short they say so; out
## by the door the first room begins, the places gone, «nothing bought» said
## as the screen's «Начать» said it. With the knob 0 the run is as before.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_basement_run_meta.cfg"
const SOURCE := &"test_basement_run"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _drum: DrumController
var _bought: Array = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		add_to_group(&"player")
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _build(scrap: int = 0) -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"meta/module_price", Tuning.Op.SET, 60.0)
	Tuning.add_modifier(SOURCE, &"meta/hp_price", Tuning.Op.SET, 40.0)
	Tuning.add_modifier(SOURCE, &"meta/purchases", Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_bought = []
	_director.climb_bought.connect(func(what: StringName, price: int, before: int) -> void: _bought.append([what, price, before]))
	_director.begin(9090)
	await physics_frames(3)


func _stall(what: StringName) -> BasementStall:
	for stall in _director.get_stalls():
		if stall.what == what:
			return stall
	return null


func test_a_run_begins_in_the_basement_without_a_fight() -> bool:
	await _build()
	check_eq(_director.state, RunDirector.State.BASEMENT, "§8з.3 the run begins in the basement")
	check(_director.in_basement(), "in_basement")
	check_eq(_director.run.room, 0, "no room of the tier yet")
	check_eq(_director.room_info().get("type"), RunDirector.BASEMENT, "room_info: the basement")
	check_eq(_arena.layout.id, RoomTemplates.BASEMENT, "its template")
	check(_player.global_position.distance_to(_arena.get_player_spawn()) < 0.1, "the hero at its spawn")
	await physics_frames(60)
	check(_waves.get_enemies().is_empty(), "no enemy in a second")
	check_eq(_director.state, RunDirector.State.BASEMENT, "still there: nothing brings a fight")
	var doors := _arena.get_doors()
	check_eq(doors.size(), 1, "one door")
	if doors.size() == 1:
		check(doors[0].is_open() and doors[0].kind == Door.KIND_NEXT, "open, the way on")
		check_eq(doors[0].get_label(), "", "§8з.1 nothing over it")
	check_eq(_director.get_stalls().size(), 2, "its two places of purchase: the module, the health")
	return true


func test_out_by_its_door_the_first_room() -> bool:
	await _build()
	var door := _arena.get_doors()[0]
	door.entered.emit(door.kind)
	await physics_frames(3)
	check_eq(_director.run.room, 1, "§8з.3 the door leads to the tier's first room")
	check_eq(_director.state, RunDirector.State.FIGHT, "its fight")
	check(not _director.in_basement(), "out of the basement")
	check(_director.get_stalls().is_empty() and tree.get_nodes_in_group(BasementStall.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "the places gone")
	check_eq(_bought, [[&"none", 0, 0]], "nothing bought, said as «Начать» said it")
	return true


func test_the_purchases_at_the_bench_and_the_seat() -> bool:
	await _build(150)
	var hp := _stall(BasementStall.HP)
	var module := _stall(BasementStall.MODULE)
	check(hp != null and module != null, "control: both places")
	if hp == null or module == null:
		return true
	check(hp.global_position.distance_to(Vector3(Basement.STALL_HP.x, 0.0, Basement.STALL_HP.y)) < 0.01, "the health's by the doctor's seat")
	check(module.global_position.distance_to(Vector3(Basement.STALL_MODULE.x, 0.0, Basement.STALL_MODULE.y)) < 0.01, "the module's by the engineer's bench")
	check_eq(hp.title_text(), RunDirector.STALL_HP % [25, 40], "§8в.16в its line: +25 for 40")
	check_eq(module.title_text(), RunDirector.STALL_MODULE % 60, "the module for 60")
	check(hp.is_open() and module.is_open(), "both sell")
	var most := _player.health.max_hp
	hp.taken.emit(hp)
	await physics_frames(2)
	check_eq(MetaStore.scrap(), 110, "40 of the scrap paid")
	check_near(_director.run.max_hp, 25.0, "+25 to the most for the run")
	check(not hp.is_open() and hp.title_text().ends_with("куплено"), "spent: %s" % hp.title_text())
	check(module.is_open(), "the module still sells")
	module.taken.emit(module)
	await physics_frames(2)
	check_eq(MetaStore.scrap(), 50, "60 more paid")
	check_eq(_director.state, RunDirector.State.INSTALL, "its install screen")
	check(_director.in_basement(), "in the basement still")
	check(_director.scrap_carried(), "control: put in nowhere")
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.BASEMENT, "§8з.3 back in the basement")
	check(not tree.paused, "the game goes on")
	check(not module.is_open() and module.title_text().ends_with("куплено"), "spent too")
	check_eq(_director.climb_bought_items(), [RunDirector.CLIMB_HP, RunDirector.CLIMB_MODULE] as Array[StringName], "two a run")
	check(most > 0.0, "control")
	return true


## The lead after e01b2e4: a place's line only near it (the two ran into each
## other over the ambulance); from afar its ring alone.
func test_a_place_says_what_it_sells_only_near_it() -> bool:
	await _build(150)
	var hp := _stall(BasementStall.HP)
	check(hp != null, "control: the health's place")
	if hp == null:
		return true
	_player.global_position = hp.global_position + Vector3(0.0, 0.0, 5.0)
	await physics_frames(2)
	check(not hp.is_title_visible() and not hp.is_hint_visible(), "from afar no line, no hint")
	_player.global_position = hp.global_position + Vector3(0.0, 0.0, 1.0)
	await physics_frames(2)
	check(hp.is_title_visible() and hp.is_hint_visible(), "near it its line and «E — купить»")
	hp.taken.emit(hp)
	await physics_frames(2)
	check(hp.is_title_visible() and not hp.is_hint_visible(), "spent: its line near it, no key")
	_player.global_position = hp.global_position + Vector3(0.0, 0.0, 5.0)
	await physics_frames(2)
	check(not hp.is_title_visible(), "and none from afar")
	return true


func test_short_of_scrap_nothing_sells() -> bool:
	await _build(30)
	var hp := _stall(BasementStall.HP)
	check(hp != null and not hp.is_open() and hp.title_text().ends_with("мало лома"), "§8в.16в short: %s" % (hp.title_text() if hp != null else ""))
	if hp != null:
		hp.taken.emit(hp)
	await physics_frames(2)
	check_eq(MetaStore.scrap(), 30, "nothing paid")
	check(_director.climb_bought_items().is_empty(), "nothing bought")
	return true


func test_with_the_knob_off_the_run_is_as_before() -> bool:
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	await _build()
	check_eq(_director.run.room, 1, "run/basement 0: the first room at once")
	check(not _director.in_basement(), "no basement")
	return true
