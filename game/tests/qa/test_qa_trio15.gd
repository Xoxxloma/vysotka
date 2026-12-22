## Acceptance, rules §8и: the three in the basement - at their places at work on Mixamo clips, seated on their
## seats, hands not through the desk or bench; the talk (E, the turn, the panel, Esc, walking away), the buys in
## talking, no signal colours on them, the figures' key light. PENDING until the code holds both figures and talk.
extends "res://tests/qa/qa_trio.gd"

## The layer of the probe bodies made from drawn meshes (the inside test); nobody's.
const PROBE_LAYER := 1 << 23


# --- finding the three -----------------------------------------------------------------

## The kits of the three's places by what they are: the basement's own, or the ready ones
## §8к.4 names for the wider room.
const KITS := {
	"bench": ["basement_bench", "aug_workbench"],
	"seat": ["basement_seat", "car_seat_bench"],
	"desk": ["basement_desk", "teacher_desk"],
	"board": ["basement_board", "chalkboard"],
}


## The middle of the obstacle of kit `kit` ("kit:<name>"), or of the first of KITS[kit]
## the room has; null when the room has none.
static func _kit_at(layout: RoomLayout, kit: String) -> Variant:
	for name: String in KITS.get(kit, [kit]):
		for i in layout.obstacles.size():
			if String(layout.obstacle_kind(i)) == "kit:" + name:
				return layout.obstacles[i].get_center()
	return null


## Looking further down than this (degrees), a head's flat look is no look: the engineer's working_device looks
## 73 degrees down at his hands, its flat look then anywhere 6-107 degrees off his bench.
const LOOK_DOWN := 45.0


## How far down (degrees) the figure's head looks - its look in 3D, read as AllyLook reads
## its flat facing (the head's turn from its rest on the figure's front, its `_frame`);
## -999 when it cannot be read. Call it after the skeleton updated.
static func _look_down(figure: Node) -> float:
	var look: Node = null
	for node: Node in [figure] + figure.find_children("*", "", true, false):
		if node is AllyLook:
			look = node
			break
	var skeleton := _skeleton(figure)
	if look == null or skeleton == null:
		return -999.0
	var frame: Variant = look.get(&"_frame")
	var head := _bone_index(skeleton, "Head")
	if not frame is Basis or head < 0:
		return -999.0
	var pose := skeleton.get_bone_global_pose(head)
	var rest := skeleton.get_bone_global_rest(head)
	var ahead := skeleton.global_basis * ((pose.basis * rest.basis.inverse()) * (frame as Basis).z)
	return rad_to_deg(asin(clampf(-ahead.normalized().y, -1.0, 1.0)))


## Probe bodies from the drawn meshes under `root` (their triangles), on PROBE_LAYER.
func _solid(root: Node) -> Array[StaticBody3D]:
	var bodies: Array[StaticBody3D] = []
	var meshes: Array[Node] = []
	if root is MeshInstance3D:
		meshes.append(root)
	meshes.append_array(root.find_children("*", "MeshInstance3D", true, false))
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var shape := mesh.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var body := StaticBody3D.new()
		body.set_meta(&"mesh", str(root.get_path_to(mesh)) if root != mesh else String(mesh.name))
		body.collision_layer = PROBE_LAYER
		body.collision_mask = 0
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		arena.add_child(body)
		body.global_transform = mesh.global_transform
		bodies.append(body)
	return bodies


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, PROBE_LAYER)
	query.hit_back_faces = false
	query.hit_from_inside = false
	return arena.get_world_3d().direct_space_state.intersect_ray(query)


## How deep `point` is inside the probe solids: the drawn surface both above and below
## it (front faces only), the depth the nearer of the two; 0 when it is not inside.
func _depth_inside(point: Vector3) -> float:
	var above := _ray(point + Vector3.UP * 2.0, point)
	var below := _ray(point + Vector3.DOWN * 2.0, point)
	if above.is_empty() or below.is_empty():
		return 0.0
	return minf((above["position"] as Vector3).y - point.y, point.y - (below["position"] as Vector3).y)


## The drawn surface under `point` within `reach` (front faces): how far down; INF if none.
func _drop(point: Vector3, reach: float) -> float:
	var hit := _ray(point, point + Vector3.DOWN * reach)
	return point.y - (hit["position"] as Vector3).y if not hit.is_empty() else INF


