## The soak of 4d21c068 (QA, 11 Dec): a loader in CHARGE for good, its room never
## cleared. A run ends by a wall head on, a hazard, the hero struck or its length
## run - none of them when it is held still between things none of which stands head
## on: a narrowing wedge (two slabs leaning in at 25°, the gap under its body). Now
## such a run is over as a crash once it made under Brute.STALL_SHARE of its way in
## Brute.STALL_SEC - the loader's ram and the brute's charge (the cleaner's charge
## has its own end, boss/cleaner/charge_max_sec). On the open floor the runs as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_ram_stall47"

var _player: Player
var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## A 30 x 30 m room, the hero at `hero`, no armour.
func _begin(hero: Vector3) -> void:
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, 1.0)
	var layout := RoomLayout.new()
	layout.id = &"ram_room"
	layout.size = Vector2(30.0, 30.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


## Two slabs of the world leaning in at `angle` to the run's line (+Z), their gap at
## z 4 `half_gap` x2 - narrower than any body.
func _wedge(half_gap: float, angle: float) -> void:
	var lean := deg_to_rad(angle)
	for side: float in [-1.0, 1.0]:
		var body := StaticBody3D.new()
		body.collision_layer = Layers.WORLD
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.4, 2.2, 4.0)
		shape.shape = box
		body.add_child(shape)
		body.rotation.y = -side * lean
		body.position = Vector3(side * (half_gap + 0.2 + 2.0 * sin(lean)), 1.1, 4.0 - 2.0 * cos(lean))
		add_node(body)


func _enemy(scene: PackedScene, at: Vector3) -> Brute:
	var enemy := scene.instantiate() as Brute
	enemy.setup(_player, _arena.nav)
	enemy.position = at
	add_node(enemy)
	return enemy


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## Into the wedge from 2 m south of it; the hero steps aside once it runs. Task
## 60.1: the brute charges only where its body runs to him - its wedge is put in
## its way once its windup has begun (the loader's before, as ever).
func _run_into_the_wedge(scene: PackedScene) -> Brute:
	_begin(Vector3(0.0, 0.0, 9.0))
	var enemy := _enemy(scene, Vector3(0.0, 0.0, -2.0))
	if enemy.role == &"brute":
		check(await _until(func() -> bool: return enemy.state == Brute.State.CHARGE_WINDUP, 4.0), "control: brute winds up")
	_wedge(0.2, 25.0)
	check(await _until(func() -> bool: return enemy.state == Brute.State.CHARGE, 4.0), "control: %s runs" % enemy.role)
	_player.teleport(Vector3(9.0, 0.0, 9.0))
	return enemy


func test_a_loader_held_in_a_wedge_crashes() -> bool:
	var loader := await _run_into_the_wedge(LOADER_SCENE) as Loader
	check(await _until(func() -> bool: return loader.state != Brute.State.CHARGE, 1.5), "held still: its ram over (was CHARGE for good)")
	check(loader.global_position.z < 3.5, "control: held in the wedge (z %.2f)" % loader.global_position.z)
	check_eq(loader.rams_crashed, 1, "as against a wall")
	check(loader.is_stunned() and loader.is_open(), "stunned, open to ×2")
	return true


func test_a_brute_held_in_a_wedge_crashes() -> bool:
	var brute := await _run_into_the_wedge(BRUTE_SCENE)
	check(await _until(func() -> bool: return brute.state != Brute.State.CHARGE, 1.5), "held still: its charge over (was CHARGE for good)")
	check(brute.is_stunned(), "stunned as against a wall")
	return true


func test_on_the_open_floor_the_runs_go_their_length() -> bool:
	_begin(Vector3(0.0, 0.0, 9.0))
	var loader := _enemy(LOADER_SCENE, Vector3(0.0, 0.0, -2.0)) as Loader
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE, 4.0), "control: it rams")
	_player.teleport(Vector3(9.0, 0.0, 9.0))
	check(await _until(func() -> bool: return loader.state != Brute.State.CHARGE, 2.0), "over")
	check_eq(loader.rams_skidded, 1, "its whole length run: a skid")
	check_eq(loader.rams_crashed, 0, "no stall seen on the open floor")
	check(float(loader.get(&"_charge_travelled")) >= loader.tune(&"loader/ram_length") - 0.05, "the way %.2f m" % float(loader.get(&"_charge_travelled")))
	return true
