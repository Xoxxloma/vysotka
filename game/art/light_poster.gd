## Rules §8е.6в (R-77, the author's choice): a lit poster - an early poster of
## the tier (props/posters/) as it is, in a light box: a steel frame, lit from
## behind; the red of the print kept muted under the light, as on paper. Round
## its edge a neon tube of cold white, alive: it flickers in bursts, now and then
## goes out for a second, one stretch of it dead. The box on brackets off the
## wall, tilted back to the camera. Its light a pool on the floor, blinking with
## the tube. At psychosis 40+ (and at the hero's glitch) a ripple of static runs
## over it, as over the screens (task 57; was violet). Built facing +Z, its back to the wall at z 0,
## its middle at its origin's height.
##
## Rules §8н.4 (task 19): the neon's flicker off (`light/flicker` 0, the
## settings' modifier) - its whole tube lit steady: no bursts, never out for a
## second, no dead stretch.
class_name LightPoster
extends Node3D

const POSTERS_DIR := "res://art/props/posters"
## Its picture's height; its width by the picture.
const HEIGHT := 1.5
const DEPTH := 0.12
const FRAME := 0.06
## Off the wall on its brackets, leaned back to the camera: far enough out for
## its top, leaned back, to clear the wall (half its height x sin of the lean,
## its depth and a margin).
const OUT := 0.5
const TILT_DEG := 22.0
## Its tube round the edge: its radius, how far outside the picture, its
## stretches (one of them dead).
const TUBE_RADIUS := 0.02
const TUBE_GAP := 0.05
const STRETCHES := 8
const BACKLIGHT := 1.05
const POOL_ENERGY := 9.0
const POOL_ANGLE := 58.0
## A ripple of static at 40+ every this many seconds (40+, 70+), this long; at the
## hero's glitch this long.
const RIPPLE_EVERY: Array[Vector2] = [Vector2.ZERO, Vector2(2.0, 5.0), Vector2(0.8, 2.2)]
const RIPPLE_SEC := 0.18
const HERO_GLITCH_SEC := 0.35
const STEEL := Color(0.14, 0.15, 0.15)
## A dead stretch: dark glass.
const DARK_GLASS := Color(0.05, 0.055, 0.065)

const STATIC := preload("res://art/static_look.gd")
const PICTURE_CODE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float backlight = 1.0;
uniform float glitch = 0.0;
uniform vec4 glitch_tint : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform float seed = 0.0;
float hash(float n) { return fract(sin(n + seed) * 43758.5453); }
""" + STATIC.GLSL + """
void fragment() {
	vec2 uv = UV;
	// A ripple of static: its lines torn aside.
	uv.x += (hash(floor(uv.y * 48.0) + floor(TIME * 30.0)) - 0.5) * 0.035 * glitch;
	vec3 print = texture(picture, uv).rgb;
	// The print's red stays muted under the light, as on paper: the stand's dull
	// brick the author passed (R-80: its value and saturation 0.56 at most).
	float red = clamp((print.r - max(print.g, print.b)) * 2.5, 0.0, 1.0);
	vec3 shine = print * (1.0 - 0.75 * red);
	float grey = dot(print, vec3(0.3, 0.55, 0.15));
	ALBEDO = print * 0.5;
	ROUGHNESS = 0.55;
	float grain = static_world(static_grain(FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y) / 2.0, TIME, 1.0), 1.0);
	EMISSION = mix(shine * backlight, glitch_tint.rgb * grain * (0.4 + 1.2 * grey), 0.75 * glitch);
}
"""

const TUBE_CODE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec4 colour : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform vec4 glass : source_color = vec4(0.05, 0.055, 0.065, 1.0);
uniform float lit = 1.0;
void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float core = pow(facing, 5.0);
	ALBEDO = mix(glass.rgb, colour.rgb * 0.35, lit);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	EMISSION = colour.rgb * lit * (0.5 + 3.0 * core);
}
"""

