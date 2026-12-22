## Acceptance, task 47.5 (the author of 11 December: «некоторые пятна, которые она кастует…
## просто белые круги; плюс у нас есть же структура воды - почему бы не сделать из неё
## круги, которые делает уборщица?»; game-developer's eb792b13, the lead's acceptance): the
## Trio's water.
## - Her cook's boiling puddles and her cleaner's wet zones are the game's water - the flood's
##   (rules §8ям.9; art/water.gdshader, its ripples and glints), not plain discs.
## - No signal colour on them (§7а.2, §10.8: steam and bubbling, not red; red is what is about
##   to strike), and no white disc: the water's colour, its rings and its steam.
## - The red circle before the splash as it was (§7а.12): the boiling water's spot red for
##   boss/cook/boil_warn, the puddle after it.
## The steam's number and spread by the puddle's size (§8ян.8) stay test_qa_trio33's.
## Read by game-developer's names: WaterPuddle.all(boss), its children Water (a cylinder,
## material_override a ShaderMaterial), Glint and Ripple (rings, StandardMaterial3D), Steam
## (CPUParticles3D, its color_ramp); the boiling water's drops (boss_boil.gd BoilDrop, its
## «spot») with their Telegraph; Boss.perform(BOIL / MOP), become(who).
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const WATER_SHADER := "res://art/water.gdshader"
const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {
	&"player/max_hp": 100000.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0,
	&"boss/cook/speed": 0.0,
}
const WHITE_SAT := 0.1
const WHITE_VALUE := 0.75


func _boss(run_seed: int, ahead: float) -> Enemy:
	await start_main(run_seed, CALM)
	no_hit_stop()
	await stage()
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/boss.tscn") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(ahead, 0.0, 0.0)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	return boss


## What is wrong with the colour of `what`: "" none; "white", or its signal.
static func _wrong(color: Color) -> String:
	var signal_name := COLORS.signal_of(color)
	if signal_name in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET]:
		return String(signal_name)
	if color.a > 0.5 and color.s < WHITE_SAT and color.v > WHITE_VALUE:
		return "white"
	return ""


## The checks of one puddle: the flood's water, its colours.
func _check_puddle(puddle: WaterPuddle, kind: String) -> void:
	var water := puddle.get_node_or_null(^"Water") as MeshInstance3D
	check(water != null and water.mesh is CylinderMesh, "control: the %s puddle's water disc" % kind)
	if water == null:
		return
	var material := water.material_override as ShaderMaterial
	check(material != null and material.shader != null and material.shader.resource_path == WATER_SHADER, "47.5 the %s puddle is the game's water (the flood's %s): %s" % [kind, WATER_SHADER, material.shader.resource_path if material != null and material.shader != null else material])
	if material != null:
		var tint: Variant = material.get_shader_parameter(&"water_color")
		check(tint is Color, "control: the %s water's colour" % kind)
		if tint is Color:
			check_eq(_wrong(tint), "", "§7а.2, §10.8 (47.5) the %s water no signal, no white disc: %s" % [kind, (tint as Color).to_html()])
	for ring_name: String in ["Glint", "Ripple"]:
		var ring := puddle.get_node_or_null(NodePath(ring_name)) as MeshInstance3D
		if ring != null and ring.material_override is StandardMaterial3D:
			var colour := (ring.material_override as StandardMaterial3D).albedo_color
			check_eq(COLORS.signal_of(colour) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET], false, "§7а.2 (47.5) the %s puddle's %s no signal: %s" % [kind, ring_name, colour.to_html()])
	var steam := puddle.get_node_or_null(^"Steam") as CPUParticles3D
	if steam != null and steam.color_ramp != null:
		for i in steam.color_ramp.get_point_count():
			var colour := steam.color_ramp.get_color(i)
			check_eq(COLORS.signal_of(colour) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET], false, "§7а.2 (47.5) the %s steam no signal: %s" % [kind, colour.to_html()])


## The boiling water's drops now: [drop, its Telegraph].
func _drops() -> Array[Array]:
	var out: Array[Array] = []
	for node in main.find_children("Telegraph", "", true, false):
		var drop := node.get_parent()
		# A drop of hers: the node with its «spot» (boss_boil.gd's inner BoilDrop) over its Telegraph.
		if drop != null and drop.get(&"spot") is Vector3:
			out.append([drop, node])
	return out


