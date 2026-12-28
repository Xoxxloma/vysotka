## The drum loop (rules §8в.5-11, §8ящ, §8яу.3-4): fists charge the drum, F fires the chamber under the
## hammer; overclocked chambers hit harder for psychosis; the fists glow by the next strike. Stage.add_drum's rig, advance().
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_drum_loop"
const COOLDOWN := 6.0
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const NEXT_SHOT := preload("res://drum/next_shot.gd")
## §8яд.1: the families' colours - the hero's teal, the amber.
const TEAL := Palette.HERO
const AMBER := Palette.ORANGE

var _player: Player
var _controller: DrumController
var _loop: DrumLoop
var _fired: Array[ShotResult] = []
var _captions: Array[String] = []
var _modules: Array[StringName] = []


## A shot's recharge: COOLDOWN x the loop's scale (§8ян.7).
static func _shot() -> float:
	return COOLDOWN * Tuning.f(&"drum/cooldown_scale", DrumController.TUNING[&"drum/cooldown_scale"])


func cleanup() -> void:
	super.cleanup()
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)
	Tuning.remove_modifiers(SOURCE)


## The hero at the origin aiming at -Z; the loop's drum (the wave in chamber 1)
## with `ids` put into chambers 2, 3 ...; in a fight, charged.
func _stage(ids: Array[StringName] = []) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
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


func _on_fired(result: ShotResult) -> void:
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


func test_the_loop_s_knobs() -> bool:
	_stage()
	check(LoopDrum.is_game_drum(_controller), "§8в with the rewards of §8б: the game's drum")
	check(_controller.psychosis_shown() and _controller.hammer_visible(), "§8в.7 psychosis; the next one seen")
	check(DrumController.TUNING.has(&"drum/charge_per_hit"), "F1 knob `drum/charge_per_hit`")
	check_near(DrumController.TUNING[&"drum/charge_per_hit"], 0.4, "§8в.5 0.4 s a swing", 0.0001)
	for gone: StringName in [&"mod/cursed_radius", &"mod/cursed_damage"]:
		check(not ModuleEffects.TUNING.has(gone), "§8яу.1 no %s" % gone)
	return true


func test_f_fires_the_chamber_under_the_hammer_when_charged() -> bool:
	_stage()
	check(_controller.is_enabled() and _controller.rewards(), "the loop with the rewards' drum")
	var shot := _controller.loop_shot()
	check_eq(shot, {"charged": true, "outcome": DrumController.LOOP_SHOT, "module": &"wave"}, "§8в.6, §8ящ.2 charged: the wave fires")
	check_eq(_modules, [&"wave"] as Array[StringName], "the module goes out")
	check_near(_controller.cooldown_left(), _shot(), "the cooldown begins: 6 s x the scale", 0.001)
	var empty := _controller.loop_shot()
	check_eq(empty, {"charged": false, "outcome": DrumController.LOOP_EMPTY, "module": ModuleDb.NONE}, "uncharged: nothing")
	check_eq(_fired.size(), 1, "the drum not touched uncharged")
	_charge()
	_controller.combat_active = false
	check_eq(_controller.loop_shot()["outcome"], DrumController.LOOP_EMPTY, "§8в.8 no live enemies: no shot")
	check(_controller.is_ready() and _fired.size() == 1, "the charge not spent")
	_controller.combat_active = true
	check(_controller.fire() and _fired.size() == 2, "§8ящ.2 F fires in the loop (DrumController.fire: loop_shot)")
	if _fired.size() == 2:
		check_eq(_fired[1].via, DrumController.VIA_F, "its `via` F")
	return true


func test_the_fists_charge_by_a_swing_that_hit_with_no_floor() -> bool:
	_stage()
	_controller.loop_shot()
	check_near(_controller.charge_by_fists(0), 0.0, "§8в.5 a swing that missed: nothing", 0.0001)
	check_near(_controller.charge_by_fists(3), 0.4, "§8в.5 a swing, not an enemy: 0.4 s", 0.0001)
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	fists.swing_resolved.emit(2, 0)
	check_near(_controller.cooldown_left(), _shot() - 0.8, "the fists' swing charges it (DrumLoop)", 0.001)
	fists.swing_resolved.emit(0, 0)
	check_near(_controller.cooldown_left(), _shot() - 0.8, "a miss does not", 0.001)
	# Down to about 1.2 s by the fists' 0.4 s a swing: far under the 4 s floor.
	var swings := roundi((_shot() - 0.8 - 1.2) / 0.4)
	for i in swings:
		_controller.charge_by_fists(1)
	var left := _shot() - 0.8 - 0.4 * swings
	check_near(_controller.cooldown_left(), left, "§8в.5 no 4 s floor for the fists", 0.001)
	_controller.cut_cooldown(0.3)
	check_near(_controller.cooldown_left(), left - 0.3, "§8в.5 nor for «Рекуператор»", 0.001)
	for i in 3:
		_controller.charge_by_fists(1)
	var gap := Tuning.f(&"drum/shot_gap", 0.0)
	check_near(_controller.cooldown_left(), gap, "§8в.5 the gap between two shots is their one floor", 0.001)
	_controller.advance(gap)
	check(_controller.is_ready(), "charged by the fists")
	return true


