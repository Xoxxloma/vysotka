## The things of a room that break (rules §2а) and their debris, built with the room (Breakables.build).
## Blows reach them through strike_arc, the dash, thrown bodies and the brute's charge through break_near;
## debris flies with no physics, lives `break/debris_sec`, capped at `break/debris_max` (oldest go first).
class_name Breakables
extends Node3D

const NODE_NAME := "Breakables"
const DEBRIS_GROUP := &"debris"
const CHIPS_GROUP := &"chips"
const TUNING: Dictionary[StringName, float] = {
	## Heavy blows a cover takes (the third of a series, the strike out of a dash).
	&"break/cover_hits": 3.0,
	## An enemy thrown into a cover: the throw's damage times this, and a stun on top.
	&"break/throw_bonus": 1.5,
	&"break/throw_stun": 0.5,
	&"break/debris_sec": 6.0,
	&"break/debris_max": 60.0,
	## The institution's furniture (Breakable.soften): blows it takes, a big one's (OFFICE_BIG m2 and
	## more), what a heavy blow counts for.
	&"break/office_hits": 3.0,
	&"break/office_hits_big": 5.0,
	&"break/office_heavy": 2.0,
}
## A thing of the furniture this big (m2, flat) or bigger is a big one.
const OFFICE_BIG := 4.0
## An enemy's blow on the hero lands on the furniture this near him too.
const OFFICE_SLAM_REACH := 1.0
## A piece of debris: its size (the least and the most), how fast it flies out
## and up, the gravity it falls by; it shrinks away over its last FADE_SEC.
const PIECE_SIZE := Vector2(0.08, 0.22)
const PIECE_SPEED := Vector2(1.5, 3.5)
const PIECE_UP := Vector2(2.0, 4.0)
const GRAVITY := 14.0
const FADE_SEC := 0.6
const COLOR_DEBRIS := Color(0.52, 0.46, 0.38)
## Small dark chips besides the debris: CHIPS of them a thing, gone in CHIP_SEC (min, max); they count
## for no cap.
const CHIPS := Vector2i(8, 14)
const CHIP_SIZE := Vector2(0.025, 0.06)
const CHIP_SEC := Vector2(0.8, 1.4)
const COLOR_CHIP := Color(0.16, 0.14, 0.12)
## The hero breaks a small thing he dashes through within this of his centre.
const DASH_REACH := 0.8
## The hero is looked for this often while there is none.
const FIND_PLAYER_SEC := 1.0
## A module of the drum cast (ModuleEffects.cast) breaks the small things this
## near the hero (rules §2а).
const MODULE_REACH := 3.0

var arena: ArenaFrame
var _pieces: Array[Dictionary] = []
var _material: StandardMaterial3D
var _chip_material: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _player: Hero
var _find_left: float = 0.0
## The breakable things (Breakable.GROUP) for the dash's tick, made at the first read (engineering §11.2).
var _things: GroupList


## The breakable things of the room `arena` is (whose Look holds the obstacles'
## looks): built afresh, the old ones gone. Returns the manager.
static func build(p_arena: ArenaFrame) -> Breakables:
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])
	var old := p_arena.get_node_or_null(NodePath(NODE_NAME))
	if old != null:
		p_arena.remove_child(old)
		old.queue_free()
	var manager := Breakables.new()
	manager.name = NODE_NAME
	manager.arena = p_arena
	p_arena.add_child(manager)
	manager._lay()
	return manager


## Every breakable thing in the scene tree of `node`.
static func of(node: Node) -> Array[Breakable]:
	if node == null or not node.is_inside_tree():
		return [] as Array[Breakable]
	return _standing(node.get_tree().get_nodes_in_group(Breakable.GROUP))


