## The three in the basement as figures (rules §8и, D-052; game/allies): each on
## its model with the lead's Mixamo clips - five at work, two for a talk; at work
## a clip 1-2 rounds, the next at random, never the same twice running; the
## seated ones on their own seat (fitted to their clips), not over it or in it,
## the teacher's hands over his desk and the engineer's off his bench; a talk
## turns them to the hero - the engineer all of him, the seated ones their
## spine, neck and head, their hips where they sit - and work() turns them back;
## no red, teal or violet in their pictures; no outline on them, each in the warm
## pool of its own lamp (§8к.6). Placed at Basement.ALLIES in the basement built
## as the game builds it.
extends TestCase

const COLORS := preload("res://tests/qa/test_qa_colors.gd")

const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
## The plan 26 A1 sheet (the critic, the lead): the engineer's talk_one_hand
## left out - his right forearm swells into a lump at its 56th frame.
const CLIPS := {
	&"teacher": [5, 2], &"engineer": [5, 1], &"doctor": [5, 2],
}

const SOURCE := &"test_ally_figure"
## Rules 8i.2 (c3d2959): no tolerance for a hand through the desk inside a clip -
## each clip looked at this many moments (16 missed the teacher's impatient twitch).
const SWEEP := 64

var _arena: Node3D
var _drawn: Dictionary = {}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _art(who: StringName) -> bool:
	return ArtModel.models_on() and ResourceLoader.exists(ArtModel.character_path(who))


## The basement with the three at their places; who -> AllyFigure.
func _basement() -> Dictionary:
	var arena := Arena.new()
	arena.layout = Basement.make(false)
	add_node(arena)
	_arena = arena
	var out := {}
	for entry: Array in Basement.ALLIES:
		var figure := (load("res://allies/%s.tscn" % entry[0]) as PackedScene).instantiate() as AllyFigure
		var at: Vector2 = entry[1]
		figure.position = Vector3(at.x, 0.0, at.y)
		figure.rotation.y = deg_to_rad(entry[2])
		arena.add_child(figure)
		out[entry[0]] = figure
	return out


## The drawn pose of `bones` of `figure`'s skeleton on its next update (the
## modifiers' turn on it): bone name -> world position.
func _drawn_pose(figure: AllyFigure, bones: Array[String]) -> Dictionary:
	var skeleton := figure.look.skeleton
	_drawn = {}
	var read := func() -> void:
		for bone_name in bones:
			var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
			_drawn[bone_name] = skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	skeleton.skeleton_updated.connect(read)
	await skeleton.skeleton_updated
	await frames(1)
	skeleton.skeleton_updated.disconnect(read)
	return _drawn


## How deep `point` is inside `node`'s drawn meshes: the nearer of its surfaces
## straight over and straight under it, 0 when it has none over or under it
## (under a desk's top, in the room for the legs, is not in the desk).
static func _depth_in(node: Node3D, point: Vector3) -> float:
	var over := INF
	var under := INF
	for y in _hits(node, point):
		if y > point.y:
			over = minf(over, y - point.y)
		else:
			under = minf(under, point.y - y)
	return 0.0 if over == INF or under == INF else minf(over, under)


## The heights where a vertical line through `point` meets `node`'s meshes.
static func _hits(node: Node3D, point: Vector3) -> Array[float]:
	var out: Array[float] = []
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(point.x, 10.0, point.z), Vector3(point.x, -1.0, point.z), mesh.global_transform * faces[i], mesh.global_transform * faces[i + 1], mesh.global_transform * faces[i + 2])
			if hit != null:
				out.append((hit as Vector3).y)
	return out


## True when the segment `from`-`to` passes through one of `node`'s drawn faces.
static func _crosses(node: Node3D, from: Vector3, to: Vector3) -> bool:
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(from, to, mesh.global_transform * faces[i], mesh.global_transform * faces[i + 1], mesh.global_transform * faces[i + 2]) != null:
				return true
	return false


## How deep the forearm `from` (elbow) -> `to` (wrist) has gone through `node`'s
## meshes: for each face it crosses, the wrist's distance past it along its
## normal; the deepest, 0 when it crosses none (QA's measure, §8и.2).
static func _cross_depth(node: Node3D, from: Vector3, to: Vector3) -> float:
	var deepest := 0.0
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := mesh.global_transform * faces[i]
			var b := mesh.global_transform * faces[i + 1]
			var c := mesh.global_transform * faces[i + 2]
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, a, b, c)
			if hit == null:
				continue
			var normal := (b - a).cross(c - a).normalized()
			deepest = maxf(deepest, absf((to - (hit as Vector3)).dot(normal)))
	return deepest


