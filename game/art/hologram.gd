## Rules §8д.15-19 (task 13, D-048): a hologram of the old power - tier 1's
## volunteer of order over his projector at a north wall, cold white and half
## clear (40-60 %), scan lines, a flicker, now and then a torn shift (every 5-10
## s); his gestures round; his slogan in glowing letters on the floor before the
## projector, two lines, changing every 6-8 s. No collision.
##
## Psychosis (§8д.18): 40+ he freezes and his head follows the hero while he is
## in the room; 70+ (and the break) his violet glitch comes every 1-2 s and some
## letters of the slogan turn to the glitch's signs.
##
## His figure is a stand-in until the author picks one of the lead's Mixamo
## characters (§8д.19): a character of the game with mixamorig bones, its colours
## gone under HOLO_CODE (only its shape and motion seen), on a clip of the
## author's Mixamo set. Built facing +Z - the camera - its projector at its
## origin, its slogan on the floor before it, SLOGAN_SHIFT to a side.
##
## Its place (R-70, rules §8д.17): a run of a north or a side wall WALL_RUN long
## (not before a door, over the shaft, within ENTRY_CLEAR of a way in), it standing
## PROJECTOR_OUT off it facing the camera, out of the room's south third; its
## slogan's floor (SLOGAN_FLOOR) before it free - no assembly's spot, doorway,
## hole or way in - its slogan up to SLOGAN_SHIFT_MAX to a side.
class_name Hologram
extends Node3D

const CHANCE_KEY := &"holo/chance"
const CHANCE := 0.6
## The figure 1.4 times the hero's height (R-68), over the projector.
const HERO_HEIGHT := 1.8
const FIGURE_SCALE := 1.4
const PROJECTOR_HEIGHT := 0.55
const PROJECTOR_OUT := 0.65
## The stand-in figure and its gestures till the author's choice (§8д.19).
const STAND_IN := &"shooter"
const GESTURE_CLIP := "res://art/characters/hero/anims/mixamo/idle_fight.fbx"
const GESTURE_LIBRARY := &"holo"
## Its slogans (§8д.16): two lines of 14 signs at most, letters 0.35 m or more.
const SLOGANS: Array[String] = [
	"СОБЛЮДАЙТЕ\nПОРЯДОК", "НЕ ДОПУСКАЙТЕ\nПРАВОНАРУШЕНИЙ", "СООБЩАЙТЕ\nО ПОСТОРОННИХ",
	"ПОСТОРОННИМ\nВХОД ВОСПРЕЩЁН", "БЕРЕГИТЕ\nОБЩЕЕ ИМУЩЕСТВО", "ТИШИНА\nПОСЛЕ 23:00",
]
const SLOGAN_EVERY := Vector2(6.0, 8.0)
const SLOGAN_LETTER := 0.42
## Never smaller than this (§8д.16), as wide as its place otherwise.
const SLOGAN_LETTER_MIN := 0.35
const SLOGAN_FONT := 64
## The slogan's middle this far before the projector, on the floor.
const SLOGAN_OUT := 1.0
## The signs a glitched letter turns to (70+).
const GLITCH_SIGNS := "#%*/=?"
const GLITCH_LETTER_SHARE := 0.3
## Its torn shift: every this many seconds (calm, 70+), this long.
const GLITCH_EVERY := Vector2(5.0, 10.0)
const GLITCH_EVERY_HIGH := Vector2(1.0, 2.0)
const GLITCH_SEC := 0.2
const ALPHA := 0.5
## R-70: the wall it stands at, the floor its slogan takes before it (from
## SLOGAN_FLOOR_FROM in front of the projector), how far to a side the slogan
## may lie, a way in no nearer than this.
const WALL_RUN := 1.2
const SLOGAN_FLOOR := Vector2(3.0, 1.2)
const SLOGAN_FLOOR_FROM := 0.4
const SLOGAN_SHIFT_MAX := 1.0
const ENTRY_CLEAR := 1.0
## The slogans no wider than its floor.
const WIDTH := SLOGAN_FLOOR.x
## The head turning to the hero (40+): at most this far either way.
const HEAD_TURN_MAX_DEG := 75.0
const HEAD_TURN_SEC := 0.35

