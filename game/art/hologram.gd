## Rules §8д.15-19 (D-048): an ad hologram over its projector - a presenter selling a useless product, amber and half
## clear; round presenter - ripple - product - ripple, a new slogan each ripple. Psychosis §8д.18, the figure §8д.19
## (HOLO_CODE), the place §8д.17 (WALL_RUN, ENTRY_CLEAR, SLOGAN_FLOOR). Built facing +Z, its projector at its origin.
class_name Hologram
extends Node3D

const CHANCE_KEY := &"holo/chance"
const CHANCE := 0.6
## The figure 1.4 times the hero's height.
const HERO_HEIGHT := 1.8
const FIGURE_SCALE := 1.4
const PROJECTOR_HEIGHT := 0.55
## Its projector this far off a north wall (from the camera's 55 degrees his
## head, 4 m up, is drawn on the 3 m wall, not over it); off a side wall, its
## slogan's half and SIDE_GAP.
const PROJECTOR_OUT := 1.0
const SIDE_GAP := 0.1
## The lens on the projector's top, the beam's cone from it up to his chest (BEAM_UP over his
## feet), gone by its top.
const LENS_RADIUS := 0.08
const BEAM_TOP_RADIUS := 0.75
const BEAM_UP := 1.5
const BEAM_STRENGTH := 0.4
## His slogan in his plane: its foot this far over the projector, his feet this far over its top.
const SLOGAN_OVER_PROJECTOR := 0.1
const FIGURE_OVER_SLOGAN := 0.08
## Its letters thick (SLOGAN_DEPTH), echoed SLOGAN_LAYER_STEP deeper each, each
## at its share of the front's brightness.
const SLOGAN_DEPTH := 0.05
const SLOGAN_LAYERS: Array[float] = [1.6, 0.5, 0.2]
const SLOGAN_LAYER_STEP := 0.045
## A slight shake: this far aside, this many times a second.
const SHAKE := Vector2(0.012, 0.006)
const SHAKE_RATE := 14.0
## The presenter (§8д.19) and his gestures (§8д.15: a wave, the product shown with both hands,
## pointing, a thumbs-up); a character of the game and a hero's clip when his file is missing.
const FIGURE_SCENE := "res://art/characters/holo_ad/exo_red.fbx"
const GESTURE_CLIPS: Array[String] = [
	"res://art/characters/holo_ad/anims/mixamo/wave.fbx",
	"res://art/characters/holo_ad/anims/mixamo/present_two_hands.fbx",
	"res://art/characters/holo_ad/anims/mixamo/point.fbx",
	"res://art/characters/holo_ad/anims/mixamo/thumbs_up.fbx",
]
const STAND_IN := &"shooter"
const GESTURE_CLIP := "res://art/characters/hero/anims/mixamo/idle_fight.fbx"
const GESTURE_LIBRARY := &"holo"
const GESTURE_BLEND := 0.3
## Its round (§8д.15): the presenter, a ripple, the glasses, a ripple.
const PRESENTER_SEC := Vector2(4.0, 6.0)
const GLASSES_SEC := Vector2(3.0, 4.0)
const RIPPLE_SEC := 0.5
## The glasses (PRODUCT) at this share of the figure's height, leaned back to the
## camera as the slogan; turning slowly side to side (this far, this fast) - their front,
## «ГОРИЗОНТ» on it, always to the camera.
const GLASSES_UP := 0.62
const GLASSES_SWING := 0.75
const GLASSES_TURN := 1.2
## The ads' products (all but the glasses) this many times their shapes' size. Shown, they stand
## in the slogan's place - the slogan out while the product shows (GLASSES and RIPPLE_IN) - the
## product's foot (the brand's name) where the slogan's foot is from the game's camera
## (camera/pitch_deg, at the worst of its turn). The glasses stand over the slogan, which stays.
const PRODUCT_SCALE := 1.4
const CAMERA_PITCH_KEY := &"camera/pitch_deg"
const SWING_SAMPLES := 9
## Its slogans (§8д.15): two lines of 14 signs at most. Rules §8н.13: keys of the strings
## table, slogans() the words.
const SLOGANS: Array[StringName] = [
	&"HOLO_SLOGAN_1", &"HOLO_SLOGAN_2", &"HOLO_SLOGAN_3",
	&"HOLO_SLOGAN_4", &"HOLO_SLOGAN_5", &"HOLO_SLOGAN_6",
]
## The glasses' name on their visor (a key too).
const BRAND := &"HOLO_BRAND"
## Its letters' em (0.5 m, 14 px at least from the game's camera); the slogans all narrowed
## alike as much as their widest needs to stand within WIDTH.
const SLOGAN_LETTER := 0.5
## Its panel leaned back to the camera (30-35 degrees): a standing one reads half as tall.
const SLOGAN_LEAN_DEG := 32.0
const SLOGAN_FONT := 64
## The signs a glitched letter turns to (70+).
const GLITCH_SIGNS := "#%*/=?"
const GLITCH_LETTER_SHARE := 0.3
## Its torn shift: every this many seconds (calm, 70+), this long.
const GLITCH_EVERY := Vector2(5.0, 10.0)
const GLITCH_EVERY_HIGH := Vector2(1.0, 2.0)
const GLITCH_SEC := 0.2
const ALPHA := 0.5
## Rules §8н.4: the setting «мерцание неона» - 0: its light steady, no flicker (its glitches
## as they are).
const FLICKER_KEY := &"light/flicker"
## The wall it stands at; the floor under it (its slogan's width, centred on the projector);
## a way in no nearer than this.
const WALL_RUN := 1.2
const SLOGAN_FLOOR := Vector2(3.0, 1.2)
const ENTRY_CLEAR := 1.0
## No slogan before a door: the floor this deep into the room before its doorway, and this
## round the doorway.
const DOOR_FRONT := 1.0
const DOORWAY_CLEAR := 0.2
## Its slogans no wider than the floor under it.
const WIDTH := SLOGAN_FLOOR.x
## The head turning to the hero (40+): at most this far either way.
const HEAD_TURN_MAX_DEG := 75.0
const HEAD_TURN_SEC := 0.35
## Its colour: amber, its rim and beam a lighter amber - far from the hero's turquoise and the
## enemies' red, and under the allies' ochre (§8и.6: gold from hue 0.1 at saturation 0.6).
const TINT := Color(1.0, 0.62, 0.18)
const GLOW := Color(1.0, 0.75, 0.4)
## Its lens lit, hot and paler.
const LENS := Color(1.3, 1.05, 0.72)

