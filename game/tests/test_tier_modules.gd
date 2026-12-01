## Task 6 (rules §8а.10-14), the modules of the tier: every elite drops one, of
## the pool of §8а.10 and not in the drum; picked up (E) it is carried, not put
## in; in the rest before the boss the game stands still for the choice - one
## into a chamber, the rest scrap at +5 each - or the rest just heals with none;
## the choice screen (the install screen made over) with the lines about the
## boss; the scrap lasting between launches in the meta file, which a run without
## a window never writes in the author's place; a new run carries nothing.
extends TestCase

const SOURCE := &"test_tier_modules"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_tier_modules_meta.cfg"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _drum: DrumController
var _offers: Array = []
var _picked: Array[StringName] = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	if Events.module_picked.is_connected(_on_picked):
		Events.module_picked.disconnect(_on_picked)
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _on_picked(id: StringName) -> void:
	_picked.append(id)


func _on_offer(ids: Array[StringName]) -> void:
	_offers.append(ids)


func _build() -> void:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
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
	_offers = []
	_picked = []
	_director.module_choice_offered.connect(_on_offer)
	if not Events.module_picked.is_connected(_on_picked):
		Events.module_picked.connect(_on_picked)
	_director.begin(6006)
	await physics_frames(3)


func _enter(type: StringName) -> void:
	var plan := _director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.call(&"_start_tier_room")
	await physics_frames(3)


## Kills every elite of the room as it comes, then the rest; the room cleared.
func _clear() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)


func test_every_elite_of_the_tier_drops_a_module_of_its_pool() -> bool:
	await _build()
	await _enter(TierPlan.ELITE)
	var dropped: Array[StringName] = []
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			break
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		for pickup in _director.get_pickups():
			if not dropped.has(pickup.module_id):
				dropped.append(pickup.module_id)
		await physics_frames(2)
	check_eq(dropped.size(), 1, "§8а.10 the elite of the room dropped its module, always: %s" % [dropped])
	for id in dropped:
		check(RunDirector.TIER_MODULES.has(id), "§8а.10 of the pool (§3а and the heart burst): %s" % id)
		check(not _drum.drum.module_ids().has(id), "not one the drum has")
	return true


func test_a_module_picked_up_is_carried_to_the_rest_before_the_boss() -> bool:
	await _build()
	await _enter(TierPlan.ELITE)
	await _clear()
	var pickups := _director.get_pickups()
	check_eq(pickups.size(), 1, "control: a module on the floor")
	if pickups.is_empty():
		return true
	var id := pickups[0].module_id
	pickups[0].picked.emit(pickups[0])
	await physics_frames(2)
	check_eq(_director.carried_modules(), [id] as Array[StringName], "§8а.11 carried")
	check_eq(_picked, [id] as Array[StringName], "Events.module_picked")
	check(_director.get_pickups().is_empty(), "off the floor")
	check(_director.state != RunDirector.State.INSTALL and not tree.paused, "not put in now: no screen")
	check(not _drum.drum.module_ids().has(id), "the drum as it was")
	return true


func test_the_rest_before_the_boss_puts_one_in_and_scraps_the_rest() -> bool:
	await _build()
	var free := _not_in_drum()
	_director.run.carried = free.slice(0, 3)
	var scrap_before := MetaStore.scrap()
	await _enter(TierPlan.REST_BOSS)
	check_eq(_director.state, RunDirector.State.INSTALL, "§8а.12 the choice: the game stands still")
	check(tree.paused, "paused")
	check(not _offers.is_empty() and (_offers[-1] as Array).size() == 3, "module_choice_offered with the three carried: %s" % [_offers])
	var id: StringName = free[1]
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, id):
			chamber = index
			break
	check(not _director.install_carried(&"rage", chamber), "a module not carried cannot go in")
	check(_director.install_carried(id, chamber), "%s into chamber %d" % [id, chamber])
	check_eq(_drum.drum.module_at(chamber), id, "§8а.12 in the drum")
	check(_director.carried_modules().is_empty(), "nothing carried after")
	check_eq(MetaStore.scrap() - scrap_before, 10, "§8а.12 the two others scrap, +5 each, kept between launches")
	check_eq(_director.state, RunDirector.State.CLEARED, "back to the room")
	check(not tree.paused, "the game goes on")
	return true


func test_none_put_in_all_scrap_and_with_none_the_rest_just_heals() -> bool:
	await _build()
	_director.run.carried = [&"wave", &"chain"] as Array[StringName]
	await _enter(TierPlan.REST_BOSS)
	check(_director.scrap_carried(), "none put in")
	check_eq(_director.run.scrap, 10, "both scrap")
	check_eq(_director.state, RunDirector.State.CLEARED, "back to the room")
	await _build()
	_player.health.hp = 10.0
	await _enter(TierPlan.REST_BOSS)
	check(_offers.is_empty() and _director.state == RunDirector.State.CLEARED, "§8а.12 no modules: no choice")
	check(_player.health.hp > 10.0, "the rest just heals")
	return true