## The cook's boiling water: its red circle for boil_warn first, then a puddle of the
## flood's water with no signal and no white; her cleaner's wet zones the same water.
func test_the_trio_s_puddles_are_the_flood_s_water() -> bool:
	var boss := await _boss(47501, 4.0)
	boss.call(&"become", Boss.COOK)
	await physics_frames(2)
	boss.call(&"perform", Boss.BOIL)
	var red_at := -1.0
	var shown := false
	var puddles: Array[WaterPuddle] = []
	var until := clock.now + 5.0
	while puddles.is_empty() and clock.now < until:
		await physics_frames(1)
		for row: Array in _drops():
			if red_at < 0.0:
				red_at = clock.now
			# The Telegraph draws its circle on its own mesh (a MeshInstance3D).
			var ring := row[1] as MeshInstance3D
			shown = shown or (ring.is_visible_in_tree() and ring.mesh != null and ring.mesh.get_surface_count() > 0)
		puddles = WaterPuddle.all(boss)
	var warn := Tuning.f(&"boss/cook/boil_warn", Tuning.default_of(&"boss/cook/boil_warn"))
	check(red_at >= 0.0 and shown, "§7а.12 the boiling water's spot: its red circle on the floor first")
	check(not puddles.is_empty(), "control: her boil left puddles")
	if red_at >= 0.0 and not puddles.is_empty():
		check_near(clock.now - red_at, warn, "§7а.12 (47.5: as it was) the red circle boss/cook/boil_warn (%.1f s), then the puddle" % warn, 0.15)
	for puddle in puddles:
		_check_puddle(puddle, "boiling")
	# Her cleaner: the mop's sweep lays her wet zones.
	boss.call(&"become", Boss.CLEANER)
	await physics_frames(2)
	var before := WaterPuddle.all(boss).size()
	boss.call(&"perform", Boss.MOP)
	var wet: Array[WaterPuddle] = []
	until = clock.now + 5.0
	while wet.is_empty() and clock.now < until:
		await physics_frames(1)
		wet.assign(WaterPuddle.all(boss).filter(func(p: WaterPuddle) -> bool: return p.is_wet()))
	check(not wet.is_empty(), "control: her mop laid wet zones (%d puddles before)" % before)
	for puddle in wet:
		_check_puddle(puddle, "wet")
	await finish()
	return true


## Task 47 (game-developer's 77e88a18; the lead: «прогрев не оставляет видимых узлов, и под
## полом в бою ничего лишнего нет»): a fighting room's build draws the water and the steam
## once a game (WaterPuddle.warm) - its holder «WaterWarmup» under the floor, 4 m below the
## hero, gone in 0.2 s; never again in the next fighting room; and in the fight no water stands
## anywhere but in a puddle or the flood, no steam under the floor.
func test_the_water_warm_up_once_under_the_floor_and_gone() -> bool:
	await start_main(47502, {&"wave/spawn_telegraph": 0.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 1000.0})
	no_hit_stop()
	# The game's once, anew for this test (the tests share one process).
	WaterPuddle._warmed = false
	var seen: Array[Array] = []
	var on_added := func(node: Node) -> void:
		if String(node.name) == "WaterWarmup":
			var row := [node, clock.now, INF, -1.0, player.global_position.y]
			seen.append(row)
			node.tree_exited.connect(func() -> void: row[3] = clock.now)
	tree.node_added.connect(on_added)
	# On through the tier's rooms to its next two fighting ones (a rest between them passed).
	var room := 0
	for _step: int in 6:
		if room >= 2:
			break
		await clear_room(60.0)
		await physics_frames(5)
		check(await walk_through(next_door()), "control: on from %s" % room_label())
		await physics_frames(3)
		if int(director.state) != int(RunDirector.State.FIGHT):
			continue
		room += 1
		for i in 3:
			await physics_frames(1)
			for row: Array in seen:
				if is_instance_valid(row[0]) and (row[0] as Node3D).is_inside_tree() and is_inf(float(row[2])):
					row[2] = (row[0] as Node3D).global_position.y
		await game_seconds(1.0)
		if room == 1:
			check_eq(seen.size(), 1, "77e88a18 the first fighting room's build warms the water once: %d holders" % seen.size())
	tree.node_added.disconnect(on_added)
	check_eq(room, 2, "control: two fighting rooms after the first")
	check_eq(seen.size(), 1, "77e88a18 once a game: no warm-up in the next fighting room (%d in all)" % seen.size())
	for row: Array in seen:
		check(not is_inf(float(row[2])) and float(row[2]) <= float(row[4]) - 3.5, "77e88a18 the warm-up under the floor, 4 m below the hero: y %.2f, the hero %.2f" % [row[2], row[4]])
		check(float(row[3]) >= 0.0 and float(row[3]) - float(row[1]) <= 0.4, "77e88a18 the warm-up gone in 0.2 s: %.2f s" % (float(row[3]) - float(row[1]) if float(row[3]) >= 0.0 else -1.0))
	check(tree.root.find_children("WaterWarmup", "", true, false).is_empty(), "77e88a18 no WaterWarmup left in the fight")
	# Nothing of the water or the steam but in a puddle or the flood.
	var stray: Array[String] = []
	for node in main.find_children("*", "", true, false):
		var inside := false
		var up := node.get_parent()
		while up != null and not inside:
			inside = up is WaterPuddle or String(up.name) == "Flood"
			up = up.get_parent()
		if inside:
			continue
		var mesh := node as MeshInstance3D
		if mesh != null and mesh.material_override is ShaderMaterial and (mesh.material_override as ShaderMaterial).shader != null and (mesh.material_override as ShaderMaterial).shader.resource_path == WATER_SHADER:
			stray.append(String(mesh.get_path()))
		# A steam under the floor (a brute's piston steams over it, its own).
		if node is CPUParticles3D and String(node.name) == "Steam" and (node as CPUParticles3D).global_position.y < player.global_position.y - 1.0:
			stray.append(String(node.get_path()))
	check(stray.is_empty(), "77e88a18 in the fight no water outside a puddle or the flood, no steam under the floor: %s" % [stray])
	await finish()
	return true
