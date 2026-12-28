## The crit of a drum's shot (§8яф.23, ShotCrit) by its rules: none with no source; one draw decides the whole shot
## and its pool, over the cap of the shots' strength; the fists' payers never hear it; «Дублёр»'s repeat goes by its
## shot's; «Рикошет»'s half has it in and draws none; its number as the fists' crit's; one seed, one row of crits.
extends TestCase

const SOURCE := &"test_shot_crit"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const TOUGH := 100000.0
const WAVE := &"wave"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _shooter: ShooterEffects
var _run := RunState.new()
## The fists' crits heard.
var _said: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Crit.take(SOURCE)
	if Events.player_crit.is_connected(_on_player_crit):
		Events.player_crit.disconnect(_on_player_crit)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


func _on_player_crit(_enemy: Node3D, _hit: HitInfo) -> void:
	_said += 1


## The hero at the origin aiming -Z, his drum as the game rigs it in a fight, `ids` in its chambers.
func _stage(ids: Array[StringName] = [WAVE]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player, func() -> RunState: return _run)
	_controller = rig.drum
	_effects = rig.effects
	_shooter = rig.shooter
	_shooter.set_physics_process(false)
	LoopDrum.start(_controller, 1, ids)
	Events.player_crit.connect(_on_player_crit)
	_said = 0
	await physics_frames(2)


func _dummy(at: Vector3, hp: float = TOUGH) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = hp
	dummy.health.reset()
	return dummy


## What `cast` takes off `enemy`.
func _taken(enemy: Dummy, cast: Callable) -> float:
	var before := enemy.health.hp
	cast.call()
	return before - enemy.health.hp


func _wave() -> void:
	_effects.cast(WAVE)


func _chance(share: float) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.SET, share)


## Every shot a crit: the chance over any draw.
func _sure() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, 1.0)


func test_no_source_no_crit() -> bool:
	await _stage()
	var foe := _dummy(Vector3(0.0, 0.0, -2.0))
	var plain := _taken(foe, _wave)
	check(plain > 0.0, "control: the wave hurts")
	for index in 40:
		check_near(_taken(foe, _wave), plain, "§8яф.23 no card, no trophy: no shot is a crit")
	return true


## One draw for all: at 0.5 each shot is a crit on every one it hits or on none; the fists' payers never hear it.
func test_one_draw_for_the_whole_shot() -> bool:
	await _stage()
	var foes: Array[Dummy] = [_dummy(Vector3(0.0, 0.0, -2.0)), _dummy(Vector3(2.0, 0.0, 0.0)), _dummy(Vector3(-2.0, 0.0, 0.0))]
	var plain := _taken(foes[0], _wave)
	_chance(0.5)
	var crits := 0
	for index in 60:
		var before: Array[float] = []
		for foe in foes:
			before.append(foe.health.hp)
		_wave()
		var first := (before[0] - foes[0].health.hp) / plain
		check(is_equal_approx(first, 1.0) or absf(first - ShotCrit.tuned(&"shot_crit/mult")) < 0.001, "a shot's blow plain or ×2 and no more: ×%.3f" % first)
		for index_foe in foes.size():
			check_near((before[index_foe] - foes[index_foe].health.hp) / plain, first, "§8яф.23 one draw: every one hit alike")
		if first > 1.5:
			crits += 1
	check(crits > 0 and crits < 60, "control: at 0.5 some of 60 shots are crits, some not: %d" % crits)
	check_eq(_said, 0, "§8яф.23 Events.player_crit (the fists' payers) never hears a shot's crit")
	return true


## The common cap: whatever the sources add up to, a share of the shots stays plain.
func test_the_cap_of_the_chance() -> bool:
	await _stage()
	var foe := _dummy(Vector3(0.0, 0.0, -2.0))
	var plain := _taken(foe, _wave)
	_chance(1.0)
	Crit.give(SOURCE, func(_target: Actor) -> float: return 1.0)
	check_near(Crit.chance(foe), Crit.tuned(&"crit/chance_max"), "the fists' chance under the common cap")
	var plains := 0
	for index in 60:
		if _taken(foe, _wave) < plain * 1.5:
			plains += 1
	check(plains > 0 and plains < 60, "§8яф.23 the sources never over the common cap: some of 60 shots are plain: %d" % plains)
	return true


