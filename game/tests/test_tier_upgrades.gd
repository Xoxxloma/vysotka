## Rules §8б.13-17, §8б.22: an upgrade after every second cleared fighting room, at the free point nearest the
## centre; E opens a choice of three (none at its top or a cap), the one taken on its knobs for the run; the
## elites past the augmentations give one each; the pause lists them; the boss walks off the hero's base speed.
extends TestCase

const SOURCE := &"test_tier_upgrades"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const META := "user://test_tier_upgrades_meta.cfg"
## The knobs the tests set the base of (put back after each), with their owners' defaults.
const BASES: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0, &"run/rewards": 1.0, &"reward/punch_max": 0.3, &"aug/per_tier": 2.0,
}

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _drum: DrumController
var _offers: Array = []
var _bases: Dictionary = {}


## The hero's stand-in: its health follows player/max_hp as the hero's does.
class PlayerStub:
	extends "res://tests/stubs/hero_stub.gd"

	func _init() -> void:
		super(Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"]))
		health.hp = health.max_hp

	func _ready() -> void:
		Tuning.value_changed.connect(_on_tuning)

	func _exit_tree() -> void:
		Tuning.value_changed.disconnect(_on_tuning)

	func _on_tuning(key: StringName, value: float) -> void:
		if key == &"player/max_hp":
			health.set_max_hp(value, true)


## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
## §8яс.14: step 1 (`upgrade/styles_step` 1; the game's is 2) - the test of step 1's caps, pool or chambers
## (§8яс.10: step 2 has no caps, its own cards and augments).
## §8яь.5: the cards' and the modules' levels grow up to the opening's stage - the test's levels 1-3 and
## crossings at stage 4, every one open.
func pinned() -> Dictionary:
	return {&"upgrade/power": 1.0, &"upgrade/styles_step": 1.0, &"meta/unlock_stage": 4.0}


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	for key: StringName in _bases:
		Tuning.set_value(key, _bases[key])
	_bases.clear()
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _set_base(key: StringName, value: float) -> void:
	if not _bases.has(key):
		_bases[key] = Tuning.base(key, BASES[key])
	Tuning.set_value(key, value)


func _build(fists: Fists = null) -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	_set_base(&"run/rewards", 1.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	if fists != null:
		var mount := Node3D.new()
		mount.name = "WeaponMount"
		_player.add_child(mount)
		fists.name = "Fists"
		mount.add_child(fists)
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
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.UPGRADE_CHOICE:
			_offers.append(offer.options()))
	_director.begin(8008)
	await physics_frames(3)


func _enter(type: StringName) -> void:
	var plan := _director.plan()
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.start_room()
	await physics_frames(3)


func _clear() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)


## Waits till `count` enemies of the room are in (their way in takes a moment).
func _await_enemies(count: int) -> void:
	for step in 600:
		if _waves.alive_count() >= count:
			return
		await physics_frames(1)


func _take_pickup(index: int = 0) -> void:
	var pickups := _director.get_upgrade_pickups()
	if index < pickups.size():
		pickups[index].taken.emit(pickups[index])
	await physics_frames(1)


func test_an_upgrade_after_every_second_fighting_room_and_the_scrap_of_each() -> bool:
	await _build()
	check(_director.rewards_on(), "control: «Шаг 3», run/rewards 1 - §8б")
	var rows: Array = []
	for type: StringName in [Tiers.SKIRMISH, Tiers.FIGHT, Tiers.HORDE, Tiers.ELITE]:
		var scrap_before := _director.run.scrap
		await _enter(type)
		await _clear()
		rows.append([String(type), _director.run.scrap - scrap_before, _director.get_upgrade_pickups().size(), _director.get_rewards().size()])
		_director.services.purchases.drop_pickups()
	check_eq(rows, [["skirmish", 5, 0, 0], ["fight", 10, 1, 0], ["horde", 15, 0, 0], ["elite", 20, 1, 0]],
		"§8б.17 the scrap 5/10/15/20, §8б.13 an upgrade after the 2nd and the 4th, no choice of §8а: [type, scrap, upgrades, rewards]")
	await _enter(Tiers.REST)
	check_eq(_director.run.fighting_cleared, 4, "a rest is no fighting room")
	check(_director.get_upgrade_pickups().is_empty(), "and lays nothing")
	return true


