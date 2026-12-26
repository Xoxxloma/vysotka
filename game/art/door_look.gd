## A door of the run, drawn only (the door, trigger and sign are Door's): shut, worn iron leaves; open, a dark
## doorway, never a lit panel's white. Variants by RoomLayout.EXIT_*: a duct's grate swinging up (§8г.20), the
## shelter's blast door that never opens (§8к.5), tier 2's clean workshop doors (§8ял.9).
class_name DoorLook
extends Node3D

const NAME := "Look"
## The models of the leaves, by the door's place in the room: worn, then wrecked.
const MODELS: Array[String] = ["door_iron_worn", "door_iron_wrecked"]
## The leaves stand just in front of the lit panel of the door.
const LEAF_DEPTH := 0.12
const LEAF_FRONT := 0.18
## The dark of an open doorway, just in front of the door's panel.
const DARK_FRONT := 0.19
const COLOR_DARK := Color(0.03, 0.03, 0.04)

var door: Door
var _leaves: Node3D
var _dark: MeshInstance3D
## §8а.5: what is beyond a doorway of the tier's ways up, by its kind.
var _ways: Dictionary[StringName, Node3D] = {}
## Rules §8б.19: a doorway cut through the wall (Door.through) - the way beyond it by the door's kind
## (BEYOND), made at its first opening.
const BEYOND := preload("res://art/door_beyond.gd")
const STENCIL := preload("res://rooms/door_stencil.gd")
var _beyond: Dictionary[StringName, Node3D] = {}
## The door's own panel (Door builds it in its _ready, keeps it): taken once, not looked for in the tick (§11.2).
var _panel: Node3D

const STEP_COUNT := 7
const STEP_RISE := 0.2
const STEP_RUN := 0.32
const COLOR_STEP := Color(0.58, 0.58, 0.6)
const COLOR_BOARD := Color(0.48, 0.49, 0.52)
const COLOR_DUCT := Color(0.06, 0.06, 0.07)
const COLOR_FLAT_LIGHT := Color(1.0, 0.72, 0.42)
const COLOR_STAIR_LIGHT := Color(0.85, 0.88, 0.92)
const VENT_HOLE := Vector2(1.4, 1.0)
const GRATE_HEIGHT := 1.8
const GRATE_SLATS := 8
const GRATE_BAR := 0.07
const GRATE_OPEN_DEG := 75.0
const COLOR_GRATE := Color(0.36, 0.38, 0.41)
## §8к.5: the blast door's model, its height with the frame, its face this far
## out of the wall (the rest of its frame in the wall).
const BLAST_MODEL := "door_blast"
const BLAST_HEIGHT := 2.3
const BLAST_FRONT := 0.16
## The crew's lock: its indicator a dim amber dot over the keypad (its place in
## the model's units from its middle) and its glow on the door.
const LOCK_AT := Vector3(0.05, 0.25, 0.0)
const LOCK_LIGHT := 0.6
const LOCK_REACH := 1.6

var _grate: bool = false
var _blast: bool = false
var _workshop: bool = false
## The leaves that turn as the door opens, each on its hinge -> its turn open, degrees (_dress_entrance, a double door);
## none - the leaves go, or swing up (a grate).
var _hinges: Dictionary[Node3D, float] = {}
## §8г.20: in a grate's place - open, the dark alone wherever it leads (hang): its sign says where.
var _dark_ways: bool = false
## Its tier's own passage beyond it (double_door_look.gd); null - the house's by the way it leads.
var _passage: BEYOND.Passage

