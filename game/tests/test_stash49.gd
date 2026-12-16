## Task 49.P3 (the author: «между ярусами предлагаю добавить комнату, назвать «Схрон» —
## там аптечка на 50 хп + лишняя карта улучшений»; the lead's reading): after a tier's
## boss and its stairs, before the next tier's room 1 - the stash: its own type, no
## enemy, «Схрон» on the place line; a medkit (E: +50 health, never over the maximum,
## one) and one card (the choice of three as after a room's reward); its door on to
## room 1. Off (stash/on 0) the stairs lead to room 1 as before.
extends TestCase

const SOURCE := &"test_stash49"
const MAIN_SCENE := preload("res://main.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _rooms: Array[Dictionary] = []
var _scene: Node


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func pinned() -> Dictionary:
	return {&"stash/on": 1.0}


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies (as test_tiers'), two tiers open.
func _build() -> void:
	for pair: Array in [[&"run/structure", 1.0], [&"run/tiers", 2.0], [&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0]]:
		_knob(pair[0], pair[1])
	MetaPerks.open_tier(2)
	_arena = add_node(Arena.new()) as Arena
	_player = add_node(PlayerStub.new()) as PlayerStub
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая")}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_rooms = []
	_director.room_started.connect(func(info: Dictionary) -> void: _rooms.append(info))


func _take_door() -> void:
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await physics_frames(3)
			return
	failures.append("no open door")


## Tier 1's boss down, her door, the stairs, E at their way up.
func _to_the_stash(seed: int) -> void:
	_knob(&"run/start_at_boss", 1.0)
	_director.begin(seed)
	await physics_frames(3)
	check_eq(_director.room_type(), TierPlan.BOSS, "control: the Trio's room")
	Events.boss_fell.emit(null)
	await physics_frames(1)
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs(), "control: her door - the stairs")
	_director.basement_talk().exit_asked.emit()
	await physics_frames(4)


func test_after_the_boss_and_the_stairs_the_stash_then_tier_2() -> bool:
	_build()
	await _to_the_stash(4931)
	check(_director.room_type() == Tiers.STASH, "49.P3 E at the stairs' way up: the stash")
	check_eq(_director.room_type(), Tiers.STASH, "its own type")
	check(not _director.on_stairs(), "off the stairs")
	check_eq(_director.run.level, 2, "on tier 2")
	check_eq(_director.run.room, 0, "before its room 1")
	check_eq(_director.state, RunDirector.State.CLEARED, "no fight")
	check(_waves.get_enemies().is_empty(), "no enemy")
	check(not _director.is_rest_room(), "no rest either")
	check_eq(_rooms[-1].get("type"), Tiers.STASH, "room_started: the stash's type")
	check_eq(String(_rooms[-1].get("kind", "")), "stash", "the record's kind its own")
	check_eq(_arena.layout.id, StashRoom.ID, "its own room")
	var open := _arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check_eq(open.size(), 1, "one door on")
	await _take_door()
	await physics_frames(2)
	check(_director.room_type() != Tiers.STASH, "out of it")
	check_eq(_director.run.level, 2, "tier 2")
	check_eq(_director.run.room, 1, "49.P3 its door: tier 2's room 1")
	check(TierPlan.FIGHTING.has(_director.room_type()), "a fighting room: %s" % _director.room_type())
	return true


func test_the_medkit_50_never_over_the_maximum_and_one() -> bool:
	_build()
	await _to_the_stash(4932)
	var rewards := _director.get_rewards()
	check_eq(rewards.size(), 1, "49.P3 one medkit")
	if rewards.size() != 1:
		return true
	var medkit := rewards[0]
	check_eq(medkit.reward, TierRewards.HEAL, "a heal")
	check_near(medkit.amount, 50.0, "+50", 0.001)
	check_eq(medkit.title(), Strings.of(StashRoom.MEDKIT_KEY) % 50, "titled «Аптечка +50»")
	check(Strings.of(StashRoom.MEDKIT_KEY).begins_with("Аптечка"), "its key's words: %s" % Strings.of(StashRoom.MEDKIT_KEY))
	# The author: «сделай такую же модель, как у карты» - the card's parcel, its light.
	var looks: Array = []
	for pickup: Node3D in [medkit, _director.get_upgrade_pickups()[0] if not _director.get_upgrade_pickups().is_empty() else null]:
		var find := pickup.get_node_or_null(^"Find") if pickup != null else null
		var light := find.get_node_or_null(^"FloorLight") as OmniLight3D if find != null else null
		var model := find.get_node_or_null(^"Model") if find != null else null
		looks.append([light.light_color if light != null else Color.BLACK, model.get_meta(&"find", "") if model != null else ""])
	check(looks[0] == looks[1] and looks[0][0] != Color.BLACK, "49.P3 the medkit the card's look: %s and %s" % [looks[0], looks[1]])
	var health := _player.health
	health.apply_hit(HitInfo.make(30.0, HitInfo.KIND_MELEE))
	var before := health.hp
	check_near(before, 70.0, "control: 70 of 100", 0.5)
	medkit.taken.emit(medkit)
	await physics_frames(2)
	check_near(health.hp, health.max_hp, "49.P3 +50 from 70: 100, never over the maximum", 0.5)
	check(_director.get_rewards().is_empty(), "one: gone once taken")
	# The card is no reward: it stays.
	check_eq(_director.get_upgrade_pickups().size(), 1, "the card still there")
	return true


func test_one_card_the_choice_of_three() -> bool:
	_build()
	await _to_the_stash(4933)
	var cards := _director.get_upgrade_pickups()
	check_eq(cards.size(), 1, "49.P3 one card")
	if cards.size() != 1:
		return true
	var rewards := _director.get_rewards()
	if not rewards.is_empty():
		var apart := Enemy.flat(rewards[0].global_position).distance_to(Enemy.flat(cards[0].global_position))
		check(apart > RewardPickup.REACH + UpgradePickup.REACH, "the medkit %.1f m off the card: one E takes one" % apart)
	var before := _director.taken_upgrades().size()
	cards[0].taken.emit(cards[0])
	await physics_frames(1)
	var offered := _director.offered_upgrades()
	check_eq(offered.size(), 3, "49.P3 its choice of three, as after a room's reward")
	check_eq(_director.state, RunDirector.State.CHOOSE, "the choice open")
	if offered.is_empty():
		return true
	# Task 67 (the lead: the choice after a boss is the stash's card): a level higher -
	# a held one +2, a new one at 2.
	for id in offered:
		var card := Upgrades.card(id)
		check(int(card["level"]) == -1 or int(card["level"]) >= mini(int(card["level_from"]) + 2, 3), "task 67 «%s» in the stash: a level higher (%d)" % [card["title"], card["level"]])
	check(offered.any(func(id: StringName) -> bool: return int(Upgrades.card(id)["level"]) >= 2), "control: a card of a level on it")
	check(_director.take_upgrade(offered[0]), "one taken")
	await physics_frames(1)
	check_eq(_director.state, RunDirector.State.CLEARED, "back in the stash")
	check(_director.get_upgrade_pickups().is_empty(), "no second card")
	check_eq(_director.taken_upgrades().size(), before + 1, "the run's cards one more")
	return true


func test_off_the_stairs_lead_to_room_1_as_before() -> bool:
	_knob(&"stash/on", 0.0)
	_build()
	await _to_the_stash(4934)
	check(_director.room_type() != Tiers.STASH, "stash/on 0: no stash")
	check_eq(_director.run.room, 1, "the stairs' way up: room 1 as before")
	return true


## The real scene: run/start_tier 2's stairs, E at the way up - «Схрон» on the place
## line, the medkit's E by it.
func test_the_real_scene_names_it_on_the_place_line() -> bool:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/start_tier", 2.0)
	MetaPerks.open_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4935)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var overlay: RunOverlay = _scene.get(&"overlay")
	check(director.on_stairs(), "control: the stairs")
	var way := director.basement_exit()
	check(way != null, "control: the way up")
	if way == null:
		return true
	var player: Node3D = _scene.get(&"player")
	player.call(&"teleport", way.exit_from())
	await physics_frames(3)
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(6)
	check(director.room_type() == Tiers.STASH, "49.P3 E: the stash")
	check_eq(overlay.hud.get_room_text(), Strings.of(StashRoom.NAME_KEY), "«Схрон» on the place line")
	check_eq(Strings.of(StashRoom.NAME_KEY), "Схрон", "its key's word")
	var medkit := director.get_rewards()[0] if not director.get_rewards().is_empty() else null
	check(medkit != null, "control: the medkit")
	if medkit != null:
		player.call(&"teleport", medkit.global_position + Vector3(0.0, 0.0, 0.8))
		await physics_frames(3)
		check(medkit.is_hint_visible(), "its E as any thing's on the floor")
	return true