const HOLO_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform float alpha = 0.5;
uniform float glitch = 0.0;
uniform float violet = 0.0;
varying float height;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	VERTEX.x += glitch * 0.09 * sin(height * 37.0 + TIME * 61.0);
}
void fragment() {
	float scan = 0.6 + 0.4 * step(0.45, fract(height * 13.0 - TIME * 1.6));
	float flicker = 0.85 + 0.15 * step(0.3, hash(floor(TIME * 14.0)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 colour = mix(tint.rgb, glitch_tint.rgb, violet);
	ALBEDO = colour * (1.1 + rim * 0.6 + glitch * 0.5);
	ALPHA = clamp(alpha * scan * flicker + rim * 0.25, 0.0, 0.85);
}
"""

static var _shader: Shader
static var _gestures: Dictionary = {}

var seed: int = 0
## Where along +X its slogan lies off its middle (R-70: up to SLOGAN_SHIFT_MAX).
var slogan_shift: float = 0.0
## A test's psychosis level (0, 1 at 40+, 2 at 70+); -1: the run's own.
var level_override: int = -1
var figure: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var slogan: Label3D
var material: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _slogan_at: int = 0
var _slogan_left: float = 0.0
var _glitch_wait: float = 0.0
var _glitch_left: float = 0.0
var _head_turn: float = 0.0
var _turner: HeadTurn
var _frozen: bool = false


static func chance() -> float:
	return Tuning.f(CHANCE_KEY, CHANCE)


## R-70: the places in `layout` it may stand at along `mount` (a run of a north or
## a side wall): [{at: its projector's point on the floor, shift: its slogan's,
## wall: the point of the wall behind it}], `step` apart.
static func spots_on(layout: RoomLayout, mount: Dictionary, holes: Array[Rect2], doors: Array[AABB], step: float = 0.25) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var side := StringName(mount.get("side", &""))
	if not [RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(side) or float(mount.get("width", 0.0)) < WALL_RUN:
		return out
	var inward: Vector2 = mount["inward"]
	var along := Vector2(inward.y, -inward.x)
	var half := float(mount["width"]) * 0.5 - WALL_RUN * 0.5
	var offset := -half
	while offset <= half + 0.001:
		var wall: Vector2 = (mount["at"] as Vector2) + along * offset
		var at := wall + inward * PROJECTOR_OUT
		offset += step
		# Out of the room's south third.
		if at.y > layout.size.y * 0.5 - layout.size.y / 3.0:
			continue
		var near := false
		for entry in layout.entry_points:
			near = near or entry.distance_to(wall) < ENTRY_CLEAR + WALL_RUN * 0.5
		if near:
			continue
		for shift: float in [0.0, -0.5, 0.5, -SLOGAN_SHIFT_MAX, SLOGAN_SHIFT_MAX]:
			if floor_free(layout, slogan_floor(at, shift), holes, doors):
				out.append({"at": at, "shift": shift, "wall": wall})
				break
	return out


## The floor its slogan takes, it standing at `at` with its slogan `shift` aside.
static func slogan_floor(at: Vector2, shift: float) -> Rect2:
	return Rect2(at.x + shift - SLOGAN_FLOOR.x * 0.5, at.y + SLOGAN_FLOOR_FROM, SLOGAN_FLOOR.x, SLOGAN_FLOOR.y)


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
	_build_projector()
	_build_figure()
	_build_slogan()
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


func _build_figure() -> void:
	var model := ArtModel.load_scene(ArtModel.character_path(STAND_IN))
	if model == null:
		return
	figure = Node3D.new()
	figure.name = "Figure"
	add_child(figure)
	figure.add_child(model)
	skeleton = ArtModel.skeleton_of(model)
	animation_player = ArtModel.animation_player_of(model)
	# As a character's look sizes its model (the skin's own offset counted).
	var tall := ArtModel.bounds(model).size.y
	if tall > 0.01:
		model.scale = Vector3.ONE * (HERO_HEIGHT * FIGURE_SCALE / tall)
	figure.position = Vector3(0.0, PROJECTOR_HEIGHT, 0.0)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = HOLO_CODE
	material = ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter(&"tint", NeonLook.COLD)
	material.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	material.set_shader_parameter(&"alpha", ALPHA)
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


func _build_slogan() -> void:
	slogan = Label3D.new()
	slogan.name = "Slogan"
	_slogan_at = _rng.randi_range(0, SLOGANS.size() - 1)
	slogan.text = SLOGANS[_slogan_at]
	slogan.font_size = SLOGAN_FONT
	slogan.pixel_size = slogan_pixel_size()
	slogan.modulate = Color(NeonLook.COLD.r * 2.0, NeonLook.COLD.g * 2.0, NeonLook.COLD.b * 2.0)
	slogan.outline_size = 0
	slogan.shaded = false
	slogan.double_sided = false
	slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Flat on the floor before the projector, read from the camera over it.
	slogan.rotation.x = -PI * 0.5
	slogan.position = Vector3(slogan_shift, 0.03, SLOGAN_OUT)
	add_child(slogan)


func _process(delta: float) -> void:
	var level := _level()
	_tick_slogan(delta, level)
	_tick_glitch(delta, level)
	_tick_head(delta, level)


func _tick_slogan(delta: float, level: int) -> void:
	_slogan_left -= delta
	if _slogan_left <= 0.0:
		_slogan_left = _rng.randf_range(SLOGAN_EVERY.x, SLOGAN_EVERY.y)
		_slogan_at = (_slogan_at + 1 + _rng.randi_range(0, SLOGANS.size() - 2)) % SLOGANS.size()
		slogan.text = SLOGANS[_slogan_at]
	if level >= 2 and _glitch_left > 0.0:
		slogan.text = glitched(SLOGANS[_slogan_at], _rng)
	elif slogan.text != SLOGANS[_slogan_at]:
		slogan.text = SLOGANS[_slogan_at]


## The slogans' size: their widest line no wider than the hologram's place,
## letters SLOGAN_LETTER_MIN high at the least.
static func slogan_pixel_size() -> float:
	var font := ThemeDB.fallback_font
	var widest := 0.0
	for text in SLOGANS:
		for line in text.split("\n"):
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, SLOGAN_FONT).x)
	var size := SLOGAN_LETTER / float(SLOGAN_FONT)
	if widest * size > WIDTH:
		size = WIDTH / widest
	return maxf(size, SLOGAN_LETTER_MIN / float(SLOGAN_FONT))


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
	if material != null:
		material.set_shader_parameter(&"glitch", 1.0 if on else 0.0)
		material.set_shader_parameter(&"violet", 1.0 if on and level >= 2 else 0.0)
	var colour := Palette.GLITCH if on and level >= 2 else NeonLook.COLD
	slogan.modulate = Color(colour.r * 2.0, colour.g * 2.0, colour.b * 2.0)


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