static func _free(bodies: Array[StaticBody3D]) -> void:
	for body in bodies:
		if is_instance_valid(body):
			body.queue_free()


# --- set-up -------------------------------------------------------------------------------

## 1-2: all three in the basement from the start, drawn as their models; the engineer at
## the bench standing, the doctor by the car seat sitting, the teacher at the desk sitting,
## behind it (the desk between him and the camera, the board behind him); at work the
## engineer and the teacher look at their bench and desk.
func test_the_three_in_the_basement_at_their_places() -> bool:
	if not _ready_for("rules 8i.1-2: the three at their places"):
		return true
	await _open(16001)
	check(_in_basement(), "control: the run opens in the basement")
	var places := _places()
	check_eq(places.size(), 3, "§8и.1 three in the basement")
	for who in WHO:
		check(places.has(who), "§8и.1 the %s in it" % who)
	if places.size() != 3:
		await finish()
		return true
	var layout: RoomLayout = arena.layout
	var kits := {&"engineer": _kit_at(layout, "bench"), &"doctor": _kit_at(layout, "seat"), &"teacher": _kit_at(layout, "desk")}
	for who in WHO:
		var figure := figure_of(places[who])
		check(figure != null, "§8и.2 the %s's figure" % who)
		if figure == null:
			continue
		var skinned := figure.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).skin != null or m.get_parent() is Skeleton3D)
		check(not skinned.is_empty(), "§8и the %s drawn as the author's model, not a capsule" % who)
		var at := _flat_local(figure.global_position)
		var own: Variant = kits[who]
		check(own is Vector2 and at.distance_to(own) <= 2.0, "§8и.2 the %s at his place: %s, its kit %s" % [who, at, own])
		for other in WHO:
			if other != who and own is Vector2 and kits[other] is Vector2:
				check(at.distance_to(own) < at.distance_to(kits[other]), "§8и.2 the %s nearer his place than the %s's" % [who, other])
		var seat: Variant = ask_place(places[who], &"seat")
		if who == &"engineer":
			check(seat == null, "§8и.2 the engineer stands")
		else:
			check(seat is Node3D, "§8и.2 the %s has his seat" % who)
	# The teacher behind his desk: the desk south of him (towards the camera), the board north.
	var teacher := _flat_local(figure_of(places[&"teacher"]).global_position)
	var desk: Variant = kits[&"teacher"]
	var board: Variant = _kit_at(layout, "board")
	check(desk is Vector2 and teacher.y < (desk as Vector2).y, "§8и.2 the teacher behind his desk (north of it): %s, the desk %s" % [teacher, desk])
	check(board is Vector2 and (board as Vector2).y < teacher.y, "§8и.2 the board behind the teacher: %s" % [board])
	# At work the engineer and the teacher look at their bench and desk: the median of 20
	# looks over 10 s (a clip of looking round turns the head away a while). A head looking
	# LOOK_DOWN or more down looks at his hands, at what is before him: his body's front
	# (his hips) is the look then.
	var offs := {&"engineer": [], &"teacher": []}
	var down := {&"engineer": 0, &"teacher": 0}
	var unread := {&"engineer": 0, &"teacher": 0}
	for who: StringName in offs:
		check(ask_place(places[who], &"work_surface") is Node3D, "§8и.2 the %s's work surface" % who)
	for i in 20:
		await game_seconds(0.5)
		for who: StringName in offs:
			var figure := figure_of(places[who])
			var surface: Variant = ask_place(places[who], &"work_surface")
			var facing: Variant = ask_place(places[who], &"facing")
			if not (surface is Node3D and facing is Vector3):
				continue
			var hips := _hips_front(await _drawn(figure, ["LeftUpLeg", "RightUpLeg"]))
			var looks_down := _look_down(figure)
			var ahead: Vector3 = facing
			if looks_down < -90.0:
				unread[who] += 1
			elif looks_down >= LOOK_DOWN and hips != Vector3.ZERO:
				ahead = hips
				down[who] += 1
			var to := flat((surface as Node3D).global_position - figure.global_position)
			(offs[who] as Array).append(rad_to_deg(ahead.angle_to(to)))
	for who: StringName in offs:
		check(unread[who] == 0, "control: the %s's head's look read: %d of 20 not" % [who, unread[who]])
		var looks: Array = offs[who]
		looks.sort()
		var median: float = looks[looks.size() >> 1] if not looks.is_empty() else INF
		check(median <= 60.0, "§8и.2 the %s looks at his work: the median %.0f° off (of %d looks, %d of them down at his hands - by his hips; %s)" % [who, median, looks.size(), down[who], looks.map(func(a: float) -> int: return roundi(a))])
	await finish()
	return true