## Over the strength's cap: a shot already at `module/damage_max` is ×2 more by its crit.
func test_the_crit_lies_over_the_shot_s_cap() -> bool:
	await _stage()
	var foe := _dummy(Vector3(0.0, 0.0, -2.0))
	_effects.next_scale = 100.0
	var capped := _taken(foe, _wave)
	_sure()
	_effects.next_scale = 100.0
	check_near(_taken(foe, _wave), capped * ShotCrit.tuned(&"shot_crit/mult"), "§8яф.23 the crit over module/damage_max", 0.01)
	return true


## A module with no blow draws nothing: the next shot's crit is the same with it before or not.
func test_a_module_with_no_damage_draws_nothing() -> bool:
	await _stage()
	_dummy(Vector3(0.0, 0.0, -2.0))
	_chance(0.5)
	var rows: Array[Array] = []
	for between: Array in [[], [&"casing", &"stim"]]:
		_run.run_seed = 77
		Events.tier_room_started.emit(Contracts.room({"level": 1, "room": 1}))
		var foe := _dummy(Vector3(0.0, 0.0, 2.0))
		var row: Array[float] = []
		for index in 24:
			for id: StringName in between:
				_effects.cast(id)
			row.append(_taken(foe, _wave))
		rows.append(row)
	check_eq(rows[1], rows[0], "§8яф.23 «Панцирь» and «Стимулятор» between never moves the crits' row")
	check(rows[0].count(rows[0][0]) < rows[0].size(), "control: both crits and plain ones in it")
	return true


## The run's seed: a room's row of crits the same whatever was before it, another seed's another.
func test_one_seed_one_row() -> bool:
	await _stage()
	var foe := _dummy(Vector3(0.0, 0.0, -2.0))
	_chance(0.5)
	var rows: Array[Array] = []
	for run_seed: int in [4101, 9, 4101]:
		_run.run_seed = run_seed
		Events.tier_room_started.emit(Contracts.room({"level": 1, "room": 1}))
		var row: Array[float] = []
		for index in 40:
			row.append(_taken(foe, _wave))
		rows.append(row)
	check_eq(rows[2], rows[0], "one seed, one row of the shots' crits")
	check(rows[1] != rows[0], "another seed, another row")
	return true


## The pool of «Керогаз» goes by its shot's draw: each of its ticks a crit, its number said once.
func test_a_pool_goes_by_its_shot() -> bool:
	await _stage([&"arson"])
	var foe := _dummy(_effects.throw_point())
	var ticks: Array[float] = []
	var on_hit := func(_enemy: Node3D, hit: HitInfo) -> void: ticks.append(hit.shot_crit)
	Events.enemy_hit.connect(on_hit)
	_sure()
	var give_up := tree.get_frame() + 300
	_effects.cast(&"arson")
	while ticks.is_empty() and tree.get_frame() < give_up:
		await physics_frames(1)
	_chance(0.0)
	await seconds(1.5)
	Events.enemy_hit.disconnect(on_hit)
	check(ticks.size() >= 3, "control: the pool burnt him: %d ticks" % ticks.size())
	check(ticks.all(func(by: float) -> bool: return by > 1.0), "§8яф.23 a pool lit by a crit burns by it, the chance gone since: %s" % [ticks])
	check(tree.get_nodes_in_group(Crit.NUMBER_GROUP).size() <= 1 and foe.health.hp < TOUGH, "its number once, no row of them")
	return true


## The crit's number: the fists' one, once an enemy a shot.
func test_its_number_over_the_enemy() -> bool:
	await _stage()
	_dummy(Vector3(0.0, 0.0, -2.0))
	_dummy(Vector3(2.0, 0.0, 0.0))
	_wave()
	check_eq(tree.get_nodes_in_group(Crit.NUMBER_GROUP).size(), 0, "a plain shot has none")
	_sure()
	_wave()
	check_eq(tree.get_nodes_in_group(Crit.NUMBER_GROUP).size(), 2, "§8яф.23 a crit's number over each it hit")
	return true


