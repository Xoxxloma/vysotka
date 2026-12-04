## Acceptance, rules 8и (task 15, D-052; R-83): the three in the basement - the teacher,
## the engineer, the doctor.
## 1: all three in the basement at once, from the first start.
## 2: each at their place at work on 4-5 Mixamo clips, a clip 1-2 rounds, the next a random
##    other one, never the same twice running, a blend of ~0.3 s; the engineer stands at
##    his bench, the doctor sits on a crate by the car seat, the teacher sits at his desk on
##    a chair; the seated sit on their seats (not in the air, not in them); hands not
##    through the desk or the bench.
## 3: the hero within reach (~1.6 m): «E — поговорить»; on E the ally stops work (~0.3 s)
##    and turns to the hero - the engineer whole, the seated by the body and head, not
##    getting up; a talk clip (1-2 each); a panel below: the name and a line. Past ~2.5 m,
##    or Esc, the talk ends and the ally goes back to work. (R-83) The hero stands on his
##    own, but moving lifts that and he can walk away; E at the teacher ends the talk too.
## 4: the panel's names «Учитель», «Инженер», «Врач»; a line each.
## 5: the buys in talking (R-83): the engineer a module, the doctor health, §8в.16в's
##    numbers; the panel's line «E — купить …» / «куплено» / «мало лома» / «покупок больше
##    нет»; E buys and the talk goes on, the module's install screen ends it; with nothing
##    left to buy E ends the talk, as at the teacher (4f51ebb); the teacher sells nothing;
##    no rings of the places left.
## 6: a thin ochre outline only while the ally can be talked to (the hero near); none
##    from afar; no red, teal or violet on the three (the gold band is theirs: the lead,
##    3529ab5 - test_qa_colors::test_the_basement_wears_no_signal reads them too).
## 7: the three's figures lit by the figures' key (light/figure_key) as the hero; in the
##    light of their places - warm by the ambulance, green at the desk, cold at the bench.
##
## The code: game-developer's figures (work_clips(), talk_clips(), current_clip(),
## clip_changed, seat(), seat_top(), work_surface(), facing(), BLEND_SEC, ROUNDS_*) and
## game-developer2's talk (BasementTalk, group basement_talk: REACH, END_REACH;
## TalkPanel, group talk_panel; the director's talking_ally(); RunDirector.OFFER_*). The
## ally's place is a node in group allies or basement_allies with `who`; its figure the
## node with work_clips() (itself or a child): the test reads whichever the code has.
## Until the code holds both, PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const FIGURES := "func work_clips("
const TALK := "class_name BasementTalk"
const PLACE_GROUPS: Array[StringName] = [&"basement_allies", &"allies"]
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
const NAMES: Dictionary[StringName, String] = {&"teacher": "Учитель", &"engineer": "Инженер", &"doctor": "Врач"}
const IN := {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}
## §8и.3.
const REACH := 1.6
const END_REACH := 2.5
const BLEND := 0.3
## §8в.16в (the playtest's numbers, as the author plays).
const MODULE_PRICE := 60
const HP_PRICE := 40
const HP_GAIN := 25.0
const BUYS := 2
## The layer of the probe bodies made from drawn meshes (the inside test); nobody's.
const PROBE_LAYER := 1 << 23


# --- finding the three -----------------------------------------------------------------

## The three's places by who (the nodes with `who` in the places' group).
func _places() -> Dictionary:
	var out := {}
	for group in PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out


## The figure of a place: the node with work_clips() (the place itself or a child).
static func _figure(place: Node) -> Node3D:
	if place == null:
		return null
	if place.has_method(&"work_clips"):
		return place as Node3D
	for node in place.find_children("*", "", true, false):
		if node.has_method(&"work_clips"):
			return node as Node3D
	return null


## `method` of the place, or else of its figure; null when neither has it.
static func _ask(place: Node, method: StringName, args: Array = []) -> Variant:
	if place.has_method(method):
		return place.callv(method, args)
	var figure := _figure(place)
	if figure != null and figure.has_method(method):
		return figure.callv(method, args)
	return null


func _talk_node() -> Node:
	for node in tree.get_nodes_in_group(&"basement_talk"):
		if main.is_ancestor_of(node):
			return node
	return null


func _panel() -> Node:
	for node in tree.get_nodes_in_group(&"talk_panel"):
		if main.is_ancestor_of(node):
			return node
	return null


func _talking() -> Variant:
	return director.call(&"talking_ally")


func _in_basement() -> bool:
	return bool(director.call(&"in_basement"))


## The visible «… — поговорить» hints in the scene.
func _hints() -> Array[Label3D]:
	var out: Array[Label3D] = []
	for node in main.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.is_visible_in_tree() and label.text.contains("поговорить"):
			out.append(label)
	return out


## The place's outline on: is_outlined() of the place, else is_reachable() of its figure.
static func _outlined(place: Node) -> bool:
	var on: Variant = _ask(place, &"is_outlined")
	if on == null:
		on = _ask(place, &"is_reachable")
	return bool(on)


