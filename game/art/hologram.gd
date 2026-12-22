## Rules §8д.15-19 (task 13, D-048; R-72, the author: "an ad of some new, utterly
## useless product"): an ad hologram over its projector - the presenter (Mixamo
## Exo Red) selling the VR glasses «ГОРИЗОНТ», amber (the tech of the world now,
## not the old power's cold white) and half clear (40-60 %). Its round: the
## presenter gesturing PRESENTER_SEC (one of his four Mixamo gestures) - a ripple
## RIPPLE_SEC, torn into bands - the glasses, 1.5 m, turning slowly GLASSES_SEC -
## a ripple - the presenter again; its slogan, two lines, changes with each
## ripple. No collision.
##
## R-71 (the author: "it does not look like a hologram"): seen as a projection -
## a beam's cone glowing up from the projector's lens, stripes running up it; his
## rim glowing, his middle clearer; broad scan bands running up him; a slight
## shake and a flicker; torn into shifted bands on a glitch (every 5-10 s). His
## slogan stands in his plane under him, over the projector, facing the camera,
## its letters thick and echoed in layers deeper and dimmer, under his shader.
##
## Psychosis (§8д.18): 40+ its round stops on the presenter - he freezes and his
## head follows the hero while he is in the room; 70+ (and the break) his glitch of static (task 57; was violet) comes every 1-2 s and some
## letters of the slogan turn to the glitch's signs.
##
## R-73: its slogan's panel leaned back to the camera SLOGAN_LEAN_DEG (a standing
## one read half as tall from the camera's 55 degrees), its letters 0.5 m.
##
## His figure (§8д.19): Exo Red from the author's Mixamo account, its colours gone
## under HOLO_CODE (only its shape and motion seen); without it (a clone with no
## art) a character of the game stands in. Built facing +Z - the camera - its
## projector at its origin.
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
## Task 27 (the lead): its lit lens on the projector's front, this share of its
## height up - on its top it stood in the slogan's lower line from the camera, a
## bright dot over a letter; the beam still rises from the top.
const LENS_UP := 0.4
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
## The presenter (R-72, §8д.19) and his gestures (§8д.15: a wave, the product shown
## with both hands, pointing, a thumbs-up); a character of the game and a clip of
## the hero's when his file is not there.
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
## The glasses: a visor this wide, at this share of the figure's height, leaned
## back to the camera as the slogan; turning slowly side to side (this far, this
## fast) - their front, «ГОРИЗОНТ» on it, always to the camera.
const GLASSES_WIDTH := 1.5
const GLASSES_UP := 0.62
const GLASSES_SWING := 0.75
const GLASSES_TURN := 1.2
## Task 27 (the author: «крупнее», then x1.4 and his variant (b)): the ads'
## products (all but the glasses) this many times their shapes' size; shown, they
## stand in the slogan's place - the slogan out while the product shows (GLASSES
## and RIPPLE_IN: GLASSES_SEC and a ripple, 3.5-4.5 s), the product's foot (the
## brand's name) where the slogan's foot is as the game's camera sees them
## (camera/pitch_deg; at the worst of its turn: a leaned product turned brings its
## foot forward, lower on the screen). The glasses («Горизонт») as they were: over
## the slogan, the slogan staying.
const PRODUCT_SCALE := 1.4
const CAMERA_PITCH_KEY := &"camera/pitch_deg"
const SWING_SAMPLES := 9
## Its slogans (§8д.15, R-72): two lines of 14 signs at most, the ad's. Rules
## §8н.13 (task 19): keys of the strings table, slogans() the words.
const SLOGANS: Array[StringName] = [
	&"HOLO_SLOGAN_1", &"HOLO_SLOGAN_2", &"HOLO_SLOGAN_3",
	&"HOLO_SLOGAN_4", &"HOLO_SLOGAN_5", &"HOLO_SLOGAN_6",
]
## The glasses' name on their visor (a key too).
const BRAND := &"HOLO_BRAND"
## Its letters' em (R-73: 0.5 m, 14 px at least from the game's camera); the
## slogans all narrowed alike as much as their widest needs to stand within WIDTH.
const SLOGAN_LETTER := 0.5
## R-73: its panel leaned back to the camera (30-35 degrees).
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
## Rules §8н.4 (task 19): the setting «мерцание неона» - 0: its light steady, no
## flicker (its glitches as they are).
const FLICKER_KEY := &"light/flicker"
## R-70, R-71: the wall it stands at; the floor under it (its slogan's width,
## centred on the projector); a way in no nearer than this.
const WALL_RUN := 1.2
const SLOGAN_FLOOR := Vector2(3.0, 1.2)
const ENTRY_CLEAR := 1.0
## No slogan before a door (R-70): the floor this deep into the room before its
## doorway, and this round the doorway.
const DOOR_FRONT := 1.0
const DOORWAY_CLEAR := 0.2
## Its slogans no wider than the floor under it.
const WIDTH := SLOGAN_FLOOR.x
## The head turning to the hero (40+): at most this far either way.
const HEAD_TURN_MAX_DEG := 75.0
const HEAD_TURN_SEC := 0.35
## Its colour (R-72): amber, its rim and beam a lighter amber - far from the hero's
## turquoise and the enemies' red, and under the allies' ochre (§8и.6: test_qa_colors'
## gold from hue 0.1 at saturation 0.6).
const TINT := Color(1.0, 0.62, 0.18)
const GLOW := Color(1.0, 0.75, 0.4)
## Its lens lit, hot and paler.
const LENS := Color(1.3, 1.05, 0.72)
## The projector's picture (a model of the props'): its brass and its lamps, the
## allies' ochre on it, turned the ad's amber (this hue) - PROJECTOR_PIXELS wide,
## made once.
const PROJECTOR_AMBER_HUE := 0.08
const PROJECTOR_PIXELS := 256
static var _projector_picture: Dictionary[Texture2D, Texture2D] = {}

