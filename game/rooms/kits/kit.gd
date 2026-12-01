## A kit of things (task 5 §1): a little story - its main thing, two to four
## helpers and the small things round them - as a scene of its own
## (game/rooms/kits/<name>.tscn), used again and again with variations: dress()
## by a seed leaves some things out, swaps some for another version, turns and
## shifts them a little (KitItem).
##
## Its `block` (x by z, metres, centred on the root, the kit facing +Z: its back
## against a wall at -z) is the obstacle a room makes of it (PlaceRooms._kits):
## the body that stops bodies and rivets, broken as `break_class` says.
## Vector2.ZERO: no obstacle - it only dresses a floor or a wall.
class_name Kit
extends Node3D

const DIR := "res://rooms/kits"

@export var block: Vector2 = Vector2.ZERO
@export var break_class: StringName = &"bearing"

static var _scenes: Dictionary[String, PackedScene] = {}
static var _blocks: Dictionary[String, Vector2] = {}
static var _classes: Dictionary[String, StringName] = {}


## Dresses every thing of the kit by `seed`; how many are there.
func dress(seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var placed := 0
	for node in find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and item.dress(rng):
			placed += 1
	return placed


## The kit `name` as a new node, dressed by `seed`; null when there is no such kit.
static func make(name: String, seed: int) -> Kit:
	var scene := scene_of(name)
	if scene == null:
		return null
	var kit := scene.instantiate() as Kit
	kit.name = "Kit_" + name
	kit.dress(seed)
	return kit


static func scene_of(name: String) -> PackedScene:
	if not _scenes.has(name):
		var path := DIR.path_join(name + ".tscn")
		_scenes[name] = load(path) as PackedScene if ResourceLoader.exists(path) else null
		var scene: PackedScene = _scenes[name]
		if scene != null:
			var kit := scene.instantiate() as Kit
			_blocks[name] = kit.block
			_classes[name] = kit.break_class
			kit.free()
	return _scenes[name]


## The obstacle of kit `name` (x by z, the kit unturned); ZERO without one.
static func block_of(name: String) -> Vector2:
	scene_of(name)
	return _blocks.get(name, Vector2.ZERO)


static func break_class_of(name: String) -> StringName:
	scene_of(name)
	return _classes.get(name, RoomLayout.BREAK_BEARING)