## §8яр.1: the way on as the way in - its leaf ajar this much while open, its hinge this far out of the wall,
## the light beyond it (no dark); the meta its look is read by (the leaf's model or "shop", the doorway's size).
const ENTRANCE_AJAR_DEG := 32.0
const ENTRANCE_LEAF_AT := 0.12
const ENTRANCE_FRAME := 0.1
const COLOR_BEYOND := Color(0.6, 0.58, 0.53)
const LOOK_META := &"door_look"
const SIZE_META := &"door_size"
const SHOP_FRAME_DEEP := 0.16
const SHOP_LEAF_DEEP := 0.06
const SHOP_LEAF_GAP := 0.02
const SHOP_KICK := 0.28
const SHOP_PUSH_AT := 1.0
const SHOP_VISION := Vector2(0.34, 0.46)
const SHOP_VISION_AT := 1.72
const SHOP_STENCIL_AT := 1.32
## The stencil's letters as built (T2Materials' text meshes) and drawn SHOP_STENCIL_SCALE larger: letters
## built at the bigger size froze a windowed run in its first frame - the node scaled, no new size of mesh.
const SHOP_STENCIL_HIGH := 0.17
const SHOP_STENCIL_SCALE := 1.35
const SHOP_MULLIONS := 3
## The leaves' paint (a grey-blue enamel: no signal colour), the frame's steel,
## the kick plate's and the bar's bright steel, the transom's frosted glass with
## a dim light beyond it, the vision panel's dark wired glass.
const COLOR_SHOP_LEAF := Color(0.36, 0.42, 0.5)
const COLOR_SHOP_FRAME := Color(0.19, 0.2, 0.22)
const COLOR_SHOP_STEEL := Color(0.5, 0.51, 0.53)
const COLOR_SHOP_TRANSOM := Color(0.5, 0.52, 0.5)
const COLOR_SHOP_VISION := Color(0.1, 0.11, 0.12)


## Dresses `door`, the `index`-th door of its room, as `exit_look`
## (RoomLayout.EXIT_*). False, and nothing added, without the models (a grate
## needs none).
## `shop_text` (ClassicPlan.door_text): a workshop's door of tier 2 with it
## stencilled, "" tier 1's; `way_in` the tier's own door in (TierDress.way_door), for the way on drawn as it.
static func dress(door: Door, index: int, exit_look: StringName = RoomLayout.EXIT_DOOR, shop_text: String = "", way_in: TierDress.WayDoor = null) -> bool:
	if exit_look == RoomLayout.EXIT_ENTRANCE and _dress_entrance(door, not shop_text.is_empty(), way_in):
		return true
	if exit_look == RoomLayout.EXIT_GRATE:
		_dress_grate(door)
		return true
	if exit_look == RoomLayout.EXIT_BLAST and _dress_blast(door):
		return true
	if not shop_text.is_empty():
		_dress_workshop(door, shop_text)
		return true
	var model := MODELS[index % MODELS.size()]
	var scene := PropModels.scene_of(model)
	if scene == null:
		return false
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._leaves = Node3D.new()
	look._leaves.name = "Leaves"
	look.add_child(look._leaves)
	look._dark = _dark_doorway()
	look.add_child(look._dark)
	var box := PropModels.bounds_of(model)
	var width := Door.WIDTH * 0.5
	var size := Vector3(width / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), LEAF_DEPTH / maxf(box.size.z, 0.001))
	# Two leaves meeting in the middle, the same way round (a mirrored one turns
	# its faces inside out and goes dark).
	for side: float in [-1.0, 1.0]:
		var leaf := scene.instantiate() as Node3D
		leaf.name = "LeafLeft" if side < 0.0 else "LeafRight"
		leaf.scale = size
		leaf.position = Vector3(
			side * width * 0.5 - box.get_center().x * size.x,
			-box.position.y * size.y,
			LEAF_FRONT + LEAF_DEPTH * 0.5 - box.get_center().z * size.z
		)
		look._leaves.add_child(leaf)
	door.add_child(look)
	look._update()
	return true


## The door's own frame and lit panel hidden: the look's are its own.
static func _bare(bared: Door) -> void:
	for part: String in ["Frame", "Panel"]:
		var node := bared.get_node_or_null(part) as Node3D
		if node != null:
			node.visible = false


## The open door's lit edge (DoorStencil) round a look `size` wide and high.
static func _fit_edge(edged: Door, size: Vector2) -> void:
	var stencil := edged.get_node_or_null(NodePath(STENCIL.NAME)) as STENCIL
	if stencil != null:
		stencil.doorway = size