## The outline overlays drawn on the figure's meshes now: [mesh, ink colour].
static func _overlays(figure: Node) -> Array:
	var out: Array = []
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		var overlay := mesh.material_overlay as ShaderMaterial
		if overlay == null or overlay.shader == null:
			continue
		var colour: Variant = COLORS.shader_value(overlay, &"ink_color")
		if colour == null:
			colour = COLORS.shader_value(overlay, &"color")
		var width: Variant = COLORS.shader_value(overlay, &"ink_width")
		if colour is Color and (colour as Color).a > 0.05 and not (width is float and float(width) <= 0.0):
			out.append([mesh, colour])
	return out


# --- the room ---------------------------------------------------------------------------

## The middle of the obstacle of kit `kit` ("kit:<name>"); null when the room has none.
static func _kit_at(layout: RoomLayout, kit: String) -> Variant:
	for i in layout.obstacles.size():
		if String(layout.obstacle_kind(i)) == "kit:" + kit:
			return layout.obstacles[i].get_center()
	return null


func _flat_local(point: Vector3) -> Vector2:
	var local := arena.to_local(point)
	return Vector2(local.x, local.z)


## How far off its working look the hero stood when _stand_by() placed him (degrees).
var _off := 0.0


## The points of open floor (world) within reach of `place`'s talk point - the talk is
## measured from there (a desk may stand between it and the figure) - nearer it than any
## other's, not within 0.6 m of a figure: [point, degrees off the figure's `facing`].
func _spots(place: Node, facing: Vector3) -> Array:
	var out: Array = []
	var figure := _figure(place)
	var from: Vector3 = _ask(place, &"talk_from")
	var forward := Vector3(facing.x, 0.0, facing.z).normalized()
	for radius: float in [0.0, 0.4, 0.8, 1.15, 1.4]:
		for i in (1 if radius == 0.0 else 24):
			var angle := TAU * float(i) / 24.0
			var want := from + Vector3(sin(angle), 0.0, cos(angle)) * radius
			var local := _flat_local(want)
			var open: Vector2 = arena.nav.nearest_open(local)
			if open.distance_to(local) > 0.2:
				continue
			var point := arena.to_global(Vector3(open.x, 0.0, open.y))
			if flat_distance(point, from) > REACH - 0.15:
				continue
			var fits := true
			for other: Node in _places().values():
				if _figure(other) != null and flat_distance(point, _figure(other).global_position) < 0.6:
					fits = false
				if other != place and flat_distance(point, _ask(other, &"talk_from")) <= flat_distance(point, from):
					fits = false
			if fits:
				var off := rad_to_deg(forward.angle_to(flat(point - figure.global_position))) if forward.length() > 0.5 else 0.0
				out.append([point, off])
	return out


# --- the drawn skeleton ------------------------------------------------------------------

static func _skeleton(figure: Node) -> Skeleton3D:
	var found := figure.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


static func _bone_index(skeleton: Skeleton3D, suffix: String) -> int:
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(suffix):
			return i
	return -1


## The drawn places of the bones ending with `suffixes` (after the modifiers ran: read in
## skeleton_updated); Vector3.INF for a bone not found.
func _drawn(figure: Node, suffixes: Array) -> Dictionary:
	var out := {}
	var skeleton := _skeleton(figure)
	if skeleton == null:
		return out
	await skeleton.skeleton_updated
	for suffix: String in suffixes:
		var index := _bone_index(skeleton, suffix)
		out[suffix] = skeleton.global_transform * skeleton.get_bone_global_pose(index).origin if index >= 0 else Vector3.INF
	return out


# --- drawn solids (the inside test) -------------------------------------------------------

## How far the drawn line of the hips (left thigh to right) turned between two readings
## of _drawn(), flat, in degrees; -1 when a bone is missing.
static func _turn_of(before: Dictionary, after: Dictionary) -> float:
	for reading: Dictionary in [before, after]:
		if reading.get("LeftUpLeg", Vector3.INF) == Vector3.INF or reading.get("RightUpLeg", Vector3.INF) == Vector3.INF:
			return -1.0
	var line0 := flat((before["RightUpLeg"] as Vector3) - (before["LeftUpLeg"] as Vector3))
	var line1 := flat((after["RightUpLeg"] as Vector3) - (after["LeftUpLeg"] as Vector3))
	return rad_to_deg(line0.angle_to(line1))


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

func _ready_for(what: String) -> bool:
	if not awaits_text(FIGURES, what + " (game-developer's figures)"):
		return false
	return awaits_text(TALK, what + " (game-developer2's talk)")


func _open(run_seed: int, knobs: Dictionary = IN) -> void:
	await start_main(run_seed, knobs)
	await physics_frames(10)


## The hero by `place` within reach of its talk point: at the spot `turn`-`most` degrees
## off its working look nearest the middle of the two, else the one most off (its angle
## in _off); false when there is no spot in reach.
func _stand_by(place: Node, turn: float = 0.0, most: float = 180.0) -> bool:
	if not _ask(place, &"talk_from") is Vector3:
		return false
	var facing: Variant = _ask(place, &"facing")
	var spots := _spots(place, facing if facing is Vector3 else Vector3.ZERO)
	if spots.is_empty():
		return false
	var best: Array = []
	var best_miss := INF
	for row: Array in spots:
		var off: float = row[1]
		# Within the angles: nearest their middle; without: nearest the angles.
		var miss := absf(off - (turn + most) * 0.5)
		if off > most:
			miss = 1000.0 + off - most
		elif off < turn:
			miss = 1000.0 + turn - off
		if miss < best_miss:
			best_miss = miss
			best = row
	_off = best[1]
	place_player(best[0])
	await physics_frames(5)
	return true


