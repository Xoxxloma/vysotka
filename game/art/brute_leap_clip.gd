## Task 60.11 (the author on the sheet of the three Mixamo clips: «ну попробуй сделай
## смесь и тоже покажи», then «4» - the mix): the brute's «Наскок» (brute_leap.gd) as
## one clip on the game's clock, made of two of the author's clips on its skeleton
## (MixamoClip.retarget, HIPS_ALL):
## - 0 .. WINDUP_END (the windup, `brute/leap_windup` 0.6 s): «Mutant Jump Attack»
##   from its start to its takeoff (TAKEOFF) - the crouch, the piston swung up;
## - WINDUP_END .. LAND (the jump, `brute/leap_sec` 0.28 s): its flight (TAKEOFF ..
##   FLIGHT_END) squeezed in, the hips' rise × RISE_SHARE (up to ~0.76 m on the
##   brute of 1.2), their way along taken out - the code moves the body its 4 m;
##   over its second half «Mutant Punch» comes in to its blow of the right hand,
##   the piston, at the landing (PUNCH_BLOW);
## - LAND .. END (open, `brute/leap_recovery` 0.8 s): the thrust held HOLD, then the
##   upper body straight back to the punch's stance (not through its second swing),
##   the legs and the hips kept where it landed (no foot slides).
## The look plays each part over its state's own time. No class_name:
## preload("res://art/brute_leap_clip.gd").
extends RefCounted

const WINDUP_END := 0.6
const LAND := 0.88
const END := 1.68
const TAKEOFF := 0.57
const FLIGHT_END := 1.30
const PUNCH_BLOW := 0.28
const PUNCH_END := 1.1
const HOLD := 0.35
## The punch comes in over this share of the flight; it starts from this second.
const PUNCH_IN := Vector2(0.5, 1.0)
const PUNCH_FROM := 0.12
## The flight's hips over the stance × this (the clip's own 2.2 m -> ~0.6-0.8 m).
const RISE_SHARE := 0.28
const KEY_FPS := 60.0


## The mix of `jump` and `punch` (both on `skeleton`, HIPS_ALL).
static func make(jump: Animation, punch: Animation, skeleton: Skeleton3D) -> Animation:
	var up := MixamoClip.frame_of(skeleton).y.normalized()
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	var rest := skeleton.get_bone_rest(hips).origin if hips >= 0 else Vector3.ZERO
	var out := Animation.new()
	out.length = END
	var pairs: Array[Array] = []
	for track in jump.get_track_count():
		var kind := jump.track_get_type(track)
		var other := punch.find_track(jump.track_get_path(track), kind)
		if other < 0 or (kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D):
			continue
		var made := out.add_track(kind)
		out.track_set_path(made, jump.track_get_path(track))
		var bone := String(jump.track_get_path(track).get_concatenated_subnames())
		var keep := bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe") or bone == MixamoClip.HIPS
		pairs.append([track, other, made, kind, keep])
	var take_along := _flat(_hips_at(jump, TAKEOFF) - rest, up)
	var steps := int(END * KEY_FPS)
	for step in steps + 1:
		var g := END * step / steps
		var at := _moment(g)
		for pair: Array in pairs:
			var back: float = 0.0 if pair[4] else at.back
			if pair[3] == Animation.TYPE_ROTATION_3D:
				var hand := punch.rotation_track_interpolate(pair[1], at.punch).slerp(punch.rotation_track_interpolate(pair[1], PUNCH_END), back)
				out.rotation_track_insert_key(pair[2], g, jump.rotation_track_interpolate(pair[0], at.jump).slerp(hand, at.mix).normalized())
			else:
				var pj := jump.position_track_interpolate(pair[0], at.jump) - rest
				var pp := punch.position_track_interpolate(pair[1], at.punch).lerp(punch.position_track_interpolate(pair[1], PUNCH_END), back) - rest
				var rise := pj.dot(up)
				if at.flight and rise > 0.0:
					rise *= RISE_SHARE
				var along := _flat(pj, up)
				if at.flight:
					along = take_along.lerp(_flat(pp, up), smoothstep(0.0, 1.0, (g - WINDUP_END) / (LAND - WINDUP_END)))
				elif g > LAND:
					along = _flat(pp, up)
				out.position_track_insert_key(pair[2], g, rest + along + up * lerpf(rise, pp.dot(up), at.mix))
	return out


## What plays at the mix's second `g`: the jump's second, the punch's, the share of
## the punch, its way back to its stance, in flight.
static func _moment(g: float) -> Dictionary:
	var at := {"jump": TAKEOFF * g / WINDUP_END, "punch": PUNCH_FROM, "mix": 0.0, "back": 0.0, "flight": false}
	if g > WINDUP_END and g <= LAND:
		var u := (g - WINDUP_END) / (LAND - WINDUP_END)
		at.jump = lerpf(TAKEOFF, FLIGHT_END, u)
		at.mix = smoothstep(PUNCH_IN.x, PUNCH_IN.y, u)
		at.punch = lerpf(PUNCH_FROM, PUNCH_BLOW, smoothstep(PUNCH_IN.x, 1.0, u))
		at.flight = true
	elif g > LAND:
		var after := g - LAND
		at.jump = FLIGHT_END
		at.mix = 1.0
		at.punch = PUNCH_BLOW + 0.02 * minf(after / HOLD, 1.0)
		at.back = smoothstep(0.0, 1.0, (after - HOLD) / (END - LAND - HOLD)) if after > HOLD else 0.0
	return at


static func _hips_at(clip: Animation, time: float) -> Vector3:
	for track in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(track).get_concatenated_subnames()) == MixamoClip.HIPS:
			return clip.position_track_interpolate(track, time)
	return Vector3.ZERO


static func _flat(v: Vector3, up: Vector3) -> Vector3:
	return v - up * v.dot(up)
