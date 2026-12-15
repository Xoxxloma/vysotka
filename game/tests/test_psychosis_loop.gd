## Psychosis in the drum's loop (task 10, rules §8в.12, §8в.16в): phantoms by
## psychosis as a wave comes (1-2 at 40-69, 3-4 at 70+, one a shooter at 0.5),
## a real enemy wearing the static (task 57; was a violet glow), not glowing in a breakdown; the breakdown at 100
## (5 s, the fill of static at half under the HUD, psychosis 70 after); the
## screen's glitches by level; no bonus; the rest's half, nothing before the
## boss, 0 after her; the scrap x1.25 / x1.5 (§8яу.10); the drum silent in a
## breakdown (§8яу.9); the scale's signs. The rig as Stage.add_drum lays it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_psychosis_loop"

var _player: Player
var _controller: DrumController
var _psychosis: PsychosisLoop



## Rules §8яа (task 22): these are the loop's old rules (§8в.12: the rest's half,
## 70 after the breakdown, the boss's nought) - the old model pinned; the floor's
## are test_psychosis_floor's.
func pinned() -> Dictionary:
	return OLD_PSYCHOSIS

func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


func _stage(preset: float = 7.0, rewards: float = 1.0) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", preset)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, rewards)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/start_accumulated", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"psychosis/gain_scale", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.5)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_psychosis = rig.psychosis
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_controller.setup(rng)
	_controller.combat_active = true


## Psychosis at `total` (base + accumulated).
func _at(total: float) -> void:
	_controller.set_psychosis_total(total)


func test_the_knobs_are_the_rules() -> bool:
	var knobs := {
		&"psychosis/phantoms_40_min": 1.0, &"psychosis/phantoms_40_max": 2.0,
		&"psychosis/breakdown_sec": 5.0,
		&"psychosis/breakdown_after": 70.0, &"psychosis/rest_share": 0.5,
		# §8яу.10 (the author: «снижай»), §8яу.4, §8яу.8, §8яу.9.
		&"scrap/psychosis_40": 1.25, &"scrap/psychosis_70": 1.5, &"psychosis/overclock_shot": 10.0,
		&"psychosis/floor_max": 60.0, &"psychosis/break_silent": 1.0,  # Task 60.10: was 50.
	}
	for key: StringName in knobs:
		check_near(PsychosisLoop.TUNING[key], knobs[key], "§8в.12, §8яу `%s`" % key, 0.0001)
	# §8яу.41 (task 58): the mark 70's knobs gone; the old rules' 3-4 and a shooter at a half kept.
	check_eq(PsychosisLoop.OLD_PHANTOMS_70, Vector2i(3, 4), "§8в.12 ladder 0: 3-4 at 70+")
	check_near(PsychosisLoop.OLD_SHOOTER, 0.5, "§8в.12 ladder 0: a shooter at a half")
	for gone: StringName in [&"psychosis/shot", &"psychosis/shot_handmade"]:
		check(not PsychosisLoop.TUNING.has(gone), "§8яу.7 no %s: plain shots no psychosis" % gone)
	for gone: StringName in [&"psychosis/per_glitch", &"psychosis/black_recharge_low", &"psychosis/black_recharge_high"]:
		check(not Psychosis.DEFAULTS.has(gone), "§8яу.1 no %s" % gone)
	return true


func test_phantoms_by_psychosis_as_the_wave_comes() -> bool:
	_stage()
	_at(30.0)
	check(_psychosis.phantom_scenes().is_empty(), "§8в.12 0-39: none")
	var seen := {}
	_at(50.0)
	for i in 200:
		var scenes := _psychosis.phantom_scenes()
		seen[scenes.size()] = true
		check(scenes.all(func(scene: PackedScene) -> bool: return scene.resource_path == Phantom.SCENE_CREEP), "40-69: creeps")
	check(seen.has(1) and seen.has(2) and seen.size() == 2, "§8в.12 40-69: 1 or 2, both seen: %s" % [seen.keys()])
	seen = {}
	var with_shooter := 0
	_at(80.0)
	for i in 400:
		var scenes := _psychosis.phantom_scenes()
		seen[scenes.size()] = true
		var shooters := scenes.filter(func(scene: PackedScene) -> bool: return scene.resource_path == Phantom.SCENE_SHOOTER).size()
		check(shooters <= 1, "§8в.12 a shooter at most")
		with_shooter += shooters
	check(seen.has(3) and seen.has(4) and seen.size() == 2, "§8в.12 70-99: 3 or 4: %s" % [seen.keys()])
	check(with_shooter > 150 and with_shooter < 250, "§8в.12 one a shooter at 0.5: %d of 400" % with_shooter)
	_at(100.0)
	var at_top := _psychosis.phantom_scenes().size()
	check(at_top >= 3 and at_top <= 4, "R-51 in the breakdown: as at 70+")
	check_eq(PsychosisLoop.phantoms_now(_player.get_tree()).size() > 0, true, "the waves find them in the tree")
	return true