## A door of one `model` across the whole doorway in a grate's place (TierDress.dress_exit_grate), its leaf `leaf_name`,
## the look's meta its model; open, gone as tier 1's. False, nothing added, without the model.
static func dress_whole(door: Door, model: String, leaf_name: String) -> bool:
	var scene := PropModels.scene_of(model)
	if scene == null:
		return false
	var box := PropModels.bounds_of(model)
	var size := Vector3(Door.WIDTH / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), LEAF_DEPTH / maxf(box.size.z, 0.001))
	var leaf := scene.instantiate() as Node3D
	leaf.name = leaf_name
	leaf.scale = size
	leaf.position = Vector3(-box.get_center().x * size.x, -box.position.y * size.y, LEAF_FRONT + LEAF_DEPTH * 0.5 - box.get_center().z * size.z)
	hang(door, leaf, model)
	return true


## `leaf` (its foot at 0, its face to +Z) across the whole doorway of `leaf_door` in a grate's place: open, gone, the
## dark in its doorway; the look's meta is `mark`.
static func hang(leaf_door: Door, leaf: Node3D, mark: String) -> void:
	var look := DoorLook.new()
	look.name = NAME
	look.door = leaf_door
	var leaves := Node3D.new()
	leaves.name = "Leaves"
	leaves.add_child(leaf)
	look._leaves = leaves
	look.add_child(leaves)
	look._dark = _dark_doorway()
	look.add_child(look._dark)
	look._dark_ways = true
	look.set_meta(LOOK_META, mark)
	leaf_door.add_child(look)
	look._update()


## §8к.5: the blast door in the wall (false, nothing added, without its model).
static func _dress_blast(door: Door) -> bool:
	var scene := PropModels.scene_of(BLAST_MODEL)
	if scene == null:
		return false
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._blast = true
	var box := PropModels.bounds_of(BLAST_MODEL)
	var scale := BLAST_HEIGHT / maxf(box.size.y, 0.001)
	var model := scene.instantiate() as Node3D
	model.name = "Blast"
	model.scale = Vector3.ONE * scale
	# Its middle on the door's, its foot on the floor, its face BLAST_FRONT out.
	model.position = Vector3(-box.get_center().x * scale, -box.position.y * scale, BLAST_FRONT - box.end.z * scale)
	look._leaves = model
	look.add_child(model)
	# The lock's amber indicator (art bible §2.7: the world's technology).
	var at := Vector3(LOCK_AT.x * scale, BLAST_HEIGHT * 0.5 + LOCK_AT.y * scale, BLAST_FRONT)
	var dot := MeshInstance3D.new()
	dot.name = "LockIndicator"
	var bead := SphereMesh.new()
	bead.radius = 0.025
	bead.height = 0.05
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = NeonLook.AMBER
	bead.material = lit
	dot.mesh = bead
	dot.position = at
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(dot)
	var glow := OmniLight3D.new()
	glow.name = "LockLight"
	glow.light_color = NeonLook.AMBER
	glow.light_energy = LOCK_LIGHT
	glow.omni_range = LOCK_REACH
	glow.light_specular = 0.1
	glow.position = at + Vector3(0.0, 0.0, 0.3)
	look.add_child(glow)
	# The door's own frame and lit panel would stand round it: its frame is the wall's.
	_bare(door)
	door.add_child(look)
	return true