const STATIC := preload("res://art/static_look.gd")
const PROJECTOR := preload("res://art/holo_projector_look.gd")
const PRODUCT := preload("res://art/holo_product_look.gd")
const HOLO_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform vec4 glow_tint : source_color = vec4(0.7, 0.84, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform float alpha = 0.5;
uniform float layer = 1.0;
uniform float torn = 0.0;
uniform float glitched = 0.0;
uniform float seed = 0.0;
uniform float flickers = 1.0;
varying vec3 world;
float hash(float n) { return fract(sin(n) * 43758.5453); } """ + STATIC.GLSL + """
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Torn on a glitch: horizontal bands, each shifted aside.
	float band = floor(world.y * 5.0);
	float shift = (hash(band * 12.9898 + floor(TIME * 20.0) * 3.7 + seed) - 0.5) * 0.4 * torn;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(shift, 0.0, 0.0, 0.0)).xyz;
}
void fragment() {
	// Broad scan bands running up, a bright line in each, fine lines over.
	float phase = fract(world.y * 3.0 - TIME * 0.6);
	float band = 0.35 + 0.65 * smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.55, 0.68, phase));
	float line = smoothstep(0.86, 0.94, phase) * (1.0 - smoothstep(0.94, 1.0, phase));
	float fine = 0.78 + 0.22 * step(0.5, fract(world.y * 45.0));
	float flicker = mix(1.0, 0.8 + 0.2 * hash(floor(TIME * 13.0) + seed), flickers);
	// His rim glowing, his middle clearer.
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 colour = mix(mix(tint.rgb, glow_tint.rgb, rim), glitch_tint.rgb * static_world(static_grain(FRAGCOORD.xy * (450.0 / VIEWPORT_SIZE.y), TIME, 1.0), 1.0), glitched);
	ALBEDO = colour * (1.0 + rim * 1.6 + line * 1.2 + torn * 0.6) * flicker;
	float gaps = torn * step(0.7, hash(floor(world.y * 5.0) * 7.31 + floor(TIME * 20.0)));
	float a = alpha * (0.6 * band * fine + 0.9 * rim + 0.5 * line);
	ALPHA = clamp(a * layer * flicker * (1.0 - 0.85 * gaps), 0.0, 0.9);
}
"""

const BEAM_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.7, 0.84, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform float strength = 0.5;
uniform float height = 3.0;
uniform float torn = 0.0;
uniform float glitched = 0.0;
uniform float flickers = 1.0;
varying float up;
varying float wy;
float hash(float n) { return fract(sin(n) * 43758.5453); } """ + STATIC.GLSL + """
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
	float flicker = mix(1.0, 0.85 + 0.15 * hash(floor(TIME * 13.0)), flickers);
	vec3 colour = mix(tint.rgb, glitch_tint.rgb * static_world(static_grain(FRAGCOORD.xy * (450.0 / VIEWPORT_SIZE.y), TIME, 1.0), 1.0), glitched);
	ALBEDO = colour * strength * fade * edge * stripes * flicker * (1.0 - 0.6 * torn);
}
"""

