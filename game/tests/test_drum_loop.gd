## The loop of task 10 (rules §8в.5-11, DrumPresets.LOOP): no F, no R; the
## fists charge the drum (a swing that hit -0.4 s, no 4 s floor, «Рекуператор»
## too); the strong strike fires the chamber under the hammer through
## DrumController.strike_shot() - a module or a passive's misfire that spends
## the charge; Q (§8яу.12-16, task 50) only charged: the drum spins and fires a
## loaded chamber drawn at random, its price the charge («Храповик»: a misfire
## half); an overclocked chamber (§8яу.3-4) ×1.5 damage, ×1.25 area, +10
## psychosis, a plain one none; the fists glow by what the strike will do. The rewards' drum (`run/rewards`
## 1) as Stage.add_drum lays it; time moved with advance().
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_drum_loop"
const COOLDOWN := 6.0

var _player: Player
var _controller: DrumController
var _loop: DrumLoop
var _fired: Array[Dictionary] = []
var _captions: Array[String] = []
var _modules: Array[StringName] = []


func cleanup() -> void:
	super.cleanup()
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


## The hero at the origin aiming at -Z; the loop's drum (the wave in chamber 1)
## with `ids` put into chambers 2, 3 ...; in a fight, charged.
func _stage(ids: Array[StringName] = [], preset: float = 7.0) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", preset)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"psychosis/start_accumulated", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"psychosis/gain_scale", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.SET, COOLDOWN)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_loop = rig.loop
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])
	_fired.clear()
	_captions.clear()
	_modules.clear()
	if not Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.connect(_on_fired)
	if not Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.connect(_on_caption)
	_controller.module_cast.connect(func(id: StringName) -> void: _modules.append(id))


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _charge() -> void:
	_controller.advance(_controller.cooldown_left() + 0.01)


func test_the_loop_is_preset_7() -> bool:
	check_eq(DrumPresets.LOOP, 7, "§8в preset 7")
	check_eq(DrumPresets.title(DrumPresets.LOOP), "Петля", "«Петля»")
	check_eq(DrumPresets.LAST, DrumPresets.LOOP, "the last of the F1 buttons")
	check(DrumPresets.takes_rewards(DrumPresets.LOOP), "§8в with the rewards of §8б")
	check(DrumPresets.has_psychosis(DrumPresets.LOOP) and DrumPresets.highlights(DrumPresets.LOOP), "§8в.7 psychosis; the next one seen")
	check(not DrumPresets.can_spin(DrumPresets.LOOP) and DrumPresets.q_mode(DrumPresets.LOOP) == DrumPresets.Q_LOOP, "§8в.6 no R; Q its own")
	check_eq(Tuning.default_of(&"drum/preset") if Tuning.has_key(&"drum/preset") else DrumController.TUNING[&"drum/preset"], 7.0, "§8д.21 the code's default is the loop")
	for key: StringName in [&"drum/charge_per_hit", &"drum/q_misfire_cost", &"drum/ratchet"]:
		check(DrumController.TUNING.has(key), "F1 knob `%s`" % key)
	check_near(DrumController.TUNING[&"drum/charge_per_hit"], 0.4, "§8в.5 0.4 s a swing", 0.0001)
	check_near(DrumController.TUNING[&"drum/q_misfire_cost"], 0.5, "§8яу.16 «Храповик»: a misfire through Q half a charge", 0.0001)
	check_near(DrumController.TUNING[&"drum/ratchet"], 0.0, "§8яу.16 off till bought", 0.0001)
	for gone: StringName in [&"mod/cursed_radius", &"mod/cursed_damage"]:
		check(not ModuleEffects.TUNING.has(gone), "§8яу.1 no %s" % gone)
	return true


func test_the_strike_fires_the_chamber_under_the_hammer_when_charged() -> bool:
	_stage()
	check(_controller.is_loop() and _controller.rewards(), "the loop with the rewards' drum")
	check(_controller.is_in_group(DrumController.GROUP), "Strike finds it in its group")
	var shot := _controller.strike_shot()
	check_eq(shot, {"charged": true, "carries": false, "outcome": DrumController.STRIKE_SHOT, "module": &"wave"}, "§8в.6 charged: the wave fires with the strike")
	check_eq(_modules, [&"wave"] as Array[StringName], "the module goes out")
	check_near(_controller.cooldown_left(), COOLDOWN, "the cooldown begins: 6 s", 0.001)
	var empty := _controller.strike_shot()
	check_eq(empty, {"charged": false, "carries": false, "outcome": DrumController.STRIKE_EMPTY, "module": ModuleDb.NONE}, "§8в.2 uncharged: nothing")
	check_eq(_fired.size(), 1, "the drum not touched by the uncharged strike")
	_charge()
	_controller.combat_active = false
	check_eq(_controller.strike_shot()["outcome"], DrumController.STRIKE_EMPTY, "§8в.8 no live enemies: uncharged")
	check(_controller.is_ready() and _fired.size() == 1, "the charge not spent")
	_controller.combat_active = true
	check(not _controller.fire() and not _controller.spin() and _fired.size() == 1, "§8в.6 F and R do nothing in the loop")
	return true


