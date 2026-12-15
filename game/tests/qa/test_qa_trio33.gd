## Acceptance, rules 8yan.8 (task 33.10, ea4cd76a; the author on build task-31d: «при битве с Бригадой я понял про
## Трёхликую»), the cook's part (the cleaner's pieces: test_qa_boss_cleaner):
##   - «пятна кипятка должны быть больше» - her boiling puddles boss/cook/boil_puddle_radius 1.5 m (was 1.0), the
##     steam and the boil by the new size;
##   - «черпак в руке, касается только черпака» - her ladle x boss/cook/ladle_scale 1.5, she the size she was; the
##     series' arc and the blow from above no smaller than the new ladle reaches (boss/cook/ladle_range and
##     slam_radius grown to its end if it is farther) - the farthest the ladle is seen in her series and her blow
##     from above within the arc (ladle_range + her body) and within the circle's far edge (her body + 2 x
##     slam_radius); and since 33.10b (0c305169, the lead on 33.10's finding: the blow landed while the ladle was
##     still up) at the blow's hit the ladle down in its circle - its lowest corner 0.15 m over the floor at most,
##     within the circle (her middle + the aim x (body + slam_radius), slam_radius).
## Read by game-developer-3's names: WaterPuddle.all(boss), its radius, holds(), its children Water (a cylinder of
## top_radius) and Steam (CPUParticles3D: amount, emission_box_extents); her ladle Tool_Ladle (its +Y the line from
## the fist out), the props' meshes under it; Boss.perform(BOIL / LADLE), SLAM_TAG. The ladle measured by its
## meshes' AABB corners in the world, 0.12 m of slack for the corners (game-developer-3's own test the same).
## PENDING till the game has boss/cook/ladle_scale.
extends "res://tests/qa/qa_base.gd"

const PUDDLE := 1.5
const PUDDLE_WAS := 1.0
const LADLE_SCALE := 1.5
const SLACK := 0.12
const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0,
	&"boss/cook/speed": 0.0,
}


## Her puddles 1.5 m - a point 1.4 m off the middle in one, 1.6 m off out; the water's cylinder their size; the
## steam over them as large a share of them as at 1 m, and more of it (by the area).
func test_the_boiling_puddles_are_bigger() -> bool:
	var steam := {}
	for radius: float in [PUDDLE, PUDDLE_WAS]:
		var knobs := {} if radius == PUDDLE else {&"boss/cook/boil_puddle_radius": PUDDLE_WAS}
		var boss := await _cook(33101, knobs, 4.0)
		if boss == null:
			return true
		if radius == PUDDLE:
			check_near(Tuning.default_of(&"boss/cook/boil_puddle_radius"), PUDDLE, "§8ян.8 boss/cook/boil_puddle_radius 1.5 in the game", 0.001)
		boss.call(&"perform", Boss.BOIL)
		var puddles: Array[WaterPuddle] = []
		var until := clock.now + 4.0
		while puddles.is_empty() and clock.now < until:
			await physics_frames(1)
			puddles = WaterPuddle.all(boss)
		check(not puddles.is_empty(), "control: her boil left puddles (radius %.1f)" % radius)
		for puddle in puddles:
			var middle := puddle.global_position
			check_near(puddle.radius, radius, "§8ян.8 a puddle of hers %.1f m" % radius, 0.001)
			check(puddle.holds(middle + Vector3(radius - 0.1, 0.0, 0.0)) and not puddle.holds(middle + Vector3(radius + 0.1, 0.0, 0.0)), "§8ян.8 a puddle of %.1f m holds %.1f m off its middle, not %.1f" % [radius, radius - 0.1, radius + 0.1])
			var water := puddle.get_node_or_null(^"Water") as MeshInstance3D
			check(water != null and water.mesh is CylinderMesh and absf((water.mesh as CylinderMesh).top_radius - radius) <= 0.01, "§8ян.8 its water the puddle's size (%.1f m)" % radius)
			var vapour := puddle.get_node_or_null(^"Steam") as CPUParticles3D
			check(vapour != null, "control: a boiling puddle steams")
			if vapour != null:
				steam[radius] = [vapour.amount, vapour.emission_box_extents.x / radius]
		await finish()
	if steam.size() == 2:
		check(int(steam[PUDDLE][0]) >= int(steam[PUDDLE_WAS][0]) * 2, "§8ян.8 the steam by the new size: %d puffs at 1.5 m against %d at 1 m (the area x2.25)" % [steam[PUDDLE][0], steam[PUDDLE_WAS][0]])
		check_near(float(steam[PUDDLE][1]), float(steam[PUDDLE_WAS][1]), "§8ян.8 the steam over as large a share of the puddle", 0.01)
	return true