static var _shader: Shader
static var _beam_shader: Shader
static var _gestures: Dictionary = {}
## The slogans' pixel size and the box all of them take (computed once).
static var _slogan_pixel: float = 0.0
static var _slogan_box: AABB
static var _slogan_narrow: float = 1.0
## Rules §8н.6: a TextMesh lays out its letters anew each time it is made (~30 ms a slogan) -
## each slogan made once a run of the game, by its text, and shared (a torn slogan keeps a mesh
## of its own).
static var _meshes: Dictionary[String, TextMesh] = {}

var seed: int = 0
## The ad it shows (HoloAds; a room's dressing picks it by the seed, none another of the room
## shows) - «ГОРИЗОНТ» unless told.
var ad_id: String = HoloAds.HORIZON
## The ad's slogans' keys and the presenter's gesture for each (&"" any).
var _slogans: Array[StringName] = []
var _slogan_gestures: Array[StringName] = []
## A test's psychosis level (0, 1 at 40+, 2 at 70+); -1: the run's own.
var level_override: int = -1
## His figure and his slogan, shaking together.
var projection: Node3D
var figure: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
## His slogan: a Node3D of SLOGAN_LAYERS MeshInstance3Ds (Layer0 the front) on one TextMesh.
var slogan: Node3D
var beam: MeshInstance3D
## His figure's material (its `alpha` the see-through, §8д.16).
var material: ShaderMaterial
## All its hologram materials (his, his slogan's layers', the beam's): `torn`, `glitched` set on each.
var materials: Array[ShaderMaterial] = []
var _text: TextMesh
## The slogan's layers (all on _text) and its own mesh for a torn slogan.
var _layers: Array[MeshInstance3D] = []
var _torn_mesh: TextMesh
var _rng := RandomNumberGenerator.new()
var _shake_rng := RandomNumberGenerator.new()
var _slogan_at: int = 0
var _torn: String = ""
var _torn_of: int = -1
var _slogan_colour: Color = TINT
var _glitch_wait: float = 0.0
## The psychosis level its glitch waits by (a change sets the wait anew).
var _glitch_level: int = 0
var _glitch_left: float = 0.0
var _shake_left: float = 0.0
var _head_turn: float = 0.0
var _turner: HeadTurn
var _frozen: bool = false
## Its round (§8д.15) and how long its phase has left.
enum Phase { PRESENTER, RIPPLE_OUT, GLASSES, RIPPLE_IN }
var phase: Phase = Phase.PRESENTER
var _phase_left: float = 0.0
## The VR glasses (Godot's geometry under its shader).
var glasses: Node3D
var _glasses_t: float = 0.0
var _gesture_names: Array[StringName] = []
var _gesture_at: int = -1


static func chance() -> float:
	return Tuning.f(CHANCE_KEY, CHANCE)


## The places in `layout` it may stand at along `mount` (a run of a north or a side wall):
## [{at: its projector's point on the floor, wall: the point of the wall behind it}], `step` apart.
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


