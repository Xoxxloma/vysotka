## A way into the room from the world (§8, A4): a flat's door, the front door, a vent grate, a chute hatch or
## a breach. announce() lights its opening red for a while (an enemy is coming) and sounds there. It only
## draws: EntryPoints builds it, the enemy comes out by Enemy.enter_from().
class_name EntryPoint
extends Node3D

const NEAR_CUT := preload("res://art/near_cut.gd")
const GROUP := &"entry_points"
const LIFTS: Dictionary[StringName, float] = {RoomLayout.ENTRY_DOOR: 0.0, RoomLayout.ENTRY_FRONT: 0.0, RoomLayout.ENTRY_VENT: 2.0, RoomLayout.ENTRY_CHUTE: 0.0, RoomLayout.ENTRY_BREACH: 0.0}
const COLOR_DARK := Color(0.02, 0.022, 0.03)
## The light of the room next door through a breach: warm, dim, a strip on the floor.
const COLOR_BEYOND := Color(0.95, 0.85, 0.7)
const BEYOND_ENERGY := 5.0
const BEYOND_REACH := 9.0
const COLOR_BROKEN := Color(0.34, 0.35, 0.38)
## §8д.8: on a mass of the ducts, cut at vent/mass_height, an opening stays under its cut - a vent's grate and
## frame this far under it, a breach's broken top this far.
const GRATE_UNDER_CUT := 0.15
const BREACH_UNDER_CUT := 0.4
const COLOR_BODY := Color(0.2, 0.21, 0.24)
const COLOR_GLOW := Color(Palette.DANGER, 0.75)
## The ways in a workshop's door stands in; two leaves from this wide.
const SHOP_KINDS: Array[StringName] = [RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_FRONT, RoomLayout.ENTRY_BREACH]
const SHOP_TWO_FROM := 1.8
const GLOW_HZ := 4.0
## The red of a coming enemy this far off the wall, over the opening.
const GLOW_OUT := 0.14

var kind: StringName = RoomLayout.ENTRY_DOOR
## A point on the inner face of the wall and the way into the room.
var point: Vector2 = Vector2.ZERO
var inward: Vector2 = Vector2(0.0, 1.0)
## How high its wall goes: INF a room's wall, a mass's cut (§8д.8).
var top: float = INF
## §8ял.9: in a room of tier 2 (EntryPoint.build_all: ClassicPlan.door_text) a door's, a front door's or a
## breach's way in is a workshop's door - a steel frame, painted leaves (DoorLook.shop_leaves); its size and
## way unchanged.
var shop: bool = false
## A door's way in is its room's own door (RoomLayout.way_in_door) or its tier's (TierDress.way_door); null - the house's or the workshops'.
var own_door: TierDress.WayDoor
## The dress of its place, asked for its own opening (TierDress.way_look); null - the house's.
var tier_dress: TierDress

var _lit_left: float = 0.0
var _glow: MeshInstance3D
var _glow_material: StandardMaterial3D


func setup(p_kind: StringName, p_point: Vector2, p_inward: Vector2, p_top: float = INF) -> EntryPoint:
	kind = p_kind
	point = p_point
	inward = p_inward.normalized()
	top = p_top
	return self


## Where the enemy appears: on the floor in front of the opening.
func floor_point() -> Vector3:
	return Vector3(point.x + inward.x * EntryPoints.DEPTH, 0.0, point.y + inward.y * EntryPoints.DEPTH)


## The flat way into the room.
func inward_3d() -> Vector3:
	return Vector3(inward.x, 0.0, inward.y)


## `&"north"`, `&"south"`, `&"east"` or `&"west"`: the wall it is in.
func wall() -> StringName:
	if inward.y > 0.5:
		return &"north"
	if inward.y < -0.5:
		return &"south"
	return &"west" if inward.x > 0.5 else &"east"


