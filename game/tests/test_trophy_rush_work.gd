## Rules §8яф.13, «Штурмовщина» (the Brigade's): the strong strike 20 % harder for each living enemy within 4 m of the
## hero, 60 % at most, on everyone it takes; a boss is one enemy, phantoms are none; nothing else of the hero's is
## harder by it, what is a share of the strike («Таран-привод», «Литавры») is a share of the harder one.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const SOURCE := &"test_trophy_rush_work"
const RUSH := &"rush_work"
const AHEAD := Vector3(0.0, 0.0, -1.0)
const FOE := Vector3(0.0, 0.0, -1.5)
## Out of the strike's arc, within 4 m; one past them.
const ROUND: Array[Vector3] = [
	Vector3(2.5, 0.0, 1.0), Vector3(-2.5, 0.0, 1.0), Vector3(0.0, 0.0, 2.5), Vector3(2.0, 0.0, 2.8), Vector3(-2.0, 0.0, 2.8),
]
const AWAY := Vector3(0.0, 0.0, 6.5)

var _player: Player
var _controller: DrumController
var _run := RunState.new()
## Every blow of the hero's that landed: [enemy, the hit]; the record's words of the trophy.
var _hits: Array[Array] = []
var _worked: int = 0
## Where each stands as a strike begins: the last one threw them.
var _spots: Dictionary[Dummy, Vector3] = {}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	_spots.clear()
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
		Events.trophy_worked.disconnect(_on_worked)
	super()


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit])


func _on_worked(id: StringName, _what: StringName, _count: float) -> void:
	_worked += int(id == RUSH)


## The hero at the origin aiming -Z, his drum in a fight with `ids` in their slots.
func _stage(ids: Array[StringName] = [RUSH]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player, func() -> RunState: return _run).drum
	LoopDrum.start(_controller, 1, [&"wave"])
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.trophy_worked.connect(_on_worked)
	await physics_frames(2)


func _dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	_spots[dummy] = at
	return dummy


func _strike() -> Strike:
	return _player.get_node(^"WeaponMount/Strike") as Strike


func _back() -> void:
	for dummy in _spots:
		dummy.velocity = Vector3.ZERO
		dummy.global_position = _spots[dummy]
	await physics_frames(2)


## One strike out: what it dealt `enemy` (0: it did not take him).
func _struck(enemy: Node3D) -> float:
	await _back()
	_hits.clear()
	_worked = 0
	check(_strike().try_strike(), "control: the strike starts")
	await seconds(Strike.every() + 0.1)
	return _dealt(enemy, HitInfo.TAG_STRIKE)


func _dealt(enemy: Node3D, tag: StringName) -> float:
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if pair[0] == enemy and hit.tag == tag:
			return hit.amount
	return 0.0


## The strike's blow with nothing of the trophy in it.
func _plain() -> float:
	return Strike.blow() * PlayerDamage.scale()


## What the trophy lays on it with `count` near, by the rule.
func _with(count: int) -> float:
	return _plain() * (1.0 + minf(0.2 * count, 0.6))


func test_harder_by_each_enemy_near_up_to_its_most() -> bool:
	await _stage()
	var foe := _dummy(FOE)
	_dummy(AWAY)
	check_near(await _struck(foe), _with(1), "§8яф.13 the one he strikes is counted, one past 4 m is not", 0.01)
	check_eq(_worked, 1, "the record's word: a strike of its")
	for index in ROUND.size():
		_dummy(ROUND[index])
		await physics_frames(2)
		if index == 1:
			check_near(await _struck(foe), _with(3), "§8яф.13 three near: 60 % more", 0.01)
		if index == 4:
			check_near(await _struck(foe), _with(6), "§8яф.13 six near: no more than 60 %", 0.01)
	return true


func test_nobody_near_nothing_more() -> bool:
	await _stage()
	_dummy(AWAY)
	var phantom := Phantom.scene(false).instantiate() as Enemy
	phantom.setup(null, null)
	phantom.position = FOE
	add_node(phantom)
	phantom.health.max_hp = 100000.0
	phantom.health.reset()
	await seconds(1.0)
	phantom.global_position = FOE
	check_near(await _struck(phantom), _plain(), "§8яф.13 a phantom is struck, not counted", 0.01)
	check_eq(_worked, 0, "nothing more: no word in the record")
	return true