## The breakable things of the group's `members` (not queued to go).
static func _standing(members: Array[Node]) -> Array[Breakable]:
	var out: Array[Breakable] = []
	for found: Node in members:
		if found is Breakable and not (found as Breakable).is_queued_for_deletion():
			out.append(found as Breakable)
	return out


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The hero's blow from `origin` along `aim`: every unbroken thing within `reach`
## and `half_arc` of it takes it (a cover only a heavy one). The number broken.
static func strike_arc(node: Node, origin: Vector3, aim: Vector3, reach: float, half_arc: float, heavy: bool) -> int:
	var broken := 0
	for thing in of(node):
		if thing.is_broken():
			continue
		var at := thing.nearest(origin)
		var to := Vector3(at.x - origin.x, 0.0, at.z - origin.z)
		if to.length() > reach:
			continue
		if to.length() > 0.05 and Vector3(aim.x, 0.0, aim.z).angle_to(to) > half_arc:
			continue
		if thing.strike(heavy, Breakable.CAUSE_HIT):
			broken += 1
	# The hazards break as covers do (rules §2а): heavy blows only.
	if heavy and node != null and node.is_inside_tree():
		for target in EnvTargets.targets(node.get_tree().root):
			if not target.is_breakable():
				continue
			var to := Vector3(target.global_position.x - origin.x, 0.0, target.global_position.z - origin.z)
			if to.length() > reach + EnvTarget.REACH:
				continue
			if to.length() > 0.05 and Vector3(aim.x, 0.0, aim.z).angle_to(to) > half_arc:
				continue
			if target.strike(true, Breakable.CAUSE_HIT, cover_hits()):
				broken += 1
	return broken


## Breaks every unbroken thing of `classes` whose footprint comes within
## `radius` of `point` (a thrown body, the brute's charge). The things broken.
static func break_near(node: Node, point: Vector3, radius: float, classes: Array[StringName], cause: StringName) -> Array[Breakable]:
	return _break_among(of(node), point, radius, classes, cause)


## break_near among `things`.
static func _break_among(things: Array[Breakable], point: Vector3, radius: float, classes: Array[StringName], cause: StringName) -> Array[Breakable]:
	var out: Array[Breakable] = []
	for thing: Breakable in things:
		if thing.is_broken() or not classes.has(thing.break_class) or not thing.near(point, radius):
			continue
		thing.break_now(cause)
		out.append(thing)
	return out


## The brute's charge at `point` (rules §2а.4): the covers and the small things
## within `radius` break, the hazards (EnvTarget) go off. The things broken.
static func charge_through(node: Node, point: Vector3, radius: float) -> Array[Breakable]:
	var classes: Array[StringName] = [Breakable.SMALL, Breakable.COVER]
	var out := break_near(node, point, radius, classes, Breakable.CAUSE_CHARGE)
	if node != null and node.is_inside_tree():
		for target in EnvTargets.targets(node.get_tree().root):
			if target.is_breakable() and Vector2(target.global_position.x - point.x, target.global_position.z - point.z).length() <= radius + EnvTarget.REACH:
				target.go_off(Breakable.CAUSE_CHARGE)
	return out


## A body thrown or knocked into `collider` (rules §2а.3, §2а.6): a thing that
## breaks breaks, by `cause`. Its class - &"cover": the flight (or the push) ends
## on it; &"small": it goes on - or &"" for anything else (a wall, a column).
static func throw_ends_at(node: Node, collider: Object, cause: StringName) -> StringName:
	var thing := of_body(node, collider)
	if thing == null:
		return &""
	thing.break_now(cause)
	return thing.break_class


## A module of the drum at `centre` (rules §2а): the small things within `radius` break, and the soft
## furniture whole.
static func module_blast(node: Node, centre: Vector3, radius: float) -> Array[Breakable]:
	var small: Array[StringName] = [Breakable.SMALL]
	var out := break_near(node, centre, radius, small, Breakable.CAUSE_MODULE)
	for thing in of(node):
		if thing.soft and not thing.is_broken() and thing.near(centre, radius):
			thing.break_now(Breakable.CAUSE_MODULE)
			out.append(thing)
	return out


