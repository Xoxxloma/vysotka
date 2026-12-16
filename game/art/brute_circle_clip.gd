## Task 68.6 (the author: «у громил с первого яруса удар вокруг — нужна другая
## анимация … сейчас анимация вообще непонятная»; of three variants he chose «об
## пол»): the tier 1 brute's circle as a clip on the game's clock - «Standing 2H
## Magic Area Attack 01» (Mixamo, the brute's anims/mixamo/circle_slam.fbx) put on
## its skeleton (MixamoClip.retarget, HIPS_ALL): both arms up and the body twisted
## back through the windup, both fists and the piston into the floor at the blow
## (the look throws dust round to the circle's edge), held, then up again.
## The clip: its windup 0 .. BLOW (the look plays it over `brute/telegraph`), the
## blow at BLOW, the pause after BLOW .. END (over `brute/recovery`). No class_name:
## preload("res://art/brute_circle_clip.gd").
extends RefCounted

const SOURCE := "res://art/characters/brute/anims/mixamo/circle_slam.fbx"
const BLOW := 0.65
const END := 1.45
## Its keys: [this clip's second, the source's second], played straight between
## them - the arms up and the twist (to 1.05), the fists down at the blow (1.4: the
## hands' lowest, the hips 0.5 m down), held, then up again.
const KEYS: Array = [[0.0, 0.1], [0.55, 1.05], [0.65, 1.4], [0.85, 1.52], [1.45, 2.9]]
const KEY_FPS := 60.0


## The clip from its source (retargeted on the brute's skeleton, HIPS_ALL); null
## without the source.
static func make(source: Animation) -> Animation:
	if source == null:
		return null
	var out := Animation.new()
	out.length = END
	var steps := int(END * KEY_FPS)
	for track in source.get_track_count():
		var kind := source.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var made := out.add_track(kind)
		out.track_set_path(made, source.track_get_path(track))
		for step in steps + 1:
			var g := END * step / steps
			var at := source_second(g)
			if kind == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(made, g, source.rotation_track_interpolate(track, at).normalized())
			else:
				out.position_track_insert_key(made, g, source.position_track_interpolate(track, at))
	return out


## The source's second at this clip's second `g` (KEYS, straight between them).
static func source_second(g: float) -> float:
	for i in range(1, KEYS.size()):
		var a: Array = KEYS[i - 1]
		var b: Array = KEYS[i]
		if g <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), inverse_lerp(float(a[0]), float(b[0]), g))
	return float(KEYS[-1][1])