## The highest point of `node`'s meshes straight under (or over) `point`; -INF off them.
static func _top_under(node: Node3D, point: Vector3, below: float = INF) -> float:
	var top := -INF
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := mesh.global_transform * faces[i]
			var b := mesh.global_transform * faces[i + 1]
			var c := mesh.global_transform * faces[i + 2]
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(point.x, 10.0, point.z), Vector3.DOWN, a, b, c)
			if hit != null and (hit as Vector3).y < below:
				top = maxf(top, (hit as Vector3).y)
	return top


func test_the_three_wear_their_models_and_the_lead_s_clips() -> bool:
	var figures := await _setup_frames()
	for who in WHO:
		var figure: AllyFigure = figures[who]
		check_eq(figure.who, who, "%s: who" % who)
		check(figure.is_in_group(AllyFigure.GROUP), "%s: in its group" % who)
		if not _art(who):
			continue
		check(figure.look.has_model(), "%s: its model is in" % who)
		check(figure.look.spot == null, "%s: no spot under an ally (no signal)" % who)
		check_eq(figure.work_clips().size(), CLIPS[who][0], "%s: its work clips" % who)
		check_eq(figure.talk_clips().size(), CLIPS[who][1], "%s: its talk clips" % who)
		for clip in figure.work_clips() + figure.talk_clips():
			check(figure.look.animation_player.has_animation(clip), "%s: %s in its player" % [who, clip])
		check(figure.work_clips().has(figure.current_clip()), "%s at work plays a work clip (%s)" % [who, figure.current_clip()])
		check(not figure.is_talking(), "%s: at work" % who)
		var body := figure.get_node_or_null(^"Body") as StaticBody3D
		check(body != null and body.collision_layer == Layers.WORLD, "%s stands in the hero's way" % who)
	check(figures[&"teacher"].seat() != null and figures[&"doctor"].seat() != null, "the seated two have their seats")
	check(figures[&"engineer"].seat() == null, "the engineer stands")
	return true


func _setup_frames() -> Dictionary:
	var figures := _basement()
	await frames(3)
	return figures


## §8и.2: a clip 1-2 rounds, the next at random and not the one that played.
func test_the_work_goes_from_clip_to_clip() -> bool:
	var figures := await _setup_frames()
	for who in WHO:
		if not _art(who):
			continue
		var look: AllyLook = (figures[who] as AllyFigure).look
		var seen := {}
		var last := look.current_clip()
		for i in 12:
			look._next_clip()
			var now := look.current_clip()
			check(now != last, "%s: not the same clip twice running (%s)" % [who, now])
			var length := look.animation_player.get_animation(now).length
			check(look._clip_left >= length * AllyLook.ROUNDS_MIN - 0.01 and look._clip_left <= length * AllyLook.ROUNDS_MAX + 0.01,
				"%s: %s plays 1-2 rounds (%.1f s of %.1f)" % [who, now, look._clip_left, length])
			seen[now] = true
			last = now
		check(seen.size() >= 3, "%s: the clips vary (%d of them in 12)" % [who, seen.size()])
		check(AllyFigure.BLEND_SEC >= 0.2 and AllyFigure.BLEND_SEC <= 0.45, "the change ~0.3 s")
	return true


## §8и.2 (acad83f): the teacher's work clips follow his graph (next_clips) - his
## hands-on-the-desk clips (writing, typing) and hands-in-the-lap ones meet only
## by writing <-> look_side, each clip has another to go to, none twice running;
## every blend his graph allows keeps his wrists under BLEND_DEPTH past the desk.
const TEACHER_GROUPS: Array = [["writing", "typing"], ["sitting_still", "look_side", "impatient"]]
const BRIDGE: Array = [["writing", "look_side"], ["look_side", "writing"]]
const BLEND_DEPTH := 0.02


