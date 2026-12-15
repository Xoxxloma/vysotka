## Task 58, the psychosis ladder's look (rules §8яу.36-47; the critic's study,
## answers 3 and 5). The game's ladder is a node in the group psychosis_ladder
## (step() 0..4, step_changed(step, previous), swap_started(room)); a false zone a
## Node3D in lie_zones with its radius (or outline) and life. Here a double of
## that contract stands in for the ladder.
## - §8яу.44: four marks on the psychosis arc at the step knobs (20/40/60/80),
##   the passed ones lit; no mark at 70 any more; «Порог» moves all four; with no
##   ladder (`psychosis/ladder` 0) the arc as before task 58.
## - §8яу.40: a false zone's contour - the glitch's static between white lines
##   outside its red rim, a dark backing under it; still dashes with the screen's
##   glitches off. Static on the screen's edges on 80+ (the author: «там просто
##   нужны помехи»), `ladder/vignette` 0.06 of the width (task 60.6: was 0.12, the
##   author: «слишком много экрана ест»), drawn before the enemies' red outlines and
##   zones; a still white frame with the glitches off. Task 60.6: now and then a
##   short thin streak of the static right across the screen («иногда
##   горизонтальных прострелов»), oftener from 80 to 100, never with the glitches off.
## - §8яу.39: «Подмена» on swap_started - the posters and the boards changed, the
##   walls' hue shifted, the lamps blinking (dimmed by half and steady with the
##   flicker off); nothing that collides moves; all back below 60.
extends TestCase

const LIE_LOOK := preload("res://art/lie_look.gd")
const EDGE_NOISE := preload("res://ui/edge_noise.gd")
const SWAP_LOOK := preload("res://art/swap_look.gd")
const STATIC := preload("res://art/static_look.gd")
const SOURCE := &"test_ladder_look58"
const BUILD := preload("res://ui/pause_build_screen.gd")
## The rules' thresholds (§8яу.36).
const STEPS: Dictionary[StringName, float] = {
	&"psychosis/step_noise": 20.0, &"psychosis/step_double": 40.0,
	&"psychosis/step_swap": 60.0, &"psychosis/step_lie": 80.0,
}


## The ladder's contract (psychosis_ladder.gd, game-developer): its step by the
## psychosis given, its thresholds the knobs.
class LadderDouble:
	extends Node

	signal step_changed(step: int, previous: int)
	signal swap_started(room: Node)

	var psychosis: float = 0.0
	var _step: int = 0

	func _init() -> void:
		add_to_group(&"psychosis_ladder")

	func step() -> int:
		var at := 0
		for key: StringName in STEPS:
			if psychosis >= Tuning.f(key, STEPS[key]):
				at += 1
		return at

	func set_psychosis(value: float) -> void:
		psychosis = value
		var now := step()
		if now != _step:
			var was := _step
			_step = now
			step_changed.emit(now, was)


## The ladder on (TestCase's default is off: psychosis as before task 58).
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 1.0}


## The runner's window before a check on a 1600 x 900 screen.
var _root_size := Vector2i.ZERO


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	STATIC.set_power(0.0)
	if _root_size != Vector2i.ZERO:
		tree.root.size = _root_size
		_root_size = Vector2i.ZERO
	super.cleanup()


func _ladder(psychosis: float = 0.0) -> LadderDouble:
	var ladder := LadderDouble.new()
	add_node(ladder)
	ladder.set_psychosis(psychosis)
	return ladder


