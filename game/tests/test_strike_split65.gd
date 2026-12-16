## Task 65 (rules §8ящ, `[АВТОР]` 16.12: «удар точно должен быть отдельно»): in the
## drum's loop RMB is the strong strike alone - the solo blow: 30 (a creep's
## health), a push of 17 m/s (the author: 20 «немного перебор»), 1 s before the
## next, the guards broken as by a shot; the drum never asked, the charge kept.
## F (the pad's RB) fires the chamber under the hammer at once, an aim chamber at
## the cursor as Q's; Q is the random shot as ever. No knob of a mode: the probe's
## `strike/mode` and its hold are gone. The hints name F and no shot on RMB. The
## numbers are the task's (§8ящ).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_strike_split65"
const COOLDOWN := 6.0
const NUMBERS: Dictionary[StringName, float] = {
	&"strike/solo_damage": 30.0, &"strike/solo_knockback": 17.0, &"strike/solo_cooldown": 1.0, &"strike/solo_guard": 1.0,
}

var _player: Player
var _strike: Strike
var _controller: DrumController
var _fired: Array[Dictionary] = []
var _broken: Array = []


func cleanup() -> void:
	super.cleanup()
	Input.action_release(&"grab")
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	if Events.guard_broken.is_connected(_on_broken):
		Events.guard_broken.disconnect(_on_broken)
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", float(Guards.LOOP_PRESET))  # the code's default, the loop (§8д.21)
	DrumController.numbers_of = -99


## The hero at the origin aiming at -Z, the loop's drum charged in a fight (the
## wave under the hammer).
func _stage() -> void:
	Input.action_release(&"grab")
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(Guards.LOOP_PRESET))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.SET, COOLDOWN)
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_strike = _player.weapon_mount.get_node(^"Strike") as Strike
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_fired.clear()
	if not Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.connect(_on_fired)


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _on_broken(enemy: Node3D, guard: StringName, cause: StringName) -> void:
	_broken.append([enemy, guard, cause])


## A creep that stands where it is put; `hp` its health (a creep's own 30 by default).
func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


func test_the_knobs_and_no_mode() -> bool:
	_stage()
	await physics_frames(2)
	for key: StringName in NUMBERS:
		check(Tuning.has_key(key), "§8ящ `%s` in F1 from the start" % key)
		check_near(Tuning.default_of(key), NUMBERS[key], "§8ящ default of `%s`" % key, 0.0001)
	check(not Tuning.has_key(&"strike/mode") and not Tuning.has_key(&"strike/hold_sec"), "§8ящ the probe's switch and hold are gone")
	return true


## RMB: the solo blow - 30 (a creep of 30 falls), 17 m/s, 1 s before the next; no shot, the charge kept.
func test_rmb_is_the_strike_alone() -> bool:
	_stage()
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	var weak := _creep(Vector3(1.2, 0.0, -1.2), 30.0)
	var pushes: Array[float] = []
	var heard := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			pushes.append(hit.knockback)
	Events.enemy_hit.connect(heard)
	await physics_frames(2)
	check(_controller.is_ready(), "control: the drum charged")
	check(_strike.try_strike(), "RMB winds up")
	await seconds(_strike.windup() + 0.02)
	Events.enemy_hit.disconnect(heard)
	check(_fired.is_empty(), "§8ящ no shot with the blow")
	check(_controller.is_ready() and _controller.cooldown_left() <= 0.0, "§8ящ the charge kept")
	check_near(_lost(creep), 30.0, "§8ящ the solo blow 30", 0.01)
	check(not is_instance_valid(weak) or weak.health.is_dead(), "§8ящ a creep of 30 falls to one blow")
	check_eq(pushes.size(), 1, "one hit")
	if pushes.size() == 1:
		check_near(pushes[0], 17.0, "§8ящ the push 17 m/s (the author: 20 too much)", 0.01)
	check(_strike.cooldown_left() > 0.8, "§8ящ its own pause of 1 s: %.2f" % _strike.cooldown_left())
	check(not _strike.is_ready(), "no blow in the pause")
	var refused := _strike.refusals
	_strike.press()
	check_eq(_strike.refusals, refused + 1, "a press early in the pause refused (a dry click)")
	await seconds(1.0)
	check(_strike.is_ready(), "ready after 1 s")
	return true


## F fires the chamber under the hammer at once, no blow; not charged - denied; Q the random shot as ever.
func test_f_fires_and_q_as_ever() -> bool:
	_stage()
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	var hammer := _controller.drum.module_at(_controller.drum.shot_chamber(true))
	check(_controller.fire(), "§8ящ F fires in the loop")
	check_eq(_fired.size(), 1, "one shot")
	if _fired.size() == 1:
		check_eq(_fired[0].get("via"), DrumController.VIA_F, "through F")
		check_eq(_fired[0].get("module"), hammer, "the chamber under the hammer")
	check_near(_controller.cooldown_left(), COOLDOWN, "the drum recharges", 0.1)
	check(not _strike.is_winding_up() and _strike.blows == 0, "no strike with it")
	var denied: Array[int] = [0]
	var on_denied := func() -> void: denied[0] += 1
	Events.drum_denied.connect(on_denied)
	check(not _controller.fire(), "not charged: F does nothing")
	Events.drum_denied.disconnect(on_denied)
	check_eq(denied[0], 1, "and says so (the drum's denial)")
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.dry_click(), "§8яу.12 Q fires a random chamber")
	check_eq(_fired.back().get("via"), DrumController.VIA_Q, "through Q")
	check(is_instance_valid(creep), "the creep stood by")
	return true