func test_no_phantoms_out_of_the_loop() -> bool:
	_stage(3.0)
	_controller.add_psychosis(80.0, false)
	check(_controller.psychosis_total() >= 70.0, "control: psychosis 80 in step 3")
	check(_psychosis.phantom_scenes().is_empty(), "no phantoms out of the loop")
	check_eq(_psychosis.glitch_level(), 0, "no screen's glitches out of the loop")
	check(not _psychosis.is_breaking(), "no breakdown")
	return true


func test_a_phantom_is_an_enemy_in_static_but_in_the_breakdown() -> bool:
	_stage()
	for path: String in [Phantom.SCENE_CREEP, Phantom.SCENE_SHOOTER]:
		var enemy := (load(path) as PackedScene).instantiate() as Enemy
		check(enemy != null, "%s an enemy" % path)
		enemy.setup(null, null)
		enemy.position = Vector3(3.0, 0.0, 0.0)
		add_node(enemy)
		await frames(Phantom.MODEL_WAIT_FRAMES + 3)
		check(Phantom.is_phantom(enemy) and enemy.is_in_group(Enemy.GROUP), "§8в.12 a phantom and an enemy")
		var phantom := enemy.get_node(^"Phantom") as Phantom
		var rims := phantom.rims()
		check(not rims.is_empty() and phantom.is_glowing() and rims.all(func(rim: MeshInstance3D) -> bool: return rim.visible), "its body glows")
		var look := enemy.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is CharacterVisual)
		if not look.is_empty() and (look[0] as CharacterVisual).has_model():
			# The model's own meshes: not its rims, not the see-through copies behind a
			# column (task 30.2: a look laid over an enemy passes those - SkinShell.over).
			var own := (look[0] as CharacterVisual).model.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: Node) -> bool: return not mesh.has_meta(Phantom.RIM_META) and not SeeThrough.is_copy(mesh))
			check_eq(rims.size(), own.size(), "a rim over each mesh of the model")
			check(rims.all(func(rim: MeshInstance3D) -> bool: return rim.skin != null or rim.mesh != null), "skinned as the model")
		var glow := rims[0].material_override as ShaderMaterial if not rims.is_empty() else null
		check(glow != null and glow == preload("res://art/static_look.gd").phantom_material(), "task 57: psychosis' static")
		enemy.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, _player))
		check_near(enemy.health.max_hp - enemy.health.hp, 5.0, "takes damage", 0.01)
	var one := _player.get_tree().get_nodes_in_group(Phantom.GROUP)[0] as Phantom
	_at(100.0)
	await frames(2)
	check(_psychosis.is_breaking(), "the breakdown")
	check(not one.is_glowing() and one.rims().all(func(rim: MeshInstance3D) -> bool: return not rim.visible), "§8в.12 no glow in the breakdown")
	_psychosis.advance(6.0)
	await frames(2)
	check(one.is_glowing(), "glowing again after it")
	var host := one.get_parent() as Enemy
	host.hurtbox.take_hit(HitInfo.make(10000.0, HitInfo.KIND_MELEE, _player))
	await frames(2)
	check(not is_instance_valid(one) or not one.is_glowing(), "dead: no glow")
	return true