const STATIC := preload("res://art/static_look.gd")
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
## Rules §8н.6 (task 19, the rooms' transitions): a TextMesh lays out its
## letters anew each time it is made (a slogan ~30 ms, the visor's name ~25 ms
## of a room's build) - each slogan and the name made once a run of the game, by
## its text, and shared (a hologram shows the one it needs; a torn slogan of a
## glitch keeps a mesh of its own).
static var _meshes: Dictionary[String, TextMesh] = {}

var seed: int = 0
## Task 27: the ad it shows (HoloAds; a room's dressing picks it by the seed,
## none another of the room shows) - «ГОРИЗОНТ» unless told.
var ad_id: String = HoloAds.HORIZON
## The ad's slogans' keys and the presenter's gesture for each (&"" any).
var _slogans: Array[StringName] = []
var _slogan_gestures: Array[StringName] = []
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


## A doorway `box` of `layout` (PlaceLook.doorways) on the floor, DOORWAY_CLEAR
## round it, and the floor before it DOOR_FRONT into the room from its wall
## (R-70: no slogan before a door).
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


## R-70: inside the room, on no assembly's spot (an obstacle), no doorway or the
## floor before it, hole or the shaft, no way in within ENTRY_CLEAR.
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
	_build_projector()
	_build_slogan()
	_build_figure()
	if String(HoloAds.of(ad_id)["product"]) == HoloAds.GLASSES:
		_build_glasses()
	else:
		_build_product(String(HoloAds.of(ad_id)["product"]))
	_build_beam()
	_phase_left = _rng.randf_range(PRESENTER_SEC.x, PRESENTER_SEC.y)
	_glitch_wait = _rng.randf_range(GLITCH_EVERY.x, GLITCH_EVERY.y)


func _build_projector() -> void:
	var scene := ObstacleLook.scene_of("holo_projector")
	var projector: Node3D
	if scene != null:
		projector = scene.instantiate() as Node3D
		projector.scale = Vector3.ONE * (PROJECTOR_HEIGHT / 0.7)
		projector.position = Vector3(0.0, PROJECTOR_HEIGHT * 0.5, 0.0)
		_amber_projector(projector)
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
	# Its lens lit (R-71), on its front to the camera (LENS_UP).
	var box := _local_box(projector)
	var lens := MeshInstance3D.new()
	lens.name = "Lens"
	var disc := CylinderMesh.new()
	disc.top_radius = LENS_RADIUS
	disc.bottom_radius = LENS_RADIUS
	disc.height = 0.02
	lens.mesh = disc
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = LENS
	lens.material_override = lit
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.rotation.x = PI * 0.5
	lens.position = Vector3(0.0, box.position.y + box.size.y * LENS_UP, box.end.z + 0.012)
	add_child(lens)


