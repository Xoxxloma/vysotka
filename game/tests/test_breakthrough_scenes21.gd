## Rules §8х.2 with §8х.10 (task 21, idea 7), slice B: the sets of the
## breakthroughs 2-4 - «Дело» (JobScene), «Кузов» (VanScene), «Время»
## (TimeScene): 12-15 s each, one line at most (theirs), no red; the car's
## headlights in «Перед делом», «Кузов» and «Время», none in «Дело»; «Дело»'s
## violet spark, his fall, the two leaning to him; «Время»'s day, night, day.
extends TestCase


func _made(n: int) -> BeforeTheJob:
	var scene := (BreakthroughScenes.make(n) if n > 1 else BeforeTheJob.new()) as BeforeTheJob
	add_node(scene)
	return scene


func test_twelve_to_fifteen_s_and_their_one_line() -> bool:
	for n in [2, 3, 4]:
		var scene := _made(n)
		await physics_frames(1)
		var id := BreakthroughScenes.id_of(n)
		var steps := BreakthroughScenes.steps_of(scene)
		var length := BeforeTheJob.length_of(steps)
		check(length >= 12.0 and length <= 15.0, "§8х.2 %s: 12-15 s (%.1f)" % [id, length])
		var lines: Array[StringName] = []
		for step in steps:
			if StringName(step.get("kind", &"")) == &"subtitle":
				lines.append(StringName(step.get("key", &"")))
		var want: StringName = BreakthroughScenes.LINES[id]
		var expected: Array[StringName] = []
		if not want.is_empty():
			expected.append(want)
		check_eq(lines, expected, "§8х.2 %s: its one line or none" % id)
		check_eq(StringName(scene.get_meta(&"scene_id", &"")), id, "its id")
	check_eq(String(Strings.of(JobScene.LINE)), "Обнаружен посторонний", "«Дело»'s line")
	check_eq(String(Strings.of(VanScene.LINE)), "Ещё держится", "«Кузов»'s line, the doctor's")
	return true


## Red: a strong colour of hue 0.95-0.04.
static func _red(colour: Color) -> bool:
	return colour.s > 0.45 and colour.v > 0.15 and (colour.h < 0.04 or colour.h > 0.95)


func _reds(scene: Node) -> Array[String]:
	var out: Array[String] = []
	for node in scene.find_children("*", "", true, false):
		if node is Light3D and _red((node as Light3D).light_color):
			out.append("%s light" % node.name)
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var materials: Array[Material] = [mesh.material_override]
		for surface in mesh.mesh.get_surface_count():
			materials.append(mesh.get_active_material(surface))
		for material in materials:
			var plain := material as StandardMaterial3D
			if plain != null and (_red(plain.albedo_color) or (plain.emission_enabled and _red(plain.emission))):
				out.append("%s %s" % [node.name, plain.albedo_color])
			var shader := material as ShaderMaterial
			if shader != null:
				for key: StringName in [&"albedo", &"color"]:
					var value: Variant = shader.get_shader_parameter(key)
					if value is Color and _red(value):
						out.append("%s %s=%s" % [node.name, key, value])
	return out


## The house's signals in `scene` (as QA's cutscene19 reads them): a board, the
## eye, a poster, a hologram.
func _signals(scene: Node) -> Array[String]:
	var out: Array[String] = []
	for node in scene.find_children("*", "", true, false):
		var script := node.get_script() as Script
		var path := script.resource_path if script != null else ""
		if node.is_in_group(LedBoard.GROUP) or String(node.name).to_lower().contains("upravdom_eye") or path in ["res://art/light_poster.gd", "res://art/hologram.gd"] or String(node.name).begins_with("PaperPoster"):
			out.append(String(node.name))
	return out


func test_no_red_in_the_sets() -> bool:
	for n in [1, 2, 3, 4]:
		var scene := _made(n)
		await physics_frames(3)
		if n == 2:
			scene.call(&"spark")
		check_eq(_reds(scene), [] as Array[String], "§8х.2 no red in %s: the reality" % scene.name)
		check_eq(_signals(scene), [] as Array[String], "§8х.2 no signal of the house in %s" % scene.name)
		scene.queue_free()
		await physics_frames(1)
	return true


func test_the_headlights_in_one_three_four() -> bool:
	for n in [1, 2, 3, 4]:
		var scene := _made(n)
		await physics_frames(1)
		var lights: Array[Node] = []
		if scene.headlights != null:
			lights = scene.headlights.find_children("*", "SpotLight3D", true, false)
		if n == 2:
			check(scene.headlights == null, "§8х.10 «Дело»: no car, no headlights")
		else:
			check_eq(lights.size(), 2, "§8х.10 %s: the car's two headlights" % scene.name)
			for light: SpotLight3D in lights:
				check(not _red(light.light_color) and light.light_color.r > light.light_color.b, "warm")
		scene.queue_free()
		await physics_frames(1)
	return true


func test_the_job_s_spark_his_fall_their_lean() -> bool:
	var scene := _made(2) as JobScene
	await physics_frames(5)
	var hero := scene.actors.get(&"hero") as AllyFigure
	check(hero != null and hero.look != null and hero.look.has_model(), "control: the hero's figure in")
	if hero == null or hero.look == null or not hero.look.has_model():
		return true
	scene.spark()
	check(scene.spark_light != null and scene.spark_light.light_color == Palette.GLITCH, "§8х.2 his drum sparks the glitch's white (task 57)")
	scene.act(&"hero", JobScene.FALL)
	check_eq(hero.look.current_action(), "%s/%s" % [AllyLook.LIBRARY, JobScene.FALL], "§8х.2 he falls")
	await seconds(0.5)
	check_eq(hero.look.current_action(), "%s/%s" % [AllyLook.LIBRARY, JobScene.FALL], "his fall not left for his round")
	scene.lean()
	for who: StringName in [&"doctor", &"engineer"]:
		var figure := scene.actors.get(who) as AllyFigure
		check(figure.position.distance_to(hero.position) < 1.2, "§8х.2 %s by him" % who)
		check_eq(figure.look.current_action(), "%s/%s" % [AllyLook.LIBRARY, JobScene.KNEEL], "%s leaning to him, held" % who)
	return true


func test_time_s_day_night_day() -> bool:
	var scene := _made(4) as TimeScene
	await physics_frames(1)
	var days: Array[bool] = []
	for step in scene.steps():
		if StringName(step.get("kind", &"")) == &"call":
			var call: Callable = step["call"]
			call.call()
			days.append(scene.day)
	check_eq(days, [true, false, true] as Array[bool], "§8х.2 the light in steps: day, night, day")
	scene.set_day(false)
	check(not scene.sun.visible and scene.camera.environment.background_color == BeforeTheJob.NIGHT, "night: no sun, the night's sky")
	scene.set_day(true)
	check(scene.sun.visible and scene.camera.environment.background_color == TimeScene.SKY, "day: the sun, the sky")
	return true