## 2: 4-5 work clips each (Mixamo), a clip 1-2 rounds, the next another one - never the same twice running;
## the next at random among the allowed (300 picks: all come up); the blend ~0.3 s. The teacher between his
## hands on the desk and under its edge only by writing <-> look_side (§8и.2).
func test_each_at_work_on_four_or_five_clips_never_twice_running() -> bool:
	if not _ready_for("rules 8i.2: the work clips"):
		return true
	await _open(16002)
	var places := _places()
	var heard := {}
	var lengths := {}
	for who in WHO:
		var place: Node = places.get(who)
		check(place != null, "control: the %s" % who)
		if place == null:
			continue
		var figure := figure_of(place)
		var clips: PackedStringArray = ask_place(place, &"work_clips")
		check(clips.size() >= 4 and clips.size() <= 5, "§8и.2 the %s at work on 4-5 clips: %s" % [who, clips])
		var players := figure.find_children("*", "AnimationPlayer", true, false)
		check(not players.is_empty(), "control: the %s's AnimationPlayer" % who)
		var lengths_of := {}
		for clip in clips:
			var has := not players.is_empty() and (players[0] as AnimationPlayer).has_animation(clip)
			check(has, "§8и.2 the %s's clip %s is there" % [who, clip])
			if has:
				lengths_of[clip] = (players[0] as AnimationPlayer).get_animation(clip).length / maxf(absf((players[0] as AnimationPlayer).speed_scale), 0.01)
		lengths[who] = lengths_of
		check(clips.has(String(ask_place(place, &"current_clip"))), "§8и.2 the %s at work from the start: %s" % [who, ask_place(place, &"current_clip")])
		var changes: Array = [[clock.now, String(ask_place(place, &"current_clip"))]]
		heard[who] = changes
		check(figure.has_signal(&"clip_changed"), "control: the %s's clip_changed" % who)
		if figure.has_signal(&"clip_changed"):
			figure.connect(&"clip_changed", func(clip: String) -> void: changes.append([clock.now, clip]))
	var blend: Variant = null
	if not places.is_empty() and figure_of(places.values()[0]) != null:
		blend = (figure_of(places.values()[0]).get_script() as Script).get_script_constant_map().get("BLEND_SEC")
	check(blend is float and float(blend) >= 0.2 and float(blend) <= 0.45, "§8и.2 the blend ~0.3 s: %s" % [blend])
	await game_seconds(90.0)
	for who in WHO:
		if not heard.has(who):
			continue
		var changes: Array = heard[who]
		var clips: PackedStringArray = ask_place(places[who], &"work_clips")
		var seen := {}
		var twice := 0
		var rounds_off: Array[String] = []
		for i in changes.size():
			var clip: String = changes[i][1]
			seen[clip] = true
			check(clips.has(clip), "§8и.2 the %s plays only his work clips: %s" % [who, clip])
			if i > 0 and clip == String(changes[i - 1][1]):
				twice += 1
			# The first clip may have started before the watch; the rest play 1-2 rounds.
			if i > 1 and (lengths[who] as Dictionary).has(String(changes[i - 1][1])):
				var length: float = lengths[who][String(changes[i - 1][1])]
				var played: float = float(changes[i][0]) - float(changes[i - 1][0])
				if played < length * 0.85 - BLEND or played > length * 2.15 + BLEND:
					rounds_off.append("%s %.1f s of %.1f" % [changes[i - 1][1], played, length])
		check(changes.size() >= 4, "§8и.2 the %s's work goes on, clip after clip: %d clips in 90 s" % [who, changes.size()])
		check_eq(twice, 0, "§8и.2 the %s never plays the same clip twice running" % who)
		check(rounds_off.is_empty(), "§8и.2 the %s's clips 1-2 rounds each: %s" % [who, rounds_off])
		# The teacher's hands on the desk and under its edge: from one group to the other only writing <->
		# look_side - a straight blend between them takes the hand through the desk's edge.
		if who == &"teacher":
			var wrong: Array[String] = []
			for i in range(1, changes.size()):
				var from := _hands_group(changes[i - 1][1])
				var to := _hands_group(changes[i][1])
				var pair := [String(changes[i - 1][1]), String(changes[i][1])]
				if from < 0 or to < 0:
					wrong.append("%s -> %s (a clip of no group)" % pair)
				elif from != to and not ((pair[0].contains("writ") and pair[1].contains("look_side")) or (pair[0].contains("look_side") and pair[1].contains("writ"))):
					wrong.append("%s -> %s" % pair)
			check(changes.size() >= 6, "control: the teacher's changes watched: %d" % changes.size())
			check(wrong.is_empty(), "§8и.2 (acad83f) the teacher goes from his desk's top to under its edge and back only by writing <-> look_side: %s" % [wrong])
	# «The next at random» over many picks, not 90 s: in 90 s the teacher may well keep to
	# typing <-> writing (from typing writing is his one way), and that breaks no rule.
	for who in WHO:
		if places.get(who) == null:
			continue
		_picks_at_random(who, places[who])
	await finish()
	return true


