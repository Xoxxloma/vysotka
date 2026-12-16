## Task 68.6 (the author: «у громил с первого яруса удар вокруг — нужна другая
## анимация … сейчас анимация вообще непонятная»): variants of the tier 1 brute's
## circle as clips on the game's clock, made of Mixamo clips already in the project
## put on its skeleton (MixamoClip.retarget, HIPS_ALL). Shown to the author side by
## side; `brute/circle_clip` picks one (0: the code's poses, as before):
## 1 «Волчок» - «Standing Melee Attack Horizontal» (the creep's attack_horizontal):
##   the piston drawn back through the windup, then the whole body turned one full
##   round with it out at the blow (the clip's own sweep of ~230° and a turn of the
##   hips added to 360°), slowing to a stop facing as it began;
## 2 «Об пол» - «Standing 2H Magic Area Attack 01» (the hero's pulse_ground): both
##   arms up and the body twisted back through the windup, both fists and the piston
##   into the floor at the blow (the look throws dust round to the circle's edge);
## 3 «Размах» - «Standing 2H Magic Area Attack 02» (the hero's cursed_cast): crouched,
##   arms drawn in through the windup, flung out wide to both sides at the blow.
## Each clip: its windup 0 .. BLOW (the look plays it over `brute/telegraph`), the
## blow at BLOW, the pause after BLOW .. END (over `brute/recovery`). No class_name:
## preload("res://art/brute_circle_clip.gd").
extends RefCounted

const SPIN := 1
const FLOOR := 2
const WIDE := 3
## The source of each variant (res:// FBX) and its keys: [this clip's second, the
## source's second] - played straight between them.
const SOURCES: Dictionary[int, String] = {
	SPIN: "res://art/characters/creep_blades/anims/mixamo/attack_horizontal.fbx",
	FLOOR: "res://art/characters/hero/anims/mixamo/pulse_ground.fbx",
	WIDE: "res://art/characters/hero/anims/mixamo/cursed_cast.fbx",
}
const BLOW := 0.65
const END := 1.45
const KEYS: Dictionary[int, Array] = {
	# The sweep's wind back (0.5 s, the piston raised behind), its swing through the
	# blow (0.53 .. 1.1), its way back to the stance.
	SPIN: [[0.0, 0.0], [0.45, 0.5], [0.55, 0.53], [0.85, 1.1], [1.45, 2.4]],
	# The arms up and the twist (to 1.05), the fists down at the blow (1.4: the hands'
	# lowest, the hips 0.5 m down), held, then up again.
	FLOOR: [[0.0, 0.1], [0.55, 1.05], [0.65, 1.4], [0.85, 1.52], [1.45, 2.9]],
	# Crouched and gathered (1.55), flung wide at the blow (1.8), held wide, back.
	WIDE: [[0.0, 0.0], [0.55, 1.55], [0.65, 1.8], [0.95, 2.2], [1.45, 3.27]],
}
## «Волчок»: its spin - one round from SPIN_FROM (the clip's own turn till then),
## most of it by SPIN_FAST, the rest slowing to END.
const SPIN_FROM := 0.55
const SPIN_FAST := 0.85
const SPIN_SLOW_DEG := 40.0
const KEY_FPS := 60.0
const LEFT_ARM := "mixamorig_LeftArm"
const RIGHT_ARM := "mixamorig_RightArm"


## The variant's clip on `skeleton` from its source (retargeted, HIPS_ALL); null
## without the source.
static func make(variant: int, source: Animation, skeleton: Skeleton3D) -> Animation:
	if source == null or not KEYS.has(variant):
		return null
	var up := MixamoClip.frame_of(skeleton).y.normalized()
	var out := Animation.new()
	out.length = END
	var steps := int(END * KEY_FPS)
	var spins := _spins(variant, source, skeleton, up, steps)
	# The spin turns the body round its hips' place at rest (the skeleton's origin
	# is 0.28 m before them: round it the body went 0.6 m off its spot).
	var hips_bone := skeleton.find_bone(MixamoClip.HIPS)
	var pivot := skeleton.get_bone_rest(hips_bone).origin if hips_bone >= 0 else Vector3.ZERO
	pivot -= up * pivot.dot(up)
	for track in source.get_track_count():
		var kind := source.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var made := out.add_track(kind)
		var path := source.track_get_path(track)
		out.track_set_path(made, path)
		var hips := String(path.get_concatenated_subnames()) == MixamoClip.HIPS
		for step in steps + 1:
			var g := END * step / steps
			var at := source_second(variant, g)
			var turn := Quaternion(up, spins[step]) if hips else Quaternion.IDENTITY
			if kind == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(made, g, (turn * source.rotation_track_interpolate(track, at)).normalized())
			else:
				out.position_track_insert_key(made, g, pivot + turn * (source.position_track_interpolate(track, at) - pivot))
	return out


## The source's second at this clip's second `g` (KEYS, straight between them).
static func source_second(variant: int, g: float) -> float:
	var keys: Array = KEYS[variant]
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if g <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), inverse_lerp(float(a[0]), float(b[0]), g))
	return float(keys[-1][1])


## The turn added to the hips at each step (radians): none but in «Волчок», where
## the body's heading (its shoulders' line, the clip's own turn and this one) goes
## one round from SPIN_FROM - by SPIN_FAST all of it but SPIN_SLOW_DEG, the rest
## easing out by END, where the added turn is a whole round (as it began).
static func _spins(variant: int, source: Animation, skeleton: Skeleton3D, up: Vector3, steps: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(steps + 1)
	if variant != SPIN:
		return out
	var own := PackedFloat32Array()
	own.resize(steps + 1)
	var first := Vector3.ZERO
	var last := 0.0
	for step in steps + 1:
		var pose: Dictionary = MixamoClip.pose_at(source, skeleton, source_second(variant, END * step / steps))
		var line := (pose[skeleton.find_bone(RIGHT_ARM)] as Transform3D).origin - (pose[skeleton.find_bone(LEFT_ARM)] as Transform3D).origin
		line = (line - up * line.dot(up)).normalized()
		if step == 0:
			first = line
		var side := up.cross(first)
		var heading := atan2(line.dot(side), line.dot(first))
		# Unwrapped along the steps.
		last = heading if step == 0 else last + wrapf(heading - wrapf(last, -PI, PI), -PI, PI)
		own[step] = last
	var from := int(SPIN_FROM * KEY_FPS)
	var fast := int(SPIN_FAST * KEY_FPS)
	var start := own[from]
	var whole := own[steps] + TAU
	for step in range(from, steps + 1):
		var wanted: float
		if step <= fast:
			wanted = lerpf(start, whole - deg_to_rad(SPIN_SLOW_DEG), smoothstep(0.0, 1.0, float(step - from) / (fast - from)))
		else:
			var u := float(step - fast) / (steps - fast)
			wanted = lerpf(whole - deg_to_rad(SPIN_SLOW_DEG), whole, 1.0 - (1.0 - u) * (1.0 - u))
		out[step] = wanted - own[step]
	return out