func test_the_arc_shows_four_steps_and_lights_the_passed() -> bool:
	var arc := PsychosisArc.new()
	add_node(arc)
	await frames(2)
	check(arc.ladder_marks().is_empty(), "no ladder: the arc's marks as before task 58")
	var ladder := _ladder(0.0)
	await seconds(PsychosisBar.LADDER_LOOK_SEC + 0.1)
	check_eq(Array(arc.ladder_marks()), [20.0, 40.0, 60.0, 80.0], "§8яу.36: four marks, at 20 / 40 / 60 / 80 (no 70)")
	for case: Array in [[0.0, 0], [25.0, 1], [45.0, 2], [65.0, 3], [85.0, 4]]:
		ladder.set_psychosis(case[0])
		await frames(1)
		var lit: Array[bool] = []
		for i in 4:
			lit.append(arc.step_lit(i))
		for i in 4:
			check_eq(lit[i], i < int(case[1]), "psychosis %.0f: mark %d lit only once passed" % [case[0], i + 1])
	# «Порог» moves all four.
	for key: StringName in STEPS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.ADD, 5.0)
	check_eq(Array(arc.ladder_marks()), [25.0, 45.0, 65.0, 85.0], "«Порог» +5: all four marks moved")
	Tuning.remove_modifiers(SOURCE)
	# `psychosis/ladder` 0: as before task 58.
	Tuning.f(PsychosisBar.LADDER_KEY, 1.0)
	Tuning.add_modifier(SOURCE, PsychosisBar.LADDER_KEY, Tuning.Op.SET, 0.0)
	check(arc.ladder_marks().is_empty(), "`psychosis/ladder` 0: no step marks, the old ones")
	check_eq(arc.ladder_step(), 0, "`psychosis/ladder` 0: no step shown")
	check(arc.step_lit(0) == false, "`psychosis/ladder` 0: nothing lit")
	return true


func test_the_lit_mark_is_the_static_white_the_dim_one_grey() -> bool:
	check_eq(HudDial.COLOR_PSY_MARK, Palette.GLITCH, "a passed mark: the static's white")
	check(PsychosisArc.STEP_DIM.s < 0.2 and PsychosisArc.STEP_DIM.v < 0.6, "a mark ahead: a dim grey, no colour: %s" % PsychosisArc.STEP_DIM)
	check_eq(Color(PsychosisArc.STEP_HALO, 1.0), Palette.GLITCH, "its halo the static's white")
	return true


func test_a_false_zone_gets_the_static_contour_outside_its_red() -> bool:
	var look: Node = LIE_LOOK.new()
	add_node(look)
	var zone := RadiusZone.new()
	zone.radius = 1.5
	zone.add_to_group(LIE_LOOK.GROUP)
	add_node(zone)
	zone.global_position = Vector3(2.0, 0.0, -1.0)
	await frames(2)
	var contour := zone.get_node_or_null(LIE_LOOK.CONTOUR_NAME) as MeshInstance3D
	check(contour != null, "§8яу.40: the false zone has its contour")
	if contour == null:
		return true
	check(contour.material_override == LIE_LOOK.material(), "one shared material")
	var nearest := INF
	var farthest := 0.0
	for vertex in contour.mesh.get_faces():
		var off := Vector2(vertex.x - 2.0, vertex.z + 1.0).length()
		nearest = minf(nearest, off)
		farthest = maxf(farthest, off)
	check(nearest >= 1.5 - Telegraph.RING_WIDTH * 0.5, "the band off the red rim's inside: %.2f" % nearest)
	check(farthest <= 1.5 + 0.4 and farthest >= 1.5 + 0.2, "it lies round the zone's edge, outside: %.2f" % farthest)
	check(LIE_LOOK.STRIPE_IN >= 0.0, "its static outside the zone's edge (the red rim lies inside it)")
	check(LIE_LOOK.BACK_OUT > LIE_LOOK.STRIPE_OUT and LIE_LOOK.BACK_IN < LIE_LOOK.STRIPE_IN, "the dark backing wider than the static on both sides")
	var shared := LIE_LOOK.material()
	check_eq(Color(shared.get_shader_parameter(&"white")), STATIC.WHITE, "its white the static's")
	check_eq(Color(shared.get_shader_parameter(&"black")), STATIC.BLACK, "its black the static's")
	check(float(shared.get_shader_parameter(&"backing")) >= 0.6, "§8яу.40: a dark backing under it for the light tiles")
	check(shared.render_priority > Telegraph.shared_material().render_priority, "drawn over the zone's red")
	check_near(float(shared.get_shader_parameter(&"still")), 0.0, "the screen's glitches on: it runs")
	Tuning.add_modifier(SOURCE, LIE_LOOK.GLITCH_KEY, Tuning.Op.SET, 0.0)
	await frames(1)
	check_near(float(shared.get_shader_parameter(&"still")), 1.0, "§8яу.40: the glitches off - still dashes")
	return true