## §8и.2: 300 next clips drawn (the figure's own _next_clip, the work's): every work clip
## comes up, and each clip is followed by every one it may go to (the teacher's graph,
## next_clips; the others any other) - the next at random among the allowed.
func _picks_at_random(who: StringName, place: Node) -> void:
	# The look that draws them (AllyLook: _next_clip, next_clips), under its place.
	var look: Node = place if place.has_method(&"_next_clip") else null
	if look == null:
		for node in place.find_children("*", "", true, false):
			if node.has_method(&"_next_clip"):
				look = node
				break
	if look == null or not look.has_method(&"current_clip"):
		check(false, "control: the %s's look with _next_clip" % who)
		return
	var clips: PackedStringArray = look.call(&"work_clips")
	var graph: Dictionary = look.get(&"next_clips") if look.get(&"next_clips") is Dictionary else {}
	var followed := {}
	var came := {}
	var before := String(look.call(&"current_clip"))
	for i in 300:
		look.call(&"_next_clip")
		var now := String(look.call(&"current_clip"))
		came[now] = true
		if not followed.has(before):
			followed[before] = {}
		(followed[before] as Dictionary)[now] = true
		before = now
	var never: Array[String] = []
	for clip in clips:
		if not came.has(clip):
			never.append(clip)
	check(never.is_empty(), "§8и.2 the %s's next clip at random: every work clip comes up in 300 picks: never %s" % [who, never])
	var missed: Array[String] = []
	for clip in clips:
		if not followed.has(clip):
			continue
		var allowed: Variant = graph.get(clip.get_file())
		for other in clips:
			if other == clip or (allowed != null and not (allowed as Array).has(other.get_file())):
				continue
			if not (followed[clip] as Dictionary).has(other):
				missed.append("%s -> %s" % [clip, other])
	check(missed.is_empty(), "§8и.2 the %s's next among all the allowed, not one fixed: never %s" % [who, missed])


## The teacher's clip's group: 0 his hands on the desk (writing, typing), 1 under its edge (sitting_still,
## look_side, impatient); -1 none of them.
static func _hands_group(clip: Variant) -> int:
	var name := String(clip)
	if name.contains("writ") or name.contains("typ"):
		return 0
	for under: String in ["sitting_still", "look_side", "impatient"]:
		if name.contains(under):
			return 1
	return -1


## The probe bodies of the seats and the work surfaces by who (the seats test).
var _seats := {}
var _surfaces := {}
## What the seats test found, by who: in the air, sunk in the seat, seat_top() against
## the drawn surface, hands or forearms through the desk or bench.
var _air := {}
var _sunk := {}
var _tops := {}
var _through := {}
## The teacher's writing and typing moments with a wrist off his desk's top.
var _off_top: Array[String] = []
var _on_top_looks := 0
## A wrist «over the top»: the desk's drawn top under it within this (a hand resting on
## it; the wrist joint stands some cm over the palm).
const OVER_TOP := 0.15
## The moments a clip is looked at in the seats test.
const SWEEP := 64


