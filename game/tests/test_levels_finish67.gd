## Task 67, the levels finished (the critic's table .logs/critic/t67/levels.csv; the
## lead's brief of 16.12):
## - «Гарпун» level 3 «тянет двух первых»: the first two on its line hooked and pulled,
##   a hook each in the look; level 1 - the first alone;
## - «Утилизатор» level 3 «10 и +1 лома»: `aug/utilizer/scrap` 1 laid at level 3, none
##   below; its kill - the room's danger took one the hero sent there;
## - «Хронослед» level 3 «снаряды в ней тоже»: an enemy's shot in the strip flies slower
##   by the strip's slow (50 %); level 2 - only the enemies walk slower;
## - «Карепин»'s note «весь урон кулака от карт ≤ +70%»: «Карепин» and «Неваляшка»'s
##   stand together add no more than `upgrade/fists_max` 0.7 to the fists.
## The rewards' drum (preset 3) with ModuleEffects and Augments as Stage.add_drum lays them.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LEVELS := preload("res://drum/module_levels.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_levels_finish67"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _augments: Augments
var _holder: Node


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(LEVELS.SOURCE)
	Upgrades.clear()
	Tuning.set_value(&"drum/preset", 1.0)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming at -Z; the rewards' drum with `ids` in chambers 1, 2 ...
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_player.health.set_max_hp(100000.0)
	_holder = Node.new()
	add_node(_holder)
	var rig := Stage.add_drum(_holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_augments = rig.augments
	var rng := RandomNumberGenerator.new()
	rng.seed = 6731
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _creep(at: Vector3) -> Creep:
	var enemy := CREEP_SCENE.instantiate() as Creep
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 100000.0
	enemy.health.reset()
	return enemy


func _raise(id: StringName, level: int) -> void:
	while _controller.drum.level_of(id) < level:
		check(_controller.drum.raise_level(id, LEVELS.TOP), "control: «%s» up to %d" % [id, _controller.drum.level_of(id) + 1])
	Events.drum_changed.emit()


func _hooks_seen() -> int:
	var looks := _effects.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		var script := n.get_script() as Script
		return script != null and script.resource_path == "res://drum/harpoon_look.gd" and not n.is_queued_for_deletion())
	return looks.size()


## «Гарпун» level 1: the first on the line pulled in, the one behind stays; level 3:
## the first two pulled, a hook each, the third stays.
func test_the_harpoon_at_3_hooks_the_first_two() -> bool:
	_stage([&"harpoon"])
	await physics_frames(2)
	var first := _creep(Vector3(0.0, 0.0, -4.0))
	var second := _creep(Vector3(0.0, 0.0, -7.0))
	var third := _creep(Vector3(0.0, 0.0, -10.0))
	await physics_frames(2)
	_effects.cast(&"harpoon")
	await physics_frames(1)
	check_eq(_hooks_seen(), 1, "level 1: one hook")
	await seconds(1.5)
	check(absf(first.global_position.z) < 3.0, "level 1: the first pulled in (%.2f m)" % absf(first.global_position.z))
	check(absf(second.global_position.z) > 6.0, "level 1: the second stays (%.2f m)" % absf(second.global_position.z))
	await seconds(1.0)
	first.global_position = Vector3(0.0, 0.0, -4.0)
	second.global_position = Vector3(0.0, 0.0, -7.0)
	third.global_position = Vector3(0.0, 0.0, -10.0)
	_raise(&"harpoon", 3)
	check_eq(LEVELS.default_of(&"module/harpoon/hooks"), 1.0, "control: one hook at level 1")
	check_eq(Tuning.f(&"module/harpoon/hooks", 1.0), 2.0, "67 levels.csv: level 3 - two hooks")
	await physics_frames(2)
	var hit_before := [first.health.hp, second.health.hp, third.health.hp]
	_effects.cast(&"harpoon")
	await physics_frames(1)
	check_eq(_hooks_seen(), 2, "67 level 3: a second hook in the look")
	await seconds(1.5)
	check(absf(first.global_position.z) < 3.0, "level 3: the first pulled in (%.2f m)" % absf(first.global_position.z))
	check(absf(second.global_position.z) < 3.5, "67 level 3: the second pulled in too (%.2f m)" % absf(second.global_position.z))
	check(absf(third.global_position.z) > 9.0, "the third stays (%.2f m)" % absf(third.global_position.z))
	check(first.health.hp < hit_before[0] and second.health.hp < hit_before[1], "each hooked one bitten")
	return true