func test_a_lunge_carries_and_the_strike_stands_aside() -> bool:
	_stage([&"lunge"])
	_controller.drum.hammer = 1
	var shot := _controller.strike_shot()
	check(shot["charged"] and shot["carries"] and shot["module"] == &"lunge", "§8в.6 «Стриж» brings the hero: his blow on arrival")
	return true


func test_the_fists_charge_by_a_swing_that_hit_with_no_floor() -> bool:
	_stage()
	_controller.strike_shot()
	check_near(_controller.charge_by_fists(0), 0.0, "§8в.5 a swing that missed: nothing", 0.0001)
	check_near(_controller.charge_by_fists(3), 0.4, "§8в.5 a swing, not an enemy: 0.4 s", 0.0001)
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	fists.swing_resolved.emit(2, 0)
	check_near(_controller.cooldown_left(), COOLDOWN - 0.8, "the fists' swing charges it (DrumLoop)", 0.001)
	fists.swing_resolved.emit(0, 0)
	check_near(_controller.cooldown_left(), COOLDOWN - 0.8, "a miss does not", 0.001)
	for i in 10:
		_controller.charge_by_fists(1)
	check_near(_controller.cooldown_left(), 1.2, "§8в.5 no 4 s floor for the fists", 0.001)
	_controller.cut_cooldown(0.3, 4.0)
	check_near(_controller.cooldown_left(), 0.9, "§8в.5 nor for «Рекуператор»", 0.001)
	for i in 3:
		_controller.charge_by_fists(1)
	check(_controller.is_ready(), "charged by the fists")
	return true


func test_a_passive_s_misfire_spends_the_charge() -> bool:
	_stage([&"kinetic"])
	_controller.strike_shot()
	check_eq(_controller.drum.shot_chamber(true), 1, "the hammer on «Кинетик»")
	_charge()
	var shot := _controller.strike_shot()
	check_eq(shot, {"charged": false, "carries": false, "outcome": DrumController.STRIKE_MISFIRE, "module": &"kinetic"}, "§8в.8 a misfire: the strike uncharged")
	check(_captions.has("ОСЕЧКА · «Кинетик»"), "«ОСЕЧКА · «Кинетик»»")
	check_near(_controller.cooldown_left(), COOLDOWN, "§8в.8 the charge spent: the cooldown again", 0.001)
	check_eq(_controller.drum.shot_chamber(true), 0, "the drum turned on, round to the wave (§8яу.1: no cursed one)")
	check_eq(_modules.size(), 1, "nothing fired")
	return true


## Rules §8яу.12 (task 50): Q, charged - the drum spins (Events.drum_spun) and
## fires a loaded chamber drawn at random: a module its shot, no strong blow; a
## passive one its misfire; the charge spent (the cooldown again); the hammer
## past the one drawn; the hero held 0.35 s. Uncharged or with no live enemies
## nothing, no pause.
func test_q_spins_and_fires_a_chamber_drawn_at_random() -> bool:
	_stage([&"kinetic", &"chain"])
	var locks: Array[float] = []
	var spins := [0]
	_controller.skip_locked.connect(func(seconds: float) -> void: locks.append(seconds))
	Events.drum_spun.connect(func() -> void: spins[0] += 1, CONNECT_ONE_SHOT)
	check(_controller.dry_click(), "§8яу.12 Q charged: it acts")
	check_eq(_fired.size(), 1, "one shot told")
	var shot: Dictionary = _fired.back()
	check_eq(shot.get("via", &""), DrumController.VIA_Q, "§8яу.33 the shot by Q")
	check([0, 1, 2].has(int(shot["chamber"])), "a loaded chamber drawn: %d" % int(shot["chamber"]))
	var outcome: StringName = shot["outcome"]
	if int(shot["chamber"]) == 1:
		check_eq([outcome, shot["misfire_reason"]], [Drum.OUT_MISFIRE, Drum.REASON_PASSIVE], "§8яу.12 the passive one: its misfire")
	else:
		check_eq(outcome, Drum.OUT_MODULE, "§8яу.12 an active one: its shot")
	check_eq(_controller.drum.hammer, (int(shot["chamber"]) + 1) % 3 if int(shot["chamber"]) < 2 else 0, "§8яу.12 the hammer past the one drawn")
	check_near(_controller.cooldown_left(), COOLDOWN, "§8яу.12 the charge spent, as by the strike", 0.001)
	check_eq(spins[0], 1, "§8яу.12 the drum spun")
	check_eq(locks, [0.35] as Array[float], "§8яу.12 the hero held drum/skip_lock 0.35 s")
	check(not _controller.dry_click(), "§8яу.12 Q only charged")
	_charge()
	_controller.combat_active = false
	check(not _controller.dry_click() and locks.size() == 1, "§8яу.12 no live enemies: nothing, no pause")
	return true


