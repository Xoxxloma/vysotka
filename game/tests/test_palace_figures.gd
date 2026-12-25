## Rules §8ш, the residents of tier 4 in their own rooms: what each holds is in his hand, the two of them who sit are in
## their room's seats and stay there, and what moves by itself on them moves.
extends "res://tests/resident_case.gd"

const PARTS := preload("res://tests/stubs/figure_parts.gd")
const IMPLANTS := preload("res://art/implants.gd")
## A hand holds a thing or lies on it: its palm's middle this far from the thing at most, metres.
const HELD := 0.08


func _tier() -> int:
	return 4


## `id` met in his room, his figure in his pose.
func _shown(id: StringName) -> CharacterVisual:
	if _director == null:
		await _meet(id, 118700)
	else:
		await _enter_his_room(id)
	await frames(10)
	return _director.resident().get_node(^"Look") as CharacterVisual


static func _kit(room: Node, part: String) -> Node3D:
	return room.find_children(part, "Node3D", true, false)[0] as Node3D


## `side`'s palm: the wrist and the fingers' one bone, the palm between them.
static func _palm(look: CharacterVisual, side: String) -> Array[Node3D]:
	return [PARTS.worn(look, side + "Hand"), PARTS.worn(look, side + "HandMiddle4")]


static func _between(pair: Array[Node3D]) -> Vector3:
	return (pair[0].global_position + pair[1].global_position) * 0.5


## How far `at` is from the middle line of `bar` (a KitItem along its own X), metres.
static func _off(bar: KitItem, at: Vector3) -> float:
	var half := bar.global_basis.x.normalized() * bar.size.x * 0.5
	return at.distance_to(Geometry3D.get_closest_point_to_segment(at, bar.global_position - half, bar.global_position + half))


func test_the_lightman_stands_at_his_spotlight_a_hand_on_its_bar() -> bool:
	var look := await _shown(&"lightman")
	var grip := _kit(_scene, "Grip") as KitItem
	var palm := _palm(look, "Right")
	var elbow := PARTS.worn(look, "RightForeArm")
	var shoulder := PARTS.worn(look, "RightArm")
	await frames(2)
	check(_off(grip, _between(palm)) < HELD, "his hand on the grip, %.2f m off it" % _off(grip, _between(palm)))
	var bent := rad_to_deg((shoulder.global_position - elbow.global_position).angle_to(palm[0].global_position - elbow.global_position))
	check(bent > 75.0 and bent < 115.0, "his elbow about square, %.0f degrees" % bent)
	return true


func test_the_prompter_s_lines_run_on_a_glass_his_eyes_seen_through() -> bool:
	var look := await _shown(&"prompter")
	var glasses := PARTS.meshes(look, "*Glass")
	check_eq(glasses.size(), 1, "one glass before his face")
	for mode: ArtToon.Mode in [ArtToon.Mode.BANDS, ArtToon.Mode.INK]:
		ArtToon.apply(look.model, mode)
		var paint := glasses[0].material_override as ShaderMaterial
		check(paint != null and paint.shader == IMPLANTS.GLASS_SHADER, "a clear glass through the toons")
	var palm := _palm(look, "Right")
	await frames(2)
	var up := (palm[1].global_position - palm[0].global_position).normalized().y
	check(up > 0.9, "his finger up, %.2f" % up)
	return true


func test_the_tuner_s_ears_turn_each_by_itself() -> bool:
	var look := await _shown(&"tuner")
	var fans := PARTS.meshes(look, "FanLeft") + PARTS.meshes(look, "FanRight")
	check_eq(fans.size(), 2, "control: an ear a side")
	var turning := look.get_node(^"TurningParts")
	var most: Array[float] = [0.0, 0.0]
	var apart := 0.0
	var from: Array[Basis] = [fans[0].skin.get_bind_pose(0).basis, fans[1].skin.get_bind_pose(0).basis]
	for i in 80:
		turning._process(0.1)
		var now: Array[float] = []
		for k in 2:
			now.append(rad_to_deg(from[k].get_rotation_quaternion().angle_to(fans[k].skin.get_bind_pose(0).basis.get_rotation_quaternion())))
			most[k] = maxf(most[k], now[k])
		apart = maxf(apart, absf(now[0] - now[1]))
	check(most[0] > 10.0 and most[1] > 10.0, "both turn, %.0f and %.0f degrees" % [most[0], most[1]])
	check(apart > 10.0, "not together, %.0f degrees apart" % apart)
	return true


func test_the_seated_two_sit_in_their_rooms_seats_and_stay() -> bool:
	for id: StringName in [&"fifth_left", &"guest"]:
		var look := await _shown(id)
		var him := _director.resident()
		var seat: Vector3 = him.layout.get_meta(Resident.SEAT_META)
		var hips := PARTS.worn(look, "Hips")
		await frames(2)
		var off := hips.global_position - Vector3(seat.x, 0.0, seat.z)
		check(Vector2(off.x, off.z).length() < 0.4, "%s: over the seat, %.2f m off its middle" % [id, Vector2(off.x, off.z).length()])
		check(off.y > 0.3 and off.y < 0.8, "%s: on it, the hips %.2f m up" % [id, off.y])
		var stood := him.position
		him.flinch(Vector3.RIGHT)
		await physics_frames(20)
		check(him.position.distance_to(stood) < 0.01, "%s: a blow moves nobody off a seat" % id)
	return true


func test_the_fifth_s_feet_dance_while_she_sits() -> bool:
	var look := await _shown(&"fifth_left")
	var dance := look.skeleton.get_node(^"PointeFeet")
	var feet: Array[Node3D] = [PARTS.worn(look, "LeftFoot"), PARTS.worn(look, "RightFoot")]
	var hips := PARTS.worn(look, "Hips")
	await frames(2)
	var sat := hips.global_position
	var low: Array[float] = [INF, INF]
	var high: Array[float] = [-INF, -INF]
	for i in 60:
		dance._process(0.07)
		await frames(1)
		for k in 2:
			low[k] = minf(low[k], feet[k].global_position.y)
			high[k] = maxf(high[k], feet[k].global_position.y)
	check(minf(high[0] - low[0], high[1] - low[1]) > 0.03, "§8ш: both feet step, %.3f and %.3f m" % [high[0] - low[0], high[1] - low[1]])
	check(hips.global_position.distance_to(sat) < 0.05, "she sits still over them")
	return true


func test_the_guest_rests_on_the_arms_of_his_seat_and_claps_now_and_then() -> bool:
	var look := await _shown(&"guest")
	var applause := look.get_node(^"SlowApplause")
	var right := _palm(look, "Right")
	var left := _palm(look, "Left")
	var met := 0
	var rested := 0
	var were_met := false
	for i in 170:
		applause._process(0.1)
		await frames(1)
		var gap := _between(right).distance_to(_between(left))
		rested += 1 if gap > 0.5 else 0
		var meet := gap < 0.14
		met += 1 if meet and not were_met else 0
		were_met = meet
	check(rested > 60, "his hands apart on the seat's arms most of the time, %d of 170" % rested)
	check(met >= 3, "slow claps between, %d" % met)
	return true