## §8яр.1: a neighbour's room's way on drawn as its way in (EntryPoint's door: its size, its frame, tier 1's
## iron leaf, tier 2's painted steel one); open, the leaf ajar on its hinge and the landing's light beyond it -
## no dark in the doorway. The door's own frame and panel hidden. False, nothing added, without the model.
## LOOK_META (the leaf's model, "shop" tier 2's) and SIZE_META match the way in's (EntryPoint).
static func _dress_entrance(door: Door, shop: bool, way_in: TierDress.WayDoor) -> bool:
	var size: Vector2 = RoomLayout.ENTRY_SIZES[RoomLayout.ENTRY_DOOR]
	var model: String = way_in.model if way_in != null else RoomKit.ENTRY_MODELS[RoomLayout.ENTRY_DOOR]
	shop = shop and way_in == null
	var leaf: Node3D
	if shop:
		leaf = shop_leaves(size.x, size.y, 1)
	else:
		var scene := PropModels.scene_of(model)
		if scene == null:
			return false
		var box := PropModels.bounds_of(model)
		var fit := Vector3(size.x / maxf(box.size.x, 0.001), size.y / maxf(box.size.y, 0.001), LEAF_DEPTH / maxf(box.size.z, 0.001))
		leaf = scene.instantiate() as Node3D
		leaf.scale = fit
		leaf.position = Vector3(-box.get_center().x * fit.x, -box.position.y * fit.y, -box.get_center().z * fit.z)
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look.set_meta(LOOK_META, "shop" if shop else model)
	look.set_meta(SIZE_META, size)
	# The leaf on its hinge at the doorway's left edge.
	look._leaves = Node3D.new()
	look._leaves.name = "Hinge"
	look._leaves.position = Vector3(-size.x * 0.5, 0.0, ENTRANCE_LEAF_AT)
	look._hinges[look._leaves] = -ENTRANCE_AJAR_DEG
	look.add_child(look._leaves)
	var hung := Node3D.new()
	hung.name = "Leaf"
	hung.position = Vector3(size.x * 0.5, 0.0, 0.0)
	hung.add_child(leaf)
	look._leaves.add_child(hung)
	# The landing's light beyond it, in the doorway behind the leaf.
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = COLOR_BEYOND
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = light
	var beyond := MeshInstance3D.new()
	beyond.name = "Beyond"
	beyond.mesh = quad
	beyond.position = Vector3(0.0, size.y * 0.5, 0.01)
	beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(beyond)
	# The frame round it (the way in's).
	var frame := _matte(COLOR_SHOP_FRAME if shop else RoomKit.ENTRY_FRAME)
	look.add_child(_block(Vector3(size.x + ENTRANCE_FRAME * 2.0, ENTRANCE_FRAME, 0.08), frame, Vector3(0.0, size.y + ENTRANCE_FRAME * 0.5, 0.04)))
	for side: float in [-1.0, 1.0]:
		look.add_child(_block(Vector3(ENTRANCE_FRAME, size.y + ENTRANCE_FRAME, 0.08), frame, Vector3(side * (size.x + ENTRANCE_FRAME) * 0.5, (size.y + ENTRANCE_FRAME) * 0.5, 0.04)))
	_fit_edge(door, size + Vector2(ENTRANCE_FRAME * 2.0, ENTRANCE_FRAME))
	_bare(door)
	door.add_child(look)
	look._update()
	return true