## Blows a soft thing of `footprint` takes (a big one more).
static func office_hits(footprint: Rect2) -> int:
	var key := &"break/office_hits_big" if footprint.get_area() >= OFFICE_BIG else &"break/office_hits"
	return maxi(roundi(tuned(key)), 1)


## What a heavy blow counts for on a soft thing.
## Heavy blows a cover takes - a hazard too (rules §2а).
static func cover_hits() -> int:
	return maxi(roundi(tuned(&"break/cover_hits")), 1)


static func office_heavy() -> int:
	return maxi(roundi(tuned(&"break/office_heavy")), 1)


## The unbroken thing whose obstacle's body is `body`; null for anything else.
static func of_body(node: Node, body: Object) -> Breakable:
	if body is not Node:
		return null
	var name := String((body as Node).name)
	if not name.begins_with("Obstacle"):
		return null
	for thing in of(node):
		if thing.index >= 0 and not thing.is_broken() and name == "Obstacle%d" % thing.index:
			return thing
	return null


## The bodies of the unbroken obstacles that break, to look past (the brute's charge path).
static func bodies(node: Node) -> Array[RID]:
	var out: Array[RID] = []
	for thing in of(node):
		if thing.index < 0 or thing.is_broken() or not is_instance_valid(thing.arena):
			continue
		var geometry := thing.arena.get_node_or_null(^"Geometry")
		var body := geometry.get_node_or_null(NodePath("Obstacle%d" % thing.index)) as CollisionObject3D if geometry != null else null
		if body != null:
			out.append(body.get_rid())
	return out


## Pieces of debris flying or lying now.
static func debris_count(node: Node) -> int:
	return node.get_tree().get_nodes_in_group(DEBRIS_GROUP).size() if node != null and node.is_inside_tree() else 0


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = COLOR_DEBRIS
	_material.roughness = 0.9
	_chip_material = StandardMaterial3D.new()
	_chip_material.albedo_color = COLOR_CHIP
	_chip_material.roughness = 0.9
	_rng.seed = 2146
	Events.player_hit.connect(_on_player_hit)


func _lay() -> void:
	var layout := arena.layout
	# RoomLook puts the look of the room under its geometry: Geometry/Look/Obstacle%d.
	var look := arena.get_node_or_null(NodePath("Geometry/" + RoomKit.LOOK_NAME))
	if layout != null:
		# The institution's furniture takes any blow (its covers soft).
		var soft := OfficeRooms.furniture_breaks(layout)
		for index: int in layout.obstacles.size():
			var kind := layout.obstacle_break(index)
			if kind != Breakable.SMALL and kind != Breakable.COVER or layout.is_broken(index):
				continue
			var holder := look.get_node_or_null(NodePath("Obstacle%d" % index)) as Node3D if look != null else null
			var thing := Breakable.new().setup(kind, index, layout.obstacles[index], holder, arena, cover_hits())
			if soft and kind == Breakable.COVER:
				thing.soften(office_hits(layout.obstacles[index]), office_heavy())
			_adopt(thing)
	for item in arena.find_children("*", "", true, false):
		if not item.is_in_group(Groups.BREAKABLE) or item is not Node3D:
			continue
		# A cover of a kit is its obstacle's (RoomLayout.obstacle_breaks): its own
		# body; on its own a thing of a kit is small.
		var kind := StringName(str(item.get_meta(&"break_class", Breakable.SMALL)))
		if kind != Breakable.SMALL:
			continue
		var box := _flat_box(item as Node3D)
		if box.has_area():
			_adopt(Breakable.new().setup(kind, -1, box, item as Node3D, arena, cover_hits()))


## The box of every mesh under `node`, flat, in the world.
static func _flat_box(node: Node3D) -> Rect2:
	var box := Rect2()
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for found: Node in meshes:
		var mesh := found as MeshInstance3D
		if mesh.mesh == null:
			continue
		var aabb := mesh.global_transform * mesh.get_aabb()
		var flat := Rect2(aabb.position.x, aabb.position.z, aabb.size.x, aabb.size.z)
		box = flat if first else box.merge(flat)
		first = false
	return box


