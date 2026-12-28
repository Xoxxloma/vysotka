## Rules §8яяг: «Гиперболоид»'s own passives, each alone in the drum with it, on the game's defaults - and as many
## at once as the drum holds.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const FIST := 10.0

const BEAM := 40.0
## The chamber's own burn: 4 a second for 5.
const BURN := 20.0
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 3]

var _player: Player
var _rig: Stage.DrumRig
var _run := RunState.new()
## What the beams themselves took of each body (its instance id): a blow of theirs has a way, a burn's has none.
var _struck: Dictionary[int, float] = {}


func cleanup() -> void:
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	super()


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.tag == &"rail" and hit.direction != Vector3.ZERO:
		var body := enemy.get_instance_id()
		var had: float = _struck.get(body, 0.0)
		_struck[body] = had + hit.amount


func _by_beams(enemy: Actor) -> float:
	return _struck.get(enemy.get_instance_id(), 0.0)


## `ids` beside the chamber, the first of them at `level`.
func _stage(ids: Array[StringName], level: int = 1) -> void:
	_struck.clear()
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player, func() -> RunState: return _run)
	var drum: Array[StringName] = [&"rail"]
	LoopDrum.start(_rig.drum, 5, drum + ids)
	for step in range(1, level):
		check(_rig.drum.drum.raise_level(ids[0], 3), "control: `%s` at level %d" % [ids[0], step + 1])
	Events.drum_changed.emit()


func _enemy(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(hp)
	enemy.health.reset()
	return enemy


func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = at


func _lost(enemy: Actor) -> float:
	return enemy.health.max_hp - enemy.health.hp


func _fire() -> void:
	await physics_frames(2)
	check(_rig.drum.fire(), "control: the shot")


func test_the_standing_beam_while_he_punches() -> bool:
	_stage([&"rail_hold"])
	var on_line := _enemy(Vector3(0.0, 0.0, -6.0))
	var before_him := _enemy(Vector3(0.0, 0.0, -1.3))
	await _fire()
	await seconds(0.1)
	check_near(_by_beams(on_line), 13.0, "its first blow at once")
	check((_player.get_node(^"WeaponMount/Fists") as Fists).try_swing(), "he punches while it stands")
	await seconds(1.1)
	check_near(_by_beams(on_line), 52.0, "a second on the line: four of 13")
	check(_by_beams(before_him) >= 52.0 and _lost(before_him) > _by_beams(before_him) + 7.0, "and the punch landed: %.1f" % _lost(before_him))
	await seconds(0.5)
	check_near(_by_beams(on_line), 52.0, "then it is out")
	return true


## What the beams of `ids`, the first at level 3, took of one ahead and one 20 deg aside.
func _at_level_3(ids: Array[StringName]) -> Array[float]:
	_stage(ids, 3)
	var ahead := _enemy(Vector3(0.0, 0.0, -6.0))
	var aside := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(20.0)) * 8.0)
	await _fire()
	await seconds(1.2)
	return [_by_beams(ahead), _by_beams(aside)]


func test_the_standing_beam_and_the_fan_at_level_3() -> bool:
	check_near((await _at_level_3([&"rail_hold"]))[0], 68.0, "four blows of 17")
	check_near((await _at_level_3([&"rail_fan"]))[1], 38.0, "the side beam's 38")
	return true


func test_the_standing_beam_follows_the_aim_no_faster_than_its_turn() -> bool:
	_stage([&"rail_hold"])
	var ahead := _enemy(Vector3(0.0, 0.0, -6.0))
	var at_60 := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(60.0)) * 6.0)
	var behind := _enemy(Vector3(0.0, 0.0, 6.0))
	await _fire()
	_player.set_aim_override(AHEAD.rotated(Vector3.UP, deg_to_rad(60.0)))
	await seconds(1.2)
	check_near(_by_beams(ahead), 13.0, "the beam left it")
	check(_by_beams(at_60) >= 26.0, "and came to the aim, 60 deg off, in half a second: %.0f" % _by_beams(at_60))
	check_near(_lost(behind), 0.0, "nobody behind him")
	return true


