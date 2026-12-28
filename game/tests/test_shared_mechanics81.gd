## The shared mechanics (design «Общие механики: отброс, оглушение, замедление»): slow is the third shared
## mechanic, and the style cards pay for the three in their own currency.
## - A slow: its walk, its windup and its blow at its share alike - a creep's windup and
##   lunge last longer, never shorter (the dodge's window only grows); the stun laid on
##   it is never stretched; its seconds the hero's; none on an elite or a boss's role.
## - «Уклон»: the first 1 / 2 / 3 blows on a stunned or slowed enemy, each stretch of it, a
##   sure crit (no chance of one needed).
## - «Неваляшка»: while he stands the enemies within 3 m (3.5 at 3) slowed 30 / 35 / 40 %;
##   it wears off soon after he moves.
## - «Периметр»: a stunned enemy counts none; a slowed one counts.
## - «Дальнобой»: those a drum's shot hit slowed 30 / 35 / 40 % for 2 / 2 / 2.5 s; a fist or
##   a passive's blow not.
## - «Препарат Н-7»: a blow on a dazed one +2 / 3 / 4 % a unit over cobalt, never over +60 %;
##   the break - «Неваляшка» + «Н-7» + «Без тормозов» at a high psychosis: both caps hold, a punch on a
##   slowed one at most ×1.6 × 1.6.
## - The cards' lines at their levels (power 1.5, the game's).
## («Торсион» - test_torsion51; «Пятилетка» - test_shove_cards; «Амплитуда» - test_psych50;
## «Встречный» - test_dead_cards67.)
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LINES := preload("res://drum/module_lines.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const TUMBLER := preload("res://player/tumbler.gd")
const SOURCE := &"test_shared_mechanics81"
const AHEAD := Vector3(0.0, 0.0, -1.0)
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _rig: Stage.DrumRig
## The run whose cards the shooter's effects ask about (RunState.has_card).
var _run := RunState.new()


## No psychosis ladder (psychosis/ladder 0): this file's own numbers at a psychosis level; the ladder's steps are test_psychosis_ladder58's.
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 0.0}