## §8б.13: at the free point nearest the centre - the centre may be a
## kitchen's island or its partition; the point the camera sees (no wall south of
## it, the camera's side), so it is not hidden behind the partition.
func test_the_upgrade_lies_at_the_free_point_nearest_the_centre() -> bool:
	await _build()
	_director.run.fighting_cleared = 1
	await _enter(Tiers.FIGHT)
	await _clear()
	var pickups := _director.get_upgrade_pickups()
	check_eq(pickups.size(), 1, "one upgrade")
	if pickups.is_empty():
		return true
	var at := Vector2(pickups[0].position.x, pickups[0].position.z)
	check(_arena.layout.is_free(at, 0.45), "on free floor: %s" % at)
	check(RunDirector.Services.RewardsPart.seen(_arena.layout, at), "seen: no wall south of it for %s m" % RunDirector.Services.RewardsPart.UPGRADE_SEEN)
	check(at.length() <= _arena.nav.nearest_open(Vector2.ZERO).length() + RunDirector.Services.RewardsPart.UPGRADE_SEEN + 1.0, "by the centre: %s" % at)
	# A partition across the centre: south of it, by it; an island over the centre:
	# south of it too.
	# A thin wall 1 m south of the centre hides the centre itself: south of it too.
	var rows: Array = [[Rect2(-6.0, -0.4, 12.0, 0.8), 0.4], [Rect2(-2.0, -1.5, 4.0, 3.0), 1.5], [Rect2(-6.0, 1.0, 12.0, 0.3), 1.3]]
	for row: Array in rows:
		var layout := RoomLayout.new()
		layout.size = Vector2(16.0, 12.0)
		layout.obstacles = [row[0]] as Array[Rect2]
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		_director.ctx.arena = arena
		var spot := _director.upgrade_spot(Vector2.ZERO)
		var edge: float = row[1]
		check(layout.is_free(spot, 0.45) and spot.y > edge and spot.y < edge + 1.5 and absf(spot.x) < 0.01, "%s over the centre: south of it, by it - %s" % [row[0], spot])
	# An L (corridor_l): the centre in its inner block; the point by the block's
	# north wall is hidden behind it - the nearest the camera sees instead.
	var corner := RoomLayout.new()
	corner.size = Vector2(30.0, 24.0)
	corner.obstacles = [Rect2(-7.0, -5.0, 22.0, 17.0)] as Array[Rect2]
	var l_arena := Arena.new()
	l_arena.layout = corner
	add_node(l_arena)
	_director.ctx.arena = l_arena
	var hidden_spot := _director.upgrade_spot(Vector2.ZERO)
	check(corner.is_free(hidden_spot, 0.45) and RunDirector.Services.RewardsPart.seen(corner, hidden_spot) and hidden_spot.length() <= RunDirector.Services.RewardsPart.UPGRADE_SEARCH + 0.5, "an L: the nearest point of the corridor the camera sees - %s" % hidden_spot)
	check(not RunDirector.Services.RewardsPart.seen(corner, Vector2(0.0, -5.75)), "control: the point by the block's wall is hidden behind it")
	_director.ctx.arena = _arena
	return true