func test_a_false_zone_of_a_shape_and_one_without_yet() -> bool:
	var look: Node = LIE_LOOK.new()
	add_node(look)
	var zone := OutlineZone.new()
	zone.add_to_group(LIE_LOOK.GROUP)
	add_node(zone)
	await frames(2)
	check(zone.get_node_or_null(LIE_LOOK.CONTOUR_NAME) == null, "no shape yet: no contour yet")
	zone.outline = PackedVector3Array([Vector3(-1, 0, -0.5), Vector3(1, 0, -0.5), Vector3(1, 0, 0.5), Vector3(-1, 0, 0.5)])
	await frames(1)
	var contour := zone.get_node_or_null(LIE_LOOK.CONTOUR_NAME) as MeshInstance3D
	check(contour != null, "its outline given: its contour round it")
	if contour != null:
		var box := contour.mesh.get_aabb()
		check(box.position.x < -1.0 and box.end.x > 1.0 and box.position.z < -0.5 and box.end.z > 0.5, "round the outline, outward: %s" % box)
	zone.life = 0.1
	await frames(1)
	check(contour != null and float(contour.get_instance_shader_parameter(&"fade")) < 0.5, "fading over its last life")
	return true


class RadiusZone:
	extends Node3D
	var radius: float = 0.0
	var life: float = 3.0


class OutlineZone:
	extends Node3D
	var outline: PackedVector3Array = PackedVector3Array()
	var life: float = 3.0


func test_the_edges_take_static_on_80_and_go_on_less() -> bool:
	var edges := EDGE_NOISE.new() as MeshInstance3D
	add_node(edges)
	var ladder := _ladder(65.0)
	await seconds(EDGE_NOISE.LOOK_SEC + EDGE_NOISE.FADE_SEC + 0.2)
	check(not edges.call(&"is_on"), "60+: the edges as they are")
	ladder.set_psychosis(85.0)
	await seconds(EDGE_NOISE.FADE_SEC + 0.2)
	check(edges.call(&"is_on") and is_equal_approx(float(edges.get(&"strength")), 1.0), "§8яу.40: 80+ - static on the edges")
	check_near(EDGE_NOISE.width(), 0.06, "task 60.6: `ladder/vignette` 0.06 of the screen's width (half the 0.12 of task 58)")
	var material := edges.material_override as ShaderMaterial
	check_near(float(material.get_shader_parameter(&"width")), 0.06, "the band drawn that wide")
	check_eq(Color(material.get_shader_parameter(&"white")), STATIC.WHITE, "task 57's static: its white")
	check_eq(Color(material.get_shader_parameter(&"black")), STATIC.BLACK, "and its black")
	check_near(float(material.get_shader_parameter(&"power")), STATIC.power(), "its grain the psychosis' power")
	check(float(material.get_shader_parameter(&"edge_cover")) >= 0.8, "dense at the edge: seen on light tiles and dark floors")
	check_near(float(material.get_shader_parameter(&"still")), 0.0, "the screen's glitches on: it runs")
	check(material.render_priority < EnemyLine.LINE_PRIORITY and material.render_priority < Telegraph.shared_material().render_priority,
			"the enemies' red outlines and zones drawn over it")
	Tuning.add_modifier(SOURCE, EDGE_NOISE.GLITCH_KEY, Tuning.Op.SET, 0.0)
	await frames(2)
	check_near(float(material.get_shader_parameter(&"still")), 1.0, "§8н.15б: the glitches off - the still frame")
	check_near(float(material.get_shader_parameter(&"frame_px")), float(PsychosisLoop.FRAME_WIDTH), "the breakdown's frame width")
	Tuning.remove_modifiers(SOURCE)
	ladder.set_psychosis(70.0)
	await seconds(EDGE_NOISE.FADE_SEC + 0.2)
	check(not edges.call(&"is_on"), "below 80 again: the edges clear")
	return true


