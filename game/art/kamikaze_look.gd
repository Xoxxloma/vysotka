## The look of the kamikaze (rules §7, the author's concept 3: assets/characters/
## kamikaze - a home-made bomb of 2091 on its belly, two tanks on its belt), heavy,
## 1.85 m. Its model has one clip of its own, Idle; the rest are the author's
## Mixamo clips put on its skeleton (MixamoClip, the lead after 6ec6ddf): it
## walks heavily (the boss's walk_cook), runs at the hero weighted (the creep's
## run_weighted); a hit on it, a stun, a throw and a hold are the hero's
## hurt_body. Lit (§8в.15: it stands, it does not walk) it stands in its Idle and
## shakes, harder as the fuse burns down. In its right hand a detonator (Godot's
## geometry) held out before its belly (HoldOut: its clips hang the arm behind the
## body, out of the game's camera), its wire to the bomb a curve round the belly,
## sagging as the healer's hose; the bomb's red lights blink, fast once it is
## lit. No death of its own: it blows.
## (game-developer2's draft, the clips and the shake, taken on.)
##
## Task 33.12a (rules §8ян.11, the author's pick of the critic's frames: «свечение +
## взрыв, без писка»): lit, the bomb swells into a red-orange ball of light,
## GLOW_ACROSS m across as the fuse burns, beating PULSE times a second
## (ModuleEffects._pulse's beat of «Синтез»'s core), brighter to the blast, its
## warm light on the floor within the ring; sparks spit off it, faster to the
## blast. A hit's flinch short (HIT_SEC + HIT_HOLD 0.15 s): it does not stand
## stunned by a punch.
class_name KamikazeLook
extends CharacterVisual

enum Mode { MOVE, LIT, STUN, HELD, THROWN }

const IDLE := "Idle"
const LIBRARY := &"kamikaze"
## The Mixamo clips, by their name in LIBRARY: the file each comes from.
const CLIPS: Dictionary[String, String] = {
	"walk": "res://art/characters/boss_triple/anims/mixamo/walk_cook.fbx",
	"run": "res://art/characters/creep_blades/anims/mixamo/run_weighted.fbx",
	"hurt": "res://art/characters/hero/anims/mixamo/hurt_body.fbx",
}
const WALK := "kamikaze/walk"
const RUN := "kamikaze/run"
const HURT := "kamikaze/hurt"
## hurt_body: the blow taken by HURT_BY; a hit plays HIT_BY of it in HIT_SEC, held
## HIT_HOLD (33.12a: a flinch, 0.15 s in all).
const HURT_BY := 0.45
const HIT_BY := 0.225
const HIT_SEC := 0.1
const HIT_HOLD := 0.05
const STUN_SEC := 0.35
const THROWN_SEC := 0.45
## Lit, its shake: this far each way at the light, this far as it blows.
const SHAKE_FROM := 0.015
const SHAKE_TO := 0.06
## The detonator in its right palm (a body, its red button on top), the wire
## from its foot to the bomb on the belly (BOMB_OUT before the spine's bone).
const RIGHT_ARM := "mixamorig_RightArm"
const RIGHT_FOREARM := "mixamorig_RightForeArm"
const RIGHT_HAND := "mixamorig_RightHand"
const RIGHT_TIP := "mixamorig_RightHandMiddle4"
## HoldOut: the upper arm down and forward (and a little out), the forearm forward
## and across - in the skeleton's frame (MixamoClip.frame_of: left, up, forward).
const UPPER_ARM_AIM := Vector3(-0.15, -0.8, 0.5)
const FOREARM_AIM := Vector3(0.45, 0.15, 0.85)
const BELLY := "mixamorig_Spine"
const PALM := 0.45
const DETONATOR := Vector3(0.08, 0.16, 0.06)
const DETONATOR_COLOR := Color(0.55, 0.56, 0.58)
const BUTTON_RADIUS := 0.026
const BOMB_OUT := 0.2
const WIRE_RADIUS := 0.011
const WIRE_SAG := 0.28
## The wire goes round its belly, not through it: out from its side by this much
## at the hand, before its bomb by this much.
const WIRE_OUT := 0.3
const WIRE_BEFORE := 0.3
const WIRE_SEGMENTS := 14
const WIRE_SIDES := 5
## Dull red: the bomb's, an enemy's (art bible §2) - a dark one was lost on its dark body.
const WIRE_COLOR := Color(0.5, 0.07, 0.05)
## The bomb's red lights (enemy red: art bible §2): where on the belly (right, up
## of the belly's point), how big; their blink's period calm and lit.
const LIGHTS: Array[Vector2] = [Vector2(-0.09, 0.06), Vector2(0.07, -0.03), Vector2(0.0, 0.11)]
const LIGHT_RADIUS := 0.022
const LIGHT_COLOR := Color(2.6, 0.18, 0.1)
const BLINK_CALM := 1.1
const BLINK_LIT := 0.16
## 33.12a: the bomb's glow lit - across (m) and its beat's swell, its beats a second,
## its colour's strength, from the light to the blast; its warm light's energy and
## reach (m); its sparks' pace.
const GLOW_ACROSS := Vector2(0.28, 0.68)
const GLOW_BEAT := 0.25
const PULSE := Vector2(4.0, 12.0)
const GLOW_COLOR := Color(2.6, 0.5, 0.1)
const GLOW_BRIGHT := Vector2(0.8, 1.8)
const GLOW_LIGHT := Color(1.0, 0.35, 0.12)
const LIGHT_ENERGY := Vector2(1.5, 7.0)
const LIGHT_REACH := Vector2(1.5, 3.5)
const SPARK_COLOR := Color(3.0, 1.4, 0.3)
const SPARK_PACE := Vector2(1.0, 2.2)