func test_the_breakdown_at_100() -> bool:
	_stage()
	var started := [0]
	var ended := [0]
	_psychosis.breakdown_started.connect(func() -> void: started[0] += 1)
	_psychosis.breakdown_ended.connect(func() -> void: ended[0] += 1)
	_at(99.0)
	check(not _psychosis.is_breaking(), "99: not yet")
	_controller.add_psychosis(5.0, false)
	check(_psychosis.is_breaking() and started[0] == 1, "§8в.12 at 100 the breakdown")
	check(_psychosis.get_fill().visible, "the fill of static")
	check_eq(_psychosis.get_fill().color, Color(preload("res://art/static_look.gd").KEY, 0.5), "§8в.12 static at half (task 57)")
	var layer := _psychosis.get_fill().get_parent() as CanvasLayer
	check(layer != null and layer.layer < 50, "§8в.12 over the world, under the HUD (RunOverlay 50): %d" % (layer.layer if layer != null else -1))
	_controller.add_psychosis(10.0, false)
	check_eq(started[0], 1, "one breakdown at a time")
	_psychosis.advance(4.9)
	check(_psychosis.is_breaking(), "for 5 s")
	_psychosis.advance(0.2)
	check(not _psychosis.is_breaking() and ended[0] == 1 and not _psychosis.get_fill().visible, "§8в.12 over after 5 s")
	check_near(_controller.psychosis_total(), 70.0, "§8в.12 psychosis 70 after", 0.01)
	check_near(_controller.psychosis_base(), Psychosis.base(_controller.drum.module_ids()), "the base kept", 0.01)
	check_eq(_psychosis.breakdowns(), 1, "counted")
	return true


func test_the_screen_s_glitches_by_level() -> bool:
	_stage()
	_at(30.0)
	check_eq(_psychosis.glitch_level(), 0, "§8в.12 0-39: none")
	_psychosis._process(10.0)
	check(not _psychosis.is_bursting(), "no burst below 40")
	_at(50.0)
	check_eq(_psychosis.glitch_level(), 1, "40-69: light")
	_at(85.0)
	check_eq(_psychosis.glitch_level(), 2, "70+: stronger")
	var light := Vector2.ZERO
	var strong := Vector2.ZERO
	for i in 40:
		_psychosis.burst(1)
		light = Vector2(maxf(light.x, _psychosis.stripes_shown()), light.y)
		_psychosis.burst(2)
		strong = Vector2(maxf(strong.x, _psychosis.stripes_shown()), strong.y)
	check(light.x >= 2 and light.x <= 3, "light: 2-3 stripes")
	check(strong.x >= 4 and strong.x <= 6, "stronger: 4-6 stripes")
	check(PsychosisLoop.JITTER_PX[2] > PsychosisLoop.JITTER_PX[1] and PsychosisLoop.STRIPE_HEIGHT[2] > PsychosisLoop.STRIPE_HEIGHT[1], "70+ stronger than 40-69")
	_psychosis._process(0.5)
	_psychosis._process(0.5)
	check(not _psychosis.is_bursting() and _psychosis.stripes_shown() == 0, "a burst passes")
	# By itself in time at 70+.
	var bursts := 0
	for i in 600:
		var was := _psychosis.is_bursting()
		_psychosis._process(1.0 / 60.0)
		if _psychosis.is_bursting() and not was:
			bursts += 1
	check(bursts >= 3, "§8в.12 the glitches come by themselves: %d in 10 s" % bursts)
	return true


func test_no_bonus_in_the_loop() -> bool:
	_stage()
	_at(80.0)
	check_near(_controller.psychosis_bonus(), 0.0, "§8в.12 no bonus in the loop, whatever the knob", 0.0001)
	check_near(Tuning.f(&"player/damage_scale", 1.0), 1.0, "the hero's damage as it is", 0.0001)
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), 1.0, "and the damage he takes", 0.0001)
	return true


func test_the_rest_halves_the_boss_clears() -> bool:
	_stage()
	_controller.install(1, &"kinetic")
	var base := _controller.psychosis_base()
	_controller.add_psychosis(40.0, false)
	check_near(_controller.psychosis_accumulated(), 40.0, "control: 40 piled up", 0.01)
	_controller.relieve_rest(true)
	check_near(_controller.psychosis_accumulated(), 40.0, "§8в.12 the rest before the boss: nothing", 0.01)
	var taken := _controller.relieve_rest()
	check_near(taken, 20.0, "§8в.12 the rest in the middle: half", 0.01)
	check_near(_controller.psychosis_accumulated(), 20.0, "40 -> 20", 0.01)
	check_near(_controller.psychosis_base(), base, "the base kept", 0.01)
	_controller.clear_psychosis()
	check_near(_controller.psychosis_accumulated(), 0.0, "R-51 the boss dead: 0", 0.01)
	check_near(_controller.psychosis_total(), base, "the base stays", 0.01)
	return true