## Task 60.6: the streaks' pace - rare at the step's threshold, oftener to 100,
## each short (it never hides the hero long).
func test_the_streaks_are_rare_short_and_oftener_to_100() -> bool:
	check_near(EDGE_NOISE.streak_every(80.0), 6.0, "`ladder/streak_every` 6 s at 80")
	check_near(EDGE_NOISE.streak_every(100.0), 2.5, "`ladder/streak_every_100` 2.5 s at 100")
	check_near(EDGE_NOISE.streak_every(90.0), 4.25, "straight between: 4.25 s at 90")
	check_near(EDGE_NOISE.streak_every(85.0, 85.0), 6.0, "«Порог» moved the step: its own threshold the slow end")
	check(EDGE_NOISE.streak_every(100.0) * (1.0 - EDGE_NOISE.STREAK_SPREAD) >= 1.4, "not every second in a fight: at 100 at least 1.4 s apart")
	check(EDGE_NOISE.tuned(&"ladder/streak_sec") <= 0.25, "short: %.2f s" % EDGE_NOISE.tuned(&"ladder/streak_sec"))
	check(EDGE_NOISE.STREAK_PX_MAX <= 20.0, "thin: at most %.0f px of 900" % EDGE_NOISE.STREAK_PX_MAX)
	return true


func test_streaks_come_on_80_and_never_below_or_still() -> bool:
	# Quick waits for the test: a streak every 0.4 s, 0.12 s each.
	Tuning.add_modifier(SOURCE, &"ladder/streak_every", Tuning.Op.SET, 0.4)
	Tuning.add_modifier(SOURCE, &"ladder/streak_every_100", Tuning.Op.SET, 0.4)
	Tuning.add_modifier(SOURCE, &"ladder/streak_sec", Tuning.Op.SET, 0.12)
	var edges := EDGE_NOISE.new() as MeshInstance3D
	var psychosis := [65.0]
	edges.set(&"psychosis_of", func() -> float: return float(psychosis[0]))
	add_node(edges)
	var ladder := _ladder(65.0)
	await seconds(EDGE_NOISE.LOOK_SEC + 2.0)
	check_eq(int(edges.get(&"streaks")), 0, "60+: no streaks")
	ladder.set_psychosis(85.0)
	psychosis[0] = 85.0
	# Its frames: how long each streak stands, its band.
	var shown := 0
	var longest := 0.0
	var run := 0.0
	var bands_ok := true
	# The game's time (the runner's frames may run faster than the clock).
	var passed := 0.0
	while passed < 3.0 + EDGE_NOISE.FADE_SEC:
		await frames(1)
		var step := edges.get_process_delta_time()
		passed += step
		if bool(edges.call(&"is_streaking")):
			shown += 1
			run += step
			longest = maxf(longest, run)
			var band: Vector2 = edges.call(&"streak_band")
			bands_ok = bands_ok and band.y >= EDGE_NOISE.STREAK_PX_MIN - 0.01 and band.y <= EDGE_NOISE.STREAK_PX_MAX + 0.01 and band.x - band.y * 0.5 >= 0.0 and band.x + band.y * 0.5 <= 900.0
			var drawn: Vector4 = edges.get_instance_shader_parameter(&"streak")
			bands_ok = bands_ok and drawn.z > 0.0 and is_equal_approx(drawn.x, band.x)
		else:
			run = 0.0
	var count := int(edges.get(&"streaks"))
	check(count >= 3, "§8яу.40 with task 60.6: 80+ - streaks come (%d in 3 s at a 0.4 s pace)" % count)
	check(shown > 0, "a streak shows")
	check(longest <= 0.12 + 0.1, "each about `ladder/streak_sec` long: the longest %.2f s" % longest)
	check(bands_ok, "each a band 6..16 px high inside the screen, drawn as told")
	# The screen's glitches off: no streak (the still frame only).
	Tuning.add_modifier(SOURCE, EDGE_NOISE.GLITCH_KEY, Tuning.Op.SET, 0.0)
	await frames(2)
	var still_from := int(edges.get(&"streaks"))
	await seconds(1.2)
	check_eq(int(edges.get(&"streaks")), still_from, "§8н.15б the glitches off: no streaks")
	check(not bool(edges.call(&"is_streaking")), "and none shows")
	Tuning.remove_modifiers(SOURCE)
	return true