## The hero on open floor about 5 m from `place`'s figure, 3.5 m or more from all three.
func _stand_far(place: Node) -> void:
	var figure := _figure(place)
	var away := figure.global_position
	var best := Vector3.INF
	for i in 24:
		var angle := TAU * float(i) / 24.0
		var want := figure.global_position + Vector3(sin(angle), 0.0, cos(angle)) * 5.0
		var open: Vector2 = arena.nav.nearest_open(_flat_local(want))
		var point := arena.to_global(Vector3(open.x, 0.0, open.y))
		var nearest := INF
		for other: Node in _places().values():
			nearest = minf(nearest, flat_distance(point, _figure(other).global_position))
		if nearest >= 3.5 and (best == Vector3.INF or flat_distance(point, away) < flat_distance(best, away)):
			best = point
	if best != Vector3.INF:
		place_player(best)
	await physics_frames(5)


## The room's path (world points) from the hero to the nearest open floor 3.3 m or more
## from `from`; empty when there is none.
func _way_out(from: Vector3) -> PackedVector3Array:
	var best := PackedVector3Array()
	var best_length := INF
	for i in 24:
		var angle := TAU * float(i) / 24.0
		for radius: float in [3.4, 4.0]:
			var want := from + Vector3(sin(angle), 0.0, cos(angle)) * radius
			var open: Vector2 = arena.nav.nearest_open(_flat_local(want))
			var goal := arena.to_global(Vector3(open.x, 0.0, open.y))
			if flat_distance(goal, from) < 3.3:
				continue
			var path: PackedVector3Array = arena.nav.find_path(player.global_position, goal)
			if path.is_empty():
				continue
			var length := 0.0
			var at := player.global_position
			for point in path:
				length += flat_distance(at, point)
				at = point
			if length < best_length:
				best_length = length
				best = path
	return best


## The move keys held towards `direction` (flat): one, or two for a slant; none for zero.
func _steer(direction: Vector3) -> void:
	var flat_direction := flat(direction).normalized()
	for action: StringName in MOVES:
		var lean: float = (MOVES[action] as Vector3).dot(flat_direction) if flat_direction.length() > 0.5 else 0.0
		if lean > 0.38:
			hold(action)
		else:
			release(action)


## E by the ally the hero stands by; its turn given time.
func _talk_to() -> void:
	await tap(&"interact")
	await game_seconds(BLEND + 0.4)


func _use_test_meta(scrap: int) -> void:
	var path := qa_meta_path("trio15")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_meta().set(&"path", path)
	if scrap > 0:
		_meta().call(&"add_scrap", scrap)


func _drop_test_meta() -> void:
	var path: String = _meta().get(&"path")
	_meta().set(&"path", "")
	if not path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _meta() -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"MetaStore":
			return load(entry["path"])
	return null


# --- 1-2: the three at their places --------------------------------------------------------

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
	var kits := {&"engineer": _kit_at(layout, "basement_bench"), &"doctor": _kit_at(layout, "basement_seat"), &"teacher": _kit_at(layout, "basement_desk")}
	for who in WHO:
		var figure := _figure(places[who])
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
		var seat: Variant = _ask(places[who], &"seat")
		if who == &"engineer":
			check(seat == null, "§8и.2 the engineer stands")
		else:
			check(seat is Node3D, "§8и.2 the %s has his seat" % who)
	# The teacher behind his desk: the desk south of him (towards the camera), the board north.
	var teacher := _flat_local(_figure(places[&"teacher"]).global_position)
	var desk: Variant = kits[&"teacher"]
	var board: Variant = _kit_at(layout, "basement_board")
	check(desk is Vector2 and teacher.y < (desk as Vector2).y, "§8и.2 the teacher behind his desk (north of it): %s, the desk %s" % [teacher, desk])
	check(board is Vector2 and (board as Vector2).y < teacher.y, "§8и.2 the board behind the teacher: %s" % [board])
	# At work the engineer and the teacher look at their bench and desk: the median of 20
	# looks over 10 s (a clip of looking round turns the head away a while).
	var offs := {&"engineer": [], &"teacher": []}
	for who: StringName in offs:
		check(_ask(places[who], &"work_surface") is Node3D, "§8и.2 the %s's work surface" % who)
	for i in 20:
		await game_seconds(0.5)
		for who: StringName in offs:
			var surface: Variant = _ask(places[who], &"work_surface")
			var facing: Variant = _ask(places[who], &"facing")
			if surface is Node3D and facing is Vector3:
				var to := flat((surface as Node3D).global_position - _figure(places[who]).global_position)
				(offs[who] as Array).append(rad_to_deg((facing as Vector3).angle_to(to)))
	for who: StringName in offs:
		var looks: Array = offs[who]
		looks.sort()
		var median: float = looks[looks.size() >> 1] if not looks.is_empty() else INF
		check(median <= 60.0, "§8и.2 the %s looks at his work: the median %.0f° off (of %d looks, %s)" % [who, median, looks.size(), looks.map(func(a: float) -> int: return roundi(a))])
	await finish()
	return true