## The floor under it (its slogan stands over it), its projector at `at`.
static func slogan_floor(at: Vector2) -> Rect2:
	return Rect2(at - SLOGAN_FLOOR * 0.5, SLOGAN_FLOOR)


## A doorway `box` of `layout` (PlaceLook.doorways) on the floor, DOORWAY_CLEAR round it, and
## the floor before it DOOR_FRONT into the room from its wall (no slogan before a door).
static func door_front(layout: RoomLayout, box: AABB) -> Rect2:
	var rect := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	var room := layout.bounds()
	var centre := rect.get_center()
	var to_wall: Array[float] = [absf(centre.y - room.position.y), absf(centre.y - room.end.y), absf(centre.x - room.position.x), absf(centre.x - room.end.x)]
	var front: Rect2
	match to_wall.find(to_wall.min()):
		0:
			front = Rect2(rect.position.x, room.position.y, rect.size.x, DOOR_FRONT)
		1:
			front = Rect2(rect.position.x, room.end.y - DOOR_FRONT, rect.size.x, DOOR_FRONT)
		2:
			front = Rect2(room.position.x, rect.position.y, DOOR_FRONT, rect.size.y)
		_:
			front = Rect2(room.end.x - DOOR_FRONT, rect.position.y, DOOR_FRONT, rect.size.y)
	return rect.merge(front).grow(DOORWAY_CLEAR)


## Inside the room, on no assembly's spot (an obstacle), no doorway or the floor before it,
## hole or the shaft, no way in within ENTRY_CLEAR.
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
		if door_front(layout, box).intersects(floor):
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
	_slogans = HoloAds.slogan_keys(ad_id)
	_slogan_gestures = HoloAds.gestures(ad_id)
	if _slogans.is_empty():
		_slogans = SLOGANS.duplicate()
		_slogan_gestures.clear()
	projection = Node3D.new()
	projection.name = "Projection"
	add_child(projection)
	PROJECTOR.build(self)
	_build_slogan()
	_build_figure()
	_build_product(String(HoloAds.of(ad_id)["product"]))
	_build_beam()
	_phase_left = _rng.randf_range(PRESENTER_SEC.x, PRESENTER_SEC.y)
	_glitch_wait = _rng.randf_range(GLITCH_EVERY.x, GLITCH_EVERY.y)