func test_e_opens_the_choice_of_three_and_the_one_taken_lies_on_its_knobs() -> bool:
	await _build()
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_director(_director)
	_director.run.fighting_cleared = 1
	await _enter(Tiers.FIGHT)
	await _clear()
	await _take_pickup()
	check_eq(_director.state, RunDirector.State.CHOOSE, "§8б.13 E: the choice")
	check(tree.paused, "the game stands still")
	check_eq(_offers.size(), 1, "one offer")
	var ids: Array[StringName] = _offers[0] if not _offers.is_empty() else [] as Array[StringName]
	check_eq(ids.size(), 3, "§8б.14 three")
	var unique := {}
	for id in ids:
		unique[id] = true
	check_eq(unique.size(), 3, "different: %s" % [ids])
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "the cards on the screen")
	if not ids.is_empty():
		check((overlay.screen(&"cards") as CardChoiceScreen).get_text().contains("«%s»" % Upgrades.title_of(ids[0])), "its name in «ёлочки»")
	var absent := StyleCards.offered_ids(1).filter(func(id: StringName) -> bool: return not ids.has(id))
	check(absent.is_empty() or not _director.services.rewards.take_upgrade(absent[0]), "one not on offer: no")
	var cards: Array[CardChoiceScreen] = [(overlay.screen(&"cards") as CardChoiceScreen)]
	var press := InputEventKey.new()
	press.physical_keycode = KEY_2
	press.keycode = KEY_2
	press.pressed = true
	Input.parse_input_event(press)
	await frames(2)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_2
	release.keycode = KEY_2
	Input.parse_input_event(release)
	await frames(1)
	if ids.size() >= 2:
		check_eq(_director.run.upgrades.get(ids[1], 0), 1, "2 on the screen: the second taken")
	check(not cards[0].is_open(), "the screen closed")
	check_eq(_director.state, RunDirector.State.CLEARED, "back in the cleared room")
	check(not tree.paused, "the game goes on")
	check(_director.get_upgrade_pickups().is_empty(), "the upgrade is gone")
	if ids.size() >= 2:
		var knob := _knob_of(ids[1])
		# The recuperator and the nanorem act in the director: no knob of theirs.
		check(Tuning.has_modifiers(knob) or String(knob).begins_with("upgrade/"), "on its knob: %s" % [ids])
	# The same seed, the same room: the same three.
	var again := Upgrades.draw({}, _director.run.rng(RunState.STREAM_UPGRADE))
	check_eq(again, ids, "drawn by the run's seed")
	return true


func _knob_of(id: StringName) -> StringName:
	match id:
		&"serum":
			return &"player/max_hp"
		&"karepin":
			return &"fists/damage_scale"
		&"servo":
			return &"fists/range"
		&"synapse":
			return &"player/dash_charges"
		&"reflex":
			return &"fists/interval"
		&"thrust":
			return &"player/speed"
		&"tupolin":
			return &"player/dash_speed"
		&"hydraulics":
			return &"player/knockback_scale"
		&"tsiatim":
			return &"drum/cooldown"
		&"damper":
			return &"player/damage_taken_scale"
		&"n7":
			return &"psy/held_per"
		&"nobrakes":
			return &"psy/fists_per"
	return StringName("upgrade/" + String(id))