## 2: 4-5 work clips each (Mixamo; their list in assets/characters/<who>/anims/mixamo/
## README.md), a clip 1-2 rounds, the next another one - never the same twice running;
## over 90 s of game time each shows at least 3 of his clips; the blend ~0.3 s.
func test_each_at_work_on_four_or_five_clips_never_twice_running() -> bool:
	if not _ready_for("rules 8i.2: the work clips"):
		return true
	var missing: Array[String] = []
	for who in WHO:
		var readme := ProjectSettings.globalize_path("res://").path_join("../assets/characters/%s/anims/mixamo/README.md" % who)
		if not FileAccess.file_exists(readme):
			missing.append(String(who))
	if not missing.is_empty():
		pending("rules 8i.2: the work clips - awaits the Mixamo clips of %s (assets/characters/<who>/anims/mixamo/README.md)" % ", ".join(missing))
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
		var figure := _figure(place)
		var clips: PackedStringArray = _ask(place, &"work_clips")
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
		check(clips.has(String(_ask(place, &"current_clip"))), "§8и.2 the %s at work from the start: %s" % [who, _ask(place, &"current_clip")])
		var changes: Array = [[clock.now, String(_ask(place, &"current_clip"))]]
		heard[who] = changes
		check(figure.has_signal(&"clip_changed"), "control: the %s's clip_changed" % who)
		if figure.has_signal(&"clip_changed"):
			figure.connect(&"clip_changed", func(clip: String) -> void: changes.append([clock.now, clip]))
	var blend: Variant = null
	if not places.is_empty() and _figure(places.values()[0]) != null:
		blend = (_figure(places.values()[0]).get_script() as Script).get_script_constant_map().get("BLEND_SEC")
	check(blend is float and float(blend) >= 0.2 and float(blend) <= 0.45, "§8и.2 the blend ~0.3 s: %s" % [blend])
	await game_seconds(90.0)
	for who in WHO:
		if not heard.has(who):
			continue
		var changes: Array = heard[who]
		var clips: PackedStringArray = _ask(places[who], &"work_clips")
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
		check(seen.size() >= 3, "§8и.2 the %s shows at least 3 of his clips in 90 s: %s" % [who, seen.keys()])
		check(rounds_off.is_empty(), "§8и.2 the %s's clips 1-2 rounds each: %s" % [who, rounds_off])
	await finish()
	return true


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


## The lead (after QA's probe, 4 December): «тетрадь на столе - значит, руки над
## крышкой»: while the teacher writes and types his wrists are over his desk's top.
func _over_top_look(place: Node, when: String) -> void:
	var bones := await _drawn(_figure(place), ["LeftHand", "RightHand"])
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
	var bones := await _drawn(_figure(place), ["Hips"])
	var hips: Vector3 = bones.get("Hips", Vector3.INF)
	if hips == Vector3.INF:
		return
	await _probe_only(who, "seat")
	var depth := _depth_inside(hips)
	var drop := _drop(hips, 0.6)
	# seat_top(): the surface sat on - the seat's drawn surface under the hips (a chair's
	# back stands higher), read at the first look.
	if not _tops.has(who) and depth <= 0.02 and drop < INF:
		_tops[who] = [_ask(place, &"seat_top"), hips.y - drop]
	if depth > 0.02:
		_sunk[who] = "%.2f m in, %s" % [depth, when]
	elif drop > 0.3:
		_air[who] = "%s m over it, %s" % ["%.2f" % drop if drop < INF else "> 0.6", when]


## One look at `who`'s hands and forearms by his desk or bench.
func _hands_look(who: StringName, place: Node, when: String, graze: float) -> void:
	var bones := await _drawn(_figure(place), ["LeftHand", "RightHand", "LeftForeArm", "RightForeArm"])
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
		# The forearm, elbow to wrist, crosses no drawn face: an arm gone under the top is
		# not "inside" it at any one point. To the wrist, not the hand's middle: a hand
		# laid on the top touches it with its fingers (game-developer's test, the same). A
		# crossing counts when the far end is `graze` m or more past the face.
		if arm != Vector3.INF:
			for ends: Array in [[arm, hand], [hand, arm]]:
				var hit := _ray(ends[0], ends[1])
				if not hit.is_empty() and (ends[1] as Vector3).distance_to(hit["position"]) >= graze:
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


