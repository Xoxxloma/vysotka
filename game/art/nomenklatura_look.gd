## The nomenklatura's look (tier 3's heavy, design.md §8ям, п. 6) on his own model, a man in a walking chair:
## his move a roll made here (ROLL_*: no Mixamo run fits a chair), his attack the model's Nomenklatura_Spin with
## ram() turning the chair round and round between its windup and its brake; hurts move his upper body only.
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
## His death in his seat (slump): a Mixamo clip's upper body, from the blow to the chin on his chest - past it the clip
## lifts the head again. Blended in over SLUMP_BLEND: his chair may be turning.
const SLUMP := "slump"
const SLUMP_FROM := "death_knee"
const SLUMP_WINDOW := Vector2(0.1, 1.56)
const SLUMP_BLEND := 0.15
## The model's lit materials (its eyes, its screens), a dead glass once he slumps: the toon lights any red paint, so
## another part's paint would leave his eyes burning.
const LIT: Array[String] = ["Signal", "Phosphor"]
const DEAD_GLASS := Color(0.06, 0.07, 0.09)

var _dead_glass: ShaderMaterial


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


## His host is to die in his seat by slump(): no corpse of him is made, his dead glass is ready.
func will_slump() -> void:
	death_animation = ""
	var glass := StandardMaterial3D.new()
	glass.albedo_color = DEAD_GLASS
	_dead_glass = ArtToon.toon_material(glass, ArtToon.mode)


## Dead in his seat, in `seconds`, the pose kept: his head on his chest, his eyes and screens out, no red spot under
## him. After will_slump().
func slump(seconds: float) -> void:
	if not has_model() or not animation_player.has_animation(_named(SLUMP)):
		return
	_attack_left = 0.0
	mode = Mode.MOVE
	blend_next(SLUMP_BLEND)
	play_action(_named(SLUMP), seconds, SLUMP_WINDOW.x, SLUMP_WINDOW.y, INF)
	if spot != null:
		spot.visible = false
	for mesh in body_meshes():
		for surface in mesh.mesh.get_surface_count():
			if LIT.has(mesh.mesh.surface_get_material(surface).resource_name):
				mesh.set_surface_override_material(surface, _dead_glass)


## While its host charges (Nomenklatura.is_charging()) the
## chair turns round and round; its charge over, the brake.
func _drive(delta: float) -> void:
	var brute := host as Brute
	if brute != null and has_model():
		var charging := brute.is_charging()
		var ramming := is_attacking() and current_action() == _named(RAM)
		if charging and not ramming and mode != Mode.STUN:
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


## The ram's spin (RAM, round and round) with the roar's jaw, and his death in his seat (SLUMP).
func _extra_clips(to_model: Transform3D, to_skeleton: NodePath) -> Dictionary:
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
	var out := {RAM: spin}
	var slumped := _retarget(HERO_DIR % SLUMP_FROM, MixamoClip.HIPS_NONE, to_model, to_skeleton)
	if slumped != null:
		_keep_only(slumped, UPPER_BONES)
		out[SLUMP] = slumped
	return out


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
