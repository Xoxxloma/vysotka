## Acceptance, rules §8як.18 as task 48.9 changed it (the author, 11 Dec: the ring alone read as an
## attack's red floor - «тонкий круг и плюсики поплотнее», «92 плюсика»; code 018f7f73, rules 2ff45295):
##   - the thin pulsing red ring by the edge stays; inside it thin red pluses near the floor, 1.17 a
##     square metre (92 in the 5 m aura), spread even, none nearer another than 0.65 m; each floats up
##     0.25 m (below the knee) over 3 s, coming and melting, all out of step;
##   - on the room's floor alone: none nearer than 0.25 m to a wall, the shaft, a hatch or a drop; cut
##     again as the healer moves 0.2 m;
##   - an elite healer: its ring thicker, 1.5 times the pluses, their lines thicker, opaque;
##   - a huge aura (the fused's 13.5 m): as dense, 700 at most;
##   - its death: the ring torn as before; the pluses blown 2.5 m out at once, gone in 0.4 s; only those
##     whose way stays over the floor fly;
##   - their colour Palette.DANGER; a thin plus, never on white.
## Read by game-developer-3's names: the ring AuraRing under the healer and its child AuraPluses (a
## MultiMeshInstance3D, a quad a plus; points(drawn) - their x, z; its shader's radius_m, rise_m, life,
## arm, strength, color, burst, blow_m), the burst AuraBurst with its own AuraPluses. The floor, walls
## and holes are the room's layout (its bounds, shaft, hatches, drops) - measured here, not by the code's.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const RADIUS := 5.0
const PICK := 92
const DENSITY := 92.0 / (PI * 25.0)
const APART := 0.65
const RISE := 0.25
const LIFE := 3.0
const MARGIN := 0.25
const STEP := 0.2
const ELITE := 1.5
const HUGE := 13.5
const MOST := 700
const BLOW := 2.5
const BURST_SEC := 0.4
const FUSED := "res://enemies/fused.tscn"
const KNOBS := {&"support/aura_radius": RADIUS, &"creep/damage": 0.0, &"brute/damage": 0.0,
		&"shooter/rivet_damage": 0.0, &"player/max_hp": 100000.0}


func _setup(run_seed: int) -> void:
	await start_main(run_seed, KNOBS)
	no_hit_stop()
	await stage()
	var half := arena.layout.size * 0.5
	place_player(arena.to_global(Vector3(half.x - 1.0, 0.0, half.y - 1.0)))
	await physics_frames(2)
	var layout := arena.layout
	print("PLUSES room %s %s: shaft %s, hatches %s, drops %s" % [layout.id, layout.size, layout.shaft, layout.hatches, layout.drops])


## The pluses of `enemy`'s aura (AuraRing's AuraPluses), null without.
static func _pluses_of(enemy: Node) -> MultiMeshInstance3D:
	var ring := enemy.find_child("AuraRing", true, false) if is_instance_valid(enemy) else null
	return ring.get_node_or_null(^"AuraPluses") as MultiMeshInstance3D if ring != null else null


## Where they are (x, z): those drawn, or those cut.
static func _points(pluses: MultiMeshInstance3D, drawn: bool = true) -> Array[Vector2]:
	if pluses == null:
		return [] as Array[Vector2]
	var out: Array[Vector2] = pluses.call(&"points", drawn)
	return out


static func _nearest_pair(points: Array[Vector2]) -> float:
	var nearest := INF
	for i in points.size():
		for j in range(i + 1, points.size()):
			nearest = minf(nearest, points[i].distance_to(points[j]))
	return nearest


static func _look(pluses: MultiMeshInstance3D, key: StringName) -> Variant:
	var look := pluses.material_override as ShaderMaterial if pluses != null else null
	return COLORS.shader_value(look, key) if look != null else null


## How far `point` (x, z of the world) is in on the room's floor: off its walls, its shaft, hatches
## and drops (below 0: past a wall or over a hole).
func _floor_margin(point: Vector2) -> float:
	var layout := arena.layout
	var local := point - Vector2(arena.global_position.x, arena.global_position.z)
	var box := layout.bounds()
	var margin := minf(minf(local.x - box.position.x, box.end.x - local.x), minf(local.y - box.position.y, box.end.y - local.y))
	for hole in _holes():
		margin = minf(margin, _off(local, hole))
	return margin


func _holes() -> Array[Rect2]:
	var holes: Array[Rect2] = []
	if arena.layout.has_shaft():
		holes.append(arena.layout.shaft)
	holes.append_array(arena.layout.hatches)
	holes.append_array(arena.layout.drops)
	return holes