func test_the_teacher_goes_by_his_graph() -> bool:
	var figures := await _setup_frames()
	if not _art(&"teacher"):
		return true
	var figure: AllyFigure = figures[&"teacher"]
	var look := figure.look
	var graph := figure.next_clips
	var files := PackedStringArray()
	for clip in figure.work_clips():
		files.append(clip.get_file())
	var talks := PackedStringArray()
	for clip in figure.talk_clips():
		talks.append(clip.get_file())
	for file in files:
		var work_next := (graph.get(file, []) as Array).filter(func(next: String) -> bool: return files.has(next))
		var talk_next := (graph.get(file, []) as Array).filter(func(next: String) -> bool: return talks.has(next))
		check(not work_next.is_empty() and not work_next.has(file), "%s: another work clip to go to, never itself" % file)
		check(not talk_next.is_empty(), "%s: a talk to begin from it" % file)
		for next: String in graph.get(file, []):
			check(files.has(next) or talks.has(next), "%s -> %s: one of his clips" % [file, next])
			if talks.has(next):
				continue
			var same_group := false
			for group: Array in TEACHER_GROUPS:
				same_group = same_group or (group.has(file) and group.has(next))
			check(same_group or BRIDGE.has([file, next]), "§8и.2 %s -> %s: between the groups only writing <-> look_side" % [file, next])
	# His work as it goes: every step one his graph allows.
	var last := look.current_clip()
	var wrong := ""
	for i in 300:
		look._next_clip()
		var now := look.current_clip()
		var allowed: Array = graph.get(last.get_file(), Array(files))
		if wrong.is_empty() and (now == last or not allowed.has(now.get_file()) or not files.has(now.get_file())):
			wrong = "%s -> %s at step %d" % [last, now, i]
		last = now
	check(wrong.is_empty(), "§8и.2 300 steps of his work by his graph (%s)" % wrong)
	# Each blend his graph allows (into a talk too, and out of one into any work
	# clip), frame by frame: A at its end, B from its start.
	var blends: Array = []
	for file in files:
		for next: String in graph.get(file, []):
			blends.append([file, next])
	for talk in talks:
		for file in files:
			blends.append([talk, file])
	var surface := figure.work_surface()
	look.set_process(false)
	var bones: Array[String] = ["LeftHand", "RightHand", "LeftForeArm", "RightForeArm"]
	var worst := 0.0
	var where := ""
	for blend: Array in blends:
		var file: String = blend[0]
		var next: String = blend[1]
		var from := "%s/%s" % [AllyLook.LIBRARY, file]
		look.animation_player.play(from, 0.0)
		look.animation_player.seek(look.animation_player.get_animation(from).length - 0.02, true)
		await frames(2)
		look.animation_player.play("%s/%s" % [AllyLook.LIBRARY, next], AllyLook.CLIP_BLEND_SEC)
		for frame in roundi(AllyLook.CLIP_BLEND_SEC * 60.0) + 6:
			var pose: Dictionary = await _drawn_pose(figure, bones)
			for side in ["Left", "Right"]:
				var depth := _cross_depth(surface, pose[side + "ForeArm"], pose[side + "Hand"])
				if depth > worst:
					worst = depth
					where = "%s -> %s, %s, frame %d" % [file, next, side.to_lower(), frame]
	check(worst < BLEND_DEPTH, "§8и.2 his allowed blends keep his hands out of the desk: deepest %.3f m (%s)" % [worst, where])
	return true


## §8и.2: the seated sit on their seat - its top under their hips, not over it or in it.
func test_the_seated_sit_on_their_seats() -> bool:
	var figures := await _setup_frames()
	for who: StringName in [&"teacher", &"doctor"]:
		var figure: AllyFigure = figures[who]
		if not _art(who):
			continue
		var look := figure.look
		look.set_process(false)
		for clip in figure.work_clips() + figure.talk_clips():
			look.animation_player.play(clip, 0.0)
			for share in [0.1, 0.5, 0.9]:
				look.animation_player.seek(look.animation_player.current_animation_length * share, true)
				var pose: Dictionary = await _drawn_pose(figure, ["Hips", "LeftUpLeg", "RightUpLeg"] as Array[String])
				var hips: Vector3 = pose["Hips"]
				var seat := _top_under(figure.seat(), hips, hips.y)
				check(seat > 0.0, "%s %s: a seat under the hips" % [who, clip])
				if seat <= 0.0:
					continue
				check_near(seat, figure.seat_top(), "%s: seat_top() is its seat's top" % who, 0.05)
				var over := hips.y - seat
				check(over > 0.06 and over < 0.28, "%s %s at %.1f: the hips on the seat, %.3f m over it" % [who, clip, share, over])
	return true


## §8и.2: hands never through the desk or the bench, at work or in a talk: no
## forearm (elbow to wrist) through it, the wrist and the hand's middle not in
## it (a hand laid on it touches it: 3 cm); no knee in the desk. The teacher
## writes and types on his desk: his wrists over its top then, the top under them.
const ON_DESK: Array[String] = ["ally/writing", "ally/typing"]
const ON_TOP := 0.12