## 2: the seated sit on their seats - the hips over the seat's drawn surface, not in the
## air (within 0.3 m of it) and not in it; seat_top() is that surface; hands not through
## the desk and the bench (wrists and the hands' middles not inside them, forearms not
## across their faces). Every work clip at 16 moments each (as game-developer's test
## sweeps them), then 20 s of the live work with its blends.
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
		var seat: Variant = _ask(places[who], &"seat")
		check(seat is Node3D, "control: the %s's seat" % who)
		if seat is Node3D:
			_seats[who] = _solid(seat)
	for who: StringName in [&"teacher", &"engineer"]:
		var surface: Variant = _ask(places[who], &"work_surface")
		check(surface is Node3D, "control: the %s's work surface" % who)
		if surface is Node3D:
			_surfaces[who] = _solid(surface)
	await physics_frames(2)
	# Every clip at 16 moments, the figure's own driving stopped meanwhile.
	var swept := 0
	for who in WHO:
		if not _seats.has(who) and not _surfaces.has(who):
			continue
		var figure := _figure(places[who])
		var players := figure.find_children("*", "AnimationPlayer", true, false)
		check(not players.is_empty(), "control: the %s's AnimationPlayer" % who)
		if players.is_empty():
			continue
		var player_of := players[0] as AnimationPlayer
		_drive(figure, false)
		# The talk clips too: a talk may reach out over the desk (the teacher's
		# «disapproval» stretches an arm 0.6 m on).
		var clips: PackedStringArray = (_ask(places[who], &"work_clips") as PackedStringArray).duplicate()
		clips.append_array(_ask(places[who], &"talk_clips") as PackedStringArray)
		for clip: String in clips:
			if not player_of.has_animation(clip):
				continue
			player_of.play(clip, 0.0)
			for step in 16:
				player_of.seek(player_of.current_animation_length * (step + 0.5) / 16.0, true)
				var when := "%s at %d/16" % [clip, step]
				if _seats.has(who):
					await _seat_look(who, places[who], when)
				if _surfaces.has(who):
					await _hands_look(who, places[who], when, 0.0)
				if who == &"teacher" and _surfaces.has(who) and (clip.contains("writ") or clip.contains("typ")):
					await _over_top_look(places[who], when)
				swept += 1
		_drive(figure, true)
	check(swept >= 3 * 16, "control: the clips swept at %d moments" % swept)
	# Then the live work, its blends between clips too.
	var samples := 0
	var until := clock.now + 20.0
	while clock.now < until:
		await game_seconds(0.5)
		samples += 1
		for who: StringName in _seats:
			await _seat_look(who, places[who], "live at %.1f s (%s)" % [clock.now, _ask(places[who], &"current_clip")])
		for who: StringName in _surfaces:
			await _hands_look(who, places[who], "live at %.1f s (%s)" % [clock.now, _ask(places[who], &"current_clip")], 0.02)
	check(samples >= 30, "control: their live work watched %d times" % samples)
	for who: StringName in _seats:
		var pair: Array = _tops.get(who, [null, null])
		check(pair[0] is float and pair[1] is float and absf(float(pair[0]) - float(pair[1])) <= 0.05, "§8и.2 the %s's seat_top() is the surface under his hips: %s, drawn %s" % [who, pair[0], pair[1]])
		check(not _air.has(who), "§8и.2 the %s sits on his seat, not in the air: %s" % [who, _air.get(who, "")])
		check(not _sunk.has(who), "§8и.2 the %s sits on his seat, not in it: %s" % [who, _sunk.get(who, "")])
	for who: StringName in _surfaces:
		check(not _through.has(who), "§8и.2 the %s's hands not through his %s: %s" % [who, "desk" if who == &"teacher" else "bench", _through.get(who, "")])
	# The teacher writes and types on his desk (the lead's word on §8и.2).
	check(_on_top_looks >= 16, "control: the teacher's writing and typing looked at %d times (his clips' names with «writ» or «typ»)" % _on_top_looks)
	check(_off_top.is_empty(), "§8и.2 (the lead) the teacher writes and types on his desk: his wrists over its top (within %.2f m) - %d of %d off: %s" % [OVER_TOP, _off_top.size(), _on_top_looks * 2, ", ".join(_off_top.slice(0, 4))])
	for who: StringName in _seats:
		_free(_seats[who])
	for who: StringName in _surfaces:
		_free(_surfaces[who])
	await finish()
	return true


# --- 3-4: the talk ----------------------------------------------------------------------------