## Rules §8яу.12, §8яу.34: on 6000 presses each loaded chamber comes within ±3 % of
## an equal share - the passive one too; the empty ones never.
func test_q_draws_the_loaded_chambers_alike() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5006
	controller.setup(rng)
	controller.combat_active = true
	controller.install(2, &"kinetic")
	controller.install(4, &"chain")
	var counts := {}
	var seen: Array[Dictionary] = []
	var keep := func(result: Dictionary) -> void: seen.append(result)
	Events.drum_fired.connect(keep)
	for i in 6000:
		controller.advance(controller.cooldown_left() + 0.01)
		controller.dry_click()
	Events.drum_fired.disconnect(keep)
	for result in seen:
		counts[int(result["chamber"])] = int(counts.get(int(result["chamber"]), 0)) + 1
	check_eq(seen.size(), 6000, "each press a shot")
	check_eq(counts.keys().size(), 3, "§8яу.12 only the loaded ones: %s" % [counts])
	for chamber: int in [0, 2, 4]:
		check_near(float(counts.get(chamber, 0)) / 6000.0, 1.0 / 3.0, "§8яу.34 chamber %d a third, ±3 %%" % (chamber + 1), 0.03)
	return true


## Rules §8яу.12: one loaded chamber - Q fires it (no step without a shot, §8яу.14).
func test_q_with_one_chamber_fires_it() -> bool:
	_stage()
	var locks: Array[float] = []
	_controller.skip_locked.connect(func(seconds: float) -> void: locks.append(seconds))
	check(_controller.dry_click(), "§8яу.12 one chamber: Q fires it")
	check_eq(_modules, [&"wave"] as Array[StringName], "the wave")
	check_eq(locks, [0.35] as Array[float], "the hero held")
	return true


## Rules §8яу.16 (task 50): «Храповик» - a misfire through Q half a charge; a shot
## through Q the whole one, and without it a misfire the whole one too.
func test_the_ratchet_halves_q_s_misfire() -> bool:
	_stage([&"kinetic"])
	_controller.install(2, &"chain")
	var costs := {}
	for ratchet: float in [0.0, 1.0]:
		Tuning.add_modifier(SOURCE, &"drum/ratchet", Tuning.Op.SET, ratchet)
		for i in 40:
			_charge()
			_controller.dry_click()
			var shot: Dictionary = _fired.back()
			var key := "%d:%s" % [int(ratchet), "misfire" if shot["outcome"] == Drum.OUT_MISFIRE else String(shot["module"])]
			costs[key] = _controller.cooldown_left()
		Tuning.remove_modifiers(SOURCE)
		_stage([&"kinetic"])
		_controller.install(2, &"chain")
	check_near(float(costs.get("0:misfire", -1.0)), COOLDOWN, "§8яу.16 without it a misfire through Q: the whole charge", 0.001)
	check_near(float(costs.get("1:misfire", -1.0)), COOLDOWN * 0.5, "§8яу.16 with «Храповик»: half", 0.001)
	check_near(float(costs.get("1:chain", -1.0)), COOLDOWN, "§8яу.16 a shot through Q the whole one still", 0.001)
	return true


