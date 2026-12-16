## Rules §8яс.11-12 (task 44.5, step 2; docs/catalog.md, the lead's answers): the
## shooter's cards and chambers by their lines - «Накал Корчатова» the modules' blows +15 %,
## «Дальнобой» their metres +15 %, «Барабанная дробь» −5 % a shot up to 3, reset after
## 8 s, «Отдача» a push of 8 m/s within 2 m, «Периметр» −40 % while the nearest enemy
## is past 4 m, «Конденсатор» a second charge filling by its own recharge, «Пулемётная
## лента» the roulette with no Q, the recharge ×0.8 and a shot's psychosis ×0.4,
## «Дублёр» every 4th module again at half 0.5 s on, «Рикошет» a module's kill on
## the nearest within 5 m at half, once; their cards as the catalog at power 1.5 and 1.
extends TestCase

const SOURCE := &"test_shooter44"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const ROULETTE := preload("res://run/decrees/roulette.gd")
const SHOOTER_CARDS := preload("res://run/cards/shooter.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const TOUGH := 1000.0
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0, &"drum/mode": 0.0, &"drum/peek": 0.0, &"drum/enabled": 1.0,
	&"drum/start_modules": 3.0, &"drum/misfire_per_strong": 0.0, &"psychosis/start_accumulated": 0.0,
}

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _shooter: ShooterEffects
var _bases: Dictionary = {}


func pinned() -> Dictionary:
	return OLD_PRESETS.merged(OLD_PSYCHOSIS).merged(OLD_HERO)


func cleanup() -> void:
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in _bases:
		Tuning.set_value(key, float(_bases[key]))
	_bases.clear()
	DrumController.numbers_of = -99
	super()


func _set_base(key: StringName, value: float) -> void:
	if not _bases.has(key):
		_bases[key] = Tuning.base(key, value)
	Tuning.set_value(key, value)