## The workshop's door - its frame and transom stay; its leaves
## (with their plate, bar, vision panel and the stencil) go as it opens.
static func _dress_workshop(door: Door, shop_text: String) -> void:
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._workshop = true
	var frame := _matte(COLOR_SHOP_FRAME)
	frame.roughness = 0.6
	var half := Door.WIDTH * 0.5
	var top := Door.HEIGHT + RoomKit.SHOP_BAR + RoomKit.SHOP_TRANSOM + RoomKit.SHOP_BAR
	var z := LEAF_FRONT + SHOP_LEAF_DEEP * 0.5
	var outline := Node3D.new()
	outline.name = "ShopFrame"
	look.add_child(outline)
	# The jambs, the head over the leaves and the transom's top.
	for side: float in [-1.0, 1.0]:
		outline.add_child(_block(Vector3(RoomKit.SHOP_FRAME, top, SHOP_FRAME_DEEP), frame, Vector3(side * (half + RoomKit.SHOP_FRAME * 0.5), top * 0.5, z)))
	outline.add_child(_block(Vector3(Door.WIDTH + RoomKit.SHOP_FRAME * 2.0, RoomKit.SHOP_BAR, SHOP_FRAME_DEEP), frame, Vector3(0.0, Door.HEIGHT + RoomKit.SHOP_BAR * 0.5, z)))
	outline.add_child(_block(Vector3(Door.WIDTH + RoomKit.SHOP_FRAME * 2.0, RoomKit.SHOP_BAR, SHOP_FRAME_DEEP), frame, Vector3(0.0, top - RoomKit.SHOP_BAR * 0.5, z)))
	# The transom: frosted glass, a dim light beyond it, its mullions.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = COLOR_SHOP_TRANSOM
	glass.emission_enabled = true
	glass.emission = COLOR_SHOP_TRANSOM
	glass.emission_energy_multiplier = 0.35
	glass.roughness = 0.2
	var pane := _block(Vector3(Door.WIDTH, RoomKit.SHOP_TRANSOM, 0.02), glass, Vector3(0.0, Door.HEIGHT + RoomKit.SHOP_BAR + RoomKit.SHOP_TRANSOM * 0.5, z - 0.02))
	pane.name = "Transom"
	outline.add_child(pane)
	for k in SHOP_MULLIONS:
		var x := -half + Door.WIDTH * float(k + 1) / float(SHOP_MULLIONS + 1)
		outline.add_child(_block(Vector3(0.04, RoomKit.SHOP_TRANSOM, 0.05), frame, Vector3(x, Door.HEIGHT + RoomKit.SHOP_BAR + RoomKit.SHOP_TRANSOM * 0.5, z)))
	# The leaves.
	look._leaves = shop_leaves(Door.WIDTH, Door.HEIGHT, 2)
	look._leaves.position.z = z
	look.add_child(look._leaves)
	# The shop's number across both leaves, stencilled.
	var stencil := T2Materials.stencil(shop_text, SHOP_STENCIL_HIGH)
	stencil.name = "ShopStencil"
	stencil.position = Vector3(0.0, SHOP_STENCIL_AT, SHOP_LEAF_DEEP * 0.5 + 0.004)
	stencil.scale = Vector3.ONE * SHOP_STENCIL_SCALE
	look._leaves.add_child(stencil)
	look._dark = _dark_doorway()
	look.add_child(look._dark)
	# The door's own plain frame would stand round the steel one.
	var plain := door.get_node_or_null(^"Frame") as Node3D
	if plain != null:
		plain.visible = false
	door.add_child(look)
	look._update()


## A workshop's painted steel leaves - `count` (1 or 2) filling
## `width` x `height` from the floor, their middle at x 0, their faces to +Z:
## each with a kick plate, a push bar and a wired-glass vision panel. Tier 2's
## room doors and its ways in (EntryPoint) alike.
static func shop_leaves(width: float, height: float, count: int) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Leaves"
	var paint := _matte(COLOR_SHOP_LEAF)
	paint.roughness = 0.55
	var frame := _matte(COLOR_SHOP_FRAME)
	frame.roughness = 0.6
	var steel := _matte(COLOR_SHOP_STEEL)
	steel.metallic = 0.6
	steel.roughness = 0.45
	var gap := SHOP_LEAF_GAP if count > 1 else 0.0
	var wide := (width - gap * float(count - 1)) / float(count)
	var vision := Vector2(minf(SHOP_VISION.x, wide * 0.4), minf(SHOP_VISION.y, height * 0.2))
	for k in count:
		var side := 0.0 if count == 1 else (-1.0 if k == 0 else 1.0)
		var leaf := Node3D.new()
		leaf.name = "Leaf%d" % k if count > 2 else ("LeafLeft" if side < 0.0 else ("LeafRight" if side > 0.0 else "Leaf"))
		leaf.position = Vector3(-width * 0.5 + wide * 0.5 + float(k) * (wide + gap), 0.0, 0.0)
		leaf.add_child(_block(Vector3(wide, height, SHOP_LEAF_DEEP), paint, Vector3(0.0, height * 0.5, 0.0)))
		var front := SHOP_LEAF_DEEP * 0.5
		leaf.add_child(_block(Vector3(wide - 0.08, SHOP_KICK, 0.012), steel, Vector3(0.0, SHOP_KICK * 0.5 + 0.03, front + 0.006)))
		# The push bar toward the leaves' meeting (a single leaf: its lock side).
		var toward := -side if side != 0.0 else 1.0
		leaf.add_child(_block(Vector3(wide * 0.6, 0.045, 0.05), steel, Vector3(toward * wide * 0.15, minf(SHOP_PUSH_AT, height * 0.45), front + 0.04)))
		var at := Vector3(toward * wide * 0.12, minf(SHOP_VISION_AT, height * 0.72), front + 0.006)
		var pane := _block(Vector3(vision.x, vision.y, 0.012), _matte(COLOR_SHOP_VISION), at)
		pane.name = "Vision"
		leaf.add_child(pane)
		for edge: Array in [[Vector3(vision.x + 0.06, 0.03, 0.02), Vector3(0.0, vision.y * 0.5 + 0.015, 0.0)], [Vector3(vision.x + 0.06, 0.03, 0.02), Vector3(0.0, -vision.y * 0.5 - 0.015, 0.0)],
				[Vector3(0.03, vision.y, 0.02), Vector3(vision.x * 0.5 + 0.015, 0.0, 0.0)], [Vector3(0.03, vision.y, 0.02), Vector3(-vision.x * 0.5 - 0.015, 0.0, 0.0)]]:
			leaf.add_child(_block(edge[0], frame, at + edge[1] + Vector3(0.0, 0.0, 0.004)))
		holder.add_child(leaf)
	return holder


