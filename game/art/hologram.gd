## Rules §8д.15-19 (task 13, D-048): a hologram of the old power - tier 1's
## volunteer of order over his projector, cold white and half clear (40-60 %);
## his gestures round; his slogan, two lines, changing every 6-8 s. No collision.
##
## R-71 (the author: "it does not look like a hologram"): seen as a projection -
## a beam's cone glowing up from the projector's lens, stripes running up it; his
## rim glowing, his middle clearer; broad scan bands running up him; a slight
## shake and a flicker; torn into shifted bands on a glitch (every 5-10 s). His
## slogan stands in his plane under him, over the projector, facing the camera,
## its letters thick and echoed in layers deeper and dimmer, under his shader.
##
## Psychosis (§8д.18): 40+ he freezes and his head follows the hero while he is
## in the room; 70+ (and the break) his violet glitch comes every 1-2 s and some
## letters of the slogan turn to the glitch's signs.
##
## His figure is a stand-in until the author picks one of the lead's Mixamo
## characters (§8д.19): a character of the game with mixamorig bones, its colours
## gone under HOLO_CODE (only its shape and motion seen), on a clip of the
## author's Mixamo set. Built facing +Z - the camera - its projector at its origin.
##
## Its place (R-70, rules §8д.17): a run of a north or a side wall WALL_RUN long
## (not before a door, over the shaft, within ENTRY_CLEAR of a way in), it facing
## the camera, out of the room's south third; the floor under it (SLOGAN_FLOOR,
## its slogan's width) free - no assembly's spot, doorway, hole or way in. At a
## side wall it stands out far enough for its slogan to clear the wall.
class_name Hologram
extends Node3D

const CHANCE_KEY := &"holo/chance"
const CHANCE := 0.6
## The figure 1.4 times the hero's height (R-68).
const HERO_HEIGHT := 1.8
const FIGURE_SCALE := 1.4
const PROJECTOR_HEIGHT := 0.55
## Its projector this far off a north wall (from the camera's 55 degrees his
## head, 4 m up, is drawn on the 3 m wall, not over it); off a side wall, its
## slogan's half and SIDE_GAP.
const PROJECTOR_OUT := 1.0
const SIDE_GAP := 0.1
## R-71: the lens on the projector's top, the beam's cone from it up to his
## chest (BEAM_UP over his feet), gone by its top.
const LENS_RADIUS := 0.08
const BEAM_TOP_RADIUS := 0.75
const BEAM_UP := 1.5
const BEAM_STRENGTH := 0.4
## R-71: his slogan in his plane - its foot this far over the projector, his
## feet this far over its top.
const SLOGAN_OVER_PROJECTOR := 0.1
const FIGURE_OVER_SLOGAN := 0.08
## Its letters thick (SLOGAN_DEPTH), echoed SLOGAN_LAYER_STEP deeper each, each
## at its share of the front's brightness.
const SLOGAN_DEPTH := 0.05
const SLOGAN_LAYERS: Array[float] = [1.6, 0.5, 0.2]
const SLOGAN_LAYER_STEP := 0.045
## A slight shake (R-71): this far aside, this many times a second.
const SHAKE := Vector2(0.012, 0.006)
const SHAKE_RATE := 14.0
## The stand-in figure and its gestures till the author's choice (§8д.19).
const STAND_IN := &"shooter"
const GESTURE_CLIP := "res://art/characters/hero/anims/mixamo/idle_fight.fbx"
const GESTURE_LIBRARY := &"holo"
## Its slogans (§8д.16): two lines of 14 signs at most.
const SLOGANS: Array[String] = [
	"СОБЛЮДАЙТЕ\nПОРЯДОК", "НЕ ДОПУСКАЙТЕ\nПРАВОНАРУШЕНИЙ", "СООБЩАЙТЕ\nО ПОСТОРОННИХ",
	"ПОСТОРОННИМ\nВХОД ВОСПРЕЩЁН", "БЕРЕГИТЕ\nОБЩЕЕ ИМУЩЕСТВО", "ТИШИНА\nПОСЛЕ 23:00",
]
const SLOGAN_EVERY := Vector2(6.0, 8.0)
## Its letters' em (R-68: 0.35 m, about 19 px from the camera); the slogans all
## narrowed alike as much as their widest needs to stand within WIDTH.
const SLOGAN_LETTER := 0.35
const SLOGAN_FONT := 64
## The signs a glitched letter turns to (70+).
const GLITCH_SIGNS := "#%*/=?"
const GLITCH_LETTER_SHARE := 0.3
## Its torn shift: every this many seconds (calm, 70+), this long.
const GLITCH_EVERY := Vector2(5.0, 10.0)
const GLITCH_EVERY_HIGH := Vector2(1.0, 2.0)
const GLITCH_SEC := 0.2
const ALPHA := 0.5
## R-70, R-71: the wall it stands at; the floor under it (its slogan's width,
## centred on the projector); a way in no nearer than this.
const WALL_RUN := 1.2
const SLOGAN_FLOOR := Vector2(3.0, 1.2)
const ENTRY_CLEAR := 1.0
## Its slogans no wider than the floor under it.
const WIDTH := SLOGAN_FLOOR.x
## The head turning to the hero (40+): at most this far either way.
const HEAD_TURN_MAX_DEG := 75.0
const HEAD_TURN_SEC := 0.35
## Its glow: cold white a touch blue - far from the hero's turquoise (178°).
const GLOW := Color(0.7, 0.84, 1.0)

