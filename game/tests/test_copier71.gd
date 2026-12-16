## Task 71, S9 (rules §8ях.7; the author's `tasks/tier3.md`: «раскопирует
## ближайшего врага - копия настоящая, но слабее», 14 Dec: «копирует всех кроме
## копий»; the lead's 71 on the copy's look). The copier: her first copy 3 s in,
## the nearest enemy's after a 1.2 s scan; a hit in the scan cuts it; a copy
## has half the health and hits half as hard, is grey with «КОПИЯ», is never
## copied and copies nothing; no more than 2 of hers; a clerk's copy is alone;
## the chief's copy is a plain Nomenklatura man and he says so.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const COPIER_SCENE := preload("res://enemies/copier.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const CHIEF_SCENE := preload("res://enemies/chief.tscn")
const SOURCE := &"test_copier71"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	DepartmentSquad.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> void:
	_knob(&"player/max_hp", 100000.0)
	var layout := RoomLayout.new()
	layout.id = &"copier_room"
	layout.size = Vector2(30.0, 30.0)
	layout.player_spawn = Vector2(0.0, -12.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, -12.0)
	add_node(_player)
	_player.control_enabled = false


## An enemy of `scene` standing at `at`; with no target it stands still.
func _put(scene: PackedScene, at: Vector3, hunts: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(_player if hunts else null, _arena.nav)
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


func _copier(at: Vector3 = Vector3(0.0, 0.0, 6.0)) -> Copier:
	return _put(COPIER_SCENE, at, true) as Copier


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


func _copies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if Copier.is_copy(node) and not (node as Enemy).health.is_dead():
			out.append(node)
	return out


func test_the_numbers() -> bool:
	var numbers := {&"copier/hp": 40.0, &"copier/period": 6.0, &"copier/scan": 1.2, &"copier/copy_share": 0.5, &"copier/copies_max": 2.0}
	for key: StringName in numbers:
		check_near(Copier.TUNING_OWN[key], float(numbers[key]), "71 S9 %s" % key)
	return true


func test_her_first_copy_of_the_nearest_half_as_strong() -> bool:
	_begin()
	var near := _put(CREEP_SCENE, Vector3(2.5, 0.0, 6.0))
	_put(CREEP_SCENE, Vector3(-8.0, 0.0, 6.0))
	var copier := _copier()
	await seconds(2.5)
	check(not copier.is_scanning(), "none before copier/first 3 s")
	check(await _until(func() -> bool: return copier.is_scanning(), 1.0), "then a scan")
	check(copier.scanned() == near, "of the nearest")
	await seconds(1.0)
	check_eq(copier.copies_made, 0, "the scan lasts copier/scan 1.2 s")
	check(await _until(func() -> bool: return copier.copies_made == 1, 0.5), "then the copy")
	var copy := _copies()[0]
	check(copy is Creep and copy.scene_file_path == near.scene_file_path, "its role's")
	check_near(copy.health.max_hp, near.health.max_hp * 0.5, "half its health")
	check_near(copy.tune(&"creep/damage"), near.tune(&"creep/damage") * 0.5, "half its blow")
	check(not copy.is_elite, "no elite")
	check(CopyStamp.stamp_of(copy) != null and CopyStamp.stamp_of(copy).text == "КОПИЯ", "the stamp «КОПИЯ»")
	check_near(copier.period_left(), 6.0, "copier/period anew", 0.1)
	return true


func test_a_hit_in_the_scan_cuts_it() -> bool:
	_knob(&"copier/first", 0.2)
	_begin()
	_put(CREEP_SCENE, Vector3(2.5, 0.0, 6.0))
	var copier := _copier()
	check(await _until(func() -> bool: return copier.is_scanning(), 2.0), "control: a scan")
	copier.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(1)
	check(not copier.is_scanning() and copier.is_stunned(), "cut, stunned")
	await seconds(2.0)
	check_eq(copier.copies_made, 0, "no copy")
	check_eq(copier.scans_cut, 1, "counted")
	return true


func test_two_of_hers_at_most_copies_never_copied_nor_copying() -> bool:
	_knob(&"copier/first", 0.1)
	_knob(&"copier/period", 0.3)
	_begin()
	_put(CREEP_SCENE, Vector3(2.5, 0.0, 6.0))
	var copier := _copier()
	await seconds(6.0)
	check_eq(copier.copies_made, 2, "copier/copies_max 2")
	for copy in _copies():
		check(copy.scene_file_path == CREEP_SCENE.resource_path, "the creep's, never a copy's copy")
	return true


func test_a_copy_of_a_copier_copies_nothing() -> bool:
	_knob(&"copier/first", 0.1)
	_knob(&"copier/period", 0.3)
	_begin()
	var first := _copier(Vector3(0.0, 0.0, 6.0))
	var other := _put(COPIER_SCENE, Vector3(2.5, 0.0, 6.0)) as Copier
	other.setup(_player, _arena.nav)
	await seconds(3.0)
	var copied_copiers := 0
	for copy in _copies():
		if copy is Copier:
			copied_copiers += 1
			check_eq((copy as Copier).copies_made, 0, "the copy copies nothing")
	check(copied_copiers > 0 or first.copies_made > 0, "control: she copied")
	return true


func test_a_clerk_s_copy_is_alone() -> bool:
	_knob(&"copier/first", 0.1)
	_begin()
	var clerks: Array[Department] = []
	for i in 3:
		clerks.append(_put(DEPARTMENT_SCENE, Vector3(2.0 + float(i), 0.0, 6.0)) as Department)
	var copier := _copier()
	check(await _until(func() -> bool: return copier.copies_made == 1, 3.0), "a copy")
	var copy := _copies()[0] as Department
	check(copy != null and copy.squad == null and copy.squad_index() < 0, "in no squad")
	check_eq(clerks[0].squad.members.size(), 3, "the three stay three")
	return true


func test_the_chief_s_copy_a_plain_nomenklatura_man() -> bool:
	_knob(&"copier/first", 0.1)
	_knob(&"chief/intro_sec", 0.0)
	_begin()
	var chief := _put(CHIEF_SCENE, Vector3(3.0, 0.0, 6.0)) as ChiefOfDepartment
	var copier := _copier()
	check(await _until(func() -> bool: return copier.copies_made == 1, 3.0), "a copy")
	var copy := _copies()[0]
	check(copy is Nomenklatura and copy is not ChiefOfDepartment, "a plain Nomenklatura man")
	check_near(copy.health.max_hp, 80.0, "at half his own 160")
	check(chief.lines.has(&"CHIEF_COPY_1"), "the chief says so")
	return true