## 3-4: from afar no hint; within reach «E — поговорить» over the ally; on E it stops work
## (a talk clip within ~0.3 s), turns to the hero (its head within 30° of him) - the
## engineer whole, the seated by the body and head with their hips where they were; the
## hint gone; the panel: its name and a line; the hero stands. Esc ends it: back to work.
func test_E_stops_the_work_and_turns_them_to_the_hero() -> bool:
	if not _ready_for("rules 8i.3: the talk"):
		return true
	await _open(16004)
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		var figure := _figure(place)
		# From afar: no hint.
		await _stand_far(place)
		check(_hints().is_empty(), "§8и.3 no hint from afar (the %s): %s" % [who, _hints().map(func(l: Label3D) -> String: return l.text)])
		# By him, off his working look.
		var placed := await _stand_by(place, 55.0, 110.0)
		check(placed, "control: a spot by the %s off his look" % who)
		if not placed:
			continue
		var off := _off
		# A turn is seen only from a spot off his look (the teacher's talk point is
		# across his desk, before his eyes: the most off within reach is the side).
		check(off >= 20.0, "control: the hero %.0f° off the %s's working look" % [off, who])
		var hints := _hints()
		check(hints.size() == 1 and hints[0].text.begins_with("E — поговорить"), "§8и.3 «E — поговорить» by the %s: %s" % [who, hints.map(func(l: Label3D) -> String: return l.text)])
		if hints.size() == 1:
			check(flat_distance(hints[0].global_position, figure.global_position) <= 1.0, "§8и.3 the hint over the %s: %.1f m off" % [who, flat_distance(hints[0].global_position, figure.global_position)])
		var work_clips: PackedStringArray = _ask(place, &"work_clips")
		var talk_clips: PackedStringArray = _ask(place, &"talk_clips")
		check(talk_clips.size() >= 1 and talk_clips.size() <= 2, "§8и.3 the %s's 1-2 talk clips: %s" % [who, talk_clips])
		var before := await _drawn(figure, ["Hips", "LeftUpLeg", "RightUpLeg"])
		# How far off the hero his look is at work, just before E.
		var look0: Variant = _ask(place, &"facing")
		var off0 := rad_to_deg((look0 as Vector3).angle_to(flat(player.global_position - figure.global_position))) if look0 is Vector3 else -1.0
		var from := player.global_position
		await tap(&"interact")
		await game_seconds(BLEND + 0.1)
		check(bool(_ask(place, &"is_talking")), "§8и.3 E: the %s talks" % who)
		check(_talking() == place or _talking() == figure, "§8и.3 the director talks to the %s" % who)
		check(talk_clips.has(String(_ask(place, &"current_clip"))) and not work_clips.has(String(_ask(place, &"current_clip"))), "§8и.3 the %s stops work for a talk clip within ~0.3 s: %s" % [who, _ask(place, &"current_clip")])
		await game_seconds(0.8)
		var facing: Variant = _ask(place, &"facing")
		var to_hero := flat(player.global_position - figure.global_position)
		var off1 := rad_to_deg((facing as Vector3).angle_to(to_hero)) if facing is Vector3 else 999.0
		check(off1 <= 30.0, "§8и.3 the %s turns to the hero: %.0f° off" % [who, off1])
		# A look that was near him anyway proves no turn: from 35° off at work, the turn
		# closes the gap by 10° or more (the batch's mutant: the doctor 55° -> 53°).
		if off0 >= 35.0:
			check(off0 - off1 >= 10.0, "§8и.3 the %s turned to him: from %.0f° off at work to %.0f°" % [who, off0, off1])
		var after := await _drawn(figure, ["Hips", "LeftUpLeg", "RightUpLeg"])
		if who == &"engineer":
			# Whole: his pelvis turns with him (the drawn line of his hips), whatever turns it.
			var turned := _turn_of(before, after)
			check(turned >= off * 0.6, "§8и.3 the engineer turns whole: his hips %.0f° for the hero %.0f° off" % [turned, off])
		else:
			var hips0: Vector3 = before.get("Hips", Vector3.INF)
			var hips1: Vector3 = after.get("Hips", Vector3.INF)
			check(hips0 != Vector3.INF and hips1 != Vector3.INF and hips0.distance_to(hips1) <= 0.06, "§8и.3 the %s does not get up: his hips %.2f m off" % [who, hips0.distance_to(hips1) if hips0 != Vector3.INF and hips1 != Vector3.INF else -1.0])
		check(_hints().is_empty(), "§8и.3 no hint while talking")
		var panel := _panel()
		check(panel != null and bool(panel.call(&"is_shown")), "§8и.3 the panel below")
		if panel != null:
			check_eq(String(panel.call(&"name_text")), NAMES[who], "§8и.4 the panel's name")
			check(not String(panel.call(&"line_text")).strip_edges().is_empty(), "§8и.4 the %s's line: %s" % [who, panel.call(&"line_text")])
		# The hero stands on his own.
		check(not player.control_enabled, "§8и.3 the hero stands while they talk")
		await game_seconds(1.0)
		check(flat_distance(player.global_position, from) <= 0.05, "§8и.3 the hero stays put: %.2f m" % flat_distance(player.global_position, from))
		# Esc: the talk over, back to work.
		await press_key(KEY_ESCAPE)
		await game_seconds(BLEND + 0.4)
		check(not bool(_ask(place, &"is_talking")) and _talking() == null, "§8и.3 Esc ends the talk with the %s" % who)
		check(work_clips.has(String(_ask(place, &"current_clip"))), "§8и.3 the %s back at work: %s" % [who, _ask(place, &"current_clip")])
		check(panel == null or not bool(panel.call(&"is_shown")), "§8и.3 the panel gone")
		check(player.control_enabled, "§8и.3 the hero his own again")
	await finish()
	return true


## 3 (R-83): moving lifts the hero's stand - he walks away; the talk goes on within ~2.5 m
## and ends past it, the ally back at work. At the teacher E ends the talk too.
func test_walking_away_ends_the_talk_and_E_at_the_teacher() -> bool:
	if not _ready_for("rules 8i.3 (R-83): walking away"):
		return true
	await _open(16005)
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		var from: Vector3 = _ask(place, &"talk_from")
		var placed := await _stand_by(place)
		check(placed, "control: by the %s" % who)
		if not placed:
			continue
		# A way out: the room's path to the nearest open floor 3.3 m or more from the talk
		# point (the basement is tight: straight lines run into its things).
		var path := _way_out(from)
		check(not path.is_empty(), "control: a way out from the %s" % who)
		if path.is_empty():
			continue
		await tap(&"interact")
		await game_seconds(BLEND + 0.2)
		check(bool(_ask(place, &"is_talking")), "control: talking to the %s" % who)
		var talked_at := 0.0
		var ended_at := -1.0
		var next := 0
		var until := clock.now + 6.0
		while clock.now < until and next < path.size():
			if flat_distance(player.global_position, path[next]) < 0.25:
				next += 1
				continue
			_steer(path[next] - player.global_position)
			await physics_frames(1)
			var away := flat_distance(player.global_position, from)
			if bool(_ask(place, &"is_talking")):
				talked_at = maxf(talked_at, away)
			elif ended_at < 0.0:
				ended_at = away
		_steer(Vector3.ZERO)
		check(flat_distance(player.global_position, from) >= END_REACH + 0.3, "control: he got away from the %s: %.1f m" % [who, flat_distance(player.global_position, from)])
		check(talked_at >= END_REACH - 0.4, "§8и.3 (R-83) moving lifts the stand: the talk goes on as he walks, to %.1f m" % talked_at)
		check(talked_at <= END_REACH + 0.2, "§8и.3 the talk not past ~2.5 m: %.1f m" % talked_at)
		check(ended_at >= END_REACH - 0.2, "§8и.3 it ends past ~2.5 m: at %.1f m" % ended_at)
		await game_seconds(BLEND + 0.3)
		check(_talking() == null, "§8и.3 the director's talk over")
		check((_ask(place, &"work_clips") as PackedStringArray).has(String(_ask(place, &"current_clip"))), "§8и.3 the %s back at work" % who)
	# The teacher: E ends the talk (R-83), he sells nothing.
	var teacher: Node = places.get(&"teacher")
	if teacher != null and await _stand_by(teacher):
		await tap(&"interact")
		await game_seconds(BLEND + 0.2)
		check(bool(_ask(teacher, &"is_talking")), "control: talking to the teacher")
		var panel := _panel()
		check(panel != null and String(panel.call(&"offer_text")).strip_edges().is_empty(), "§8и.5 the teacher sells nothing: %s" % (panel.call(&"offer_text") if panel != null else ""))
		await tap(&"interact")
		await game_seconds(BLEND + 0.2)
		check(not bool(_ask(teacher, &"is_talking")) and _talking() == null, "§8и.3 (R-83) E at the teacher ends the talk")
	await finish()
	return true


