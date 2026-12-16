## Task 67.2 (the critic's: four cards offered and never taken - «Заслон» 15/0, «Колючка»
## 9/0, «Встречный» 6/0, «Уклон» 5/0 - remade to pay into their style's verb; numbers
## levels.csv, grown by their level, drum/module_levels.gd):
## - «Заслон»: a click of the drum's wheel arms it (with `drum/wheel` 0 a shot of F; the
##   hammer settled is no click) for 1 blow, 2 at level 3; from level 2 its striker is
##   thrown off 12 m/s;
## - «Колючка»: a blow from close by - 30 % back and its striker thrown off 8 m/s (level
##   3: 50 %, 16 m/s - into a wall);
## - «Встречный»: a dash past an enemy in its windup stuns it 1 s (level 2 1.5 s and the
##   next blow on it a crit, level 3 all within 2 m too); one not winding up - nothing;
## - «Уклон»: a dash begun with an enemy in its windup within 3 m cuts F's recharge
##   0.5 s (level 2 1 s, level 3 1.5 s and that enemy stunned 0.5 s), once in 2 s.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LEVELS := preload("res://drum/module_levels.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_dead_cards67"

var _player: Player
var _controller: DrumController
var _augments: Augments
var _style: Node


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(LEVELS.SOURCE)
	Upgrades.clear()
	Tuning.set_value(&"drum/preset", 1.0)


func _stage(ids: Array[StringName], wheel: bool = false) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.SET, 6.0)
	Tuning.add_modifier(SOURCE, &"drum/wheel", Tuning.Op.SET, 1.0 if wheel else 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_player.health.set_max_hp(1000.0)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_augments = rig.augments
	_style = holder.get_node_or_null(^"StyleEffects")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6702
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _creep(at: Vector3, windup: bool = false) -> Creep:
	var enemy := CREEP_SCENE.instantiate() as Creep
	enemy.setup(_player, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	if windup:
		enemy.call(&"_enter", Creep.State.WINDUP)
	return enemy


func _raise(id: StringName, level: int) -> void:
	while _controller.drum.level_of(id) < level:
		_controller.drum.raise_level(id, LEVELS.TOP)
	Events.drum_changed.emit()


func _blow(from: Enemy, amount: float = 10.0) -> float:
	var hp := _player.health.hp
	_player.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, from, (_player.global_position - from.global_position).normalized(), 0.0))
	return hp - _player.health.hp


func _shot_of_f() -> void:
	Events.drum_fired.emit({"outcome": Drum.OUT_MISFIRE, "via": DrumController.VIA_F})


# --- «Заслон» --------------------------------------------------------------------------

func test_screen_by_a_shot_of_f_without_the_wheel() -> bool:
	_stage([&"screen"])
	var creep := _creep(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	check(not _player.has_screen(), "67.2 nothing armed before a shot (no door's screen any more)")
	Events.door_taken.emit(&"next")
	check(not _player.has_screen(), "67.2 a door arms nothing")
	_shot_of_f()
	check(_player.has_screen(), "67.2 no wheel: a shot of F arms it")
	check_near(_blow(creep), 0.0, "the blow taken whole")
	check_near(creep.knockback_velocity().length(), 0.0, "level 1: its striker stays", 0.01)
	await seconds(0.7)
	check(not _player.has_screen(), "level 1: one blow")
	check(_blow(creep) > 0.0, "the next lands")
	Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "via": DrumController.VIA_Q})
	check(not _player.has_screen(), "Q's shot arms nothing")
	return true


