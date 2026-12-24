## Rules §8а.10-14а: the tier's modules - each elite drops one of the pool; E in a cleared room installs it at
## once (or scrap +5), nothing carried; the rest before the boss heals nothing, her door signed; the screen
## before the climb and its purchases; the scrap kept between launches in the meta file.
extends TestCase

const SOURCE := &"test_tier_modules"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const META := "user://test_tier_modules_meta.cfg"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const CLIMB_OFFER := preload("res://run/director/climb_offer.gd")
const INSTALL_OFFER := preload("res://run/director/install_offer.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: HeroStub
var _drum: DrumController
var _offers: Array = []
var _picked: Array[StringName] = []


## §8л.4: the screen before the climb and its purchases are `meta/perks` 0's.
func pinned() -> Dictionary:
	return {&"meta/perks": 0.0}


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


## `screen` shows the run's offers of its kind, as the overlay does (П11): it takes those it shows.
func _show_on(screen: OfferScreen) -> void:
	_director.offer_due.connect(func(offer: Offer) -> void:
		if screen.show_offer(offer):
			offer.take())


func _on_offer(offer: Offer) -> void:
	if offer.opens == Offer.MODULE_CHOICE:
		_offers.append(offer.options())


func _build() -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	# §8а.10-11: the elites' modules are `run/rewards` 0's - at 1 (the game's) §8б's containers.
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 0.0)
	# No screen before the climb (§8а.14а): the run starts in room 1.
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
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
	_director.offer_due.connect(_on_offer)
	if not Events.module_picked.is_connected(_on_picked):
		Events.module_picked.connect(_on_picked)
	_director.begin(6006)
	await physics_frames(3)


func _enter(type: StringName) -> void:
	var plan := _director.plan()
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.start_room()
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
	await _enter(Tiers.ELITE)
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
		check(ModuleDb.augment_actives().has(id), "§8а.10 of the pool (§3а and the heart burst): %s" % id)
		check(not _drum.drum.module_ids().has(id), "not one the drum has")
	return true