func test_the_choice_screen_shows_the_carried_and_the_boss() -> bool:
	await _build()
	var screen := ModuleChoiceScreen.new()
	add_node(screen)
	screen.bind(_director)
	screen.bind_drum(_drum)
	var free := _not_in_drum()
	_director.run.carried = free.slice(0, 2)
	await _enter(TierPlan.REST_BOSS)
	check(screen.visible, "the screen opens on the director's offer")
	check_eq(screen.carried(), free.slice(0, 2), "the carried modules")
	check(screen.get_text().contains(ModuleChoiceScreen.BOSS_TEXT), "§8а.12 the three lines about the boss")
	for id: StringName in free.slice(0, 2):
		check(screen.get_text().contains(ModuleDb.get_def(id).title), "%s by name" % id)
	check_eq(screen.chamber_count(), _drum.drum.chamber_count(), "as many chambers as the preset's drum has")
	screen.select(1)
	check_eq(screen.selected(), free[1], "the second chosen")
	screen.leave()
	check(screen.visible, "Esc: the choice is to be made")
	var chamber := -1
	for index in screen.chamber_count():
		if screen.can_choose(index):
			chamber = index
			break
	check(screen.choose(chamber), "a chamber for it")
	check_eq(_drum.drum.module_at(chamber), free[1], "it is in the drum")
	check(not screen.visible, "closed")
	check_eq(_director.run.scrap, 5, "the other scrap, +5")
	return true


func test_the_scrap_lasts_between_launches_and_a_new_run_carries_nothing() -> bool:
	await _build()
	check_eq(MetaStore.add_scrap(7), 7, "§8а.14 the scrap written")
	check_eq(MetaStore.add_scrap(3), 10, "and added")
	check_eq(MetaStore.scrap(), 10, "read back from the file")
	_director.run.carried = [&"wave"] as Array[StringName]
	_director.begin(6007)
	await physics_frames(2)
	check(_director.carried_modules().is_empty(), "§8а.14 a new run: no modules carried")
	check_eq(MetaStore.scrap(), 10, "the scrap kept")
	MetaStore.path = ""
	check_eq(MetaStore.file(), MetaStore.HEADLESS_PATH, "a run without a window never writes the author's meta.cfg")
	return true


## The modules of the tier's pool the drum has not.
func _not_in_drum() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in RunDirector.TIER_MODULES:
		if not _drum.drum.module_ids().has(id):
			out.append(id)
	return out


## The old answers of the install screen (a bot, a client of rules §8) work on
## the choice before the boss too: install(chamber) puts the first carried one
## in, scrap() and leave() put none in.
func test_the_old_answers_work_on_the_choice() -> bool:
	await _build()
	var free := _not_in_drum()
	_director.run.carried = free.slice(0, 2)
	await _enter(TierPlan.REST_BOSS)
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, free[0]):
			chamber = index
			break
	check(_director.install(chamber), "install(chamber): the first carried one")
	check_eq(_drum.drum.module_at(chamber), free[0], "in the drum")
	check_eq(_director.state, RunDirector.State.CLEARED, "the choice over")
	await _build()
	_director.run.carried = _not_in_drum().slice(0, 1)
	await _enter(TierPlan.REST_BOSS)
	check(_director.leave(), "leave(): none put in")
	check(_director.carried_modules().is_empty() and _director.state == RunDirector.State.CLEARED, "all scrap, the choice over")
	return true


## Rules §8а.18 (QA after slice 4): the corner of the modules carried is empty
## as soon as the choice before the boss is made - none put in or one.
func test_the_corner_empties_when_the_choice_is_made() -> bool:
	for put_one: bool in [false, true]:
		await _build()
		var overlay := RunOverlay.new()
		add_node(overlay)
		overlay.bind(_director)
		var free := _not_in_drum()
		_director.run.carried = free.slice(0, 2)
		Events.module_picked.emit(free[1])
		check_eq(overlay.hud.get_carried().size(), 2, "control: two in the corner")
		await _enter(TierPlan.REST_BOSS)
		if put_one:
			var chamber := -1
			for index in _drum.drum.chamber_count():
				if _drum.can_install(index, free[0]):
					chamber = index
					break
			check(_director.install_carried(free[0], chamber), "one put in")
		else:
			check(_director.scrap_carried(), "none put in")
		await frames(1)
		check(overlay.hud.get_carried().is_empty(), "§8а.18 the corner empty after the choice (%s): %s" % ["one put in" if put_one else "none", overlay.hud.get_carried()])
	return true
