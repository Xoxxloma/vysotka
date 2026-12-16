## The brute's armour (rules §8в.13, task 10; only in the drum's loop, Guards):
## while it holds, the fists (the punches and the strong strike) deal it
## `brute/armor_fist_scale` of their damage. It breaks, never to come back:
## - by a shot of the drum that touched the brute (its damage, push or stun;
##   a screen's discharge) - CAUSE_SHOT;
## - by a hazard the hero knocked it into (CAUSE_HAZARD): it touches a
##   switchboard, a pipe, a barrel or a gas cylinder (as they touch a body,
##   EnvTarget.touches) or the point of its body along the push is over the
##   gallery's edge or a pit, while it goes faster than the wall's threshold
##   (§2.15: `enemy/wall_slam_speed` times its knockback scale, 1.5 m/s) on a
##   push of the hero's - even when the hazard does not hurt it (§2.17);
## - by the fists (rules §8яд.5, the author's task 25, section 5) - CAUSE_FISTS:
##   `brute/armor_hits` 10 blows of the fists counted on it break it. A swing
##   counts once on it (one hit a swing an enemy: Fists, Strike); the strong
##   strike counts `brute/armor_strike_hits` 3, charged or not (the lead: a
##   charged one's shot breaks it anyway, a shot at the hero himself does not).
##   At `brute/armor_crack_1` 5 and `brute/armor_crack_2` 8 counted the plates
##   crack - dark cracks over the steel, white sparks bursting and then
##   trickling (no signal colour, §8яд.5в); at the second the bracer and a pad
##   hang askew. The count is the 10 cells of its health bar (§8яд.5,
##   EnemyHealthBar): cells_left().
## The loader's armour (§8яд.5б, the critic) is in front only: a blow of the
## fists from outside `loader/armor_arc_deg` 180° of its facing lands whole and
## is not counted; a shot or a hazard breaks it from any side.
##
## Seen (rules §8г.7, the author: «пластины отдельно да», «с ржавчиной»): five
## riveted steel plates of their own model (PLATES_MODEL, 90c1e0e) on the bones
## of the brute - the chest and the belly on its spine, the shoulders' pads on
## its arms, the bracer on its left forearm (the right is the piston); sized by
## the brute's shoulders. A blow of the fists flashes them; broken, they come
## off the bones and fly as wreckage, lie, and are gone in FLY_SEC. Without
## the brute's model the plates sit on its capsule; without the plates' model,
## grey boards stand in.
class_name BruteArmor
extends Node3D