## The box of `node`'s meshes in this hologram's own space.
func _local_box(node: Node3D) -> AABB:
	var box := AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, PROJECTOR_HEIGHT, 0.6))
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for each in meshes:
		var mesh := each as MeshInstance3D
		if mesh.mesh == null:
			continue
		var to_here := Transform3D.IDENTITY
		var walker: Node = mesh
		while walker != null and walker != self:
			if walker is Node3D:
				to_here = (walker as Node3D).transform * to_here
			walker = walker.get_parent()
		var its := to_here * mesh.get_aabb()
		box = its if first else box.merge(its)
		first = false
	return box


## The projector's pictures turned amber (amber_picture()), its own materials left
## as they are.
static func _amber_projector(projector: Node3D) -> void:
	for mesh: MeshInstance3D in projector.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var base := mesh.get_active_material(surface) as StandardMaterial3D
			if base == null or base.albedo_texture == null:
				continue
			var picture := amber_picture(base.albedo_texture)
			if picture == null:
				continue
			var made := base.duplicate() as StandardMaterial3D
			made.albedo_texture = picture
			mesh.set_surface_override_material(surface, made)


## `source` PROJECTOR_PIXELS wide, its ochre and yellow (hue 0.085-0.18, as
## saturated as a lamp) turned PROJECTOR_AMBER_HUE - the ad's amber, not the
## allies' (§8и.6). Made once a picture; null when it cannot be read.
static func amber_picture(source: Texture2D) -> Texture2D:
	if _projector_picture.has(source):
		return _projector_picture[source]
	var image := source.get_image()
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	image.resize(PROJECTOR_PIXELS, roundi(float(PROJECTOR_PIXELS) * image.get_height() / image.get_width()), Image.INTERPOLATE_BILINEAR)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.h >= 0.085 and c.h <= 0.18 and c.s >= 0.4:
				image.set_pixel(x, y, Color.from_hsv(PROJECTOR_AMBER_HUE, c.s, c.v))
	image.generate_mipmaps()
	var made := ImageTexture.create_from_image(image)
	_projector_picture[source] = made
	return made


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
	# Task 27: every ad's slogans alike (the widest of them all within WIDTH).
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
	# R-71, R-73: in his plane, leaned back to the camera, its foot over the
	# projector, facing +Z (and up).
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


## How high its leaned slogan stands (R-73).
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


## One of his gestures, another than the last (§8д.15: their round 4-6 s); task
## 27: the one the ad's slogan shown now asks for (HoloAds) when it is there.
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


## The VR glasses «ГОРИЗОНТ» (§8д.15): a visor GLASSES_WIDTH wide, its bright
## front with the name on it, a thin strap round behind - Godot's geometry under
## its shader, where his chest is, leaned back to the camera.
func _build_glasses() -> void:
	glasses = Node3D.new()
	glasses.name = "Glasses"
	glasses.position = Vector3(0.0, feet_height() + HERO_HEIGHT * FIGURE_SCALE * GLASSES_UP, 0.0)
	glasses.visible = false
	projection.add_child(glasses)
	var tilt := Node3D.new()
	tilt.name = "Tilt"
	tilt.rotation.x = -deg_to_rad(SLOGAN_LEAN_DEG)
	glasses.add_child(tilt)
	var body := _hologram_material(1.0)
	var front := _hologram_material(1.6)
	var dim := _hologram_material(0.6)
	# The visor: rounded at its ends (a capsule along x, flat in depth).
	var visor := MeshInstance3D.new()
	visor.name = "Visor"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = GLASSES_WIDTH
	visor.mesh = capsule
	visor.rotation.z = PI * 0.5
	visor.scale = Vector3(1.0, 1.0, 0.55)
	visor.material_override = body
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt.add_child(visor)
	var plate := MeshInstance3D.new()
	plate.name = "Front"
	var box := BoxMesh.new()
	box.size = Vector3(GLASSES_WIDTH - 0.45, 0.4, 0.03)
	plate.mesh = box
	plate.position = Vector3(0.0, 0.0, 0.16)
	plate.material_override = front
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt.add_child(plate)
	var logo := MeshInstance3D.new()
	logo.name = "Name"
	# §8н.6: the name's mesh made once a run of the game (_meshes).
	var key := "brand " + Strings.of(BRAND)
	if not _meshes.has(key):
		var name_text := TextMesh.new()
		name_text.font = ThemeDB.fallback_font
		name_text.font_size = SLOGAN_FONT
		name_text.pixel_size = 0.22 / float(SLOGAN_FONT)
		# Flat: one face, culled from behind - with a depth its back face showed
		# through the clear visor, its letters as if mirrored (the lead's frame).
		name_text.depth = 0.0
		name_text.text = Strings.of(BRAND)
		_meshes[key] = name_text
	logo.mesh = _meshes[key]
	logo.position = Vector3(0.0, 0.0, 0.19)
	logo.material_override = _hologram_material(2.0)
	logo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt.add_child(logo)
	var strap := MeshInstance3D.new()
	strap.name = "Strap"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.64
	ring.outer_radius = 0.68
	strap.mesh = ring
	strap.position = Vector3(0.0, 0.0, -0.5)
	strap.scale = Vector3(1.1, 1.0, 1.0)
	strap.material_override = dim
	strap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt.add_child(strap)