## The old drum (as test_module_effects'): the hero at the origin aiming -Z, the
## controller started in a fight, its effects, the shooter's; their clocks by hand.
func _stage() -> void:
	_set_base(&"drum/preset", -1.0)
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	for key: StringName in KNOBS:
		_set_base(key, KNOBS[key])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_controller = DrumController.new()
	add_node(_controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(_controller, _player)
	_shooter = ShooterEffects.new()
	add_node(_shooter)
	_shooter.set_physics_process(false)
	_shooter.setup(_controller, _effects, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_controller.setup(rng)
	_controller.combat_active = true


## The rewards' drum of the loop (Stage.add_drum, as a run's): `chamber` holding `id`.
func _loop_stage(id: StringName) -> void:
	_set_base(&"drum/enabled", 1.0)
	_set_base(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)  # «Дублёр», «Рикошет»: step 2's chambers.
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_shooter = rig.shooter
	_shooter.set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	var empty := -1
	for chamber in _controller.drum.chamber_count():
		if _controller.can_install(chamber, id):
			empty = chamber
			break
	check(empty >= 0, "control: a chamber for %s" % id)
	if empty >= 0:
		_controller.install(empty, id)


func _dummy(at: Vector3, hp: float = TOUGH) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = hp
	dummy.health.reset()
	return dummy


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## A dummy that stays dead is freed after its fall.
func _dead(enemy: Variant) -> bool:
	return not is_instance_valid(enemy) or (enemy as Enemy).health.is_dead()


func _cards(taken: Dictionary) -> void:
	Tuning.add_modifier(SOURCE, &"upgrade/power", Tuning.Op.SET, 1.5)
	Upgrades.apply(taken)


func _shot(outcome: StringName = Drum.OUT_MODULE) -> void:
	Events.drum_fired.emit({"outcome": outcome, "module": &"wave"})


func test_the_rig_has_it() -> bool:
	var holder := Node.new()
	add_node(holder)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var rig := Stage.add_drum(holder, player)
	check(rig.shooter != null and rig.shooter.get_parent() == holder, "§8яс.11 the drum's rig: the shooter's effects")
	return true


## «Накал Корчатова»: +15 % (power 1.5, matrix 3.1) on a module's blow, twice +30 %; a screen's discharge as ever.
func test_caliber_strengthens_the_modules() -> bool:
	_stage()
	var one := _dummy(Vector3(0.0, 0.0, -3.0))
	_effects.cast(&"wave")
	var wave := _lost(one)
	check(wave > 0.0, "control: the wave's blow %.2f (the started drum's psychosis on it)" % wave)
	one.health.reset()
	_effects.discharge_screen(40.0, &"discharge")
	var cursed := _lost(one)
	_cards({&"caliber": 1})
	one.health.reset()
	_effects.cast(&"wave")
	check_near(_lost(one), wave * 1.15, "§8яс.11 «Накал Корчатова»: ×1.15")
	_cards({&"caliber": 2})
	one.health.reset()
	_effects.cast(&"wave")
	check_near(_lost(one), wave * 1.3, "«Раз» 2: +30 %")
	one.health.reset()
	_effects.discharge_screen(40.0, &"discharge")
	check_near(_lost(one), cursed, "a screen's discharge: no module's, no «Накал Корчатова»")
	check_near(ShooterEffects.damage_scale(&"hard_landing"), 1.0, "a dash upgrade's blow: none")
	return true


## «Дальнобой»: the modules' metres +15 % - the wave's 4.5 m 5.175 m.
func test_long_range_lengthens_the_modules() -> bool:
	_stage()
	var past := _dummy(Vector3(0.0, 0.0, -4.9))
	var further := _dummy(Vector3(5.4, 0.0, 0.0))
	var near := _dummy(Vector3(0.0, 0.0, 3.0))
	_effects.cast(&"wave")
	check_near(_lost(past), 0.0, "control: 4.9 m past the wave's 4.5")
	var wave := _lost(near)
	_cards({&"long_range": 1})
	_effects.cast(&"wave")
	check_near(_lost(past), wave, "§8яс.11 «Дальнобой»: 4.9 m within 4.5 × 1.15, the wave's whole blow")
	check_near(_lost(further), 0.0, "5.4 m still past 5.175")
	check_near(ShooterEffects.reach_of(&"mod/chain_jump_range"), 1.15, "the chain's jump too")
	check_near(ShooterEffects.reach_of(&"mod/cursed_radius"), 1.0, "not the cursed one's")
	check_near(ShooterEffects.reach_of(&"module/stun/cone_deg"), 1.0, "no angle")
	return true


## «Барабанная дробь»: each shot the next recharge ×0.95, up to 3; 8 s with none - as before.
func test_bolt_speeds_the_recharge() -> bool:
	_stage()
	_cards({&"bolt": 1})
	var base := Tuning.f(&"drum/cooldown", 10.0)
	_shot(Drum.OUT_STEP)
	check_near(Tuning.f(&"drum/cooldown", 10.0), base, "a Q's step no shot")
	for shots in [1, 2, 3, 4]:
		_shot()
		check_near(Tuning.f(&"drum/cooldown", 10.0), base * pow(0.95, mini(shots, 3)), "§8яс.11 %d shots: ×0.95^%d" % [shots, mini(shots, 3)])
	_shot(Drum.OUT_GLITCH)
	check_eq(_shooter.bolt_stacks(), 3, "the cursed one a shot too: held at 3")
	_shooter.advance(7.9)
	check_eq(_shooter.bolt_stacks(), 3, "7.9 s with none: held")
	_shooter.advance(0.2)
	check_eq(_shooter.bolt_stacks(), 0, "8 s with none: reset")
	check_near(Tuning.f(&"drum/cooldown", 10.0), base, "the recharge as before")
	Upgrades.clear()
	_shooter.advance(1.0)
	_shot()
	check_eq(_shooter.bolt_stacks(), 0, "control: no card, no stack")
	return true


## «Отдача»: a shot pushes all within 2 m of the hero away at 8 m/s; a misfire none.
func test_recoil_pushes_the_near_ones() -> bool:
	_stage()
	var near := _dummy(Vector3(0.0, 0.0, -1.5))
	var far := _dummy(Vector3(2.5, 0.0, 0.0))
	_shot()
	check(near.knockback_velocity().is_zero_approx(), "control: no card, no push")
	_cards({&"recoil": 1})
	_shot(Drum.OUT_MISFIRE)
	check(near.knockback_velocity().is_zero_approx(), "a misfire pushes none")
	_shot()
	check(near.knockback_velocity().is_equal_approx(Vector3(0.0, 0.0, -8.0) * near.call(&"_knockback_scale")), "§8яс.11 1.5 m: pushed away at 8 m/s: %s" % near.knockback_velocity())
	check(far.knockback_velocity().is_zero_approx(), "2.5 m: past 2 m, not pushed")
	check_near(_lost(near), 0.0, "a push, no blow")
	return true


## «Периметр»: the hero takes ×0.6 while the nearest enemy is past 4 m, as ever by one.
func test_cover_while_they_are_far() -> bool:
	_stage()
	var enemy := _dummy(Vector3(0.0, 0.0, -5.0))
	var taken := Tuning.f(&"player/damage_taken_scale", 1.0)
	_cards({&"cover": 1})
	_shooter.advance(0.3)
	check(_shooter.is_covered(), "§8яс.11 the nearest 5 m away: covered")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), taken * 0.6, "incoming ×0.6 (−40 %)")
	enemy.position = Vector3(0.0, 0.0, -3.5)
	_shooter.advance(0.3)
	check(not _shooter.is_covered(), "3.5 m: not")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), taken, "incoming as ever")
	Upgrades.clear()
	enemy.position = Vector3(0.0, 0.0, -6.0)
	_shooter.advance(0.6)
	check(not _shooter.is_covered(), "control: no card, no cover")
	return true