## «Утилизатор»: level 3 lays `aug/utilizer/scrap` 1 (none below), its heal 10; its kill
## is the room's danger on one the hero sent there - his own blow, not another's.
func test_the_utilizer_at_3_pays_a_scrap() -> bool:
	_stage([&"utilizer"])
	await physics_frames(2)
	check_eq(_augments.tune(&"aug/utilizer/scrap"), 0.0, "level 1: no scrap")
	_raise(&"utilizer", 2)
	check_eq(_augments.tune(&"aug/utilizer/scrap"), 0.0, "level 2: no scrap")
	_raise(&"utilizer", 3)
	check_eq(_augments.tune(&"aug/utilizer/scrap"), 1.0, "67 levels.csv level 3: +1 scrap")
	check_eq(_augments.tune(&"aug/utilizer/heal"), 10.0, "and its heal 10")
	var creep := _creep(Vector3(0.0, 0.0, -3.0))
	var shaft := HitInfo.make(10.0, HitInfo.KIND_MELEE, _player, AHEAD, 0.0, Enemy.SHAFT_TAG)
	check(Augments.utilizer_kill(shaft, _player), "the shaft took one the hero sent there")
	check(not Augments.utilizer_kill(HitInfo.make(10.0, HitInfo.KIND_MELEE, creep, AHEAD, 0.0, Enemy.SHAFT_TAG), _player), "not one another sent")
	check(not Augments.utilizer_kill(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player, AHEAD, 0.0), _player), "not his fists alone")
	return true


## «Хронослед»: a rivet flying along the strip - level 2 as fast as ever, level 3 by the
## strip's slow (50 %); out of the strip as ever.
func test_the_chronotrail_at_3_slows_the_shots_in_it() -> bool:
	_stage([])
	var dashes := _holder.find_child("DashUpgrades", true, false)
	check(dashes != null, "control: the dash upgrades beside the drum")
	if dashes == null:
		return true
	for level in [2, 3]:
		Upgrades.apply({Upgrades.CHRONOTRAIL: level})
		check_near(Tuning.f(&"chronotrail/slow", 0.0), 0.3 if level == 2 else 0.5, "control: level %d's slow" % level)
		_player.global_position = Vector3(-8.0, 0.0, 3.0)
		Events.player_dashed.emit()
		_player.global_position = Vector3(8.0, 0.0, 3.0)
		Events.player_dash_ended.emit()
		_player.global_position = Vector3(0.0, 0.0, 30.0)
		await physics_frames(1)
		var inside := _rivet(Vector3(-6.0, 0.5, 3.0))
		var outside := _rivet(Vector3(-6.0, 0.5, -3.0))
		await seconds(0.5)
		var ratio := inside.travelled() / maxf(outside.travelled(), 0.01)
		if level == 2:
			check_near(ratio, 1.0, "level 2: a shot in the strip as fast as ever (%.2f)" % ratio, 0.1)
		else:
			check_near(ratio, 0.5, "67 levels.csv level 3: a shot in the strip half as fast (%.2f)" % ratio, 0.1)
		inside.queue_free()
		outside.queue_free()
		dashes.call(&"reset")
		await physics_frames(2)
	return true


func _rivet(at: Vector3) -> Rivet:
	var rivet := Rivet.new()
	rivet.setup(null, at, Vector3.RIGHT, 8.0, 0.0, [], null)
	add_node(rivet)
	return rivet


