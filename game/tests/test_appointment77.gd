## Task 77.3 (docs/tasks/77_playtest_task76.md, the author on task-76b: «испытание
## где надо продержаться - 2 проблемы 60с это очень много / сократить до 30 но врагов
## оставить столько же + после окончания времени сдела тогда уж анимацию всем врагам
## что они умирают, сейчас они просто исчезают»). «Приём по записи» (§8яэ.6, tier 3's
## only trial of holding out): 30 s; no fewer enemies come in it than came in the old
## 45 s - denser; at its end every one standing dies - a death as a kill's (Health's
## died: his look's own death and body), the decree's blow, no kill of the hero's (no
## loot of a kill); the room cleared with its reward as ever.
extends TestCase

const SOURCE := &"test_appointment77"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const OLD_SEC := 45.0
const OLD_FLOOR := 3.0

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _stub: Node3D
var _spawned: Array[Node3D] = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A fight room of tier 3 by the director (test_decrees_t3_71's), stub enemies.
func _fight(run_seed: int) -> void:
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_stub = PlayerStub.new()
	add_node(_stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE,
			Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _stub, _waves, scenes)
	_spawned = []
	_waves.enemy_spawned.connect(func(enemy: Node3D) -> void: _spawned.append(enemy))
	_director.begin(run_seed)
	await physics_frames(3)
	_director.basement_talk().exit_asked.emit()
	await physics_frames(6)
	check_eq(_director.state, RunDirector.State.FIGHT, "control: a fight")
	for step in 300:
		if not _waves.get_enemies().is_empty():
			break
		await physics_frames(1)


func _start() -> Node:
	var decree := _director._decrees_part.start_decree(Decree.APPOINTMENT)
	check(decree != null, "control: «Приём по записи» on")
	decree.set(&"rows", [[{"role": &"creep", "elite": false}, {"role": &"creep", "elite": false}, {"role": &"creep", "elite": false}]])
	return decree


func _drop_harness() -> void:
	for node: Node in [_director, _waves, _stub, _arena]:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frames(4)


## How many enemies come in the trial of `sec` with `floor`, the hero killing each one
## as it stands (the most the trial can throw at him: its pace, not his).
func _trial(sec: float, floor_count: float) -> int:
	Tuning.remove_modifiers(SOURCE)
	_knob(&"decree/appointment_sec", sec)
	_knob(&"decree/appointment_floor", floor_count)
	await _fight(7770)
	_start()
	var from := _spawned.size()
	for step in roundi((sec + 5.0) * 30.0):
		if _director.state != RunDirector.State.FIGHT:
			break
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	var came := _spawned.size() - from
	await _drop_harness()
	return came


func test_the_numbers() -> bool:
	check_near(float(Decree.knobs_of(Decree.APPOINTMENT).get(&"decree/appointment_sec", 0.0)), 30.0, "77.3 decree/appointment_sec 30 (was 45)")
	check_near(float(Decree.knobs_of(Decree.APPOINTMENT).get(&"decree/appointment_floor", 0.0)), 5.0, "77.3 decree/appointment_floor 5 (was 3): 3 x 45/30, up")
	return true


## «врагов оставить столько же»: no fewer in 30 s than the old 45 s threw.
func test_the_same_enemies_in_30_s() -> bool:
	var old := await _trial(OLD_SEC, OLD_FLOOR)
	_spawned = []
	var now := await _trial(float(Decree.knobs_of(Decree.APPOINTMENT)[&"decree/appointment_sec"]), float(Decree.knobs_of(Decree.APPOINTMENT)[&"decree/appointment_floor"]))
	print("NOTE 77.3 enemies in the trial: 45 s / floor 3 - %d, 30 s / floor 5 - %d" % [old, now])
	check(old > 0, "control: the old trial threw %d" % old)
	check(now >= old, "30 s throw no fewer than 45 s did: %d (was %d)" % [now, old])
	return true


## At its end the standing die by the decree's blow - a death, not a removal: no kill
## of the hero's (none counted: no loot of a kill either - fight.gd); the room cleared,
## its doors open (its reward as ever).
func test_at_its_end_the_rest_die() -> bool:
	_knob(&"decree/appointment_sec", 3.0)
	await _fight(7771)
	_start()
	var deaths: Array[StringName] = []
	var on_died := func(_enemy: Node3D, hit: HitInfo) -> void: deaths.append(hit.tag if hit != null else &"")
	Events.enemy_died.connect(on_died)
	var standing := 0
	var kills := _director.run.kills
	for step in 400:
		if _director.state != RunDirector.State.FIGHT:
			break
		standing = _waves.alive_count()
		await physics_frames(1)
	Events.enemy_died.disconnect(on_died)
	check(standing >= 1, "control: %d standing at its end" % standing)
	check(deaths.size() >= standing, "every one standing died: %d of %d" % [deaths.size(), standing])
	check_eq(_waves.alive_count(), 0, "none left standing")
	check(deaths.all(func(tag: StringName) -> bool: return tag == Decree.DISMISS_TAG), "by the decree's blow: %s" % [deaths])
	check_eq(_director.run.kills, kills, "no kill of the hero's")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room cleared")
	check(_arena.get_doors().any(func(door: Door) -> bool: return door.is_open()), "the doors open")
	return true