## Rules §8б.16: each upgrade on its knob, as the table says; gone with clear().
func test_each_upgrade_changes_its_knob_as_the_table_says() -> bool:
	Upgrades.clear()
	_set_base(&"drum/cooldown", 6.0)
	var keys: Array[StringName] = [
		&"player/max_hp", &"fists/damage_scale", &"fists/range", &"player/dash_charges", &"fists/interval",
		&"fists/finisher_recovery", &"player/speed", &"player/dash_speed", PlayerDamage.KNOCKBACK_KEY, &"drum/cooldown",
		&"player/damage_taken_scale", &"psychosis/gain_scale", PlayerDamage.SCALE_KEY, &"psy/held_per", &"psy/fists_per",
	]
	var defaults: Dictionary[StringName, float] = {
		&"fists/damage_scale": 1.0, &"fists/range": 2.2, &"fists/interval": 0.28, &"fists/finisher_recovery": 0.45,
		&"player/speed": 7.0, &"player/dash_speed": 17.5, &"player/max_hp": 100.0, &"player/dash_charges": 1.0,
		&"player/damage_taken_scale": 1.0, &"psychosis/gain_scale": 1.0, PlayerDamage.KNOCKBACK_KEY: 1.0,
		PlayerDamage.SCALE_KEY: 1.0, &"drum/cooldown": 6.0, &"psy/held_per": 0.0, &"psy/fists_per": 0.0,
	}
	var before: Dictionary = {}
	for key in keys:
		before[key] = Tuning.f(key, defaults[key])
	# A card at a level (the numbers the cards' table at power 1).
	var expect := func(id: StringName, level: int, key: StringName, value: float) -> void:
		Upgrades.apply({id: level})
		check_near(Tuning.f(key, defaults[key]), value, "%s ур. %d: %s" % [id, level, key])
		Upgrades.clear()
	expect.call(&"serum", 2, &"player/max_hp", before[&"player/max_hp"] + 50.0)
	expect.call(&"karepin", 1, &"fists/damage_scale", before[&"fists/damage_scale"] + 0.15)
	expect.call(&"servo", 1, &"fists/range", 2.6)
	expect.call(&"servo", 3, &"fists/range", 3.0)
	expect.call(&"synapse", 2, &"player/dash_charges", before[&"player/dash_charges"] + 2.0)
	expect.call(&"reflex", 1, &"fists/interval", before[&"fists/interval"] / 1.2)
	expect.call(&"reflex", 2, &"fists/finisher_recovery", before[&"fists/finisher_recovery"] / (1.0 + 0.55 / 1.5))
	expect.call(&"thrust", 1, &"player/speed", before[&"player/speed"] * 1.1)  # upgrade/thrust
	expect.call(&"tupolin", 1, &"player/dash_speed", before[&"player/dash_speed"] * (1.0 + 0.5 / 1.5))
	expect.call(&"hydraulics", 1, PlayerDamage.KNOCKBACK_KEY, 1.2)
	expect.call(&"hydraulics", 3, PlayerDamage.KNOCKBACK_KEY, 1.4)
	expect.call(&"tsiatim", 1, &"drum/cooldown", 6.0 * 0.867)
	expect.call(&"damper", 2, &"player/damage_taken_scale", before[&"player/damage_taken_scale"] * (1.0 - 0.35 / 1.5))
	# §8яу.18: the fourth style's two - rates a unit of psychosis over the floor.
	expect.call(&"n7", 1, &"psy/held_per", 0.02 / 1.5)
	expect.call(&"nobrakes", 1, &"psy/fists_per", 0.005)
	expect.call(&"nobrakes", 1, &"psychosis/gain_scale", 1.0)
	Upgrades.apply({&"n7": 2, &"nobrakes": 2})
	check_near(Tuning.f(&"psy/held_per", 0.0), 0.02, "81.3 Н-7 ур. 2: +3 % a unit in the game")
	check_near(Tuning.f(&"psy/fists_per", 0.0), 0.01, "«Без тормозов» ур. 2: +6 % for 4 in the game")
	Upgrades.clear()
	for key in keys:
		check_near(Tuning.f(key, defaults[key]), before[key], "clear(): %s as it was" % key)
	# The hero's push follows the knob (§8б.16 «Гидравлика»): every hit he makes.
	Upgrades.apply({&"hydraulics": 1})
	check_near(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 12.0).knockback, 12.0 * 1.2, "a hit of the hero pushes 1.2 times (ур. 1)")
	Upgrades.clear()
	check_near(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 12.0).knockback, 12.0, "as it was")
	return true