func test_out_of_the_loop_the_rest_as_it_was() -> bool:
	_stage(3.0)
	_controller.add_psychosis(40.0, false)
	_controller.relieve_rest()
	check_near(_controller.psychosis_accumulated(), 15.0, "§5.3 -25 out of the loop", 0.01)
	_controller.clear_psychosis()
	check_near(_controller.psychosis_accumulated(), 15.0, "nothing cleared out of the loop", 0.01)
	return true


func test_the_scrap_by_psychosis_as_the_room_is_cleared() -> bool:
	_stage()
	_at(39.0)
	check_near(_controller.scrap_scale(), 1.0, "§8в.12 below 40: x1", 0.0001)
	_at(40.0)
	check_near(_controller.scrap_scale(), 1.25, "§8яу.10 40+: x1.25", 0.0001)
	_at(70.0)
	check_near(_controller.scrap_scale(), 1.5, "§8яу.10 70+: x1.5", 0.0001)
	return true


func test_the_scrap_scale_only_with_the_rewards() -> bool:
	_stage(7.0, 0.0)
	_controller.add_psychosis(80.0, false)
	check_near(_controller.scrap_scale(), 1.0, "df8b51d: only with §8б", 0.0001)
	return true


## Rules §8яу.9 (task 50, the author: «ок»): the breakdown's 5 s the drum is
## silent - not charged by the time nor by the fists, the strike uncharged (the
## charge kept), Q nothing; after it, as ever; `psychosis/break_silent` 0 - as before.
func test_the_drum_silent_in_a_breakdown() -> bool:
	_stage()
	_controller.strike_shot()
	check(not _controller.is_ready(), "control: the charge spent")
	_at(100.0)
	check(_psychosis.is_breaking(), "control: the breakdown at 100")
	check(_controller.is_silenced(), "§8яу.9 silent")
	var left := _controller.cooldown_left()
	_controller.advance(2.0)
	check_near(_controller.cooldown_left(), left, "§8яу.9 not charged by the time", 0.0001)
	check_near(_controller.charge_by_fists(3), 0.0, "§8яу.9 nor by the fists", 0.0001)
	_controller.advance(10.0)
	_psychosis.advance(5.1)
	check(not _psychosis.is_breaking() and not _controller.is_silenced(), "the breakdown over: not silent")
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.is_ready(), "charged again after it")
	_at(100.0)
	check(_psychosis.is_breaking(), "control: a second breakdown")
	check_eq(_controller.strike_shot()["outcome"], DrumController.STRIKE_EMPTY, "§8яу.9 the strike uncharged")
	check(not _controller.dry_click(), "§8яу.9 Q nothing")
	check(_controller.is_ready(), "§8яу.9 the charge kept")
	Tuning.add_modifier(SOURCE, &"psychosis/break_silent", Tuning.Op.SET, 0.0)
	check(not _controller.is_silenced(), "break_silent 0: as before")
	check_eq(_controller.strike_shot()["outcome"], DrumController.STRIKE_SHOT, "break_silent 0: the strike fires in a breakdown")
	return true


func test_the_scale_s_signs_in_the_loop() -> bool:
	_stage()
	var bar := PsychosisBar.new()
	bar.size = Vector2(360.0, 90.0)
	add_node(bar)
	bar.bind(_controller)
	_at(50.0)
	bar.refresh()
	check_eq(bar.get_mid_label().text, "фантомы", "R-51 40: «фантомы»")
	check_eq(bar.get_high_label().text, "больше фантомов", "70: «больше фантомов»")
	check(bar.get_top_label().visible and bar.get_top_label().text == "срыв", "100: «срыв»")
	check(not bar.get_bonus_label().visible, "no «урон и защита» line")
	_stage(3.0)
	bar.bind(_controller)
	bar.refresh()
	check_eq(bar.get_mid_label().text, "ток", "out of the loop: «ток»")
	check(not bar.get_top_label().visible and bar.get_bonus_label().visible, "and the bonus line as it was")
	return true
