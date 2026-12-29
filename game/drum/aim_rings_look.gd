## The rings among the marks on the floor (aim_shape.gd RING): a ring is drawn once for its size and then only moved
## and faded - a pool of fire keeps its rim for seconds, several at a time. No class_name:
## preload("res://drum/aim_rings_look.gd").
extends RefCounted

const PEN := preload("res://drum/aim_pen_look.gd")
## A mark's circle rim: wider than the live aim's edge (it is seen a moment, often far off).
const RING_EDGE := 0.11
## The radius of the target's mark without its `size`.
const POINT_RADIUS := 0.26
## Of two rings that cross the later one is over the other, by this in the order of drawing, m.
const OVER := 0.0001

## The node they stand under (at the world's origin) and their material.
var _under: Node3D
var _material: Material
## The rings standing, one a mark; the spare ones hidden.
var _nodes: Array[MeshInstance3D] = []
## A ring's look (_look_of) -> its mesh round the origin. Radii come of knobs and bodies: a handful.
var _meshes: Dictionary[Vector3, ImmediateMesh] = {}


func _init(under: Node3D, material: Material) -> void:
	_under = under
	_material = material


## `rings` (aim_shape.gd's RING marks) stand now, no other. They are one drawing to whatever else is seen through on the
## floor (an enemy's red zone, the fire): all over it or all under it, by the middle of them all.
func stand(rings: Array[Dictionary]) -> void:
	while _nodes.size() < rings.size():
		_nodes.append(_node())
	var around := _around(rings)
	for index in _nodes.size():
		var node := _nodes[index]
		node.visible = index < rings.size()
		if not node.visible:
			continue
		var ring := rings[index]
		node.mesh = _mesh_of(ring)
		node.position = ring["at"]
		node.custom_aabb = AABB(around.position - node.position, around.size)
		var alpha: float = ring.get("alpha", 1.0)
		node.transparency = 1.0 - alpha


## The box round `rings`, in the world.
func _around(rings: Array[Dictionary]) -> AABB:
	var out := AABB()
	for index in rings.size():
		var box := _mesh_of(rings[index]).get_aabb()
		box.position += rings[index]["at"] as Vector3
		out = box if index == 0 else out.merge(box)
	return out


func _node() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Ring"
	node.material_override = _material
	node.sorting_offset = OVER * _nodes.size()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_under.add_child(node, true)
	return node


## What of `ring` its mesh depends on: its radius, its point's (0: none), filled or not.
static func _look_of(ring: Dictionary) -> Vector3:
	var radius: float = ring.get("radius", 0.0)
	var pointed: bool = ring.get("point", false)
	var point: float = ring.get("size", POINT_RADIUS) if pointed else 0.0
	var filled: bool = ring.get("fill", true)
	return Vector3(radius, point, 1.0 if filled else 0.0)


func _mesh_of(ring: Dictionary) -> ImmediateMesh:
	var look := _look_of(ring)
	if not _meshes.has(look):
		_meshes[look] = _drawn(look.x, look.y, look.z > 0.0)
	return _meshes[look]


func _drawn(radius: float, point: float, filled: bool) -> ImmediateMesh:
	var pen := PEN.new()
	pen.begin()
	if radius > 0.0:
		if filled:
			pen.disc(Vector3.ZERO, radius, Color(ChamberFx.FLASH_WHITE, PEN.FILL_ALPHA))
		pen.ring(Vector3.ZERO, radius, Color(ChamberFx.FLASH_WHITE, PEN.LINE_ALPHA), RING_EDGE)
	if point > 0.0:
		pen.point(Vector3.ZERO, Color(Palette.HERO, PEN.LINE_ALPHA), point)
	pen.end()
	return pen.mesh
