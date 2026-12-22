## Task 48.9 (the author, 11 Dec: the ring alone read as an attack's red floor - «тонкий круг и
## плюсики поплотнее», «что-то среднее»; his pick «92 плюсика»): the aura's pluses, a child of its
## thin ring (AuraLook.ring_of) - seen and hidden with it.
## - Thin red pluses near the floor inside the ring: DENSITY a square metre (92 in the healer's
##   5 m), spread even - random, none nearer another than APART of their mean spacing (0.65 m in
##   the healer's); each floats up RISE_M (below the knee) over LIFE s, coming and melting, all out
##   of step. A huge aura (the fused's 13.5 m) as dense, MOST of them at most (the frame's cost).
## - On the room's floor alone (cut): a plus over the shaft, a hatch, a drop or past the walls is
##   not drawn; cut again as its owner moves STEP_M.
## - An elite's denser (ELITE_DENSITY) and brighter (its arms thicker, fully opaque).
## - Its owner's death blows them out (AuraLook.burst: blown(), BLOW_M off in BURST_SEC, fading) -
##   those whose way out stays on the floor.
## The danger's red (Palette.DANGER); a thin plus, never on white (a red cross on white is a
## protected emblem). By TIME in the shader: they move on a paused tree, as the ring's pulse.
extends MultiMeshInstance3D

