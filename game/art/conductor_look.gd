## The Conductor (tier 4's boss, docs/tasks/115_conductor_fight.md) on his model: his body on the project's clips,
## his six arms and his back posed over them (conductor_arms.gd), the batons' lights (conductor_batons.gd), the
## tailcoat's swing (conductor_coat.gd). The fight calls only: pose, strike, rest, conduct, set_conducting, set_pairs,
## set_pair, set_batons, flash, break_last. No class_name: preload("res://art/conductor_look.gd").
extends Tier4Look

const ARMS := preload("res://art/conductor_arms.gd")
const BATONS := preload("res://art/conductor_batons.gd")
const COAT := preload("res://art/conductor_coat.gd")
const FEET := preload("res://art/conductor_feet.gd")
const STANCE := preload("res://art/conductor_stance.gd")

## What he does: a blow's warning, or how he stands (OPEN broken off, BOW bent to the hall).
const Pose := ARMS.Pose
const PAIRS := 3
## His lunge is the corps dancer's.
const LUNGE_CLIP := "res://art/characters/corps_ballet/anims/mixamo/corps_lunge.fbx"
const DEATH_CLIP := "death_knee"
## His gilt and brass keep their own dull tone and stand out of the cloth round them (the toon greys and evens
## every paint): how much of their hue, how much of the evening.
const KEEP_HUE := 0.8
const FLATTEN := 0.35
## The one that breaks last: his own right hand's.
const LAST := 3
## His feet's stance under a pose (conductor_stance.gd); none said - he stands.
const STANCES: Dictionary[Pose, String] = {
	Pose.OPEN: STANCE.DROOP, Pose.UPBEAT: STANCE.CROUCH, Pose.STUCK: STANCE.CAUGHT,
}
## How a cadenza turns him while its blow lasts: the turns round and whether he goes back the same way.
const SPINS: Dictionary[Pose, Vector2] = {
	Pose.CADENZA: Vector2(1.0, 0.0), Pose.CADENZA_BACK: Vector2(1.0, 1.0), Pose.CADENZA_TWO: Vector2(0.5, 0.0),
}
## His fall to his knees: the seconds of the death's clip.
const KNEEL := Vector2(0.4, 1.7)
## He sinks no quicker than this, however short the snap.
const KNEEL_SEC := 1.2

var arms: ARMS
var batons: BATONS
var feet: FEET
var coat: SpringBoneSimulator3D
var _spin_left: float = 0.0
var _spin_sec: float = 1.0
var _spin_way: float = 1.0
var _spin: Vector2 = Vector2.ZERO
## The place of the hall each pair shows (the world) and the seconds it still does.
var _shown_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _shown_left: Array[float] = [0.0, 0.0, 0.0]


func _attack_path() -> String:
	return LUNGE_CLIP


## His feet are stood on the floor every frame (conductor_feet.gd), not clip by clip.
func _grounds() -> bool:
	return false


func _clip_path(part: String) -> String:
	return HERO_DIR % DEATH_CLIP if part == DEATH else super._clip_path(part)


func _extra_clips(to_model: Transform3D, to_skeleton: NodePath) -> Dictionary:
	var clips := {}
	for stance in STANCE.POSES:
		clips[stance] = STANCE.clip_of(stance, skeleton, to_model, to_skeleton)
	return clips


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model():
		return
	fit_death(DEATH_CLIP)
	_stand(STANCE.STAND)
	_hold_gilt()
	var made_batons := BATONS.new()
	if made_batons.build(model, ARMS.PAIRS, 1 << (CHARACTER_LAYER - 1)):
		batons = made_batons
	feet = FEET.new()
	feet.name = "Feet"
	skeleton.add_child(feet)
	if not feet.build(body_meshes(), _flinch):
		push_warning("art: %s has no feet to stand on" % model_name)
	elif animation_player.has_animation(run_animation):
		feet.learn_stride(animation_player.get_animation(run_animation))
	# After his feet: his hands keep their height over the floor.
	var made_arms := ARMS.new()
	made_arms.name = "Arms"
	skeleton.add_child(made_arms)
	if made_arms.build(model, ArtModel.to_root(skeleton, model), _flinch):
		arms = made_arms
	else:
		push_warning("art: %s has no machine arms" % model_name)
		made_arms.queue_free()
	# He comes with every light burning.
	set_pairs(PAIRS)
	# After his arms and his back: the coat hangs from the back as it is bent.
	coat = COAT.build(skeleton, skeleton_units() / model_scale)


# --- the fight's calls -------------------------------------------------------------

## The warning of `kind` begins, its blow in `seconds` of the waltz. `side`: his hand (-1 left, +1 right) a wave or a sweep is
## drawn with, or the way a cadenza goes.
func pose(kind: Pose, seconds: float, side: int = 0) -> void:
	if arms == null:
		return
	_spin_left = 0.0
	# The file's +X is his left.
	arms.show_pose(kind, -1.0 if side > 0 else 1.0, seconds)
	if kind == Pose.LUNGE:
		windup(seconds)
	else:
		stop_attack()
	var stance: String = STANCES.get(kind, STANCE.STAND)
	_stand(stance)