const HALO_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 colour : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform float lit = 1.0;
void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = colour.rgb * lit * 0.4 * pow(facing, 2.2);
}
"""

static var _picture_shader: Shader
static var _tube_shader: Shader
static var _halo_shader: Shader

## Its picture: a file of POSTERS_DIR.
var poster: String = "poster_worker_aug_1.png"
var colour: Color = NeonLook.COLD
var seed: int = 0
var level_override: int = -1
## Its picture's material (uniform backlight, glitch), its tube's stretches
## ({tube, halo, dead}), its pool.
var picture: ShaderMaterial
var stretches: Array[Dictionary] = []
var pool: SpotLight3D
var dead_stretch: int = -1
var _rng := RandomNumberGenerator.new()
var _on: bool = true
var _wait: float = 0.0
var _burst: int = 0
var _ripple_wait: float = 0.0
var _ripple_left: float = 0.0


func _ready() -> void:
	_rng.seed = seed
	if _picture_shader == null:
		_picture_shader = Shader.new()
		_picture_shader.code = PICTURE_CODE
		_tube_shader = Shader.new()
		_tube_shader.code = TUBE_CODE
		_halo_shader = Shader.new()
		_halo_shader.code = HALO_CODE
	add_to_group(NeonGlow.SCREENS_GROUP)
	Events.drum_fired.connect(_on_drum_fired)
	_build()
	_wait = _rng.randf_range(0.6, 3.0)


func _build() -> void:
	var texture := load(POSTERS_DIR.path_join(poster)) as Texture2D
	var aspect := float(texture.get_width()) / float(texture.get_height()) if texture != null else 0.75
	var size := Vector2(HEIGHT * aspect, HEIGHT)
	var box := Node3D.new()
	box.name = "Box"
	box.position.z = OUT
	box.rotation.x = -deg_to_rad(TILT_DEG)
	add_child(box)
	# The steel box behind the picture, its frame round it.
	box.add_child(_part("Back", Vector3(0.0, 0.0, -DEPTH * 0.5), Vector3(size.x + FRAME * 2.0, size.y + FRAME * 2.0, DEPTH), STEEL))
	for side: float in [-1.0, 1.0]:
		box.add_child(_part("FrameSide", Vector3(side * (size.x * 0.5 + FRAME * 0.5), 0.0, 0.01), Vector3(FRAME, size.y + FRAME * 2.0, 0.04), STEEL))
		box.add_child(_part("FrameEdge", Vector3(0.0, side * (size.y * 0.5 + FRAME * 0.5), 0.01), Vector3(size.x, FRAME, 0.04), STEEL))
	var face := MeshInstance3D.new()
	face.name = "Picture"
	var quad := QuadMesh.new()
	quad.size = size
	face.mesh = quad
	picture = ShaderMaterial.new()
	picture.shader = _picture_shader
	picture.set_shader_parameter(&"picture", texture)
	picture.set_shader_parameter(&"backlight", BACKLIGHT)
	picture.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	picture.set_shader_parameter(&"seed", float(seed % 89))
	face.material_override = picture
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position.z = 0.005
	box.add_child(face)
	# Its tube round the edge in STRETCHES pieces, one of them dead.
	var half := size * 0.5 + Vector2(FRAME + TUBE_GAP, FRAME + TUBE_GAP)
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var ring := PackedVector2Array()
	var per := STRETCHES / 4
	for c in 4:
		var a: Vector2 = corners[c]
		var b: Vector2 = corners[(c + 1) % 4]
		for i in per:
			ring.append(a.lerp(b, float(i) / float(per)))
	ring.append(corners[0])
	dead_stretch = _rng.randi_range(0, STRETCHES - 1)
	var tube_at := Node3D.new()
	tube_at.name = "Neon"
	tube_at.position.z = 0.04
	box.add_child(tube_at)
	for s in STRETCHES:
		var line := PackedVector2Array([ring[s], ring[s].lerp(ring[s + 1], 0.94)])
		var strokes: Array[PackedVector2Array] = [line]
		var tube := ShaderMaterial.new()
		tube.shader = _tube_shader
		tube.set_shader_parameter(&"colour", colour)
		tube.set_shader_parameter(&"glass", DARK_GLASS)
		var halo := ShaderMaterial.new()
		halo.shader = _halo_shader
		halo.set_shader_parameter(&"colour", colour)
		var holder := Node3D.new()
		holder.name = "Stretch%d" % s
		tube_at.add_child(holder)
		holder.add_child(_mesh("Glass", NeonTubeMesh.tubes(strokes, TUBE_RADIUS, 8), tube))
		holder.add_child(_mesh("Halo", NeonTubeMesh.tubes(strokes, TUBE_RADIUS * 3.0, 8), halo))
		for end: Vector2 in [line[0], line[1]]:
			holder.add_child(_part("Electrode", Vector3(end.x, end.y, -0.02), Vector3(TUBE_RADIUS * 2.2, TUBE_RADIUS * 2.2, 0.04), STEEL))
		stretches.append({"tube": tube, "halo": halo, "dead": s == dead_stretch})
	# Its brackets back to the wall.
	for side: float in [-1.0, 1.0]:
		var arm := _part("Bracket", Vector3(side * size.x * 0.35, 0.0, OUT * 0.5), Vector3(0.05, 0.05, OUT + 0.05), STEEL)
		add_child(arm)
		add_child(_part("Plate", Vector3(side * size.x * 0.35, 0.0, 0.01), Vector3(0.16, 0.22, 0.02), STEEL))
	pool = SpotLight3D.new()
	pool.name = "Pool"
	pool.light_color = colour
	pool.light_energy = POOL_ENERGY
	pool.spot_range = 6.0
	pool.spot_angle = POOL_ANGLE
	pool.spot_attenuation = 0.6
	pool.shadow_enabled = false
	# Q-34: its pool on the floor, not on the figures (RoomLook's plain lamps).
	pool.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	pool.light_volumetric_fog_energy = 1.5
	pool.position = Vector3(0.0, -size.y * 0.5, OUT + 0.6)
	pool.rotation.x = -deg_to_rad(80.0)
	add_child(pool)


func _mesh(name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _part(name: String, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.6
	material.roughness = 0.45
	var node := _mesh(name, box, material)
	node.position = at
	return node


func _process(delta: float) -> void:
	_tick_tube(delta)
	_tick_ripple(delta, _level())
	var on := 1.0 if _on else 0.0
	var steady := not LedBoard.flickers()
	var lit := 0
	for stretch in stretches:
		var value := 0.0 if stretch["dead"] and not steady else on
		(stretch["tube"] as ShaderMaterial).set_shader_parameter(&"lit", value)
		(stretch["halo"] as ShaderMaterial).set_shader_parameter(&"lit", value)
		lit += int(value > 0.5)
	if pool != null:
		pool.light_energy = POOL_ENERGY * float(lit) / float(maxi(stretches.size(), 1))
	picture.set_shader_parameter(&"glitch", 1.0 if _ripple_left > 0.0 else 0.0)


## True while it shows a ripple of static.
func is_glitched() -> bool:
	return _ripple_left > 0.0


## Its tube: lit for a while, then a burst of quick flickers; now and then out
## for a second.
func _tick_tube(delta: float) -> void:
	if not LedBoard.flickers():
		_on = true
		_burst = 0
		_wait = 0.0
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _burst > 0:
		_burst -= 1
		_on = not _on
		_wait = _rng.randf_range(0.03, 0.12)
		if _burst == 0:
			if _rng.randf() < 0.25:
				_on = false
				_wait = _rng.randf_range(0.8, 1.3)
			else:
				_on = true
				_wait = _rng.randf_range(1.5, 5.0)
		return
	if not _on:
		_on = true
		_wait = _rng.randf_range(1.5, 5.0)
		return
	_burst = _rng.randi_range(2, 6) * 2
	_wait = 0.0


func _tick_ripple(delta: float, level: int) -> void:
	if _ripple_left > 0.0:
		_ripple_left -= delta
		return
	if level <= 0:
		return
	_ripple_wait -= delta
	if _ripple_wait <= 0.0:
		_ripple_wait = _rng.randf_range(RIPPLE_EVERY[level].x, RIPPLE_EVERY[level].y)
		_ripple_left = RIPPLE_SEC


func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") == Drum.OUT_GLITCH:
		_ripple_left = maxf(_ripple_left, HERO_GLITCH_SEC)


func _level() -> int:
	if level_override >= 0:
		return mini(level_override, 2)
	if not is_inside_tree():
		return 0
	var loop := PsychosisLoop.of(get_tree())
	return mini(loop.glitch_level(), 2) if loop != null else 0