## Rules §8а.11: E before the room is cleared does nothing - the
## module lies (and glows) till the fight is over; then E opens the screen.
func test_e_in_a_fight_leaves_the_module_lying() -> bool:
	await _build()
	await _enter(Tiers.ELITE)
	var captions: Array[String] = []
	var on_caption := func(text: String, _kind: StringName) -> void: captions.append(text)
	Events.caption_requested.connect(on_caption)
	var pickup: ModulePickup = null
	for step in 600:
		if _director.state != RunDirector.State.FIGHT or not _director.get_pickups().is_empty():
			break
		for enemy in _waves.get_enemies():
			if enemy.get(&"is_elite") == true:
				(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	if not _director.get_pickups().is_empty():
		pickup = _director.get_pickups()[0]
	check(pickup != null and _director.state == RunDirector.State.FIGHT, "control: the elite dead, the room still fighting, its module on the floor")
	if pickup != null and _director.state == RunDirector.State.FIGHT:
		pickup.picked.emit(pickup)
		await physics_frames(2)
		check_eq(_director.state, RunDirector.State.FIGHT, "§8а.11 E in a fight: no screen")
		check(not tree.paused, "no pause: no breather in the fight")
		check(_director.get_pickups().has(pickup), "the module lies on")
		check(_offers.is_empty(), "nothing offered")
		check(captions.has(Strings.of(RunDirector.Services.PurchasesPart.CAPTION_AFTER_FIGHT)), "the hero is told: after the fight")
	Events.caption_requested.disconnect(on_caption)
	await _clear()
	if pickup != null and is_instance_valid(pickup):
		pickup.picked.emit(pickup)
		await physics_frames(1)
		check_eq(_director.state, RunDirector.State.INSTALL, "the room cleared: E opens the screen")
	return true


## Rules §8а.11: picked up in a cleared room, the module
## goes in at once - the game stands still, any chamber, in place of what is there.
func test_a_module_picked_up_goes_in_at_once() -> bool:
	await _build()
	await _enter(Tiers.ELITE)
	await _clear()
	var pickups := _director.get_pickups()
	check_eq(pickups.size(), 1, "control: a module on the floor")
	if pickups.is_empty():
		return true
	var id := pickups[0].module_id
	pickups[0].picked.emit(pickups[0])
	await physics_frames(1)
	check_eq(_director.state, RunDirector.State.INSTALL, "§8а.11 the install screen at once")
	check(tree.paused, "the game stands still")
	check(_offers.size() == 1 and (_offers[0] as Array).size() == 1 and _offers[0][0] == id, "a module's install offered with the one module: %s" % [_offers])
	check_eq(_picked, [id] as Array[StringName], "Events.module_picked")
	check_eq(_director.services.purchases.carried_modules()[0], id, "the module on offer: it")
	# A chamber with a module in it: the new one takes its place.
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if _drum.drum.module_at(index) != ModuleDb.NONE and _drum.can_install(index, id):
			chamber = index
			break
	check(chamber >= 0, "control: a chamber with a module the new one can take")
	var held := _drum.drum.module_at(chamber)
	check(not _director.install_carried(&"rage", chamber), "another module cannot go in")
	check(_director.install_carried(id, chamber), "%s into chamber %d" % [id, chamber])
	check_eq(_drum.drum.module_at(chamber), id, "§8а.11 in the drum, in place of %s" % held)
	check(_director.get_pickups().is_empty(), "off the floor")
	check(_director.carried_modules().is_empty(), "§8а.11 nothing carried")
	check_eq(_director.state, RunDirector.State.CLEARED, "back to the room")
	check(not tree.paused, "the game goes on")
	return true


## Rules §8а.11: the cursed chamber cannot be replaced; scrap is +5, kept
## between launches.
## §8яу.1: no cursed chamber to keep it out of - only a chamber outside the drum.
func test_not_outside_the_drum_and_scrap_pays_five() -> bool:
	await _build()
	await _enter(Tiers.ELITE)
	await _clear()
	var pickups := _director.get_pickups()
	check_eq(pickups.size(), 1, "control: a module on the floor")
	if pickups.is_empty():
		return true
	var id := pickups[0].module_id
	pickups[0].picked.emit(pickups[0])
	await physics_frames(1)
	check(not _director.install_carried(id, _drum.drum.chamber_count()), "§8а.11 not into a chamber outside the drum")
	var scrap_before := MetaStore.scrap()
	check(_director.services.purchases.scrap_carried(), "to scrap")
	check_eq(MetaStore.scrap() - scrap_before, 5, "§8а.11 +5 (reward/module_scrap), kept between launches")
	check_eq(_director.run.scrap, 5, "and the run's")
	check(_director.get_pickups().is_empty(), "the module is gone")
	check_eq(_director.state, RunDirector.State.CLEARED, "back to the room")
	return true


## Rules §8а.12: the rest before the boss is a rest as any; §8а.2:
## a rest heals nothing by itself (`tier/rest_heal` 0, only the doctor's meta
## heals); over the door to the boss, the sign with her three lines.
func test_the_rest_before_the_boss_heals_nothing_and_signs_her_door() -> bool:
	await _build()
	_player.health.hp = 10.0
	await _enter(Tiers.REST_BOSS)
	check(_offers.is_empty() and _director.state == RunDirector.State.CLEARED, "§8а.12 no choice: a rest")
	check_near(_player.health.hp, 10.0, "§8а.2 (task 79.8) the rest itself heals nothing", 0.01)
	var labels: Array[String] = []
	for door in _arena.get_doors():
		if door.visible:
			labels.append(door.get_label())
	# §8в.4: her lines as the hero fights - the strong strike knocks her creep into her («отбрось»).
	var her_sign := TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN))
	check(labels.has(her_sign), "§8а.12 the sign over the door to the boss: %s" % [labels])
	for line in TierPlan.boss_lines():
		check(her_sign.contains(TierPlan.boss_text(line)), "the sign holds «%s»" % TierPlan.boss_text(line))
	return true