## The blow of the pose shown, `seconds` long (a cadenza's: all its turning, there and back together).
func strike(seconds: float = -1.0) -> void:
	if arms == null:
		return
	arms.strike(seconds)
	if arms.shown == Pose.LUNGE:
		super.strike(seconds)
	elif SPINS.has(arms.shown):
		_spin = SPINS[arms.shown]
		_spin_sec = maxf(seconds, 0.05)
		_spin_left = _spin_sec
		_spin_way = arms.side


func rest() -> void:
	pose(Pose.IDLE, 0.0)


## The batons of `pair` (0 the upper, 1 the middle, 2 the lower) show `place` (the world) for `seconds`, whatever pose
## the others are in: he leads that section, or plays for it.
func conduct(pair: int, place: Vector3, seconds: float) -> void:
	_shown_at[pair] = place
	_shown_left[pair] = seconds


## On his podium: his figures are the widest there.
func set_conducting(on: bool) -> void:
	if arms != null:
		arms.figures.conducting = on


## The waltz his figures change to and his phase: the later, the quicker and the wider.
func hear(lead: MusicLead, phase: int) -> void:
	if arms != null:
		arms.figures.lead = lead
		arms.figures.phase = phase


## `count` pairs burn (3..0): they go out from the top down.
func set_pairs(count: int) -> void:
	_burn((PAIRS - count) * 2)


## One pair's lights (0 the upper, 1 the middle, 2 the lower): a section's own.
func set_pair(pair: int, on: bool) -> void:
	if arms == null:
		return
	var burning := arms.lit.duplicate()
	burning[pair * 2] = on
	burning[pair * 2 + 1] = on
	_light(burning)


## `count` single batons burn (0..6), from the bottom up: the forte lights them one by one.
func set_batons(count: int) -> void:
	_burn(ARMS.COUNT - count)


## His end: every light out, the last baton snaps, he goes down on his knees and stays there.
## `seconds`: the snap's, the silence comes after it.
func break_last(seconds: float) -> void:
	set_batons(0)
	pose(Pose.OPEN, seconds)
	if batons != null:
		batons.snap(LAST)
	play_action(_named(DEATH), maxf(seconds, KNEEL_SEC), KNEEL.x, KNEEL.y, INF)


## The corpse: nothing holds his arms up.
func _on_died(hit: HitInfo) -> void:
	if arms != null:
		arms.show_pose(Pose.OPEN, 1.0, 0.0)
		arms.advance(1.0)
		arms.limp = true
	super._on_died(hit)


# --- its motion ----------------------------------------------------------------------

## The six from `first` on burn, those above it are out.
func _burn(first: int) -> void:
	var burning: Array[bool] = []
	for index in ARMS.COUNT:
		burning.append(index >= first)
	_light(burning)


func _light(burning: Array[bool]) -> void:
	if arms != null:
		arms.lit = burning
	if batons != null:
		batons.show_lit(burning)


func _hold_gilt() -> void:
	for mesh in body_meshes():
		for surface in mesh.get_surface_override_material_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				toon.set_shader_parameter(&"keep_hue", KEEP_HUE)
				toon.set_shader_parameter(&"flatten", FLATTEN)


## The clip he stands on from now.
func _stand(clip_name: String) -> void:
	var wanted := _named(clip_name)
	if idle_animation == wanted or not animation_player.has_animation(wanted):
		return
	idle_animation = wanted
	_apply_movement(true)


func _drive(delta: float) -> void:
	super._drive(delta)
	if arms == null:
		return
	# What he shows of the fight goes by the waltz's own seconds.
	delta *= arms.figures.lead.pace_now()
	arms.figures.walking = _moving
	_point(delta)
	arms.advance(delta)
	feet.striding = _moving and current_action().is_empty()
	feet.advance(delta)
	# A cadenza turns him round: the arms stand in a wheel, wedge after wedge.
	if _spin_left > 0.0:
		_spin_left = maxf(_spin_left - delta, 0.0)
	model.rotation.y = PI + _spin_way * TAU * _spun(1.0 - _spin_left / _spin_sec) if _spin_left > 0.0 else PI


## The turns made at `share` of the cadenza's time.
func _spun(share: float) -> float:
	return _spin.x * (1.0 - absf(1.0 - share * 2.0) if _spin.y > 0.0 else share)


## The places his pairs show, as he stands now.
func _point(delta: float) -> void:
	for pair in PAIRS:
		if _shown_left[pair] <= 0.0:
			continue
		_shown_left[pair] -= delta
		var way := model.to_local(_shown_at[pair]) if _shown_left[pair] > 0.0 else Vector3.ZERO
		arms.point_at(pair, way)
