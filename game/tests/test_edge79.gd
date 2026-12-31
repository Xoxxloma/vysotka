## A boss's body and the chief's never go over the edge of the shaft - they stand against its rail; the
## blow that pushed them hurts as ever. Any other enemy goes over (rules §2.13, `shaft/min_speed`).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CHIEF_SCENE := preload("res://enemies/chief.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_edge79"
## A 20 x 20 m room, its shaft in the middle of the far wall: x -1.5..1.5, z -10..-7.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)
## A push this hard (x0.25 his body's: 20 m/s, some 6.7 m of slide) takes any other body far over the edge.
const HARD := 80.0

var _arena: Arena
var _fell: Array[int] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.enemy_fell.is_connected(_on_fell):
		Events.enemy_fell.disconnect(_on_fell)
	AttackTokens.clear()
	super()


func _on_fell(enemy: Node3D, _at: Vector3) -> void:
	_fell.append(enemy.get_instance_id())


func _begin() -> Player:
	Tuning.add_modifier(SOURCE, &"chief/intro_sec", Tuning.Op.SET, 30.0)
	var layout := RoomLayout.new()
	layout.id = &"edge_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = SHAFT
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_fell = []
	Events.enemy_fell.connect(_on_fell)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(8.0, 0.0, 8.0)
	add_node(player)
	player.control_enabled = false
	return player


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, _arena.nav)
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


func test_the_chief_pushed_at_the_shaft_stands_at_its_edge() -> bool:
	var player := _begin()
	var chief := _enemy(CHIEF_SCENE, Vector3(0.0, 0.0, -5.2), player) as ChiefOfDepartment
	var id := chief.get_instance_id()
	await physics_frames(3)
	var hp := chief.health.hp
	check(chief.push_scale() * HARD >= Tuning.f(&"shaft/min_speed", 6.0), "the push is over shaft/min_speed for his body")
	chief.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, HARD))
	await seconds(0.8)
	check(is_instance_valid(chief) and not chief.health.is_dead(), "79.5: pushed hard at the shaft, the chief is alive")
	check(not _fell.has(id), "79.5: he does not go down the shaft")
	if is_instance_valid(chief):
		check(not _arena.shaft_at(chief.global_position), "79.5: he stands on the floor at its edge: %s" % chief.global_position)
		check(chief.health.hp < hp, "79.5: the blow hurt him as ever (%.0f -> %.0f)" % [hp, chief.health.hp])
	return true


func test_a_creep_pushed_as_hard_still_falls() -> bool:
	var player := _begin()
	# As test_shaft.gd's: no target, in the scene's root.
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(0.0, 0.0, -6.0)
	add_node(creep)
	var id := creep.get_instance_id()
	await physics_frames(3)
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 12.0))
	await seconds(0.5)
	check(_fell.has(id), "§2.13: an ordinary enemy knocked over shaft/min_speed still goes down")
	return true


## 79.5: the bosses' bodies hold the edge as the chief does - by what they are (Traits.STANDS_FIRM), not by name:
## a creep given that trait and pushed as hard as the one above stays on the floor.
func test_a_body_that_stands_firm_holds_the_edge() -> bool:
	var player := _begin()
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.traits.append(Traits.STANDS_FIRM)
	creep.setup(null, null)
	creep.position = Vector3(0.0, 0.0, -6.0)
	add_node(creep)
	var id := creep.get_instance_id()
	await physics_frames(3)
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 12.0))
	await seconds(0.5)
	check(not _fell.has(id), "79.5: a body that stands firm does not go down the shaft")
	check(is_instance_valid(creep) and not _arena.shaft_at(creep.global_position), "79.5: it stands on the floor at the edge")
	return true