## How far `point` is off `rect` (below 0 inside it).
static func _off(point: Vector2, rect: Rect2) -> float:
	var dx := maxf(rect.position.x - point.x, point.x - rect.end.x)
	var dy := maxf(rect.position.y - point.y, point.y - rect.end.y)
	if dx <= 0.0 and dy <= 0.0:
		return maxf(dx, dy)
	return Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()


## A free spot (x, z of the room) `off` m from a wall or a hole, facing it: [spot, the way to it] -
## the first of the holes, then the walls; [] without one.
func _by_an_edge(off: float, holes_first: bool) -> Array:
	var layout := arena.layout
	var box := layout.bounds()
	var edges: Array = []
	for hole in _holes():
		for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var mid := hole.get_center() + side * (absf(side.x) * hole.size.x + absf(side.y) * hole.size.y) * 0.5
			edges.append([mid + side * off, -side])
	var walls: Array = []
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var mid := box.get_center() + side * (absf(side.x) * box.size.x + absf(side.y) * box.size.y) * 0.5
		for along: float in [0.0, -2.0, 2.0, -4.0, 4.0]:
			walls.append([mid - side * off + Vector2(side.y, side.x) * along, side])
	for pair: Array in (edges + walls if holes_first else walls):
		var at: Vector2 = pair[0]
		if layout.is_free(at, 0.8) and box.grow(-1.0).has_point(at):
			return [arena.to_global(Vector3(at.x, 0.0, at.y)), Vector3((pair[1] as Vector2).x, 0.0, (pair[1] as Vector2).y)]
	return []