## The real F key (`drum_fire`) in a fight fires; RMB held or tapped never does.
func test_the_keys() -> bool:
	_stage()
	_creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	Input.action_press(&"grab")
	await seconds(0.5)
	Input.action_release(&"grab")
	await physics_frames(2)
	check(_strike.blows == 1 and _fired.is_empty(), "§8ящ RMB held: one blow, no shot")
	await seconds(1.0)
	Input.action_press(&"drum_fire")
	await physics_frames(2)
	Input.action_release(&"drum_fire")
	await physics_frames(2)
	check_eq(_fired.size(), 1, "§8ящ F fired the chamber")
	if _fired.size() == 1:
		check_eq(_fired[0].get("via"), DrumController.VIA_F, "by F")
	return true


## The solo blow breaks the guards as a shot (`strike/solo_guard` 1) - a shield
## from the front, a brute's armour at once; 0 - the guards hold it.
func test_it_breaks_the_guards() -> bool:
	_stage()
	_broken = []
	Events.guard_broken.connect(_on_broken)
	var elite := CREEP_SCENE.instantiate() as Enemy
	elite.setup(null, null)
	elite.position = Vector3(0.0, 0.0, -1.5)
	elite.make_elite()
	elite.give_shield()
	add_node(elite)
	elite.face(Vector3.BACK)
	await physics_frames(2)
	var shield := elite.guard_of(EliteShield) as EliteShield
	check(shield != null and shield.is_intact(), "the elite's shield faces the hero")
	var hp := elite.health.hp
	check(_strike.try_strike(), "RMB winds up")
	await seconds(_strike.windup() + 0.02)
	check(shield != null and not shield.is_intact(), "§8ящ the solo blow breaks the shield from the front")
	check(hp > elite.health.hp, "and lands")
	elite.queue_free()
	await seconds(1.05)
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(null, null)
	brute.position = Vector3(0.0, 0.0, -1.8)
	add_node(brute)
	await physics_frames(2)
	var armor := brute.armor()
	check(armor != null and armor.is_intact(), "the brute armoured")
	check(_strike.try_strike(), "RMB winds up again")
	await seconds(_strike.windup() + 0.02)
	check(armor != null and not armor.is_intact(), "§8ящ the solo blow breaks the armour")
	check(_broken.has([brute, Guards.ARMOR, Guards.CAUSE_AS_SHOT]), "as a shot - its own cause (65: no shot for the lessons and the record)")
	brute.queue_free()
	await seconds(1.05)
	Tuning.add_modifier(SOURCE, &"strike/solo_guard", Tuning.Op.SET, 0.0)
	var held := BRUTE_SCENE.instantiate() as Brute
	held.setup(null, null)
	held.position = Vector3(0.0, 0.0, -1.8)
	add_node(held)
	await physics_frames(2)
	check(_strike.try_strike(), "RMB winds up, `strike/solo_guard` 0")
	await seconds(_strike.windup() + 0.02)
	check(held.armor() != null and held.armor().is_intact(), "§8ящ `strike/solo_guard` 0: the armour holds it")
	Events.guard_broken.disconnect(_on_broken)
	return true


## The hints: the loop's line names F, RMB «сильный удар» with no shot; the drum's
## help, the first hints and the guards' first words say the strike breaks guards and F shoots.
func test_the_hints_name_f() -> bool:
	_stage()
	await physics_frames(1)
	var loop := GameHud.controls_text(true, false, false, true, true)
	check(loop.contains(Settings.hint("{drum_fire} — выстрел", false)), "§8ящ the line names F: %s" % loop)
	check(GameHud.controls_text(true, false).contains("ПКМ — сильный удар") and not GameHud.controls_text(true, false).contains("ПКМ — сильный удар / выстрел"), "§8ящ RMB: no shot on it")
	check(PauseOverlay.controls_text(true, false).contains(Settings.hint("{drum_fire} — выстрел", false)), "the pause names F")
	check(Strings.of(&"HELP_DRUM_TEXT").contains("{drum_fire} стреляет") and Strings.of(&"HELP_DRUM_TEXT").contains("не стреляет"), "the drum's help: F shoots, the strike does not")
	check(Strings.of(&"FIRST_DRUM_FULL").contains("{drum_fire}"), "the first hint of a full drum names F")
	check(Strings.of(&"FIRST_AIM_CHAMBER").contains("{drum_fire}") and not Strings.of(&"FIRST_AIM_CHAMBER").contains("{grab}"), "an aim chamber: F at the cursor, no aim on RMB")
	check(Strings.of(&"WORD_ARMOR_FIRST").contains("сильный удар") and Strings.of(&"WORD_SHIELD_FIRST").contains("сильный удар"), "the guards' first words name the strike")
	for key: StringName in [&"HINT_LOOP_WORDS", &"HELP_DRUM_TEXT", &"CARD_HERO_TEXT", &"TALK_TEACHER_HOW_1_2"]:
		check_eq(Strings.of(StringName(String(key) + "_SPLIT")), String(key) + "_SPLIT", "no `%s_SPLIT` left (its words are the key's)" % key)
		check_eq(Strings.of(StringName(String(key) + "_HOLD")), String(key) + "_HOLD", "no `%s_HOLD` left" % key)
	return true
