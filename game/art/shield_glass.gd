## An enemy's shield to the eye (an elite's, rules §8в.14, EliteShield; the concierge's dome, §7а.4): a bent pane of
## armoured glass, clear, its edge thick and light, on a dark steel rail over the floor. A blow it held runs a ring over
## the pane; broken it cracks and falls in shards (shield_wreck.gd). No crack from the fists: the shield has no health,
## they never wear it down. White and steel, no signal colour. It stands round -Z of its parent (the way Enemy.face turns
## the body), or closed over it as a dome. No class_name: preload("res://art/shield_glass.gd").
extends Node3D

const WRECK := preload("res://art/shield_wreck.gd")
const WARMING := preload("res://core/warming.gd")
const GLASS := preload("res://art/shield_glass.tres")
const EDGE := preload("res://art/shield_edge.tres")
const RAIL := preload("res://art/shield_rail.tres")
## The dome's: thinner, for all of a body is behind it, its light edge its own outline to the eye.
const DOME_GLASS := preload("res://art/shield_dome.tres")
## The pane's foot and its height, m; to the chest: one as tall as the body hides it whole from the camera above.
const LOW := 0.22
const TALL := 1.08
const SEGMENTS := 24
## The dome: straight up to DOME_WALL, then round to its top, a little over a boss's head, m.
const DOME_WALL := 0.9
const DOME_TALL := 2.7
const DOME_ROWS := 8
const DOME_SEGMENTS := 48
## An open pane never comes back to where it began.
const OPEN := 1000.0
## The edge: its top bar's and side posts' width on the pane and depth across it, m; the rail's.
const EDGE_WIDE := 0.05
const EDGE_DEEP := 0.09
const RAIL_TALL := 0.1
const RAIL_DEEP := 0.1
## The rail's steel by the side it shows: up, out, in and down.
const STEEL_UP := Color(0.32, 0.34, 0.38)
const STEEL_OUT := Color(0.21, 0.224, 0.25)
const STEEL_IN := Color(0.115, 0.122, 0.137)
## How far up the pane a ring starts; seconds till it is gone (the shader's).
const RING_UP := 0.62
const RING_SEC := 0.35
## It rises out of its rail as long.
const RISE_SEC := 0.35
## The shards: so many along the pane, so many up it.
const SHARDS_ALONG := 9
const SHARDS_UP := 4
const DOME_SHARDS := Vector2i(16, 6)
## warm(): this deep under the hero, this big.
const WARM_DEPTH := 4.0
const WARM_SIZE := Vector2(0.9, PI / 3.0)


## What one size of it is drawn with; the dome has no edge of its own.
class Meshes:
	var pane: ArrayMesh
	var edge: ArrayMesh
	var rail: ArrayMesh


## The meshes by the pane's radius and half its arc, a cache: an elite comes mid-fight.
static var _mesh_cache: Dictionary[Vector2, Meshes] = {}

var _radius: float
var _half: float
## What rises on the rail as it stands again: the pane and its edge, their origin at the pane's foot.
var _sheet: Node3D
var _pane: MeshInstance3D
var _edge: MeshInstance3D
var _rail: MeshInstance3D
var _ring_sec: float = RING_SEC


## A pane `radius` m from its parent's middle, `half` radians to each side (PI: the dome).
func _init(radius: float, half: float) -> void:
	name = "Glass"
	_radius = radius
	_half = half
	var size := Vector2(radius, half)
	if not _mesh_cache.has(size):
		var made := Meshes.new()
		made.pane = _pane_mesh()
		made.edge = null if _is_dome() else _edge_mesh()
		made.rail = _rail_mesh()
		_mesh_cache[size] = made
	var meshes := _mesh_cache[size]
	_sheet = Node3D.new()
	_sheet.name = "Sheet"
	_sheet.position.y = LOW
	add_child(_sheet)
	_pane = _part("Pane", meshes.pane, DOME_GLASS if _is_dome() else GLASS, _sheet)
	_edge = _part("Edge", meshes.edge, EDGE, _sheet)
	_rail = _part("Rail", meshes.rail, RAIL, self)
	set_process(false)