## Rules §8яу.3-4, §8яу.7 (task 50): a plain chamber's shot adds no psychosis; an
## overclocked one's +10, its damage ×1.5 and its area ×1.25 («Импульс»: 25 in
## 5 m -> 37.5 in 6.25 m); a passive one's misfire 0 - it is never overclocked
## (§8яу.4а, task 64.5).
func test_an_overclocked_shot_stronger_and_dearer() -> bool:
	_stage([&"kinetic"])
	var near := _creep(Vector3(0.0, 0.0, -4.0))
	var far := _creep(Vector3(0.0, 0.0, -5.8))
	await physics_frames(2)
	var hp := near.health.hp
	_controller.strike_shot()
	check_near(_controller.psychosis_total(), 0.0, "§8яу.7 a plain shot: no psychosis", 0.001)
	check_near(hp - near.health.hp, 25.0, "control: «Импульс» plain 25", 0.01)
	check_near(far.health.hp, far.health.max_hp, "control: 5.8 m off - out of its 5 m", 0.01)
	_charge()
	check_eq(_controller.strike_shot()["outcome"], DrumController.STRIKE_MISFIRE, "control: «Кинетик» misfires")
	check_near(_controller.psychosis_total(), 0.0, "§8яу.4 a plain passive's misfire: none", 0.001)
	check(_controller.drum.overclock(&"wave"), "«Импульс» overclocked now")
	check(not _controller.drum.overclock(&"kinetic"), "§8яу.4а «Кинетик» never (a passive one)")
	near.health.reset()
	_charge()
	_controller.strike_shot()
	check_near(_controller.psychosis_total(), 10.0, "§8яу.4 an overclocked shot +10", 0.001)
	check_near(near.health.max_hp - near.health.hp, 37.5, "§8яу.3 damage ×1.5: 37.5", 0.01)
	check(far.health.hp < far.health.max_hp, "§8яу.3 area ×1.25: 6.25 m - 5.8 m off struck")
	check_eq(_fired.back().get("overclocked", false), true, "§8яу.33 the shot told overclocked")
	_charge()
	_controller.strike_shot()
	check_near(_controller.psychosis_total(), 10.0, "§8яу.4а the passive's misfire after it: none", 0.001)
	return true


## §8в.10 with §8яд.1 (task 25): the fists glow in the next chamber's family's
## colour - «Импульс» teal, «Разрядник» amber - dim while the drum recharges;
## a passive next never lights them; an overclocked one violet (§8яу.6); no fight, no glow.
func test_the_fists_glow_by_what_the_strike_does() -> bool:
	_stage([&"kinetic", &"chain"])
	await physics_frames(2)
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.CHARGED, "§8в.10 charged, a module")
	check_eq(DrumLoop.glow_color(_controller), ChamberMark.TEAL, "§8яд.1 «Импульс» (the first chamber): its family's teal")
	check_eq(_loop.shown(), DrumLoop.Glow.CHARGED, "drawn")
	check(_loop.glows().size() == 2 and _loop.glows().all(func(glow: Node3D) -> bool: return glow.visible), "on the fists")
	var chain := -1
	for chamber in _controller.drum.chamber_count():
		if _controller.drum.module_at(chamber) == &"chain":
			chain = chamber
	_controller.strike_shot()
	await physics_frames(1)
	check_eq(_loop.shown(), DrumLoop.Glow.NONE, "§8яд a passive next: never lit")
	check(_loop.glows().all(func(glow: Node3D) -> bool: return not glow.visible), "no glow")
	_controller.drum.hammer = chain
	await physics_frames(1)
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.DIM, "§8яд.1 «Разрядник» next, recharging: dim")
	check_eq(DrumLoop.glow_color(_controller), ChamberMark.AMBER, "§8яд.1 «Разрядник»: amber")
	check_eq(_loop.shown(), DrumLoop.Glow.DIM, "drawn dim")
	_charge()
	_controller.drum.hammer = posmod(chain + 1, _controller.drum.chamber_count())
	if _controller.drum.module_at(_controller.drum.hammer) == &"kinetic":
		check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.NONE, "§8яд charged, a passive next: never lit")
	_controller.drum.overclock(&"chain")
	_controller.drum.hammer = chain
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.OVERCLOCKED, "§8яу.6 an overclocked one next, charged")
	check_eq(DrumLoop.glow_color(_controller), Palette.GLITCH, "§8яу.6, task 57: the glitch's white (its ball static)")
	_controller.combat_active = false
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.NONE, "no fight: no glow")
	return true