var mode: Mode = Mode.MOVE
## Task 81.5: a stun that did not knock it down - it stands and sways (art/stun_sway.gd).
const STUN_SWAY := preload("res://art/stun_sway.gd")
var sway: STUN_SWAY = STUN_SWAY.new(self)
var detonator: Node3D
var wire: MeshInstance3D
var lights: Array[MeshInstance3D] = []
var hold_out: HoldOut
var _wire_mesh: ImmediateMesh
var _bones: Dictionary[String, int] = {}
var _shake := RandomNumberGenerator.new()
var _blink_t: float = 0.0
## 33.12a: the glow, its light, its sparks; the beat's phase (in beats).
var glow: MeshInstance3D
var glow_light: OmniLight3D
var sparks: CPUParticles3D
var _glow_t: float = 0.0


## Polish backlog 29 (task 46; as InspectorLook's 53bb7acd): Its clips (model's scene|clip -> Animation) made once a model
## a process - every spawn retargeted them from the FBX again (its frame's cost).
static var _kept_clips: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	# Before CharacterVisual reads its clips by name (the walk and the run of the
	# scene are Idle till the Mixamo ones are on).
	if scene != null:
		_name_idle(ArtModel.animation_player_of(scene))
	super._take_model(scene)
	if not has_model() or skeleton == null:
		return
	_shake.seed = hash(get_instance_id())
	var library := AnimationLibrary.new()
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	for clip_name: String in CLIPS:
		var key := "%s|%s" % [scene.scene_file_path, clip_name]
		var clip: Animation = _kept_clips.get(key)
		if clip == null:
			var path := CLIPS[clip_name]
			if not ResourceLoader.exists(path):
				push_warning("art: the kamikaze has no %s (%s)" % [clip_name, path])
				continue
			clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
			if clip == null:
				continue
			clip.loop_mode = Animation.LOOP_LINEAR if clip_name != "hurt" else Animation.LOOP_NONE
			_kept_clips[key] = clip
		library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if animation_player.has_animation(WALK):
		walk_animation = WALK
	if animation_player.has_animation(RUN):
		run_animation = RUN
	natural_walk_speed = ArtModel.natural_speed(animation_player, walk_animation, model_scale, LIBRARY_WALK_SPEED)
	natural_run_speed = ArtModel.natural_speed(animation_player, run_animation, model_scale, LIBRARY_RUN_SPEED)
	_apply_movement(true)
	for bone_name: String in [RIGHT_HAND, RIGHT_TIP, BELLY]:
		_bones[bone_name] = skeleton.find_bone(bone_name)
	hold_out = HoldOut.new()
	hold_out.name = "HoldOut"
	hold_out.arm = skeleton.find_bone(RIGHT_ARM)
	hold_out.forearm = skeleton.find_bone(RIGHT_FOREARM)
	hold_out.hand = skeleton.find_bone(RIGHT_HAND)
	hold_out.frame = MixamoClip.frame_of(skeleton)
	skeleton.add_child(hold_out)
	# The props on the drawn pose (the modifiers' on it): off skeleton_updated
	# a bone's pose is its clip's.
	skeleton.skeleton_updated.connect(_place_props)
	_build_detonator()
	_build_wire()
	_build_lights()
	_build_glow()
	_place_props()