const HOLO_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform vec4 glow_tint : source_color = vec4(0.7, 0.84, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform float alpha = 0.5;
uniform float layer = 1.0;
uniform float glitch = 0.0;
uniform float violet = 0.0;
uniform float seed = 0.0;
varying vec3 world;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Torn on a glitch: horizontal bands, each shifted aside.
	float band = floor(world.y * 5.0);
	float shift = (hash(band * 12.9898 + floor(TIME * 20.0) * 3.7 + seed) - 0.5) * 0.4 * glitch;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(shift, 0.0, 0.0, 0.0)).xyz;
}
void fragment() {
	// Broad scan bands running up, a bright line in each, fine lines over.
	float phase = fract(world.y * 3.0 - TIME * 0.6);
	float band = 0.35 + 0.65 * smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.55, 0.68, phase));
	float line = smoothstep(0.86, 0.94, phase) * (1.0 - smoothstep(0.94, 1.0, phase));
	float fine = 0.78 + 0.22 * step(0.5, fract(world.y * 45.0));
	float flicker = 0.8 + 0.2 * hash(floor(TIME * 13.0) + seed);
	// His rim glowing, his middle clearer.
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 colour = mix(mix(tint.rgb, glow_tint.rgb, rim), glitch_tint.rgb, violet);
	ALBEDO = colour * (1.0 + rim * 1.6 + line * 1.2 + glitch * 0.6) * flicker;
	float torn = glitch * step(0.7, hash(floor(world.y * 5.0) * 7.31 + floor(TIME * 20.0)));
	float a = alpha * (0.6 * band * fine + 0.9 * rim + 0.5 * line);
	ALPHA = clamp(a * layer * flicker * (1.0 - 0.85 * torn), 0.0, 0.9);
}
"""

const BEAM_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.7, 0.84, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform float strength = 0.5;
uniform float height = 3.0;
uniform float glitch = 0.0;
uniform float violet = 0.0;
varying float up;
varying float wy;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void vertex() {
	up = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	// Bright at the lens, gone at his head; its edges brighter; stripes up it.
	float fade = pow(1.0 - up, 1.3);
	float edge = 0.3 + pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float phase = fract(wy * 2.5 - TIME * 1.1);
	float stripes = 0.65 + 0.35 * smoothstep(0.3, 0.45, phase) * (1.0 - smoothstep(0.55, 0.7, phase));
	float flicker = 0.85 + 0.15 * hash(floor(TIME * 13.0));
	vec3 colour = mix(tint.rgb, glitch_tint.rgb, violet);
	ALBEDO = colour * strength * fade * edge * stripes * flicker * (1.0 - 0.6 * glitch);
}
"""

static var _shader: Shader
static var _beam_shader: Shader
static var _gestures: Dictionary = {}
## The slogans' pixel size and the box all of them take (computed once).
static var _slogan_pixel: float = 0.0
static var _slogan_box: AABB
static var _slogan_narrow: float = 1.0