func test_screen_by_the_wheel_s_click_its_levels() -> bool:
	_stage([&"screen"], true)
	var creep := _creep(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	_shot_of_f()
	check(not _player.has_screen(), "67.2 with the wheel F arms nothing")
	_controller.wheel_clicked.emit({"from": 0, "to": 1, "settled": true})
	check(not _player.has_screen(), "the hammer settled is no click")
	_controller.wheel_clicked.emit({"from": 0, "to": 1})
	check(_player.has_screen(), "67.2 the wheel's click arms it")
	_raise(&"screen", 2)
	check_near(_blow(creep), 0.0, "taken whole")
	check(creep.knockback_velocity().length() > 5.0, "67.2 level 2: its striker thrown off (%.1f m/s)" % creep.knockback_velocity().length())
	await seconds(0.7)
	check(not _player.has_screen(), "level 2: still one blow")
	_raise(&"screen", 3)
	_controller.wheel_clicked.emit({"from": 1, "to": 2})
	check_near(_blow(creep), 0.0, "level 3: the first taken")
	await seconds(0.7)
	check(_player.has_screen(), "67.2 level 3: armed again for the second")
	check_near(_blow(creep), 0.0, "the second taken")
	await seconds(0.7)
	check(not _player.has_screen(), "two - spent")
	return true


# --- «Колючка» -------------------------------------------------------------------------

func test_thorns_a_share_back_and_thrown_off() -> bool:
	_stage([&"thorns"])
	var creep := _creep(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	var hp := creep.health.hp
	var lost := _blow(creep)
	check_near(hp - creep.health.hp, lost * 0.3, "67.2 level 1: 30 % back", 0.01)
	check_near(creep.knockback_velocity().length(), 8.0, "level 1: thrown off 8 m/s", 1.0)
	check(creep.knockback_velocity().normalized().dot(AHEAD) > 0.5, "away from the hero")
	await seconds(1.0)
	_raise(&"thorns", 3)
	var far := _creep(Vector3(1.2, 0.0, 0.0))
	await physics_frames(2)
	hp = far.health.hp
	lost = _blow(far)
	check_near(hp - far.health.hp, lost * 0.5, "67.2 level 3: 50 % back", 0.01)
	check(far.knockback_velocity().length() > 12.0, "level 3: thrown off 16 m/s (%.1f)" % far.knockback_velocity().length())
	return true


# --- «Встречный» -----------------------------------------------------------------------

func test_counter_a_dash_past_one_in_its_windup() -> bool:
	_stage([&"counter"])
	var winding := _creep(Vector3(0.9, 0.0, 0.0), true)
	var calm := _creep(Vector3(-0.9, 0.0, 0.0))
	var far := _creep(Vector3(0.0, 0.0, 6.0), true)
	await physics_frames(1)
	check(Augments.winding(winding) and not Augments.winding(calm), "control: one winds up, one not")
	Events.player_dashed.emit()
	_augments.advance(1.0 / 60.0)
	Events.player_dash_ended.emit()
	check(winding.is_stunned(), "67.2 a dash past one in its windup - stunned")
	check(not calm.is_stunned(), "one not winding up - nothing")
	check(not far.is_stunned(), "one 6 m off - nothing")
	check(not winding.has_meta(Crit.DUE), "level 1: no crit marked")
	await seconds(0.9)
	check(winding.is_stunned(), "still at 0.9 s")
	await seconds(0.2)
	check(not winding.is_stunned(), "level 1: 1 s")
	return true


func test_counter_its_levels() -> bool:
	_stage([&"counter"])
	_raise(&"counter", 2)
	var winding := _creep(Vector3(0.9, 0.0, 0.0), true)
	await physics_frames(1)
	Events.player_dashed.emit()
	_augments.advance(1.0 / 60.0)
	check(winding.has_meta(Crit.DUE), "67.2 level 2: the next blow on it a crit")
	var hit := HitInfo.make(10.0, HitInfo.KIND_MELEE, _player, AHEAD, 0.0)
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	Crit.apply(hit, winding.hurtbox)
	check(hit.crit, "a crit with no chance of one")
	check(not winding.has_meta(Crit.DUE), "once")
	await seconds(1.4)
	check(winding.is_stunned(), "level 2: 1.5 s")
	Events.player_dash_ended.emit()
	_raise(&"counter", 3)
	winding.free()
	await seconds(0.5)
	var second := _creep(Vector3(-0.9, 0.0, 0.0), true)
	var beside := _creep(Vector3(-2.4, 0.0, 0.0))
	await physics_frames(1)
	Events.player_dashed.emit()
	_augments.advance(1.0 / 60.0)
	check(second.is_stunned(), "67.2 level 3: the one passed stunned")
	check(beside.is_stunned(), "67.2 level 3: one within 2 m of it stunned too")
	return true


# --- «Уклон» ---------------------------------------------------------------------------

func _on_cooldown() -> void:
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.drum.hammer = 0
	check(_controller.fire(), "control: a shot - F's recharge running")


func test_dodge_cuts_f_s_recharge() -> bool:
	_stage([])
	Upgrades.apply({&"dodge": 1})
	check(_style != null, "control: the agile's effects by the drum")
	_on_cooldown()
	var left := _controller.cooldown_left()
	Events.player_dashed.emit()
	check_near(_controller.cooldown_left(), left, "67.2 no enemy in a windup: nothing", 0.001)
	var creep := _creep(Vector3(0.0, 0.0, -2.5), true)
	await physics_frames(1)
	left = _controller.cooldown_left()
	Events.player_dashed.emit()
	check_near(left - _controller.cooldown_left(), 0.5, "67.2 a dash from under a windup 2.5 m off: F −0.5 s", 0.02)
	left = _controller.cooldown_left()
	Events.player_dashed.emit()
	check_near(_controller.cooldown_left(), left, "not again within 2 s", 0.02)
	check(not creep.is_stunned(), "level 1: the enemy not stunned")
	var away := _creep(Vector3(0.0, 0.0, 6.0), true)
	check(away != null, "control")
	await seconds(2.1)
	creep.call(&"_enter", Creep.State.WINDUP)
	Upgrades.apply({&"dodge": 3})
	left = _controller.cooldown_left()
	Events.player_dashed.emit()
	check_near(left - _controller.cooldown_left(), 1.5, "67.2 level 3: −1.5 s", 0.02)
	check(creep.is_stunned(), "level 3: the one who swung at nothing stunned")
	return true