## The point nearest the room's centre with `clear` m of floor round it (chambers23's).
func _open_spot(clear: float) -> Vector3:
	var best := arena.to_global(Vector3.ZERO)
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				best = arena.to_global(Vector3(x, 0.0, z))
				best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _spawn_path(path: String, at: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	await physics_frames(3)
	return enemy


## The phase of each plus (its custom's b) as the multimesh holds it; the node's own list when the
## renderer keeps none (headless).
static func _phases(pluses: MultiMeshInstance3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var held := false
	for i in pluses.multimesh.instance_count:
		var custom := pluses.multimesh.get_instance_custom_data(i)
		out.append(custom.b)
		# Headless the multimesh hands back Color() - (0, 0, 0, 1) - for every custom: its place and
		# phase nought; the node's own list then.
		held = held or custom.r != 0.0 or custom.g != 0.0 or custom.b != 0.0
	if held:
		return out
	var kept: Variant = pluses.get(&"_phases")
	return kept if kept is PackedFloat32Array else PackedFloat32Array()


## 92 in the 5 m aura, inside the ring, none nearer another than 0.65 m, spread even; they float up
## 0.25 m over 3 s, out of step; the danger's red, thin, never on white.
func test_ninety_two_thin_red_pluses_spread_even_and_out_of_step() -> bool:
	await _setup(48901)
	var healer := spawn(&"support", _open_spot(RADIUS + 0.5))
	await physics_frames(3)
	var ring := healer.find_child("AuraRing", true, false) as GeometryInstance3D
	check(ring != null and ring.is_visible_in_tree(), "§8як.18 the thin ring stays (AuraRing)")
	var pluses := _pluses_of(healer)
	check(pluses != null and pluses.is_visible_in_tree(), "48.9 the pluses inside it (AuraPluses)")
	if pluses == null:
		await finish()
		return true
	var all := _points(pluses) + _points(pluses, false)
	print("PLUSES 5 m: %d quads, %d drawn" % [pluses.multimesh.instance_count, _points(pluses).size()])
	check_eq(pluses.multimesh.instance_count, PICK, "§8як.18 92 pluses in the 5 m aura (1.17 a square metre)")
	check_eq(all.size(), PICK, "control: a place for each")
	var centre := Vector2(healer.global_position.x, healer.global_position.z)
	var farthest := 0.0
	var quarters := [0, 0, 0, 0]
	var inner := 0
	for at in all:
		var off := at - centre
		farthest = maxf(farthest, off.length())
		quarters[(1 if off.x >= 0.0 else 0) + (2 if off.y >= 0.0 else 0)] += 1
		inner += 1 if off.length() < RADIUS * 0.5 else 0
	var nearest := _nearest_pair(all)
	print("PLUSES 5 m: nearest pair %.3f m, farthest %.2f m, quarters %s, inner half %d" % [nearest, farthest, quarters, inner])
	check(farthest <= RADIUS, "§8як.18 all inside the ring: the farthest %.2f m" % farthest)
	check(nearest >= APART - 0.005, "§8як.18 none nearer another than 0.65 m: %.3f" % nearest)
	# Spread even: each quarter of the disc a quarter of them, its inner half (a quarter of the area) too.
	for count: int in quarters:
		check(absf(count - PICK * 0.25) <= PICK * 0.08, "§8як.18 spread even: a quarter of the disc holds %d of 92" % count)
	check(absf(inner - PICK * 0.25) <= PICK * 0.08, "§8як.18 spread even: the inner half of the radius holds %d of 92" % inner)
	check_near(float(_look(pluses, &"rise_m")), RISE, "§8як.18 each floats up 0.25 m (below the knee)", 0.01)
	check_near(float(_look(pluses, &"life")), LIFE, "§8як.18 over 3 s", 0.01)
	var phases := _phases(pluses)
	var bins := PackedInt32Array()
	bins.resize(10)
	for phase in phases:
		bins[clampi(floori(phase * 10.0), 0, 9)] += 1
	print("PLUSES phases by tenths: %s" % [bins])
	check(phases.size() == PICK and Array(bins).all(func(n: int) -> bool: return n >= 3), "§8як.18 all out of step: their phases by tenths %s" % [bins])
	_check_red_and_thin(pluses, "the healer's")
	await finish()
	return true


## Their colour the danger's red, no white; a thin plus (its arm's width a third of its size at most).
func _check_red_and_thin(pluses: MultiMeshInstance3D, whose: String) -> void:
	var colour: Variant = _look(pluses, &"color")
	check(colour is Color and (colour as Color).is_equal_approx(Palette.DANGER), "§8як.18 %s pluses Palette.DANGER: %s" % [whose, colour])
	var look := pluses.material_override as ShaderMaterial
	var others: Array[String] = []
	for uniform: Dictionary in look.shader.get_shader_uniform_list():
		var value: Variant = COLORS.shader_value(look, StringName(uniform["name"]))
		if value is Color and COLORS.signal_of(Color((value as Color).r, (value as Color).g, (value as Color).b, 1.0)) != COLORS.RED:
			others.append("%s %s" % [uniform["name"], value])
	check(others.is_empty(), "§8як.18 %s pluses wear no other colour (never on white): %s" % [whose, others])
	var arm := float(_look(pluses, &"arm"))
	check(arm > 0.0 and arm <= 1.0 / 3.0, "§8як.18 %s plus thin: its arm %.2f of its size" % [whose, arm])


## The drawn ones `MARGIN` (less `slack`, the cut's lag) m in from the walls and off the holes; those
## cut all by an edge (within MARGIN a corner's more, and `slack`). Their nearest and farthest.
func _check_cut(pluses: MultiMeshInstance3D, where: String, slack: float) -> void:
	var drawn := _points(pluses)
	var cut := _points(pluses, false)
	var low := INF
	var high := -INF
	for at in drawn:
		low = minf(low, _floor_margin(at))
	for at in cut:
		high = maxf(high, _floor_margin(at))
	check(not drawn.is_empty() and not cut.is_empty(), "control %s: some drawn, some cut (%d, %d)" % [where, drawn.size(), cut.size()])
	check(low >= MARGIN - slack - 0.005, "§8як.18 %s: none drawn nearer than 0.25 m to a wall or a hole - the nearest %.3f m" % [where, low])
	check(cut.is_empty() or high <= MARGIN * sqrt(2.0) + slack + 0.005, "§8як.18 %s: none cut on the open floor - the farthest cut %.3f m in" % [where, high])


## By a hole and by a wall: the drawn ones 0.25 m in at least, those cut by an edge; walking up to it
## 5 cm a frame, never one past a wall or over a hole (cut again each 0.2 m).
func test_on_the_floor_alone_and_cut_again_as_it_moves() -> bool:
	await _setup(48902)
	check(not _holes().is_empty(), "control: the room has a shaft, a hatch or a drop: %s" % arena.layout.id)
	var by_hole := _by_an_edge(1.6, true)
	var by_wall := _by_an_edge(1.6, false)
	check(not by_hole.is_empty() and not by_wall.is_empty(), "control: a free spot by a hole and by a wall")
	var healer := spawn(&"support", _open_spot(1.0))
	await physics_frames(3)
	var pluses := _pluses_of(healer)
	check(pluses != null, "control: its pluses")
	for pair: Array in [by_hole, by_wall]:
		if pluses == null or pair.is_empty():
			continue
		var start: Vector3 = pair[0]
		var way: Vector3 = pair[1]
		healer.global_position = start
		healer.clear_knockback()
		await physics_frames(2)
		_check_cut(pluses, "at %s" % start, 0.0)
		var worst := INF
		for k in 22:
			healer.global_position = start + way * 0.05 * float(k + 1)
			await physics_frames(1)
			for at in _points(pluses):
				worst = minf(worst, _floor_margin(at))
		check(worst >= MARGIN - STEP - 0.005, "§8як.18 walking 1.1 m up to it from %s: none past a wall or over a hole, cut again each 0.2 m - the nearest %.3f m" % [start, worst])
		_note_wall_blocks(pluses)
	await finish()
	return true


## A corridor's wall blocks (its obstacles of the wall's kind): pluses drawn in or by one are a NOTE (the
## lead, 11 Dec: the block hides those in it). One in a block lower than a plus (its top 0.5 m: 0.05 +
## its rise + its half size) is seen through it - that is a defect.
func _note_wall_blocks(pluses: MultiMeshInstance3D) -> void:
	var layout := arena.layout
	var shift := Vector2(arena.global_position.x, arena.global_position.z)
	var space := arena.get_world_3d().direct_space_state
	var by := 0
	var inside := 0
	var lowest := INF
	for at in _points(pluses):
		for index in mini(layout.obstacles.size(), layout.obstacle_kinds.size()):
			if layout.obstacle_kinds[index] != &"wall" or not layout.obstacles[index].grow(MARGIN).has_point(at - shift):
				continue
			by += 1
			if layout.obstacles[index].has_point(at - shift):
				inside += 1
				var y := arena.global_position.y
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, y + 4.0, at.y), Vector3(at.x, y + 0.01, at.y), Layers.WORLD))
				lowest = minf(lowest, (hit["position"] as Vector3).y - y if not hit.is_empty() else 0.0)
			break
	if by > 0:
		print("NOTE §8як.18: %d pluses drawn in or within 0.25 m of a corridor's wall block, %d in one (its lowest top %.2f m; %s)" % [by, inside, lowest, layout.id])
	check(inside == 0 or lowest >= 0.55, "§8як.18 no plus seen through a wall block lower than it: its top %.2f m" % lowest)


