## Task 105.9 (task 103: the critic's 103б §5): «Колокол»'s dome seen, in the healer's language
## (AuraLook), no new colour:
## - the dome: a thin red contour, never filled (filled is a blow), its radius after the breath;
##   thicker and brighter squeezed (WIDTH, ALPHA);
## - its strength: the healer's red pluses inside (aura_pluses.gd), their pattern made for the
##   dome's peak and drawn at its radius now - squeezed, as many on a quarter of the floor: denser;
##   cut to the room's floor again as it moves STEP_M or its radius changes RADIUS_STEP;
## - «форте»: the band inside the edge at the peak, its outline and its fill growing in from
##   the edge over the warning; «пиано»: the small circle at the knot's feet as the brute's
##   circle (Telegraph.show_circle);
## - the last singer's death: the dome torn (AuraLook.burst).
## Not here yet (game-developer-3): the rim on those it heals (BellTrio.in_dome - CharacterVisual
## reads Enemy.in_aura alone), the singers' throats glowing in time with the breath.
## A node in the singers' room; BellTrio places it every physics frame.
extends Node3D

const NAME := "BellDome"
## The contour's width (m) and alpha at its peak and squeezed (103б §5: thicker and brighter).
const WIDTH := Vector2(AuraLook.RING_WIDTH, AuraLook.RING_WIDTH * 2.0)
const ALPHA := Vector2(0.45, 0.95)
## The pluses cut again once the radius has changed this much (m; the plan's risk 105.9).
const RADIUS_STEP := 0.25
## Blows (BellTrio's).
const FORTE := 1
const PIANO := 2

var ring: MeshInstance3D
var pluses: Pluses
var telegraph: Band
## The blow warned of now (BellTrio.singing()).
var warning: int = 0
var _radius: float = 0.0


## The healer's pluses (aura_pluses.gd) at a radius that breathes: their spread made for the
## dome's peak, drawn at reach() - and cut to the floor where they are drawn.
class Pluses:
	extends "res://art/aura_pluses.gd"

	var _scale: float = 1.0
	var _cut_scale: float = -1.0

	## Its pluses drawn at `radius` (m).
	func reach(radius: float) -> void:
		_scale = radius / maxf(_radius, 0.001)
		(material_override as ShaderMaterial).set_shader_parameter(&"radius_m", radius)

	func _recut() -> void:
		var at := Vector2(global_position.x, global_position.z)
		if multimesh == null or _layout == null:
			return
		if at.distance_to(_cut_at) < STEP_M and absf(_scale - _cut_scale) * _radius < RADIUS_STEP:
			return
		_cut_at = at
		_cut_scale = _scale
		var shift := Vector2(_origin.x, _origin.z)
		for index in _offsets.size():
			var shown := 1 if on_floor(at + _offsets[index] * _scale - shift, _layout) else 0
			if shown != _shown[index]:
				_shown[index] = shown
				_write(index)

	## Where its pluses are drawn now (x, z): those on the floor, or those not.
	func points(drawn: bool = true) -> Array[Vector2]:
		var out: Array[Vector2] = []
		var at := Vector2(global_position.x, global_position.z)
		for index in _offsets.size():
			if (_shown[index] == 1) == drawn:
				out.append(at + _offsets[index] * _scale)
		return out


## A Telegraph that draws a band round a centre too («форте»).
class Band:
	extends Telegraph

	## The band from `inner` to `outer` (m) round `centre`: its two edges, and its fill grown
	## from the outer edge in by `fill` (0..1).
	func show_band(centre: Vector3, inner: float, outer: float, fill: float) -> void:
		_shape.clear_surfaces()
		_strip(centre, outer, outer - ring_width, ALPHA_STRONG)
		_strip(centre, inner + ring_width, inner, ALPHA_STRONG)
		var grown := lerpf(outer, inner, clampf(fill, 0.0, 1.0))
		if outer - grown > 0.01:
			_strip(centre, outer, grown, fill_alpha())
		visible = true

	## The ring between radii `a` (outer) and `b` (inner); a piece leaving the room skipped.
	func _strip(centre: Vector3, a: float, b: float, alpha: float) -> void:
		var outer := circle_points(centre, maxf(a, 0.0))
		var inner := circle_points(centre, maxf(b, 0.0))
		var triangles := PackedVector3Array()
		for i in outer.size():
			var next := (i + 1) % outer.size()
			if not (_in_room(outer[i]) and _in_room(outer[next])):
				continue
			triangles.append_array([outer[i], outer[next], inner[next], outer[i], inner[next], inner[i]])
		if triangles.is_empty():
			return
		_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_shape.surface_set_color(Color(DANGER, alpha))
		for point in triangles:
			_vertex(point)
		_shape.surface_end()


## Its ring for a dome of `full` (m) at most, cut to `source`'s room (its floor, its holes).
func setup(full: float, source: Enemy) -> void:
	name = NAME
	_radius = full
	ring = AuraLook.ring_mesh(full)
	ring.name = AuraLook.RING_NAME
	add_child(ring)
	pluses = Pluses.new()
	pluses.setup(full, false, float(source.get_instance_id() % 6283) * 0.001)
	ring.add_child(pluses)
	telegraph = Band.new()
	telegraph.name = "Telegraph"
	if source.room_nav != null:
		telegraph.clip_rect = source.room_nav.bounds()
	add_child(telegraph)
	var room := source.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if room != null and room.layout != null:
		AuraLook.clip(ring, room.layout, room.global_position)


## The dome at `centre`, `radius` now, squeezed `squeeze` (0 its peak, 1 its least); the blow
## warned of `blow` (BellTrio's NONE, FORTE, PIANO) `fill` of the way, the peak `peak`, the
## band `band` wide, the small circle `piano_r`.
func place(centre: Vector3, radius: float, squeeze: float, blow: int, fill: float, peak: float, band: float, piano_r: float) -> void:
	visible = true
	global_position = Vector3(centre.x, 0.0, centre.z)
	_radius = radius
	var material := ring.material_override as ShaderMaterial
	material.set_shader_parameter(&"radius_m", radius)
	material.set_shader_parameter(&"width_m", lerpf(WIDTH.x, WIDTH.y, squeeze))
	var alpha := lerpf(ALPHA.x, ALPHA.y, squeeze)
	material.set_shader_parameter(&"alpha", Vector2(alpha, alpha))
	pluses.reach(radius)
	warning = blow
	match blow:
		FORTE:
			telegraph.show_band(global_position, peak - band, peak, fill)
		PIANO:
			telegraph.show_circle(global_position, piano_r, fill)
		_:
			telegraph.clear()


## Nobody sings: the dome not seen.
func quiet() -> void:
	visible = false
	warning = 0
	telegraph.clear()


## The last singer dead: the dome torn where it stood (`radius` m), gone.
func tear(radius: float) -> void:
	telegraph.clear()
	if visible and get_parent() != null:
		AuraLook.burst(get_parent(), global_position, radius, pluses)
	queue_free()


## The dome's radius now (m; the ring's).
func radius_now() -> float:
	return _radius