var seed: int = 0
## A test's psychosis level (0, 1 at 40+, 2 at 70+); -1: the run's own.
var level_override: int = -1
## His figure and his slogan, shaking together (R-71).
var projection: Node3D
var figure: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
## His slogan (R-71): a Node3D of SLOGAN_LAYERS MeshInstance3Ds (Layer0 the
## front) on one TextMesh.
var slogan: Node3D
var beam: MeshInstance3D
## His figure's material (its `alpha` the see-through, §8д.16).
var material: ShaderMaterial
## All its hologram materials (his, his slogan's layers', the beam's): glitch and
## violet set on each.
var materials: Array[ShaderMaterial] = []
var _text: TextMesh
var _rng := RandomNumberGenerator.new()
var _shake_rng := RandomNumberGenerator.new()
var _slogan_at: int = 0
var _slogan_left: float = 0.0
var _torn: String = ""
var _torn_of: int = -1
var _slogan_colour: Color = NeonLook.COLD
var _glitch_wait: float = 0.0
var _glitch_left: float = 0.0
var _shake_left: float = 0.0
var _head_turn: float = 0.0
var _turner: HeadTurn
var _frozen: bool = false


static func chance() -> float:
	return Tuning.f(CHANCE_KEY, CHANCE)


## R-70: the places in `layout` it may stand at along `mount` (a run of a north or
## a side wall): [{at: its projector's point on the floor, wall: the point of the
## wall behind it}], `step` apart.
static func spots_on(layout: RoomLayout, mount: Dictionary, holes: Array[Rect2], doors: Array[AABB], step: float = 0.25) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var side := StringName(mount.get("side", &""))
	if not [RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(side) or float(mount.get("width", 0.0)) < WALL_RUN:
		return out
	var inward: Vector2 = mount["inward"]
	var along := Vector2(inward.y, -inward.x)
	var out_from_wall := PROJECTOR_OUT if side == RoomMounts.NORTH else SLOGAN_FLOOR.x * 0.5 + SIDE_GAP
	var half := float(mount["width"]) * 0.5 - WALL_RUN * 0.5
	var offset := -half
	while offset <= half + 0.001:
		var wall: Vector2 = (mount["at"] as Vector2) + along * offset
		var at := wall + inward * out_from_wall
		offset += step
		# Out of the room's south third.
		if at.y > layout.size.y * 0.5 - layout.size.y / 3.0:
			continue
		var near := false
		for entry in layout.entry_points:
			near = near or entry.distance_to(wall) < ENTRY_CLEAR + WALL_RUN * 0.5
		if near:
			continue
		if floor_free(layout, slogan_floor(at), holes, doors):
			out.append({"at": at, "wall": wall})
	return out


## The floor under it (R-71: its slogan stands over it), its projector at `at`.
static func slogan_floor(at: Vector2) -> Rect2:
	return Rect2(at - SLOGAN_FLOOR * 0.5, SLOGAN_FLOOR)


## R-70: inside the room, on no assembly's spot (an obstacle), no doorway, hole
## or the shaft, no way in within ENTRY_CLEAR.
static func floor_free(layout: RoomLayout, floor: Rect2, holes: Array[Rect2], doors: Array[AABB]) -> bool:
	if not layout.bounds().encloses(floor):
		return false
	for rect in layout.obstacles:
		if rect.intersects(floor):
			return false
	for rect in holes:
		if rect.intersects(floor):
			return false
	for box in doors:
		if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.2).intersects(floor):
			return false
	for entry in layout.entry_points:
		if floor.grow(ENTRY_CLEAR).has_point(entry):
			return false
	return true


func _ready() -> void:
	name = "Hologram"
	_rng.seed = seed
	_shake_rng.seed = seed + 1
	if _shader == null:
		_shader = Shader.new()
		_shader.code = HOLO_CODE
		_beam_shader = Shader.new()
		_beam_shader.code = BEAM_CODE
	projection = Node3D.new()
	projection.name = "Projection"
	add_child(projection)
	_build_projector()
	_build_slogan()
	_build_figure()
	_build_beam()
	_slogan_left = _rng.randf_range(SLOGAN_EVERY.x, SLOGAN_EVERY.y)
	_glitch_wait = _rng.randf_range(GLITCH_EVERY.x, GLITCH_EVERY.y)