## Rules §8а.12: the screen shows the module; the lines about the boss only once
## the player has met her (in any launch).
func test_the_screen_shows_the_boss_once_she_is_met() -> bool:
	await _build()
	var screen := ModuleChoiceScreen.new()
	add_node(screen)
	_show_on(screen)
	await _enter(Tiers.ELITE)
	await _clear()
	var pickups := _director.get_pickups()
	check_eq(pickups.size(), 1, "control: a module on the floor")
	if pickups.is_empty():
		return true
	var id := pickups[0].module_id
	pickups[0].picked.emit(pickups[0])
	await physics_frames(1)
	check(screen.visible, "the screen opens on the director's offer")
	check_eq(screen.carried(), [id] as Array[StringName], "the one module")
	check(screen.get_text().contains(ModuleDb.get_def(id).title), "by name")
	check_eq(screen.chamber_count(), _drum.drum.chamber_count(), "as many chambers as the drum has")
	check(not MetaStore.boss_met(), "control: the boss not met yet")
	check(not _boss_lines_shown(screen), "§8а.12 no lines before the first meeting")
	screen.leave()
	check(screen.visible, "Esc: the choice is to be made")
	screen.scrap()
	check(not screen.visible, "closed")
	# She is met: the next screen has her lines.
	await _enter(Tiers.BOSS)
	check(MetaStore.boss_met(), "§8а.12 the boss's room: she is met, kept in the meta file")
	await _enter(Tiers.ELITE)
	await _clear()
	pickups = _director.get_pickups()
	if not pickups.is_empty():
		pickups[0].picked.emit(pickups[0])
		await physics_frames(1)
	check(screen.visible and _boss_lines_shown(screen), "§8а.12 after the meeting: her three lines on the screen")
	return true


func _boss_lines_shown(screen: ModuleChoiceScreen) -> bool:
	for node in screen.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text.contains(TierPlan.boss_text(Strings.of(ModuleChoiceScreen.BOSS_TEXT))) and label.is_visible_in_tree():
			return true
	return false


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


## The old answers of the install screen (the gate's bot, a client of rules §8)
## work on the tier's screen: install(chamber) puts the module in, scrap() sends it to scrap.
func test_the_old_answers_work_on_the_screen() -> bool:
	for answer: StringName in [&"install", &"scrap"]:
		await _build()
		await _enter(Tiers.ELITE)
		await _clear()
		var pickups := _director.get_pickups()
		if pickups.is_empty():
			check(false, "control: a module on the floor")
			continue
		var id := pickups[0].module_id
		pickups[0].picked.emit(pickups[0])
		await physics_frames(1)
		match answer:
			&"install":
				var chamber := -1
				for index in _drum.drum.chamber_count():
					if _drum.can_install(index, id):
						chamber = index
						break
				check(_director.services.purchases.install(chamber), "install(chamber): the module on offer")
				check_eq(_drum.drum.module_at(chamber), id, "in the drum")
			&"scrap":
				check(_director.services.purchases.scrap(), "scrap()")
				check_eq(_director.run.scrap, 5, "+5")
		check(_director.get_pickups().is_empty() and _director.state == RunDirector.State.CLEARED, "%s: the screen over, the floor empty" % answer)
	return true


## Rules §8а.18: no corner «В РУКАХ» - a module picked up
## never stands there.
func test_the_corner_stays_empty() -> bool:
	await _build()
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_director(_director)
	await _enter(Tiers.ELITE)
	await _clear()
	var pickups := _director.get_pickups()
	if not pickups.is_empty():
		pickups[0].picked.emit(pickups[0])
		await frames(1)
	check(overlay.hud.get_carried().is_empty(), "§8а.18 the corner empty with the screen open: %s" % [overlay.hud.get_carried()])
	check(overlay.screen(INSTALL_OFFER.KIND).visible, "the install screen instead")
	_director.services.purchases.scrap()
	await frames(1)
	check(overlay.hud.get_carried().is_empty(), "and after it")
	return true


# --- before the climb (rules §8а.14а) ------------------------------------------------

func _build_shop(scrap: int) -> void:
	await _build()
	MetaStore.add_scrap(scrap)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 1.0)
	# Rules §8з: a run with the basement buys there - the screen before the climb is a run's without it.
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 0.0)
	_climbs = []
	_bought = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		var climb := offer as CLIMB_OFFER
		if climb != null:
			_climbs.append([climb.scrap, climb.price_of(CLIMB_OFFER.MODULE), climb.price_of(CLIMB_OFFER.HP)]))
	_director.climb_bought.connect(func(what: StringName, price: int, before: int) -> void: _bought.append([what, price, before]))
	_rooms_started = 0
	_director.room_started.connect(func(_info: RoomInfo) -> void: _rooms_started += 1)
	_director.begin(6008)
	await physics_frames(2)


var _climbs: Array = []
var _bought: Array = []
var _rooms_started: int = 0


## The hero's health by the player's own default: the stub hero never registers the key, and a read
## with another fallback would register it for every later file of the process.
const MAX_HP := Player.TUNING_DEFAULTS[&"player/max_hp"]