## §8в.8, §8яд with §8яу.51: a drum with no firing chamber (a passive and empty ones) - the passive next: the mark
## over him grey and crossed, the fists unlit; F fires it: a misfire, «ОСЕЧКА» beside him, the drum on his arm jerks
## idle, the charge spent, nothing cast; the drum turns on round to it.
func test_a_passive_s_misfire_spends_the_charge() -> bool:
	_stage()
	_controller.drum.setup_chambers([&"nozzle", Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
	check(not _controller.wheel_holds(), "control: no firing chamber - the wheel holds nothing")
	await physics_frames(3)
	var mark := _player.get_node_or_null(ChamberMark.NODE_NAME) as ChamberMark
	check(mark != null and mark.shown.get("crossed", false) and mark.shown.get("color", Color.WHITE) == Palette.GREY, "§8яд a passive next: grey, crossed")
	check_eq(_loop.shown(), DrumLoop.Glow.NONE, "§8яд a passive next: the fists never lit")
	var arm := _player.find_child("DrumArm", true, false) as DrumArm
	var jerks := arm.jerks if arm != null else 0
	var shot := _controller.loop_shot()
	var cooldown := _controller.cooldown_left()
	await physics_frames(2)
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has(Strings.of(ChamberMark.MISFIRE_TEXT)), "§8яд a misfire: «ОСЕЧКА» beside him")
	if arm != null:
		check_eq(arm.jerks, jerks + 1, "§8яд the drum jerks idle on his arm")
	check_eq(shot, {"charged": false, "outcome": DrumController.LOOP_MISFIRE, "module": &"nozzle"}, "§8в.8 a misfire: the strike uncharged")
	check(_captions.has("ОСЕЧКА · «Сопло Кораблева»"), "«ОСЕЧКА · «Сопло Кораблева»»")
	check_near(cooldown, _shot(), "§8в.8 the charge spent: the cooldown again", 0.001)
	check_eq(_controller.drum.shot_chamber(), 0, "the drum turned on, round to the passive one (the empty ones skipped)")
	check(_modules.is_empty(), "nothing fired")
	return true


## Rules §8яу.3-4, §8яу.7: a plain chamber's shot adds no psychosis; an
## overclocked one's +10, its damage ×1.5 and its area ×1.25 («Импульс»: 25 in
## 5 m -> 37.5 in 6.25 m); a passive one is never overclocked (§8яу.4а).
func test_an_overclocked_shot_stronger_and_dearer() -> bool:
	_stage([&"nozzle"])
	var near := _creep(Vector3(0.0, 0.0, -4.0))
	var far := _creep(Vector3(0.0, 0.0, -5.8))
	await physics_frames(2)
	var hp := near.health.hp
	_controller.loop_shot()
	check_near(_controller.psychosis_total(), 0.0, "§8яу.7 a plain shot: no psychosis", 0.001)
	check_near(hp - near.health.hp, 25.0, "control: «Импульс» plain 25", 0.01)
	check_near(far.health.hp, far.health.max_hp, "control: 5.8 m off - out of its 5 m", 0.01)
	check(_controller.drum.overclock(&"wave"), "«Импульс» overclocked now")
	check(not _controller.drum.overclock(&"nozzle"), "§8яу.4а «Сопло» never (a passive one)")
	near.health.reset()
	_charge()
	_controller.loop_shot()
	check_near(_controller.psychosis_total(), 10.0, "§8яу.4 an overclocked shot +10", 0.001)
	check_near(near.health.max_hp - near.health.hp, 37.5, "§8яу.3 damage ×1.5: 37.5", 0.01)
	check(far.health.hp < far.health.max_hp, "§8яу.3 area ×1.25: 6.25 m - 5.8 m off struck")
	check_eq(_fired.back().overclocked, true, "§8яу.33 the shot told overclocked")
	return true


## §8в.10 with §8яд.1: the fists glow in the next chamber's family's
## colour - «Импульс» teal, «Разрядник» amber - dim while the drum recharges;
## an overclocked one the glitch's white (§8яу.6); no fight, no glow.
func test_the_fists_glow_by_what_the_strike_does() -> bool:
	_stage([&"nozzle", &"chain"])
	await physics_frames(2)
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.CHARGED, "§8в.10 charged, a module")
	check_eq(DrumLoop.glow_color(_controller), TEAL, "§8яд.1 «Импульс» (the first chamber): its family's teal")
	check_eq(_loop.shown(), DrumLoop.Glow.CHARGED, "drawn")
	check(_loop.glows().size() == 2 and _loop.glows().all(func(glow: Node3D) -> bool: return glow.visible), "on the fists")
	var chain := -1
	for chamber in _controller.drum.chamber_count():
		if _controller.drum.module_at(chamber) == &"chain":
			chain = chamber
	_controller.loop_shot()
	_controller.drum.hammer = chain
	await physics_frames(1)
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.DIM, "§8яд.1 «Разрядник» next, recharging: dim")
	check_eq(DrumLoop.glow_color(_controller), AMBER, "§8яд.1 «Разрядник»: amber")
	check_eq(_loop.shown(), DrumLoop.Glow.DIM, "drawn dim")
	_charge()
	_controller.drum.overclock(&"chain")
	_controller.drum.hammer = chain
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.OVERCLOCKED, "§8яу.6 an overclocked one next, charged")
	check_eq(DrumLoop.glow_color(_controller), Palette.GLITCH, "§8яу.6, task 57: the glitch's white (its ball static)")
	_controller.combat_active = false
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.NONE, "no fight: no glow")
	return true