## Rules §8б.14-15: no upgrade at its top level (the tests' stage 4 - every card to 3),
## none at a cap; «Разгон» on offer.
func test_the_limits_and_the_caps_of_a_choice() -> bool:
	Upgrades.clear()
	_set_base(&"drum/cooldown", 6.0)
	_set_base(&"reward/punch_max", 0.3)
	var offered := Upgrades.candidates({})
	check(offered.has(&"windup"), "44.5 «Разгон» on offer")
	check_eq(offered.size(), StyleCards.offered_ids(1).size(), "every one at first")
	var full := {}
	for id in StyleCards.offered_ids(1):
		full[id] = 9
	check_eq(Upgrades.candidates(full), [] as Array[StringName], "all at their top: none")
	for id: StringName in [&"serum", &"servo", &"synapse"]:
		check(Upgrades.candidates({id: 2}).has(id) and not Upgrades.candidates({id: 3}).has(id), "task 67 «%s»: up to level 3" % id)
	# The fists' cap: +30 % from upgrades.
	_set_base(&"reward/punch_max", 0.2)
	check(Upgrades.candidates({&"karepin": 1}).has(&"karepin"), "0.15 of 0.2: once more")
	Upgrades.apply({&"karepin": 2})
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.2, "§8б.15 never past the cap")
	Upgrades.clear()
	_set_base(&"reward/punch_max", 0.15)
	check(not Upgrades.candidates({&"karepin": 1}).has(&"karepin"), "at the cap: not offered")
	_set_base(&"reward/punch_max", 0.3)
	# The drum's: not under 4 s from a shot to ready.
	_set_base(&"drum/cooldown", 5.0)
	check(Upgrades.candidates({&"tsiatim": 1}).has(&"tsiatim"), "5 s × 0.867 = 4.33: a level more")
	Upgrades.apply({&"tsiatim": 3})
	check_near(Tuning.f(&"drum/cooldown", 5.0), 4.0, "§8б.15 5 × 0.76 = 3.8 - held at 4")
	Upgrades.clear()
	_set_base(&"drum/cooldown", 4.6)
	check(not Upgrades.candidates({&"tsiatim": 1}).has(&"tsiatim"), "4.6 × 0.867 = 3.99: at the cap, not offered")
	return true


## Rules §8б.16: the serum - +25 to the most and a heal of 25; «Без тормозов» -
## since §8яу.18 no psychosis at once («Нанорем»: its own test, §8ж.5).
func test_the_upgrades_that_act_at_once_and_in_a_fight() -> bool:
	await _build()
	_director.run.fighting_cleared = 1
	await _enter(Tiers.FIGHT)
	await _clear()
	_player.health.apply_hit(HitInfo.make(60.0, HitInfo.KIND_MELEE))
	var hp := _player.health.hp
	var most := _player.health.max_hp
	_director.services.rewards.offer_upgrades([&"serum", &"nobrakes", &"nanorem"] as Array[StringName])
	_director.set_state(RunDirector.State.CHOOSE)
	check(_director.services.rewards.take_upgrade(&"serum"), "the serum")
	check_near(_player.health.max_hp, most + 25.0, "§8б.16 +25 to the most")
	check_near(_player.health.hp, minf(hp + 25.0, most + 25.0), "§8яд (task 25): the gain alone, no second heal")
	var before := _drum.psychosis_accumulated()
	_director.services.rewards.offer_upgrades([&"nobrakes"] as Array[StringName])
	_director.set_state(RunDirector.State.CHOOSE)
	check(_director.services.rewards.take_upgrade(&"nobrakes"), "«Без тормозов»")
	check_near(_drum.psychosis_accumulated() - before, 0.0, "§8яу.18 no psychosis at once (the +15 gone)")
	return true


## Rules §8ж.5: «Нанорем» gives back 1 health a second while the
## hero's is under 30 % of the most, up to it and no further; nothing for 3 s
## after a hit; taken twice - up to 50 %; kills heal nothing (§8б.16); what it gave
## the run counts (the run log's, §8ж.6).
func test_the_nanorem_gives_back_under_its_threshold() -> bool:
	await _build()
	await _enter(Tiers.FIGHT)
	await _clear()
	var health := _player.health
	var most := health.max_hp
	var second := Engine.physics_ticks_per_second
	check_near(Upgrades.nanorem_threshold(1), 0.3, "§8ж.5 under 30 %")
	check_near(Upgrades.nanorem_threshold(2), 0.5, "task 67: at level 2 under 50 % (its second copy once)")
	check(not StyleCards.has_knob(&"upgrade/nanorem_kills"), "§8ж.5 the heal for kills gone")
	health.hp = most * 0.2
	await physics_frames(second)
	check_near(health.hp, most * 0.2, "not taken: nothing")
	_director.run.upgrades[&"nanorem"] = 1
	var from := health.hp
	await physics_frames(second)
	check_near(health.hp - from, 1.0, "§8ж.5 1 health a second under 30 %", 0.05)
	health.hp = most * 0.3 - 0.5
	await physics_frames(second)
	check_near(health.hp, most * 0.3, "up to 30 % and no further")
	health.hp = most * 0.5
	await physics_frames(roundi(second * 0.5))
	check_near(health.hp, most * 0.5, "over 30 %: nothing")
	health.hp = most * 0.1 + 1.0
	var hit := HitInfo.make(1.0, HitInfo.KIND_MELEE)
	health.apply_hit(hit)
	# The stub hero: what Player._on_damaged tells of a hit that landed.
	Events.player_hit.emit(hit)
	var hit_at := health.hp
	check_near(hit_at, most * 0.1, "control: the hit took 1")
	await physics_frames(roundi(second * 2.8))
	check_near(health.hp, hit_at, "§8ж.5 a hit: 3 s of nothing")
	await physics_frames(second)
	check(health.hp > hit_at + 0.5, "then it gives back again: %.2f" % (health.hp - hit_at))
	_director.run.upgrades[&"nanorem"] = 2
	health.hp = most * 0.5 - 2.0
	await physics_frames(second * 3)
	check_near(health.hp, most * 0.5, "§8ж.5 taken twice: up to 50 %")
	check(_director.run.nanorem_healed > 3.0, "§8ж.6 what it gave counted: %.2f" % _director.run.nanorem_healed)
	health.hp = most * 0.2
	_director.run.upgrades.erase(&"nanorem")
	return true