## Task 27: the ad's product in the glasses' place and round (turning slowly,
## leaned back to the camera), Godot's geometry under the hologram's shader, the
## brand's name under it - the scriptwriter's shapes (holo_ads.json's _note):
## «ОБЕРЕГ» a square chip on a loop of cable, an amulet; a pillow with a socket and
## its cable; a plate with a plug on it and its cable; a volume knob turned to
## nought; a sun over three waves. «glasses» stays _build_glasses.
func _build_product(kind: String) -> void:
	glasses = Node3D.new()
	glasses.name = "Product"
	glasses.position = Vector3(0.0, feet_height() + HERO_HEIGHT * FIGURE_SCALE * GLASSES_UP, 0.0)
	glasses.visible = false
	projection.add_child(glasses)
	var tilt := Node3D.new()
	tilt.name = "Tilt"
	tilt.rotation.x = -deg_to_rad(SLOGAN_LEAN_DEG)
	tilt.scale = Vector3.ONE * PRODUCT_SCALE
	glasses.add_child(tilt)
	var body := _hologram_material(1.0)
	var front := _hologram_material(1.6)
	var dim := _hologram_material(0.6)
	var face := Vector3(PI * 0.5, 0.0, 0.0)
	match kind:
		"amulet_chip":
			_part(tilt, _box(Vector3(0.62, 0.62, 0.06)), Vector3.ZERO, Vector3.ZERO, body)
			_part(tilt, _box(Vector3(0.36, 0.36, 0.02)), Vector3(0.0, 0.0, 0.04), Vector3.ZERO, front)
			for i in 4:
				var y := -0.21 + i * 0.14
				_part(tilt, _box(Vector3(0.08, 0.04, 0.02)), Vector3(-0.29, y, 0.04), Vector3.ZERO, dim)
				_part(tilt, _box(Vector3(0.08, 0.04, 0.02)), Vector3(0.29, y, 0.04), Vector3.ZERO, dim)
			_part(tilt, _ring(0.3, 0.33), Vector3(0.0, 0.52, -0.02), face, dim, Vector3(1.0, 1.0, 1.35))
		"pillow_plug":
			var pillow := CapsuleMesh.new()
			pillow.radius = 0.3
			pillow.height = 1.2
			_part(tilt, pillow, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), body, Vector3(1.0, 1.0, 0.45))
			_part(tilt, _cylinder(0.1, 0.05), Vector3(0.32, 0.02, 0.14), face, front)
			_strand(tilt, [Vector3(0.32, 0.02, 0.16), Vector3(0.5, -0.25, 0.18), Vector3(0.45, -0.55, 0.15), Vector3(0.62, -0.7, 0.1)], dim)
		"plate_plug":
			_part(tilt, _cylinder(0.56, 0.04), Vector3.ZERO, face, body)
			_part(tilt, _ring(0.48, 0.52), Vector3(0.0, 0.0, 0.03), face, front)
			_part(tilt, _box(Vector3(0.22, 0.3, 0.1)), Vector3(0.0, 0.02, 0.08), Vector3.ZERO, front)
			for x: float in [-0.05, 0.05]:
				_part(tilt, _box(Vector3(0.03, 0.14, 0.03)), Vector3(x, 0.24, 0.08), Vector3.ZERO, dim)
			_strand(tilt, [Vector3(0.0, -0.13, 0.08), Vector3(0.1, -0.35, 0.1), Vector3(0.35, -0.5, 0.08), Vector3(0.6, -0.48, 0.05)], dim)
		"volume_knob":
			_part(tilt, _cylinder(0.4, 0.3), Vector3.ZERO, face, body)
			_part(tilt, _ring(0.4, 0.44), Vector3(0.0, 0.0, 0.16), face, front)
			# The notch turned to nought (down left), the scale's marks round it.
			var notch := deg_to_rad(-135.0)
			_part(tilt, _box(Vector3(0.05, 0.26, 0.03)), Vector3(sin(notch), cos(notch), 0.0) * 0.2 + Vector3(0.0, 0.0, 0.17), Vector3(0.0, 0.0, -notch), front)
			for i in 7:
				var angle := deg_to_rad(-135.0 + i * 45.0)
				_part(tilt, _box(Vector3(0.03, 0.08, 0.02)), Vector3(sin(angle), cos(angle), 0.0) * 0.55, Vector3(0.0, 0.0, -angle), dim if i > 0 else front)
		"sun_waves":
			_part(tilt, _cylinder(0.26, 0.04), Vector3(0.0, 0.3, 0.0), face, front)
			for w in 3:
				var points: Array[Vector3] = []
				for k in 13:
					var x := -0.66 + k * 0.11
					points.append(Vector3(x, -0.12 - w * 0.17 + 0.05 * sin(x * 9.0 + w), 0.0))
				_strand(tilt, points, body if w == 0 else dim)
	# Its brand under it, as the glasses wear their name.
	var brand := MeshInstance3D.new()
	brand.name = "Name"
	var key := "brand " + Strings.of(StringName(HoloAds.of(ad_id)["brand"]))
	if not _meshes.has(key):
		var name_text := TextMesh.new()
		name_text.font = ThemeDB.fallback_font
		name_text.font_size = SLOGAN_FONT
		name_text.pixel_size = 0.18 / float(SLOGAN_FONT)
		name_text.depth = 0.0
		name_text.text = Strings.of(StringName(HoloAds.of(ad_id)["brand"]))
		_meshes[key] = name_text
	brand.mesh = _meshes[key]
	brand.position = Vector3(0.0, -0.78, 0.05)
	brand.material_override = _hologram_material(2.0)
	brand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt.add_child(brand)
	# In the slogan's place: its foot (the worst of its turn) on the slogan's foot.
	glasses.position.y += product_foot_offset() / cos(_camera_pitch())


