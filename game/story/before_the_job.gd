## Rules §8н.12 (task 19, the author 5 December; 2a7219b): the first
## breakthrough's scene «Перед делом» - night, a yard between the blocks, the
## car; inside the crew: the teacher over the plan (its screen amber), the
## engineer leant to the hero's outstretched arm, the hero sitting, his drum on
## the arm a bracelet glowing turquoise, the doctor sitting, hands on the wheel.
## No lines, 12-15 s, the camera from above coming slowly down to the car - in
## its last frame the car some 2/3 of the screen's width.
## - The car VAN_PROP (the doctor's own, van_half's model_v4 - the author: «возьми
##   пока любую»; swappable here): its roof hidden as the flats' walls in a cut -
##   its body cut at ROOF_CUT over its floor in the shader, both faces drawn -
##   the camera sees in; its bricks sunk in the yard's ground.
## - Inside: car_seat_bench seats, the wheel of Godot's geometry, the plan's
##   screen PlanScreen (amber, as on the teacher's desk), a warm lamp - the
##   reality. The three their figures of the shelter (AllyFigure, Mixamo clips),
##   their own seats and lamps hidden; the hero the same with a seated clip.
## - The night cold and dark: the blocks round the yard, a few windows lit, a
##   street lamp. No signal of the house (no board, eye, poster, hologram) and no
##   red at all.
## - §8х.10 (task 21): the car's headlights on (Headlights.pair), the shape of
##   the roof's light.
## The sets of the breakthroughs 2-4 (BreakthroughScenes) are built on it: their
## own _build(), _environment(), `focus` and steps().
class_name BeforeTheJob
extends Node3D

const ID := &"before_the_job"
## The car (swappable): a prop of game/art/props and the size it is fitted to
## (the shelter's half, half again: a whole van for four), its long side along
## x, its nose to -x.
const VAN_PROP := "van_half"
const VAN_SIZE := Vector3(3.244, 1.727, 1.901) * 1.5
const VAN_SINK := 0.45
const ROOF_CUT := 1.45
## Its headlights over the yard's ground and apart (§8х.10).
const HEADLIGHT_Y := 0.45
const HEADLIGHTS_APART := 2.0
## Where the yard is laid, far from the rooms.
const AT := Vector3(0.0, 0.0, 400.0)
## The camera: from high and far to near (seconds), the game's 55 degrees.
const CAMERA_FROM := 26.0
const CAMERA_TO := 6.0
const CAMERA_PITCH_DEG := 55.0
## The victory's screen breaking up first (DeathNoise's), then the yard (14.5 s).
const GLITCH_SEC := DeathNoise.NOISE_SEC
const FADE_IN_SEC := 1.0
const MOVE_SEC := 9.5
const HOLD_SEC := 1.5
const FADE_OUT_SEC := 1.0
const NIGHT := Color(0.02, 0.025, 0.04)
const WARM := Color(1.0, 0.72, 0.42)
const COLD := Color(0.62, 0.74, 1.0)
const TEAL := Color(0.2, 0.95, 0.9)
## The cabin's lamp (warm, dim: their shadows, forms and faces read); the
## cabin's walls darker than their picture.
const CABIN_LAMP := 0.35
const WALLS := 0.55
## §8х (the lead: in the sets the three read bleached, not their shelter's
## look): each of the three lit as in the shelter - their key the figures' own
## (light/figure_key) and their lamp's glow on the figures alone (AllyLamp's
## "Glow": incandescent, RoomLook.FIGURES_ONLY), over them and a little ahead.
const FIGURE_GLOW := 1.8
const FIGURE_GLOW_REACH := 2.6
const INCANDESCENT := Color(1.0, 0.68, 0.35)
const GLOW_UP := 1.7
const GLOW_AHEAD := 0.5
## The figures in the car (the car's space, x to its nose): [who, at, yaw (deg,
## their +Z), work clip files].
const CREW: Array = [
	[&"doctor", Vector3(-1.55, 0.0, -0.5), -90.0],
	[&"teacher", Vector3(1.0, 0.0, 0.6), 180.0],
	[&"engineer", Vector3(-0.15, 0.0, 0.5), 180.0],
]
const HERO_AT := Vector3(-0.15, 0.0, -0.6)
const HERO_CLIP := "res://art/characters/doctor/anims/mixamo/hands_thighs.fbx"