## The elite: ring thicker, 138 pluses, lines thicker, opaque. The fused's 13.5 m: as dense, 0.65 m
## apart; a bigger one 700 at most.
func test_an_elite_s_denser_thicker_and_opaque_a_huge_one_as_dense() -> bool:
	await _setup(48903)
	var plain := spawn(&"support", _open_spot(1.0) + Vector3(-1.5, 0.0, 0.0))
	var elite := spawn(&"support", _open_spot(1.0) + Vector3(1.5, 0.0, 0.0), false, true)
	await physics_frames(3)
	var a := _pluses_of(plain)
	var b := _pluses_of(elite)
	check(a != null and b != null and elite.is_elite, "control: both with pluses, one an elite")
	if a != null and b != null:
		check_eq(b.multimesh.instance_count, roundi(PICK * ELITE), "§8як.18 the elite's: 1.5 times the pluses")
		var ring_a := plain.find_child("AuraRing", true, false) as GeometryInstance3D
		var ring_b := elite.find_child("AuraRing", true, false) as GeometryInstance3D
		var width_a := float(COLORS.shader_value(ring_a.material_override as ShaderMaterial, &"width_m"))
		var width_b := float(COLORS.shader_value(ring_b.material_override as ShaderMaterial, &"width_m"))
		check(width_b > width_a, "§8як.18 the elite's ring thicker: %.3f against %.3f m" % [width_b, width_a])
		check(float(_look(b, &"arm")) > float(_look(a, &"arm")), "§8як.18 the elite's lines thicker: %s against %s" % [_look(b, &"arm"), _look(a, &"arm")])
		check(float(_look(b, &"strength")) >= 0.999, "§8як.18 the elite's opaque: %s" % [_look(b, &"strength")])
		var nearest := _nearest_pair(_points(b) + _points(b, false))
		print("PLUSES elite: nearest pair %.3f m" % nearest)
		check(nearest >= APART / sqrt(ELITE) - 0.005, "§8як.18 the elite's spread as even for its 1.5 times: %.3f m" % nearest)
		_check_red_and_thin(b, "the elite's")
	var fused := await _spawn_path(FUSED, _open_spot(1.0) + Vector3(0.0, 0.0, 3.0))
	var c := _pluses_of(fused)
	check(c != null, "control: the fused's aura has its pluses")
	if c != null:
		var all := _points(c) + _points(c, false)
		var centre := Vector2(fused.global_position.x, fused.global_position.z)
		var farthest := 0.0
		for at in all:
			farthest = maxf(farthest, at.distance_to(centre))
		var nearest := _nearest_pair(all)
		print("PLUSES fused: %d quads, nearest pair %.3f m, farthest %.2f m" % [c.multimesh.instance_count, nearest, farthest])
		check(absi(c.multimesh.instance_count - roundi(DENSITY * PI * HUGE * HUGE)) <= 1, "§8як.18 the fused's 13.5 m as dense: %d" % c.multimesh.instance_count)
		check(c.multimesh.instance_count <= MOST, "§8як.18 700 at most")
		check(nearest >= APART - 0.005 and farthest <= HUGE, "§8як.18 the fused's 0.65 m apart, inside its ring: %.3f, %.2f" % [nearest, farthest])
	knob(&"fused/aura_radius", 20.0)
	var bigger := await _spawn_path(FUSED, _open_spot(1.0) + Vector3(0.0, 0.0, -3.0))
	var d := _pluses_of(bigger)
	check(d != null and d.multimesh.instance_count <= MOST and d.multimesh.instance_count > roundi(DENSITY * PI * HUGE * HUGE),
			"§8як.18 a 20 m aura: 700 at most, still more than the 13.5 m's: %d" % (d.multimesh.instance_count if d != null else -1))
	await finish()
	return true