func _room() -> Arena:
	Tuning.add_modifier(SOURCE, Hologram.CHANCE_KEY, Tuning.Op.SET, 0.0)
	PosterLook.bake_pictures()
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2", false)
	arena.layout.dress_seed = 2
	add_node(arena)
	await physics_frames(2)
	for i in 60:
		PosterLook.collect_pictures()
		await frames(1)
	return arena


func _bodies(room: Node) -> Dictionary:
	var out := {}
	for body in room.find_children("*", "PhysicsBody3D", true, false):
		out[body] = (body as Node3D).global_transform
	return out


func test_the_swap_changes_the_room_and_moves_nothing() -> bool:
	if not RoomLook.available():
		check(true, "no art in this clone")
		return true
	var arena: Arena = await _room()
	var look: Node = SWAP_LOOK.new()
	add_node(look)
	var ladder := _ladder(65.0)
	await seconds(SWAP_LOOK.LOOK_SEC + 0.1)
	var posters := arena.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is LightPoster)
	var papers := arena.find_children(SWAP_LOOK.PAPER_NAME + "*", "MeshInstance3D", true, false)
	var boards := arena.get_tree().get_nodes_in_group(LedBoard.GROUP).filter(func(node: Node) -> bool: return arena.is_ancestor_of(node))
	check(not posters.is_empty() or not papers.is_empty(), "the kitchen has posters to swap")
	var pictures := posters.map(func(poster: LightPoster) -> Variant: return poster.picture.get_shader_parameter(&"picture"))
	var paper_materials := papers.map(func(paper: MeshInstance3D) -> Material: return paper.material_override)
	var bodies := _bodies(arena)
	var lights := arena.find_children("*", "OmniLight3D", true, false) + arena.find_children("*", "SpotLight3D", true, false)
	var colours := lights.map(func(light: Light3D) -> Color: return light.light_color)
	ladder.swap_started.emit(arena)
	await seconds(SWAP_LOOK.BURST_SEC + SWAP_LOOK.WALL_SEC + 0.2)
	for i in posters.size():
		check(posters[i].picture.get_shader_parameter(&"picture") != pictures[i], "§8яу.39: lit poster %d - another picture" % i)
	for i in papers.size():
		check(papers[i].material_override != paper_materials[i], "§8яу.39: paper poster %d - swapped" % i)
	var slogans := 0
	for node in posters.map(func(poster: LightPoster) -> Node: return SWAP_LOOK._picture_face(poster)) + papers:
		var strip := (node as Node).get_node_or_null(SWAP_LOOK.STRIP_NAME)
		if strip != null:
			slogans += 1
			var words := strip.get_node(^"Words") as Label3D
			check(not words.text.is_empty() and not words.text.begins_with("POSTER_PSY"), "a slogan's words, not its key: %s" % words.text)
	check(slogans >= 1, "another slogan pasted over: %d" % slogans)
	for board: LedBoard in boards:
		var screen := board.get_node(^"Screen") as Node3D
		check(screen.scale.x < 0.0 or board is ShiftBoard, "§8яу.39: the board's line turned over")
	var walls := arena.find_children("Wall*", "Node3D", true, false)
	var tinted := 0
	for wall in walls:
		for mesh in wall.find_children("*", "MeshInstance3D", true, false):
			tinted += int((mesh as MeshInstance3D).material_overlay == SWAP_LOOK.wall_material())
	check(tinted >= 3, "§8яу.39: the walls' hue shifted (no new texture): %d meshes" % tinted)
	check_near(float(SWAP_LOOK.wall_material().get_shader_parameter(&"amount")), 1.0, "the shift full after its while")
	for body: Node3D in bodies:
		check(body.global_transform.is_equal_approx(bodies[body]), "§8яу.39: %s stays put" % body.name)
	# Below 60: all back.
	ladder.set_psychosis(45.0)
	await seconds(SWAP_LOOK.WALL_SEC + 0.2)
	for i in posters.size():
		check(posters[i].picture.get_shader_parameter(&"picture") == pictures[i], "below 60: lit poster %d its own picture" % i)
		check(SWAP_LOOK._picture_face(posters[i]).get_node_or_null(SWAP_LOOK.STRIP_NAME) == null, "below 60: no pasted slogan")
	for i in papers.size():
		check(papers[i].material_override == paper_materials[i], "below 60: paper poster %d its own" % i)
	for board: LedBoard in boards:
		check((board.get_node(^"Screen") as Node3D).scale.x > 0.0, "below 60: the board's line as it was")
	for i in lights.size():
		check((lights[i] as Light3D).light_color == colours[i], "below 60: lamp %s its own light" % lights[i].name)
	for wall in walls:
		for mesh in wall.find_children("*", "MeshInstance3D", true, false):
			check((mesh as MeshInstance3D).material_overlay != SWAP_LOOK.wall_material(), "below 60: wall %s its own" % mesh.name)
	return true


