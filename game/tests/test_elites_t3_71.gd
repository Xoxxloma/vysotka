## Task 71, the lead (tier 3's elites, the author: «адаптация, которую надо
## делать»; rules §8ях.3 and §8ях.11а): an elite only the typist, the Nomenklatura
## man, the shredder - the common elite (health ×elite/hp_scale, the glow) and
## each its own trait: the typist's burst longer and ribbon shorter, the chair
## bounces 5 times, the shredder pulls harder. «Отдел», the copier and the courier
## never («падает с одной серии»; a copy of an elite an elite - a snowball).
## «Отдел»'s threes in a wave no more than t3/dept_alive.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const NOMEN_SCENE := preload("res://enemies/nomenklatura.tscn")
const COPIER_SCENE := preload("res://enemies/copier.tscn")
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


func test_three_roles_elites_with_the_common_health() -> bool:
	_begin()
	var scale := Tuning.f(&"elite/hp_scale", Enemy.BASE_TUNING[&"elite/hp_scale"])
	for scene: PackedScene in [NOMEN_SCENE, TYPIST_SCENE, SHREDDER_SCENE]:
		var plain := _put(scene, Vector3(-8.0, 0.0, 8.0), false, false)
		var elite := _put(scene, Vector3(8.0, 0.0, 8.0), true, false)
		await physics_frames(1)
		check(elite.is_elite, "%s: an elite" % elite.role)
		check_near(elite.health.max_hp, plain.health.max_hp * scale, "%s: elite/hp_scale" % elite.role, 0.01)
		plain.queue_free()
		elite.queue_free()
		await physics_frames(1)
	return true


func test_department_copier_courier_never_elites() -> bool:
	_begin()
	for scene: PackedScene in [DEPARTMENT_SCENE, COPIER_SCENE, COURIER_SCENE]:
		var enemy := _put(scene, Vector3(8.0, 0.0, 8.0), true, false)
		await physics_frames(1)
		check(not enemy.is_elite, "%s: never an elite (§8ях.3)" % enemy.role)
		enemy.queue_free()
		await physics_frames(1)
	return true


func test_an_elite_chair_bounces_5_times() -> bool:
	_begin()
	var nomen := _put(NOMEN_SCENE, Vector3(0.0, 0.0, 8.0), true) as Nomenklatura
	var plain := _put(NOMEN_SCENE, Vector3(5.0, 0.0, 8.0), false) as Nomenklatura
	await physics_frames(1)
	check_near(nomen.tune(&"nomen/bounces"), 5.0, "the elite's 5")
	check_near(plain.tune(&"nomen/bounces"), 3.0, "the plain one's 3")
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


func test_no_more_than_three_threes_a_wave() -> bool:
	var wave: Array = []
	for i in 15:
		wave.append({"role": &"creep", "elite": false})
	wave.append({"role": &"creep", "elite": true})
	var rows := [wave]
	# Task 75.1: every slot «Отдел» by its share - the cap of the wave decides.
	Tuning.add_modifier(&"test_elites_t3_71", &"t3/dept_share", Tuning.Op.SET, 1.0)
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, null)
	Tuning.remove_modifiers(&"test_elites_t3_71")
	var clerks := (rows[0] as Array).filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT)
	check_eq(clerks.size(), 9, "t3/dept_alive 3 threes (task 92)")
	check(not clerks.any(func(enemy: Dictionary) -> bool: return enemy.get("elite", false)), "no elite clerk (§8ях.3)")
	return true