func test_the_fan() -> bool:
	_stage([&"rail_fan"])
	var ahead := _enemy(Vector3(0.0, 0.0, -8.0))
	var left := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(20.0)) * 8.0)
	var right := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(-20.0)) * 8.0)
	var at_hand := _enemy(Vector3(0.0, 0.0, -1.0))
	await _fire()
	await physics_frames(2)
	check_near(_lost(ahead), 40.0, "the middle beam as ever")
	for aside: Enemy in [left, right]:
		check_near(_lost(aside), 28.0, "20 deg off: 28")
	check_near(_lost(at_hand), 40.0, "where the three meet a body takes one, the middle one")
	return true


## What the wall alone took of one thrown by the beam.
func _against_a_wall(ids: Array[StringName]) -> float:
	_stage(ids)
	var enemy := _enemy(Vector3(0.2, 0.0, -6.0))
	_wall(Vector3(2.7, 1.0, -6.0), Vector3(0.5, 2.0, 6.0))
	await _fire()
	await seconds(0.8)
	return _lost(enemy) - _by_beams(enemy)


func test_the_push_throws_into_the_wall() -> bool:
	check(await _against_a_wall([]) < 5.0, "control: the plain beam does not push")
	check(await _against_a_wall([&"rail_push"]) >= 30.0, "2 m off the wall: the wall's blow too")
	return true


## What each of three on the line lost in the end.
func _burnt(ids: Array[StringName], level: int = 1) -> Array[float]:
	_stage(ids, level)
	var struck: Array[Enemy] = []
	for index in 3:
		struck.append(_enemy(Vector3(0.0, 0.0, -3.0 - 2.0 * index)))
	await _fire()
	await seconds(6.0)
	var out: Array[float] = []
	for enemy in struck:
		out.append(_lost(enemy))
		enemy.queue_free()
	return out


func test_the_beam_leaves_a_burn() -> bool:
	for lost in await _burnt([]):
		check_near(lost, BEAM + BURN, "the beam, then 4 a second for 5 on each it struck", 0.1)
	return true


## One burn of the chamber's on a body: the passive's stands in the place of its own.
func test_the_harder_burn_in_place_of_the_chamber_s() -> bool:
	for level in LEVELS:
		for lost in await _burnt([&"rail_burn"], level):
			check_near(lost, BEAM + (30.0 if level == 1 else 50.0), "level %d: the beam, then 6 or 10 a second for 5" % level, 0.1)
	return true


func _left_after(ids: Array[StringName], count: int, level: int = 1) -> float:
	_stage(ids, level)
	for index in count:
		_enemy(Vector3(0.0, 0.0, -3.0 - 2.0 * index))
	await _fire()
	return _rig.drum.cooldown_left()


func test_the_refund() -> bool:
	var ids: Array[StringName] = [&"rail_refund"]
	var one := await _left_after(ids, 1)
	check_near(one, await _left_after([], 1), "one on the line: nothing back")
	check_near(one - await _left_after(ids, 2), 1.0, "two: 1.0 s back")
	check_near(one - await _left_after(ids, 3), 1.0, "three: as much")
	check_near(one - await _left_after(ids, 2, 3), 1.5, "level 3: 1.5 s back")
	return true


## The seconds given back while the repeat of «Дублёр»'s shot (its every fourth) strikes.
func _back_by_the_repeat(ids: Array[StringName]) -> float:
	_stage(ids)
	for index in 2:
		_enemy(Vector3(0.0, 0.0, -3.0 - 2.0 * index), 5000.0)
	await _fire()
	for shot in 3:
		await seconds(1.2)
		_rig.drum.cut_cooldown(INF)
		check(_rig.drum.fire(), "control: shot %d" % (shot + 2))
	await seconds(0.4)
	var before := _rig.drum.cooldown_left()
	await seconds(0.55)
	return before - _rig.drum.cooldown_left() - 0.55


