## Rules §8яс.11 (task 44.5, step 2; matrix v3, the lead's answers): the agile's
## cards, the crit and the crossings of game-developer2 - by their lines. The crit:
## on each hit of the fists, the strike out of a dash or the strong strike on each
## target, × crit/mult, its white number «×2»/«×3» over it, Events.player_crit; by
## chance («Глазомер» ×2: 45 %) or for sure («Выпад»: the first blow after a dash, once
## in 2 s; «Добивание»: the target stunned); «Болевая точка» ×3; no crit on an added
## blow («Туполин» strikes those on its dash's way with 35 % of a fist - both steps; 60 % till task 65.10).
## «Уклон» (`dodge`; task 67.2 remade - test_dead_cards67); «Наскок» the strike out of a dash
## pushes as the strong strike; «Вездеход» +1 dash charge, +25 health; «Искра» a crit
## cuts the drum 0.4 s; «Картечь» a shot with an enemy within 2 m - the charged strong
## strike's blow round the hero 3 m; «Пробой» 2 s after a shot the fist breaks
## armour and a shield as a shot. Lines at power 1.5 and 1 (the catalog's two columns).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_agile_crits44"
const HP := 1000.0
const PUNCH_FRAMES := 8

var _player: Player
var _rig: Stage.DrumRig
var _crits: Array = []


func cleanup() -> void:
	if Events.player_crit.is_connected(_on_crit):
		Events.player_crit.disconnect(_on_crit)
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	_crits.clear()


## Step 2 at power 1.5, a floor, the hero at the origin aiming -Z, the drum's rig
## (Stage.add_drum: its StyleEffects too), the crit's draw pinned to `chance`.
func _stage(chance: float = 0.0) -> void:
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)
	Tuning.set_value(Upgrades.POWER, 1.5)
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, chance)
	# Task 67: a sure crit past the cap of all sources (crit/chance_max 0.6).
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, maxf(chance, Crit.TUNING[&"crit/chance_max"]))
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = Vector3.ZERO
	_player.set_aim_override(Vector3.FORWARD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	_rig.drum.setup(rng)
	_rig.drum.combat_active = true
	Events.player_crit.connect(_on_crit)


func _on_crit(enemy: Node3D, hit: HitInfo) -> void:
	_crits.append([enemy, hit.amount])


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = HP
	enemy.health.reset()
	return enemy


func _fists() -> Fists:
	return _player.weapon_mount.get_node(^"Fists") as Fists


## One punch at the aim; what `enemy` took of it.
func _punch(enemy: Enemy) -> float:
	var before := enemy.health.hp
	check(_fists().try_swing(), "control: a punch")
	await physics_frames(PUNCH_FRAMES)
	return before - enemy.health.hp


## A dash east to its end.
func _dash() -> void:
	check(_player.dash_toward(Vector3.RIGHT), "control: a dash")
	var frames := 0
	while _player.is_dashing() and frames < 60:
		await physics_frames(1)
		frames += 1


func test_a_crit_doubles_a_punch_its_number_over_the_target() -> bool:
	_stage(1.0)
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	var took := await _punch(creep)
	check_near(took, 20.0, "§8яс.11 a crit: a punch's 10 ×2", 0.01)
	check_eq(_crits.size(), 1, "§8яс.11 Events.player_crit for it")
	var numbers := _player.get_tree().get_nodes_in_group(Crit.NUMBER_GROUP)
	check(numbers.size() == 1 and (numbers[0] as Label3D).text == "×2", "§8яс.11 its number over the target: «×2»")
	if not numbers.is_empty():
		var colour: Color = (numbers[0] as Label3D).modulate
		check(colour.r > 0.95 and colour.g > 0.95 and colour.b > 0.95, "§8яс.11 white (no signal colour): %s" % colour)
	await seconds(Crit.NUMBER_SEC + 0.2)
	check(_player.get_tree().get_nodes_in_group(Crit.NUMBER_GROUP).is_empty(), "§8яс.11 the number gone after 0.6 s")
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	await seconds(0.6)
	check_near(await _punch(creep), 10.0, "§8яс.11 no crit: the punch as it was", 0.01)
	return true


func test_keen_eye_twice_45_percent_its_lines() -> bool:
	_stage()
	Upgrades.apply({&"keen_eye": 2})
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)
	check_near(Crit.tuned(&"crit/chance"), 0.3, "task 67 «Глазомер» ур. 2: 30 % (its two copies gone)", 0.0001)
	check_eq(StyleCards.line(&"keen_eye"), "шанс крита кулаком 30%, крит — двойной урон", "the catalog's line at power 1.5, ур. 2")
	check_eq(StyleCards.line(&"opening"), "первый удар после рывка — крит, не чаще раза в 2 с", "«Выпад»'s line")
	check_eq(StyleCards.line(&"dodge"), "рывок из-под замаха врага рядом: перезарядка F −0,5 с, не чаще раза в 2 с", "67.2 «Уклон»'s line at 1.5")
	Tuning.set_value(Upgrades.POWER, 1.0)
	check_eq(StyleCards.line(&"keen_eye"), "шанс крита кулаком 20%, крит — двойной урон", "the catalog's line at power 1, ур. 2")
	check_eq(StyleCards.line(&"dodge"), "рывок из-под замаха врага рядом: перезарядка F −0,5 с, не чаще раза в 2 с", "67.2 «Уклон»'s line at 1: seconds, no power")
	return true