## True for tier 2's workshop door.
func is_workshop() -> bool:
	return _workshop


## §8г.20: the duct's grate in the doorway, sheet steel over it.
static func _dress_grate(door: Door) -> void:
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._grate = true
	var steel := _matte(COLOR_GRATE)
	var sheet := _block(Vector3(Door.WIDTH, Door.HEIGHT - GRATE_HEIGHT, 0.1), DuctSurfaces.duct_wall(), Vector3(0.0, GRATE_HEIGHT + (Door.HEIGHT - GRATE_HEIGHT) * 0.5, LEAF_FRONT))
	sheet.name = "Sheet"
	look.add_child(sheet)
	# The grate hangs from the top of its opening: swung up, it opens.
	look._leaves = Node3D.new()
	look._leaves.name = "Grate"
	look._leaves.position = Vector3(0.0, GRATE_HEIGHT, LEAF_FRONT + 0.04)
	look.add_child(look._leaves)
	var half := Door.WIDTH * 0.5
	for x: float in [-half + GRATE_BAR * 0.5, half - GRATE_BAR * 0.5]:
		look._leaves.add_child(_block(Vector3(GRATE_BAR, GRATE_HEIGHT, GRATE_BAR), steel, Vector3(x, -GRATE_HEIGHT * 0.5, 0.0)))
	for y: float in [-GRATE_BAR * 0.5, -GRATE_HEIGHT + GRATE_BAR * 0.5]:
		look._leaves.add_child(_block(Vector3(Door.WIDTH, GRATE_BAR, GRATE_BAR), steel, Vector3(0.0, y, 0.0)))
	for i in GRATE_SLATS:
		var slat := _block(Vector3(Door.WIDTH - GRATE_BAR * 2.0, 0.05, 0.12), steel, Vector3(0.0, -GRATE_HEIGHT * (float(i) + 0.5) / GRATE_SLATS, 0.0))
		slat.rotation.x = deg_to_rad(40.0)
		look._leaves.add_child(slat)
	look._dark = _dark_doorway(Vector2(Door.WIDTH, GRATE_HEIGHT))
	look.add_child(look._dark)
	door.add_child(look)
	look._update()


func _ready() -> void:
	if not is_instance_valid(door):
		return
	# Under a door not yet in the tree this _ready comes before the door's (its panel not built yet).
	if door.is_node_ready():
		_take_panel()
	else:
		door.ready.connect(_take_panel, CONNECT_ONE_SHOT)


func _take_panel() -> void:
	_panel = door.get_node_or_null(^"Panel") as Node3D