## §8и.2: while the teacher writes and types his wrists are over his desk's top (the notebook is on the desk).
func _over_top_look(place: Node, when: String) -> void:
	var bones := await _drawn(figure_of(place), ["LeftHand", "RightHand"])
	await _probe_only(&"teacher", "surface")
	_on_top_looks += 1
	for side: String in ["Left", "Right"]:
		var wrist: Vector3 = bones.get(side + "Hand", Vector3.INF)
		if wrist == Vector3.INF:
			continue
		var drop := _drop(wrist, OVER_TOP)
		if drop == INF or _depth_inside(wrist) > 0.0:
			_off_top.append("%s %s wrist (%.2f, %.2f, %.2f)" % [when, side.to_lower(), wrist.x, wrist.y, wrist.z])


## Only `who`'s probe bodies (seat or surface, `kind`) on the probe layer.
func _probe_only(who: StringName, kind: String) -> void:
	for other: StringName in _seats:
		for body: StaticBody3D in _seats[other]:
			body.collision_layer = PROBE_LAYER if kind == "seat" and other == who else 0
	for other: StringName in _surfaces:
		for body: StaticBody3D in _surfaces[other]:
			body.collision_layer = PROBE_LAYER if kind == "surface" and other == who else 0
	await physics_frames(1)


## One look at `who`'s hips on his seat (`when` names the moment).
func _seat_look(who: StringName, place: Node, when: String) -> void:
	var bones := await _drawn(figure_of(place), ["Hips"])
	var hips: Vector3 = bones.get("Hips", Vector3.INF)
	if hips == Vector3.INF:
		return
	await _probe_only(who, "seat")
	var depth := _depth_inside(hips)
	var drop := _drop(hips, 0.6)
	# seat_top(): the surface sat on - the seat's drawn surface under the hips (a chair's
	# back stands higher), read at the first look.
	if not _tops.has(who) and depth <= 0.02 and drop < INF:
		_tops[who] = [ask_place(place, &"seat_top"), hips.y - drop]
	if depth > 0.02:
		_sunk[who] = "%.2f m in, %s" % [depth, when]
	elif drop > 0.3:
		_air[who] = "%s m over it, %s" % ["%.2f" % drop if drop < INF else "> 0.6", when]


## One look at `who`'s hands and forearms by his desk or bench.
func _hands_look(who: StringName, place: Node, when: String, graze: float) -> void:
	var bones := await _drawn(figure_of(place), ["LeftHand", "RightHand", "LeftForeArm", "RightForeArm"])
	await _probe_only(who, "surface")
	for side: String in ["Left", "Right"]:
		var hand: Vector3 = bones.get(side + "Hand", Vector3.INF)
		var arm: Vector3 = bones.get(side + "ForeArm", Vector3.INF)
		if hand == Vector3.INF:
			continue
		var points: Array[Vector3] = [hand]
		if arm != Vector3.INF:
			points.append(hand + (hand - arm).normalized() * 0.08)
		for point in points:
			var depth := _depth_inside(point)
			if depth > 0.03:
				_through[who] = "%s hand %.2f m in, %s" % [side.to_lower(), depth, when]
		# The forearm, elbow to wrist, crosses no drawn face: an arm gone under the top is not "inside" it at any
		# one point. To the wrist, not the hand's middle: a hand laid on the top touches it with its fingers.
		# A crossing counts when the far end is `graze` m or more behind the face, across it (along its normal:
		# how deep, not how far along a flat arm).
		if arm != Vector3.INF:
			for ends: Array in [[arm, hand], [hand, arm]]:
				var hit := _ray(ends[0], ends[1])
				if not hit.is_empty() and ((hit["position"] as Vector3) - (ends[1] as Vector3)).dot(hit["normal"]) >= graze:
					_through[who] = "%s forearm through %s, %s: elbow y %.3f, wrist y %.3f, the face at y %.3f" % [side.to_lower(), (hit["collider"] as Node).get_meta(&"mesh", "?"), when, arm.y, hand.y, (hit["position"] as Vector3).y]