## Its own clip as the file names it (Meshy's "Armature|Idle|baselayer") is Idle.
static func _name_idle(player: AnimationPlayer) -> void:
	if player == null or player.has_animation(IDLE):
		return
	for library_name in player.get_animation_library_list():
		var library := player.get_animation_library(library_name)
		for clip_name in library.get_animation_list():
			if String(clip_name).contains(IDLE) and library_name == &"":
				library.rename_animation(clip_name, IDLE)
				return


func _process(delta: float) -> void:
	super._process(delta)
	_tremble()
	_blink(delta)
	_glow(delta)


func _drive(delta: float) -> void:
	sway.tick(delta)
	var kamikaze := host as Kamikaze
	if kamikaze != null:
		var next := _mode_of(kamikaze)
		if next != mode:
			mode = next
			_enter()
	super._drive(delta)


func _mode_of(kamikaze: Kamikaze) -> Mode:
	if kamikaze.is_thrown():
		return Mode.THROWN
	if kamikaze.is_held():
		return Mode.HELD
	if kamikaze.is_stunned():
		return Mode.STUN
	if kamikaze.is_lit():
		return Mode.LIT
	return Mode.MOVE


func _enter() -> void:
	match mode:
		Mode.STUN:
			if not sway.begin():
				play_action(HURT, STUN_SEC, 0.0, HURT_BY, INF)
		Mode.THROWN:
			play_action(HURT, THROWN_SEC, 0.0, HURT_BY, INF)
		Mode.HELD:
			hold_pose(HURT, HURT_BY)
		Mode.LIT:
			# It stops where it is lit: its stance (Idle), shaking (_tremble) -
			# a hit's flinch (flash) plays out first.
			if current_action() != HURT:
				end_action()
			_apply_movement(true)
		Mode.MOVE:
			end_action()


## A hit on it (any damage lights it): the hero's hurt_body, short, then its
## stance; the stun, the throw and the hold keep theirs.
func flash() -> void:
	super.flash()
	if has_model() and (mode == Mode.MOVE or mode == Mode.LIT):
		play_action(HURT, HIT_SEC, 0.0, HIT_BY, HIT_HOLD)


## Lit, the model shakes on the spot, harder as the fuse runs out.
func _tremble() -> void:
	if not has_model():
		return
	var kamikaze := host as Kamikaze
	if mode != Mode.LIT or kamikaze == null:
		model.position = Vector3.ZERO
		return
	var fuse := maxf(kamikaze.tune(&"kamikaze/fuse"), 0.001)
	var burnt := clampf(1.0 - kamikaze.fuse_left() / fuse, 0.0, 1.0)
	var reach := lerpf(SHAKE_FROM, SHAKE_TO, burnt)
	model.position = Vector3(_shake.randf_range(-reach, reach), 0.0, _shake.randf_range(-reach, reach))


## The detonator: a dark body upright in the palm, its red button on top.
func _build_detonator() -> void:
	detonator = Node3D.new()
	detonator.name = "Detonator"
	detonator.top_level = true
	add_child(detonator)
	var body := MeshInstance3D.new()
	body.name = "Body"
	var box := BoxMesh.new()
	box.size = DETONATOR
	body.mesh = box
	var grey := StandardMaterial3D.new()
	grey.albedo_color = DETONATOR_COLOR
	grey.roughness = 0.6
	body.material_override = grey
	detonator.add_child(body)
	var button := MeshInstance3D.new()
	button.name = "Button"
	var cap := CylinderMesh.new()
	cap.top_radius = BUTTON_RADIUS
	cap.bottom_radius = BUTTON_RADIUS
	cap.height = 0.014
	button.mesh = cap
	button.material_override = _red()
	button.position = Vector3(0.0, DETONATOR.y * 0.5 + 0.007, 0.0)
	detonator.add_child(button)
	for node in detonator.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = 1 << (CHARACTER_LAYER - 1)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meshes.append(body)
	ArtToon.attach(detonator)


func _build_wire() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = WIRE_COLOR
	material.roughness = 0.5
	_wire_mesh = ImmediateMesh.new()
	wire = MeshInstance3D.new()
	wire.name = "Wire"
	wire.mesh = _wire_mesh
	wire.material_override = material
	wire.top_level = true
	wire.layers = 1 << (CHARACTER_LAYER - 1)
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(wire)


func _build_lights() -> void:
	var ball := SphereMesh.new()
	ball.radius = LIGHT_RADIUS
	ball.height = LIGHT_RADIUS * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var red := _red()
	for i in LIGHTS.size():
		var light := MeshInstance3D.new()
		light.name = "BombLight%d" % i
		light.mesh = ball
		light.material_override = red
		light.top_level = true
		light.layers = 1 << (CHARACTER_LAYER - 1)
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(light)
		lights.append(light)


