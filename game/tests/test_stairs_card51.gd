## Task 51.7 (the author on build task-50, told the stairs' +50 and the stash's +50
## both come after a boss: «тогда схрон как бы и не нужен, я думал что там сразу
## новый уровень»; the lead): one room between the tiers - the stairs; the stash off
## by default (`stash/on` 0, the room behind the knob). Its card stays: the choice of
## three, none under «отлаженная» (§8яу.27), lies on the stairs; their way up leads
## to the tier's room 1; the run's record keeps the choice with the place's type
## `stairway`. With the stash on (1) the card lies in it and none on the stairs.
extends TestCase

const SOURCE := &"test_stairs_card51"
const MAIN_SCENE := preload("res://main.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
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


## The code's default, not TestCase's pin (which is 0 as well): the knob is left alone.
func pinned() -> Dictionary:
	return {&"stash/on": float(preload("res://run/director/stash.gd").TUNING[&"stash/on"])}


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Upgrades.clear()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies (as test_stash49's), two tiers open, the rewards of §8б on.
func _build() -> void:
	for pair: Array in [[&"run/structure", 1.0], [&"run/tiers", 2.0], [&"run/rewards", 1.0], [&"drum/preset", 7.0], [&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0]]:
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


## Tier 1's boss down, her door: the stairs.
func _to_the_stairs(seed: int) -> void:
	_knob(&"run/start_at_boss", 1.0)
	_director.begin(seed)
	await physics_frames(3)
	check_eq(_director.room_type(), TierPlan.BOSS, "control: the Trio's room")
	Events.boss_fell.emit(null)
	await physics_frames(1)
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			break
	await physics_frames(5)
	check(_director.on_stairs(), "control: her door - the stairs")


func test_the_stash_is_off_by_default() -> bool:
	_build()
	await physics_frames(2)
	check_near(Tuning.default_of(&"stash/on"), 0.0, "task 51.7: stash/on 0 by default")
	check(Tuning.has_key(&"stash/on"), "the knob still there (1 brings the stash back)")
	check_near(Tuning.default_of(&"t2/stair_heal"), 0.0, "79.8 the stairs' own heal 0 (was 50): the doctor's «Отдых» alone")
	return true


func test_after_the_boss_the_stairs_their_card_then_room_1() -> bool:
	_build()
	await _to_the_stairs(5171)
	check(_director.rewards_on(), "control: the rewards of §8б on")
	check_eq(_director.room_type(), Tiers.STAIRWAY, "task 51.7: after the boss the stairs")
	check(_director.get_rewards().is_empty(), "no medkit on them")
	var cards := _director.get_upgrade_pickups()
	check_eq(cards.size(), 1, "task 51.7: one card on the stairs")
	if cards.size() != 1:
		return true
	var way := _director.basement_exit()
	check(way != null, "control: the way up")
	if way != null:
		var apart := Enemy.flat(cards[0].global_position).distance_to(Enemy.flat(way.global_position))
		check(apart > UpgradePickup.REACH + 2.0, "the card %.1f m off the way up: E at one is not E at the other" % apart)
	check(_arena.layout.is_free(Vector2(cards[0].position.x, cards[0].position.z), 0.3), "the card on the free floor: %s" % cards[0].position)
	var before := _director.taken_upgrades().size()
	cards[0].taken.emit(cards[0])
	await physics_frames(1)
	var offered := _director.offered_upgrades()
	check_eq(offered.size(), 3, "task 51.7: its choice of three")
	check_eq(_director.state, RunDirector.State.CHOOSE, "the choice open")
	if offered.is_empty():
		return true
	for id in offered:
		var card := Upgrades.card(id)
		# Task 67 (the rarity's guarantee a level): a level higher - a held one +2, a new one at 2.
		check(int(card["level"]) == -1 or int(card["level"]) >= mini(int(card["level_from"]) + 2, 3), "task 67 «%s» on the stairs: a level higher (%d from %d)" % [card["title"], card["level"], card.get("level_from", 0)])
	check(offered.any(func(id: StringName) -> bool: return int(Upgrades.card(id)["level"]) >= 2), "control: a card of a level on it")
	check(_director.take_upgrade(offered[0]), "one taken")
	await physics_frames(1)
	check_eq(_director.state, RunDirector.State.CLEARED, "back on the stairs")
	check(_director.on_stairs(), "the stairs still")
	check(_director.get_upgrade_pickups().is_empty(), "no second card")
	check_eq(_director.taken_upgrades().size(), before + 1, "the run's cards one more")
	# The way up: the tier's room 1, no stash.
	_director.basement_talk().exit_asked.emit()
	await physics_frames(5)
	check(_director.room_type() != Tiers.STASH, "task 51.7: no stash behind the way up")
	check_eq([_director.run.level, _director.run.room], [2, 1], "task 51.7: the stairs' way up - tier 2's room 1")
	check(TierPlan.FIGHTING.has(_director.room_type()), "a fighting room: %s" % _director.room_type())
	check(_director.get_upgrade_pickups().is_empty(), "a card left on the stairs is gone with them")
	return true


func test_with_the_stash_on_its_card_is_in_it_alone() -> bool:
	_knob(&"stash/on", 1.0)
	_build()
	await _to_the_stairs(5172)
	check(_director.get_upgrade_pickups().is_empty(), "task 51.7 stash/on 1: no card on the stairs")
	_director.basement_talk().exit_asked.emit()
	await physics_frames(5)
	check_eq(_director.room_type(), Tiers.STASH, "stash/on 1: the stash behind the way up")
	check_eq(_director.get_upgrade_pickups().size(), 1, "its card in it - one in all")
	check_eq(_director.get_rewards().size(), 1, "and its medkit")
	return true


## The real scene (run/start_tier 2's stairs): the card taken by E's signal, the
## run's record keeps the choice with the place's type `stairway`.
func test_the_record_keeps_the_stairs_choice() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"run/rewards", 1.0], [&"drum/preset", 7.0]]:
		_knob(pair[0], pair[1])
	MetaPerks.open_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 5173)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	check(director.on_stairs(), "control: the stairs")
	var cards := director.get_upgrade_pickups()
	check_eq(cards.size(), 1, "task 51.7: the card on the real stairs")
	if cards.size() != 1:
		return true
	cards[0].taken.emit(cards[0])
	await physics_frames(1)
	var offered := director.offered_upgrades()
	check_eq(offered.size(), 3, "control: its three")
	if offered.is_empty():
		return true
	check(director.take_upgrade(offered[0]), "control: one taken")
	await physics_frames(2)
	var record: Dictionary = (_scene.get(&"run_log") as RunLog).snapshot()
	var choices: Array = (record.get("tier", {}) as Dictionary).get("choices", [])
	check(not choices.is_empty(), "control: the record's choices: %s" % [record.keys()])
	if not choices.is_empty():
		var last: Dictionary = choices[-1]
		check_eq([String(last.get("kind", "")), String(last.get("type", "")), int(last.get("room", -1))], ["upgrade", "stairway", 0], "task 51.7: the record - an upgrade's choice on the stairway, room 0")
		check_eq(String(last.get("taken", "")), String(offered[0]), "the taken card")
	return true