func _hologram_material(layer: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = _shader
	made.set_shader_parameter(&"tint", TINT)
	made.set_shader_parameter(&"glow_tint", GLOW)
	made.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	made.set_shader_parameter(&"alpha", ALPHA)
	made.set_shader_parameter(&"layer", layer)
	made.set_shader_parameter(&"seed", float(seed % 97))
	materials.append(made)
	return made


## Its slogans in the language now, two lines each.
static func slogans() -> Array[String]:
	var out: Array[String] = []
	for key in SLOGANS:
		out.append(Strings.of(key))
	return out


## The slogans' pixel size (their em SLOGAN_LETTER); measured once with it, the
## box any of them takes and how much all are narrowed (slogan_narrow()).
static func slogan_pixel_size() -> float:
	if _slogan_pixel > 0.0:
		return _slogan_pixel
	_slogan_pixel = SLOGAN_LETTER / float(SLOGAN_FONT)
	var probe := _text_mesh()
	# Every ad's slogans alike (the widest of them all within WIDTH).
	var words := HoloAds.all_slogans()
	for i in words.size():
		probe.text = words[i]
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


## The slogan mesh of `text`, made once a run of the game (_meshes).
static func slogan_mesh(text: String) -> TextMesh:
	var key := "slogan " + text
	if not _meshes.has(key):
		var mesh := _text_mesh()
		mesh.text = text
		_meshes[key] = mesh
	return _meshes[key]


## Its slogan shows `text`: a slogan's shared mesh, a torn one its own.
func _show_slogan(text: String, torn: bool) -> void:
	if torn:
		if _torn_mesh == null:
			_torn_mesh = _text_mesh()
		_torn_mesh.text = text
		_text = _torn_mesh
	else:
		_text = slogan_mesh(text)
	for layer in _layers:
		layer.mesh = _text


func _build_slogan() -> void:
	slogan_pixel_size()
	slogan = Node3D.new()
	slogan.name = "Slogan"
	_slogan_at = _rng.randi_range(0, _slogans.size() - 1)
	_text = slogan_mesh(Strings.of(_slogans[_slogan_at]))
	# In his plane, leaned back to the camera, its foot over the projector, facing +Z (and up).
	slogan.position = Vector3(0.0, PROJECTOR_HEIGHT + SLOGAN_OVER_PROJECTOR + slogan_height() * 0.5, 0.0)
	slogan.rotation.x = -deg_to_rad(SLOGAN_LEAN_DEG)
	slogan.scale = Vector3(_slogan_narrow, 1.0, 1.0)
	for i in SLOGAN_LAYERS.size():
		var layer := MeshInstance3D.new()
		layer.name = "Layer%d" % i
		layer.mesh = _text
		layer.material_override = _hologram_material(SLOGAN_LAYERS[i])
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.position = Vector3(0.0, 0.0, -SLOGAN_LAYER_STEP * i)
		slogan.add_child(layer)
		_layers.append(layer)
	projection.add_child(slogan)


## How high its leaned slogan stands.
static func slogan_height() -> float:
	slogan_pixel_size()
	var lean := deg_to_rad(SLOGAN_LEAN_DEG)
	return _slogan_box.size.y * cos(lean) + (SLOGAN_DEPTH + SLOGAN_LAYER_STEP * (SLOGAN_LAYERS.size() - 1)) * sin(lean)


## Where his feet stand: over his slogan's top.
static func feet_height() -> float:
	return PROJECTOR_HEIGHT + SLOGAN_OVER_PROJECTOR + slogan_height() + FIGURE_OVER_SLOGAN


func _build_figure() -> void:
	var model := ArtModel.load_scene(HoloAds.figure_of(seed)) if ResourceLoader.exists(HoloAds.figure_of(seed)) else null
	if model == null:
		model = ArtModel.load_scene(ArtModel.character_path(STAND_IN))
	if model == null:
		return
	figure = Node3D.new()
	figure.name = "Figure"
	projection.add_child(figure)
	figure.add_child(model)
	skeleton = ArtModel.skeleton_of(model)
	animation_player = ArtModel.animation_player_of(model)
	if animation_player == null and skeleton != null:
		animation_player = AnimationPlayer.new()
		animation_player.name = "AnimationPlayer"
		model.add_child(animation_player)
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


## The beam's cone from the lens up to his chest.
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
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var paths: Array[String] = []
	for path in GESTURE_CLIPS:
		if ResourceLoader.exists(path):
			paths.append(path)
	if paths.is_empty():
		paths.append(GESTURE_CLIP)
	var library := AnimationLibrary.new()
	for path in paths:
		var key := "%s %s %s" % [path, skeleton.get_bone_count(), model.scene_file_path]
		if not _gestures.has(key) and ResourceLoader.exists(path):
			var clip := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
			if clip != null:
				clip.loop_mode = Animation.LOOP_LINEAR
				# His head on his neck as it is (an ad's presenter looks at the buyer):
				# the gestures' own head turn was ±10° - at 40+ it turns to the hero alone.
				for track in range(clip.get_track_count() - 1, -1, -1):
					if String(clip.track_get_path(track)).ends_with(":" + MixamoClip.BONE_PREFIX + "Head"):
						clip.remove_track(track)
			_gestures[key] = clip
		var gesture: Animation = _gestures.get(key)
		if gesture != null:
			var named := StringName(path.get_file().get_basename())
			library.add_animation(named, gesture)
			_gesture_names.append(named)
	if _gesture_names.is_empty():
		return
	animation_player.add_animation_library(GESTURE_LIBRARY, library)
	_next_gesture(false)


## One of his gestures, another than the last (§8д.15: their round 4-6 s); the one the ad's
## slogan shown now asks for (HoloAds) when it is there.
func _next_gesture(blend: bool = true) -> void:
	if animation_player == null or _gesture_names.is_empty():
		return
	var at := _rng.randi_range(0, _gesture_names.size() - 1)
	var wanted: StringName = _slogan_gestures[_slogan_at] if _slogan_at < _slogan_gestures.size() else &""
	if wanted != &"" and _gesture_names.has(wanted):
		at = _gesture_names.find(wanted)
		_gesture_at = -1
	if at == _gesture_at and _gesture_names.size() > 1:
		at = (at + 1) % _gesture_names.size()
	_gesture_at = at
	var name := "%s/%s" % [GESTURE_LIBRARY, _gesture_names[at]]
	animation_player.play(name, GESTURE_BLEND if blend else 0.0)
	if not blend:
		animation_player.seek(_rng.randf() * animation_player.current_animation_length, true)


## The ad's product (PRODUCT) in the glasses' place and round, where his chest is; a
## product but the glasses in the slogan's place: its foot (the worst of its turn) on the slogan's foot.
func _build_product(kind: String) -> void:
	var brand := BRAND if kind == HoloAds.GLASSES else StringName(HoloAds.of(ad_id)["brand"])
	glasses = PRODUCT.build(kind, Strings.of(brand), _hologram_material)
	glasses.position = Vector3(0.0, feet_height() + HERO_HEIGHT * FIGURE_SCALE * GLASSES_UP, 0.0)
	glasses.visible = false
	projection.add_child(glasses)
	if kind != HoloAds.GLASSES:
		glasses.position.y += product_foot_offset() / cos(_camera_pitch())


## How far (m, up the game camera's screen) the slogan's foot is over the product's lowest point
## at the worst of its turn (GLASSES_SWING each way); 0: the product stands on the slogan's foot.
func product_foot_offset() -> float:
	if glasses == null or slogan == null:
		return 0.0
	var turned := glasses.rotation.y
	var lowest := INF
	for i in SWING_SAMPLES:
		glasses.rotation.y = lerpf(-GLASSES_SWING, GLASSES_SWING, float(i) / (SWING_SAMPLES - 1))
		lowest = minf(lowest, _screen_span(glasses).x)
	glasses.rotation.y = turned
	return _screen_span(slogan).x - lowest


## The slogan shows except while a product (not the glasses) shows in its place - GLASSES and
## the ripple back.
func phase_shows_slogan() -> bool:
	if String(HoloAds.of(ad_id)["product"]) == HoloAds.GLASSES:
		return true
	return phase != Phase.GLASSES and phase != Phase.RIPPLE_IN


static func _camera_pitch() -> float:
	return deg_to_rad(Tuning.f(CAMERA_PITCH_KEY, 55.0))


## The lowest and highest (x, y) of `node`'s meshes up the game camera's screen:
## y cos(pitch) - z sin(pitch) in this hologram's space, every corner of each.
func _screen_span(node: Node3D) -> Vector2:
	var pitch := _camera_pitch()
	var span := Vector2(INF, -INF)
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for each in meshes:
		var mesh := each as MeshInstance3D
		if mesh.mesh == null:
			continue
		var to_here := ArtModel.to_root(mesh, self)
		var box := mesh.get_aabb()
		for corner in 8:
			var point := to_here * box.get_endpoint(corner)
			var up := point.y * cos(pitch) - point.z * sin(pitch)
			span = Vector2(minf(span.x, up), maxf(span.y, up))
	return span


func _process(delta: float) -> void:
	var glitch := _level()
	_tick_phase(delta, glitch)
	_tick_slogan(delta, glitch)
	_tick_glitch(delta, glitch)
	_tick_head(delta, glitch)
	_tick_shake(delta)


## §8д.15: the presenter, a ripple, the glasses, a ripple - its slogan another at
## each ripple. 40+: the round stops on the presenter.
func _tick_phase(delta: float, glitch: int) -> void:
	if glitch >= 1:
		if phase != Phase.PRESENTER:
			# His clip as it was: a new one blending in, then paused, would hold
			# the old pose half drawn.
			_enter(Phase.PRESENTER, false)
		return
	if phase == Phase.GLASSES and glasses != null:
		_glasses_t += delta
		glasses.rotation.y = sin(_glasses_t * GLASSES_TURN) * GLASSES_SWING
	_phase_left -= delta
	if _phase_left > 0.0:
		return
	match phase:
		Phase.PRESENTER:
			_enter(Phase.RIPPLE_OUT)
		Phase.RIPPLE_OUT:
			_enter(Phase.GLASSES)
		Phase.GLASSES:
			_enter(Phase.RIPPLE_IN)
		Phase.RIPPLE_IN:
			_enter(Phase.PRESENTER)


func _enter(next: Phase, gesture: bool = true) -> void:
	phase = next
	match next:
		Phase.PRESENTER:
			_phase_left = _rng.randf_range(PRESENTER_SEC.x, PRESENTER_SEC.y)
			if gesture:
				_next_gesture()
		Phase.GLASSES:
			_phase_left = _rng.randf_range(GLASSES_SEC.x, GLASSES_SEC.y)
			_glasses_t = 0.0
			if glasses != null:
				glasses.rotation.y = 0.0
		_:
			_phase_left = RIPPLE_SEC
			_slogan_at = (_slogan_at + 1 + _rng.randi_range(0, maxi(_slogans.size() - 2, 0))) % _slogans.size()
	# The ripple tears what is there; then the other is.
	if figure != null:
		figure.visible = next == Phase.PRESENTER or next == Phase.RIPPLE_OUT
	if glasses != null:
		glasses.visible = next == Phase.GLASSES or next == Phase.RIPPLE_IN
	if slogan != null:
		slogan.visible = phase_shows_slogan()


## A ripple between the presenter and the glasses.
func is_rippling() -> bool:
	return phase == Phase.RIPPLE_OUT or phase == Phase.RIPPLE_IN


func _tick_slogan(_delta: float, glitch: int) -> void:
	var shown: String = Strings.of(_slogans[_slogan_at])
	var torn := false
	# 70+: torn on its glitch, the same signs while it lasts.
	if glitch >= 2 and _glitch_left > 0.0:
		if _torn_of != _slogan_at:
			_torn = glitched(shown, _rng)
			_torn_of = _slogan_at
		shown = _torn
		torn = true
	else:
		_torn_of = -1
	if _text.text != shown:
		_show_slogan(shown, torn)


## The slogan shown now (torn on a glitch at 70+).
func slogan_text() -> String:
	return _text.text if _text != null else ""


## Its slogan's colour now: amber, the static's white on a glitch at 70+.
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


func _tick_glitch(delta: float, glitch: int) -> void:
	var every := GLITCH_EVERY_HIGH if glitch >= 2 else GLITCH_EVERY
	# §8д.18: at 70+ its glitch of static every 1-2 s from the change on, not after the calm wait.
	if glitch != _glitch_level:
		_glitch_level = glitch
		_glitch_wait = minf(_glitch_wait, _rng.randf_range(every.x, every.y))
	if _glitch_left > 0.0:
		_glitch_left -= delta
	else:
		_glitch_wait -= delta
		if _glitch_wait <= 0.0:
			_glitch_wait = _rng.randf_range(every.x, every.y)
			_glitch_left = GLITCH_SEC
	var on := _glitch_left > 0.0
	var glitched := on and glitch >= 2
	var torn := on or is_rippling()
	var flickers := 1.0 if Tuning.f(FLICKER_KEY, 1.0) >= 0.5 else 0.0
	for made in materials:
		made.set_shader_parameter(&"torn", 1.0 if torn else 0.0)
		made.set_shader_parameter(&"flickers", flickers)
		made.set_shader_parameter(&"glitched", 1.0 if glitched else 0.0)
	_slogan_colour = Palette.GLITCH if glitched else TINT


## A slight shake of the projection.
func _tick_shake(delta: float) -> void:
	_shake_left -= delta
	if _shake_left > 0.0:
		return
	_shake_left = 1.0 / SHAKE_RATE
	projection.position = Vector3(_shake_rng.randf_range(-SHAKE.x, SHAKE.x), _shake_rng.randf_range(-SHAKE.y, SHAKE.y), 0.0)


## 40+: frozen, his head turned to the hero (in the room), back when it ends.
func _tick_head(delta: float, glitch: int) -> void:
	if animation_player != null:
		var freeze := glitch >= 1
		if freeze != _frozen:
			_frozen = freeze
			animation_player.speed_scale = 0.0 if freeze else 1.0
	if _turner == null or _turner.bone < 0:
		return
	# His drawn face to the hero - the turn his clip gives his head taken away (HeadTurn aims the
	# face itself), coming in over HEAD_TURN_SEC.
	var hero := get_tree().get_first_node_in_group(&"player") as Node3D if is_inside_tree() else null
	var on := glitch >= 1 and hero != null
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
	return PsychosisLive.glitch_level_in(get_tree())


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