## Her ladle x1.5 (its length along its +Y, against ladle_scale 1), she her size; her ladle's series and blow from
## above: every frame its farthest corner within the arc (ladle_range + her body) and the circle's far edge.
func test_the_ladle_bigger_and_the_blows_reach_it() -> bool:
	var lengths := {}
	var bodies := {}
	for scale: float in [LADLE_SCALE, 1.0]:
		var boss := await _cook(33102, {} if scale == LADLE_SCALE else {&"boss/cook/ladle_scale": 1.0}, 2.0)
		if boss == null:
			return true
		var ladle := boss.find_child("Tool_Ladle", true, false) as Node3D
		check(ladle != null, "control: her ladle Tool_Ladle")
		if ladle == null:
			await finish()
			return true
		lengths[scale] = _along(ladle).y - _along(ladle).x
		bodies[scale] = boss.body_radius
		if scale == LADLE_SCALE:
			await _ladle_reach(boss, ladle)
		await finish()
	check(float(lengths[1.0]) > 0.0 and absf(float(lengths[LADLE_SCALE]) / float(lengths[1.0]) - LADLE_SCALE) <= 0.05, "§8ян.8 her ladle x1.5: %.2f m against %.2f" % [lengths[LADLE_SCALE], lengths[1.0]])
	check_near(float(bodies[LADLE_SCALE]), float(bodies[1.0]), "§8ян.8 she the size she was (her body)", 0.001)
	return true


## perform(LADLE) watched to its blow from above (6 s at most).
func _ladle_reach(boss: Enemy, ladle: Node3D) -> void:
	var arc := game_knob(&"boss/cook/ladle_range") + boss.body_radius
	var circle := boss.body_radius + 2.0 * game_knob(&"boss/cook/slam_radius")
	var farthest := 0.0
	var seen := player_hits.size()
	var slammed := false
	boss.call(&"perform", Boss.LADLE)
	var until := clock.now + 6.0
	while clock.now < until and not slammed:
		await physics_frames(1)
		place_player(HERO)
		for corner in _corners(ladle):
			farthest = maxf(farthest, flat_distance(corner, boss.global_position))
		while seen < player_hits.size():
			slammed = slammed or player_hits[seen].tag == Boss.SLAM_TAG
			seen += 1
		if slammed:
			var low := _lowest(ladle)
			var aim := (player.global_position - boss.global_position) * Vector3(1, 0, 1)
			var centre := boss.global_position + aim.normalized() * (boss.body_radius + game_knob(&"boss/cook/slam_radius"))
			check(low.y - boss.global_position.y <= 0.15 + 0.05, "§8ян.8/33.10b at the blow from above the ladle on the floor: its lowest %.2f m up" % (low.y - boss.global_position.y))
			check(flat_distance(low, centre) <= game_knob(&"boss/cook/slam_radius") + SLACK, "§8ян.8/33.10b at the blow from above the ladle in its circle: %.2f m off its middle" % flat_distance(low, centre))
	check(slammed, "control: her ladle's blow from above came")
	check(farthest > 0.0 and farthest <= arc + SLACK, "§8ян.8 her ladle never past the series' arc: %.2f m (the arc %.2f)" % [farthest, arc])
	check(farthest <= circle + SLACK, "§8ян.8 her ladle never past the blow's circle: %.2f m (its far edge %.2f)" % [farthest, circle])


## The cook `ahead` m to the hero's right, still (no turn of the heads, no walk), stepped in; null (and PENDING)
## while the game has no boss/cook/ladle_scale.
func _cook(run_seed: int, knobs: Dictionary, ahead: float) -> Enemy:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	if Tuning.default_of(&"boss/cook/ladle_scale") <= 0.0 and not Tuning.has_key(&"boss/cook/ladle_scale"):
		pending("§8ян.8 the cook's ladle and puddles - awaits boss/cook/ladle_scale in the game")
		await finish()
		return null
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(ahead, 0.0, 0.0)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	return boss


## The world corners of the meshes under `node`.
static func _corners(node: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		var box := (mesh as MeshInstance3D).get_aabb()
		for i in 8:
			out.append((mesh as MeshInstance3D).global_transform * box.get_endpoint(i))
	return out


## The ladle's corners along its +Y from its origin: Vector2(least, most).
static func _along(ladle: Node3D) -> Vector2:
	var up := ladle.global_basis.y.normalized()
	var out := Vector2(INF, -INF)
	for corner in _corners(ladle):
		var d := (corner - ladle.global_position).dot(up)
		out = Vector2(minf(out.x, d), maxf(out.y, d))
	return out


## The ladle's lowest corner in the world.
static func _lowest(ladle: Node3D) -> Vector3:
	var best := Vector3(0.0, INF, 0.0)
	for corner in _corners(ladle):
		if corner.y < best.y:
			best = corner
	return best