static func _part(part_name: String, mesh: ArrayMesh, material: Material, under: Node3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(part)
	return part


## A blow from `side` (the world's) held: a ring runs from where it struck.
func ring(side: Vector3) -> void:
	var own := global_basis.inverse() * side
	var angle := clampf(atan2(own.x, -own.z), -_half, _half)
	_pane.set_instance_shader_parameter(&"hit_at", Vector2((angle + _half) * _radius, TALL * RING_UP))
	_ring_sec = 0.0
	_show_ring()
	set_process(true)


func is_ringing() -> bool:
	return _ring_sec < RING_SEC


func _show_ring() -> void:
	_pane.set_instance_shader_parameter(&"hit_t", _ring_sec)


func _process(delta: float) -> void:
	_ring_sec += delta
	_show_ring()
	if not is_ringing():
		set_process(false)


## Broken: the glass is the room's now, in shards (with no room, under `holder`).
func shatter(holder: Node) -> void:
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var wreck := WRECK.new()
	(arena.room_node() if arena != null else holder).add_child(wreck)
	var spots: Array[Transform3D] = []
	var many := DOME_SHARDS if _is_dome() else Vector2i(SHARDS_ALONG, SHARDS_UP)
	var form := _form()
	for i in many.x:
		var angle := lerpf(-_half, _half, (i + 0.5) / many.x)
		for j in many.y:
			var row := (j + 0.5) / many.y * (form.size() - 1)
			var at := _on_pane(angle, form[int(row)].lerp(form[int(row) + 1], fmod(row, 1.0)))
			spots.append(_sheet.global_transform * Transform3D(Basis(Vector3.UP, -angle), at))
	wreck.burst([_pane, _edge, _rail], spots, minf(global_position.y, 0.0), arena)
	visible = false


## It stands `share` of its height out of the rail (1: whole; 0: gone, unbroken).
func rise(share: float) -> void:
	if share <= 0.0:
		visible = false
		return
	_sheet.scale.y = maxf(ease(share, 0.4), 0.01)
	if visible:
		return
	visible = true
	_ring_sec = RING_SEC
	_show_ring()
	set_process(false)
	# From the rail, not drawn on its way down from its whole height.
	reset_physics_interpolation()


## The glass and its shards drawn once a game under the floor at `at`, so a fight compiles none of it (engineering §11.1).
static func warm(parent: Node, at: Vector3) -> void:
	if not _mesh_cache.is_empty() or not WARMING.has_use():
		return
	var glass := new(WARM_SIZE.x, WARM_SIZE.y)
	parent.add_child(glass)
	glass.global_position = at + Vector3.DOWN * WARM_DEPTH
	# Its wreck draws all of it: the pane, the edge and the rail cracked, then the shards.
	glass.shatter(parent)
	glass.queue_free()


static func _way(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, -cos(angle))


## Closed all round and over the head.
func _is_dome() -> bool:
	return _half >= PI


## The pane from its foot up: its share of the radius, its height, m.
func _form() -> Array[Vector2]:
	if not _is_dome():
		return [Vector2(1.0, 0.0), Vector2(1.0, TALL)]
	var form: Array[Vector2] = [Vector2(1.0, 0.0)]
	for k in DOME_ROWS + 1:
		var turn := PI * 0.5 * k / DOME_ROWS
		form.append(Vector2(cos(turn), DOME_WALL + (DOME_TALL - DOME_WALL) * sin(turn)))
	return form


func _on_pane(angle: float, point: Vector2) -> Vector3:
	return _way(angle) * point.x * _radius + Vector3.UP * point.y


## The pane, its foot at 0: UV in metres, round it at its foot and up along it; UV2.x: the way round it back to where it
## began (shield_glass.gdshader).
func _pane_mesh() -> ArrayMesh:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	var form := _form()
	var pieces := DOME_SEGMENTS if _is_dome() else SEGMENTS
	maker.set_uv2(Vector2(TAU * _radius if _is_dome() else OPEN, 0.0))
	var up := 0.0
	for k in form.size():
		var before := form[maxi(k - 1, 0)]
		var after := form[mini(k + 1, form.size() - 1)]
		up += Vector2((form[k].x - before.x) * _radius, form[k].y - before.y).length()
		var slope := Vector2(after.y - before.y, (before.x - after.x) * _radius).normalized()
		for i in pieces + 1:
			var share := float(i) / pieces
			var angle := lerpf(-_half, _half, share)
			maker.set_normal(_way(angle) * slope.x + Vector3.UP * slope.y)
			maker.set_uv(Vector2(share * _half * 2.0 * _radius, up))
			maker.add_vertex(_on_pane(angle, form[k]))
	for k in form.size() - 1:
		for i in pieces:
			var low := k * (pieces + 1) + i
			var high := low + pieces + 1
			for index: int in [low, high, low + 1, low + 1, high, high + 1]:
				maker.add_index(index)
	return maker.commit()


## The light edge: the bar along the top and a post at each side.
func _edge_mesh() -> ArrayMesh:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bar(maker, Vector2(-_half, _half), Vector2(TALL, TALL + EDGE_WIDE), EDGE_DEEP, SEGMENTS)
	var post := EDGE_WIDE * 0.5 / _radius
	for side: float in [-_half, _half]:
		_bar(maker, Vector2(side - post, side + post), Vector2(0.0, TALL), EDGE_DEEP, 1)
	return maker.commit()


## The dark rail under the pane, at its own height.
func _rail_mesh() -> ArrayMesh:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bar(maker, Vector2(-_half, _half), Vector2(LOW - RAIL_TALL, LOW), RAIL_DEEP, DOME_SEGMENTS if _is_dome() else SEGMENTS)
	return maker.commit()


## A bar of a rectangular section along the arc: its angles, its foot and top, its depth across the pane; its faces flat
## and coloured by the side they show.
func _bar(maker: SurfaceTool, angles: Vector2, heights: Vector2, deep: float, pieces: int) -> void:
	var inner := _radius - deep * 0.5
	var outer := _radius + deep * 0.5
	var section: Array[Vector2] = [Vector2(inner, heights.x), Vector2(outer, heights.x), Vector2(outer, heights.y), Vector2(inner, heights.y)]
	var steel: Array[Color] = [STEEL_IN, STEEL_OUT, STEEL_UP, STEEL_IN]
	for i in pieces:
		var a := _way(lerpf(angles.x, angles.y, float(i) / pieces))
		var b := _way(lerpf(angles.x, angles.y, float(i + 1) / pieces))
		var out := (a + b).normalized()
		var normals: Array[Vector3] = [Vector3.DOWN, out, Vector3.UP, -out]
		for k in 4:
			var p := section[k]
			var q := section[(k + 1) % 4]
			_quad(maker, [a * p.x + Vector3.UP * p.y, a * q.x + Vector3.UP * q.y, b * q.x + Vector3.UP * q.y, b * p.x + Vector3.UP * p.y], normals[k], steel[k])
	for end: float in [angles.x, angles.y]:
		var way := _way(end)
		var aside := way.cross(Vector3.UP) * (1.0 if end == angles.y else -1.0)
		var corners: Array[Vector3] = []
		for p in section:
			corners.append(way * p.x + Vector3.UP * p.y)
		_quad(maker, corners, aside, STEEL_OUT)


static func _quad(maker: SurfaceTool, corners: Array[Vector3], normal: Vector3, paint: Color) -> void:
	# Godot's front face winds clockwise.
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		corners.reverse()
	for k: int in [0, 1, 2, 0, 2, 3]:
		maker.set_normal(normal)
		maker.set_color(paint)
		maker.add_vertex(corners[k])