## §8ян.7: upgrade/nanorem_room_cap 30 a room at most, not grown by upgrade/power (1.5 and
## 2 alike), anew in the next room; its card says so.
func test_the_nanorem_heals_30_a_room_at_most() -> bool:
	await _build()
	var fights: Array[int] = []
	for room in range(1, _director.plan().size() + 1):
		if _director.plan().type_of(room) == Tiers.FIGHT:
			fights.append(room)
	check(fights.size() >= 2, "control: two fighting rooms in the tier")
	if fights.size() < 2:
		return true
	check_near(Upgrades.tuned(&"upgrade/nanorem_room_cap"), 30.0, "§8ян.7 the knob 30")
	check_eq(StyleCards.trait_of(&"upgrade/nanorem_room_cap"), Knob.NONE, "§8ян.7 not grown by power")
	check(Upgrades.line(&"nanorem").contains(", до 30 за комнату."), "§8ян.7 its card: %s" % Upgrades.line(&"nanorem"))
	# Fast, so the room's 30 comes in a second: taken twice (up to 50 %).
	Tuning.add_modifier(SOURCE, &"upgrade/nanorem_rate", Tuning.Op.SET, 40.0)
	for step: Array in [[fights[0], 1.5], [fights[1], 2.0]]:
		Tuning.add_modifier(SOURCE, CardMarks.POWER, Tuning.Op.SET, float(step[1]))
		_director.run.room = int(step[0])
		_director.start_room()
		await physics_frames(3)
		await _clear()
		_director.run.upgrades[&"nanorem"] = 2
		var health := _player.health
		health.hp = health.max_hp * 0.05
		var from := health.hp
		var given := _director.run.nanorem_healed
		await physics_frames(Engine.physics_ticks_per_second * 3)
		check_near(health.hp - from, 30.0, "§8ян.7 room %d, power %.1f: 30 back, no more (under 50 %% of %.0f)" % [step[0], step[1], health.max_hp], 0.05)
		check_near(_director.run.nanorem_healed - given, 30.0, "§8ж.6 its 30 counted", 0.05)
		_director.run.upgrades.erase(&"nanorem")
	return true


