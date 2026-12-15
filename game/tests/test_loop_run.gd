## The loop's psychosis in a tier's run (task 10, rules §8в.12, §8в.16в,
## §8в.17): the phantoms come with a wave by psychosis as it comes and count in
## it; the scrap of a room cleared at 40+ / 70+ x1.25 / x1.5 (§8яу.10) with its caption; the
## rest in the middle half, before the boss nothing; the boss dead - 0; and the
## record - swings that hit, the loop's shots, the overclocked ones (§8яу.33),
## phantoms killed, breakdowns, psychosis every 5 s, the health at the exit.
## The director with stand-in enemies, as test_tier_augments has it.
extends TestCase

const SOURCE := &"test_loop_run"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_loop_run_meta.cfg"


## Rules §8л.4: the screen before the climb and its purchases are `meta/perks` 0's.
func pinned() -> Dictionary:
	# §8яа (task 22): the loop's old rules here (§8в.12: the rest's half, the
	# boss's nought, the scrap by the old psychosis); the floor's are test_psychosis_floor's.
	return {&"meta/perks": 0.0}.merged(OLD_PSYCHOSIS)

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D
var _drum: DrumController
var _psychosis: PsychosisLoop
var _captions: Array[String] = []


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _build(shop: bool = false) -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 1.0 if shop else 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"psychosis/start_accumulated", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	_player.add_child(health)
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_psychosis = PsychosisLoop.new()
	add_node(_psychosis)
	_psychosis.setup(_drum)
	_captions = []
	if not Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.connect(_on_caption)
	_director.begin(8008)
	await physics_frames(3)


func _enter(type: StringName) -> void:
	var plan := _director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.call(&"_start_tier_room")
	await physics_frames(3)


## Waits till every enemy of the wave has come in (they step out of the ways in turn).
func _all_in() -> void:
	for step in 600:
		if _waves.get_enemies().size() >= _waves.wave_size():
			return
		await physics_frames(1)


func _kill() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)


func test_the_phantoms_come_with_the_wave_and_count_in_it() -> bool:
	await _build()
	check(_drum.is_loop() and _director.rewards_on(), "the loop with §8б")
	_drum.set_psychosis_total(50.0)
	await _enter(TierPlan.FIGHT)
	await _all_in()
	var enemies := _waves.get_enemies()
	var phantoms := enemies.filter(func(enemy: Node3D) -> bool: return Phantom.is_phantom(enemy))
	check(phantoms.size() >= 1 and phantoms.size() <= 2, "§8в.12 at 50: 1-2 phantoms in the wave: %d" % phantoms.size())
	check_eq(_waves.wave_size(), enemies.size(), "§8в.12 counted in the wave's size (its 60 %%): %d" % _waves.wave_size())
	for enemy in enemies:
		if not Phantom.is_phantom(enemy):
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(3)
	if _waves.wave_index + 1 >= _waves.wave_count:
		check_eq(_director.state, RunDirector.State.FIGHT, "§8в.12 the room not cleared while a phantom lives")
	await _kill()
	_drum.set_psychosis_total(10.0)
	await _enter(TierPlan.FIGHT)
	await _all_in()
	check(_waves.get_enemies().filter(func(enemy: Node3D) -> bool: return Phantom.is_phantom(enemy)).is_empty(), "§8в.12 below 40: none")
	return true


func test_the_scrap_by_psychosis_as_the_room_is_cleared() -> bool:
	await _build()
	await _enter(TierPlan.FIGHT)
	var before := _director.run.scrap
	# Low as it comes, 75 as it is cleared: by the clearing.
	_drum.set_psychosis_total(75.0)
	await _kill()
	var base := TierRewards.scrap_for(TierPlan.FIGHT)
	var seventy := floori(base * 1.5 + 0.5)
	check_eq(_director.run.scrap - before, seventy, "§8яу.10 70+ x1.5: %d" % (_director.run.scrap - before))
	check(_captions.has("ЛОМ ×1,5 ЗА ПСИХОЗ: +%d" % seventy), "3ab9ddb «ЛОМ ×1,5: +%d»: %s" % [seventy, _captions])
	await _enter(TierPlan.SKIRMISH)
	before = _director.run.scrap
	_drum.set_psychosis_total(45.0)
	await _kill()
	var skirmish := TierRewards.scrap_for(TierPlan.SKIRMISH)
	var half_up := floori(skirmish * 1.25 + 0.5)
	check_eq(_director.run.scrap - before, half_up, "§8яу.10 40+ x1.25, half up (R-51): %d" % half_up)
	check(_captions.has("ЛОМ ×1,25 ЗА ПСИХОЗ: +%d" % half_up), "«ЛОМ ×1,25: +%d»" % half_up)
	await _enter(TierPlan.FIGHT)
	before = _director.run.scrap
	_drum.set_psychosis_total(20.0)
	_captions.clear()
	await _kill()
	check_eq(_director.run.scrap - before, base, "below 40: as it was")
	check(_captions.has("ЛОМ +%d" % base), "its caption as it was")
	return true