## «Конденсатор»: two shots in a row; the spare fills by the shot's recharge while the
## drum is ready - «больше залп, темп тот же». Task 67: so from its level 2 (at 1 it
## fills twice as long - test_card_levels67).
func test_clip_a_second_charge() -> bool:
	_stage()
	_dummy(Vector3(0.0, 0.0, -3.0))
	_cards({&"clip": 2})
	_shooter.advance(0.3)
	check_eq(_shooter.spare(), 1, "§8яс.11 one charge more, full at the start")
	check(_controller.fire(), "the first shot")
	check(_controller.is_ready(), "§8яс.11 ready again at once: the spare spent")
	check_eq(_shooter.spare(), 0, "the spare gone")
	check(_controller.fire(), "the second in a row")
	check(not _controller.is_ready(), "then the recharge")
	_shooter.advance(5.0)
	check_eq(_shooter.spare(), 0, "the spare stands while the drum recharges")
	_controller.advance(10.0)
	check(_controller.is_ready(), "control: the drum ready after its 10 s")
	_shooter.advance(9.9)
	check_eq(_shooter.spare(), 0, "the spare after the drum, its own 10 s")
	_shooter.advance(0.2)
	check_eq(_shooter.spare(), 1, "full again: the tempo one shot a recharge")
	return true


## «Конденсатор»'s mark (the lead): «×2» in the drum widget's corner while the spare is
## ready, the widget's words' colour; none once it is spent.
func test_clip_mark_on_the_widget() -> bool:
	_stage()
	_dummy(Vector3(0.0, 0.0, -3.0))
	var widget := DrumWidget.new()
	add_node(widget)
	widget.bind(_controller)
	var mark := widget.find_child("SpareMark", false, false) as Label
	check(mark != null, "control: the widget's spare mark")
	if mark == null:
		return true
	mark.refresh()
	check(not mark.visible, "no card: none")
	_cards({&"clip": 1})
	_shooter.advance(0.3)
	mark.refresh()
	check(mark.visible and mark.text == "×2", "§8яс.11 the spare ready: «%s»" % mark.text)
	check_eq(mark.get_theme_color(&"font_color"), UiStyle.COLOR_TEXT, "a neutral colour, no signal one")
	_controller.fire()
	mark.refresh()
	check(not mark.visible, "spent: none")
	return true