func cleanup() -> void:
	for action: StringName in [&"move_right"]:
		Input.action_release(action)
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming AHEAD (step 2, power 1.5, no crit by chance); with
## `drum` the rewards' drum and its effects by him (Stage.add_drum), psychosis from 0.
func _stage(drum: bool = false) -> void:
	_run = RunState.new()
	_knob(CardMarks.STEP_KEY, 2.0)
	_knob(CardMarks.POWER, 1.5)
	_knob(&"crit/chance", 0.0)
	_knob(&"creep/damage", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_player.health.set_max_hp(100000.0)
	if not drum:
		return
	for row: Array in [[&"drum/enabled", 1.0], [&"psychosis/start_accumulated", 0.0],
			[&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
		_knob(row[0] as StringName, row[1] as float)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player, func() -> RunState: return _run)
	var rng := RandomNumberGenerator.new()
	rng.seed = 81
	_rig.drum.setup(rng)
	_rig.drum.combat_active = true


func _creep(at: Vector3, target: bool = false, elite: bool = false) -> Creep:
	var enemy := CREEP_SCENE.instantiate() as Creep
	enemy.setup(_player if target else null, null)
	enemy.position = at
	if elite:
		enemy.make_elite()
	add_node(enemy)
	enemy.health.max_hp = 100000.0
	enemy.health.reset()
	return enemy


## A fist's blow of 10 on `enemy` through the crit's decision.
func _fist(enemy: Enemy, amount: float = 10.0) -> HitInfo:
	var hit := HitInfo.make(amount, HitInfo.KIND_MELEE, _player, AHEAD, 0.0)
	Crit.apply(hit, enemy.hurtbox)
	return hit


# --- the slow ------------------------------------------------------------------------

## The frames `enemy` stays in `state` from now (120 at most).
func _frames_in(enemy: Creep, state: int) -> int:
	var count := 0
	while enemy.state == state and count < 120:
		await physics_frames(1)
		count += 1
	return count


func test_a_slow_stretches_the_windup_and_the_blow_alike() -> bool:
	_stage()
	var plain := _creep(Vector3(-1.2, 0.0, -1.0), true)
	await physics_frames(2)
	plain.call(&"_enter", Creep.State.WINDUP)
	var plain_windup: int = await _frames_in(plain, Creep.State.WINDUP)
	var plain_lunge: int = await _frames_in(plain, Creep.State.LUNGE)
	plain.free()
	var slowed := _creep(Vector3(1.2, 0.0, -1.0), true)
	await physics_frames(2)
	slowed.slow(10.0, 0.5)
	check_near(WorldTime.of(slowed), 0.5, "81.3 a slow of 50 %: its whole time at half", 0.001)
	slowed.call(&"_enter", Creep.State.WINDUP)
	var slow_windup: int = await _frames_in(slowed, Creep.State.WINDUP)
	var slow_lunge: int = await _frames_in(slowed, Creep.State.LUNGE)
	check(plain_windup >= 20 and plain_windup <= 28, "control: the windup 0.4 s (%d frames)" % plain_windup)
	check(slow_windup >= plain_windup * 2 - 2, "81.3 slowed by half: the windup twice as long (%d vs %d frames)" % [slow_windup, plain_windup])
	check(slow_lunge >= plain_lunge, "81.3 the lunge never shorter (%d vs %d frames)" % [slow_lunge, plain_lunge])
	check(slow_windup + slow_lunge > plain_windup + plain_lunge, "81.3 the dodge's window only grows")
	return true


func test_a_slow_never_stretches_a_stun_its_seconds_the_hero_s() -> bool:
	_stage()
	var creep := _creep(Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	creep.slow(2.0, 0.5)
	creep.stun(1.0)
	await seconds(0.9)
	check(creep.is_stunned(), "control: stunned at 0.9 s")
	await seconds(0.2)
	check(not creep.is_stunned(), "81.3 the stun 1 s, slowed or not")
	check(creep.is_slowed(), "the slow on")
	await seconds(1.0)
	check(not creep.is_slowed(), "81.3 the slow's 2 s the hero's")
	check_near(WorldTime.of(creep), 1.0, "its time whole again", 0.001)
	return true


## Each slow lives its own seconds, the strongest of those alive holds, none add up - whichever came first; a stronger
## one that outlives a weaker leaves nothing of it.
func test_two_slows_each_for_its_own_seconds() -> bool:
	_stage()
	var first := _creep(Vector3(-2.0, 0.0, -3.0))
	var second := _creep(Vector3(2.0, 0.0, -3.0))
	var longer := _creep(Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	first.slow(0.3, 0.5)
	first.slow(1.0, 0.7)
	second.slow(1.0, 0.7)
	second.slow(0.3, 0.5)
	longer.slow(0.3, 0.7)
	longer.slow(1.0, 0.5)
	for creep: Creep in [first, second, longer]:
		check_near(WorldTime.of(creep), 0.5, "both alive: the stronger, never the two together", 0.001)
	await seconds(0.5)
	check_near(WorldTime.of(first), 0.7, "the strong short one over: the weak one's share", 0.001)
	check_near(WorldTime.of(second), 0.7, "the same laid the other way round", 0.001)
	check_near(WorldTime.of(longer), 0.5, "the strong one is the longer: its share still", 0.001)
	await seconds(0.7)
	for creep: Creep in [first, second, longer]:
		check(not creep.is_slowed() and is_equal_approx(WorldTime.of(creep), 1.0), "1 s, the hero's: all over")
	return true


func test_no_slow_on_an_elite_or_a_boss() -> bool:
	_stage()
	var elite := _creep(Vector3(-2.0, 0.0, -3.0), false, true)
	var desk := _creep(Vector3(2.0, 0.0, -3.0))
	desk.traits.append(Traits.DAZE_PROOF)
	var plain := _creep(Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	for enemy: Enemy in [elite, desk, plain]:
		enemy.slow(2.0, 0.5)
	check(not elite.is_slowed() and is_equal_approx(WorldTime.of(elite), 1.0), "81.3 an elite never slowed")
	check(not desk.is_slowed() and is_equal_approx(WorldTime.of(desk), 1.0), "81.3 a daze-proof body (the Kadrovik's trait) never slowed")
	check(plain.is_slowed(), "control: a plain one slowed")
	return true


# --- «Уклон» -----------------------------------------------------------------------

func test_dodge_sure_crits_a_stretch() -> bool:
	_stage()
	Upgrades.apply({&"dodge": 1})
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check(not _fist(creep).crit, "neither stunned nor slowed: no crit")
	creep.stun(0.5)
	check(_fist(creep).crit, "81.3 stunned: the first blow a crit")
	check(not _fist(creep).crit, "81.3 level 1: the second not")
	await seconds(0.6)
	creep.slow(1.5, 0.7)
	check(_fist(creep).crit, "81.3 slowed: a new stretch, its first blow a crit")
	creep.stun(0.3)
	check(not _fist(creep).crit, "stunned within the same stretch: none more")
	await seconds(1.6)
	check(not creep.is_slowed() and not creep.is_stunned(), "control: the stretch over")
	Upgrades.apply({&"dodge": 3})
	creep.stun(1.0)
	var crits := 0
	for i in 4:
		crits += 1 if _fist(creep).crit else 0
	check_eq(crits, 3, "81.3 level 3: the first three blows of a stretch")
	return true


## Rules §8яяд.4: weakened is burning and wounded too, on one no slow takes.
func test_a_burning_elite_pays_the_cards_of_the_weakened() -> bool:
	_stage(true)
	var elite := _creep(Vector3(0.0, 0.0, -1.5), false, true)
	elite.health.set_max_hp(100000.0)
	elite.health.reset()
	await physics_frames(2)
	elite.slow(2.0, 0.5)
	check(not elite.is_slowed(), "control: no slow takes an elite")
	Upgrades.apply({&"dodge": 1, &"execute": 1, &"n7": 1})
	_rig.drum.add_psychosis(10.0)
	await physics_frames(3)
	var plain := _fist(elite)
	check(not plain.crit, "not weakened: no crit")
	check_near(Crit.chance(elite), 0.0, "nor a chance of one")
	var shot := Shot.new(&"arson", _player, _rig.effects)
	WOUNDS.lay(elite, &"arson", shot, 1.0, 1.0, WOUNDS.LOOK.Kind.FIRE)
	check_near(Crit.chance(elite), 0.3, "«Добивание»: +30 % on a burning one")
	_knob(&"crit/chance_max", 0.0)
	check(_fist(elite).crit, "«Уклон»: the first blow a crit")
	var second := _fist(elite)
	check(not second.crit, "level 1: the second not")
	check(second.amount > plain.amount * 1.05, "«Препарат Н-7»: harder on a burning one: %s and %s" % [plain.amount, second.amount])
	elite.stun(1.0)
	check(_fist(elite).crit, "«Добивание»: on a stunned one every blow is a crit")
	await seconds(1.3)
	check(not elite.is_weakened(), "control: burnt out")
	WOUNDS.lay(elite, &"arson", shot, 1.0, 1.0, WOUNDS.LOOK.Kind.FIRE)
	check(_fist(elite).crit, "«Уклон»: burning anew is a new stretch")
	return true


# --- «Неваляшка» -------------------------------------------------------------------

func test_tumbler_slows_those_near_while_he_stands() -> bool:
	_stage()
	Upgrades.apply({&"tumbler": 1})
	var near := _creep(Vector3(0.0, 0.0, -3.2))
	var far := _creep(Vector3(0.0, 0.0, -5.0))
	var tumbler := _player.get_node(^"Tumbler") as TUMBLER
	await seconds(0.3)
	check(not near.is_slowed(), "not before he stands")
	await seconds(0.4)
	check(tumbler.is_standing(), "control: he stands")
	check(near.is_slowed(), "81.3 one 3.2 m off (3 m and its body): slowed")
	check_near(WorldTime.of(near), 0.7, "81.3 level 1: 30 %", 0.001)
	check(not far.is_slowed(), "one 5 m off: not")
	Input.action_press(&"move_right")
	await physics_frames(2)
	check(not tumbler.is_standing(), "control: he walks")
	await seconds(0.4)
	check(not near.is_slowed(), "81.3 he moved: the slow wears off")
	Input.action_release(&"move_right")
	_player.global_position = Vector3.ZERO
	Upgrades.apply({&"tumbler": 3})
	near.global_position = Vector3(0.0, 0.0, -3.8)
	await seconds(0.6)
	check(near.is_slowed(), "81.3 level 3: 3.5 m and its body")
	check_near(WorldTime.of(near), 0.6, "81.3 level 3: 40 %", 0.001)
	return true


# --- «Периметр», «Дальнобой» --------------------------------------------------------

func test_cover_a_stunned_one_counts_none_a_slowed_one_counts() -> bool:
	_stage(true)
	_run.upgrades[&"cover"] = 1
	Upgrades.apply(_run.upgrades)
	var creep := _creep(Vector3(0.0, 0.0, -2.0))
	await seconds(0.5)
	check(not _rig.shooter.is_covered(), "control: an enemy within 4 m - no cover")
	creep.stun(1.0)
	await seconds(0.3)
	check(_rig.shooter.is_covered(), "81.3 the one near stunned: covered")
	await seconds(0.9)
	creep.slow(2.0, 0.5)
	await seconds(0.3)
	check(not _rig.shooter.is_covered(), "81.3 a slowed one counts: no cover")
	return true


func test_long_range_slows_those_a_shot_hit() -> bool:
	_stage(true)
	Upgrades.apply({&"long_range": 1})
	var shot := _creep(Vector3(-2.0, 0.0, -3.0))
	shot.health.set_max_hp(1000.0)
	shot.health.reset()
	# Out of the shot's reach.
	var punched := _creep(Vector3(0.0, 0.0, -11.0))
	var passive := _creep(Vector3(2.0, 0.0, -11.0))
	await physics_frames(2)
	_rig.effects.cast(&"wave")
	punched.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, _player, AHEAD, 0.0))
	passive.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_DRUM, _player, AHEAD, 0.0, &"nozzle"))
	check(shot.is_slowed(), "81.3 a drum's shot hit it: slowed")
	check_near(WorldTime.of(shot), 0.7, "level 1: 30 %", 0.001)
	check(not punched.is_slowed(), "a fist's blow: not")
	check(not passive.is_slowed(), "a passive's blow: not")
	await seconds(1.9)
	check(shot.is_slowed(), "still at 1.9 s")
	await seconds(0.2)
	check(not shot.is_slowed(), "81.3 level 1: 2 s")
	Upgrades.apply({&"long_range": 3})
	shot.global_position = Vector3(-2.0, 0.0, -3.0)
	await physics_frames(2)
	_rig.effects.cast(&"wave")
	check_near(WorldTime.of(shot), 0.6, "81.3 level 3: 40 %", 0.001)
	await seconds(2.4)
	check(shot.is_slowed(), "level 3: still at 2.4 s (2.5 s)")
	return true


# --- «Препарат Н-7» and the break ----------------------------------------------------

func test_n7_a_blow_on_a_dazed_one_and_the_break_s_caps() -> bool:
	_stage(true)
	Upgrades.apply({&"n7": 1})
	_rig.drum.add_psychosis(10.0)
	await physics_frames(3)
	var rate := 0.02 * float(PSYCH_EFFECTS.card_scale())
	check_near(Tuning.f(&"crit/held_bonus", 0.0), minf(10.0 * rate, 0.6), "81.3 level 1: +2 % a unit over cobalt", 0.001)
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check_near(_fist(creep).amount, 10.0, "a calm one: the blow as it is", 0.001)
	creep.stun(1.0)
	check_near(_fist(creep).amount, 10.0 * (1.0 + minf(10.0 * rate, 0.6)), "81.3 a stunned one: more by it", 0.001)
	# The break: «Неваляшка» + «Н-7» + «Без тормозов» at level 3, a high psychosis.
	Upgrades.apply({&"tumbler": 3, &"n7": 3, &"nobrakes": 3})
	_rig.drum.add_psychosis(80.0)
	var near := _creep(Vector3(0.0, 0.0, -2.5))
	await seconds(0.6)
	check(near.is_slowed(), "control: he stands, the one near slowed")
	check_near(Tuning.f(&"crit/held_bonus", 0.0), 0.6, "81.3 «Н-7» held at its own cap +60 %", 0.001)
	var fists := Tuning.f(&"fists/damage_scale", 1.0)
	check(fists <= 1.6 + 0.001, "«Без тормозов» held at psy/fists_max +60 %% (%.3f)" % fists)
	var blow: float = _fist(near, 10.0 * fists).amount
	check(blow <= 10.0 * 1.6 * 1.6 + 0.01, "81.3 the break: a punch on a slowed one at most ×1.6 × 1.6 (%.2f)" % blow)
	return true


# --- the lines -----------------------------------------------------------------------

func test_the_cards_lines_by_level() -> bool:
	_knob(CardMarks.POWER, 1.5)
	var rows := {
		&"dodge": ["Первый удар по ослабленному врагу — крит. Ослаблен тот, кто оглушён, замедлен, горит или ранен.",
			"Первые 2 удара по ослабленному врагу — крит. Ослаблен тот, кто оглушён, замедлен, горит или ранен.",
			"Первые 3 удара по ослабленному врагу — крит. Ослаблен тот, кто оглушён, замедлен, горит или ранен."],
		&"tumbler": ["Герой простоял 0,5 с: его не сдвинуть, входящий урон −20%, враги в 3 м замедлены на 30%.",
			"Герой простоял 0,5 с: его не сдвинуть, входящий урон −23%, враги в 3 м замедлены на 35%.",
			"Герой простоял 0,3 с: его не сдвинуть, входящий урон −25%, враги в 3,5 м замедлены на 40%."],
		&"cover": ["Пока в 4 м нет врагов, входящий урон −40%. Оглушённые не в счёт.",
			"Пока в 4 м нет врагов, входящий урон −46%. Оглушённые не в счёт.",
			"Пока в 3,5 м нет врагов, входящий урон −50%. Оглушённые не в счёт."],
		&"long_range": ["Выстрел барабана бьёт на 15% дальше и шире, длину «Стрижа» не меняет. Первое попадание замедляет врага на 30% на 2 с.",
			"Выстрел барабана бьёт на 22% дальше и шире, длину «Стрижа» не меняет. Первое попадание замедляет врага на 35% на 2 с.",
			"Выстрел барабана бьёт на 30% дальше и шире, длину «Стрижа» не меняет. Первое попадание замедляет врага на 40% на 2,5 с."],
		&"sweep": ["Чем выше психоз, тем дальше и шире бьёт кулак и дальше отбрасывает: +1% за единицу над кобальтом.",
			"Чем выше психоз, тем дальше и шире бьёт кулак и дальше отбрасывает: +3% за каждые 2 над кобальтом.",
			"Чем выше психоз, тем дальше и шире бьёт кулак и дальше отбрасывает: +2% за единицу над кобальтом."],
		&"n7": ["Чем выше психоз, тем сильнее удар по ослабленному: +2% за единицу над кобальтом, до +60%. Ослаблен тот, кто оглушён, замедлен, горит или ранен.",
			"Чем выше психоз, тем сильнее удар по ослабленному: +3% за единицу над кобальтом, до +60%. Ослаблен тот, кто оглушён, замедлен, горит или ранен.",
			"Чем выше психоз, тем сильнее удар по ослабленному: +4% за единицу над кобальтом, до +60%. Ослаблен тот, кто оглушён, замедлен, горит или ранен."],
		&"five_year": ["Удар врага о стену или о другого врага снимает время с перезарядки барабана. −0,5 с за удар, до 1,5 с за действие.",
			"Удар врага о стену или о другого врага снимает время с перезарядки барабана. −0,75 с за удар, до 1,5 с за действие.",
			"Удар врага о стену или о другого врага снимает время с перезарядки барабана. −1 с за удар, до 1,5 с за действие."],
	}
	for id: StringName in rows:
		for level in 3:
			check_eq(Upgrades.line(id, level + 1), rows[id][level], "81.3 «%s» ур. %d" % [Upgrades.title_of(id), level + 1])
	var modules := {
		&"counter": ["Рывок впритирку мимо врага в замахе оглушает его. Оглушение 1 с, впритирку — до 1 м.",
			"Рывок впритирку мимо врага в замахе оглушает его. Оглушение 1,5 с, впритирку — до 1,5 м.",
			"Рывок впритирку мимо врага в замахе оглушает его. Оглушение 1,5 с, впритирку — до 1,5 м. " + Strings.fill(&"MOD_COUNTER_LEVEL3", {"radius": 2})],
	}
	for id: StringName in modules:
		for level in 3:
			check_eq(LINES.augment_line(id, level + 1), modules[id][level], "81.3 «%s» ур. %d" % [id, level + 1])
	return true
