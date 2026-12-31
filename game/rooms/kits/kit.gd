## A kit of things - a main thing, helpers and small things round them - as a scene of its own
## (game/rooms/kits/<name>.tscn), dressed by a seed with variations (KitItem). Its `block` (x by z, facing +Z,
## back to a wall at -z) is the obstacle a room makes of it; Vector2.ZERO: it only dresses a floor or a wall.
class_name Kit
extends Node3D

const DIR := "res://rooms/kits"
## The themes of §8д.5 an assembly is of (theme), a place's passport chooses them (Assemblies).
const KITCHEN := &"kitchen"
const FLATS := &"flats"
## The corridor's (the rules' «коридор»).
const HALL := &"hall"
const VENT := &"vent"
const TECH := &"tech"
const COMMON := &"common"
const THEMES: Array[StringName] = [KITCHEN, FLATS, HALL, VENT, TECH, COMMON]
## §8с.4: the workshops' assemblies - tier 2's places alone take them: the machines' row, the charging, the
## take-apart, the board of honour, the boiler room, the store. Out of NAMES (§8д.6's table); catalog() is both.
const MACHINES := &"machines"
const CHARGING := &"charging"
const SCRAPYARD := &"scrapyard"
const HONOR := &"honor"
const BOILER := &"boiler"
const STORE := &"store"
## §8яв.6а: tier 2's rests in the middle of it - the locker room.
const LOCKERS := &"lockers"
const T2_THEMES: Array[StringName] = [MACHINES, CHARGING, SCRAPYARD, HONOR, BOILER, STORE, LOCKERS]

@export var block: Vector2 = Vector2.ZERO
@export var break_class: StringName = &"bearing"
## The spill of small things round the group (at 55 px a metre a pot is 15 px, small things read only as a patch): a decal of
## the floor's (RoomKit.DECALS: newspapers, folders, debris, puddle), this wide,
## a little before the group.
@export var spill: String = ""
@export var spill_size: float = 2.0
## §8ял.9: the spills of the room being dressed - a spill's kind -> the one laid ("" none): tier 2's floor in
## order (its debris the machines' shavings, no paper or puddles). RoomLook.dress sets it and clears it after.
static var spill_swaps: Dictionary = {}

## Rules §8д.1-2: an assembly - a kit the generator sets whole into a
## place of a room (Assemblies). Its theme (§8д.5, Kit.THEMES; a kit
## that is no assembly has none), its size (SIZE_*: about 1.5 x 1.5, 3 x 3, 4 x 6 m after the
## props' scale), whether it stands only flush with a wall (its back, -z,
## against it), whether it hides the hero whole (a cover: its block stops the
## rivets), whether it is a little scene the world tells of itself, the places
## it alone may stand in (ids of templates; empty: any of its theme's), and the
## points its lamps hang at (x, height, z of the kit, as it stands). One whose
## story is on its wall (wall_in_frame, §8д.25) stands only by a north wall:
## the camera sees no south wall and the east and west ones only aslant.
@export_group("Assembly")
@export var theme: StringName = &""
@export var size_class: StringName = &""
@export var at_wall: bool = false
@export var wall_in_frame: bool = false
@export var cover: bool = false
@export var story: bool = false
@export var only_in: Array[StringName] = []
@export var lamps: PackedVector3Array = PackedVector3Array()
## Rules §8н.11: set only after breakthrough N (MetaStore.breakthroughs();
## docs/story.md, «Высотка меняется вместе с правдой»); 0: from the start.
@export var after_breakthrough: int = 0
## Its own colours tell it (a white leaf, a van's paint): never by a LED board, whose amber dyes the wall (LedBoard).
@export var off_boards: bool = false

const SIZE_SMALL := &"small"
const SIZE_MEDIUM := &"medium"
const SIZE_LARGE := &"large"
## Its variants (§8д.1): as it stands; mirrored left-right; its things swapped for others of their kind
## (KitItem.swap) - and one in the middle of a room turned round as well. A kit by a wall with nothing to
## swap has the first two.
const VARIANT_PLAIN := 0
const VARIANT_MIRROR := 1
const VARIANT_SWAP := 2
## A mirror left-right (x to -x): M * basis * M is a turn again.
const MIRROR := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0))

## The variant it is dressed as.
var variant: int = VARIANT_PLAIN

## The soft dark of the floor under a group (the things stand on the floor, not float over it): this far
## past its block, this dark at its middle.
const CONTACT_MARGIN := 0.45
const CONTACT_ALPHA := 0.55