## The point as Arena.entry_points() gives it.
func as_entry() -> Dictionary:
	return {"at": floor_point(), "inward": inward_3d(), "wall": wall(), "kind": kind}


## Lights the opening for `seconds` and sounds there.
func announce(seconds: float) -> void:
	_lit_left = maxf(_lit_left, seconds)
	_glow.visible = true
	Events.entry_announced.emit(global_position, kind)


func is_lit() -> bool:
	return _lit_left > 0.0


func _ready() -> void:
	name = "Entry%s%d" % [String(kind).capitalize(), get_index()]
	add_to_group(GROUP)
	position = Vector3(point.x, 0.0, point.y)
	rotation.y = atan2(inward.x, inward.y)
	_build()


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if _lit_left <= 0.0:
		return
	_lit_left -= delta
	var pulse := 0.5 + 0.5 * sin(_lit_left * TAU * GLOW_HZ)
	_glow_material.albedo_color = Color(COLOR_GLOW, lerpf(0.35, COLOR_GLOW.a, pulse))
	if _lit_left <= 0.0:
		_glow.visible = false


func _build() -> void:
	var size: Vector2 = RoomLayout.ENTRY_SIZES[kind]
	var lift: float = LIFTS[kind]
	if top < INF:
		# On a mass of the ducts: under its cut, not hanging over it.
		if kind == RoomLayout.ENTRY_BREACH:
			size.y = minf(size.y, top - BREACH_UNDER_CUT)
		else:
			lift = clampf(top - GRATE_UNDER_CUT - size.y - 0.1, 0.0, lift)
	# §8яр.1: its look in the tree, as a neighbour's room's way on has it (DoorLook).
	var own := kind == RoomLayout.ENTRY_DOOR and own_door != null and PropModels.scene_of(own_door.model) != null
	if kind == RoomLayout.ENTRY_DOOR:
		set_meta(DoorLook.LOOK_META, own_door.model if own else ("shop" if shop else RoomKit.ENTRY_MODELS[kind]))
		set_meta(DoorLook.SIZE_META, Vector2(own_door.size.x, own_door.size.y) if own else size)
	var look := tier_dress.way_look(kind, size) if tier_dress != null and not own else null
	if own:
		_own_opening(own_door)
	elif look != null:
		look.name = "Leaf"
		look.position.y = lift
		add_child(look)
	elif shop and SHOP_KINDS.has(kind):
		_shop_opening(size)
	elif kind == RoomLayout.ENTRY_BREACH:
		_breach(size)
	else:
		_opening(size, lift)
	# In the near wall, cut low as it is: whole, its back would hide the floor one comes in on.
	if wall() == &"south" and top == INF:
		NEAR_CUT.cut(self, [^"Leaf", ^"Frame"] as Array[NodePath], ArenaFrame.NEAR_WALL_VISUAL_HEIGHT)
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_material.albedo_color = COLOR_GLOW
	var plate := QuadMesh.new()
	plate.size = size
	plate.material = _glow_material
	_glow = MeshInstance3D.new()
	_glow.name = "Glow"
	_glow.mesh = plate
	_glow.position = Vector3(0.0, lift + size.y * 0.5, own_door.size.z + 0.02 if own else GLOW_OUT)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.visible = false
	add_child(_glow)