func _build_projector() -> void:
	var scene := ObstacleLook.scene_of("holo_projector")
	var projector: Node3D
	if scene != null:
		projector = scene.instantiate() as Node3D
		projector.scale = Vector3.ONE * (PROJECTOR_HEIGHT / 0.7)
		projector.position = Vector3(0.0, PROJECTOR_HEIGHT * 0.5, 0.0)
	else:
		var box := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.25
		mesh.bottom_radius = 0.3
		mesh.height = PROJECTOR_HEIGHT
		box.mesh = mesh
		box.position = Vector3(0.0, PROJECTOR_HEIGHT * 0.5, 0.0)
		projector = box
	projector.name = "Projector"
	add_child(projector)
	# Its lens lit (R-71: the beam comes out of it).
	var lens := MeshInstance3D.new()
	lens.name = "Lens"
	var disc := CylinderMesh.new()
	disc.top_radius = LENS_RADIUS
	disc.bottom_radius = LENS_RADIUS
	disc.height = 0.02
	lens.mesh = disc
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = GLOW * 1.3
	lens.material_override = lit
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.position = Vector3(0.0, PROJECTOR_HEIGHT + 0.01, 0.0)
	add_child(lens)


func _hologram_material(layer: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = _shader
	made.set_shader_parameter(&"tint", NeonLook.COLD)
	made.set_shader_parameter(&"glow_tint", GLOW)
	made.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	made.set_shader_parameter(&"alpha", ALPHA)
	made.set_shader_parameter(&"layer", layer)
	made.set_shader_parameter(&"seed", float(seed % 97))
	materials.append(made)
	return made


## The slogans' pixel size (their em SLOGAN_LETTER); measured once with it, the
## box any of them takes and how much all are narrowed (slogan_narrow()).
static func slogan_pixel_size() -> float:
	if _slogan_pixel > 0.0:
		return _slogan_pixel
	_slogan_pixel = SLOGAN_LETTER / float(SLOGAN_FONT)
	var probe := _text_mesh()
	for i in SLOGANS.size():
		probe.text = SLOGANS[i]
		_slogan_box = probe.get_aabb() if i == 0 else _slogan_box.merge(probe.get_aabb())
	_slogan_narrow = minf(1.0, WIDTH / _slogan_box.size.x)
	_slogan_box.position.x *= _slogan_narrow
	_slogan_box.size.x *= _slogan_narrow
	return _slogan_pixel


## How much the slogans are narrowed to stand within WIDTH (1: not at all).
static func slogan_narrow() -> float:
	slogan_pixel_size()
	return _slogan_narrow


static func _text_mesh() -> TextMesh:
	var mesh := TextMesh.new()
	mesh.font = ThemeDB.fallback_font
	mesh.font_size = SLOGAN_FONT
	mesh.pixel_size = slogan_pixel_size() if _slogan_pixel > 0.0 else 0.01
	mesh.depth = SLOGAN_DEPTH
	mesh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mesh.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return mesh


func _build_slogan() -> void:
	slogan_pixel_size()
	slogan = Node3D.new()
	slogan.name = "Slogan"
	_text = _text_mesh()
	_slogan_at = _rng.randi_range(0, SLOGANS.size() - 1)
	_text.text = SLOGANS[_slogan_at]
	# R-71: upright in his plane, its foot over the projector, facing +Z.
	slogan.position = Vector3(0.0, PROJECTOR_HEIGHT + SLOGAN_OVER_PROJECTOR - _slogan_box.position.y, 0.0)
	slogan.scale = Vector3(_slogan_narrow, 1.0, 1.0)
	for i in SLOGAN_LAYERS.size():
		var layer := MeshInstance3D.new()
		layer.name = "Layer%d" % i
		layer.mesh = _text
		layer.material_override = _hologram_material(SLOGAN_LAYERS[i])
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.position = Vector3(0.0, 0.0, -SLOGAN_LAYER_STEP * i)
		slogan.add_child(layer)
	projection.add_child(slogan)


## Where his feet stand: over his slogan's top.
static func feet_height() -> float:
	slogan_pixel_size()
	return PROJECTOR_HEIGHT + SLOGAN_OVER_PROJECTOR + _slogan_box.size.y + FIGURE_OVER_SLOGAN


func _build_figure() -> void:
	var model := ArtModel.load_scene(ArtModel.character_path(STAND_IN))
	if model == null:
		return
	figure = Node3D.new()
	figure.name = "Figure"
	projection.add_child(figure)
	figure.add_child(model)
	skeleton = ArtModel.skeleton_of(model)
	animation_player = ArtModel.animation_player_of(model)
	# As a character's look sizes its model (the skin's own offset counted).
	var tall := ArtModel.bounds(model).size.y
	if tall > 0.01:
		model.scale = Vector3.ONE * (HERO_HEIGHT * FIGURE_SCALE / tall)
	figure.position = Vector3(0.0, feet_height(), 0.0)
	material = _hologram_material(1.0)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for body: CollisionObject3D in model.find_children("*", "CollisionObject3D", true, false):
		body.queue_free()
	if skeleton != null:
		_turner = HeadTurn.new()
		_turner.name = "HeadTurn"
		_turner.bone = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
		_turner.axis = MixamoClip.frame_of(skeleton).y
		skeleton.add_child(_turner)
	_play_gestures(model)


## R-71: the beam's cone from the lens up to his chest.
func _build_beam() -> void:
	var height := feet_height() + BEAM_UP - PROJECTOR_HEIGHT
	beam = MeshInstance3D.new()
	beam.name = "Beam"
	var cone := CylinderMesh.new()
	cone.bottom_radius = LENS_RADIUS
	cone.top_radius = BEAM_TOP_RADIUS
	cone.height = height
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 32
	cone.rings = 1
	beam.mesh = cone
	var lit := ShaderMaterial.new()
	lit.shader = _beam_shader
	lit.set_shader_parameter(&"tint", GLOW)
	lit.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	lit.set_shader_parameter(&"strength", BEAM_STRENGTH)
	lit.set_shader_parameter(&"height", height)
	materials.append(lit)
	beam.material_override = lit
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0.0, PROJECTOR_HEIGHT + height * 0.5, 0.0)
	add_child(beam)