func test_before_the_climb_the_screen_stands_and_nothing_is_free() -> bool:
	await _build_shop(30)
	check_eq(_director.state, RunDirector.State.PREPARE, "§8а.14а before the first room: the screen")
	check(tree.paused, "the game stands still")
	check_eq(_climbs, [[30, 40, 25]], "the climb's offer: the meta file's scrap, 40, 25")
	check_eq(_waves.get_enemies().size(), 0, "no fight yet")
	check(not _director.services.purchases.buy_module(), "a module for 40: the scrap is short")
	check_eq(MetaStore.scrap(), 30, "nothing taken")
	var max_before := Tuning.f(&"player/max_hp", MAX_HP)
	check(_director.services.purchases.buy_hp(), "+25 health for 25")
	check_eq(MetaStore.scrap(), 5, "§8а.14а 25 taken from the meta file")
	check_eq(Tuning.f(&"player/max_hp", MAX_HP) - max_before, 25.0, "+25 to the hero's health for the run")
	check_eq(_bought, [[&"hp", 25, 30]], "climb_bought(hp, 25, 30)")
	check_eq(_director.state, RunDirector.State.FIGHT, "the climb begins: room 1")
	check(not tree.paused, "the game goes on")
	MetaStore.add_scrap(100)
	check(not _director.services.purchases.buy_hp() and not _director.services.purchases.buy_module() and not _director.services.purchases.skip_shop(), "§8а.14а one purchase a run, scrap or not")
	check_eq(MetaStore.scrap(), 105, "nothing more taken")
	_director.begin(6009)
	await physics_frames(2)
	check(Tuning.f(&"player/max_hp", MAX_HP) == max_before, "a new run: the health of the last one gone")
	check_eq(_director.state, RunDirector.State.PREPARE, "and its own screen")
	check(_director.services.purchases.skip_shop(), "nothing bought")
	check_eq(MetaStore.scrap(), 105, "no scrap spent")
	check_eq(_bought[-1], [&"none", 0, 105], "climb_bought(none)")
	check_eq(_director.state, RunDirector.State.FIGHT, "room 1")
	return true


func test_a_module_bought_before_the_climb_goes_in_as_an_elites_does() -> bool:
	await _build_shop(50)
	check(_director.services.purchases.buy_module(), "§8а.14а a module for 40")
	check_eq(MetaStore.scrap(), 10, "40 taken")
	check_eq(_director.state, RunDirector.State.INSTALL, "its install screen (§8а.11)")
	check(tree.paused, "paused")
	check_eq(_waves.get_enemies().size(), 0, "before the first room")
	check_eq(_rooms_started, 0, "the first room not started under the screen")
	check_eq(_offers.size(), 1, "one module offered")
	var id: StringName = _offers[0][0] if not _offers.is_empty() else ModuleDb.NONE
	check(ModuleDb.augment_actives().has(id) and not _drum.drum.module_ids().has(id), "§8а.14а of the pool of §8а.10, not in the drum: %s" % id)
	check_eq(_director.services.purchases.carried_modules()[0], id, "the module on offer: it")
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, id):
			chamber = index
			break
	check(_director.install_carried(id, chamber), "put in")
	check_eq(_drum.drum.module_at(chamber), id, "in the drum")
	check_eq(_director.state, RunDirector.State.FIGHT, "then the climb: room 1")
	check_eq(_rooms_started, 1, "room 1 started once it is answered")
	check(not tree.paused, "the game goes on")
	check_eq(_bought, [[&"module", 40, 50]], "climb_bought(module, 40, 50)")
	return true


## Rules §8в.16в: `meta/purchases` 2 - both things a run, each once; the screen
## again after the first while another can be bought; «Начать» always.
func test_two_purchases_before_the_climb() -> bool:
	Tuning.add_modifier(SOURCE, &"meta/purchases", Tuning.Op.SET, 2.0)
	await _build_shop(100)
	check(_director.services.purchases.buy_hp(), "+25 for 25")
	check_eq(_director.state, RunDirector.State.PREPARE, "§8в.16в another left: the screen again")
	check(tree.paused, "still standing")
	check_eq(_climbs.size(), 2, "offered again")
	if _climbs.size() == 2:
		check_eq(_climbs[1], [75, 40, 25], "with the scrap left")
	check_eq(_director.climb_purchases_left(), 1, "one left")
	check(not _director.services.purchases.buy_hp(), "the health once")
	check(_director.services.purchases.buy_module(), "the module too")
	check_eq(_director.state, RunDirector.State.INSTALL, "its install screen")
	var id: StringName = _offers[-1][0] if not _offers.is_empty() else ModuleDb.NONE
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, id):
			chamber = index
			break
	check(_director.install_carried(id, chamber), "put in")
	check_eq(_director.state, RunDirector.State.FIGHT, "both bought: the climb begins")
	check_eq(MetaStore.scrap(), 35, "100 - 25 - 40")
	check_eq(_bought, [[&"hp", 25, 100], [&"module", 40, 75]], "climb_bought twice, no «none»")
	check_eq(_director.services.purchases.climb_bought, [&"hp", &"module"] as Array[StringName], "in order")
	return true