## `thing` under it, its chips and its breaking heard.
func _adopt(thing: Breakable) -> void:
	thing.chipped.connect(_throw_chips)
	thing.fell_apart.connect(_on_fell_apart)
	add_child(thing)


func _on_fell_apart(thing: Breakable, at: Vector3, size: Vector2, pieces: int) -> void:
	_throw_debris(at, size, pieces)
	_settle_inside(thing)


## The small things that stood on (inside the look of) a thing that broke break with it.
func _settle_inside(broken: Breakable) -> void:
	if not is_instance_valid(broken.look):
		return
	for thing in of(self):
		if thing != broken and is_instance_valid(thing.look) and broken.look.is_ancestor_of(thing.look):
			thing.settle()


## A blow that did not break a soft thing yet: a few chips off it at `at`.
func _throw_chips(at: Vector3, size: Vector2) -> void:
	for i in _rng.randi_range(3, 5):
		var side := _rng.randf_range(CHIP_SIZE.x, CHIP_SIZE.y)
		var chip_box := BoxMesh.new()
		chip_box.size = Vector3(side, side * 0.5, side * _rng.randf_range(0.8, 2.0))
		var chip := MeshInstance3D.new()
		chip.name = "Chip"
		chip.mesh = chip_box
		chip.material_override = _chip_material
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.add_to_group(CHIPS_GROUP)
		add_child(chip)
		var angle := _rng.randf_range(0.0, TAU)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		chip.global_position = at + Vector3(out.x * minf(size.x, 1.0) * 0.25, _rng.randf_range(0.4, 0.9), out.z * minf(size.y, 1.0) * 0.25)
		_pieces.append({
			"node": chip,
			"velocity": out * _rng.randf_range(PIECE_SPEED.x, PIECE_SPEED.y) + Vector3.UP * _rng.randf_range(PIECE_UP.x, PIECE_UP.y),
			"spin": Vector3(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-14.0, 14.0), _rng.randf_range(-14.0, 14.0)),
			"age": 0.0,
			"rest": chip_box.size.y * 0.5,
			"life": _rng.randf_range(CHIP_SEC.x, CHIP_SEC.y),
		})


## An enemy's blow on the hero lands on the soft furniture by him too (he is thrown against it): one
## blow each within OFFICE_SLAM_REACH.
func _on_player_hit(_hit: HitInfo) -> void:
	_find_player_now()
	if not is_instance_valid(_player):
		return
	for thing in of(self):
		if thing.soft and not thing.is_broken() and thing.near(_player.global_position, OFFICE_SLAM_REACH):
			thing.strike(false, Breakable.CAUSE_KNOCK)