## Rules §8ян.7: upgrade/power 1.5 (its default; TestCase pins 1) on what
## the director does - «Рекуператор» 0.3 × 1.5 s a swing that touched anyone,
## «Нанорем» 1 × 1.5 health a second.
func test_the_power_on_the_recuperator_and_the_nanorem() -> bool:
	Tuning.set_value(&"upgrade/power", 1.5)
	var fists := Fists.new()
	await _build(fists)
	_director.run.upgrades[&"recuperator"] = 1
	await _enter(Tiers.FIGHT)
	# §8ян.7: the loop's recharge `drum/cooldown` x `drum/cooldown_scale`.
	var cooldown := Tuning.f(&"drum/cooldown", 6.0) * Tuning.f(&"drum/cooldown_scale", DrumController.TUNING[&"drum/cooldown_scale"])
	await _await_enemies(1)
	check(_drum.fire(), "control: a shot")
	fists.swing_resolved.emit(1, 0)
	check_near(_drum.cooldown_left(), cooldown - 0.3, "33.8 «Рекуператор» ур. 1 at power 1.5: −0.3 s a swing")
	_director.run.upgrades.erase(&"recuperator")
	await _clear()
	var health := _player.health
	health.hp = health.max_hp * 0.1
	_director.run.upgrades[&"nanorem"] = 1
	var from := health.hp
	await physics_frames(Engine.physics_ticks_per_second)
	check_near(health.hp - from, 1.5, "33.8 «Нанорем» at power 1.5: 1.5 health a second", 0.05)
	_director.run.upgrades.erase(&"nanorem")
	return true


## Rules §8б.7, §8б.10: the first aug/per_tier elites give the container
## of their augmentation, opening it counts; the ones after -
## an upgrade each, besides the every-second one: two then, each its own choice.
func test_the_elites_past_the_augmentations_give_an_upgrade() -> bool:
	await _build()
	_set_base(&"aug/per_tier", 2.0)
	await _enter(Tiers.ELITE)
	await _clear()
	check_eq(_director.get_augment_pickups().size(), 1, "§8б.7 the first elite: the container of its augmentation")
	check(_director.get_upgrade_pickups().is_empty(), "and no upgrade (the 1st fighting room)")
	var pickup := _director.get_augment_pickups()[0]
	pickup.taken.emit(pickup)
	await physics_frames(1)
	check_eq(_director.run.augments_taken, 1, "opened: one of two taken")
	_director.services.rewards.scrap_augments()
	_director.run.augments_taken = 2
	_director.run.fighting_cleared = 2
	await _enter(Tiers.ELITE)
	await _clear()
	check(_director.get_augment_pickups().is_empty(), "§8б.10 the third: no augmentation")
	check_eq(_director.get_upgrade_pickups().size(), 1, "an upgrade (the 3rd fighting room is no second one)")
	_director.run.fighting_cleared = 3
	await _enter(Tiers.ELITE)
	await _clear()
	var both := _director.get_upgrade_pickups()
	check_eq(both.size(), 2, "R-42 the 4th room and an elite past them: two upgrades")
	if both.size() == 2:
		check(both[0].position.distance_to(both[1].position) > 2.0 * UpgradePickup.REACH - 0.5, "apart")
		await _take_pickup(0)
		var first: Array[StringName] = _director.services.rewards.offered_upgrades()
		_director.services.rewards.take_upgrade(first[0])
		await _take_pickup(0)
		check_eq(_director.state, RunDirector.State.CHOOSE, "the second: a choice of its own")
		check_eq(_offers.size(), 2, "two choices")
	return true


## Rules §8б: with run/rewards 0 the rooms reward as §8а.9 did.
func test_without_8b_the_rooms_reward_as_8a_did() -> bool:
	await _build()
	_set_base(&"run/rewards", 0.0)
	check(not _director.rewards_on(), "control: §8а (run/rewards 0)")
	_director.run.fighting_cleared = 1
	await _enter(Tiers.FIGHT)
	await _clear()
	check(_director.get_upgrade_pickups().is_empty(), "no upgrade (run/rewards 0)")
	check(not _director.get_rewards().is_empty(), "§8а.9 the choice after a fight (run/rewards 0)")
	_director.services.rewards.drop_rewards()
	return true


## Rules §8б.13: not taken before the player leaves the room - gone.
func test_an_upgrade_not_taken_is_gone_with_the_room() -> bool:
	await _build()
	_director.run.fighting_cleared = 1
	await _enter(Tiers.FIGHT)
	await _clear()
	check_eq(_director.get_upgrade_pickups().size(), 1, "it lies")
	_director.services.doors.on_door_entered(Door.KIND_NEXT)
	await physics_frames(3)
	check(_director.get_upgrade_pickups().is_empty(), "left: gone")
	check_eq(_director.run.upgrades.size(), 0, "nothing taken")
	return true


