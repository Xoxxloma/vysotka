## Acceptance, rules 10.8 as task 5 changed it (D-042, d6b9675): the zones of the
## enemies' attacks are a contour and a fill of 30 % (`telegraph/fill_alpha`), so
## the floor, the enemies and the hero show under them; the red edge of the pipe's
## jet only in the warning before the jet, during the jet only steam.
## Until the code holds `telegraph/fill_alpha`, each test says PENDING. How a zone's
## fill is told from its contour is assumed (the material's alpha) until
## game-developer confirms it.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const HERO := Vector3(-3.0, 0.0, 0.75)


## The alpha of a material's colour, or -1 when it has none this test reads.
static func alpha_of(material: Material) -> float:
	var base := material as BaseMaterial3D
	if base != null:
		return base.albedo_color.a if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 1.0
	var shader := material as ShaderMaterial
	if shader != null:
		for name: StringName in [&"fill_alpha", &"alpha"]:
			var value: Variant = shader.get_shader_parameter(name)
			if value is float:
				return value
		for name: StringName in [&"color", &"albedo_color", &"albedo"]:
			var value: Variant = shader.get_shader_parameter(name)
			if value is Color:
				return (value as Color).a
	return -1.0


static func colour_of(material: Material) -> Variant:
	var base := material as BaseMaterial3D
	if base != null:
		return base.albedo_color
	var shader := material as ShaderMaterial
	if shader != null:
		for name: StringName in [&"color", &"albedo_color", &"albedo"]:
			var value: Variant = shader.get_shader_parameter(name)
			if value is Color:
				return value
	return null


## The alphas of the red geometry shown under `root`.
func _red_alphas(root: Node) -> Array[float]:
	var out: Array[float] = []
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		if not geometry.is_visible_in_tree():
			continue
		var material := geometry.material_override
		if material == null and geometry is MeshInstance3D and (geometry as MeshInstance3D).mesh != null and (geometry as MeshInstance3D).mesh.get_surface_count() > 0:
			material = (geometry as MeshInstance3D).get_active_material(0)
		if material == null:
			continue
		var colour: Variant = colour_of(material)
		if colour is Color and COLORS.signal_of(colour) == COLORS.RED:
			out.append(alpha_of(material))
	return out


## The brute's circle and its piston's strip: a contour and a fill of 30 %.
func test_the_zones_of_attacks_are_a_contour_and_a_30_percent_fill() -> bool:
	if not awaits("telegraph/fill_alpha", "rules 10.8 (task 5): the zones' fill of 30 %"):
		return true
	check_near(Tuning.default_of(&"telegraph/fill_alpha"), 0.3, "§10.8 telegraph/fill_alpha is 0.3")
	for row: Array in [["the circle", 2.5, {&"brute/slam_close": 1.0, &"brute/piston_range_max": 0.0}, Brute.State.TELEGRAPH], ["the piston's strip", 5.0, {&"brute/slam_close": 0.0, &"brute/piston_range_max": 7.0}, Brute.State.PISTON]]:
		var knobs: Dictionary = {&"brute/damage": 0.0, &"brute/piston_damage": 0.0, &"brute/charge_length": 0.0, &"brute/speed": 0.0, &"player/max_hp": 100000.0}.merged(row[2], true)
		await start_main(5101, knobs)
		await stage()
		place_player(HERO)
		var brute := spawn(&"brute", HERO + Vector3(row[1], 0.0, 0.0), true) as Brute
		brute.face(Vector3.LEFT)
		var until := clock.now + 3.0
		while clock.now < until and brute.state != row[3]:
			await physics_frames(1)
		check_eq(brute.state, row[3], "control: the brute winds up %s" % row[0])
		await physics_frames(3)
		var alphas := _red_alphas(main)
		var fills := alphas.filter(func(a: float) -> bool: return a > 0.0 and a < 0.6)
		var solid := alphas.filter(func(a: float) -> bool: return a >= 0.6)
		check(not fills.is_empty() and fills.all(func(a: float) -> bool: return absf(a - 0.3) <= 0.05), "§10.8 %s: its fill shows 30 %%: %s" % [row[0], alphas])
		check(not solid.is_empty(), "§10.8 %s: and a contour: %s" % [row[0], alphas])
		await finish()
	return true


## The pipe's red edge on the floor shows while it hisses, not while it jets.
func test_the_pipe_s_red_edge_only_in_its_warning() -> bool:
	if not awaits("telegraph/fill_alpha", "rules 10.8 (task 5): the pipe's edge"):
		return true
	var target: EnvTarget = null
	for run_seed in range(3810, 3850):
		await start_main(run_seed, {&"env/count_min": 4.0, &"env/count_max": 4.0, &"player/max_hp": 100000.0, &"creep/damage": 0.0})
		await stage()
		for found in EnvTargets.targets(arena):
			if found.kind == EnvTarget.KIND_PIPE:
				target = found
				break
		if target != null:
			break
		await finish()
	check(target != null, "control: a room with a pipe")
	if target == null:
		return true
	var mark := target.get_node_or_null(^"JetMark") as Node3D
	check(mark != null, "control: the pipe has its mark on the floor (JetMark)")
	var inward := Vector3(target.inward.x, 0.0, target.inward.y).normalized()
	var at := Vector3(target.global_position.x, 0.0, target.global_position.z) + inward * 1.8
	target.set_jet_clock(0.0)
	var started := clock.now
	var last := player.health.hp
	var first_blow := -1.0
	var shown_hissing := false
	var shown_jetting: Array[float] = []
	while clock.now - started < 3.0:
		place_player(at)
		await physics_frames(1)
		var t := clock.now - started
		var shown := mark != null and mark.is_visible_in_tree()
		if target.is_hissing() and shown:
			shown_hissing = true
		if player.health.hp < last - 0.001 and first_blow < 0.0:
			first_blow = t
		last = player.health.hp
		if first_blow >= 0.0 and t > first_blow + TICK and t < first_blow + 1.0 and shown:
			shown_jetting.append(t)
	check(first_blow > 0.0, "control: the jet hit the hero")
	check(shown_hissing, "§10.8 the pipe's red edge shows in its warning")
	check(shown_jetting.is_empty(), "§10.8 and not during the jet: shown at %s" % [shown_jetting])
	await finish()
	return true
