## Acceptance, rules 8g.12-13 (task 12, 78ea5df): the dash is a vanish with a trail.
## 12: no roll; the silhouette scatters in turquoise noise in 0.05 s; the way is gone
##     invisible; along it 2-3 turquoise after-images fade in 0.3 s, a thin glowing
##     line on the path; at the end a short turquoise flash and the noise gathering
##     back; turquoise only - the hero's colour.
## 13: invisibility = the dash = invulnerability: 0.2 s.
##
## The code (game-developer's piece B): HeroLook.is_vanished(), HeroLook.dash_vanish()
## -> DashVanish: shown_ghosts(), line_node(), flash_node(), the group &"dash_trail".
## (game-developer's d1a1f10.)
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const HERO := Vector3(-6.0, 0.0, 2.0)


func _setup(run_seed: int) -> void:
	await start_main(run_seed, {&"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(3)


func _look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The signal colours (test_qa_colors.signal_of) a node and its children show: their
## materials' colours, a shader's colour parameters, a standard material's albedo and
## emission.
static func _signals_of(node: Node) -> Dictionary:
	var out: Dictionary = {}
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "GeometryInstance3D", true, false))
	for n: Node in nodes:
		if not n is GeometryInstance3D:
			continue
		var materials: Array[Material] = []
		var geo := n as GeometryInstance3D
		if geo.material_override != null:
			materials.append(geo.material_override)
		if n is MeshInstance3D:
			var mesh_node := n as MeshInstance3D
			for i in mesh_node.get_surface_override_material_count():
				if mesh_node.get_surface_override_material(i) != null:
					materials.append(mesh_node.get_surface_override_material(i))
			if mesh_node.mesh != null:
				for i in mesh_node.mesh.get_surface_count():
					if mesh_node.mesh.surface_get_material(i) != null:
						materials.append(mesh_node.mesh.surface_get_material(i))
					# A ribbon drawn in vertex colours (the dash's line).
					var arrays := mesh_node.mesh.surface_get_arrays(i)
					if arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
						for color: Color in arrays[Mesh.ARRAY_COLOR] as PackedColorArray:
							var sig: StringName = COLORS.signal_of(color)
							if sig != &"":
								out[sig] = true
		for material in materials:
			var colors: Array[Color] = []
			if material is ShaderMaterial:
				var shader_material := material as ShaderMaterial
				if shader_material.shader != null:
					for uniform: Dictionary in shader_material.shader.get_shader_uniform_list():
						var value: Variant = shader_material.get_shader_parameter(uniform["name"])
						if value is Color:
							colors.append(value)
			elif material is StandardMaterial3D:
				var standard := material as StandardMaterial3D
				colors.append(standard.albedo_color)
				if standard.emission_enabled:
					colors.append(Color(standard.emission, 1.0))
			for color in colors:
				var sig: StringName = COLORS.signal_of(color)
				if sig != &"":
					out[sig] = true
	return out


## Watches a standing dash tick by tick: [{t, dashing, invulnerable, vanished, model}]
## from the press to `after` s past its end, and where it began and ended.
func _watch_dash(look: HeroLook, after: float) -> Dictionary:
	var rows: Array[Dictionary] = []
	var from := player.global_position
	var to := from
	var ended := -1.0
	Input.action_press(&"dash")
	var start := clock.now
	for i in 120:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		rows.append({
			"t": clock.now - start, "dashing": player.is_dashing(),
			"invulnerable": player.health.invulnerable,
			"vanished": bool(look.call(&"is_vanished")),
			"model": look.model != null and look.model.is_visible_in_tree(),
		})
		if ended < 0.0 and i > 2 and not player.is_dashing():
			ended = clock.now
			to = player.global_position
		if ended >= 0.0 and clock.now - ended >= after:
			break
	Input.action_release(&"dash")
	return {"rows": rows, "from": from, "to": to}