func test_hands_keep_off_the_desk_and_the_bench() -> bool:
	var figures := await _setup_frames()
	for who: StringName in [&"teacher", &"engineer"]:
		var figure: AllyFigure = figures[who]
		if not _art(who):
			continue
		var surface := figure.work_surface()
		check(surface != null, "%s: its desk or bench" % who)
		if surface == null:
			continue
		var look := figure.look
		look.set_process(false)
		var worst := 0.0
		var where := ""
		var crossed := ""
		var off_desk := ""
		var bones: Array[String] = ["LeftHand", "RightHand", "LeftForeArm", "RightForeArm", "LeftLeg", "RightLeg"]
		for clip in figure.work_clips() + figure.talk_clips():
			look.animation_player.play(clip, 0.0)
			for step in SWEEP:
				look.animation_player.seek(look.animation_player.current_animation_length * (step + 0.5) / SWEEP, true)
				var pose: Dictionary = await _drawn_pose(figure, bones)
				var points: Array[Vector3] = [pose["LeftLeg"], pose["RightLeg"]]
				for side in ["Left", "Right"]:
					var wrist: Vector3 = pose[side + "Hand"]
					var elbow: Vector3 = pose[side + "ForeArm"]
					points.append(wrist)
					points.append(wrist + (wrist - elbow).normalized() * 0.08)
					if crossed.is_empty() and _crosses(surface, elbow, wrist):
						crossed = "%s %s forearm at %d/%d" % [clip, side.to_lower(), step, SWEEP]
					if ON_DESK.has(clip) and off_desk.is_empty():
						var top := _top_under(surface, wrist, wrist.y + 0.05)
						if top == -INF or wrist.y - top > ON_TOP:
							off_desk = "%s %s wrist at %d/%d: %s" % [clip, side.to_lower(), step, SWEEP, "no desk under it" if top == -INF else "%.2f m over it" % (wrist.y - top)]
				for point in points:
					var depth := _depth_in(surface, point)
					if depth > worst:
						worst = depth
						where = "%s at %d/%d" % [clip, step, SWEEP]
		check(worst <= 0.03, "%s: hands and knees not in its %s (deepest %.3f m: %s)" % [who, surface.name, worst, where])
		check(crossed.is_empty(), "%s: no forearm through its %s (%s)" % [who, surface.name, crossed])
		if who == &"teacher":
			check(off_desk.is_empty(), "the teacher writes and types on his desk (%s)" % off_desk)
	return true


## §8и.3: a talk turns them to the hero - the engineer all of him, the seated
## their spine, neck and head (their hips and the figure's node stay); back to work after.
func test_a_talk_turns_them_to_the_hero_and_back() -> bool:
	var figures := await _setup_frames()
	var hero := Node3D.new()
	add_node(hero)
	for who in WHO:
		var figure: AllyFigure = figures[who]
		if not _art(who):
			continue
		# The hero off to the figure's side: 50 degrees from where it works.
		var side := figure.global_basis * Vector3(sin(deg_to_rad(50.0)), 0.0, cos(deg_to_rad(50.0)))
		hero.global_position = figure.global_position + side * 1.6
		var yaw := figure.global_rotation.y
		var before: Dictionary = await _drawn_pose(figure, ["Hips"] as Array[String])
		figure.talk(hero)
		await seconds(0.8)
		check(figure.is_talking(), "%s: talking" % who)
		check(figure.talk_clips().has(figure.current_clip()), "%s: a talk clip (%s)" % [who, figure.current_clip()])
		var after: Dictionary = await _drawn_pose(figure, ["Hips"] as Array[String])
		var to_hero := hero.global_position - figure.global_position
		to_hero.y = 0.0
		var off := rad_to_deg(figure.facing().angle_to(to_hero.normalized()))
		check(off < 12.0, "%s looks at the hero (%.1f degrees off)" % [who, off])
		check_near(figure.global_rotation.y, yaw, "%s: its node stays" % who, 0.001)
		var turn := absf(rad_to_deg(wrapf(figure.get_node(^"Turn").global_rotation.y - yaw, -PI, PI)))
		if figure.seated:
			check(turn < 2.0, "%s turns sitting, not all of it (%.1f)" % [who, turn])
			var moved := Vector3(before["Hips"]).distance_to(Vector3(after["Hips"]))
			check(moved < 0.06, "%s: its hips stay (%.3f m)" % [who, moved])
		else:
			check(turn >= 30.0, "%s turns all of him (%.1f degrees)" % [who, turn])
		figure.work()
		await seconds(0.8)
		check(not figure.is_talking(), "%s: back at work" % who)
		check(figure.work_clips().has(figure.current_clip()), "%s: a work clip again" % who)
		var back := absf(rad_to_deg(wrapf(figure.get_node(^"Turn").global_rotation.y - yaw, -PI, PI)))
		check(back < 3.0, "%s turned back to its place (%.1f)" % [who, back])
	return true