## The hole in the wall: the dark of the next room, broken edges round it,
## rubble at its foot.
func _breach(size: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(point)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_DARK
	var hole := QuadMesh.new()
	hole.size = size
	hole.material = dark
	var void_mesh := MeshInstance3D.new()
	void_mesh.name = "Leaf"
	void_mesh.mesh = hole
	void_mesh.position = Vector3(0.0, size.y * 0.5, 0.03)
	void_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(void_mesh)
	var broken := StandardMaterial3D.new()
	broken.albedo_color = COLOR_BROKEN
	broken.roughness = 0.9
	var edges := Node3D.new()
	edges.name = "Frame"
	add_child(edges)
	for i in 10:
		var chunk := BoxMesh.new()
		chunk.size = Vector3(rng.randf_range(0.25, 0.5), rng.randf_range(0.2, 0.45), 0.12)
		chunk.material = broken
		var piece := MeshInstance3D.new()
		piece.mesh = chunk
		var side := -1.0 if i % 2 == 0 else 1.0
		var up := rng.randf_range(0.2, size.y)
		if i >= 8:
			piece.position = Vector3(rng.randf_range(-size.x, size.x) * 0.4, size.y + 0.05, 0.06)
		else:
			piece.position = Vector3(side * (size.x * 0.5 + rng.randf_range(-0.05, 0.1)), up, 0.06)
		piece.rotation = Vector3(0.0, 0.0, rng.randf_range(-0.6, 0.6))
		edges.add_child(piece)
	# The light of the room next door: a strip of it through the hole onto the floor.
	var beyond := SpotLight3D.new()
	beyond.name = "Beyond"
	beyond.position = Vector3(0.0, size.y * 0.9, -1.2)
	beyond.rotation = Vector3(-0.45, 0.0, 0.0)
	beyond.light_color = COLOR_BEYOND
	beyond.light_energy = BEYOND_ENERGY
	beyond.spot_range = BEYOND_REACH
	beyond.spot_angle = 22.0
	# The wall's body has no hole: a shadow would keep the light behind it.
	beyond.shadow_enabled = false
	add_child(beyond)
	var scene := PropModels.scene_of("rubble_pile")
	if scene != null:
		var box := PropModels.bounds_of("rubble_pile")
		var scale := 0.55 / maxf(box.size.y, 0.001)
		var rubble := scene.instantiate() as Node3D
		rubble.name = "Rubble"
		rubble.scale = Vector3.ONE * scale
		rubble.position = Vector3(-box.get_center().x * scale, -box.position.y * scale, 0.55)
		add_child(rubble)


## A door, a vent or a chute: its leaf and its frame.
func _opening(size: Vector2, lift: float) -> void:
	var leaf := _leaf(size)
	leaf.position = Vector3(0.0, lift, 0.06)
	add_child(leaf)
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = RoomKit.ENTRY_FRAME
	var frame := Node3D.new()
	frame.name = "Frame"
	frame.position = Vector3(0.0, lift + size.y * 0.5, 0.04)
	add_child(frame)
	for side: Vector2 in [Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)] + ([Vector2(0.0, -1.0)] if lift > 0.0 or kind == RoomLayout.ENTRY_CHUTE else []):
		var bar := BoxMesh.new()
		bar.size = Vector3(size.x + 0.2 if side.y != 0.0 else 0.1, 0.1 if side.y != 0.0 else size.y + 0.1, 0.08)
		bar.material = frame_material
		var piece := MeshInstance3D.new()
		piece.mesh = bar
		piece.position = Vector3(side.x * (size.x + 0.1) * 0.5, side.y * (size.y + 0.1) * 0.5, 0.0)
		frame.add_child(piece)


## Its tier's own door, its back on the wall.
func _own_opening(door: TierDress.WayDoor) -> void:
	var box := PropModels.bounds_of(door.model)
	var fit := door.size / box.size.max(Vector3.ONE * 0.001)
	var leaf := PropModels.scene_of(door.model).instantiate() as Node3D
	leaf.name = "Leaf"
	leaf.scale = fit
	leaf.position = Vector3(-box.get_center().x * fit.x, -door.sunk - box.position.y * fit.y, -box.position.z * fit.z)
	PropLight.lift(leaf)
	add_child(leaf)