## 13: invisible = dashing = invulnerable, the same ticks; the model hidden from
## 0.05 s in to the end, seen again as it ends.
func test_invisible_is_the_dash_is_invulnerable() -> bool:
	await _setup(12301)
	var look := _look()
	check(look != null and look.model != null, "control: the hero's look and model")
	if look == null or look.model == null:
		await finish()
		return true
	var watched := await _watch_dash(look, 0.15)
	var rows: Array = watched["rows"]
	var dash_ticks := rows.filter(func(r: Dictionary) -> bool: return r["dashing"]).size()
	var vanished_ticks := rows.filter(func(r: Dictionary) -> bool: return r["vanished"]).size()
	var invulnerable_ticks := rows.filter(func(r: Dictionary) -> bool: return r["invulnerable"]).size()
	check_near(dash_ticks * TICK, 0.2, "§8g.13 the dash 0.2 s", 1.5 * TICK)
	check(absi(vanished_ticks - dash_ticks) <= 1, "§8g.13 invisible as long as the dash: %d ticks of %d" % [vanished_ticks, dash_ticks])
	check(absi(invulnerable_ticks - dash_ticks) <= 1, "§8g.13 invulnerable as long as the dash: %d ticks of %d" % [invulnerable_ticks, dash_ticks])
	var mismatched := rows.filter(func(r: Dictionary) -> bool: return r["dashing"] and not r["vanished"])
	check(mismatched.is_empty(), "§8g.13 never seen in a dash tick: %s" % [mismatched])
	# The scatter (0.05 s) shows the model in noise; past it, nothing of him.
	var dash_start := -1.0
	var dash_end := -1.0
	for r: Dictionary in rows:
		if r["dashing"]:
			if dash_start < 0.0:
				dash_start = r["t"]
			dash_end = r["t"]
	var shown_inside := rows.filter(func(r: Dictionary) -> bool: return r["dashing"] and r["t"] > dash_start + 0.05 + TICK and r["model"])
	check(shown_inside.is_empty(), "§8g.12 past the scatter of 0.05 s his model is not drawn in the dash: %s" % [shown_inside])
	var back := rows.filter(func(r: Dictionary) -> bool: return r["t"] > dash_end + 2.0 * TICK and r["model"])
	check(not back.is_empty() and float(back[0]["t"]) <= dash_end + 0.1, "§8g.12 he is seen again as the dash ends")
	var gone_after := rows.filter(func(r: Dictionary) -> bool: return r["t"] > dash_end + 2.0 * TICK and (r["vanished"] or r["invulnerable"]))
	check(gone_after.is_empty(), "§8g.13 after the dash neither vanished nor invulnerable: %s" % [gone_after])
	await finish()
	return true


## His body's lean along `forward`, degrees, on the drawn skeleton: the line from his
## hips to his neck against the vertical (forward +). NAN without the bones.
static func _lean(skeleton: Skeleton3D, forward: Vector3) -> float:
	var hips := -1
	var neck := -1
	for bone in skeleton.get_bone_count():
		var name := skeleton.get_bone_name(bone).to_lower()
		if name.ends_with("hips"):
			hips = bone
		elif name.ends_with("neck"):
			neck = bone
	if hips < 0 or neck < 0:
		return NAN
	var spine := skeleton.global_transform.basis * (skeleton.get_bone_global_pose(neck).origin - skeleton.get_bone_global_pose(hips).origin)
	return rad_to_deg(atan2(spine.dot(forward), spine.y))


## 12 (the lead, R-65 round: «наклоняется вперёд, одна поза»): in the dash's first
## ticks - the scatter, when he is still seen - his drawn body leans forward along the
## dash, 15° at least and 8° more than in his stance, and it is one pose, not a run.
## A held frame of another clip was not drawn till game-developer's fix of
## CharacterVisual.hold_pose: PENDING till `func is_settling(`.
func test_in_the_dash_he_leans_forward_one_pose() -> bool:
	if not awaits_text("func is_settling(", "rules 8g.12: the dash's pose drawn"):
		return true
	await _setup(12303)
	var look := _look()
	check(look != null and look.skeleton != null, "control: the hero's skeleton")
	if look == null or look.skeleton == null:
		await finish()
		return true
	await game_seconds(0.5)
	var stance := _lean(look.skeleton, Vector3.RIGHT)
	check(not is_nan(stance), "control: his hips and neck")
	Input.action_press(&"dash")
	var leans: Array[float] = []
	for i in 4:
		await physics_frames(1)
		if i == 1:
			Input.action_release(&"dash")
		if player.is_dashing():
			leans.append(_lean(look.skeleton, Vector3.RIGHT))
	Input.action_release(&"dash")
	check(leans.size() >= 3, "control: the dash's first ticks seen: %d" % leans.size())
	if leans.size() >= 3:
		check(leans.all(func(a: float) -> bool: return a >= 15.0 and a >= stance + 8.0), "§8g.12 in the dash he leans forward (15° and 8° past his stance of %.0f°): %s" % [stance, leans.map(func(a: float) -> String: return "%.0f" % a)])
		# One pose blending in over 0.15 s (6cd9479: 18.7°, 20.3°, 21.6° in the first
		# ticks), not a run's swing.
		check(leans.max() - leans.min() <= 6.0, "§8g.12 one pose, not a run: the lean within %.1f°" % (leans.max() - leans.min()))
	await finish()
	return true