## Task 27: how far (m, up the game camera's screen) the slogan's foot is over the
## product's lowest point at the worst of its turn (GLASSES_SWING each way); 0: the
## product stands on the slogan's foot.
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


## Task 27 (the author's variant (b)): the slogan shows but while a product (not
## the glasses) shows in its place - GLASSES and the ripple back.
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
		var to_here := Transform3D.IDENTITY
		var walker: Node = mesh
		while walker != null and walker != self:
			if walker is Node3D:
				to_here = (walker as Node3D).transform * to_here
			walker = walker.get_parent()
		var box := mesh.get_aabb()
		for corner in 8:
			var point := to_here * box.get_endpoint(corner)
			var up := point.y * cos(pitch) - point.z * sin(pitch)
			span = Vector2(minf(span.x, up), maxf(span.y, up))
	return span


func _part(parent: Node3D, mesh: Mesh, at: Vector3, rotation_rad: Vector3, material: Material, scale_by: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.rotation = rotation_rad
	part.scale = scale_by
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


## A cable through `points`: thin tubes from each to the next.
func _strand(parent: Node3D, points: Array[Vector3], material: Material) -> void:
	for i in range(1, points.size()):
		var from := points[i - 1]
		var to := points[i]
		var tube := _cylinder(0.022, from.distance_to(to))
		var direction := (to - from).normalized()
		var part := _part(parent, tube, (from + to) * 0.5, Vector3.ZERO, material)
		if absf(direction.dot(Vector3.UP)) < 0.999:
			part.basis = Basis(Quaternion(Vector3.UP, direction))


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 24
	return cylinder


## A thin ring in its plane facing the camera.
static func _ring(inner: float, outer: float) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	return ring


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


## Its slogan's colour now: amber (R-72), the static's white on a glitch at 70+.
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


## R-71: a slight shake of the projection.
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
	# R-67: his drawn face to the hero - the turn his clip gives his head taken
	# away (HeadTurn aims the face itself), coming in over HEAD_TURN_SEC.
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
