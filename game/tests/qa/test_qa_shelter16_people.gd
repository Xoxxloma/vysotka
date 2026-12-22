## Acceptance, rules §8к: the people in the shelter - the three in warm light, no outline (6), the calm
## hero with no fight (7), no game HUD (8), the hero without outline (10); the room in test_qa_shelter16.
extends "res://tests/qa/qa_shelter.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const TITLE := "Убежище"
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
## The hero's clips in the shelter (README «Герой в убежище»).
const CALM_WALKS: Array[String] = ["walk_calm", "walk_unarmed", "walk_sad"]
## §8л.4-5: the three's screens (their marker): no drum and psychosis in a talk.
const PERK_SCREEN := "res://ui/perk_shop_screen.gd"
const SCREENS_8L := "§8л.5"
## §8к.10: the hero's shelter walk at least 1.75 m/s on a brisk Mixamo walk (no jog, no fight stance) at its own
## pace. The move's name is its file's (MIXAMO_FILES, the long strides walk_hurried_long and walk_hurried_long_quick
## too), its clip «mixamo/<move>». §8яд.6: the new shelter clip, Mixamo «Jog Forward» - jog_forward.
const BRISK_WALKS: Array[String] = ["walk_hurried", "walk_forward", "jog_forward"]
const SHELTER_SPEED_LEAST := 1.75
## §8яд.6: the clip at the shelter's speed x0.8-1.4 - its own natural pace (x0.52 slow motion and x1.72 fuss the
## bad ends).
const CLIP_PACE := Vector2(0.8, 1.4)
## The shelter clips with a flight (both feet off the floor a moment): their slide by the planted foot.
const FLIGHT_GAITS: Array[String] = ["jog"]
const RUN_PACE := Vector2(0.5, 1.0)
## The stance from idle_breathing.fbx is named «idle_calm».
const CALM_STANDS: Array[String] = ["idle_breathing", "idle_weight_shift", "idle_look_around", "idle_calm"]
## The planted foot's way against the body's while walking: above this the feet slide. Measured by the stiller foot
## (_slide): the calm walk 0.14 as it is, 0.40 at x1.43, 0.42 at x0.60; walk_hurried_long_quick at 1.75 0.13.
const SLIDE_MOST := 0.25
## The hero on open floor at about `at` (room space): where he stands.
func _put(at: Vector2) -> Vector3:
	var open: Vector2 = arena.nav.nearest_open(at)
	place_player(_world(open))
	await physics_frames(5)
	return player.global_position


## The outlines drawn on `figure` now: the ink laid over a mesh (material_overlay) or
## after its toon (next_pass), and the toon's own rim of ink: [where, what].
static func _outlines(figure: Node) -> Array:
	var out: Array = []
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		out.append_array(_mesh_outlines(node as MeshInstance3D))
	return out


static func _mesh_outlines(mesh: MeshInstance3D) -> Array:
	var out: Array = []
	if mesh.mesh != null and mesh.is_visible_in_tree():
		var overlay := mesh.material_overlay as ShaderMaterial
		if overlay != null and overlay.shader != null:
			var colour: Variant = COLORS.shader_value(overlay, &"ink_color")
			var width: Variant = COLORS.shader_value(overlay, &"ink_width")
			if not (colour is Color and (colour as Color).a <= 0.05) and not (width is float and float(width) <= 0.0):
				out.append([mesh.name, "overlay %s" % [colour]])
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			var toon := material as ShaderMaterial
			if material != null and material.next_pass != null:
				var ink := material.next_pass as ShaderMaterial
				if ink == null or ink.shader == ArtToon.INK_SHADER:
					out.append([mesh.name, "next_pass %s" % (COLORS.shader_value(ink, &"ink_color") if ink != null else material.next_pass)])
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				var rim: Variant = COLORS.shader_value(toon, &"ink_rim")
				if rim is float and float(rim) > 0.0:
					out.append([mesh.name, "ink_rim %.2f" % float(rim)])
	return out