## §8в.16в: the scrap short of the other thing after the first - the climb at once;
## the module first, then «Начать» with scrap left - no «none» for it.
func test_the_screen_closes_when_nothing_more_can_be_bought() -> bool:
	Tuning.add_modifier(SOURCE, &"meta/purchases", Tuning.Op.SET, 2.0)
	await _build_shop(30)
	check(_director.services.purchases.buy_hp(), "+25 for 25")
	check_eq(_director.state, RunDirector.State.FIGHT, "5 left, the module 40: the climb at once")
	MetaStore.add_scrap(-MetaStore.scrap() + 100)
	_bought = []
	_director.begin(6020)
	await physics_frames(2)
	check_eq(_director.climb_purchases_left(), 2, "a new run: both again")
	check(_director.services.purchases.buy_module(), "the module")
	var id: StringName = _offers[-1][0] if not _offers.is_empty() else ModuleDb.NONE
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, id):
			_director.install_carried(id, index)
			break
	check_eq(_director.state, RunDirector.State.PREPARE, "answered: the screen again (60 left, the health 25)")
	check(_director.services.purchases.skip_shop(), "«Начать»")
	check_eq(_director.state, RunDirector.State.FIGHT, "the climb")
	check_eq(_bought, [[&"module", 40, 100]], "no «none» after a purchase")
	return true


func test_the_screen_before_the_climb_greys_what_the_scrap_does_not_reach() -> bool:
	await _build()
	var screen := BeforeClimbScreen.new()
	add_node(screen)
	_show_on(screen)
	MetaStore.add_scrap(30)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 1.0)
	# Rules §8з: a run with the basement buys there - the screen before the climb is a run's without it.
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 0.0)
	_director.begin(6010)
	await physics_frames(1)
	check(screen.visible, "§8а.14а opens on the director's offer")
	check(screen.get_text().contains(Strings.of(BeforeClimbScreen.TITLE)), "«Перед подъёмом»")
	check(screen.get_text().contains("Лом: 30"), "the meta file's scrap")
	check(screen.module_button().disabled, "the module, 40: grey")
	check(screen.module_button().text.contains("40"), "with its price")
	check(not screen.hp_button().disabled, "+25 for 25: open")
	check(screen.hp_button().text.contains("25"), "with its price")
	check(not screen.buy_module(), "a grey one does nothing")
	check(screen.visible, "still open")
	check(screen.skip(), "nothing")
	check(not screen.visible, "closed")
	check_eq(_director.state, RunDirector.State.FIGHT, "the climb begins")
	check_eq(MetaStore.scrap(), 30, "nothing spent")
	# Answered past the screen (the gate's bot): it closes all the same.
	_director.begin(6011)
	await physics_frames(1)
	check(screen.visible, "control: open again on a new run")
	_director.services.purchases.skip_shop()
	check(not screen.visible, "closed when the director leaves the screen's state")
	# §8в.16в: two purchases - the bought one greyed, «Начать подъём», the keys say two.
	Tuning.add_modifier(SOURCE, &"meta/purchases", Tuning.Op.SET, 2.0)
	MetaStore.add_scrap(100)
	_director.begin(6012)
	await physics_frames(1)
	check(screen.get_text().contains("покупок за забег: 2"), "the keys: two a run")
	check(screen.buy_hp(), "the health")
	check(screen.visible, "§8в.16в open after it")
	check(screen.hp_button().disabled and screen.hp_button().text.contains("куплено"), "bought: grey, «куплено»")
	check(not screen.module_button().disabled, "the module still")
	check_eq(screen.nothing_button().text, Strings.of(BeforeClimbScreen.START_TEXT), "«Начать подъём»")
	check(screen.skip(), "started")
	check(not screen.visible, "closed")
	return true