## «Карепин» ур. 3 +68 % (power 1.5, step 2: no cap of step 1) and «Неваляшка» ур. 3's stand
## +30 %: together +70 % (`upgrade/fists_max`), «Карепин» whole, the stand the rest.
func test_the_cards_fists_no_more_than_70() -> bool:
	_knob(&"upgrade/power", 1.5)
	_knob(&"upgrade/styles_step", 2.0)
	check_near(Upgrades.LEVELS.fists_max(), 0.7, "67 levels.csv: the cards' fists +70 % at most")
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	Upgrades.apply({Upgrades.KAREPIN: 3})
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.675, "«Карепин» ур. 3 alone: +67.5 %, under the cap", 0.001)
	Upgrades.apply({Upgrades.KAREPIN: 3, &"tumbler": 3})
	var tumbler := _player.get_node(^"Tumbler")
	await seconds(0.6)
	check(tumbler.call(&"is_standing"), "control: he stands")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.7, "67: «Карепин» and the stand together +70 %", 0.001)
	# The knob up, a new stand (the hero anew): the stand's +30 % whole.
	_knob(&"upgrade/fists_max", 2.0)
	_player.queue_free()
	await physics_frames(2)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	await seconds(0.6)
	check(_player.get_node(^"Tumbler").call(&"is_standing"), "control: he stands again")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.975, "control: the knob up - the stand's +30 % whole", 0.001)
	return true


# --- the lines say the truth (the scriptwriter's 67.4, the lead's addition) ------------

## An augment's line at its level: the words and that level's numbers - «Импульс Гарина»
## 5 m, 25 at 1; 5.5 m, 31 (×1.25) at 2; at 3 its stun said too. A held one's card in a
## choice carries the held level's line (line_from): «было → станет».
func test_an_augment_s_line_by_level() -> bool:
	_stage([])
	check(_controller.drum.module_ids().has(&"wave"), "control: «Импульс» in the rewards' drum")
	check(ModuleDb.augment_line(&"wave", 1).ends_with("Радиус 5 м, урон 25."), "level 1's numbers: %s" % ModuleDb.augment_line(&"wave", 1))
	check(ModuleDb.augment_line(&"wave", 2).ends_with("Радиус 5,5 м, урон 31."), "§8яу.61 level 2: 5.5 m, ×1.25: %s" % ModuleDb.augment_line(&"wave", 2))
	check(ModuleDb.augment_line(&"wave", 3).contains("оглушает на 0,5 с"), "level 3 says its stun: %s" % ModuleDb.augment_line(&"wave", 3))
	check_eq(ModuleDb.augment_line(&"wave"), ModuleDb.AUGMENT_LINES[&"wave"], "no level: the words alone")
	var card := {"id": &"wave"}
	LEVELS.card_level(card, _controller.drum, &"wave")
	check_eq([card.get("level"), card.get("level_from")], [2, 1], "control: a held one's rise")
	check_eq(card.get("line_from"), ModuleDb.augment_line(&"wave", 1), "the rise's card has the held level's line")
	var shown := preload("res://ui/card_level.gd").line_of(card)
	check(shown.contains("5 → 5,5") and shown.contains("25 → 31"), "the card reads «было → станет»: %s" % shown)
	var chamber: Dictionary = (load("res://ui/pause_build_screen.gd") as GDScript).call(&"_module_card", &"wave", &"active", 3)
	check_eq(chamber.get("line"), ModuleDb.augment_line(&"wave", 3), "«Прокачка»'s chamber says its level's numbers")
	return true


## «Картечь» strikes with the strong strike as it is: in the loop the solo blow (30, 17 m/s,
## §8ящ.5), outside it 20 and 16; its line says the same numbers.
func test_buckshot_is_the_strong_strike_s_blow() -> bool:
	var cards := preload("res://run/cards/crossings.gd")
	var effects := load("res://run/style_effects.gd") as GDScript
	_knob(&"drum/enabled", 1.0)
	_knob(&"drum/preset", 7.0)
	check(Guards.loop_on(), "control: the loop")
	check_near(effects.call(&"buckshot_damage"), 30.0, "in the loop: the solo blow's 30")
	check_eq(cards.line(&"buckshot"), "Выстрел бьёт и всех в 3 м вокруг: 30 урона, отброс 17 м/с. Если враг ближе 2 м.", "its line in the loop")
	_knob(&"drum/preset", 1.0)
	check(not Guards.loop_on(), "control: outside the loop")
	check_near(effects.call(&"buckshot_damage"), 20.0, "outside the loop: strike/damage 20")
	check(cards.line(&"buckshot").contains("20 урона, отброс 16 м/с"), "its line outside: %s" % cards.line(&"buckshot"))
	return true