const PLATES_MODEL := "res://art/characters/brute/armor/plates.glb"
## Each plate: the node of PLATES_MODEL, its bone, where on it (world metres:
## forward along the brute's facing, up, out from the brute's middle; along:
## the share of the way to `to`, a bone further down the limb).
const PLATES: Array[Dictionary] = [
	{"node": "plate_chest", "bone": "mixamorig_Spine2", "forward": 0.3, "up": 0.08, "out": 0.0},
	{"node": "plate_belly", "bone": "mixamorig_Spine1", "forward": 0.3, "up": -0.05, "out": 0.0},
	{"node": "plate_shoulder_r", "bone": "mixamorig_RightArm", "forward": 0.0, "up": 0.1, "out": 0.06},
	{"node": "plate_shoulder_l", "bone": "mixamorig_LeftArm", "forward": 0.0, "up": 0.1, "out": 0.06},
	{"node": "plate_forearm_l", "bone": "mixamorig_LeftForeArm", "to": "mixamorig_LeftHand", "along": 0.5, "forward": 0.0, "up": 0.0, "out": 0.08},
]
## The plates' model is this wide across its shoulders' pads; on a brute it is
## FIT times the span of its arms' bones.
const MODEL_SPAN := 0.66
const FIT := 1.15
## Without a model: the plates at these heights on the capsule's front (its -Z
## faces the brute's facing, Enemy.face) and shoulders, this big.
const CAPSULE_AT: Array[Vector3] = [Vector3(0.0, 1.35, -0.42), Vector3(0.0, 0.95, -0.42), Vector3(-0.42, 1.65, 0.0), Vector3(0.42, 1.65, 0.0), Vector3(0.5, 1.0, -0.1)]
const CAPSULE_SCALE := 1.6
## The plates' steel read from the camera above in the tier's dark (the concept:
## grey steel, brown rust; the lead: steel reads by its glints, not a fill): its
## picture a little lighter, a metal, and a cold grey rim at its edges (Fresnel,
## no signal colour) so a plate shows on the dark floor by its edge.
const BRIGHT := 1.1
const METALLIC := 0.6
const ROUGHNESS := 0.45
const RIM := Color(0.62, 0.64, 0.66)
const STEEL_META := &"armor_steel"
## Task 64.12: a plate's own size on the bones (the meta of each plate).
const SIZE_META := &"armor_size"
const RIM_POWER := 3.0
const RIM_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 rim : source_color = vec4(0.62, 0.64, 0.66, 1.0);
uniform float power = 3.0;
void fragment() {
	ALBEDO = rim.rgb * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
}
"""
## A stand-in board without the plates' model (no signal colour, §10.8).
const COLOR := Color(0.64, 0.68, 0.74)
const BOARD := Vector3(0.4, 0.3, 0.06)
## A blow of the fists: the plates flash white for Guards.FLASH_SEC.
const FLASH := Color(1.0, 1.0, 1.0, 0.55)
## The edge or a pit is touched by the point of the body this far past it along the push.
const EDGE_REACH := 0.1
## Frames to wait for the model's skeleton (CharacterVisual loads it).
const MODEL_WAIT_FRAMES := 20
## Broken: the plates fly off this fast, up and out, fall, lie, and are gone in
## FLY_SEC, fading over its last FADE_SEC (the lead: 3-4 s).
const FLY_SPEED := 4.0
const FLY_UP := 3.0
const FLY_SEC := 3.5
const FADE_SEC := 0.5
const GRAVITY := 12.0
const SPIN := 9.0
const FLOOR_Y := 0.05
## §8яд.5: the cracks - dark lines (no signal colour) over the steel, a picture
## of CRACK_SIZE px drawn once a stage, laid on each plate in its own space
## (triplanar, CRACK_REPEAT times a metre); the second stage's denser and wider.
const CRACK_SIZE := 256
const CRACK_COLOR := Color(0.03, 0.03, 0.035, 0.92)
const CRACK_EDGE := Color(0.85, 0.87, 0.9, 0.35)
const CRACK_REPEAT := 2.2
## Per stage: cracks, their width in px, steps of each, the seed of the picture.
const CRACK_LINES: Array[int] = [0, 5, 11]
const CRACK_WIDTH: Array[int] = [0, 9, 13]
const CRACK_STEPS := 14
const CRACK_SEEDS: Array[int] = [0, 2509, 2508]
## The steel darker with each stage.
const CRACK_DARKEN: Array[float] = [1.0, 0.82, 0.66]
## The second stage: the bracer and the right pad hang askew (degrees, metres down).
const ASKEW_DEG := 24.0
const ASKEW_DROP := 0.04
## The sparks (white, §8яд.5в): a burst as a stage comes, then a pop every
## TRICKLE_SEC of the stage, from the chest plate.
const SPARK_COLOR := Color(1.0, 1.0, 1.0)
const SPARK_SIZE := 0.035
const SPARK_BURST: Array[int] = [0, 26, 40]
const TRICKLE_SEC: Array[float] = [0.0, 1.3, 0.55]
const TRICKLE_AMOUNT: Array[int] = [0, 3, 5]
const SPARK_SPEED := 4.5
const SPARK_GRAVITY := 14.0
const SPARK_LIFE := 0.55
## Without the model: the sparks this high on the capsule.
const SPARK_Y := 1.3

static var _model_scene: PackedScene
static var _rim: ShaderMaterial
## The cracks' overlays, a stage each (index 1, 2), made once.
static var _crack_overlays: Array[StandardMaterial3D] = []

var _brute: Enemy
var _intact: bool = true
var _plates: Array[Node3D] = []
var _flying: Array[Dictionary] = []
var _waited: int = 0
var _on_bones: bool = false
var _on_capsule: bool = false
var _flash: StandardMaterial3D
var _word: Label3D
var _word_left: float = 0.0
var _flash_left: float = 0.0
## §8яд.5: the blows of the fists counted on it, and its cracks' stage (0-2).
var _hits: int = 0
var _stage: int = 0
var _trickle: CPUParticles3D
## The share of its steel's colour left by the cracks (CRACK_DARKEN).
var _darkened: float = 1.0


## Puts the armour on `brute` (in its _ready, its Health there).
static func attach(brute: Enemy) -> BruteArmor:
	var armor := BruteArmor.new()
	armor.name = "Armor"
	armor._brute = brute
	# Under the body that turns to its facing: the capsule's plates turn with it.
	(brute.visual if brute.visual != null else brute).add_child(armor)
	brute.add_guard(armor)
	return armor


func _ready() -> void:
	Guards.register()
	_flash = StandardMaterial3D.new()
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash.albedo_color = FLASH
	for entry: Dictionary in PLATES:
		var plate := _plate(String(entry["node"]))
		plate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(plate)
		_plates.append(plate)
		plate.visible = false


func is_intact() -> bool:
	return _intact


## The plates still on it (tests, the probe).
func plates() -> Array[Node3D]:
	return _plates.filter(func(plate: Node3D) -> bool: return is_instance_valid(plate))


## Rules §8г.7: the sheen of 8a's stand-in is gone with the plates' model.
func sheen() -> Array[MeshInstance3D]:
	return [] as Array[MeshInstance3D]


func is_shining() -> bool:
	return false


## True while the plates sit on the bones of the model.
func on_bones() -> bool:
	return _on_bones


## Health.pre_hit of its brute: the fists x `brute/armor_fist_scale` while it
## holds, each blow counted (§8яд.5: the last one breaks it, itself cut); a
## shot of the drum breaks it (its own damage whole). The loader's back is bare.
func guard_hit(hit: HitInfo) -> bool:
	if not _intact:
		return true
	if Guards.is_shot(hit):
		break_now(Guards.shot_cause(hit))
		return true
	if Guards.is_fist(hit) and covers(hit):
		hit.amount *= maxf(Guards.tuned(&"brute/armor_fist_scale"), 0.0)
		_count(strike_count() if hit.tag == Strike.TAG else 1)
		if _intact:
			_clank()
	return true


## §8яд.5б: whether the armour takes `hit` - the brute's all round; the
## loader's from within `loader/armor_arc_deg` of its facing only (where the
## blow comes from: its source, else against its direction; neither - in front).
func covers(hit: HitInfo) -> bool:
	if not is_instance_valid(_brute) or not (_brute is Loader):
		return true
	var from := Vector3.ZERO
	if is_instance_valid(hit.source) and hit.source is Node3D:
		from = Enemy.flat((hit.source as Node3D).global_position - _brute.global_position)
	if from.length_squared() < 0.0001:
		from = -Enemy.flat(hit.direction)
	var facing := Enemy.flat(_brute.facing)
	if from.length_squared() < 0.0001 or facing.length_squared() < 0.0001:
		return true
	var half := deg_to_rad(clampf(Guards.tuned(&"loader/armor_arc_deg"), 0.0, 360.0)) * 0.5
	return facing.normalized().angle_to(from.normalized()) <= half + 0.0001


## §8яд.5: the blows that break it (`brute/armor_hits`, at least 1) - its bar's cells.
func hits_to_break() -> int:
	return maxi(roundi(Guards.tuned(&"brute/armor_hits")), 1)


## What a strong strike counts (`brute/armor_strike_hits`).
func strike_count() -> int:
	return maxi(roundi(Guards.tuned(&"brute/armor_strike_hits")), 0)


## The blows of the fists counted on it so far.
func hits() -> int:
	return _hits


## The cells of its bar still lit: the blows it still holds; none once broken.
func cells_left() -> int:
	return clampi(hits_to_break() - _hits, 0, hits_to_break()) if _intact else 0


## Its cracks: 0 none, 1 from `brute/armor_crack_1`, 2 from `brute/armor_crack_2`.
func crack_stage() -> int:
	return _stage


## True while its cracks spark (a stage on, not broken).
func is_sparking() -> bool:
	return is_instance_valid(_trickle) and _trickle.emitting


## `count` more blows of the fists: a crack's stage as its count comes, broken
## at `brute/armor_hits`.
func _count(count: int) -> void:
	_hits += maxi(count, 0)
	if _hits >= hits_to_break():
		break_now(Guards.CAUSE_FISTS)
		return
	var stage := 0
	if _hits >= roundi(Guards.tuned(&"brute/armor_crack_2")):
		stage = 2
	elif _hits >= roundi(Guards.tuned(&"brute/armor_crack_1")):
		stage = 1
	if stage > _stage:
		_stage = stage
		_crack()


## A blow of the fists on the armour: the plates flash, «БРОНЯ» over it (the eye pass of task 10).
func _clank() -> void:
	_flash_left = Guards.FLASH_SEC
	_overlay(_flash)
	if not is_instance_valid(_word) and is_instance_valid(_brute):
		_word = Guards.make_word(_brute, Strings.of(Guards.ARMOR_WORD))
	if is_instance_valid(_word):
		_word.text = Guards.word_for(Guards.ARMOR)
		_word.visible = true
	_word_left = Guards.WORD_SEC


## True while the plates flash.
func is_flashing() -> bool:
	return _flash_left > 0.0


## True while «БРОНЯ» stands over it.
func is_word_shown() -> bool:
	return is_instance_valid(_word) and _word.visible


## The word over it now ("" when none stands).
func word_text() -> String:
	return _word.text if is_word_shown() else ""


## §8яд.5: a stage of cracks came - the cracks over the plates, the steel
## darker, a burst of sparks and their trickle; the second stage sets the
## bracer and the right pad askew.
func _crack() -> void:
	var was := _darkened
	_darkened = CRACK_DARKEN[_stage]
	var ratio := _darkened / maxf(was, 0.01)
	for plate in plates():
		for node in plate.find_children("*", "MeshInstance3D", true, false) + ([plate] if plate is MeshInstance3D else []):
			var mesh := node as MeshInstance3D
			if not mesh.has_meta(STEEL_META):
				continue
			for steel: Variant in mesh.get_meta(STEEL_META):
				var material := steel as StandardMaterial3D
				if material != null:
					material.albedo_color = Color(material.albedo_color.r * ratio, material.albedo_color.g * ratio, material.albedo_color.b * ratio, material.albedo_color.a)
	if _flash_left <= 0.0:
		_overlay(_rest_overlay())
	if _stage >= 2:
		_askew()
	_burst(SPARK_BURST[_stage])
	_trickle_on()


## The plates' overlay at rest: the cracks of its stage, or none.
func _rest_overlay() -> Material:
	return crack_overlay(_stage) if _stage > 0 else null


## The cracks' overlay of `stage` (1, 2): see-through dark lines, laid on the
## plate in its own space.
static func crack_overlay(stage: int) -> StandardMaterial3D:
	if _crack_overlays.is_empty():
		_crack_overlays.append(null)
		_crack_overlays.append(_make_crack_overlay(1))
		_crack_overlays.append(_make_crack_overlay(2))
	return _crack_overlays[clampi(stage, 1, 2)]


static func _make_crack_overlay(stage: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = ImageTexture.create_from_image(_crack_image(stage))
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * CRACK_REPEAT
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material


## The cracks of `stage` drawn: CRACK_LINES lines wandering from random points,
## each with a light edge on one side (a lip of the broken steel), wrapping
## round the picture's edges so it tiles.
static func _crack_image(stage: int) -> Image:
	var image := Image.create(CRACK_SIZE, CRACK_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = CRACK_SEEDS[stage]
	# Each stroke [from, to, width]; the lips are drawn first, the dark over them.
	var strokes: Array[Array] = []
	for line in CRACK_LINES[stage]:
		var at := Vector2(rng.randf() * CRACK_SIZE, rng.randf() * CRACK_SIZE)
		var heading := rng.randf() * TAU
		var thick := float(CRACK_WIDTH[stage])
		for step in CRACK_STEPS:
			heading += rng.randf_range(-0.6, 0.6)
			var length := rng.randf_range(8.0, 22.0)
			var next := at + Vector2.from_angle(heading) * length
			strokes.append([at, next, thick])
			# A branch now and then, thinner.
			if rng.randf() < 0.25:
				var side := heading + rng.randf_range(0.7, 1.3) * (1.0 if rng.randf() < 0.5 else -1.0)
				strokes.append([next, next + Vector2.from_angle(side) * length * 0.8, maxf(thick * 0.55, 2.0)])
			at = next
			thick = maxf(thick * 0.92, 2.0)
	for lip in [true, false]:
		for stroke: Array in strokes:
			_stroke(image, stroke[0], stroke[1], stroke[2], lip)
	image.generate_mipmaps()
	return image


## A stroke from `a` to `b`, `width` px (the dark), or its lip (`lip`: 2 px
## beside it, light) - in squares of Image.fill_rect, wrapped round the edges.
static func _stroke(image: Image, a: Vector2, b: Vector2, width: float, lip: bool) -> void:
	var steps := maxi(ceili(a.distance_to(b) / 2.0), 1)
	var normal := (b - a).orthogonal().normalized()
	var half := maxi(int(width * 0.5), 1)
	for i in steps + 1:
		var at := a.lerp(b, float(i) / float(steps))
		if lip:
			_square(image, at + normal * (width * 0.5 + 1.0), 1, CRACK_EDGE)
		else:
			_square(image, at, half, CRACK_COLOR)


## A square of `half` round `at`, wrapped round the picture's edges.
static func _square(image: Image, at: Vector2, half: int, color: Color) -> void:
	var x := posmod(int(at.x) - half, CRACK_SIZE)
	var y := posmod(int(at.y) - half, CRACK_SIZE)
	var side := half * 2 + 1
	for dx: int in [0, -CRACK_SIZE]:
		for dy: int in [0, -CRACK_SIZE]:
			var rect := Rect2i(x + dx, y + dy, side, side).intersection(Rect2i(0, 0, CRACK_SIZE, CRACK_SIZE))
			if rect.has_area():
				image.fill_rect(rect, color)


## The second stage: the bracer turned on its bone and the right pad dropped.
func _askew() -> void:
	for plate in plates():
		if plate.name == &"plate_forearm_l":
			plate.rotate_object_local(Vector3.FORWARD, deg_to_rad(ASKEW_DEG))
		elif plate.name == &"plate_shoulder_r":
			plate.rotate_object_local(Vector3.RIGHT, deg_to_rad(-ASKEW_DEG * 0.6))
			plate.global_position += Vector3.DOWN * ASKEW_DROP


## Where its sparks fly from: the chest plate, else the capsule's chest.
func _spark_point() -> Vector3:
	for plate in plates():
		if plate.name == &"plate_chest" and plate.is_inside_tree():
			return plate.global_position
	return (_brute.global_position if is_instance_valid(_brute) else global_position) + Vector3.UP * SPARK_Y


## A burst of `amount` white sparks from the chest, gone in SPARK_LIFE.
func _burst(amount: int) -> void:
	if amount <= 0 or not is_inside_tree():
		return
	var sparks := _sparks(amount, SPARK_LIFE)
	sparks.name = "CrackSparks"
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	var root: Node = get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	if root == null:
		root = _brute.get_parent() if is_instance_valid(_brute) and _brute.get_parent() != null else get_tree().root
	root.add_child(sparks)
	sparks.global_position = _spark_point()
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


## The trickle of its stage: a pop of a few sparks every TRICKLE_SEC, riding the chest.
func _trickle_on() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_trickle):
		_trickle.queue_free()
	_trickle = _sparks(TRICKLE_AMOUNT[_stage], TRICKLE_SEC[_stage])
	_trickle.name = "CrackTrickle"
	_trickle.explosiveness = 1.0
	var chest: Node3D = null
	for plate in plates():
		if plate.name == &"plate_chest":
			chest = plate
	if chest != null:
		chest.add_child(_trickle)
	else:
		add_child(_trickle)
		_trickle.global_position = _spark_point()
	_trickle.emitting = true


## White sparks (no signal colour, §8яд.5в): out and up from a point, falling.
func _sparks(amount: int, lifetime: float) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.amount = maxi(amount, 1)
	sparks.lifetime = maxf(lifetime, 0.05)
	sparks.local_coords = false
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = SPARK_SPEED * 0.5
	sparks.initial_velocity_max = SPARK_SPEED
	sparks.gravity = Vector3.DOWN * SPARK_GRAVITY
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.2
	var dot := BoxMesh.new()
	dot.size = Vector3.ONE * SPARK_SIZE
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = SPARK_COLOR
	dot.material = white
	sparks.mesh = dot
	sparks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return sparks


## Breaks it by `cause`: the plates fly off, Events.guard_broken.
func break_now(cause: StringName) -> void:
	if not _intact:
		return
	_intact = false
	_flash_left = 0.0
	# The wreckage keeps its cracks; the trickle stops.
	_overlay(_rest_overlay())
	if is_instance_valid(_trickle):
		_trickle.emitting = false
	_fly_off()
	if is_instance_valid(_word):
		_word.visible = false
	_word_left = 0.0
	Events.guard_broken.emit(_brute, Guards.ARMOR, cause)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if _intact and not _on_bones and not _on_capsule:
		_waited += 1
		_to_bones()
		if not _on_bones and _waited >= MODEL_WAIT_FRAMES:
			_to_capsule()
	if _intact:
		_keep_steel()
		_keep_size()
	_tick_flying(delta)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		if _flash_left <= 0.0:
			_overlay(_rest_overlay())
	if _word_left > 0.0:
		_word_left = maxf(_word_left - delta, 0.0)
		if _word_left <= 0.0 and is_instance_valid(_word):
			_word.visible = false


func _physics_process(_delta: float) -> void:
	if _intact and is_instance_valid(_brute) and _brute.is_active() and _knocked_into_hazard():
		break_now(Guards.CAUSE_HAZARD)


## §8в.13: on a push of the hero's, faster than the wall's threshold, it touches
## a hazard, or the point of its body along the push is over an edge or a pit.
func _knocked_into_hazard() -> bool:
	var push := _brute.knockback_velocity()
	var threshold := _brute.tune(&"enemy/wall_slam_speed") * _brute.tune(&"brute/knockback_scale")
	if push.length() <= threshold:
		return false
	var by := _brute.pushed_by()
	if by == null or not by.is_in_group(&"player"):
		return false
	for target in EnvTargets.targets(_brute):
		if target.touches(_brute):
			return true
	var arena := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if arena == null:
		return false
	# The edge's body holds a walker at its line (Arena: the pit's rail): the
	# point is looked for EDGE_REACH past the body, so a body against it touches.
	var ahead := _brute.global_position + Enemy.flat(push).normalized() * (_brute.body_radius + EDGE_REACH)
	return arena.drop_at(ahead)


## The plate `name` of PLATES_MODEL (its origin in its middle, facing +Z), or a
## grey board without the model.
func _plate(name: String) -> Node3D:
	if _model_scene == null and ResourceLoader.exists(PLATES_MODEL):
		_model_scene = load(PLATES_MODEL) as PackedScene
	if _model_scene != null:
		var model := _model_scene.instantiate()
		var found := model.find_child(name, true, false) as Node3D
		if found != null:
			var plate := Node3D.new()
			plate.name = name
			var piece := found.duplicate() as Node3D
			piece.transform = Transform3D.IDENTITY
			plate.add_child(piece)
			for node in plate.find_children("*", "MeshInstance3D", true, false):
				_steel(node as MeshInstance3D)
			if piece is MeshInstance3D:
				_steel(piece as MeshInstance3D)
			model.free()
			return plate
		model.free()
	var board := MeshInstance3D.new()
	board.name = name
	var box := BoxMesh.new()
	box.size = BOARD
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR
	steel.metallic = 0.4
	steel.roughness = 0.5
	box.material = steel
	board.mesh = box
	return board


## Its steel a little lighter, a metal with its cold rim, its rust's picture kept.
static func _steel(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	for surface in mesh.mesh.get_surface_count():
		var source := mesh.get_active_material(surface) as BaseMaterial3D
		var steel := StandardMaterial3D.new()
		if source != null:
			steel.albedo_texture = source.albedo_texture
			steel.albedo_color = source.albedo_color
		steel.albedo_color = Color(steel.albedo_color.r * BRIGHT, steel.albedo_color.g * BRIGHT, steel.albedo_color.b * BRIGHT, 1.0)
		steel.metallic = METALLIC
		steel.roughness = ROUGHNESS
		steel.next_pass = _rim_material()
		mesh.set_surface_override_material(surface, steel)
	var kept: Array[Material] = []
	for surface in mesh.mesh.get_surface_count():
		kept.append(mesh.get_surface_override_material(surface))
	mesh.set_meta(STEEL_META, kept)


## Task 64.12 (the author on build task-60: «броня у погрузчика сломалась и превратилась
## в длинные ломаные линии»): a plate keeps its own size on its bone - the bone's scale
## of the pose (the loader's left forearm carries ×5.5 of it) never stretches it; its
## turn and place the bone's.
func _keep_size() -> void:
	for plate in plates():
		if plate.has_meta(SIZE_META) and plate.is_inside_tree():
			var at := plate.global_transform
			plate.global_transform = Transform3D(at.basis.orthonormalized().scaled(Vector3.ONE * float(plate.get_meta(SIZE_META))), at.origin)


## The toon switch (F-key) dresses every mesh under the model, the plates on
## its bones too: they keep their steel (as the phantom's rims keep theirs).
func _keep_steel() -> void:
	for plate in plates():
		for node in plate.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if not mesh.has_meta(STEEL_META):
				continue
			var kept: Array = mesh.get_meta(STEEL_META)
			for surface in mini(kept.size(), mesh.mesh.get_surface_count()):
				if mesh.get_surface_override_material(surface) != kept[surface]:
					mesh.set_surface_override_material(surface, kept[surface])


static func _rim_material() -> ShaderMaterial:
	if _rim == null:
		var shader := Shader.new()
		shader.code = RIM_CODE
		_rim = ShaderMaterial.new()
		_rim.shader = shader
		_rim.set_shader_parameter(&"rim", RIM)
		_rim.set_shader_parameter(&"power", RIM_POWER)
	return _rim


## The plates onto the bones of the model, once its skeleton is there: each at
## its place on its bone in the brute's frame, sized by its shoulders.
func _to_bones() -> void:
	if not is_instance_valid(_brute):
		return
	var skeletons: Array[Node] = _brute.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	for entry: Dictionary in PLATES:
		if skeleton.find_bone(String(entry["bone"])) < 0:
			return
	var right := _bone_at(skeleton, "mixamorig_RightArm")
	var left := _bone_at(skeleton, "mixamorig_LeftArm")
	var size := maxf(right.distance_to(left), 0.2) / MODEL_SPAN * FIT
	# Where the model looks, from its own foot to its toes (the brute's `facing`
	# is not set yet when it comes, its arms' sides are no sure guide).
	var forward := Vector3.FORWARD
	if skeleton.find_bone("mixamorig_LeftToeBase") >= 0 and skeleton.find_bone("mixamorig_LeftFoot") >= 0:
		var toes := _bone_at(skeleton, "mixamorig_LeftToeBase") - _bone_at(skeleton, "mixamorig_LeftFoot")
		toes.y = 0.0
		if toes.length_squared() > 0.0001:
			forward = toes.normalized()
	var middle := (right + left) * 0.5
	# The model looks along +Z: its +Z to the brute's facing, its +Y up.
	var turn := Basis.looking_at(-forward, Vector3.UP)
	for i in PLATES.size():
		var entry: Dictionary = PLATES[i]
		var bone := String(entry["bone"])
		var at := _bone_at(skeleton, bone)
		var basis := turn
		if entry.has("to"):
			var to := _bone_at(skeleton, String(entry["to"]))
			at = at.lerp(to, float(entry.get("along", 0.5)))
			# A bracer runs along its limb: its +Y up the arm.
			var up_arm := (at - to).normalized()
			if up_arm.length_squared() > 0.0001:
				var side := up_arm.cross(forward).normalized()
				basis = Basis(side, up_arm, side.cross(up_arm).normalized())
		var out := Vector3(at.x - middle.x, 0.0, at.z - middle.z)
		out = out.normalized() if out.length_squared() > 0.0001 else Vector3.ZERO
		var place := BoneAttachment3D.new()
		place.name = "ArmorOn%d" % (i + 1)
		place.bone_name = bone
		skeleton.add_child(place)
		var plate := _plates[i]
		plate.reparent(place, false)
		plate.global_transform = Transform3D(basis.scaled(Vector3.ONE * size), at + forward * float(entry["forward"]) * size + Vector3.UP * float(entry["up"]) * size + out * float(entry["out"]) * size)
		plate.set_meta(SIZE_META, size)
		plate.visible = true
		# On the characters' layer and culled as the body (the spot painted them,
		# the floor's fill lit them; test_character_visual).
		var look := SkinShell.look_of(_brute)
		if look != null:
			for node in plate.find_children("*", "MeshInstance3D", true, false):
				look.adopt(node as MeshInstance3D)
			if plate is MeshInstance3D:
				look.adopt(plate as MeshInstance3D)
	_on_bones = true


static func _bone_at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


## No model: the plates on the capsule.
func _to_capsule() -> void:
	for i in _plates.size():
		_plates[i].position = CAPSULE_AT[i]
		_plates[i].scale = Vector3.ONE * CAPSULE_SCALE
		_plates[i].visible = true
	_on_capsule = true


## The flash over every mesh of the plates (null: none).
func _overlay(material: Material) -> void:
	for plate in plates():
		for node in plate.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_overlay = material
		if plate is MeshInstance3D:
			(plate as MeshInstance3D).material_overlay = material


## Broken: every plate leaves its bone and flies off.
func _fly_off() -> void:
	# The wreckage lies in the room (the arena; else beside the brute), never on it.
	var root: Node = get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) if is_inside_tree() else null
	if root == null and is_instance_valid(_brute) and _brute.get_parent() != null:
		root = _brute.get_parent()
	if root == null:
		root = get_tree().root
	var centre := _brute.global_position if is_instance_valid(_brute) else global_position
	for plate in plates():
		var at := plate.global_transform
		# Task 64.12: its own size, not its bone's pose's (stretched it flew as long strips).
		var size: float = plate.get_meta(SIZE_META, at.basis.get_scale().x)
		at = Transform3D(at.basis.orthonormalized().scaled(Vector3.ONE * size), at.origin)
		plate.reparent(root, false)
		plate.global_transform = at
		plate.visible = true
		var out := Enemy.flat(at.origin - centre)
		out = out.normalized() if out.length_squared() > 0.0001 else Vector3.FORWARD
		_flying.append({"plate": plate, "velocity": out * FLY_SPEED + Vector3.UP * FLY_UP, "age": 0.0, "scale": size})
	_plates.clear()


func _tick_flying(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for piece in _flying:
		if not is_instance_valid(piece["plate"]):
			continue
		var plate := piece["plate"] as Node3D
		var age: float = piece["age"] + delta
		if age >= FLY_SEC:
			plate.queue_free()
			continue
		var velocity: Vector3 = piece["velocity"]
		if plate.global_position.y > FLOOR_Y or velocity.y > 0.0:
			velocity.y -= GRAVITY * delta
			plate.global_position += velocity * delta
			plate.rotate_object_local(Vector3.RIGHT, SPIN * delta)
			if plate.global_position.y <= FLOOR_Y:
				plate.global_position.y = FLOOR_Y
				velocity = Vector3.ZERO
		var fade := clampf((FLY_SEC - age) / FADE_SEC, 0.0, 1.0)
		var size: float = piece["scale"]
		var basis := plate.global_transform.basis.orthonormalized().scaled(Vector3.ONE * size * fade)
		plate.global_transform = Transform3D(basis, plate.global_position)
		piece["velocity"] = velocity
		piece["age"] = age
		kept.append(piece)
	_flying = kept


## The plates flying (tests, the probe).
func flying() -> int:
	return _flying.size()


func _exit_tree() -> void:
	for piece in _flying:
		if is_instance_valid(piece["plate"]):
			(piece["plate"] as Node3D).queue_free()
	_flying.clear()