## «Пулемётная лента» (§8яу.15, task 50): the drum a roulette (its «?») for the
## strike and Q alike - the firing chambers, the overclocked ones in it, never a
## passive one; the recharge ×0.9 (with «Рулетка» the two multiply).
func test_belt_the_roulette() -> bool:
	_loop_stage(&"kinetic")
	var cooldown := Tuning.f(&"drum/cooldown", 10.0)
	_cards({&"belt": 1})
	_shooter.advance(0.3)
	check(_controller.is_drawn(), "§8яу.15 the drum a roulette")
	check_near(Tuning.f(&"drum/cooldown", 10.0), cooldown * 0.9, "§8яу.15 the recharge ×0.9")
	check(not Upgrades.TUNING.has(&"belt/psychosis") and not SHOOTER_CARDS.TUNING.has(&"belt/psychosis"), "§8яу.15 its psychosis ×0.4 gone")
	_controller.install(2, &"chain")
	var seen := {}
	for i in 60:
		_controller.advance(_controller.cooldown_left() + 0.01)
		var heard: Array[Dictionary] = []
		var listen := func(result: Dictionary) -> void: heard.append(result)
		Events.drum_fired.connect(listen)
		check(_controller.dry_click(), "§8яу.15 Q acts with «Лента»")
		Events.drum_fired.disconnect(listen)
		if not heard.is_empty():
			seen[int(heard[0]["chamber"])] = true
	check(not seen.keys().any(func(chamber: int) -> bool: return _controller.drum.is_passive_chamber(chamber)), "§8яу.15 Q never draws the passive one: %s" % [seen])
	check(seen.has(0) and seen.has(2), "§8яу.15 Q draws the firing ones: %s" % [seen])
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.MUL, ROULETTE.own_tuned(&"decree/roulette_reload"))
	check_near(Tuning.f(&"drum/cooldown", 10.0), cooldown * 0.9 * 0.5, "the lead: with «Рулетка» the recharges multiply")
	_controller.draw = Callable()
	_shooter.advance(0.3)
	check(_controller.is_drawn(), "the decree's end took its draw: the belt's back")
	return true


## «Дублёр»: every 4th module fired cast again at half, 0.5 s on; misfires, the
## cursed one and a trophy not counted (the lead).
func test_doubler_every_fourth() -> bool:
	_loop_stage(ShooterEffects.DOUBLER)
	_dummy(Vector3(0.0, 0.0, -3.0))
	for index in 3:
		_controller.module_cast.emit(&"wave")
	_shot(Drum.OUT_MISFIRE)
	_shot(Drum.OUT_GLITCH)
	_shooter.advance(1.0)
	check_near(_effects.shot_scale(), 1.0, "three modules, a misfire and the cursed one: no repeat")
	_controller.module_cast.emit(&"wave")
	_shooter.advance(0.4)
	check_near(_effects.shot_scale(), 1.0, "the fourth: not before 0.5 s")
	_shooter.advance(0.2)
	check_near(_effects.shot_scale(), 0.5, "§8яс.11 the fourth again at half")
	check_near(_effects.next_scale, 1.0, "the next shot's scale as it was")
	for index in 3:
		_controller.module_cast.emit(&"wave")
	_shooter.advance(1.0)
	check_near(_effects.shot_scale(), 1.0, "three more: no repeat yet (the 8th will)")
	return true


## «Рикошет»: a module's kill - the nearest within 5 m struck for half of that blow,
## once; its own kill no more; a fist's kill none.
func test_ricochet_once() -> bool:
	_loop_stage(ShooterEffects.RICOCHET)
	var first := _dummy(Vector3(0.0, 0.0, -3.0), 50.0)
	var next := _dummy(Vector3(3.0, 0.0, -3.0), 30.0)
	var third := _dummy(Vector3(6.0, 0.0, -3.0))
	var beyond := _dummy(Vector3(-6.0, 0.0, -3.0))
	_effects.strike(first, 60.0, AHEAD, 0.0, &"wave")
	check(_dead(first), "control: the module's blow killed")
	await frames(2)
	check(_dead(next), "§8яс.11 the nearest struck for half of 60: 30, dead")
	check_near(_lost(third), 0.0, "its kill no ricochet: the repeat no more")
	check_near(_lost(beyond), 0.0, "control: past the nearest")
	var near := _dummy(Vector3(0.0, 0.0, 2.0))
	var punched := _dummy(Vector3(0.0, 0.0, 4.0), 10.0)
	punched.hurtbox.take_hit(PlayerDamage.hit(20.0, HitInfo.KIND_MELEE, _player, AHEAD, 0.0))
	await frames(2)
	check_near(_lost(near), 0.0, "a fist's kill: none")
	return true