## Under the wheel (`drum/wheel` 1): «Пулемётная лента» - the wheel's clicks twice as often,
## its line says so; «Больше хрома» with it - an overclocked chamber stands twice as long;
## «Заслон» - armed by the click. With the wheel off, as they were.
func test_the_wheel_s_cards_say_the_click() -> bool:
	_knob(&"upgrade/styles_step", 2.0)
	var wheel := preload("res://drum/drum_wheel.gd")
	_knob(&"drum/wheel", 0.0)
	check(Upgrades.line(&"belt").contains("случайной стреляющей каморой"), "no wheel: the belt's roulette")
	check(ModuleDb.augment_line(&"screen").begins_with("Выстрел каморой"), "no wheel: «Заслон» by the shot")
	_knob(&"drum/wheel", 1.0)
	Upgrades.apply({&"belt": 1, &"double_count": 1})
	check_near(Tuning.f(&"drum/wheel_min", 0.0), wheel.TUNING[&"drum/wheel_min"] * 0.5, "the lead: the belt - the wheel's wait halved")
	check_near(Tuning.f(&"drum/wheel_max", 0.0), wheel.TUNING[&"drum/wheel_max"] * 0.5, "its most too")
	check_eq(Upgrades.line(&"belt"), "Перезарядка барабана −10%. Вертушка щёлкает вдвое чаще.", "the belt's line under the wheel")
	check(Upgrades.line(&"double_count").contains("вертушка стоит на перепрошитой каморе вдвое дольше"), "«Больше хрома» under the wheel: %s" % Upgrades.line(&"double_count"))
	check(ModuleDb.augment_line(&"screen").begins_with("Щелчок вертушки ставит заслон"), "«Заслон» under the wheel")
	var drum := Drum.new()
	drum.setup(0)
	drum.install(0, &"wave", true)
	drum.install(1, &"chain", false)
	var clock = wheel.new()
	drum.hammer = 0
	clock.draw_wait(null, drum)
	check_near(clock.total, Tuning.f(&"drum/wheel_min", 0.0) * 2.0, "«Больше хрома»: on an overclocked chamber twice the wait")
	drum.hammer = 1
	clock.draw_wait(null, drum)
	check_near(clock.total, Tuning.f(&"drum/wheel_min", 0.0), "a clean one as ever")
	return true


## §8яу.45: with the psychosis ladder on its cards' numbers ×1.05 - «Замыкание»'s line says so.
func test_the_ladder_s_share_in_the_psych_cards_lines() -> bool:
	_knob(&"upgrade/styles_step", 2.0)
	_knob(&"psychosis/ladder", 0.0)
	Upgrades.apply({&"on_demand": 1})
	var bare := roundi(Upgrades.powered(&"upgrade/on_demand"))
	check(Upgrades.line(&"on_demand").contains("на %d," % bare), "control: no ladder - %d: %s" % [bare, Upgrades.line(&"on_demand")])
	_knob(&"psychosis/ladder", 1.0)
	var scaled := roundi(Upgrades.powered(&"upgrade/on_demand") * preload("res://drum/psychosis_ladder.gd").tuned(&"ladder/psych_cards"))
	check(scaled != bare, "control: the ladder moves it")
	check(Upgrades.line(&"on_demand").contains("на %d," % scaled), "§8яу.45 the ladder's ×1.05 in the line: %d: %s" % [scaled, Upgrades.line(&"on_demand")])
	return true