static func _red() -> StandardMaterial3D:
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = LIGHT_COLOR
	return red


func _bone_at(bone_name: String) -> Vector3:
	var bone: int = _bones.get(bone_name, -1)
	if bone < 0:
		return Vector3.INF
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## Where the bomb is: before the spine's bone, along the model's front.
func bomb_at() -> Vector3:
	var belly := _bone_at(BELLY)
	if not belly.is_finite() or model == null:
		return Vector3.INF
	var front := model.global_basis.z.normalized()
	return belly + front * BOMB_OUT * (height / 1.85) * global_basis.get_scale().x


## The detonator in the right palm along the hand, the wire to the bomb, the
## lights on it - each frame, as the clips move the hand.
func _place_props() -> void:
	if not has_model() or skeleton == null or detonator == null:
		return
	var size := global_basis.get_scale().x * height / 1.85
	var wrist := _bone_at(RIGHT_HAND)
	var tip := _bone_at(RIGHT_TIP)
	var bomb := bomb_at()
	if wrist.is_finite():
		var palm := wrist.lerp(tip, PALM) if tip.is_finite() else wrist
		# Upright in the fist, its button up to the camera, its face forward.
		var ahead := model.global_basis.z
		ahead = Vector3(ahead.x, 0.0, ahead.z).normalized() if Vector2(ahead.x, ahead.z).length() > 0.01 else Vector3.BACK
		var upright := Basis(Vector3.UP.cross(ahead).normalized(), Vector3.UP, ahead)
		detonator.global_transform = Transform3D(upright.scaled(Vector3.ONE * size), palm)
	if bomb.is_finite():
		var front := model.global_basis.z.normalized()
		var right := Vector3.UP.cross(front).normalized()
		for i in lights.size():
			var at := LIGHTS[i] * size
			lights[i].global_position = bomb + right * at.x + Vector3.UP * at.y + front * 0.02 * size
	_draw_wire(size, bomb)


func _draw_wire(size: float, bomb: Vector3) -> void:
	if _wire_mesh == null or not bomb.is_finite():
		return
	var from := detonator.global_transform * Vector3(0.0, -DETONATOR.y * 0.5, 0.0)
	var sag := Vector3.DOWN * WIRE_SAG * size
	# Out from its body at the hand, before the bomb at its end: round the belly.
	var middle := host.global_position if host != null else global_position
	var aside := Vector3(from.x - middle.x, 0.0, from.z - middle.z)
	aside = aside.normalized() if aside.length_squared() > 0.0001 else Vector3.ZERO
	var front := model.global_basis.z.normalized()
	var a := from + sag + aside * WIRE_OUT * size
	var b := bomb + sag * 0.6 + front * WIRE_BEFORE * size
	var points: Array[Vector3] = []
	for i in WIRE_SEGMENTS + 1:
		var t := float(i) / WIRE_SEGMENTS
		var u := 1.0 - t
		points.append(from * u * u * u + a * 3.0 * u * u * t + b * 3.0 * u * t * t + bomb * t * t * t)
	var radius := WIRE_RADIUS * size
	_wire_mesh.clear_surfaces()
	_wire_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in points.size():
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		ahead = ahead.normalized() if ahead.length_squared() > 0.000001 else Vector3.FORWARD
		var side := ahead.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = ahead.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(ahead).normalized()
		var ring := PackedVector3Array()
		var ring_normals := PackedVector3Array()
		for k in WIRE_SIDES:
			var angle := TAU * k / WIRE_SIDES
			var out := side * cos(angle) + up * sin(angle)
			ring.append(points[i] + out * radius)
			ring_normals.append(out)
		rings.append(ring)
		normals.append(ring_normals)
	for i in rings.size() - 1:
		for k in WIRE_SIDES:
			var n := (k + 1) % WIRE_SIDES
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, n), Vector2i(i, k), Vector2i(i + 1, n), Vector2i(i, n)]:
				_wire_mesh.surface_set_normal(normals[corner.x][corner.y])
				_wire_mesh.surface_add_vertex(rings[corner.x][corner.y])
	_wire_mesh.surface_end()
	wire.global_transform = Transform3D.IDENTITY


## The bomb's lights blink - slow, fast once lit, each a third of a period after the last.
func _blink(delta: float) -> void:
	_blink_t += delta
	var period := BLINK_LIT if mode == Mode.LIT else BLINK_CALM
	for i in lights.size():
		lights[i].visible = fposmod(_blink_t + period * i / 3.0, period) < period * 0.5