## A workshop's door in the opening - its painted leaves, a steel frame round them (DoorLook's colours).
func _shop_opening(size: Vector2) -> void:
	var leaves := DoorLook.shop_leaves(size.x, size.y, 2 if size.x >= SHOP_TWO_FROM else 1)
	leaves.name = "Leaf"
	leaves.position = Vector3(0.0, 0.0, 0.06)
	add_child(leaves)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = DoorLook.COLOR_SHOP_FRAME
	steel.roughness = 0.6
	var frame := Node3D.new()
	frame.name = "Frame"
	add_child(frame)
	for side: float in [-1.0, 1.0]:
		frame.add_child(_bar(Vector3(RoomKit.ENTRY_SHOP_FRAME, size.y + RoomKit.ENTRY_SHOP_FRAME, 0.12), steel, Vector3(side * (size.x + RoomKit.ENTRY_SHOP_FRAME) * 0.5, (size.y + RoomKit.ENTRY_SHOP_FRAME) * 0.5, 0.06)))
	frame.add_child(_bar(Vector3(size.x + RoomKit.ENTRY_SHOP_FRAME * 2.0, RoomKit.ENTRY_SHOP_FRAME, 0.12), steel, Vector3(0.0, size.y + RoomKit.ENTRY_SHOP_FRAME * 0.5, 0.06)))


static func _bar(size: Vector3, material: Material, at: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = box
	piece.position = at
	return piece


## The leaf of the opening: the door's model when it loads, a grey plate otherwise;
## the grate of a vent and the lid of a chute are plates with bars.
func _leaf(size: Vector2) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Leaf"
	var model_name: String = RoomKit.ENTRY_MODELS.get(kind, "")
	var scene := PropModels.scene_of(model_name) if model_name != "" else null
	if scene != null:
		var box := PropModels.bounds_of(model_name)
		var model := scene.instantiate() as Node3D
		var fit := Vector3(size.x / maxf(box.size.x, 0.001), size.y / maxf(box.size.y, 0.001), 0.12 / maxf(box.size.z, 0.001))
		model.scale = fit
		model.position = Vector3(-box.get_center().x * fit.x, -box.position.y * fit.y, -box.get_center().z * fit.z)
		holder.add_child(model)
		return holder
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_BODY
	var plate := BoxMesh.new()
	plate.size = Vector3(size.x, size.y, 0.06)
	plate.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = plate
	mesh.position = Vector3(0.0, size.y * 0.5, 0.0)
	holder.add_child(mesh)
	if kind == RoomLayout.ENTRY_VENT or kind == RoomLayout.ENTRY_CHUTE:
		var bars := StandardMaterial3D.new()
		bars.albedo_color = RoomKit.ENTRY_FRAME
		var count := 4
		for i in count:
			var bar := BoxMesh.new()
			bar.size = Vector3(size.x * 0.9, 0.035, 0.03)
			bar.material = bars
			var piece := MeshInstance3D.new()
			piece.mesh = bar
			piece.position = Vector3(0.0, size.y * (float(i) + 1.0) / (count + 1), 0.045)
			holder.add_child(piece)
	return holder


## Builds the entries of `arena`'s layout under its geometry, a shop's frames when `shops` (Arena says it).
## One on a mass of the ducts stays under its cut (§8д.8).
static func build_all(arena: ArenaFrame, geometry: Node3D, shops: bool) -> void:
	var layout := arena.layout
	var own_dress := TierDress.of(layout)
	var way_door := own_dress.way_door() if layout.way_in_door.is_empty() else TierDress.WayDoor.new(layout.way_in_door, layout.way_in_size, 0.0)
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		var entry := EntryPoint.new().setup(layout.entry_kinds[index], at, layout.inward_normal(at), EntryPoints.top_at(layout, at))
		entry.shop = shops
		entry.own_door = way_door
		entry.tier_dress = own_dress
		geometry.add_child(entry)


## The entries of the room `node` is in, in the order of the layout.
static func all_of(node: Node) -> Array[EntryPoint]:
	var out: Array[EntryPoint] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(EntryPoint.GROUP):
		if found is EntryPoint and not found.is_queued_for_deletion():
			out.append(found as EntryPoint)
	return out