## 6: no outline on any of the three - from afar, within reach, talking.
func test_the_three_without_an_outline() -> bool:
	await start_main(16103, IN)
	await physics_frames(10)
	var places := _places()
	check_eq(places.size(), 3, "control: the three")
	for who: StringName in places:
		var place: Node = places[who]
		var figure := TRIO.figure_of(place)
		await _put(_flat_local(figure.global_position) + Vector2(0.0, 5.0))
		var drawn := _outlines(figure)
		check(drawn.is_empty(), "§8к.6 no outline on the %s from afar: %s" % [who, drawn])
		place_player(TRIO.ask_place(place, &"talk_from"))
		await physics_frames(5)
		drawn = _outlines(figure)
		check(drawn.is_empty(), "§8к.6 no outline on the %s within reach: %s" % [who, drawn])
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") != null, "control: talking to the %s" % who)
		drawn = _outlines(figure)
		check(drawn.is_empty(), "§8к.6 no outline on the %s talking: %s" % [who, drawn])
		if director.call(&"talking_ally") != null:
			await press_key(KEY_ESCAPE)
			await physics_frames(10)
	await finish()
	return true


## The colour a light gives: its light_color, by its temperature where physical units
## are on.
static func _light_colour(light: Light3D) -> Color:
	var colour := light.light_color
	if bool(ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units", false)):
		colour *= light.get_correlated_color()
	return colour


## §8к.6: warm as a filament lamp (~2700 K: 2500-3500 K), not the signal's amber (1.0,
## 0.62, 0.2): red the strongest, green 0.60-0.80 of it, blue 0.28-0.58.
static func is_filament(colour: Color) -> bool:
	if colour.r <= 0.0 or colour.r < colour.g or colour.r < colour.b:
		return false
	var g := colour.g / colour.r
	var b := colour.b / colour.r
	return g >= 0.6 and g <= 0.8 and b >= 0.28 and b <= 0.58


## Whether `light` reaches the floor point `at`: an omni within 0.9 of its range, a spot
## within its range and cone.
static func _reaches(light: Light3D, at: Vector3) -> bool:
	var to := at - light.global_position
	if light is OmniLight3D:
		return to.length() <= (light as OmniLight3D).omni_range * 0.9
	if light is SpotLight3D:
		var spot := light as SpotLight3D
		return to.length() <= spot.spot_range and rad_to_deg((-light.global_basis.z).angle_to(to)) <= spot.spot_angle
	return false


## 6: each of the three in a warm light of his own: a lit filament-warm lamp reaching the
## floor under him, nearer him than the other two, a drawn lamp within 0.3 m of it, over
## his thing (the teacher's on his desk, the engineer's over his bench, the doctor's over
## the seats: within 0.6 m of its rect, higher than 0.8 m); with the hero by him the
## lamp in the frame.
func test_each_in_a_warm_light_of_his_own() -> bool:
	await start_main(16104, IN)
	await physics_frames(10)
	var places := _places()
	check_eq(places.size(), 3, "control: the three")
	var things := {&"teacher": "desk", &"engineer": "bench", &"doctor": "seat"}
	for who: StringName in places:
		var place: Node = places[who]
		var figure := TRIO.figure_of(place)
		var ground := Vector3(figure.global_position.x, arena.global_position.y + 0.02, figure.global_position.z)
		var own: Light3D = null
		var seen := PackedStringArray()
		for node in main.find_children("*", "Light3D", true, false):
			var light := node as Light3D
			if light.is_queued_for_deletion() or not light.is_visible_in_tree() or light.light_energy <= 0.0:
				continue
			if not is_filament(_light_colour(light)) or not _reaches(light, ground):
				continue
			seen.append("%s %s" % [light.name, _light_colour(light)])
			var mine := true
			for other: StringName in places:
				var body := TRIO.figure_of(places[other])
				if other != who and flat_distance(light.global_position, body.global_position) < flat_distance(light.global_position, figure.global_position):
					mine = false
			if mine and own == null:
				own = light
		check(own != null, "§8к.6 the %s in a warm light of his own (~2700 K reaching the floor under him; warm and reaching: %s)" % [who, seen])
		if own == null:
			continue
		# The lamp drawn there.
		var bulb := false
		for node in main.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh != null and mesh.is_visible_in_tree() and (mesh.global_transform * mesh.get_aabb()).grow(0.3).has_point(own.global_position):
				bulb = true
				break
		check(bulb, "§8к.6 the %s's lamp drawn at its light %s" % [who, own.name])
		var rect: Variant = _rect_of(arena.layout, things[who])
		var at := _flat_local(own.global_position)
		var height := own.global_position.y - arena.global_position.y
		check(rect is Rect2 and _off_rect(at, rect) <= 0.6 and height > 0.8, "§8к.6 the %s's lamp over his %s: %s at %.1f m high, the %s %s" % [who, things[who], at, height, things[who], rect])
		# In the frame with the hero by him.
		place_player(TRIO.ask_place(place, &"talk_from"))
		await _snap()
		var camera := tree.root.get_camera_3d()
		var framed: Variant = _in_game_frame(camera, own.global_position)
		check(framed is Vector2 and absf((framed as Vector2).x) <= 0.99 and absf((framed as Vector2).y) <= 0.99, "§8к.6 the %s's lamp seen in the game's frame with the hero by him: at %s of its half-width and half-height" % [who, framed])
	await finish()
	return true


# --- 7: the calm hero, no fight ----------------------------------------------------------------

func _look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The visible spots under the hero (Decals), teal lights on him and his teal marks on the
## floor (§8яд.5г: his ring and the aim's arrow - meshes of his, no skin, under 0.2 m).
func _hero_marks() -> PackedStringArray:
	var out := PackedStringArray()
	for node in player.find_children("*", "Decal", true, false):
		if (node as Decal).is_visible_in_tree():
			out.append("decal %s" % node.name)
	for node in player.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.skin != null or not mesh.is_visible_in_tree() or mesh.global_position.y - player.global_position.y > 0.2:
			continue
		if not _teal_on(mesh).is_empty():
			out.append("floor mark %s" % mesh.name)
	for node in player.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light.is_visible_in_tree() and light.light_energy > 0.0 and COLORS.signal_of(light.light_color) == COLORS.TEAL:
			out.append("teal light %s" % node.name)
	return out


## A straight run of open floor `length` m long for a move key: [start (world), action];
## empty when the room has none. Away from the three (0.9 m) and the door (2.5 m).
func _open_line(length: float) -> Array:
	var half: Vector2 = arena.layout.size * 0.5
	var bodies: Array[Vector3] = []
	for place: Node in _places().values():
		bodies.append(TRIO.figure_of(place).global_position)
	var door := _door()
	var best: Array = []
	var best_middle := INF
	for x in range(int(-half.x * 2.0), int(half.x * 2.0) + 1):
		for z in range(int(-half.y * 2.0), int(half.y * 2.0) + 1):
			var open: Vector2 = arena.nav.nearest_open(Vector2(x, z) * 0.5)
			var start := _world(open)
			for action: StringName in MOVES:
				var way: Vector3 = MOVES[action]
				if not arena.nav.is_walkable_line(start, start + way * length):
					continue
				var fits := true
				for k in ceili(length / 0.25) + 1:
					var world := start + way * (0.25 * k)
					for body in bodies:
						if flat_distance(world, body) < 0.9:
							fits = false
					if door != null and flat_distance(world, door.get_entry_point()) < 2.5:
						fits = false
					if not fits:
						break
				if fits and open.length() < best_middle:
					best_middle = open.length()
					best = [start, action]
	return best


## The drawn feet (bones ending LeftFoot, RightFoot) and the hero's place, one frame
## after the modifiers ran.
func _feet() -> Array:
	var skeleton: Skeleton3D = null
	for node in player.find_children("*", "Skeleton3D", true, false):
		skeleton = node
		break
	if skeleton == null:
		return []
	await skeleton.skeleton_updated
	var out := [player.global_position]
	for suffix in ["LeftFoot", "RightFoot"]:
		var index := -1
		for i in skeleton.get_bone_count():
			if skeleton.get_bone_name(i).ends_with(suffix):
				index = i
				break
		if index < 0:
			return []
		out.append(skeleton.global_transform * skeleton.get_bone_global_pose(index).origin)
	return out


## The planted foot's way against the body's over `frames` frames of steady walking: the
## stiller foot in the world each frame - a walk keeps one foot on the floor, the other
## swings faster than the body - moves this share of the body's way meanwhile (0: it
## stands as it should; 1: it slides with him). -1 without bones. Not «the lower foot»: in a brisk walk the planted
## heel lifts 3.5-4 cm at the end of its step while the landing foot, lower, still flies forward at 3-5 m/s; the
## lower foot read 0.60-0.70 on walk_hurried and the long strides, the stiller 0.10-0.16.
func _slide(frames: int) -> Array:
	var reads: Array = []
	for i in frames:
		var read: Array = await _feet()
		if read.is_empty():
			return [-1.0, -1.0]
		reads.append(read)
	var foot_way := 0.0
	var body_way := 0.0
	for i in range(1, reads.size()):
		var before: Array = reads[i - 1]
		var now: Array = reads[i]
		foot_way += minf(flat_distance(before[1], now[1]), flat_distance(before[2], now[2]))
		body_way += flat_distance(before[0], now[0])
	return [foot_way / body_way if body_way > 0.05 else -1.0, _planted_slide(reads)]


## §8яд.6: a run has its flight - both feet in the air flying with the body - so «the stiller foot» reads
## 0.48-0.65 though nothing slides. The way of each foot only while it is on the floor (within PLANTED_RISE of its
## own lowest point over the window) against the body's way over the same frames; -1 with none.
## 2 cm: the «Foot» bone is the ankle - a 4 cm band caught the foot's roll and the low swing at take-off and
## landing, and the window's phase decided (the jog 0.23-0.31 at 4 cm, 0.13-0.15 at 2 cm at every phase).
const PLANTED_RISE := 0.02


static func _planted_slide(reads: Array) -> float:
	var foot_way := 0.0
	var body_way := 0.0
	for foot in [1, 2]:
		var lowest := INF
		for read: Array in reads:
			lowest = minf(lowest, (read[foot] as Vector3).y)
		for i in range(1, reads.size()):
			var before: Array = reads[i - 1]
			var now: Array = reads[i]
			if (before[foot] as Vector3).y <= lowest + PLANTED_RISE and (now[foot] as Vector3).y <= lowest + PLANTED_RISE:
				foot_way += flat_distance(before[foot], now[foot])
				body_way += flat_distance(before[0], now[0])
	return foot_way / body_way if body_way > 0.05 else -1.0


## How the hero walks along an open line: [speed m/s, the clip walking, the clip standing
## after, the slide (or -1 when `slide_frames` is 0), the pace the walking clip plays at
## (its player's speed_scale: 1 its own)].
func _walk(seconds_to_speed: float, slide_frames: int, length: float) -> Array:
	var line := _open_line(length)
	if line.is_empty():
		return []
	place_player(line[0])
	await game_seconds(0.5)
	var look := _look()
	hold(line[1])
	await game_seconds(0.3)
	var from := player.global_position
	var at := clock.now
	await game_seconds(seconds_to_speed)
	var speed := flat_distance(player.global_position, from) / maxf(clock.now - at, 0.001)
	var walking := look.current_animation() if look != null else ""
	var pace := look.animation_player.speed_scale if look != null and look.animation_player != null else -1.0
	var slide := [-1.0, -1.0]
	if slide_frames > 0:
		slide = await _slide(slide_frames)
	release(line[1])
	await game_seconds(1.0)
	var standing := look.current_animation() if look != null else ""
	return [speed, walking, standing, slide[0], pace, slide[1]]


static func _one_of(clip: String, names: Array[String]) -> bool:
	for name in names:
		if clip.contains(name):
			return true
	return false


## 7: in the shelter the hero walks at hero/shelter_speed (within 5 %) on a calm walk and stands in a calm stance,
## the planted foot not sliding (under SLIDE_MOST of the body's way), no spot or teal light on him; in room 1 the
## fight's speed (player/speed), other clips, his mark underfoot again (§8яд.5г: his ring and the aim's arrow; no
## teal mark on the floor in the shelter). §8к.10: hero/shelter_speed 1.75 or more, on a brisk Mixamo walk
## (BRISK_WALKS) played near its own pace (CLIP_PACE: no calm walk played twice as fast); its feet as above.
func test_the_hero_calm_in_the_shelter() -> bool:
	await start_main(16105, IN)
	await physics_frames(10)
	check(_look() != null and _look().has_model(), "control: the hero's model")
	var calm_speed := Tuning.f(&"hero/shelter_speed", -1.0)
	check(calm_speed > 0.5 and calm_speed < Tuning.f(&"player/speed", 7.0), "§8к.7 hero/shelter_speed a walk's, slower than the fight's: %.2f" % calm_speed)
	check(calm_speed >= SHELTER_SPEED_LEAST - 0.001, "§8к.10 hero/shelter_speed at least %.2f: %.2f" % [SHELTER_SPEED_LEAST, calm_speed])
	var walks: Array[String] = BRISK_WALKS
	# §8яд.6: a true walk at x1.7 of its pace looks fussy - over HeroLook.CALM_WALK_MAX_RATE the shelter plays the
	# jog or the fight's run slowed to the knob: its clip the look's run_animation, x0.5-1.0.
	var run_clip := ""
	if _look() != null and _look().get(&"run_animation") != null:
		run_clip = String(_look().get(&"run_animation"))
		walks = walks.duplicate()
		walks.append(run_clip)
	var shelter := await _walk(0.6, 60, maxf(calm_speed, 1.0) * 2.0 + 0.6)
	check(not shelter.is_empty(), "control: a straight way of open floor in the shelter")
	if not shelter.is_empty():
		check_near(shelter[0], calm_speed, "§8к.7 the walk at hero/shelter_speed", calm_speed * 0.05)
		check(_one_of(shelter[1], walks), "§8к.7, §8к.10, §8яд.6 his shelter walk (%s): %s" % [walks, shelter[1]])
		if run_clip != "" and String(shelter[1]).contains(run_clip):
			check(shelter[4] >= RUN_PACE.x and shelter[4] <= RUN_PACE.y, "§8яд.6 the run slowed to the shelter's speed (x%.1f-%.1f): played x%.2f" % [RUN_PACE.x, RUN_PACE.y, shelter[4]])
		else:
			check(shelter[4] >= CLIP_PACE.x and shelter[4] <= CLIP_PACE.y, "§8яд.6 the shelter clip near its own pace (x%.2f-%.2f): played x%.2f" % [CLIP_PACE.x, CLIP_PACE.y, shelter[4]])
		check(_one_of(shelter[2], CALM_STANDS), "§8к.7 a calm stance (%s): %s" % [CALM_STANDS, shelter[2]])
		# A walk: the stiller foot; a gait with a flight - the slowed run (8ya-d.6), the jog (the stiller foot reads
		# high in its flight) - each foot only while on the floor.
		var running := (run_clip != "" and String(shelter[1]).contains(run_clip)) or _one_of(shelter[1], FLIGHT_GAITS)
		var slid: float = shelter[5] if running else shelter[3]
		# The measures said each run (alone or in a long set: the window's phase must not decide).
		print("NOTE §8яд.6 the shelter clip %s x%.3f at %.2f m/s: stiller %.3f, planted %.3f (band %.2f m)" % [shelter[1], float(shelter[4]), float(shelter[0]), float(shelter[3]), float(shelter[5]), PLANTED_RISE])
		check(slid >= 0.0 and slid <= SLIDE_MOST, "§8к.7 the feet not sliding: the planted foot goes %.2f of the body's way (%s)" % [slid, "on the floor only" if running else "the stiller foot"])
	check(_hero_marks().is_empty(), "§8к.7 no teal spot under the hero in the shelter: %s" % _hero_marks())
	check(await _out_by_door(), "control: up into room 1")
	await physics_frames(10)
	var fight := await _walk(0.25, 0, Tuning.f(&"player/speed", 7.0) * 0.8 + 0.5)
	check(not fight.is_empty(), "control: a straight way of open floor in room 1")
	if not fight.is_empty() and not shelter.is_empty():
		check_near(fight[0], Tuning.f(&"player/speed", 7.0), "§8к.7 in room 1 the fight's speed", Tuning.f(&"player/speed", 7.0) * 0.05)
		# §8яд.6: the shelter may run the fight's run slowed - then the fight's is the same clip faster.
		var same_run := run_clip != "" and String(shelter[1]).contains(run_clip)
		check((fight[1] != shelter[1] or (same_run and float(fight[4]) > float(shelter[4]) + 0.1)) and not _one_of(fight[1], CALM_WALKS) and not _one_of(fight[1], BRISK_WALKS), "§8к.7 in room 1 the fight's moving clip: %s x%.2f (the shelter's %s x%.2f)" % [fight[1], float(fight[4]), shelter[1], float(shelter[4])])
		check(fight[2] != shelter[2] and not _one_of(fight[2], CALM_STANDS), "§8к.7 in room 1 the fight's stance: %s (the shelter's %s)" % [fight[2], shelter[2]])
	# §8яд.5г: his ring with its arrow.
	var marks := _hero_marks()
	check(marks.has("floor mark " + HeroLook.RING_NAME), "§8яд.5г in room 1 his ring underfoot again: %s" % [marks])
	check(marks.has("floor mark FloorArrow"), "§8яд.5г in room 1 his aim's arrow at the ring: %s" % [marks])
	check(not Array(marks).any(func(mark: String) -> bool: return mark.begins_with("decal")), "§8яд.5г in room 1 no soft spot under him: %s" % [marks])
	await finish()
	return true


## §8к.7: in the shelter the punch, the strong strike (the grab's button), the dash and the drum's keys (F, Q, R) do
## nothing - no swing, no windup, no dash, no drum's signal, the hero where he stood; walking works
## (test_the_hero_calm_in_the_shelter). Control: in room 1 the punch swings and the dash dashes.
func test_no_fight_in_the_shelter() -> bool:
	await start_main(16106, IN)
	await physics_frames(10)
	var events: Array[String] = []
	var on_shot := func(result: Dictionary) -> void: events.append("shot %s" % result.get("outcome", &""))
	Events.drum_fired.connect(on_shot)
	var fists := player.get_node_or_null(^"WeaponMount/Fists") as Fists
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	check(fists != null, "control: the fists")
	if fists != null:
		fists.swing_started.connect(func() -> void: events.append("swing"))
	if strike != null:
		strike.windup_started.connect(func() -> void: events.append("windup"))
		strike.struck.connect(func(_h: int, _k: int) -> void: events.append("struck"))
	var drum: DrumController = main.get(&"drum")
	if drum != null:
		drum.skip_locked.connect(func(_s: float) -> void: events.append("skip"))
		drum.started.connect(func() -> void: events.append("drum started"))
	var spot := _open_spot(1.5, 2.5)
	check(spot != Vector3.INF, "control: open floor in the shelter")
	if spot != Vector3.INF:
		place_player(spot)
	await game_seconds(0.5)
	var at := player.global_position
	var charges := player.get_dash_charges()
	var dashed := false
	for action: StringName in [&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin"]:
		if action == &"grab":
			hold(action)
			await game_seconds(0.8)
			release(action)
		else:
			await tap(action)
		for i in 20:
			dashed = dashed or player.is_dashing()
			await physics_frames(1)
	await game_seconds(0.5)
	check(events.is_empty(), "R-84 no fight in the shelter: %s" % [events])
	check(not dashed and player.get_dash_charges() == charges, "R-84 no dash in the shelter: dashed %s, charges %d -> %d" % [dashed, charges, player.get_dash_charges()])
	check(flat_distance(player.global_position, at) < 0.3, "R-84 the hero where he stood: %.2f m off" % flat_distance(player.global_position, at))
	# Control: room 1.
	check(await _out_by_door(), "control: up into room 1")
	await game_seconds(1.0)
	events.clear()
	var line := _open_line(5.0)
	if not line.is_empty():
		place_player(line[0])
	await game_seconds(0.5)
	await tap(&"punch")
	await game_seconds(0.5)
	check(events.has("swing"), "control (R-84): in room 1 the punch swings: %s" % [events])
	dashed = false
	at = player.global_position
	await tap(&"dash")
	for i in 30:
		dashed = dashed or player.is_dashing()
		await physics_frames(1)
	check(dashed, "control (R-84): in room 1 the dash dashes (%.1f m)" % flat_distance(player.global_position, at))
	Events.drum_fired.disconnect(on_shot)
	await finish()
	return true


# --- 8: no game HUD --------------------------------------------------------------------------

func _hud() -> GameHud:
	for node in main.find_children("*", "", true, false):
		if node is GameHud:
			return node
	return null


## Whether `item` is drawn: visible up its tree (and its canvas layer), not faded out.
static func _shown(item: CanvasItem) -> bool:
	if item == null or not item.is_inside_tree() or not item.is_visible_in_tree():
		return false
	var alpha := item.self_modulate.a
	var node: Node = item
	while node != null:
		if node is CanvasItem:
			alpha *= (node as CanvasItem).modulate.a
		if node is CanvasLayer and not (node as CanvasLayer).visible:
			return false
		node = node.get_parent()
	return alpha > 0.05


## What of the game's HUD shows now: health, dash, drum, psychosis, controls.
func _hud_parts() -> Dictionary:
	var hud := _hud()
	if hud == null:
		return {}
	return {
		"health": _shown(hud.get_health_bar()),
		"dash": _shown(hud.find_child("Dash", true, false) as CanvasItem),
		"drum": _shown(hud.drum_widget),
		"psychosis": _shown(hud.psychosis_bar),
		"controls": _shown(hud.find_child("ControlsHint", true, false) as CanvasItem),
	}


## The texts of the visible Labels (2D) holding `text`.
func _screen_texts(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for node in main.find_children("*", "Label", true, false):
		var label := node as Label
		if _shown(label) and label.text.contains(text):
			out.append(label.text)
	return out


## 8: in the shelter none of the HUD (health, dash, drum, psychosis, controls), its line
## «Убежище» and no «Ярус»; by an ally the same; talking to the engineer or the doctor the
## drum and the psychosis scale show, the rest not, after the talk all hidden; talking to
## the teacher nothing; room 1 - all of it, its line «Ярус 1 · комната 1». §8л.4-5: the talk's line
## «E — улучшения · лом N» in place of the one-run buys - no drum and no psychosis in any talk.
func test_no_game_hud_in_the_shelter() -> bool:
	var screens := FileAccess.file_exists(PERK_SCREEN) and FileAccess.get_file_as_string(PERK_SCREEN).contains(SCREENS_8L)
	await start_main(16107, IN)
	await physics_frames(10)
	check(_hud() != null, "control: the game's HUD")
	var none := {"health": false, "dash": false, "drum": false, "psychosis": false, "controls": false}
	check_eq(_hud_parts(), none, "§8к.8 no game HUD in the shelter")
	check(not _screen_texts(TITLE).is_empty(), "§8к.8 the room's line «Убежище»")
	check(_screen_texts("Ярус").is_empty(), "§8к.8 no «Ярус» in the shelter: %s" % _screen_texts("Ярус"))
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		place_player(TRIO.ask_place(place, &"talk_from"))
		await physics_frames(5)
		check_eq(_hud_parts(), none, "§8к.8 no game HUD by the %s" % who)
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") != null, "control: talking to the %s" % who)
		var talking := none.duplicate()
		if who != &"teacher" and not screens:
			talking["drum"] = true
			talking["psychosis"] = true
		var shown := "nothing (§8л.5)" if screens else ("the drum and the psychosis scale" if who != &"teacher" else "nothing")
		check_eq(_hud_parts(), talking, "§8к.8 talking to the %s: %s" % [who, shown])
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
		check(director.call(&"talking_ally") == null, "control: the talk to the %s over" % who)
		check_eq(_hud_parts(), none, "§8к.8 after the talk to the %s hidden again" % who)
	check(await _out_by_door(), "control: up into room 1")
	await physics_frames(10)
	check_eq(_hud_parts(), {"health": true, "dash": true, "drum": true, "psychosis": true, "controls": true}, "§8к.8 room 1: the HUD as before")
	check(not _screen_texts("Ярус 1 · комната 1").is_empty(), "§8к.8 room 1's line: %s" % _screen_texts("Ярус"))
	check(_screen_texts(TITLE).is_empty(), "§8к.8 no «Убежище» in room 1")
	await finish()
	return true


# --- 10: the hero without his outline; the teacher's bookcase ------------------------------

## The hero's body: his visible meshes on his skeleton (his model's skin and the copies
## drawn over it) - not his drum, his marks or his aim.
func _body_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in player.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.skin != null and mesh.is_visible_in_tree():
			out.append(mesh)
	return out


## The teal a mesh draws: a colour of its materials (override, overlay, surfaces and their
## next passes) - a shader's colour, a material's albedo or glow - of the hero's signal.
## His lenses' teal is his texture's, read by the toon: no colour of a material.
static func _teal_on(mesh: MeshInstance3D) -> PackedStringArray:
	var out := PackedStringArray()
	var materials: Array[Material] = [mesh.material_override, mesh.material_overlay]
	for surface in mesh.mesh.get_surface_count():
		materials.append(mesh.get_active_material(surface))
	for first: Material in materials:
		var material: Material = first
		var depth := 0
		while material != null and depth < 4:
			var shader := material as ShaderMaterial
			if shader != null and shader.shader != null:
				for uniform: Dictionary in shader.shader.get_shader_uniform_list():
					if int(uniform["type"]) != TYPE_COLOR:
						continue
					var value: Variant = COLORS.shader_value(shader, StringName(uniform["name"]))
					if value is Color and COLORS.signal_of(value) == COLORS.TEAL:
						out.append("%s %s" % [uniform["name"], value])
			var base := material as BaseMaterial3D
			if base != null:
				if COLORS.signal_of(base.albedo_color) == COLORS.TEAL:
					out.append("albedo %s" % base.albedo_color)
				if base.emission_enabled and COLORS.signal_of(base.emission) == COLORS.TEAL:
					out.append("emission %s" % base.emission)
			material = material.next_pass
			depth += 1
	return out


## The hero's outline now: the teal and the ink on his body - [mesh, what].
func _hero_outline() -> Array:
	var out: Array = []
	for mesh in _body_meshes():
		for teal in _teal_on(mesh):
			out.append([mesh.name, "teal " + teal])
		out.append_array(_mesh_outlines(mesh))
	return out


static func _drawn_as(outline: Array, head: String) -> bool:
	for entry: Array in outline:
		if String(entry[1]).begins_with(head):
			return true
	return false


## The figures' toon materials on `meshes` (visible ones).
static func _toons(meshes: Array) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				out.append(toon)
	return out


static func _keys(toons: Array[ShaderMaterial]) -> Array[float]:
	var out: Array[float] = []
	for toon in toons:
		var key: Variant = COLORS.shader_value(toon, &"key_energy")
		out.append(float(key) if key is float else -1.0)
	return out


## 10: in the shelter no outline on the hero - no teal on his body, no ink line round it or on its edges (§8к.6, as
## the allies) - standing, walking, by each of the three and talking, by the door; his figure's key not darker than
## theirs (the same light/figure_key, live from F1); in room 1 his teal silhouette and (§8яд.5г) a thin teal line
## along his silhouette only, no ink.
func test_the_hero_without_his_outline_in_the_shelter() -> bool:
	await start_main(16109, IN)
	await physics_frames(10)
	check(_in_basement(), "control: the run opens in the shelter")
	check(_look() != null and _look().has_model() and not _body_meshes().is_empty(), "control: the hero's model")
	check(_hero_outline().is_empty(), "§8к.10 no outline on the hero in the shelter: %s" % [_hero_outline()])
	# Walking.
	var line := _open_line(2.0)
	check(not line.is_empty(), "control: a straight way of open floor")
	if not line.is_empty():
		place_player(line[0])
		await physics_frames(3)
		hold(line[1])
		await game_seconds(0.6)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero walking: %s" % [_hero_outline()])
		release(line[1])
		await physics_frames(5)
	# By the three and talking.
	var places := _places()
	check_eq(places.size(), 3, "control: the three")
	for who: StringName in places:
		var place: Node = places[who]
		place_player(TRIO.ask_place(place, &"talk_from"))
		await physics_frames(5)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero by the %s: %s" % [who, _hero_outline()])
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") != null, "control: talking to the %s" % who)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero talking to the %s: %s" % [who, _hero_outline()])
		if director.call(&"talking_ally") != null:
			await press_key(KEY_ESCAPE)
			await physics_frames(10)
	# His key as theirs, and live.
	var mine := _keys(_toons(_body_meshes()))
	check(not mine.is_empty(), "control: the hero's toon")
	for who: StringName in places:
		var theirs := _keys(_toons(TRIO.figure_of(places[who]).find_children("*", "MeshInstance3D", true, false)))
		check(not theirs.is_empty() and not mine.is_empty() and mine.min() >= theirs.max() - 0.001, "§8к.10 the hero's key not darker than the %s's: his %s, theirs %s" % [who, mine, theirs])
	edit_base(ArtToon.KEY_ENERGY_KEY, 0.8)
	await physics_frames(2)
	mine = _keys(_toons(_body_meshes()))
	check(not mine.is_empty() and mine.all(func(k: float) -> bool: return is_equal_approx(k, 0.8)), "§8к.10 the hero's key in the shelter follows light/figure_key 0.8: %s" % [mine])
	# By the door.
	var door := _door()
	if door != null:
		var inward := Vector3(door.global_basis.z.x, 0.0, door.global_basis.z.z).normalized()
		place_player(door.get_entry_point() + inward * 1.4)
		await physics_frames(5)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero by the door: %s" % [_hero_outline()])
	# Room 1: as before.
	check(await _out_by_door(), "control: up into room 1")
	await physics_frames(10)
	var back := _hero_outline()
	check(_drawn_as(back, "teal"), "§8к.10 room 1: his teal silhouette as before: %s" % [back])
	# §8яд.5г: a thin teal line along his silhouette only - no ink line round him, no ink on his inner edges.
	check(_drawn_as(back, "teal line_color"), "§8яд.5г room 1: his teal line along the silhouette: %s" % [back])
	check(not _drawn_as(back, "next_pass") and not _drawn_as(back, "ink_rim"), "§8яд.5г room 1: no ink on him: %s" % [back])
	await finish()
	return true