## `count` pieces of debris out of a thing at `at` (flat) of `size` (flat).
func _throw_debris(at: Vector3, size: Vector2, count: int) -> void:
	for i: int in count:
		var side := _rng.randf_range(PIECE_SIZE.x, PIECE_SIZE.y)
		var box := BoxMesh.new()
		box.size = Vector3(side, side * _rng.randf_range(0.3, 0.8), side * _rng.randf_range(0.5, 1.6))
		var piece := MeshInstance3D.new()
		piece.name = "Debris"
		piece.mesh = box
		piece.material_override = _material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_to_group(DEBRIS_GROUP)
		add_child(piece)
		var angle := _rng.randf_range(0.0, TAU)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		piece.global_position = at + Vector3(out.x * size.x * 0.3, _rng.randf_range(0.3, 0.8), out.z * size.y * 0.3)
		_pieces.append({
			"node": piece,
			"velocity": out * _rng.randf_range(PIECE_SPEED.x, PIECE_SPEED.y) + Vector3.UP * _rng.randf_range(PIECE_UP.x, PIECE_UP.y),
			"spin": Vector3(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-9.0, 9.0), _rng.randf_range(-9.0, 9.0)),
			"age": 0.0,
			"rest": box.size.y * 0.5,
		})
	for i in _rng.randi_range(CHIPS.x, CHIPS.y):
		var side := _rng.randf_range(CHIP_SIZE.x, CHIP_SIZE.y)
		var chip_box := BoxMesh.new()
		chip_box.size = Vector3(side, side * 0.5, side * _rng.randf_range(0.8, 2.0))
		var chip := MeshInstance3D.new()
		chip.name = "Chip"
		chip.mesh = chip_box
		chip.material_override = _chip_material
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.add_to_group(CHIPS_GROUP)
		add_child(chip)
		var angle := _rng.randf_range(0.0, TAU)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		chip.global_position = at + Vector3(out.x * size.x * 0.25, _rng.randf_range(0.3, 0.7), out.z * size.y * 0.25)
		_pieces.append({
			"node": chip,
			"velocity": out * _rng.randf_range(PIECE_SPEED.x, PIECE_SPEED.y * 1.4) + Vector3.UP * _rng.randf_range(PIECE_UP.x, PIECE_UP.y),
			"spin": Vector3(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-14.0, 14.0), _rng.randf_range(-14.0, 14.0)),
			"age": 0.0,
			"rest": chip_box.size.y * 0.5,
			"life": _rng.randf_range(CHIP_SEC.x, CHIP_SEC.y),
		})
	var most := maxi(roundi(tuned(&"break/debris_max")), 0)
	var debris := _pieces.filter(func(piece: Dictionary) -> bool: return not piece.has("life"))
	while debris.size() > most:
		var oldest: Dictionary = debris.pop_front()
		_pieces.erase(oldest)
		(oldest["node"] as Node).queue_free()
		(oldest["node"] as Node).remove_from_group(DEBRIS_GROUP)


func _process(delta: float) -> void:
	var debris_life := maxf(tuned(&"break/debris_sec"), 0.0)
	var kept: Array[Dictionary] = []
	for piece: Dictionary in _pieces:
		var node := piece["node"] as MeshInstance3D
		if not is_instance_valid(node):
			continue
		var life: float = piece.get("life", debris_life)
		var age: float = piece["age"] + delta
		piece["age"] = age
		if age >= life:
			node.remove_from_group(DEBRIS_GROUP)
			node.remove_from_group(CHIPS_GROUP)
			node.queue_free()
			continue
		var velocity: Vector3 = piece["velocity"]
		var rest: float = piece["rest"]
		if node.global_position.y > rest or velocity.y > 0.0:
			velocity.y -= GRAVITY * delta
			node.global_position += velocity * delta
			node.rotation += (piece["spin"] as Vector3) * delta
			if node.global_position.y <= rest:
				node.global_position.y = rest
				velocity = Vector3.ZERO
			piece["velocity"] = velocity
		node.scale = Vector3.ONE * clampf((life - age) / FADE_SEC, 0.0, 1.0)
		kept.append(piece)
	_pieces = kept


func _find_player_now() -> void:
	if is_instance_valid(_player) or not is_inside_tree():
		return
	var found: Array[Node] = get_tree().root.find_children("*", "Player", true, false)
	_player = found[0] as Hero if not found.is_empty() else null


func _physics_process(delta: float) -> void:
	# The hero's dash breaks the small things he runs through (rules §2а).
	if not is_instance_valid(_player):
		_find_left -= delta
		if _find_left > 0.0:
			return
		_find_left = FIND_PLAYER_SEC
		_find_player_now()
		if _player == null:
			return
	if _player.is_dashing():
		var small: Array[StringName] = [Breakable.SMALL]
		if _things == null:
			_things = GroupList.new(get_tree(), Breakable.GROUP)
		_break_among(_standing(_things.nodes()), _player.global_position, DASH_REACH, small, Breakable.CAUSE_DASH)