## The scripts under `figure` that drive it (its own clip changes), their processing
## switched to `on`; the skeleton's modifiers and the engine's nodes left alone.
static func _drive(figure: Node, on: bool) -> void:
	var nodes: Array[Node] = [figure]
	nodes.append_array(figure.find_children("*", "", true, false))
	for node in nodes:
		if node.get_script() != null and not node is SkeletonModifier3D and not node is AnimationMixer and not node is Skeleton3D:
			node.set_process(on)
			node.set_physics_process(on)


## 2: the seated sit on their seats - the hips over the seat's drawn surface, not in the air (within 0.3 m of
## it) and not in it; seat_top() is that surface; hands not through the desk and the bench (wrists and the
## hands' middles not inside them, forearms not across their faces). Every work and talk clip at 64 moments
## each (16 missed a forearm 1.7 cm through the desk between two of them), then 20 s of the live work with its
## blends: in a blend (0.3 s) a wrist may dip under the top by less than 2 cm, in a clip not at all (§8и.2).
func test_the_seated_sit_on_their_seats_no_hand_through_the_desk_or_bench() -> bool:
	if not _ready_for("rules 8i.2: the seats and the hands"):
		return true
	await _open(16003)
	var places := _places()
	if places.size() != 3:
		check(false, "control: the three (%d)" % places.size())
		await finish()
		return true
	_seats = {}
	_surfaces = {}
	_air = {}
	_sunk = {}
	_tops = {}
	_through = {}
	_off_top = []
	_on_top_looks = 0
	for who: StringName in [&"doctor", &"teacher"]:
		var seat: Variant = ask_place(places[who], &"seat")
		check(seat is Node3D, "control: the %s's seat" % who)
		if seat is Node3D:
			_seats[who] = _solid(seat)
	for who: StringName in [&"teacher", &"engineer"]:
		var surface: Variant = ask_place(places[who], &"work_surface")
		check(surface is Node3D, "control: the %s's work surface" % who)
		if surface is Node3D:
			_surfaces[who] = _solid(surface)
	await physics_frames(2)
	# Every clip at 16 moments, the figure's own driving stopped meanwhile.
	var swept := 0
	for who in WHO:
		if not _seats.has(who) and not _surfaces.has(who):
			continue
		var figure := figure_of(places[who])
		var players := figure.find_children("*", "AnimationPlayer", true, false)
		check(not players.is_empty(), "control: the %s's AnimationPlayer" % who)
		if players.is_empty():
			continue
		var player_of := players[0] as AnimationPlayer
		_drive(figure, false)
		# The talk clips too: a talk may reach out over the desk (the teacher's
		# «disapproval» stretches an arm 0.6 m on).
		var clips: PackedStringArray = (ask_place(places[who], &"work_clips") as PackedStringArray).duplicate()
		clips.append_array(ask_place(places[who], &"talk_clips") as PackedStringArray)
		for clip: String in clips:
			if not player_of.has_animation(clip):
				continue
			player_of.play(clip, 0.0)
			for step in SWEEP:
				player_of.seek(player_of.current_animation_length * (step + 0.5) / SWEEP, true)
				var when := "%s at %d/%d" % [clip, step, SWEEP]
				if _seats.has(who):
					await _seat_look(who, places[who], when)
				if _surfaces.has(who):
					await _hands_look(who, places[who], when, 0.0)
				if who == &"teacher" and _surfaces.has(who) and (clip.contains("writ") or clip.contains("typ")):
					await _over_top_look(places[who], when)
				swept += 1
		_drive(figure, true)
	check(swept >= 3 * SWEEP, "control: the clips swept at %d moments" % swept)
	# Then the live work, its blends between clips too: the hands all through, the seats
	# every 0.5 s.
	var samples := 0
	var hand_looks := 0
	var next_seat := clock.now
	var until := clock.now + 20.0
	while clock.now < until:
		if clock.now >= next_seat:
			next_seat += 0.5
			samples += 1
			for who: StringName in _seats:
				await _seat_look(who, places[who], "live at %.1f s (%s)" % [clock.now, ask_place(places[who], &"current_clip")])
		for who: StringName in _surfaces:
			await _hands_look(who, places[who], "live at %.2f s (%s)" % [clock.now, ask_place(places[who], &"current_clip")], 0.02)
		hand_looks += 1
	check(samples >= 30, "control: their live work watched %d times" % samples)
	check(hand_looks >= 200, "control: their hands looked at %d times live" % hand_looks)
	for who: StringName in _seats:
		var pair: Array = _tops.get(who, [null, null])
		check(pair[0] is float and pair[1] is float and absf(float(pair[0]) - float(pair[1])) <= 0.05, "§8и.2 the %s's seat_top() is the surface under his hips: %s, drawn %s" % [who, pair[0], pair[1]])
		check(not _air.has(who), "§8и.2 the %s sits on his seat, not in the air: %s" % [who, _air.get(who, "")])
		check(not _sunk.has(who), "§8и.2 the %s sits on his seat, not in it: %s" % [who, _sunk.get(who, "")])
	for who: StringName in _surfaces:
		check(not _through.has(who), "§8и.2 the %s's hands not through his %s: %s" % [who, "desk" if who == &"teacher" else "bench", _through.get(who, "")])
	# The teacher writes and types on his desk (§8и.2).
	check(_on_top_looks >= 16, "control: the teacher's writing and typing looked at %d times (his clips' names with «writ» or «typ»)" % _on_top_looks)
	check(_off_top.is_empty(), "§8и.2 (the lead) the teacher writes and types on his desk: his wrists over its top (within %.2f m) - %d of %d off: %s" % [OVER_TOP, _off_top.size(), _on_top_looks * 2, ", ".join(_off_top.slice(0, 4))])
	for who: StringName in _seats:
		_free(_seats[who])
	for who: StringName in _surfaces:
		_free(_surfaces[who])
	await finish()
	return true