func _play_gestures(model: Node3D) -> void:
	if animation_player == null or skeleton == null:
		return
	var key := String(STAND_IN)
	if not _gestures.has(key) and ResourceLoader.exists(GESTURE_CLIP):
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		var clip := MixamoClip.retarget(load(GESTURE_CLIP) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
		if clip != null:
			clip.loop_mode = Animation.LOOP_LINEAR
		_gestures[key] = clip
	var gestures: Animation = _gestures.get(key)
	if gestures == null:
		return
	var library := AnimationLibrary.new()
	library.add_animation(&"gestures", gestures)
	animation_player.add_animation_library(GESTURE_LIBRARY, library)
	animation_player.play("%s/gestures" % GESTURE_LIBRARY)
	animation_player.seek(_rng.randf() * gestures.length, true)


func _process(delta: float) -> void:
	var level := _level()
	_tick_slogan(delta, level)
	_tick_glitch(delta, level)
	_tick_head(delta, level)
	_tick_shake(delta)


func _tick_slogan(delta: float, level: int) -> void:
	_slogan_left -= delta
	if _slogan_left <= 0.0:
		_slogan_left = _rng.randf_range(SLOGAN_EVERY.x, SLOGAN_EVERY.y)
		_slogan_at = (_slogan_at + 1 + _rng.randi_range(0, SLOGANS.size() - 2)) % SLOGANS.size()
	var shown: String = SLOGANS[_slogan_at]
	# 70+: torn on its glitch, the same signs while it lasts.
	if level >= 2 and _glitch_left > 0.0:
		if _torn_of != _slogan_at:
			_torn = glitched(shown, _rng)
			_torn_of = _slogan_at
		shown = _torn
	else:
		_torn_of = -1
	if _text.text != shown:
		_text.text = shown


## The slogan shown now (torn on a glitch at 70+).
func slogan_text() -> String:
	return _text.text if _text != null else ""


## Its slogan's colour now: cold white, violet on a glitch at 70+.
func slogan_colour() -> Color:
	return _slogan_colour


## Its slogan's em (metres).
func slogan_letter() -> float:
	return SLOGAN_FONT * slogan_pixel_size()


## `text` with about GLITCH_LETTER_SHARE of its letters turned to signs (70+).
static func glitched(text: String, rng: RandomNumberGenerator) -> String:
	var out := ""
	for letter in text:
		if letter != "\n" and letter != " " and rng.randf() < GLITCH_LETTER_SHARE:
			out += GLITCH_SIGNS[rng.randi_range(0, GLITCH_SIGNS.length() - 1)]
		else:
			out += letter
	return out


func _tick_glitch(delta: float, level: int) -> void:
	var every := GLITCH_EVERY_HIGH if level >= 2 else GLITCH_EVERY
	if _glitch_left > 0.0:
		_glitch_left -= delta
	else:
		_glitch_wait -= delta
		if _glitch_wait <= 0.0:
			_glitch_wait = _rng.randf_range(every.x, every.y)
			_glitch_left = GLITCH_SEC
	var on := _glitch_left > 0.0
	var violet := on and level >= 2
	for made in materials:
		made.set_shader_parameter(&"glitch", 1.0 if on else 0.0)
		made.set_shader_parameter(&"violet", 1.0 if violet else 0.0)
	_slogan_colour = Palette.GLITCH if violet else NeonLook.COLD


## R-71: a slight shake of the projection.
func _tick_shake(delta: float) -> void:
	_shake_left -= delta
	if _shake_left > 0.0:
		return
	_shake_left = 1.0 / SHAKE_RATE
	projection.position = Vector3(_shake_rng.randf_range(-SHAKE.x, SHAKE.x), _shake_rng.randf_range(-SHAKE.y, SHAKE.y), 0.0)


## 40+: frozen, his head turned to the hero (in the room), back when it ends.
func _tick_head(delta: float, level: int) -> void:
	if animation_player != null:
		var freeze := level >= 1
		if freeze != _frozen:
			_frozen = freeze
			animation_player.speed_scale = 0.0 if freeze else 1.0
	if _turner == null or _turner.bone < 0:
		return
	# R-67: his drawn face to the hero - the turn his clip gives his head taken
	# away (HeadTurn aims the face itself), coming in over HEAD_TURN_SEC.
	var hero := get_tree().get_first_node_in_group(&"player") as Node3D if is_inside_tree() else null
	var on := level >= 1 and hero != null
	if hero != null:
		_turner.target = hero.global_position + Vector3(0.0, 1.5, 0.0)
	_turner.weight = move_toward(_turner.weight, 1.0 if on else 0.0, delta / HEAD_TURN_SEC)
	_head_turn = _turner.applied


## How far his head was turned over his clip last (radians, + to his left).
func head_turn() -> float:
	return _head_turn


func is_glitching() -> bool:
	return _glitch_left > 0.0


func _level() -> int:
	if level_override >= 0:
		return level_override
	if not is_inside_tree():
		return 0
	var loop := PsychosisLoop.of(get_tree())
	return loop.glitch_level() if loop != null else 0


## His head turned about his up so his drawn face looks at `target` (a point in
## the world) - over whatever his clip gives it, the clip's own turn taken away -
## at most HEAD_TURN_MAX_DEG, by `weight` (0..1).
class HeadTurn extends SkeletonModifier3D:
	var bone: int = -1
	var axis: Vector3 = Vector3.UP
	var target: Vector3 = Vector3.ZERO
	var weight: float = 0.0
	## The turn put on last (radians).
	var applied: float = 0.0

	func _process_modification() -> void:
		applied = 0.0
		var skeleton := get_skeleton()
		if skeleton == null or bone < 0 or weight <= 0.0005:
			return
		var up := axis.normalized()
		var pose := skeleton.get_bone_global_pose(bone)
		var face := pose.basis.z
		face -= up * face.dot(up)
		var to := skeleton.global_transform.affine_inverse() * target - pose.origin
		to -= up * to.dot(up)
		if face.length() < 0.001 or to.length() < 0.001:
			return
		var turn := clampf(face.signed_angle_to(to, up), -deg_to_rad(HEAD_TURN_MAX_DEG), deg_to_rad(HEAD_TURN_MAX_DEG))
		applied = turn * weight
		pose.basis = Basis(up, applied) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