func test_the_lamps_blink_or_dim_by_the_flicker_setting() -> bool:
	if not RoomLook.available():
		check(true, "no art in this clone")
		return true
	var arena: Arena = await _room()
	var look: Node = SWAP_LOOK.new()
	add_node(look)
	var ladder := _ladder(65.0)
	await seconds(SWAP_LOOK.LOOK_SEC + 0.1)
	var lamps := arena.find_children("CentreLamp*", "SpotLight3D", true, false)
	check(not lamps.is_empty(), "the room's lamps")
	if lamps.is_empty():
		return true
	var lamp := lamps[0] as Light3D
	var own := lamp.light_color
	ladder.swap_started.emit(arena)
	var low := 0
	var full := 0
	for i in 90:
		await frames(1)
		var share := lamp.light_color.v / own.v
		low += int(share < 0.4)
		full += int(share > 0.95)
	check(low > 0 and full > 0, "§8яу.39: the lamps blink (dark %d, lit %d frames)" % [low, full])
	Tuning.add_modifier(SOURCE, LedBoard.FLICKER_KEY, Tuning.Op.SET, 0.0)
	for i in 40:
		await frames(1)
		check_near(lamp.light_color.v / own.v, SWAP_LOOK.DIM, "flicker off: dimmed by half, steady (frame %d)" % i, 0.01)
	check_near(SWAP_LOOK.DIM, 0.5, "§8яу.39: by half")
	return true