## 12: 2-3 after-images on the way, turquoise, gone in 0.3 s; a line on the path; a
## flash at the end; turquoise only; no roll.
func test_the_trail_two_or_three_ghosts_a_line_a_flash_turquoise_no_roll() -> bool:
	await _setup(12302)
	var look := _look()
	var vanish: Node = look.call(&"dash_vanish") if look != null else null
	check(vanish != null, "control: the dash's vanish")
	if vanish == null:
		await finish()
		return true
	# Every clip the hero's players start in the dash.
	var started: Array[String] = []
	for anim_player: Node in player.find_children("*", "AnimationPlayer", true, false):
		(anim_player as AnimationPlayer).animation_started.connect(func(clip: StringName) -> void: started.append(String(clip)))
	var watched := await _watch_dash(look, 0.0)
	var from: Vector3 = watched["from"]
	var to: Vector3 = watched["to"]
	var ghosts: Array = vanish.call(&"shown_ghosts")
	check(ghosts.size() >= 2 and ghosts.size() <= 3, "§8g.12 2-3 after-images along the way: %d" % ghosts.size())
	for ghost: Node3D in ghosts:
		var at := Geometry3D.get_closest_point_to_segment(ghost.global_position, from, to)
		check(flat_distance(at, ghost.global_position) <= 0.3, "§8g.12 an after-image on the way: %s" % ghost.global_position)
		check(_signals_of(ghost).keys() == [COLORS.TEAL], "§8g.12 an after-image turquoise only: %s" % [_signals_of(ghost).keys()])
	var line: Node3D = vanish.call(&"line_node")
	check(line != null and line.is_visible_in_tree(), "§8g.12 a glowing line on the path")
	if line != null:
		check(_signals_of(line).keys() == [COLORS.TEAL], "§8g.12 the line turquoise only: %s" % [_signals_of(line).keys()])
	var flash: Node3D = vanish.call(&"flash_node")
	check(flash != null and flash.is_visible_in_tree(), "§8g.12 a flash as he appears")
	if flash != null:
		check(flat_distance(flash.global_position, to) <= 0.5, "§8g.12 the flash where he appears: %.2f m off" % flat_distance(flash.global_position, to))
		check(_signals_of(flash).keys() == [COLORS.TEAL], "§8g.12 the flash turquoise only: %s" % [_signals_of(flash).keys()])
	var others: Array[String] = []
	for node: Node in tree.get_nodes_in_group(&"dash_trail"):
		for sig: StringName in _signals_of(node):
			if sig != COLORS.TEAL:
				others.append("%s: %s" % [node.name, sig])
	check(others.is_empty(), "§8g.12 nothing of the trail red, violet or gold: %s" % [others])
	var rolls := started.filter(func(clip: String) -> bool: return clip.to_lower().contains("roll"))
	check(rolls.is_empty(), "§8g.12 no roll: %s" % [rolls])
	# Gone in 0.3 s: the last after-image is left 0.75 of the dash in, the line at its end.
	await game_seconds(0.35)
	check((vanish.call(&"shown_ghosts") as Array).is_empty(), "§8g.12 the after-images fade in 0.3 s")
	line = vanish.call(&"line_node")
	check(line == null or not line.is_visible_in_tree(), "§8g.12 the line fades in 0.3 s")
	await finish()
	return true
