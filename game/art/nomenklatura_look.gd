## Task 71: the nomenklatura (tier 3's heavy; design.md §8ям, п. 6: a big boss in
## a walking chair - he spins up and rams, bouncing off the walls like a pinball)
## on his own model (assets/characters/nomenklatura: the chair on a turntable over
## four track pods, mixamorig_Root -> Turntable -> Hips; the man seated, no
## Spine1/Spine2, no shoulders). No Mixamo run fits a chair: his move is a roll
## made here (ROLL_*: the pods rock in pairs, the chair bobs and sways a little),
## played at speed 1 at ROLL_PACE (nomen/speed 3.5). His attack is the model's
## Nomenklatura_Spin: the spin-up 0-1 s (windup), the turn and the brake to 2.5 s
## (strike); the ram between them is ram(): the chair turning round and round
## (SPIN_*) with his roar, until stop_attack(). His hurts and death move only the
## man's upper body in his seat. He talks and shouts (Nomenklatura_Talk, _Shout).
class_name NomenklaturaLook
extends Tier3Look

const SPIN_CLIP := "Nomenklatura_Spin"
const SPIN_UP_SEC := 1.0
const RAM := "ram"
const ROOT := "mixamorig_Root"
const TURNTABLE := "mixamorig_Turntable"
const JAW := "mixamorig_Jaw"
## The pods and their phase in the roll (a diagonal pair together).
const PODS: Dictionary[String, float] = {
	"mixamorig_RightFront": 0.0, "mixamorig_LeftRear": 0.0, "mixamorig_LeftFront": PI, "mixamorig_RightRear": PI,
}
const ROLL_SEC := 0.5
## The roll plays at speed 1 at this pace (m/s, nomen/speed).
const ROLL_PACE := 3.5
const POD_PITCH := 0.07
const ROLL_BOB := 0.012
const ROLL_SWAY := 0.03
## One turn of the ram's spin.
const SPIN_TURN_SEC := 0.4
const KEYS := 12


func _own_attack() -> String:
	return SPIN_CLIP


func _hit_at(clip: Animation) -> float:
	return minf(SPIN_UP_SEC, clip.length) if clip != null else 0.0


func _upper_only() -> bool:
	return true


func _mouth_prefix() -> String:
	return "Nomenklatura"


## The ram: the chair turning round and round, his roar, until stop_attack() or strike().
func ram() -> void:
	if not has_model() or not animation_player.has_animation(_named(RAM)):
		return
	play_action(_named(RAM), -1.0, 0.0, -1.0, INF)
	_action_play_left = INF
	_attack_left = INF
	mode = Mode.ATTACK


## While its host charges (Nomenklatura.is_charging(), game-developer B's S5) the
## chair turns round and round; its charge over, the brake.
func _drive(delta: float) -> void:
	if host != null and has_model() and host.has_method(&"is_charging"):
		var charging := bool(host.call(&"is_charging"))
		var ramming := is_attacking() and current_action() == _named(RAM)
		if charging and not ramming and mode != Mode.STUN and mode != Mode.HELD and mode != Mode.THROWN:
			ram()
		elif ramming and not charging:
			strike()
	super._drive(delta)


func _pace(_run: Variant, _to_model: Transform3D) -> float:
	return ROLL_PACE / maxf(model_scale, 0.001)


func _make_run(to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	var clip := Animation.new()
	clip.length = ROLL_SEC
	var side := (to_model.basis.inverse() * Vector3.RIGHT).normalized()
	var up := (to_model.basis.inverse() * Vector3.UP).normalized()
	for pod: String in PODS:
		var phase: float = PODS[pod]
		_turn_keys(clip, to_skeleton, pod, side, func(t: float) -> float: return POD_PITCH * sin(TAU * t / ROLL_SEC + phase))
	_turn_keys(clip, to_skeleton, TURNTABLE, up, func(t: float) -> float: return ROLL_SWAY * sin(TAU * t / ROLL_SEC))
	var table := skeleton.find_bone(TURNTABLE)
	if table >= 0:
		var track := clip.add_track(Animation.TYPE_POSITION_3D)
		clip.track_set_path(track, NodePath("%s:%s" % [to_skeleton, TURNTABLE]))
		var parent := skeleton.get_bone_parent(table)
		var into := skeleton.get_bone_global_rest(parent).basis.inverse() if parent >= 0 else Basis.IDENTITY
		for i in KEYS + 1:
			var t := ROLL_SEC * i / KEYS
			var lift := ROLL_BOB * absf(sin(TAU * t / ROLL_SEC))
			clip.position_track_insert_key(track, t, skeleton.get_bone_rest(table).origin + into * (up * lift))
	return clip


## The ram's spin (RAM, round and round) with the roar's jaw.
func _extra_clips(_to_model: Transform3D, to_skeleton: NodePath) -> Dictionary:
	var spin := Animation.new()
	spin.length = SPIN_TURN_SEC
	spin.loop_mode = Animation.LOOP_LINEAR
	var up := (ArtModel.to_root(skeleton, model).basis.inverse() * Vector3.UP).normalized()
	_turn_keys(spin, to_skeleton, TURNTABLE, up, func(t: float) -> float: return TAU * t / SPIN_TURN_SEC)
	# The roar: his jaw as the spin-up leaves it (the model's Spin opens it 18°).
	var own := _own_clip(SPIN_CLIP)
	if own != null:
		for track in own.get_track_count():
			if own.track_get_type(track) == Animation.TYPE_ROTATION_3D and _bone_of(own, track) == skeleton.find_bone(JAW):
				var jaw := spin.add_track(Animation.TYPE_ROTATION_3D)
				spin.track_set_path(jaw, NodePath("%s:%s" % [to_skeleton, JAW]))
				spin.rotation_track_insert_key(jaw, 0.0, own.rotation_track_interpolate(track, SPIN_UP_SEC))
	return {RAM: spin}


## KEYS+1 keys of `bone` turned by `angle_at(t)` about `axis` (the skeleton's
## space) from its rest, over `clip`'s length.
func _turn_keys(clip: Animation, to_skeleton: NodePath, bone_name: String, axis: Vector3, angle_at: Callable) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var own := (skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion().inverse() * axis).normalized()
	var track := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(track, NodePath("%s:%s" % [to_skeleton, bone_name]))
	for i in KEYS + 1:
		var t := clip.length * i / KEYS
		clip.rotation_track_insert_key(track, t, (rest * Quaternion(own, float(angle_at.call(t)))).normalized())