func test_the_refund_once_a_shot_while_a_beam_and_its_repeat_strike_in_turns() -> bool:
	_run.upgrades = {ShooterEffects.DOUBLER: 1}
	var plain := await _back_by_the_repeat([&"rail_refund"])
	check_near(plain, 1.0, "control: the repeat of a plain beam pays its own", 0.1)
	var standing := await _back_by_the_repeat([&"rail_refund", &"rail_hold"])
	check_near(standing, plain, "standing beams strike in turns: no more than that", 0.1)
	return true


func test_a_standing_beam_stays_in_its_room() -> bool:
	_stage([&"rail_hold"])
	var enemy := _enemy(Vector3(0.0, 0.0, -6.0))
	await _fire()
	await seconds(0.1)
	check_near(_by_beams(enemy), 13.0, "control: its first blow")
	_rig.effects.reset_history()
	await seconds(1.2)
	check_near(_by_beams(enemy), 13.0, "a new room: it is out")
	return true


func _boss(at: Vector3) -> Boss:
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.position = at
	add_node(boss)
	boss.health.set_max_hp(5000.0)
	boss.health.reset()
	return boss


func test_a_boss_stands_burns_in_full_and_gives_some_back() -> bool:
	_stage([&"rail_refund", &"rail_burn", &"rail_push"])
	var boss := _boss(Vector3(0.0, 0.0, -6.0))
	await _fire()
	check_near(_rig.drum.cooldown_total() - _rig.drum.cooldown_left(), 0.8, "a boss alone: 0.8 s back", 0.03)
	await seconds(0.3)
	check(absf(boss.global_position.x) < 0.05, "no push moves it: %.2f" % boss.global_position.x)
	var struck := _lost(boss)
	await seconds(5.5)
	check_near(_lost(boss), BEAM + 12.0 + 30.0, "the beam, the wedge's own blow and the whole burn", 0.1)
	check(struck >= 40.0, "control: the beam")
	return true


func test_the_mark() -> bool:
	await _marked(1, 0.2)
	await _marked(3, 0.3)
	return true


func _marked(level: int, more: float) -> void:
	_stage([&"rail_mark"], level)
	var enemy := _enemy(Vector3(0.0, 0.0, -6.0))
	await _fire()
	await seconds(0.1)
	check_near(_lost(enemy), BEAM, "the beam itself as ever")
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(_lost(enemy), BEAM + FIST * (1.0 + more), "level %d: a punch of 10" % level)
	enemy.queue_free()


## The drum holds five beside the chamber: each of the six is left out in one of the two sets at most.
func test_five_at_once() -> bool:
	await _five([&"rail_hold", &"rail_fan", &"rail_push", &"rail_burn", &"rail_mark"])
	return true


func test_another_five_at_once() -> bool:
	await _five([&"rail_refund", &"rail_hold", &"rail_push", &"rail_burn", &"rail_mark"])
	return true


func _five(ids: Array[StringName]) -> void:
	_stage(ids)
	var ahead := _enemy(Vector3(0.0, 0.0, -6.0))
	var next := _enemy(Vector3(0.3, 0.0, -9.0))
	var aside := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(20.0)) * 8.0)
	await _fire()
	if ids.has(&"rail_refund"):
		check(_rig.drum.cooldown_left() <= _rig.drum.cooldown_total() - 0.95, "the refund at the first blow")
	await seconds(0.6)
	check(absf(next.global_position.x) < 0.6, "nobody thrown off the beam while it stands")
	await seconds(0.8)
	check(absf(next.global_position.x) > 1.0, "thrown by its last blow: %.2f" % next.global_position.x)
	check(_by_beams(ahead) >= 52.0, "all four blows of the standing beam (%.1f)" % _lost(ahead))
	if ids.has(&"rail_fan"):
		check(_lost(aside) >= 28.0, "and the side one's (%.1f)" % _lost(aside))
	var before := ahead.health.hp
	ahead.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(before - ahead.health.hp, FIST * 1.2, "the mark")
	await seconds(1.0)
	check(ahead.health.hp < before - FIST * 1.2 - 1.0, "the burn goes on")