func _process(_delta: float) -> void:
	_update()


## True while the leaves stand in the doorway (a grate: while it is down; the
## way in's leaf: while it is not ajar).
func is_shut() -> bool:
	if _grate or not _hinges.is_empty():
		return is_instance_valid(door) and not door.is_open()
	return _leaves.visible


## True for a duct's grate (§8г.20), false for a flat's door.
func is_grate() -> bool:
	return _grate


## True for the shelter's blast door (§8к.5).
func is_blast() -> bool:
	return _blast


## True while the open doorway stands dark (a door of the run; a way up has its own).
func is_dark() -> bool:
	return _dark != null and _dark.visible


## The dark of an open doorway: a quad as big as it (or `size`, at the floor), unlit.
static func _dark_doorway(size: Vector2 = Vector2(Door.WIDTH, Door.HEIGHT)) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR_DARK
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var dark := MeshInstance3D.new()
	dark.name = "Dark"
	dark.mesh = quad
	dark.position = Vector3(0.0, size.y * 0.5, DARK_FRONT)
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dark.visible = false
	return dark


func _update() -> void:
	if not is_instance_valid(door) or _blast:
		return
	for hinge in _hinges:
		hinge.rotation.y = deg_to_rad(_hinges[hinge]) if door.is_open() else 0.0
	if _grate:
		_leaves.rotation.x = -deg_to_rad(GRATE_OPEN_DEG) if door.is_open() else 0.0
	elif _hinges.is_empty():
		_leaves.visible = not door.is_open()
	if door.through and not _grate:
		_show_beyond()
		return
	# §8г.20: a duct's grate opens on the duct's dark wherever it leads - its sign says where.
	var dark_ways := _grate or _dark_ways
	if _dark != null:
		_dark.visible = door.is_open() and (dark_ways or not door.is_path())
	if dark_ways or not _hinges.is_empty():
		return
	for kind in _ways:
		_ways[kind].visible = door.is_path() and door.kind == kind
	if door.is_path() and not _ways.has(door.kind):
		var way := _way(door.kind)
		_ways[door.kind] = way
		add_child(way)


## §8б.19: an open doorway through the wall shows its way beyond (BEYOND), not the
## dark nor the door's panel; shut, the leaves (or the panel) fill it again.
func _show_beyond() -> void:
	var open := door.is_open()
	if _panel != null and _hinges.is_empty():
		_panel.visible = not open
	if _dark != null:
		_dark.visible = false
	var shown := door.kind if open else &""
	if open and not _beyond.has(shown):
		_beyond[shown] = BEYOND.build(shown, _passage)
		add_child(_beyond[shown])
	for kind in _beyond:
		_beyond[kind].visible = kind == shown


## True while the way beyond an open doorway through the wall is shown (§8б.19).
func shows_beyond() -> bool:
	return is_instance_valid(door) and door.is_open() and _beyond.has(door.kind) and _beyond[door.kind].visible