## The art bible §2, §8и.6: no red, teal or violet on the three.
func test_their_pictures_wear_no_signal() -> bool:
	for who in WHO:
		if not _art(who):
			continue
		var file := ArtModel.load_scene(ArtModel.character_path(who))
		add_node(file)
		var checked := 0
		for node in file.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				if material == null or material.albedo_texture == null:
					continue
				var image := material.albedo_texture.get_image()
				if image.is_compressed():
					image.decompress()
				image.resize(256, 256, Image.INTERPOLATE_NEAREST)
				var bad := 0
				for y in image.get_height():
					for x in image.get_width():
						var color := image.get_pixel(x, y)
						# Red and teal as toon.gdshader shows a signal (QA's colors reads it so), violet plain.
						var strength := smoothstep(0.35, 0.55, color.s) * smoothstep(0.14, 0.3, color.v)
						var red := strength * COLORS.hue_window(color.h, 0.0, 0.06) >= 0.5
						var teal := strength * COLORS.hue_window(color.h, 0.5, 0.06) >= 0.5
						var violet := color.h > 0.70 and color.h < 0.88 and color.s > 0.35 and color.v > 0.25
						if red or teal or violet:
							bad += 1
				check(bad == 0, "%s: no red, teal or violet (%d pixels)" % [who, bad])
				checked += 1
		check(checked > 0, "control: the %s's picture checked" % who)
	return true


## §8и.6-7: their toon keeps their pictures' warm colour, softer shadows than an
## enemy's; the key light the figures' (light/figure_key, as the hero's).
func test_their_toon_is_warm_and_keyed_as_the_hero() -> bool:
	var figures := await _setup_frames()
	for who in WHO:
		if not _art(who):
			continue
		var figure: AllyFigure = figures[who]
		var toons := 0
		for mesh in figure.body_meshes():
			for surface in mesh.mesh.get_surface_count():
				var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
				if toon == null or toon.shader != ArtToon.TOON_SHADER:
					continue
				toons += 1
				check_near(float(toon.get_shader_parameter(&"keep_hue")), float(AllyLook.WARM_TOON[&"keep_hue"]), "%s keeps its colour" % who)
				check(float(toon.get_shader_parameter(&"band_mid")) > 0.45, "%s: its shadow side lighter than an enemy's" % who)
				check_near(float(toon.get_shader_parameter(&"key_energy")), Tuning.f(ArtToon.KEY_ENERGY_KEY, ArtToon.KEY_ENERGY), "%s: the figures' key" % who)
		check(toons > 0, "control: the %s's toon materials" % who)
	return true


## §8к.6 (task 16, in place of §8и.6's ochre one): no outline on the three - no
## ink line round them (ArtToon's next pass), none on their inner edges (ink_rim),
## nothing laid over them.
func test_no_outline_on_them() -> bool:
	var figures := await _setup_frames()
	for who in WHO:
		if not _art(who):
			continue
		var figure: AllyFigure = figures[who]
		var surfaces := 0
		for mesh in figure.body_meshes():
			check(mesh.material_overlay == null, "%s: nothing laid over it" % who)
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface)
				surfaces += 1
				check(material != null and material.next_pass == null, "%s: no ink line round it" % who)
				var toon := material as ShaderMaterial
				if toon != null and toon.shader == ArtToon.TOON_SHADER:
					check_near(float(toon.get_shader_parameter(&"ink_rim")), 0.0, "%s: no ink on its inner edges" % who)
		check(surfaces > 0, "control: the %s's materials" % who)
	return true


