## Rules §8яяг: the chambers' own passives in a fight, on the game's defaults: «Воронка» draws to the hero, «Дозаправка»
## gives half the recharge back.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player
var _rig: Stage.DrumRig


func _stage(ids: Array[StringName]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	LoopDrum.start(_rig.drum, 5, ids)


func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


## Where a shot of the wave leaves an enemy that stood 4.5 m off.
func _after_the_wave(ids: Array[StringName]) -> float:
	_stage(ids)
	var enemy := _creep(Vector3(0.0, 0.0, -4.5))
	await physics_frames(2)
	enemy.stun(5.0)
	check(_rig.drum.fire(), "the shot")
	await seconds(0.7)
	check(enemy.health.hp < enemy.health.max_hp, "wounded")
	return Shot.flat(enemy.global_position - _player.global_position).length()


func test_the_funnel_draws_to_the_hero() -> bool:
	check(await _after_the_wave([&"wave"]) > 4.6, "control: the wave alone throws off")
	check_near(await _after_the_wave([&"wave", &"wave_pull"]), 1.2, "drawn to 1.2 m of him", 0.4)
	return true


## What is left of the recharge right after a flight through `count` creeps of 1 health.
func _left_after(count: int, ids: Array[StringName]) -> float:
	_stage(ids)
	for index in count:
		_creep(Vector3(0.0, 0.0, -2.0 - index * 1.5), 1.0)
	_creep(Vector3(0.0, 0.0, -7.0))
	await physics_frames(2)
	check(_rig.drum.fire(), "the shot")
	await seconds(0.6)
	return _rig.drum.cooldown_left() / _rig.drum.cooldown_total()


func test_the_refill_gives_its_share_back_once_a_shot() -> bool:
	var ids: Array[StringName] = [&"lunge", &"lunge_refund"]
	var none := await _left_after(0, ids)
	var one := await _left_after(1, ids)
	var three := await _left_after(3, ids)
	check_near(none - one, 0.4, "one killed: 40 % of the recharge back", 0.03)
	check_near(three, one, "three killed: the same, once a shot", 0.03)
	check_near(await _left_after(3, [&"lunge"] as Array[StringName]), none, "control: without it nothing back", 0.03)
	return true


## The effect lives while the drum holds it and its chamber.
func test_no_effect_without_its_chamber() -> bool:
	_stage([&"wave", &"lunge_refund", &"wave_pull"])
	await physics_frames(2)
	check(_rig.passives.acting(&"wave_pull") != null, "its chamber there: at work")
	check(_rig.passives.acting(&"lunge_refund") == null, "another chamber's: not")
	return true


## The words of its row are true: each chamber's own passive hears every word it takes and no other.
func test_the_words_of_every_row_are_true() -> bool:
	for chamber: StringName in ModuleDb.OWN_ROWS:
		_stage([chamber] as Array[StringName])
		for id in ModuleDb.own_passives(chamber):
			_rig.drum.drum.setup_augments(chamber, [id] as Array[StringName])
			Events.drum_changed.emit()
			var effect := _rig.passives.acting(id)
			check(effect != null, "%s at work" % id)
			if effect != null:
				check_eq(effect.wrong_words(), PackedStringArray(), "%s: its row's words" % id)
	return true


## Rules §8яяг.18: a passive works on a boss as on anyone - none keeps a number for bosses alone.
func test_no_passive_has_a_number_for_bosses() -> bool:
	for id in ModuleDb.own_passives():
		for key: StringName in PassiveEffect.of(id).tuning:
			for word: String in ["boss", "heavy", "unmoved"]:
				check(not key.contains(word), "`%s`: a boss as anyone" % key)
	return true