# --- 3-4: the talk ----------------------------------------------------------------------------

## 7: the three's figures wear the figures' toon material and its key light, as the hero
## (light/figure_key, live from F1). Their lights are §8к.6's (test_qa_shelter16).
func test_their_light_the_figures_key_as_the_hero() -> bool:
	if not _ready_for("rules 8i.7: their light"):
		return true
	await _open(16010)
	var places := _places()
	var hero_key: Variant = null
	for node in player.find_children("*", "MeshInstance3D", true, false):
		for surface in ((node as MeshInstance3D).mesh.get_surface_count() if (node as MeshInstance3D).mesh != null else 0):
			var toon := (node as MeshInstance3D).get_surface_override_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER and hero_key == null:
				hero_key = toon.get_shader_parameter(&"key_energy")
	check(hero_key != null, "control: the hero's toon key")
	for who in WHO:
		var figure := figure_of(places.get(who)) if places.has(who) else null
		if figure == null:
			check(false, "control: the %s" % who)
			continue
		var toons: Array[ShaderMaterial] = []
		for node in figure.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			for surface in mesh.mesh.get_surface_count():
				var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
				if toon != null and toon.shader == ArtToon.TOON_SHADER:
					toons.append(toon)
		check(not toons.is_empty(), "§8и.7 the %s wears the figures' toon material" % who)
		for toon in toons:
			check(hero_key != null and is_equal_approx(float(toon.get_shader_parameter(&"key_energy")), float(hero_key)), "§8и.7 the %s's key as the hero's: %s, his %s" % [who, toon.get_shader_parameter(&"key_energy"), hero_key])
	# Live from F1: one knob for all.
	edit_base(ArtToon.KEY_ENERGY_KEY, 0.8)
	await physics_frames(2)
	for who in WHO:
		var figure := figure_of(places.get(who)) if places.has(who) else null
		if figure == null:
			continue
		var keys: Array[float] = []
		for node in figure.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in (mesh.mesh.get_surface_count() if mesh.mesh != null else 0):
				var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
				if toon != null and toon.shader == ArtToon.TOON_SHADER:
					keys.append(float(toon.get_shader_parameter(&"key_energy")))
		check(not keys.is_empty() and keys.all(func(k: float) -> bool: return is_equal_approx(k, 0.8)), "§8и.7 the %s's key follows light/figure_key 0.8: %s" % [who, keys])
	await finish()
	return true