## Rules §8яд.5б: one chamber fired all the run says its name once - on the screen and beside him; another one than
## last time says its own. A misfire says itself each time and between two shots of one chamber changes nothing.
func test_a_chamber_s_name_only_as_another_fires() -> bool:
	_stage()
	await physics_frames(2)
	var beside: Array[int] = []
	var fired: Array[StringName] = [&"wave", &"wave", &"nozzle", &"wave", &"chain", &"wave"]
	for id in fired:
		# It alone in the drum: a passive among firing ones is passed by the wheel, alone it misfires.
		_controller.drum.setup_chambers([id, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
		_controller.advance(_controller.cooldown_left() + 0.01)
		check(_controller.fire(), "control: %s fired" % id)
		beside.append(HeroCaption.of(_player).said.size())
	check_eq(_captions, ["Импульс Гарина", "ОСЕЧКА · «Сопло Кораблева»", ModuleDb.get_def(&"chain").title, "Импульс Гарина"] as Array[String],
		"on the screen: the first shot, the misfire, each change")
	check_eq(beside, [1, 1, 2, 2, 3, 4] as Array[int], "beside him the same: one more word at each, none at the same again")
	_controller.setup(RandomNumberGenerator.new())
	_captions.clear()
	_controller.loop_shot()
	check_eq(_captions.size(), 1, "a run begun anew: its first shot says its name")
	return true


## §8яд: over the hero the next chamber's mark - its
## letters in its family's colour, dim recharging, bright charged; a refused press blinks it grey. A shot says
## its name beside him 0.6 s.
func test_the_chamber_mark_over_him_and_what_a_shot_says() -> bool:
	_stage([&"nozzle", &"chain"])
	await physics_frames(2)
	var mark := _player.get_node_or_null(ChamberMark.NODE_NAME) as ChamberMark
	check(mark != null, "§8яд the mark over him (the loop puts it there)")
	if mark == null:
		return true
	await physics_frames(1)
	check(mark.shown.get("visible", false), "shown in a fight")
	check_eq(String(mark.shown.get("text", "")), "ИМП", "«Импульс»'s letters (the first chamber)")
	check_eq(mark.shown.get("color", Color.WHITE), TEAL, "its family's teal")
	check(mark.shown.get("bright", false), "charged: bright")
	check(not mark.shown.get("crossed", true), "no misfire ahead")
	_controller.loop_shot()
	await physics_frames(2)
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has("Импульс"), "§8яд its name beside him as it fires: %s" % [caption.said if caption != null else []])
	check(not mark.shown.get("bright", true), "recharging: dim")
	Events.strike_refused.emit(&"pause")
	await physics_frames(2)
	check_eq(mark.shown.get("color", Color.WHITE), Palette.GREY, "§8яд a refused press: the mark blinks grey")
	for chamber in _controller.drum.chamber_count():
		if _controller.drum.module_at(chamber) == &"chain":
			_controller.drum.hammer = chamber
	# Past the refused press's grey blink.
	await seconds(ChamberMark.BLINK_SEC + 0.05)
	check_eq(String(mark.shown.get("text", "")), "РАЗ", "«Разрядник»'s letters")
	# Its icon; by type the hero's teal (chamber/mark_colors 0), by §8яд.1's family amber (1).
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
		check_eq(NEXT_SHOT.family_color(id), TEAL, "§8яд.1 %s teal" % id)
	for id: StringName in [&"heartburst", &"arson", &"chain", &"casing"]:
		check_eq(NEXT_SHOT.family_color(id), AMBER, "§8яд.1 %s amber" % id)
	check_eq(String(ModuleDb.get_def(&"ram_drive").short), "Таран-привод", "the scriptwriter: «Таран-привод», not «Таран» twice")
	return true