const CUT_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 albedo : source_color = vec4(1.0);
uniform bool textured = false;
uniform float cut = 1.0;
varying float wy;
void vertex() {
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	if (wy > cut) {
		discard;
	}
	vec3 colour = albedo.rgb;
	if (textured) {
		colour *= texture(albedo_texture, UV).rgb;
	}
	ALBEDO = colour;
	ROUGHNESS = 0.8;
}
"""

static var _cut_shader: Shader
static var _band_glow: StandardMaterial3D
## The band on the forearm: this far along the bone from its joint.
const BAND_AT := Vector3(0.0, 0.18, 0.0)
## The bands and the bones they follow: [band, skeleton, bone].
var _bands: Array = []
## The fallen heads (_slump): who -> its Slump.
var _slumps: Dictionary = {}

var camera: Camera3D
var van: Node3D
var actors: Dictionary[StringName, Node] = {}
## What the camera looks at, from the set's middle (AT).
var focus: Vector3 = Vector3(0.0, 0.6, 0.0)
## The car's headlights (null without the car).
var headlights: Node3D


func _ready() -> void:
	name = scene_name()
	position = AT
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	camera = Camera3D.new()
	camera.name = "SceneCamera"
	camera.fov = 38.0
	camera.environment = _environment()
	add_child(camera)
	camera.global_transform = _camera_at(camera_start())


## How far the camera starts from the focus (m).
func camera_start() -> float:
	return CAMERA_FROM


## The node's name (its class's).
func scene_name() -> String:
	return "BeforeTheJob"


## The set: the yard, the car with the crew in it.
func _build() -> void:
	_build_yard()
	_build_van()
	_build_crew()


func _environment() -> Environment:
	return _night()


## The scene's steps (Cutscene): the screen breaking up, from dark down to the
## car, held, to dark.
func steps() -> Array[Dictionary]:
	var near := _camera_at(CAMERA_TO)
	return [
		{"kind": &"glitch", "sec": GLITCH_SEC},
		{"kind": &"fade", "to": 0.0, "sec": FADE_IN_SEC},
		{"kind": &"camera", "at": near.origin, "look": AT + focus, "sec": MOVE_SEC},
		{"kind": &"wait", "sec": HOLD_SEC},
		{"kind": &"fade", "to": 1.0, "sec": FADE_OUT_SEC},
	] as Array[Dictionary]


## The scene's length.
static func seconds() -> float:
	return GLITCH_SEC + FADE_IN_SEC + MOVE_SEC + HOLD_SEC + FADE_OUT_SEC


## The length of `scene_steps` (their "sec"; a glitch its noise's).
static func length_of(scene_steps: Array[Dictionary]) -> float:
	var total := 0.0
	for step in scene_steps:
		total += GLITCH_SEC if StringName(step.get("kind", &"")) == &"glitch" else float(step.get("sec", 0.0))
	return total


func _camera_at(distance: float) -> Transform3D:
	var pitch := deg_to_rad(CAMERA_PITCH_DEG)
	var look := AT + focus
	var eye := look + Vector3(0.0, sin(pitch), cos(pitch)) * distance
	return Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)


func _night() -> Environment:
	var night := Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = NIGHT
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color(0.25, 0.3, 0.42)
	night.ambient_light_energy = 0.35
	night.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	night.glow_enabled = true
	night.glow_intensity = 0.6
	return night


func _box(size: Vector3, at: Vector3, colour: Color, emission: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.95
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = emission
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.material_override = material
	box.position = at
	add_child(box)
	return box


## The yard: wet asphalt, the blocks round it with a few windows lit, a street lamp.
func _build_yard() -> void:
	var ground := _box(Vector3(60.0, 0.2, 60.0), Vector3(0.0, -0.1, 0.0), Color(0.07, 0.075, 0.085))
	ground.name = "Ground"
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	# The blocks: north, west and east of the yard, tall and dark.
	for block: Array in [[Vector3(26.0, 24.0, 8.0), Vector3(0.0, 12.0, -14.0)], [Vector3(8.0, 20.0, 22.0), Vector3(-15.0, 10.0, -2.0)], [Vector3(8.0, 22.0, 22.0), Vector3(15.0, 11.0, -2.0)]]:
		var size: Vector3 = block[0]
		var centre: Vector3 = block[1]
		_box(size, centre, Color(0.05, 0.055, 0.065)).name = "Block"
		# Its windows on the face to the yard: a few lit, warm and cold, none red.
		var face_z := centre.z + size.z * 0.5 + 0.02
		var face_x := centre.x - size.x * 0.5 - 0.02 if centre.x > 0.5 else centre.x + size.x * 0.5 + 0.02
		for row in range(1, int(size.y / 3.0)):
			for col in range(int((size.x if absf(centre.x) < 0.5 else size.z) / 3.0)):
				if rng.randf() > 0.12:
					continue
				var colour := WARM if rng.randf() < 0.6 else COLD
				if absf(centre.x) < 0.5:
					_box(Vector3(1.0, 1.3, 0.05), Vector3(centre.x - size.x * 0.5 + 1.5 + col * 3.0, row * 3.0, face_z), colour * 0.8, 1.6).name = "Window"
				else:
					_box(Vector3(0.05, 1.3, 1.0), Vector3(face_x, row * 3.0, centre.z - size.z * 0.5 + 1.5 + col * 3.0), colour * 0.8, 1.6).name = "Window"
	# The street lamp: a pole, its head, its cold pool on the asphalt.
	_box(Vector3(0.15, 5.0, 0.15), Vector3(-4.5, 2.5, -3.0), Color(0.12, 0.12, 0.13)).name = "LampPole"
	_box(Vector3(0.5, 0.15, 0.3), Vector3(-4.3, 5.0, -3.0), COLD, 3.0).name = "LampHead"
	var street := SpotLight3D.new()
	street.name = "StreetLight"
	street.light_color = COLD
	street.light_energy = 6.0
	street.spot_range = 12.0
	street.spot_angle = 50.0
	street.shadow_enabled = true
	# As every plain lamp of the rooms: no figure (the three warm by their glows).
	street.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	street.position = Vector3(-4.3, 4.9, -3.0)
	street.rotation.x = -PI * 0.5
	add_child(street)


## The car, its roof cut away in the shader, its bricks in the ground; the seats,
## the wheel, the plan's screen, the warm lamp inside.
func _build_van() -> void:
	var item := KitItem.new()
	item.name = "Van"
	item.prop = VAN_PROP
	item.size = VAN_SIZE
	item.position = Vector3(0.0, -VAN_SINK, 0.0)
	add_child(item)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	item.dress(rng)
	van = item
	if _cut_shader == null:
		_cut_shader = Shader.new()
		_cut_shader.code = CUT_CODE
	var cut := AT.y + ROOF_CUT
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var base := mesh.get_active_material(surface) as StandardMaterial3D
			var made := ShaderMaterial.new()
			made.shader = _cut_shader
			made.set_shader_parameter(&"cut", cut)
			if base != null:
				made.set_shader_parameter(&"albedo", base.albedo_color * Color(WALLS, WALLS, WALLS, 1.0))
				if base.albedo_texture != null:
					made.set_shader_parameter(&"albedo_texture", base.albedo_texture)
					made.set_shader_parameter(&"textured", true)
			mesh.set_surface_override_material(surface, made)
	for seat: Array in [[Vector3(-1.55, 0.0, -0.5), -90.0], [Vector3(-0.15, 0.0, -0.7), 0.0], [Vector3(1.0, 0.0, 0.75), 180.0]]:
		var bench := KitItem.new()
		bench.name = "Seat"
		bench.prop = "car_seat_bench"
		bench.size = Vector3(0.6, 0.9, 0.6)
		bench.position = seat[0]
		bench.rotation.y = deg_to_rad(float(seat[1]))
		add_child(bench)
		bench.dress(rng)
	# The wheel before the doctor.
	var wheel := MeshInstance3D.new()
	wheel.name = "Wheel"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.16
	ring.outer_radius = 0.19
	wheel.mesh = ring
	wheel.position = Vector3(-2.05, 0.95, -0.5)
	wheel.rotation.z = deg_to_rad(-65.0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.09)
	wheel.material_override = dark
	add_child(wheel)
	# The plan before the teacher, on a crate: its screen amber.
	_box(Vector3(0.5, 0.6, 0.4), Vector3(1.0, 0.3, 0.05), Color(0.22, 0.2, 0.17)).name = "PlanCrate"
	var screen := PlanScreen.make(0.45, 3)
	screen.position = Vector3(1.0, 0.6, 0.05)
	add_child(screen)
	# The warm lamp of the cabin: the reality.
	var lamp := OmniLight3D.new()
	lamp.name = "CabinLamp"
	lamp.light_color = WARM
	lamp.light_energy = CABIN_LAMP
	lamp.omni_range = 3.4
	lamp.position = Vector3(0.2, 2.1, 0.0)
	add_child(lamp)
	# §8х.10: its headlights on, to its nose (-x) over the yard.
	headlights = Headlights.pair(Vector3(-VAN_SIZE.x * 0.5 - 0.03, HEADLIGHT_Y, 0.0), Vector3.LEFT, HEADLIGHTS_APART)
	add_child(headlights)


## The three of the shelter and the hero, seated (the engineer standing).
func _build_crew() -> void:
	for row: Array in CREW:
		var scene := load("res://allies/%s.tscn" % row[0]) as PackedScene
		if scene == null:
			continue
		var figure := scene.instantiate() as AllyFigure
		figure.position = row[1]
		figure.rotation.y = deg_to_rad(float(row[2]))
		# Their own seats and lamps stay in the shelter: the car's are theirs here.
		figure.lamp_kind = &""
		figure.seat_model = ""
		figure.work_prop = ""
		add_child(figure)
		actors[StringName(row[0])] = figure
		_glow(figure)
	var hero := AllyFigure.new()
	hero.name = "Hero"
	hero.who = &"hero"
	hero.height = 1.8
	hero.seated = true
	hero.hips_motion = MixamoClip.HIPS_ALL
	hero.work_files = PackedStringArray([HERO_CLIP])
	hero.position = HERO_AT
	add_child(hero)
	actors[&"hero"] = hero
	_add_bracelet(hero, true)


## One of the three's lamp's glow, as in the shelter (AllyLamp's "Glow"): on the
## figures alone, over `figure` and a little ahead of it (its child: it goes
## where the figure goes - «Дело»'s lean).
func _glow(figure: Node3D) -> void:
	var glow := OmniLight3D.new()
	glow.name = "FigureGlow"
	glow.light_color = INCANDESCENT
	glow.light_energy = FIGURE_GLOW
	glow.omni_range = FIGURE_GLOW_REACH
	glow.light_specular = 0.0
	glow.light_cull_mask = RoomLook.FIGURES_ONLY
	glow.position = Vector3(0.0, GLOW_UP, GLOW_AHEAD)
	figure.add_child(glow)


## His drum on the arm, a bracelet glowing turquoise (his colour); `arm_out`:
## the arm held out to the engineer (this scene's).
func _add_bracelet(hero: AllyFigure, arm_out: bool = false) -> void:
	await get_tree().process_frame
	var skeleton := _skeleton_of(hero)
	if skeleton == null:
		return
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + "LeftForeArm")
	if bone < 0:
		return
	var band := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.07
	band.mesh = ring
	# One glow for every scene's band, made once: freed with a scene, its own
	# outlived the band's last draw (the dummy renderer's «material is null»).
	if _band_glow == null:
		_band_glow = StandardMaterial3D.new()
		_band_glow.albedo_color = TEAL
		_band_glow.emission_enabled = true
		_band_glow.emission = TEAL
		_band_glow.emission_energy_multiplier = 3.0
	band.material_override = _band_glow
	band.name = "Band"
	# Laid on the forearm every frame (_follow_bands), the set's own child - not
	# under the skeleton: a BoneAttachment3D there left the dummy renderer a
	# freed material as a whole set went («material is null», «Кузов»).
	add_child(band)
	_bands.append([band, skeleton, bone])
	_follow_bands()
	if not arm_out:
		return
	# The arm held out to the engineer.
	var out := ArmOut.new()
	out.name = "ArmOut"
	out.figure = hero
	skeleton.add_child(out)


func _process(_delta: float) -> void:
	_follow_bands()


## Each band on its forearm: BAND_AT along the bone from its joint.
func _follow_bands() -> void:
	for entry: Array in _bands:
		var band := entry[0] as Node3D
		var skeleton := entry[1] as Skeleton3D
		if not is_instance_valid(band) or not is_instance_valid(skeleton):
			continue
		band.global_transform = skeleton.global_transform * skeleton.get_bone_global_pose(int(entry[2])) * Transform3D(Basis.IDENTITY, BAND_AT)


static func _skeleton_of(figure: Node) -> Skeleton3D:
	for found in figure.find_children("*", "Skeleton3D", true, false):
		return found as Skeleton3D
	return null


# --- the sets of the breakthroughs 2-4 (§8х.2, task 21) ---------------------------

const MIXAMO := "res://art/characters/%s/anims/mixamo/%s.fbx"


## `who`'s Mixamo clip `clip` (a file of game/art/characters/<who>/anims/mixamo).
static func clip_file(who: String, clip: String) -> String:
	return MIXAMO % [who, clip]


## A figure of the set: the three's of the shelter (their scene) or the hero; at
## `at` (the set's space), turned `yaw` degrees (its +Z), its round of `clips`
## (files), `actions` in its library for the scene's moments (act(), pose():
## talk clips, never in its round), seated or standing, its hips' motion; its
## own seat, lamp and work things left in the shelter.
func _figure(who: StringName, at: Vector3, yaw: float, clips: PackedStringArray, actions: PackedStringArray = PackedStringArray(), seated: bool = false, hips: int = MixamoClip.HIPS_HEIGHT) -> AllyFigure:
	var figure: AllyFigure
	if who == &"hero":
		figure = AllyFigure.new()
		figure.name = "Hero"
		figure.who = &"hero"
		figure.height = 1.8
	else:
		var scene := load("res://allies/%s.tscn" % who) as PackedScene
		if scene == null:
			return null
		figure = scene.instantiate() as AllyFigure
	figure.position = at
	figure.rotation.y = deg_to_rad(yaw)
	figure.lamp_kind = &""
	figure.seat_model = ""
	figure.work_prop = ""
	figure.seated = seated
	figure.hips_motion = hips
	figure.work_files = clips
	figure.talk_files = actions
	add_child(figure)
	actors[who] = figure
	if who != &"hero":
		_glow(figure)
	return figure


## `who` plays its action `clip` (a file's name, of its `actions`) once, then
## holds its last frame (a fall).
func act(who: StringName, clip: String) -> void:
	var look := _look_of(who)
	if look != null:
		look.play_action("%s/%s" % [AllyLook.LIBRARY, clip], -1.0, 0.0, -1.0, INF)


## `who` held still at `share` (0..1) of its `clip` (bent over him).
func pose(who: StringName, clip: String, share: float) -> void:
	var look := _look_of(who)
	var full := "%s/%s" % [AllyLook.LIBRARY, clip]
	if look != null and look.animation_player.has_animation(full):
		look.hold_pose(full, look.animation_player.get_animation(full).length * clampf(share, 0.0, 1.0))


func _look_of(who: StringName) -> AllyLook:
	var figure := actors.get(who) as AllyFigure
	if figure == null or figure.look == null or not figure.look.has_model():
		return null
	return figure.look


## `who`'s head fallen forward `angle` radians (asleep, out cold).
func _slump(who: StringName, angle: float) -> void:
	var figure := actors.get(who) as AllyFigure
	if figure == null:
		return
	await get_tree().process_frame
	var skeleton := _skeleton_of(figure)
	if skeleton == null:
		return
	var slump := Slump.new()
	slump.name = "Slump"
	slump.figure = figure
	slump.angle = angle
	skeleton.add_child(slump)
	_slumps[who] = slump


## `who`'s fallen head up again over `sec` (he comes to).
func lift(who: StringName, sec: float = 1.5) -> void:
	var slump := _slumps.get(who) as Slump
	if slump != null and is_instance_valid(slump):
		create_tween().tween_property(slump, ^"angle", 0.0, sec)


## A thing of the props (KitItem) at `at`, turned `yaw` degrees, of `size`.
func _prop(prop: String, at: Vector3, yaw: float, size: Vector3, flat: bool = false) -> KitItem:
	var item := KitItem.new()
	item.name = prop.to_pascal_case()
	item.prop = prop
	item.size = size
	item.flat = flat
	item.position = at
	item.rotation.y = deg_to_rad(yaw)
	add_child(item)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(prop)
	item.dress(rng)
	return item


## The neck and the head turned down over the clip about the figure's own
## left-right axis.
class Slump extends SkeletonModifier3D:
	var figure: Node3D
	var angle: float = 0.6

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or figure == null:
			return
		var side := (skeleton.global_basis.inverse() * figure.global_basis.x).normalized()
		for part: String in ["Neck", "Head"]:
			var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + part)
			if bone < 0:
				continue
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = Basis(side, angle * 0.5) * pose.basis
			skeleton.set_bone_global_pose(bone, pose)


## His left arm straight out before him, a little down (the engineer at his
## drum): the upper arm and the forearm turned along the figure's front over
## whatever the clip gives them.
class ArmOut extends SkeletonModifier3D:
	const SIDE := "Left"
	const DOWN := 0.35
	var figure: Node3D

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or figure == null:
			return
		var ahead := figure.global_basis.z.normalized() + Vector3.DOWN * DOWN
		var local_dir := (skeleton.global_basis.inverse() * ahead).normalized()
		for part: String in ["Arm", "ForeArm"]:
			var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + SIDE + part)
			if bone < 0:
				continue
			var pose := skeleton.get_bone_global_pose(bone)
			var along := pose.basis.y.normalized()
			if along.dot(local_dir) > 0.9999:
				continue
			pose.basis = Basis(Quaternion(along, local_dir)) * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
