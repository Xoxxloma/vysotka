## Task 71, the lead (tier 3's elites, the author: «адаптация, которую надо
## делать»; rules §8ях.11а): the common elite (health ×elite/hp_scale, the glow)
## and each role's own trait - a squad with an elite winds up shorter, the
## Nomenklatura man's chair bounces 5 times, an elite copier copies an elite as
## an elite, the typist's burst longer and ribbon shorter, the courier raids twice
## in a row, the shredder pulls harder. «Отдел»'s threes no more than t3/dept_alive.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const NOMEN_SCENE := preload("res://enemies/nomenklatura.tscn")
const COPIER_SCENE := preload("res://enemies/copier.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const TYPIST_SCENE := preload("res://enemies/typist.tscn")
const COURIER_SCENE := preload("res://enemies/courier.tscn")
const SHREDDER_SCENE := preload("res://enemies/shredder.tscn")
const SOURCE := &"test_elites_t3_71"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	DepartmentSquad.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3 = Vector3(0.0, 0.0, -10.0)) -> void:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"player/hurt_invuln", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"elites_room"
	layout.size = Vector2(30.0, 30.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_player.control_enabled = false


func _put(scene: PackedScene, at: Vector3, elite: bool, hunts: bool = true) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(_player if hunts else null, _arena.nav)
	if elite:
		enemy.make_elite()
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


func test_every_role_may_be_an_elite_with_the_common_health() -> bool:
	_begin()
	var scale := Tuning.f(&"elite/hp_scale", Enemy.BASE_TUNING[&"elite/hp_scale"])
	for scene: PackedScene in [DEPARTMENT_SCENE, NOMEN_SCENE, COPIER_SCENE, TYPIST_SCENE, COURIER_SCENE, SHREDDER_SCENE]:
		var plain := _put(scene, Vector3(-8.0, 0.0, 8.0), false, false)
		var elite := _put(scene, Vector3(8.0, 0.0, 8.0), true, false)
		await physics_frames(1)
		check(elite.is_elite, "%s: an elite" % elite.role)
		check_near(elite.health.max_hp, plain.health.max_hp * scale, "%s: elite/hp_scale" % elite.role, 0.01)
		plain.queue_free()
		elite.queue_free()
		await physics_frames(1)
	check(OfficeForce.ELITES.has(OfficeForce.COURIER) and OfficeForce.ELITES.has(OfficeForce.DEPARTMENT), "the waves may make them")
	return true


func test_a_squad_with_an_elite_winds_up_shorter() -> bool:
	_begin(Vector3.ZERO)
	var clerks: Array[Department] = []
	for i in 3:
		var angle := 0.4 + PI * 0.5 * float(i) / 3.0
		clerks.append(_put(DEPARTMENT_SCENE, Vector3(cos(angle), 0.0, sin(angle)) * 6.0, i == 1) as Department)
	check(await _until(func() -> bool: return clerks[0].state == Creep.State.WINDUP, 5.0), "control: their windup")
	check_near(clerks[0].windup_left(), Department.TUNING_OWN[&"dept/elite_windup"], "dept/elite_windup for the whole squad", 0.05)
	check(Department.TUNING_OWN[&"dept/elite_windup"] < Department.TUNING_OWN[&"dept/windup"], "shorter than 1.08")
	return true


func test_an_elite_chair_bounces_5_times() -> bool:
	_begin()
	var nomen := _put(NOMEN_SCENE, Vector3(0.0, 0.0, 8.0), true) as Nomenklatura
	var plain := _put(NOMEN_SCENE, Vector3(5.0, 0.0, 8.0), false) as Nomenklatura
	await physics_frames(1)
	check_near(nomen.tune(&"nomen/bounces"), 5.0, "the elite's 5")
	check_near(plain.tune(&"nomen/bounces"), 3.0, "the plain one's 3")
	return true


func test_an_elite_copier_copies_an_elite_as_an_elite() -> bool:
	_knob(&"copier/first", 0.1)
	_begin()
	_put(CREEP_SCENE, Vector3(2.5, 0.0, 6.0), true, false)
	var elite_copier := _put(COPIER_SCENE, Vector3(0.0, 0.0, 6.0), true) as Copier
	check(await _until(func() -> bool: return elite_copier.copies_made == 1, 3.0), "a copy")
	var copy: Enemy = null
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if Copier.is_copy(node):
			copy = node
	check(copy != null and copy.is_elite, "the elite's copy an elite")
	_put(CREEP_SCENE, Vector3(-10.0, 0.0, -2.0), true, false)
	var plain_copier := _put(COPIER_SCENE, Vector3(-12.0, 0.0, -2.0), false) as Copier
	check(await _until(func() -> bool: return plain_copier.copies_made == 1, 3.0), "the plain one's copy")
	var plain_copy: Enemy = null
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if Copier.is_copy(node) and node != copy:
			plain_copy = node
	check(plain_copy != null and not plain_copy.is_elite, "a plain copier's copy no elite")
	return true


func test_an_elite_typist_types_longer_rests_shorter() -> bool:
	_begin()
	var elite := _put(TYPIST_SCENE, Vector3(0.0, 0.0, 8.0), true)
	var plain := _put(TYPIST_SCENE, Vector3(5.0, 0.0, 8.0), false)
	await physics_frames(1)
	check(elite.tune(&"typist/burst") > plain.tune(&"typist/burst"), "a longer burst")
	check(elite.tune(&"typist/reload") < plain.tune(&"typist/reload"), "a shorter ribbon")
	check_near(elite.tune(&"shooter/burst"), elite.tune(&"typist/burst"), "her machinery reads it")
	return true


func test_an_elite_courier_raids_twice_in_a_row() -> bool:
	_begin(Vector3.ZERO)
	_player.set_aim_override(Vector3(0.0, 0.0, -1.0))
	var courier := _put(COURIER_SCENE, Vector3(0.0, 0.0, 5.0), true) as Courier
	check(await _until(func() -> bool: return courier.raids == 1 and courier.state == Courier.State.CIRCLE, 8.0), "his first raid over")
	check_near(courier._gap_left, 0.0, "no gap before the second")
	check(await _until(func() -> bool: return courier.raids == 2 and courier.state == Courier.State.CIRCLE, 8.0), "the second over")
	check(courier._gap_left > 1.0, "then courier/gap")
	return true


func test_an_elite_shredder_pulls_harder() -> bool:
	_knob(&"shredder/first", 0.0)
	_begin(Vector3(0.0, 0.0, -4.5))
	var shredder := _put(SHREDDER_SCENE, Vector3.ZERO, true) as Shredder
	var started := [false]
	shredder.pull_started.connect(func() -> void: started[0] = true)
	check(await _until(func() -> bool: return shredder.is_pulling(), 2.0), "he pulls")
	check(started[0], "the look hears the pull begin")
	var from := Enemy.flat_distance(_player.global_position, shredder.global_position)
	await seconds(0.5)
	var drawn := from - Enemy.flat_distance(_player.global_position, shredder.global_position)
	check(drawn > 4.5 * 0.5 * 1.2, "faster than a plain one's 4.5 m/s: %.2f m in 0.5 s" % drawn)
	return true


func test_no_more_than_two_threes_a_wave() -> bool:
	var wave: Array = []
	for i in 12:
		wave.append({"role": &"creep", "elite": false})
	wave.append({"role": &"creep", "elite": true})
	var rows := [wave]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, null)
	var clerks := (rows[0] as Array).filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT)
	check_eq(clerks.size(), 6, "t3/dept_alive 2 threes, the elite one of them")
	check(clerks.any(func(enemy: Dictionary) -> bool: return enemy.get("elite", false)), "the elite clerk kept")
	return true