## The cards' lines as docs/catalog.md's, word for word: «в игре» at 1.5, «сила 1» at 1.
func test_the_cards_as_the_catalog() -> bool:
	var upgrades := _table("Улучшения")
	var rungs := _table("Ступени стилей")
	for power: float in [1.5, 1.0]:
		Tuning.add_modifier(SOURCE, &"upgrade/power", Tuning.Op.SET, power)
		for id: StringName in [&"caliber", &"clip", &"long_range", &"bolt", &"recoil", &"cover"]:
			var row: Array = upgrades.get(Upgrades.title_of(id), ["?", "0", "?"])
			check_eq(Upgrades.line(id, 1), row[1] if power > 1.0 else row[0], "«%s» ур. 1 at power %.1f" % [Upgrades.title_of(id), power])
		check_eq(Upgrades.line(&"belt"), (rungs.get("Пулемётная лента", ["", "?"]) as Array)[1], "the rung at power %.1f (the power never grows it)" % power)
		Tuning.remove_modifiers(SOURCE)
	return true


## The matrix's most (§8яс.15): the loop's (6 s − «Взвод» 1.2) × 0.75 = 3.6 s with the
## shooter's every recharge card - two «Циатим», «Лента», «Барабанная дробь» at its 3 -
## no sooner than 0.9 s; his own defence («Периметр», two «Демпфер») no less than −66 %.
func test_the_most_of_the_style() -> bool:
	_stage()
	var base := Tuning.f(&"drum/cooldown", 10.0)
	var plain := Tuning.f(&"player/damage_taken_scale", 1.0)
	_cards({Upgrades.TSIATIM: 2, &"belt": 1, &"bolt": 1, &"cover": 1, Upgrades.DAMPER: 2})
	for index in 3:
		_shot()
	var loop := 3.6 * Tuning.f(&"drum/cooldown", 10.0) / base
	check(loop >= 0.9, "§8яс.15 the loop's 3.6 s at the most: %.2f s" % loop)
	_dummy(Vector3(0.0, 0.0, -9.0))
	_shooter.advance(0.3)
	var taken := Tuning.f(&"player/damage_taken_scale", 1.0) / plain
	check(taken >= 0.34, "§8яс.15 covered with two dampers: ×%.2f, no less than −66 %%" % taken)
	return true


static func _table(section: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var out := {}
	var inside := false
	for line in text.split("\n"):
		if line.begins_with("## "):
			inside = line.strip_edges() == "## " + section
		elif inside and line.begins_with("| «"):
			var cells := line.split("|")
			var rest: Array[String] = []
			for index in range(2, cells.size() - 1):
				rest.append(cells[index].strip_edges())
			out[cells[1].strip_edges().trim_prefix("«").trim_suffix("»")] = rest
	return out


## Engineering §7.3: the new tick's cost - with no card next to nothing, with every
## card and chamber and twelve enemies well under a frame's share (600 ticks).
func test_its_tick_is_cheap() -> bool:
	_loop_stage(ShooterEffects.DOUBLER)
	for index in 12:
		_dummy(Vector3(float(index % 4) * 2.0 - 3.0, 0.0, -3.0 - float(index / 4) * 2.0))
	var idle_ms := _ticks(600)
	_cards({&"caliber": 2, &"long_range": 1, &"bolt": 1, &"recoil": 1, &"cover": 1, &"clip": 1, &"belt": 1})
	for index in 3:
		_shot()
	var busy_ms := _ticks(600)
	check(idle_ms < 0.05, "§7.3 no card: %.4f ms a tick" % idle_ms)
	check(busy_ms < 0.2, "§7.3 every card, twelve enemies: %.4f ms a tick" % busy_ms)
	return true


## The mean ms of `count` ticks of the shooter's clocks at 60 per second.
func _ticks(count: int) -> float:
	var started := Time.get_ticks_usec()
	for index in count:
		_shooter.advance(1.0 / 60.0)
	return float(Time.get_ticks_usec() - started) / 1000.0 / float(count)
