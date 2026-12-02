## The look of the hero (D-037): it walks and runs on its clips; the punches of a
## series are three parts of Punch_Combo_1 (it has four blows: left, right, then
## left and right together for the finisher), the dash is a vanish with a trail
## (rules §8г.12, DashVanish: no roll), the strike out of a dash is the
## finisher's double blow toward the aim (rules §8г.11). The grab
## holds a frame with the left arm out; letting go (the throw) shoves with the right.
## Punching, it faces where it aims; moving, where it goes.
##
## Rules §8г.15-16 (task 12): running and punching, the legs go on the run and
## the body and the arms on the blow (LegsFromRun); a teal trail behind the
## fists on a swing and a teal flash where a blow lands (PunchMarks); the blows
## faster with the fists («Рефлекс Палова»). Each blow's clip comes from its
## move: the author's Mixamo clip of the move when the model's library has it
## (MIXAMO_LIBRARY, loaded from MIXAMO_DIR), else its part of Punch_Combo_1.
class_name HeroLook
extends CharacterVisual

## The hero is never lost in a crowd (the critic's review of the run 1): where
## an enemy's body (anything) stands between him and the camera, his silhouette
## shows through in his teal (art bible §2: teal is his alone), drawn over the
## floor's red telegraphs too; where he is in plain sight nothing is added.
## A copy of each mesh of his model with XRAY_SHADER, which draws only where the
## scene's depth is nearer the camera than his body.
const XRAY_COLOR := Color(Palette.HERO, 0.9)
const XRAY_PRIORITY := 120
const XRAY_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.32, 0.78, 0.76, 0.75);
void fragment() {
	// Forward+ keeps a reversed depth: nearer is larger. Something nearer than his
	// body here hides him: only there the silhouette is drawn.
	float scene = texture(depth_texture, SCREEN_UV).r;
	if (scene <= FRAGCOORD.z + 0.00002) {
		discard;
	}
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.55 + 0.45 * rim);
}
"""
## His spot is larger and brighter than an enemy's: he is found in the crowd by it.
const HERO_SPOT_RADIUS := 1.0
const HERO_SPOT_STRENGTH := 0.85
const HERO_SPOT_GLOW := 1.4

var _xray: Array[MeshInstance3D] = []

const PUNCH := "Punch_Combo_1"
## Seconds of Punch_Combo_1 for each punch of the series: from x to y. The blow
## lands near the start of each: the fists hit `fists/windup` after the press.
const PUNCHES: Array[Vector2] = [Vector2(0.50, 0.75), Vector2(0.82, 1.0), Vector2(1.02, 1.6)]
const PUNCH_SEC := 0.22
## The strike out of a dash: the double blow, quicker.
const DASH_STRIKE := Vector2(1.02, 1.45)
const DASH_STRIKE_SEC := 0.3
## The strong strike plays the same double blow over its windup and this after it.
const STRIKE_BLOW_SEC := 0.15
## The left arm stretched out (held while the hands are full), and the shove of the throw.
const ARM_OUT_AT := 0.62
const THROW := Vector2(1.25, 1.45)
const THROW_SEC := 0.18
## The blows by move (rules §8г.16): the series' jab, cross and hook, the strong
## strike, the strike out of a dash.
const JAB := &"jab"
const CROSS := &"cross"
const HOOK := &"hook"
const STRIKE := &"strike"
const DASH_STRIKE_MOVE := &"dash_strike"
const SERIES_MOVES: Array[StringName] = [JAB, CROSS, HOOK]
## The author's clips: the library in the model's player and the folder they
## are loaded from (a .glb or .fbx named by the move, «Without Skin»).
const MIXAMO_LIBRARY := &"mixamo"
const MIXAMO_DIR := "res://art/characters/hero/anims/mixamo"
const MIXAMO_EXTENSIONS: Array[String] = ["glb", "fbx"]
## The legs take the run over a blow in this time, and give it back.
const LEGS_BLEND_SEC := 0.12
## Moving against where he faces this much (the cosine), the run goes backwards.
const BACKWARD_DOT := -0.3

var _fists: Fists
var _grab: Grab
var _strike: Strike
var _was_dashing: bool = false
var _was_holding: bool = false
## The dash's vanish and trail (rules §8г.12).
var _vanish: DashVanish
## The lean of the dash's pose is held now (a blow out of it takes its place).
var _dash_pose: bool = false
## Rules §8г.15: the legs on the run under a blow; the trails and the flashes.
var _legs: LegsFromRun
var _legs_phase: float = 0.0
var _marks: PunchMarks


func _ready() -> void:
	spot_radius = maxf(spot_radius, HERO_SPOT_RADIUS)
	spot_strength = maxf(spot_strength, HERO_SPOT_STRENGTH)
	spot_glow = maxf(spot_glow, HERO_SPOT_GLOW)
	super._ready()
	_build_xray()
	_vanish = DashVanish.new()
	_vanish.name = "DashVanish"
	_vanish.look = self
	add_child(_vanish)
	_marks = PunchMarks.new()
	_marks.name = "PunchMarks"
	_marks.look = self
	add_child(_marks)
	if skeleton != null:
		_legs = LegsFromRun.new()
		_legs.name = "LegsFromRun"
		skeleton.add_child(_legs)
	if has_model():
		_load_mixamo()
	if host == null:
		return
	Events.enemy_hit.connect(_on_enemy_hit)
	_fists = host.get_node_or_null(^"WeaponMount/Fists") as Fists
	_grab = host.get_node_or_null(^"WeaponMount/Grab") as Grab
	if _fists != null:
		_fists.swing_started.connect(_on_swing_started)
	_strike = host.get_node_or_null(^"WeaponMount/Strike") as Strike
	if _strike != null:
		_strike.windup_started.connect(_on_strike_windup)


func _drive(delta: float) -> void:
	var player := host as Player
	if player != null and has_model():
		var dashing := player.is_dashing()
		if dashing and not _was_dashing:
			_begin_dash(player)
		elif _was_dashing and not dashing:
			_end_dash()
		_was_dashing = dashing
		var holding := _grab != null and _grab.is_holding()
		if holding and not _was_holding:
			hold_pose(PUNCH, ARM_OUT_AT)
		elif _was_holding and not holding:
			play_action(PUNCH, THROW_SEC, THROW.x, THROW.y)
		_was_holding = holding
		if holding:
			face(_fists.aim_direction() if _fists != null else player.velocity)
		_drive_legs(player, delta)
		_marks.recording = is_blow_playing()
	super._drive(delta)


## Rules §8г.15: a blow (not the dash's pose, not the arm held out) plays now.
func is_blow_playing() -> bool:
	var action := current_action()
	if action.is_empty() or _dash_pose:
		return false
	return not (_grab != null and _grab.is_holding())


## Rules §8г.15: moving under an action, the legs run (walk) at the body's
## speed, backwards when he goes against where he faces.
func _drive_legs(player: Player, delta: float) -> void:
	if _legs == null:
		return
	var flat := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var speed := flat.length()
	var layered := not current_action().is_empty() and not _dash_pose and speed > MOVE_FROM
	_legs.weight = move_toward(_legs.weight, 1.0 if layered else 0.0, delta / LEGS_BLEND_SEC)
	if _legs.weight <= 0.0 or speed <= MOVE_FROM:
		return
	var running := speed > run_from
	var clip_name := run_animation if running and animation_player.has_animation(run_animation) else walk_animation
	if not animation_player.has_animation(clip_name):
		return
	var clip := animation_player.get_animation(clip_name)
	var natural := natural_run_speed if running else natural_walk_speed
	var facing := -global_basis.z
	var way := -1.0 if flat.normalized().dot(Vector3(facing.x, 0.0, facing.z).normalized()) < BACKWARD_DOT else 1.0
	_legs_phase = fposmod(_legs_phase + way * delta * clampf(speed / natural, 0.5, 2.5) / maxf(clip.length, 0.01), 1.0)
	_legs.clip = clip
	_legs.time = _legs_phase * clip.length


func legs() -> LegsFromRun:
	return _legs


func punch_marks() -> PunchMarks:
	return _marks


## Rules §8г.15: a blow of his landed - the flash there.
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or hit.source != host or hit.kind != HitInfo.KIND_MELEE or not is_instance_valid(enemy):
		return
	var heavy := hit.tag == Fists.FINISHER_TAG or hit.tag == Fists.DASH_STRIKE_TAG or hit.tag == Strike.TAG
	_marks.flash_at(PunchMarks.hit_point(enemy, host.global_position), heavy)


## Rules §8г.12: one pose of the run leaning forward, then the vanish.
func _begin_dash(player: Player) -> void:
	face(player.velocity)
	if hold_pose(run_animation, DashVanish.RUN_POSE_AT * _clip_length(run_animation)):
		_dash_pose = true
		model.rotation.x = DashVanish.LEAN
	_vanish.begin(player.dash_duration())


## The dash is over: he appears. A blow out of it may have taken the pose already.
func _end_dash() -> void:
	_vanish.finish()
	if _dash_pose:
		_drop_dash_pose()
		end_action()


func _drop_dash_pose() -> void:
	_dash_pose = false
	if model != null:
		model.rotation.x = 0.0


func _clip_length(clip: String) -> float:
	return animation_player.get_animation(clip).length if animation_player.has_animation(clip) else 0.0


## True from the start of a dash to its end (rules §8г.13: unseen all the dash).
func is_vanished() -> bool:
	return _vanish != null and _vanish.is_vanished()


func dash_vanish() -> DashVanish:
	return _vanish


func _on_swing_started() -> void:
	if not has_model():
		return
	_drop_dash_pose()
	if _fists.is_dash_striking():
		# Toward the aim, not along the dash (rules §8г.11).
		face(_fists.aim_direction())
		_play_move(DASH_STRIKE_MOVE, DASH_STRIKE_SEC / attack_speed())
		return
	face(_fists.aim_direction())
	var step := clampi(_fists.combo_step(), 0, SERIES_MOVES.size() - 1)
	# The finisher's own pause, which «Рефлекс Палова» shortens already.
	var duration := _fists.tune(&"fists/finisher_recovery") if _fists.is_finisher() else PUNCH_SEC / attack_speed()
	_play_move(SERIES_MOVES[step], duration)


## Rules §8г.16: how much faster the fists swing than by default («Рефлекс
## Палова» shortens `fists/interval`): the clips of the blows play this faster.
func attack_speed() -> float:
	if _fists == null:
		return 1.0
	var now := _fists.tune(&"fists/interval")
	return Fists.TUNING[&"fists/interval"] / now if now > 0.0 else 1.0


## The clip of `move` and its part: [name, from, to] (to -1: to its end).
func move_clip(move: StringName) -> Array:
	var own := "%s/%s" % [MIXAMO_LIBRARY, move]
	if has_model() and animation_player.has_animation(own):
		return [own, 0.0, -1.0]
	match move:
		JAB:
			return [PUNCH, PUNCHES[0].x, PUNCHES[0].y]
		CROSS:
			return [PUNCH, PUNCHES[1].x, PUNCHES[1].y]
		HOOK:
			return [PUNCH, PUNCHES[2].x, PUNCHES[2].y]
	return [PUNCH, DASH_STRIKE.x, DASH_STRIKE.y]


func _play_move(move: StringName, duration: float) -> void:
	var clip := move_clip(move)
	play_action(clip[0], duration, clip[1], clip[2])


## Rules §8г.16: puts `clip` (the author's Mixamo clip, its tracks on this
## model's skeleton) into the library as `move`'s: the blow plays it from now on.
func add_move_clip(move: StringName, clip: Animation) -> void:
	if not has_model() or clip == null:
		return
	var library: AnimationLibrary
	if animation_player.has_animation_library(MIXAMO_LIBRARY):
		library = animation_player.get_animation_library(MIXAMO_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(MIXAMO_LIBRARY, library)
	clip.loop_mode = Animation.LOOP_NONE
	if library.has_animation(move):
		library.remove_animation(move)
	library.add_animation(move, clip)


## The author's clips from MIXAMO_DIR, each on this skeleton: the bones found by
## name ("mixamorig:LeftArm" or "mixamorig_LeftArm"); rotations only, the hips
## stay over the spot.
func _load_mixamo() -> void:
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	for move: StringName in [JAB, CROSS, HOOK, STRIKE, DASH_STRIKE_MOVE]:
		for extension in MIXAMO_EXTENSIONS:
			var path := MIXAMO_DIR.path_join("%s.%s" % [move, extension])
			if not ResourceLoader.exists(path):
				continue
			var clip := _clip_of(load(path) as PackedScene, to_skeleton)
			if clip != null:
				add_move_clip(move, clip)
				break


## The longest clip of a Mixamo file's scene, its rotation tracks on the bones
## of this skeleton; null without one.
func _clip_of(scene: PackedScene, to_skeleton: NodePath) -> Animation:
	if scene == null:
		return null
	var root := scene.instantiate()
	var player := ArtModel.animation_player_of(root)
	var best: Animation = null
	if player != null:
		for clip_name in player.get_animation_list():
			var found := player.get_animation(clip_name)
			if best == null or found.length > best.length:
				best = found
	root.free()
	if best == null:
		return null
	var clip := Animation.new()
	clip.length = best.length
	for track in best.get_track_count():
		if best.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(best.track_get_path(track).get_concatenated_subnames()).replace(":", "_")
		if skeleton.find_bone(bone) < 0:
			continue
		var copy := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(copy, NodePath("%s:%s" % [to_skeleton, bone]))
		for key in best.track_get_key_count(track):
			clip.rotation_track_insert_key(copy, best.track_get_key_time(track, key), best.track_get_key_value(track, key))
	return clip


## The strong strike (rules §8в.1): the finisher's double blow over the windup
## and the blow, no clip of its own on the playtest.
func _on_strike_windup() -> void:
	if not has_model():
		return
	_drop_dash_pose()
	face(_strike.aim_direction())
	_play_move(STRIKE, _strike.windup() + STRIKE_BLOW_SEC)


## The silhouette through the crowd: a copy of every mesh of the model, on the
## same skeleton, drawn only where something hides him.
func _build_xray() -> void:
	if not has_model():
		return
	var shader := Shader.new()
	shader.code = XRAY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"color", XRAY_COLOR)
	material.render_priority = XRAY_PRIORITY
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var ghost := mesh.duplicate() as MeshInstance3D
		ghost.name = "%sXray" % mesh.name
		ghost.material_override = material
		ghost.material_overlay = null
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.get_parent().add_child(ghost)
		ghost.transform = mesh.transform
		_xray.append(ghost)


## The copies that draw his silhouette through the crowd.
func xray_meshes() -> Array[MeshInstance3D]:
	return _xray