func test_the_rests_and_the_boss() -> bool:
	await _build()
	_drum.add_psychosis(40.0, false)
	var base := _drum.psychosis_base()
	await _enter(TierPlan.REST)
	check_near(_drum.psychosis_accumulated(), 20.0, "§8в.12 the rest in the middle: half (40 -> 20)", 0.01)
	await _enter(TierPlan.REST_BOSS)
	check_near(_drum.psychosis_accumulated(), 20.0, "§8в.12 the rest before the boss: nothing", 0.01)
	await _enter(TierPlan.BOSS)
	var boss: Node3D = _waves.get_enemies()[0] if not _waves.get_enemies().is_empty() else null
	Events.boss_fell.emit(boss)
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.VICTORY, "control: the tier won")
	check_near(_drum.psychosis_accumulated(), 0.0, "R-51 the boss dead: 0", 0.01)
	check_near(_drum.psychosis_total(), base, "the base stays", 0.01)
	return true


func test_the_loop_s_record() -> bool:
	await _build()
	var log := RunLog.new()
	add_node(log)
	log.setup(_director, _drum, _player, _waves)
	_director.begin(8008)
	await physics_frames(3)
	_drum.set_psychosis_total(50.0)
	await _enter(TierPlan.FIGHT)
	await _all_in()
	log.call(&"_on_swing_resolved", 3, 0)
	log.call(&"_on_swing_resolved", 0, 0)
	log.call(&"_on_swing_resolved", 1, 1)
	Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": &"wave", "chamber": 0})
	Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": &"chain", "chamber": 2, "overclocked": true, "via": DrumController.VIA_Q})
	_drum.last_spin = {"chamber": 2, "content": Drum.HOLDS_MODULE, "module": &"chain", "via": DrumController.VIA_Q}
	Events.drum_spun.emit()
	Events.drum_fired.emit({"outcome": Drum.OUT_MISFIRE, "module": &"kinetic", "chamber": 1, "misfire_reason": Drum.REASON_PASSIVE})
	var phantom := _waves.get_enemies().filter(func(enemy: Node3D) -> bool: return Phantom.is_phantom(enemy))
	check(not phantom.is_empty(), "control: a phantom at 50")
	if not phantom.is_empty():
		(phantom[0].get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE, _player))
	_drum.set_psychosis_total(100.0)
	await physics_frames(2)
	for i in 70:
		log.advance(0.25)
	var record: Dictionary = log.call(&"_room_record", false)
	check_eq(int(record.get("swings_hit", -1)), 2, "§8в.17 swings that hit (a swing of three is one, a miss none)")
	check_eq(int(record.get("loop_shots", -1)), 2, "§8в.17 the shots: two modules, not the misfire")
	check_eq(int(record.get("overclocked_shots", -1)), 1, "§8яу.33 the overclocked shots")
	check_eq(int(record.get("spins", -1)), 0, "§8яу.12 Q's spin is its shot's, not an R")
	check_eq(int(record.get("misfires", -1)), 1, "the misfire apart")
	check_eq(int(record.get("phantoms_killed", -1)), 1 if not phantom.is_empty() else 0, "§8в.17 phantoms killed")
	check_eq(int(record.get("breakdowns", -1)), 1, "§8в.17 the breakdowns")
	var tier: Dictionary = log.tier_snapshot()
	var loop: Dictionary = tier.get("loop", {})
	check_eq(loop, {"swings_hit": 2, "shots": 2, "overclocked_shots": 1, "phantoms_killed": 1 if not phantom.is_empty() else 0, "breakdowns": 1}, "§8в.17, §8яу.33 the tier's counts")
	var curve: Array = tier.get("psychosis_curve", [])
	check(curve.size() >= 3, "§8в.17 psychosis every 5 s: %d samples" % curve.size())
	for i in range(1, curve.size()):
		var gap := float(curve[i][0]) - float(curve[i - 1][0])
		check(gap >= 4.99 and gap <= 5.3, "every 5 s (± a tick): %.2f" % gap)
	check_near(float(curve.back()[1]), 100.0, "the value: base + accumulated then", 0.01)
	check_near(float(tier.get("hp_exit", 0.0)), -1.0, "no exit yet", 0.001)
	await _enter(TierPlan.BOSS)
	(_player.get_node(^"Health") as Health).apply_hit(HitInfo.make(30.0, HitInfo.KIND_MELEE))
	Events.boss_fell.emit(null)
	await physics_frames(2)
	check_near(float(log.tier_snapshot().get("hp_exit", -1.0)), 70.0, "§8в.17 the health at the exit", 0.01)
	return true
