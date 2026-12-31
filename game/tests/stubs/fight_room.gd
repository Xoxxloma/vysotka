## A bare room with the real hero (he only stands, never dies) and the enemies a test puts in; it keeps every sound
## asked on the bus (Events.sfx).
extends RefCounted

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"fight_room"

var arena: Arena
var hero: Player
## The ids asked, in their order.
var heard: Array[StringName] = []
var _case: TestCase


## Built for `case`: the hero at `at` in a room `size` big (m), or in the game's own `layout`.
func _init(case: TestCase, at: Vector3, size: Vector2, layout: RoomLayout = null) -> void:
	_case = case
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	if layout == null:
		layout = RoomLayout.new()
		layout.id = &"fight_room"
		layout.size = size
	layout.player_spawn = Vector2(at.x, at.z)
	arena = Arena.new()
	arena.layout = layout
	case.add_node(arena)
	hero = PLAYER_SCENE.instantiate() as Player
	hero.position = at
	case.add_node(hero)
	hero.control_enabled = false
	Events.sfx.connect(_hear)


## Off the bus, its knobs taken back (a test's cleanup).
func close() -> void:
	Events.sfx.disconnect(_hear)
	Tuning.remove_modifiers(SOURCE)


func _hear(id: StringName, _at: Vector3) -> void:
	if id != &"":
		heard.append(id)


## An enemy of `scene` at `at`, the hero its target.
func enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var body := scene.instantiate() as Enemy
	body.setup(hero, arena.nav)
	body.position = at
	arena.add_child(body)
	return body


## Till every one of `ids` was heard, `limit` seconds at most; the ones not heard.
func missing_after(ids: Array[StringName], limit: float) -> Array[StringName]:
	for step in ceili(limit * Engine.physics_ticks_per_second):
		if ids.all(func(id: StringName) -> bool: return heard.has(id)):
			break
		await _case.physics_frames(1)
	return ids.filter(func(id: StringName) -> bool: return not heard.has(id))