## Rules §8б.22: the pause lists the upgrades taken, with the times.
func test_the_pause_lists_the_upgrades_taken() -> bool:
	await _build()
	var pause := PauseOverlay.new()
	add_node(pause)
	pause.set_paused(true)
	# The augmentations line (§8б.22): the drum's, the wave from the start.
	check_eq(pause.get_taken_text(), "Аугментации: «Импульс Гарина»", "no upgrade: the drum's line alone")
	pause.set_paused(false)
	_director.run.upgrades = {&"synapse": 1, &"karepin": 2} as Dictionary[StringName, int]
	pause.set_paused(true)
	check_eq(pause.get_taken_text(), "Улучшения: «Карепин» ×2 · «Синапс»\nАугментации: «Импульс Гарина»", "§8б.22 in the catalog's order, the times")
	# «Прокачка» shows them as cards, the drum's chambers with their modules.
	var build := pause.build_screen()
	check_eq(build.card_ids(), [&"karepin", &"synapse"] as Array[StringName], "§8б.22 the cards: %s" % [build.card_ids()])
	var wave := _drum.drum.module_ids()
	check(not wave.is_empty() and build.chambers().any(func(chamber: Array) -> bool: return chamber[1] == wave[0]),
		"the drum's module in its chamber: %s" % [build.chambers()])
	check_eq(build.chambers().size(), _drum.drum.chamber_count(), "every chamber")
	pause.set_paused(false)
	return true


## Rules §8б.17: the module before the climb - an active augmentation, not the wave.
func test_the_module_before_the_climb_is_not_the_wave() -> bool:
	await _build()
	for attempt in 30:
		var id := _director.tier_module(_director.run.rng(RunState.STREAM_TIER + 3 + attempt), [&"wave"] as Array[StringName])
		check(id != &"wave" and ModuleDb.augment_actives().has(id), "of the pool, not the wave: %s" % id)
	return true


## Rules §7а.3: the boss walks a share of the hero's base speed:
## «Тяга Кораблева» speeds him up, not her.
func test_the_boss_walks_off_the_hero_s_base_speed() -> bool:
	var arena := Arena.new()
	var layout := RoomLayout.new()
	layout.size = Vector2(24.0, 18.0)
	arena.layout = layout
	add_node(arena)
	var hero := PLAYER_SCENE.instantiate() as Player
	hero.position = Vector3(0.0, 0.0, 6.0)
	add_node(hero)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(hero, arena.nav)
	add_node(boss)
	await physics_frames(2)
	var walk: float = boss.walk_speed()
	var hero_speed := Tuning.f(&"player/speed", 7.0)
	Upgrades.apply({&"thrust": 2})
	check_near(Tuning.f(&"player/speed", 7.0), hero_speed * (1.0 + 0.25 / 1.5), "control: «Тяга» ур. 2 on the hero")
	check_near(boss.walk_speed(), walk, "§7а.3 her walk as it was")
	Upgrades.clear()
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		if node != boss and node.has_meta(Boss.TENANT_META):
			node.queue_free()
	return true


## A card taken at the level its choice offered - its number on its knob.
func test_a_card_taken_at_its_offered_level() -> bool:
	await _build()
	_director.run.fighting_cleared = 1
	await _enter(Tiers.FIGHT)
	await _clear()
	var before := Tuning.f(&"fists/damage_scale", 1.0)
	Upgrades.offer_levels(_director.run, {&"karepin": 2})
	_director.services.rewards.offer_upgrades([&"karepin"] as Array[StringName])
	_director.set_state(RunDirector.State.CHOOSE)
	check(_director.services.rewards.take_upgrade(&"karepin"), "control: «Карепин» taken")
	check_eq(_director.run.upgrades.get(&"karepin"), 2, "task 67 taken at «ур. 2»")
	check_near(Tuning.f(&"fists/damage_scale", 1.0) - before, 0.3, "its level 2's +0.3 (power 1)", 0.001)
	check(not _director.has_method(&"refine_choices"), "no «Модернизация» on the taken cards")
	return true