## 33.12a: the glow (a ball 1 m across, scaled), its light and sparks - hidden till lit.
func _build_glow() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	glow = MeshInstance3D.new()
	glow.name = "BombGlow"
	glow.mesh = ball
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = GLOW_COLOR
	glow.material_override = material
	glow.top_level = true
	glow.layers = 1 << (CHARACTER_LAYER - 1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visible = false
	add_child(glow)
	glow_light = OmniLight3D.new()
	glow_light.name = "BombGlowLight"
	glow_light.top_level = true
	glow_light.light_color = GLOW_LIGHT
	glow_light.shadow_enabled = false
	glow_light.visible = false
	add_child(glow_light)
	sparks = CPUParticles3D.new()
	sparks.name = "BombSparks"
	sparks.top_level = true
	sparks.local_coords = false
	sparks.emitting = false
	sparks.amount = 48
	sparks.lifetime = 0.35
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 4.5
	sparks.gravity = Vector3(0.0, -9.8, 0.0)
	var dot := SphereMesh.new()
	dot.radius = 0.025
	dot.height = 0.05
	dot.radial_segments = 6
	dot.rings = 3
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = SPARK_COLOR
	dot.material = hot
	sparks.mesh = dot
	sparks.layers = 1 << (CHARACTER_LAYER - 1)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)


## The share of its fuse burnt (0 as it is lit, 1 at the blast); -1 not lit.
func burnt() -> float:
	var kamikaze := host as Kamikaze
	if kamikaze == null or not kamikaze.is_lit():
		return -1.0
	return clampf(1.0 - kamikaze.fuse_left() / maxf(kamikaze.tune(&"kamikaze/fuse"), 0.001), 0.0, 1.0)


## 33.12a: lit, the glow swells and beats faster, its light grows over the floor,
## the sparks spit faster - each by the share of the fuse burnt.
func _glow(delta: float) -> void:
	if glow == null:
		return
	var due := burnt()
	var lit := due >= 0.0
	glow.visible = lit
	glow_light.visible = lit
	sparks.emitting = lit
	if not lit:
		_glow_t = 0.0
		return
	_glow_t += delta * lerpf(PULSE.x, PULSE.y, due)
	var beat := 0.5 + 0.5 * sin(_glow_t * TAU)
	var bomb := bomb_at()
	var front := model.global_basis.z.normalized() if model != null else Vector3.BACK
	if not bomb.is_finite():
		bomb = global_position + Vector3.UP
	glow.global_position = bomb + front * 0.05
	glow_light.global_position = bomb + Vector3.UP * 0.4 + front * 0.4
	sparks.global_position = bomb + front * 0.12 + Vector3.UP * 0.1
	glow.scale = Vector3.ONE * lerpf(GLOW_ACROSS.x, GLOW_ACROSS.y, due) * (1.0 + GLOW_BEAT * beat)
	(glow.material_override as StandardMaterial3D).albedo_color = GLOW_COLOR * lerpf(GLOW_BRIGHT.x, GLOW_BRIGHT.y, due) * (0.6 + 0.4 * beat)
	glow_light.light_energy = lerpf(LIGHT_ENERGY.x, LIGHT_ENERGY.y, due) * (0.6 + 0.4 * beat)
	glow_light.omni_range = lerpf(LIGHT_REACH.x, LIGHT_REACH.y, due)
	sparks.speed_scale = lerpf(SPARK_PACE.x, SPARK_PACE.y, due)


## Blinking now: every this many seconds (the test's).
func blink_period() -> float:
	return BLINK_LIT if mode == Mode.LIT else BLINK_CALM


## Its right arm held out before its belly over whatever its clip does with it:
## the upper arm turned to UPPER_ARM_AIM, then the forearm to FOREARM_AIM (each
## the shortest turn of its drawn direction to the bone after it).
class HoldOut extends SkeletonModifier3D:
	var arm: int = -1
	var forearm: int = -1
	var hand: int = -1
	var frame: Basis = Basis.IDENTITY

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or arm < 0 or forearm < 0 or hand < 0:
			return
		_aim(skeleton, arm, forearm, frame * UPPER_ARM_AIM)
		_aim(skeleton, forearm, hand, frame * FOREARM_AIM)

	func _aim(skeleton: Skeleton3D, bone: int, child: int, want: Vector3) -> void:
		var pose := skeleton.get_bone_global_pose(bone)
		var along := skeleton.get_bone_global_pose(child).origin - pose.origin
		if along.length_squared() < 0.000001 or want.length_squared() < 0.000001:
			return
		pose.basis = Basis(Quaternion(along.normalized(), want.normalized())) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