static var _scenes: Dictionary[String, PackedScene] = {}
static var _contact_material: StandardMaterial3D
## Each kit's block with the height of its things between: x, high, z.
static var _sizes: Dictionary[String, Vector3] = {}
static var _classes: Dictionary[String, StringName] = {}


## Dresses every thing of the kit by `seed` as variant `variant_now` (VARIANT_*);
## how many are there.
func dress(seed: int, variant_now: int = VARIANT_PLAIN) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	variant = variant_now if variant_now < variants() else VARIANT_PLAIN
	if block != Vector2.ZERO:
		add_child(_contact(block + Vector2(CONTACT_MARGIN, CONTACT_MARGIN) * 2.0))
	if spill != "":
		var front := _varied(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, block.y * 0.3))).origin
		# Its turn drawn whatever is laid, so the things' draws after it keep their order.
		var turn := rng.randf_range(0.0, 360.0)
		var spill_now := String(spill_swaps.get(spill, spill))
		if spill_now != "":
			RoomKit.decal(self, {"at": Vector2(front.x, front.z), "size": spill_size, "kind": spill_now, "yaw": turn})
	var placed := 0
	for node in find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null:
			continue
		item.transform = _varied(item.transform)
		if item.dress(rng, variant == VARIANT_SWAP):
			placed += 1
	return placed


## How many variants it has (VARIANT_*): three when it has a thing to swap or stands in the middle (turned
## round), else two; a kit that is no assembly one.
func variants() -> int:
	if theme == &"":
		return 1
	if not at_wall:
		return 3
	for node in find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and item.swap != "":
			return 3
	return 2


## Its lamps' points as dressed (its variant).
func lamps_now() -> PackedVector3Array:
	var out := PackedVector3Array()
	for point in lamps:
		out.append(_varied(Transform3D(Basis.IDENTITY, point)).origin)
	return out


## `placed` (in the kit's space) as its variant has it: mirrored, or turned
## round when swapped in the middle of a room.
func _varied(placed: Transform3D) -> Transform3D:
	match variant:
		VARIANT_MIRROR:
			return Transform3D(MIRROR * placed.basis * MIRROR, Vector3(-placed.origin.x, placed.origin.y, placed.origin.z))
		VARIANT_SWAP:
			if not at_wall:
				return Transform3D(Basis(Vector3.UP, PI) * placed.basis, Vector3(-placed.origin.x, placed.origin.y, -placed.origin.z))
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


## The kit `name` as a new node, dressed by `seed` as `variant`, its props `scale` times as large (§8г.1,
## PropScale): a kit on the floor grows whole - its block with it - but its litter; on a wall its things grow
## where they hang. Null when there is no such kit.
static func make(name: String, seed: int, scale: float = 1.0, variant_now: int = VARIANT_PLAIN) -> Kit:
	var scene := scene_of(name)
	if scene == null:
		return null
	var kit := scene.instantiate() as Kit
	kit.name = "Kit_" + name
	if not is_equal_approx(scale, 1.0):
		kit._grow(scale, PropScale.on_wall(name))
	kit.dress(seed, variant_now)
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
			item.swap_size *= factor
	if not hung:
		scale = Vector3.ONE * factor


static func scene_of(name: String) -> PackedScene:
	if not _scenes.has(name):
		var path := DIR.path_join(name + ".tscn")
		_scenes[name] = load(path) as PackedScene if ResourceLoader.exists(path) else null
		var scene: PackedScene = _scenes[name]
		if scene != null:
			var kit := scene.instantiate() as Kit
			_sizes[name] = Vector3(kit.block.x, _top_of(kit), kit.block.y)
			_classes[name] = kit.break_class
			kit.free()
	return _scenes[name]


## The obstacle of kit `name` (x by z, the kit unturned); ZERO without one.
static func block_of(name: String) -> Vector2:
	scene_of(name)
	var size: Vector3 = _sizes.get(name, Vector3.ZERO)
	return Vector2(size.x, size.z)


## How high kit `kit_name` stands over the floor (its props' own size); 0 without one.
static func high_of(kit_name: String) -> float:
	scene_of(kit_name)
	return _sizes.get(kit_name, Vector3.ZERO).y


static func _top_of(kit: Kit) -> float:
	var top := 0.0
	for node in kit.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null:
			top = maxf(top, item.position.y + item.size.y)
	return top


static func break_class_of(name: String) -> StringName:
	scene_of(name)
	return _classes.get(name, RoomLayout.BREAK_BEARING)
