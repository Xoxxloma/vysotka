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
## The spill of small things round the group (the critic after 52a780d: at
## 55 px a metre a pot is 15 px, small things read only as a patch): a decal of
## the floor's (PlaceLook.DECALS: newspapers, folders, debris, puddle), this wide,
## a little before the group.
@export var spill: String = ""
@export var spill_size: float = 2.0

## The soft dark of the floor under a group (task 5: the things stand on the
## floor, not float over it): this far past its block, this dark at its middle.
const CONTACT_MARGIN := 0.45
const CONTACT_ALPHA := 0.55

static var _scenes: Dictionary[String, PackedScene] = {}
static var _contact_material: StandardMaterial3D
static var _blocks: Dictionary[String, Vector2] = {}
static var _classes: Dictionary[String, StringName] = {}


## Dresses every thing of the kit by `seed`; how many are there.
func dress(seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if block != Vector2.ZERO:
		add_child(_contact(block + Vector2(CONTACT_MARGIN, CONTACT_MARGIN) * 2.0))
	if spill != "":
		PlaceLook._decal(self, {"at": Vector2(0.0, block.y * 0.3), "size": spill_size, "kind": spill, "yaw": rng.randf_range(0.0, 360.0)})
	var placed := 0
	for node in find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and item.dress(rng):
			placed += 1
	return placed


static func _contact(size: Vector2) -> MeshInstance3D:
	if _contact_material == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0.0, 0.0, 0.0, CONTACT_ALPHA))
		gradient.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
		gradient.set_offset(0, 0.45)
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		_contact_material = StandardMaterial3D.new()
		_contact_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_material.albedo_texture = texture
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = _contact_material
	var contact := MeshInstance3D.new()
	contact.name = "Contact"
	contact.mesh = plane
	contact.position = Vector3(0.0, 0.015, 0.0)
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return contact


## The kit `name` as a new node, dressed by `seed`, its props `scale` times as
## large (rules §8г.1, PropScale): a kit on the floor grows whole - its block
## with it - but its litter; on a wall its things grow where they hang. Null
## when there is no such kit.
static func make(name: String, seed: int, scale: float = 1.0) -> Kit:
	var scene := scene_of(name)
	if scene == null:
		return null
	var kit := scene.instantiate() as Kit
	kit.name = "Kit_" + name
	if not is_equal_approx(scale, 1.0):
		kit._grow(scale, PropScale.on_wall(name))
	kit.dress(seed)
	return kit


## Before dress: on a wall each thing's size times `factor` (but litter), where
## it hangs; on the floor the kit times `factor` and its litter back to its size.
func _grow(factor: float, hung: bool) -> void:
	for node in find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null:
			continue
		if PropScale.is_litter(item.size):
			if not hung:
				item.scale = Vector3.ONE / factor
			continue
		if hung:
			item.size *= factor
	if not hung:
		scale = Vector3.ONE * factor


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