# --- 5: the buys --------------------------------------------------------------------------------

## Esc, only while a talk is on (out of a talk Esc is the pause).
func _end_talk() -> void:
	if _talking() != null:
		await press_key(KEY_ESCAPE)
	await game_seconds(BLEND + 0.2)


func _offer() -> String:
	var panel := _panel()
	return String(panel.call(&"offer_text")) if panel != null else ""


## 5 (R-83): the doctor's health and the engineer's module in talking - their line on the
## panel, E buys and the talk goes on, the line «куплено»; the module's install screen
## ends the talk; two a run; at one a run the other «покупок больше нет»; short of scrap
## «мало лома» and nothing; no rings of places left.
func test_the_buys_in_talking_to_the_engineer_and_the_doctor() -> bool:
	if not _ready_for("rules 8i.5 (R-83): the buys in talking"):
		return true
	_use_test_meta(200)
	var knobs := IN.merged({&"meta/module_price": float(MODULE_PRICE), &"meta/hp_price": float(HP_PRICE), &"meta/purchases": float(BUYS)}, true)
	await _open(16006, knobs)
	check(tree.get_nodes_in_group(&"basement_stalls").is_empty(), "§8и.5 no rings of the places left")
	var places := _places()
	var doctor: Node = places.get(&"doctor")
	var engineer: Node = places.get(&"engineer")
	if doctor == null or engineer == null:
		check(false, "control: the doctor and the engineer")
		await finish()
		_drop_test_meta()
		return true
	# The doctor: health.
	check(await _stand_by(doctor), "control: by the doctor")
	await _talk_to()
	var offer := _offer()
	check(offer.begins_with("E — купить") and offer.to_lower().contains("здоровье") and offer.contains("+25") and offer.contains(str(HP_PRICE)), "§8и.5 the doctor's «E — купить здоровье +25 · 40 лома»: %s" % offer)
	var most := player.health.max_hp
	await tap(&"interact")
	await physics_frames(5)
	check_near(player.health.max_hp - most, HP_GAIN, "§8и.5 +25 health from the doctor", 0.01)
	check_near(float(_meta().call(&"scrap")), 200.0 - HP_PRICE, "§8и.5 40 scrap for it", 0.01)
	check(bool(_ask(doctor, &"is_talking")), "§8и.5 (R-83) the talk goes on after the buy")
	check(_offer().contains("куплено"), "§8и.5 the line «куплено»: %s" % _offer())
	most = player.health.max_hp
	await tap(&"interact")
	await physics_frames(5)
	check_near(player.health.max_hp, most, "§8и.5 bought once: no more", 0.01)
	check(_talking() == null, "§8и.5 (4f51ebb) nothing left to buy: E ends the talk, as at the teacher")
	await _end_talk()
	# The engineer: a module; the install screen ends the talk.
	check(await _stand_by(engineer), "control: by the engineer")
	await _talk_to()
	offer = _offer()
	check(offer.begins_with("E — купить") and offer.to_lower().contains("модуль") and offer.contains(str(MODULE_PRICE)), "§8и.5 the engineer's «E — купить модуль · 60 лома»: %s" % offer)
	await tap(&"interact")
	await physics_frames(5)
	check_eq(int(director.state), int(RunDirector.State.INSTALL), "§8и.5 the module's install screen")
	check_near(float(_meta().call(&"scrap")), 200.0 - HP_PRICE - MODULE_PRICE, "§8и.5 60 scrap for it", 0.01)
	check(_talking() == null and not bool(_ask(engineer, &"is_talking")), "§8и.5 (R-83) the install screen ends the talk")
	var id: StringName = director.call(&"offered_module")
	check(bool(director.call(&"install_carried", id, 1)), "control: installed")
	await physics_frames(5)
	check(_in_basement(), "§8и.5 back in the basement after it")
	await finish()
	# One a run: after the health, the engineer «покупок больше нет».
	_use_test_meta(200)
	await _open(16007, knobs.merged({&"meta/purchases": 1.0}, true))
	places = _places()
	check(await _stand_by(places[&"doctor"]), "control: by the doctor")
	await _talk_to()
	await tap(&"interact")
	await physics_frames(5)
	await _end_talk()
	var left := float(_meta().call(&"scrap"))
	check(await _stand_by(places[&"engineer"]), "control: by the engineer")
	await _talk_to()
	check(_offer().contains("покупок больше нет"), "§8и.5 the engineer «покупок больше нет»: %s" % _offer())
	await tap(&"interact")
	await physics_frames(5)
	check(_in_basement() and is_equal_approx(float(_meta().call(&"scrap")), left), "§8и.5 the buys a run kept: no second")
	check(_talking() == null, "§8и.5 (4f51ebb) «покупок больше нет»: E ends the talk")
	await finish()
	# Short of scrap: «мало лома», nothing.
	_use_test_meta(30)
	await _open(16008, knobs)
	places = _places()
	most = player.health.max_hp
	for who: StringName in [&"doctor", &"engineer"]:
		check(await _stand_by(places[who]), "control: by the %s" % who)
		await _talk_to()
		check(_offer().contains("мало лома"), "§8и.5 the %s «мало лома»: %s" % [who, _offer()])
		await tap(&"interact")
		await physics_frames(5)
		check(_talking() == null, "§8и.5 (4f51ebb) «мало лома»: E at the %s ends the talk" % who)
		await _end_talk()
	check_near(player.health.max_hp, most, "§8и.5 30 scrap buys no health of 40", 0.01)
	check(_in_basement(), "§8и.5 nor a module of 60")
	check_near(float(_meta().call(&"scrap")), 30.0, "§8и.5 nothing spent", 0.01)
	await finish()
	_drop_test_meta()
	return true