func test_the_slogans_are_the_pictures_own() -> bool:
	var tower: Array[String] = SWAP_LOOK.slogans_of("poster_tower_1.png")
	check(tower.size() >= 1, "the tower's slogans: %d" % tower.size())
	check_eq(SWAP_LOOK.slogans_of("poster_tower_torn_1.png"), tower, "a torn print takes its whole one's")
	check(SWAP_LOOK.slogans_of("poster_worker_aug_1.png").size() >= 1, "the worker's")
	check(SWAP_LOOK.slogans_of("poster_family_torn_1.png").size() >= 1, "the family's, torn")
	for line in tower:
		check(not line.contains("\\n"), "its line breaks real: %s" % line)
	var hue := Color.from_hsv(SWAP_LOOK.WALL_HUE, 0.5, 0.6)
	check(absf(hue.h - Palette.DANGER.h) > 0.1 and absf(hue.h - Palette.HERO.h) > 0.15 and absf(hue.h - Palette.ALLY.h) > 0.07 and absf(hue.h - Palette.UI_HEAD.h) > 0.07,
			"the walls' hue no signal's: %.2f" % hue.h)
	return true


## §8яу.44: in the pause («Прокачка») the table of the steps - what acts on each,
## its thresholds the ladder's; the steps acting now bright; on the screen's plate
## at 1600 x 900 over the «Назад» row; none without a ladder.
func test_the_pause_shows_the_steps_table() -> bool:
	_root_size = tree.root.size
	tree.root.size = Vector2i(1600, 900)
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 58
	controller.setup(rng)
	controller.combat_active = true
	var screen := BUILD.new() as Control
	add_node(screen)
	# A run of sixteen cards: the grid's two rows full.
	var director := TakenDirector.new()
	for id in Upgrades.ALL.slice(0, 16):
		director.taken[id] = 1
	add_node(director)
	await frames(1)
	screen.call(&"refresh", director, controller)
	check(Array(screen.call(&"step_lines")).is_empty(), "no ladder: no table")
	var ladder := _ladder(65.0)
	screen.call(&"refresh", director, controller)
	screen.call(&"open")
	await frames(3)
	var lines: Array = screen.call(&"step_lines")
	check(controller.psychosis_shown(), "control: psychosis on the HUD")
	check_eq(lines.size(), 6, "the title, four steps, the note")
	if lines.size() == 6:
		for i in 4:
			check(String(lines[i + 1]).begins_with("%d" % int(STEPS.values()[i])), "step %d at its threshold: %s" % [i + 1, lines[i + 1]])
			check(not String(lines[i + 1]).contains("PSY_TABLE"), "its words, not a key")
	for i in 4:
		var row := screen.find_child("Step%d" % (i + 1), true, false) as Label
		check(row != null, "row %d" % (i + 1))
		if row != null:
			var colour := row.get_theme_color(&"font_color")
			check_eq(colour, PauseOverlay.PAPER if i < 3 else PauseOverlay.PAPER_DIM, "psychosis 65: step %d %s" % [i + 1, "acting, bright" if i < 3 else "ahead, dim"])
	var table := screen.find_child("Steps", true, false) as Control
	var panel := screen.find_child("Panel", true, false) as Control
	var back := screen.find_child("Back", true, false) as Control
	if table != null and panel != null and back != null:
		check(table.is_visible_in_tree(), "the table shown")
		check(panel.get_global_rect().grow(1.0).encloses(table.get_global_rect()), "on the plate at 1600 x 900: %s in %s" % [table.get_global_rect(), panel.get_global_rect()])
		check(table.get_global_rect().end.y <= back.get_global_rect().position.y + 1.0, "over the «Назад» row: %s, %s" % [table.get_global_rect(), back.get_global_rect()])
	var grid := screen.find_child("Cards", true, false) as Control
	if grid != null and table != null:
		check(grid.is_visible_in_tree() and grid.get_global_rect().end.y <= table.get_global_rect().position.y, "the cards above the table, on the screen")
	ladder.queue_free()
	return true


## A run's director as the build screen reads it: the upgrades taken.
class TakenDirector:
	extends Node
	var taken: Dictionary = {}

	func taken_upgrades() -> Dictionary:
		return taken