## «Дублёр»: the repeat goes by its shot's crit, whatever the chance is by then.
func test_the_doubler_repeats_its_shot_s_crit() -> bool:
	_run.upgrades = {ShooterEffects.DOUBLER: 1}
	await _stage()
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
	var foe := _dummy(Vector3(0.0, 0.0, -2.0))
	var hits: Array[float] = []
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == foe:
			hits.append(hit.shot_crit)
	Events.enemy_hit.connect(on_hit)
	for index in roundi(ShooterEffects.tuned(&"doubler/every")) - 1:
		_controller.module_cast.emit(WAVE)
	_sure()
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
	_controller.module_cast.emit(WAVE)
	_chance(0.0)
	var before := hits.size()
	_shooter.advance(ShooterEffects.tuned(&"doubler/delay") + 0.1)
	check_eq(hits.size(), before + 1, "control: the repeat struck once")
	check(hits[-1] > 1.0, "§8яф.23 the repeat of a crit is a crit")
	hits.clear()
	_wave()
	check_near(hits[-1], 1.0, "the next shot draws its own")
	Events.enemy_hit.disconnect(on_hit)
	return true


## «Рикошет»: half of the chamber's blow, the crit of the one that killed in it; no draw of its own.
func test_the_ricochet_takes_half_and_draws_none() -> bool:
	_run.upgrades = {ShooterEffects.RICOCHET: 1}
	await _stage()
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
	var reach := ShooterEffects.tuned(&"ricochet/radius")
	_dummy(Vector3(0.0, 0.0, -2.0), 1.0)
	var next := _dummy(Vector3(0.0, 0.0, -2.0 - reach + 0.5))
	var killing: Array[float] = []
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if hit.tag == WAVE:
			killing.append(hit.amount)
		elif enemy == next:
			killing.append(hit.shot_crit)
	Events.enemy_hit.connect(on_hit)
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"module/wave/radius", Tuning.Op.SET, 3.0)
	_wave()
	await frames(2)
	Events.enemy_hit.disconnect(on_hit)
	check_eq(killing.size(), 2, "control: the wave killed one, the ricochet struck the other: %s" % [killing])
	if killing.size() == 2:
		check_near(next.health.max_hp - next.health.hp, killing[0] * ShooterEffects.tuned(&"ricochet/scale"), "half of the crit that killed, no second crit", 0.01)
		check_near(killing[1], ShotCrit.tuned(&"shot_crit/mult"), "what it holds of the crit is known")
	return true


## «Взыскание»: its third hit's more is of the blow without its crit, and is no crit itself.
func test_the_penalty_counts_the_blow_without_its_crit() -> bool:
	await _stage()
	check(_controller.take_trophy(Trophies.PENALTY) >= 0, "control: the trophy in its slot")
	var foe := _dummy(Vector3(0.0, 0.0, -2.0))
	var plain := _taken(foe, _wave)
	var more: Array[HitInfo] = []
	var on_hit := func(_enemy: Node3D, hit: HitInfo) -> void:
		if hit.tag == Trophies.PENALTY:
			more.append(hit)
	Events.enemy_hit.connect(on_hit)
	_sure()
	for index in roundi(Tuning.f(&"trophy/penalty/every", 3.0)) - 1:
		await seconds(Tuning.f(&"trophy/penalty/gap", 0.5) + 0.1)
		foe.global_position = Vector3(0.0, 0.0, -2.0)  # Back from where the wave threw him.
		await physics_frames(1)
		_wave()
	await physics_frames(3)
	Events.enemy_hit.disconnect(on_hit)
	check_eq(more.size(), 1, "control: one penalty for its count of hits")
	for hit in more:
		check_near(hit.amount, plain * Tuning.f(&"trophy/penalty/more", 1.0), "§8яф.23 one plain blow more, the crit not doubled on", 0.01)
		check_near(hit.shot_crit, 1.0, "no crit of its own")
	return true