func test_everyone_the_strike_takes() -> bool:
	await _stage()
	var foe := _dummy(FOE)
	var by := _dummy(Vector3(0.9, 0.0, -1.5))
	check_near(await _struck(foe), _with(2), "the one ahead", 0.01)
	check_near(_dealt(by, HitInfo.TAG_STRIKE), _with(2), "§8яф.13 the one beside him too", 0.01)
	check_eq(_worked, 1, "one strike, one word in the record")
	return true


func test_a_boss_is_one_enemy() -> bool:
	await _stage()
	var foe := _dummy(FOE)
	foe.traits.append(Traits.BOSS_BODY)
	for index in 3:
		_dummy(ROUND[index]).traits.append(Traits.BOSS_BODY)
	check_near(await _struck(foe), _with(1), "§8яф.13 four bodies of a boss: one enemy", 0.01)
	_dummy(ROUND[3])
	check_near(await _struck(foe), _with(2), "and one of his company", 0.01)
	return true


## The fists, «Молот»'s ring and a strike without the trophy are as they were.
func test_the_strong_strike_alone() -> bool:
	await _stage([])
	Tuning.add_modifier(SOURCE, &"strike/hammer", Tuning.Op.SET, 0.5)
	var foe := _dummy(FOE)
	var behind := _dummy(ROUND[2])
	check_near(await _struck(foe), _plain(), "control: without it the strike is its own", 0.01)
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	var punch := await _punched(fists, foe)
	check(punch > 0.0, "control: the fists take him")
	check(_controller.take_trophy(RUSH) >= 0, "control: into its slot")
	check_near(await _struck(foe), _with(2), "control: at work", 0.01)
	check_near(_ring_on(behind), Strike.ring() * PlayerDamage.scale(), "«Молот»'s ring as it was", 0.01)
	check_near(await _punched(fists, foe), punch, "§8яф.13 a punch is no harder", 0.01)
	LoopDrum.start(_controller, 1, [&"wave"])
	check_near(await _struck(foe), _plain(), "a new run, its slot empty: nothing", 0.01)
	return true


## The first punch of a series on `enemy`.
func _punched(fists: Fists, enemy: Node3D) -> float:
	await seconds(1.5)
	await _back()
	_hits.clear()
	check(fists.try_swing(), "control: the punch starts")
	await seconds(0.3)
	return _dealt(enemy, &"")


func _ring_on(enemy: Node3D) -> float:
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if pair[0] == enemy and hit.part_of == HitInfo.TAG_STRIKE:
			return hit.amount
	return 0.0


## «Таран-привод»'s far blow and «Литавры»'s ring: their share of the harder strike, the trophy's never laid again.
func test_shares_of_the_strike_grow_with_it() -> bool:
	await _stage([&"ram_drive", RUSH, &"kettledrums"])
	var foe := _dummy(FOE)
	var far := _dummy(Vector3(0.0, 0.0, -3.1))
	var blow := await _struck(foe)
	await seconds(Knob.default_of(&"trophy/timpani/delay") + 0.2)
	check_near(blow, _with(2), "control: the near one whole", 0.01)
	check_near(_dealt(far, HitInfo.TAG_STRIKE), blow * Knob.default_of(&"trophy/ram/far"), "§8яф.13 the far one: his share of it", 0.01)
	var ring := _dealt(foe, &"kettledrums") + _dealt(far, &"kettledrums")
	check_near(ring, blow * Knob.default_of(&"trophy/timpani/share"), "§8яф.24 the ring: its share of it", 0.01)
	return true


func test_the_brigade_gives_four() -> bool:
	var given := ModuleDb.trophies_of_tier(2)
	check_eq(given.size(), 4, "the Brigade's choice: %s" % [given])
	check(given.has(RUSH) and not given.has(&"smoke_break"), "it in «Перекур»'s place")
	return true