## The part of the building beyond a doorway of the way `kind` (§8а.5), in the
## door's frame (+Z into the room, the wall behind):
## - the stairs: a flight going up away from the room, a rail, a cold dim light;
## - the ventilation: the doorway boarded up but for the hole of a duct at the
##   floor, its grille hanging open, the dark of the duct beyond;
## - the flats: a padded door of a flat ajar, warm light beyond it.
func _way(kind: StringName) -> Node3D:
	var way := Node3D.new()
	way.name = "Way_%s" % String(kind).capitalize()
	match kind:
		Door.KIND_STAIRS:
			# The flight seen through the doorway: the edges of its steps rising
			# and narrowing up into the dark, a rail along its side, a cold light.
			var stone := _matte(COLOR_STEP)
			for i in STEP_COUNT:
				var width := lerpf(Door.WIDTH - 0.2, Door.WIDTH * 0.5, float(i) / STEP_COUNT)
				way.add_child(_block(Vector3(width, 0.07, 0.05), stone, Vector3(0.0, 0.12 + i * (Door.HEIGHT - 0.35) / STEP_COUNT, 0.22)))
			var rail := _block(Vector3(0.05, Door.HEIGHT * 0.95, 0.04), _matte(Color(0.32, 0.32, 0.34)), Vector3(Door.WIDTH * 0.32, Door.HEIGHT * 0.5, 0.24))
			rail.rotation.z = deg_to_rad(-12.0)
			way.add_child(rail)
			way.add_child(_lamp(COLOR_STAIR_LIGHT, 2.0, Vector3(0.0, 2.2, 0.6)))
		Door.KIND_VENT:
			var board := _matte(COLOR_BOARD)
			var side := (Door.WIDTH - VENT_HOLE.x) * 0.5
			way.add_child(_block(Vector3(side, Door.HEIGHT, 0.08), board, Vector3(-VENT_HOLE.x * 0.5 - side * 0.5, Door.HEIGHT * 0.5, 0.2)))
			way.add_child(_block(Vector3(side, Door.HEIGHT, 0.08), board, Vector3(VENT_HOLE.x * 0.5 + side * 0.5, Door.HEIGHT * 0.5, 0.2)))
			way.add_child(_block(Vector3(VENT_HOLE.x, Door.HEIGHT - VENT_HOLE.y, 0.08), board, Vector3(0.0, VENT_HOLE.y + (Door.HEIGHT - VENT_HOLE.y) * 0.5, 0.2)))
			way.add_child(_block(Vector3(VENT_HOLE.x, VENT_HOLE.y, 1.0), _matte(COLOR_DUCT), Vector3(0.0, VENT_HOLE.y * 0.5, -0.35)))
			# The grille, torn open: hanging from its top edge.
			var grille := Node3D.new()
			grille.name = "Grille"
			grille.position = Vector3(0.0, VENT_HOLE.y, 0.27)
			grille.rotation.x = deg_to_rad(-70.0)
			var steel := _matte(Color(0.3, 0.31, 0.33))
			for i in 7:
				grille.add_child(_block(Vector3(0.04, VENT_HOLE.y, 0.03), steel, Vector3(-VENT_HOLE.x * 0.5 + VENT_HOLE.x * (i + 0.5) / 7.0, -VENT_HOLE.y * 0.5, 0.0)))
			grille.add_child(_block(Vector3(VENT_HOLE.x, 0.05, 0.04), steel, Vector3(0.0, -VENT_HOLE.y, 0.0)))
			way.add_child(grille)
		_:
			var leaf_scene := PropModels.scene_of("door_communal_worn")
			var hinge := Node3D.new()
			hinge.name = "Leaf"
			hinge.position = Vector3(-Door.WIDTH * 0.5 + 0.1, 0.0, 0.1)
			hinge.rotation.y = deg_to_rad(-65.0)
			if leaf_scene != null:
				var box := PropModels.bounds_of("door_communal_worn")
				var leaf := leaf_scene.instantiate() as Node3D
				var size := Vector3((Door.WIDTH - 0.3) / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), 0.1 / maxf(box.size.z, 0.001))
				leaf.scale = size
				leaf.position = Vector3((Door.WIDTH - 0.3) * 0.5 - box.get_center().x * size.x, -box.position.y * size.y, -box.get_center().z * size.z)
				hinge.add_child(leaf)
			else:
				hinge.add_child(_block(Vector3(Door.WIDTH - 0.3, Door.HEIGHT, 0.08), _matte(Color(0.3, 0.22, 0.18)), Vector3((Door.WIDTH - 0.3) * 0.5, Door.HEIGHT * 0.5, 0.0)))
			way.add_child(hinge)
			way.add_child(_lamp(COLOR_FLAT_LIGHT, 2.8, Vector3(0.3, 1.6, -0.5)))
	return way


static func _matte(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	return material


static func _block(size: Vector3, material: Material, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var block := MeshInstance3D.new()
	block.mesh = mesh
	block.position = at
	return block


static func _lamp(colour: Color, energy: float, at: Vector3) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = 3.5
	light.light_specular = 0.1
	light.position = at
	return light