## §8яд (task 25, sections 2-3): over the hero the next chamber's mark - its
## letters in its family's colour, dim recharging, bright charged; a passive
## next crossed and grey; a refused press blinks it grey. A shot says its name
## beside him 0.6 s; a misfire «ОСЕЧКА» and the drum on his arm jerks idle.
func test_the_chamber_mark_over_him_and_what_a_shot_says() -> bool:
	_stage([&"kinetic", &"chain"])
	await physics_frames(2)
	var mark := _player.get_node_or_null(ChamberMark.NODE_NAME) as ChamberMark
	check(mark != null, "§8яд the mark over him (the loop puts it there)")
	if mark == null:
		return true
	await physics_frames(1)
	check(mark.shown.get("visible", false), "shown in a fight")
	check_eq(String(mark.shown.get("text", "")), "ИМП", "«Импульс»'s letters (the first chamber)")
	check_eq(mark.shown.get("color", Color.WHITE), ChamberMark.TEAL, "its family's teal")
	check(mark.shown.get("bright", false), "charged: bright")
	check(not mark.shown.get("crossed", true), "no misfire ahead")
	_controller.strike_shot()
	await physics_frames(2)
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has("Импульс"), "§8яд its name beside him as it fires: %s" % [caption.said if caption != null else []])
	check(mark.shown.get("crossed", false) and mark.shown.get("color", Color.WHITE) == ChamberMark.GREY, "§8яд a passive next: grey, crossed")
	check(not mark.shown.get("bright", true), "recharging: dim")
	Events.strike_refused.emit(&"pause")
	await physics_frames(2)
	check_eq(mark.shown.get("color", Color.WHITE), ChamberMark.GREY, "§8яд a refused press: the mark blinks grey")
	_charge()
	var arm := _player.find_child("DrumArm", true, false) as DrumArm
	var jerks := arm.jerks if arm != null else 0
	_controller.strike_shot()
	await physics_frames(2)
	check(caption.said.has(Strings.of(ChamberMark.MISFIRE_TEXT)), "§8яд a misfire: «ОСЕЧКА» beside him")
	if arm != null:
		check_eq(arm.jerks, jerks + 1, "§8яд the drum jerks idle on his arm")
	for chamber in _controller.drum.chamber_count():
		if _controller.drum.module_at(chamber) == &"chain":
			_controller.drum.hammer = chamber
	# Past the refused press's grey blink.
	await seconds(ChamberMark.BLINK_SEC + 0.05)
	check_eq(String(mark.shown.get("text", "")), "РАЗ", "«Разрядник»'s letters")
	# Task 30 (question 44): its icon; by type the hero's teal (chamber/mark_colors
	# 0, the default), by §8яд.1's family amber (1).
	check_eq(mark.shown.get("icon", &""), &"chain", "task 30: «Разрядник»'s icon over him")
	check_eq(mark.shown.get("color", Color.WHITE), Palette.HERO, "by type at the default: the hero's teal")
	Tuning.add_modifier(&"test_drum_loop_marks", &"chamber/mark_colors", Tuning.Op.SET, 1.0)
	await physics_frames(2)
	check_eq(mark.shown.get("color", Color.WHITE), Palette.ORANGE, "chamber/mark_colors 1: its family's amber (§8яд.1)")
	Tuning.remove_modifiers(&"test_drum_loop_marks")
	await physics_frames(2)
	check_eq(mark.shown.get("color", Color.WHITE), Palette.HERO, "back at 0: the hero's teal by type")
	_controller.combat_active = false
	await physics_frames(2)
	check(not mark.visible, "no fight: no mark")
	return true


func test_the_families_colours() -> bool:
	for id: StringName in [&"wave", &"lunge", &"stun"]:
		check_eq(ChamberMark.family_color(id), ChamberMark.TEAL, "§8яд.1 %s teal" % id)
	for id: StringName in [&"heartburst", &"arson", &"chain", &"casing"]:
		check_eq(ChamberMark.family_color(id), ChamberMark.AMBER, "§8яд.1 %s amber" % id)
	check_eq(String(ModuleDb.get_def(&"ram_drive").short), "Таран-привод", "the scriptwriter: «Таран-привод», not «Таран» twice")
	return true


func test_out_of_the_loop_nothing_changes() -> bool:
	_stage([], 3.0)
	check(not _controller.is_loop(), "step 3 is no loop")
	check_eq(_controller.strike_shot(), {"charged": false, "carries": false, "outcome": &"", "module": ModuleDb.NONE}, "strike_shot: nothing out of the loop")
	check_near(_controller.charge_by_fists(1), 0.0, "the fists do not charge", 0.0001)
	check(_controller.fire(), "F fires as before")
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.NONE, "no glow")
	return true
