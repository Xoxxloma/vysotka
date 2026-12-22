## Task 105.2: Скрипач (tier 4; 84.1; tier4.md: arcs through the hall) on his model
## (assets/characters/violinist, the third try: two empty hands, the right one a
## machine's). The author: «перерабатывай скрипача как ты сказал» - his violin and
## his bow are Godot's things in his hands: the violin under his chin, held by the
## left hand along its forearm; the bow a blade with a red string in the machine hand,
## along its forearm (his weapon: the red of his iron). He stands playing (Mixamo's
## «Playing A Short Piece On The Violin»), runs on the warden's run and cuts with
## «Outward Slashing With A Sword», its blow where the hands are furthest ahead.
extends Tier4Look

const PLAY := "violin_play"
const SLASH := "violin_slash"
## The part of «Playing A Short Piece» (40.5 s) he plays in, the violin up (s).
const PLAYING := Vector2(5.0, 33.0)
## The violin (m): its body, its neck (held in the left hand).
const VIOLIN_BODY := Vector3(0.21, 0.06, 0.36)
const VIOLIN_NECK := Vector3(0.05, 0.035, 0.24)
const WOOD := Color(0.2, 0.11, 0.07)
const NECK := Color(0.06, 0.05, 0.05)
## The bow-blade (m): its size, how far past the wrist it starts, its steel; the string along it.
const BLADE := Vector3(0.035, 0.012, 0.85)
const BLADE_FROM_WRIST := 0.1
const STEEL := Color(0.38, 0.39, 0.41)
const STRING_WIDTH := 0.008

var violin: Node3D
var bow: Node3D


func _idle_clip() -> String:
	return PLAY


func _attack_path() -> String:
	return _own_anim(SLASH)


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or not animation_player.has_animation(_named(IDLE)):
		return
	# Placed as he plays (his idle's middle), riding his hands through every clip.
	var clip := animation_player.get_animation(_named(IDLE))
	var poses := MixamoClip.pose_at(clip, skeleton, clip.length * 0.5)
	var up := MixamoClip.frame_of(skeleton).y
	var units := skeleton_units()
	var left := _bone_at(poses, "LeftHand")
	var right := _bone_at(poses, "RightHand")
	var chin := (_bone_at(poses, "Neck") + _bone_at(poses, "Head")) * 0.5
	# The violin from the left hand to his chin, its belly up.
	var along := (chin - left).normalized()
	var across := along.cross(up).normalized()
	var face := across.cross(along).normalized()
	violin = ride_bone_posed("LeftHand", poses, Transform3D(Basis(across, face, along), left), "Violin")
	if violin != null:
		var reach := minf(left.distance_to(chin) / units, VIOLIN_BODY.z + VIOLIN_NECK.z)
		# Its neck in his hand, its body under his chin.
		box(violin, VIOLIN_NECK, Vector3(0.0, 0.0, VIOLIN_NECK.z * 0.5), paint(NECK), "Neck")
		box(violin, VIOLIN_BODY, Vector3(0.0, 0.0, maxf(reach - VIOLIN_BODY.z * 0.5, VIOLIN_NECK.z)), paint(WOOD), "Body")
	# The bow from the machine hand across the strings near the violin's body, on past them.
	var strings := left + along * (VIOLIN_NECK.z + VIOLIN_BODY.z * 0.4) * units
	var way := (strings - right).normalized()
	var side := way.cross(up).normalized()
	bow = ride_bone_posed("RightHand", poses, Transform3D(Basis(side, side.cross(way).normalized(), way), right), "Bow")
	if bow != null:
		box(bow, BLADE, Vector3(0.0, 0.0, BLADE.z * 0.5 + BLADE_FROM_WRIST), paint(STEEL), "Blade")
	dress_things([violin, bow])
	if bow != null:
		# The red string beside the blade, lit (no toon: it would grey it).
		var string := box(bow, Vector3(STRING_WIDTH, STRING_WIDTH, BLADE.z * 0.92), Vector3(BLADE.x * 0.5 + STRING_WIDTH, 0.0, BLADE.z * 0.5 + BLADE_FROM_WRIST), paint(IRON_RED, 1.2), "String")
		adopt(string)


## Where the bone `short` (a Mixamo name without its prefix) is in `poses` (MixamoClip.pose_at's);
## ZERO with no such bone.
func _bone_at(poses: Dictionary, short: String) -> Vector3:
	var index := skeleton.find_bone(MixamoClip.BONE_PREFIX + short)
	return (poses[index] as Transform3D).origin if index >= 0 else Vector3.ZERO


## His playing without the violin raised at its start and lowered at its end.
func _window(path: String) -> Vector2:
	return PLAYING if path == _own_anim(PLAY) else Vector2.ZERO