# --- 6-7: the outline and the light --------------------------------------------------------------

## 6: from afar no outline; within reach the ally's outline on (the overlay drawn on its
## figure), ochre - the gold band, the sign of our own (3529ab5) - and the others' off.
func test_the_ochre_outline_only_within_reach() -> bool:
	if not _ready_for("rules 8i.6: the ochre outline"):
		return true
	await _open(16009)
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		var figure := _figure(place)
		await _stand_far(place)
		check(not _outlined(place) and _overlays(figure).is_empty(), "§8и.6 no outline on the %s from afar: %d drawn" % [who, _overlays(figure).size()])
		check(await _stand_by(place), "control: by the %s" % who)
		await physics_frames(3)
		var drawn := _overlays(figure)
		check(_outlined(place) and not drawn.is_empty(), "§8и.6 the %s outlined within reach: %d meshes" % [who, drawn.size()])
		for row: Array in drawn:
			var colour: Color = row[1]
			check(COLORS.signal_of(colour) == COLORS.GOLD and colour.h >= 0.07 and colour.h <= 0.16, "§8и.6 the outline ochre: %s (h %.2f s %.2f v %.2f)" % [colour, colour.h, colour.s, colour.v])
		for other in WHO:
			if other != who and places.has(other):
				check(_overlays(_figure(places[other])).is_empty(), "§8и.6 only the one within reach outlined: the %s too by the %s" % [other, who])
	await finish()
	return true


## 7: the three's figures wear the figures' toon material and its key light, as the hero
## (light/figure_key, live from F1); in the light of their places - warm by the doctor,
## green by the teacher, cold by the engineer.
func test_their_light_the_figures_key_and_their_places() -> bool:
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
		var figure := _figure(places.get(who)) if places.has(who) else null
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
		var figure := _figure(places.get(who)) if places.has(who) else null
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
	# The lights of their places: the doctor in the ambulance's warm, the teacher in his
	# desk's green; the engineer's «cold» is the basement's cold dusk (§8з.2: «остальное
	# холодный полумрак» - no lamp named for the bench; my reading): no warm or green lamp
	# within 2 m of him.
	var warm := func(c: Color) -> bool: return c.r > c.b and c.h >= 0.04 and c.h <= 0.17
	var green := func(c: Color) -> bool: return c.g > c.r and c.g > c.b
	for who in WHO:
		var figure := _figure(places.get(who)) if places.has(who) else null
		if figure == null:
			continue
		var found := false
		var near_colour := ""
		for node in arena.find_children("*", "Light3D", true, false):
			var light := node as Light3D
			if light.is_queued_for_deletion() or light.light_energy <= 0.0:
				continue
			var away := flat_distance(light.global_position, figure.global_position)
			var c := light.light_color
			if who == &"doctor" and away <= 3.5 and warm.call(c):
				found = true
			if who == &"teacher" and away <= 3.5 and green.call(c):
				found = true
			if who == &"engineer" and away <= 2.0 and (warm.call(c) or green.call(c)):
				near_colour += "%s %.1f m; " % [light.name, away]
		if who == &"engineer":
			check(near_colour.is_empty(), "§8и.7 the engineer in the cold dusk at his bench: no warm or green lamp within 2 m (%s)" % near_colour)
		else:
			check(found, "§8и.7 the %s in the %s light of his place (a lamp within 3.5 m)" % [who, "warm" if who == &"doctor" else "green"])
	await finish()
	return true