## §8к.6: each in the warm pool of its own lamp - incandescent (about 2700 K,
## not the amber of the tech), its source seen (a bulb by the light), the floor
## under it lit, the lamp its own (no other ally nearer to it), on or over its
## thing (the teacher's: the desk's own lamp); the pool on the floor and the
## things, the glow on the figures; light/ally_lamp sets their strength.
func test_each_in_the_warm_pool_of_its_lamp() -> bool:
	var figures := await _setup_frames()
	var kinds := {&"teacher": AllyFigure.AllyLamp.DESK, &"engineer": AllyFigure.AllyLamp.CAGE, &"doctor": AllyFigure.AllyLamp.BULB}
	var energies := {}
	for who in WHO:
		var figure: AllyFigure = figures[who]
		var lamp := figure.lamp()
		check(lamp != null, "%s: its lamp" % who)
		if lamp == null:
			continue
		check_eq(lamp.get(&"kind"), kinds[who], "%s: its kind of lamp" % who)
		var pool := lamp.get(&"pool") as Light3D
		var glow := lamp.get(&"glow") as Light3D
		var bulb := lamp.get(&"bulb") as MeshInstance3D
		check(pool != null and glow != null and bulb != null, "%s: its pool, glow and bulb" % who)
		if pool == null or glow == null or bulb == null:
			continue
		for light: Light3D in [pool, glow]:
			var colour := light.light_color
			check(light.light_energy > 0.0, "%s %s: on" % [who, light.name])
			check(colour.r >= colour.g and colour.g >= colour.b and colour.g / colour.r >= 0.6 and colour.g / colour.r <= 0.8 and colour.b / colour.r >= 0.28 and colour.b / colour.r <= 0.58, "%s %s: about 2700 K: %s" % [who, light.name, colour])
		energies[who] = [pool.light_energy, glow.light_energy]
		# The figures' layers (the characters' and, §8яе.3, the Host's copies').
		var figures_layer := RoomLook.FIGURES_ONLY
		check(pool.light_cull_mask & figures_layer == 0 and pool.light_cull_mask & 1 != 0, "%s: the pool on the floor and the things" % who)
		check_eq(glow.light_cull_mask, figures_layer, "%s: the glow on the figures" % who)
		check(bulb.is_visible_in_tree() and bulb.global_position.distance_to(pool.global_position) < 0.15, "%s: the bulb seen by its light" % who)
		# The floor under it: in the omni's reach, or in the spot's reach and cone.
		var under := figure.global_position
		var lit := under.distance_to(pool.global_position)
		if pool is SpotLight3D:
			var spot := pool as SpotLight3D
			var off_axis := rad_to_deg((-spot.global_basis.z).angle_to(under - spot.global_position))
			check(lit < spot.spot_range and off_axis < spot.spot_angle, "%s: the floor under it in the spot: %.2f m, %.0f deg" % [who, lit, off_axis])
		else:
			check(lit < (pool as OmniLight3D).omni_range, "%s: the floor under it in reach: %.2f m" % [who, lit])
		check(under.distance_to(glow.global_position) < (glow as OmniLight3D).omni_range, "%s: in its glow" % who)
		for other in WHO:
			if other != who:
				check((figures[other] as AllyFigure).global_position.distance_to(lamp.global_position) > figure.global_position.distance_to(lamp.global_position), "%s's lamp: the %s not nearer to it" % [who, other])
		# On or over its thing.
		var thing := figure.lamp_surface()
		check(thing != null and String(thing.name) == figure.lamp_item, "%s: its lamp's thing %s" % [who, figure.lamp_item])
		if thing != null:
			var box := AABB()
			var first := true
			for node in thing.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				box = mesh.global_transform * mesh.get_aabb() if first else box.merge(mesh.global_transform * mesh.get_aabb())
				first = false
			var at := lamp.global_position
			check(at.x > box.position.x and at.x < box.end.x and at.z > box.position.z and at.z < box.end.z, "%s: over its %s: %s in %s" % [who, thing.name, at, box])
			if who == &"teacher":
				check(at.y > box.position.y + 0.85 and at.y < box.end.y, "the desk's own lamp: its bulb under the shade, %.2f m" % at.y)
			else:
				check(at.y > box.end.y + 0.5, "%s: hanging over it, %.2f m" % [who, at.y])
	# The knob: half as strong.
	Tuning.add_modifier(SOURCE, AllyFigure.AllyLamp.KEY, Tuning.Op.MUL, 0.5)
	for who in WHO:
		var lamp := (figures[who] as AllyFigure).lamp()
		if lamp != null and energies.has(who):
			check_near((lamp.get(&"pool") as Light3D).light_energy, float(energies[who][0]) * 0.5, "%s: light/ally_lamp 0.5 halves its pool" % who)
			check_near((lamp.get(&"glow") as Light3D).light_energy, float(energies[who][1]) * 0.5, "%s: and its glow" % who)
	return true