const SELF := preload("res://art/aura_pluses.gd")
const NAME := "AuraPluses"
const DENSITY := 92.0 / (PI * 25.0)
const ELITE_DENSITY := 1.5
## Task 48.9's measure (.logs/game-developer-3/t489/cost489.gd, a room of tier 1 at 1600 x 900,
## RTX 4070 laptop): the fused's 671 +0.25 ms of the GPU a frame, twice as many +0.35; MOST holds
## a still larger aura's (a knob made bigger) near the fused's.
const MOST := 700
const APART := 0.7
## Its points kept this far inside the ring.
const EDGE_M := 0.3
const RISE_M := 0.25
const LIFE := 3.0
## A plus's half size (m) and its arms' half width (of that), its strength: a healer's, an elite's.
const SIZE_M := 0.2
const ARM := Vector2(0.17, 0.24)
const STRENGTH := Vector2(0.95, 1.0)
## Its death: how far out they are blown (m).
const BLOW_M := 2.5
## Cut again after its owner moved STEP_M (m); a plus nearer than MARGIN_M to a wall or a hole is
## out (more than the step: none over a hole between two cuts).
const STEP_M := 0.2
const MARGIN_M := 0.25
## The spread's own random (never the game's): its patterns the same in every run.
const SEED := 4809

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.95, 0.13, 0.1, 1.0);
uniform float radius_m = 5.0;
uniform float rise_m = 0.25;
uniform float life = 3.0;
uniform float size_m = 0.2;
uniform float arm = 0.17;
uniform float strength = 0.95;
// Its owner's death: 0 the aura's, then 0..1 blown out blow_m and fading.
uniform float burst = 0.0;
uniform float blow_m = 2.5;
varying vec2 quad;
varying float shown;
float plus_of(vec2 p, float half_arm, float reach) {
	vec2 a = abs(p);
	float fw = max(fwidth(p.x), fwidth(p.y)) * 1.2;
	float h = (1.0 - smoothstep(half_arm - fw, half_arm + fw, a.y)) * (1.0 - smoothstep(reach - fw, reach + fw, a.x));
	float v = (1.0 - smoothstep(half_arm - fw, half_arm + fw, a.x)) * (1.0 - smoothstep(reach - fw, reach + fw, a.y));
	return max(h, v);
}
void vertex() {
	// Its custom: its place round its owner (x, z of radius_m), its phase, on the floor (1) or not.
	vec4 custom = INSTANCE_CUSTOM;
	float t = fract(TIME / life + custom.b);
	vec2 offset = custom.rg * radius_m;
	vec2 away = length(offset) > 0.001 ? normalize(offset) : vec2(0.0, 1.0);
	offset += away * blow_m * (1.0 - (1.0 - burst) * (1.0 - burst));
	vec3 centre = MODEL_MATRIX[3].xyz + vec3(offset.x, 0.05 + t * rise_m, offset.y);
	float size = size_m * step(0.5, custom.a);
	vec3 world = centre + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	quad = VERTEX.xy;
	float melt = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.5, 1.0, t));
	shown = burst > 0.0 ? 1.0 - burst : melt;
}
void fragment() {
	ALBEDO = color.rgb;
	ALPHA = plus_of(quad, arm, 0.95) * shown * strength;
}
"""

## The spreads made (by "count:radius"): x, z (m) and the phase of each.
static var _patterns: Dictionary[String, PackedVector3Array] = {}
static var _shader: Shader

## Its points round its owner (m, turned its own way), their phases, on the floor (1) or not - kept
## here and written to the multimesh (never read back from the renderer), the room it is cut to.
var _offsets: PackedVector2Array = PackedVector2Array()
var _phases: PackedFloat32Array = PackedFloat32Array()
var _shown: PackedByteArray = PackedByteArray()
var _radius: float = 0.0
var _layout: RoomLayout
var _origin: Vector3 = Vector3.ZERO
var _cut_at: Vector2 = Vector2.INF


## How many pluses an aura of `radius` (m) has: DENSITY (an elite's ELITE_DENSITY more), MOST at most.
static func count_for(radius: float, elite: bool) -> int:
	return mini(roundi(DENSITY * (ELITE_DENSITY if elite else 1.0) * PI * radius * radius), MOST)


## Its pluses for an aura of `radius`, an elite's or not, its pattern turned `turn` (rad).
func setup(radius: float, elite: bool, turn: float) -> void:
	name = NAME
	_radius = radius
	var points := pattern(count_for(radius, elite), radius)
	_offsets.resize(points.size())
	_phases.resize(points.size())
	_shown.resize(points.size())
	_shown.fill(1)
	for index in points.size():
		_offsets[index] = Vector2(points[index].x, points[index].y).rotated(turn)
		_phases[index] = points[index].z
	_fill()
	material_override = material(radius, elite)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := radius + BLOW_M + SIZE_M
	custom_aabb = AABB(Vector3(-reach, -1.0, -reach), Vector3(reach * 2.0, 3.0, reach * 2.0))


## Its multimesh made from its points (a quad each, written from what it keeps).
func _fill() -> void:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh.mesh = quad
	mesh.instance_count = _offsets.size()
	multimesh = mesh
	for index in _offsets.size():
		mesh.set_instance_transform(index, Transform3D.IDENTITY)
		_write(index)


## The pluses' material for an aura of `radius`, an elite's or not (the shader everyone's).
static func material(radius: float, elite: bool) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var made := ShaderMaterial.new()
	made.shader = _shader
	made.set_shader_parameter(&"color", Palette.DANGER)
	made.set_shader_parameter(&"radius_m", radius)
	made.set_shader_parameter(&"rise_m", RISE_M)
	made.set_shader_parameter(&"life", LIFE)
	made.set_shader_parameter(&"size_m", SIZE_M)
	made.set_shader_parameter(&"arm", ARM.y if elite else ARM.x)
	made.set_shader_parameter(&"strength", STRENGTH.y if elite else STRENGTH.x)
	made.set_shader_parameter(&"blow_m", BLOW_M)
	return made


## A spread of `count` points in a disc of `radius` (m): random, none nearer another than APART
## of their mean spacing (a grid of cells keeps the check near); x, z and a phase. Made once.
static func pattern(count: int, radius: float) -> PackedVector3Array:
	var key := "%d:%.2f" % [count, radius]
	if _patterns.has(key):
		return _patterns[key]
	var apart := APART * sqrt(PI * radius * radius / maxf(float(count), 1.0))
	var cell := apart / sqrt(2.0)
	var grid: Dictionary[Vector2i, Vector2] = {}
	var points := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var reach := maxf(radius - EDGE_M, 0.1)
	var tries := 0
	while points.size() < count and tries < count * 40:
		tries += 1
		var angle := rng.randf() * TAU
		var at := Vector2(cos(angle), sin(angle)) * sqrt(rng.randf()) * reach
		var home := Vector2i(floori(at.x / cell), floori(at.y / cell))
		if _crowded(grid, home, at, apart):
			continue
		grid[home] = at
		points.append(Vector3(at.x, at.y, rng.randf()))
	_patterns[key] = points
	return points


static func _crowded(grid: Dictionary[Vector2i, Vector2], home: Vector2i, at: Vector2, apart: float) -> bool:
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var near := home + Vector2i(dx, dy)
			if grid.has(near) and grid[near].distance_to(at) < apart:
				return true
	return false


## Cut to `layout`'s floor (the room at `origin`), now and as its owner moves.
func cut(layout: RoomLayout, origin: Vector3) -> void:
	_layout = layout
	_origin = origin
	_cut_at = Vector2.INF
	_recut()


func _process(_delta: float) -> void:
	if _layout != null and is_visible_in_tree():
		_recut()


## Each plus on the floor or not (its custom's alpha), where its owner stands now.
func _recut() -> void:
	var at := Vector2(global_position.x, global_position.z)
	if multimesh == null or at.distance_to(_cut_at) < STEP_M:
		return
	_cut_at = at
	var shift := Vector2(_origin.x, _origin.z)
	for index in _offsets.size():
		var shown := 1 if on_floor(at + _offsets[index] - shift, _layout) else 0
		if shown != _shown[index]:
			_shown[index] = shown
			_write(index)


## Plus `index`'s custom: its place (of the radius), its phase, on the floor or not.
func _write(index: int) -> void:
	var at := _offsets[index] / _radius
	multimesh.set_instance_custom_data(index, Color(at.x, at.y, _phases[index], float(_shown[index])))


## Where its pluses are now (x, z): those drawn (on the floor), or those not.
func points(drawn: bool = true) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var at := Vector2(global_position.x, global_position.z)
	for index in _offsets.size():
		if (_shown[index] == 1) == drawn:
			out.append(at + _offsets[index])
	return out


## True when `point` (the room's x, z) is on `layout`'s floor: MARGIN_M inside its walls, off its
## shaft, hatches and drops by as much.
static func on_floor(point: Vector2, layout: RoomLayout) -> bool:
	if not layout.bounds().grow(-MARGIN_M).has_point(point):
		return false
	if layout.has_shaft() and layout.shaft.grow(MARGIN_M).has_point(point):
		return false
	for hole: Rect2 in layout.hatches + layout.drops:
		if hole.grow(MARGIN_M).has_point(point):
			return false
	return true


## Its pluses blown out at its owner's death (AuraLook.burst drives their burst 0..1): a copy with
## its look, of those drawn now whose way out (BLOW_M) stays on the room's floor - none flies over a
## pit or past a wall.
func blown() -> MultiMeshInstance3D:
	var copy: SELF = (get_script() as GDScript).new()
	copy.name = NAME
	var shown := _shown.duplicate()
	if _layout != null:
		var at := Vector2(global_position.x, global_position.z) - Vector2(_origin.x, _origin.z)
		for index in _offsets.size():
			var start := at + _offsets[index]
			var way := _offsets[index].normalized() * BLOW_M
			if shown[index] == 1 and not (on_floor(start + way * 0.5, _layout) and on_floor(start + way, _layout)):
				shown[index] = 0
	copy.fill_as(_radius, _offsets, _phases, shown)
	var made := (material_override as ShaderMaterial).duplicate() as ShaderMaterial
	made.set_shader_parameter(&"burst", 0.001)
	copy.material_override = made
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.custom_aabb = custom_aabb
	return copy


## The copy blown() makes drawn as its source was: `radius`, its points' `offsets`, `phases` and `shown`.
func fill_as(radius: float, offsets: PackedVector2Array, phases: PackedFloat32Array, shown: PackedByteArray) -> void:
	_radius = radius
	_offsets = offsets.duplicate()
	_phases = phases.duplicate()
	_shown = shown
	_fill()