func test_opening_crits_the_first_blow_after_a_dash_once_in_2_s() -> bool:
	_stage()
	Upgrades.apply({&"opening": 1})
	_player.global_position = Vector3(-3.0, 0.0, 0.0)
	await physics_frames(2)
	await _dash()
	var creep := _creep(_player.global_position + Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	check_near(await _punch(creep), 20.0, "§8яс.11 «Выпад»: the first blow after the dash a crit", 0.01)
	# Past the series' window: each blow its first punch (10).
	await seconds(0.7)
	check_near(await _punch(creep), 10.0, "§8яс.11 the next one not", 0.01)
	await _dash_back(creep)
	check_near(await _punch(creep), 10.0, "§8яс.11 within 2 s of the last: not again", 0.01)
	await seconds(2.0)
	await _dash_back(creep)
	check_near(await _punch(creep), 20.0, "§8яс.11 2 s on: the first blow after a dash a crit again", 0.01)
	return true


## A dash off and back beside `creep` (west, east), aiming at it.
func _dash_back(creep: Enemy) -> void:
	_player.global_position = creep.global_position + Vector3(-3.0, 0.0, 1.5)
	await physics_frames(2)
	await _dash()
	_player.global_position = creep.global_position + Vector3(0.0, 0.0, 1.5)
	await physics_frames(2)


## Task 67.2: «Уклон» no cut of the damage taken after a dash any more (test_dead_cards67 has its new way).
func test_dodge_after_a_dash_and_the_second_wind() -> bool:
	_stage(1.0)
	Upgrades.apply({&"dodge": 1, &"second_wind": 1})
	await physics_frames(2)
	await _dash()
	await physics_frames(2)
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), 1.0, "67.2 «Уклон»: no cut of the damage taken after a dash", 0.001)
	await seconds(1.1)
	var creep := _creep(_player.global_position + Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	check_near(await _punch(creep), 30.0, "§8яс.11 «Болевая точка»: a crit ×3", 0.01)
	var numbers := _player.get_tree().get_nodes_in_group(Crit.NUMBER_GROUP)
	check(not numbers.is_empty() and (numbers[0] as Label3D).text == "×3", "§8яс.11 its number «×3»")
	return true


func test_tupolin_strikes_those_on_its_way_35_percent_no_crit() -> bool:
	_stage(1.0)
	Upgrades.apply({Upgrades.TUPOLIN: 3})  # Task 67: level 3 - 35 % (the lead: 25 / 30 / 35), the dash +75 %.
	var on_way := _creep(Vector3(1.6, 0.0, 0.3))
	var beside := _creep(Vector3(1.6, 0.0, 3.5))
	await physics_frames(3)
	await _dash()
	await physics_frames(3)
	check_near(HP - on_way.health.hp, 3.5, "65.10 «Туполин»: one on its way takes 35 % of a fist's 10, once, no crit", 0.01)
	check_near(beside.health.hp, HP, "§8яс.11 one beside it nothing")
	check(_crits.is_empty(), "§8яс.11 an added blow: no crit")
	check_eq(Upgrades.line(Upgrades.TUPOLIN), "рывок на 75% длиннее и бьёт всех на пути: 35% удара кулаком", "65.10 its line at 1.5")
	return true


## The lead after e3752f4a: «Туполин»'s blow a fist's - a brute's armour takes it as a
## punch (×0.25, counted), no breach as a shot's.
func test_tupolin_is_a_fist_s_blow_to_armour() -> bool:
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	Guards.new_run()
	_stage()
	Upgrades.apply({Upgrades.TUPOLIN: 3})  # Task 67: level 3 - 35 % (the lead: 25 / 30 / 35), the dash +75 %.
	var brute := BRUTE_SCENE.instantiate() as Enemy
	brute.setup(null, null)
	brute.position = Vector3(2.0, 0.0, 1.3)
	add_node(brute)
	var armor := (brute as Brute).armor()
	check(armor != null and armor.is_intact(), "control: armoured")
	var hp := brute.health.hp
	await physics_frames(3)
	await _dash()
	await physics_frames(3)
	check(armor != null and armor.is_intact() and armor.hits() == 1, "§8яс.11 «Туполин» to armour: a punch counted, not broken as by a shot")
	check_near(hp - brute.health.hp, 3.5 * Guards.tuned(&"brute/armor_fist_scale"), "§8яс.11 and taken as a punch: 3.5 × 0.25", 0.01)
	return true


func test_dash_ram_and_armored() -> bool:
	_stage()
	var charges := Tuning.f(&"player/dash_charges", 1.0)
	var most := Tuning.f(&"player/max_hp", 100.0)
	Upgrades.apply({&"dash_ram": 1, &"armored": 1})
	check_near(Tuning.f(&"player/dash_charges", 1.0), charges + 1.0, "§8яс.11 «Вездеход»: +1 dash charge")
	check_near(Tuning.f(&"player/max_hp", 100.0), most + 25.0, "§8яс.11 «Вездеход»: +25 health")
	_player.global_position = Vector3(-3.0, 0.0, 0.0)
	await physics_frames(2)
	await _dash()
	var creep := _creep(_player.global_position + Vector3(0.0, 0.0, -1.5))
	await physics_frames(1)
	check(_fists().try_dash_strike(), "control: the strike out of the dash")
	var knocked := false
	for i in 30:
		await physics_frames(1)
		knocked = knocked or creep.is_knocked()
	check(knocked, "§8яс.11 «Наскок»: knocked as by the strong strike (into enemies and hazards)")
	return true


func test_spark_and_execute() -> bool:
	_stage()
	Upgrades.apply({&"spark": 1, &"execute": 1})
	_rig.drum.call(&"_start_cooldown", 6.0)
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	creep.stun(2.0)
	await physics_frames(3)
	var before := _rig.drum.cooldown_left()
	var took := await _punch(creep)
	check_near(took, 20.0, "§8яс.11 «Добивание»: on the stunned always a crit", 0.01)
	var gone := before - _rig.drum.cooldown_left()
	check_near(gone, 0.4 + PUNCH_FRAMES / 60.0, "§8яс.11 «Искра»: the crit cut the drum 0.4 s", 0.03)
	return true


func test_buckshot_and_breach_on_a_shot() -> bool:
	_stage()
	Upgrades.apply({&"buckshot": 1, &"breach": 1})
	var near := _creep(Vector3(0.0, 0.0, -1.5))
	var round_him := _creep(Vector3(2.5, 0.0, 0.0))
	var far := _creep(Vector3(5.0, 0.0, 0.0))
	await physics_frames(3)
	var shots := ModuleDb.ids().filter(func(id: StringName) -> bool: return not ModuleDb.is_passive(id))
	Events.drum_fired.emit({"outcome": &"module", "module": shots[0], "chamber": 0})
	await physics_frames(2)
	check_near(HP - round_him.health.hp, 20.0, "§8яс.11 «Картечь»: an enemy within 2 m - the charged strong strike's 20 round him 3 m", 0.01)
	check_near(far.health.hp, HP, "§8яс.11 beyond 3 m nothing")
	var seen: Array[HitInfo] = []
	var hear := func(_enemy: Node3D, hit: HitInfo) -> void: seen.append(hit)
	Events.enemy_hit.connect(hear)
	# The blow round him pushed `near` off at 16 m/s: a fresh one before his fist.
	near = _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	await _punch(near)
	check(not seen.is_empty() and Guards.is_shot(seen[-1]), "§8яс.11 «Пробой»: 2 s after a shot the fist breaks armour and a shield as a shot")
	await seconds(2.2)
	seen.clear()
	await _punch(near)
	check(not seen.is_empty() and not Guards.is_shot(seen[-1]), "§8яс.11 2 s on: a fist's blow again")
	Events.enemy_hit.disconnect(hear)
	return true