## Its death by a wall: the pluses blown out 2.5 m at once - those whose way stays over the floor, all
## of them - and gone in 0.4 s with the torn ring.
func test_its_death_blows_them_out_over_the_floor_alone() -> bool:
	await _setup(48904)
	var by_wall := _by_an_edge(2.0, false)
	check(not by_wall.is_empty(), "control: a spot 2 m from a wall")
	var spot := _open_spot(1.0)
	if not by_wall.is_empty():
		spot = by_wall[0]
	var healer := spawn(&"support", spot)
	await physics_frames(3)
	var before := _points(_pluses_of(healer))
	var centre := Vector2(healer.global_position.x, healer.global_position.z)
	var killed_at := clock.now
	kill(healer)
	await physics_frames(1)
	var burst := main.find_child("AuraBurst", true, false)
	var blown := burst.get_node_or_null(^"AuraPluses") as MultiMeshInstance3D if burst != null else null
	check(blown != null, "§8як.18 its death: the torn ring (AuraBurst) blows its pluses out")
	if blown == null:
		await finish()
		return true
	var flying := _points(blown)
	var stray := 0
	var held := 0
	var over := 0
	for at in before:
		var way := (at - centre).normalized() * BLOW
		var lowest := INF
		for k in 11:
			lowest = minf(lowest, _floor_margin(at + way * float(k) / 10.0))
		var flies := flying.any(func(p: Vector2) -> bool: return p.distance_to(at) < 0.01)
		over += 1 if flies and lowest < 0.0 else 0
		held += 1 if not flies and lowest >= MARGIN * sqrt(2.0) + 0.005 else 0
	for at in flying:
		stray += 0 if before.any(func(p: Vector2) -> bool: return p.distance_to(at) < 0.01) else 1
	print("PLUSES death: %d drawn, %d blown" % [before.size(), flying.size()])
	check(not flying.is_empty() and flying.size() < before.size(), "control: by the wall some fly, some not (%d of %d)" % [flying.size(), before.size()])
	check_eq(stray, 0, "§8як.18 they fly from where they were")
	check_eq(over, 0, "§8як.18 none flies past a wall or over a hole")
	check_eq(held, 0, "§8як.18 all whose way stays over the floor fly")
	check_near(float(_look(blown, &"blow_m")), BLOW, "§8як.18 blown 2.5 m out", 0.01)
	var gone_at := -1.0
	while clock.now < killed_at + 1.0:
		if not is_instance_valid(blown) or float(_look(blown, &"burst")) >= 0.999:
			gone_at = clock.now
			break
		await physics_frames(1)
	check(gone_at > 0.0 and absf(gone_at - killed_at - BURST_SEC) <= 0.05, "§8як.18 gone in 0.4 s: %.2f" % (gone_at - killed_at))
	await finish()
	return true
