## Task 5 (rules §10.8, D-042): a zone of an enemy's attack is its outline and a
## see-through fill (`telegraph/fill_alpha`, 0.3), so the floor, the enemies and
## the hero show under it; a thin line (an aim line, an edge) stays solid. A
## fainter zone (a strip under another, a timer growing) is fainter in both.
extends TestCase

const KEY := &"telegraph/fill_alpha"

var _mark: Telegraph


func cleanup() -> void:
	super.cleanup()
	Tuning.set_value(KEY, Telegraph.TUNING[KEY])


func _begin() -> void:
	Tuning.set_value(KEY, Telegraph.TUNING[KEY])
	_mark = Telegraph.new()
	add_node(_mark)


## The alphas of the drawn triangles that cover `point` (flat).
func _alphas_at(point: Vector3) -> Array[float]:
	var out: Array[float] = []
	var at := Vector2(point.x, point.z)
	for surface in _mark.mesh.get_surface_count():
		var arrays := _mark.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in range(0, points.size() - 2, 3):
			if Geometry2D.point_is_inside_triangle(
				at, Vector2(points[i].x, points[i].z), Vector2(points[i + 1].x, points[i + 1].z), Vector2(points[i + 2].x, points[i + 2].z)
			):
				out.append(snappedf(colours[i].a, 0.001))
	return out


func _max(alphas: Array[float]) -> float:
	var most := 0.0
	for alpha in alphas:
		most = maxf(most, alpha)
	return most


## True when the only alpha drawn there is `value` (vertex colours keep 8 bits).
func _only(alphas: Array[float], value: float) -> bool:
	return alphas.size() == 1 and absf(alphas[0] - value) <= 0.006


func _has(alphas: Array[float], value: float) -> bool:
	return alphas.any(func(alpha: float) -> bool: return absf(alpha - value) <= 0.006)


func test_a_zone_is_an_outline_and_a_see_through_fill() -> bool:
	_begin()
	check_near(Telegraph.fill_alpha(), 0.3, "the fill: 30 % by the rules")
	# A creep's swing: a sector 1.6 m long ahead of (0, 0, 0) along +Z.
	var sector := Telegraph.sweep_outline(Vector3.ZERO, Vector3.BACK, 1.6, deg_to_rad(50.0), 0.0)
	_mark.show_polygon(sector)
	var inside := _alphas_at(Vector3(0.07, 0.0, 0.83))
	check(_only(inside, 0.3), "inside: the fill alone, see-through: %s" % [inside])
	var by_border := _alphas_at(Vector3(0.0, 0.0, 1.6 - Telegraph.RING_WIDTH * 0.5).rotated(Vector3.UP, 0.04))
	check_near(_max(by_border), Telegraph.ALPHA_STRONG, "along its border the outline", 0.006)
	check(_alphas_at(Vector3(0.0, 0.0, 1.6 + Telegraph.RING_WIDTH * 0.5).rotated(Vector3.UP, 0.04)).is_empty(), "the outline inside the zone: not past it")
	# The knob.
	Tuning.set_value(KEY, 0.25)
	_mark.show_polygon(sector)
	check(_only(_alphas_at(Vector3(0.07, 0.0, 0.83)), 0.25), "the fill is the knob's")
	# A fainter zone, fainter in both.
	Tuning.set_value(KEY, 0.3)
	_mark.show_polygon(sector, Telegraph.ALPHA_ZONE * 0.6)
	check(_only(_alphas_at(Vector3(0.07, 0.0, 0.83)), 0.18), "a fainter fill")
	check_near(_max(_alphas_at(Vector3(0.0, 0.0, 1.6 - Telegraph.RING_WIDTH * 0.5).rotated(Vector3.UP, 0.04))), Telegraph.ALPHA_STRONG * 0.6, "a fainter outline", 0.006)
	# A stronger one (a grab about to close) no more than the full zone.
	_mark.show_polygon(sector, Telegraph.ALPHA_STRONG)
	check(_only(_alphas_at(Vector3(0.07, 0.0, 0.83)), 0.3), "never more than the fill")
	return true


func test_a_wide_strip_is_a_zone_and_a_thin_line_stays_solid() -> bool:
	_begin()
	# The brute's piston: a strip 1.2 m wide.
	_mark.show_line(Vector3.ZERO, Vector3(4.0, 0.0, 0.0), 1.2, Telegraph.ALPHA_ZONE)
	check(_only(_alphas_at(Vector3(1.3, 0.0, 0.17)), 0.3), "a wide strip: the fill in its middle")
	check_near(_max(_alphas_at(Vector3(1.3, 0.0, 0.6 - Telegraph.RING_WIDTH * 0.5))), Telegraph.ALPHA_STRONG, "and its outline along its side", 0.006)
	# A shooter's aim line: 0.16 m, solid.
	_mark.show_line(Vector3.ZERO, Vector3(4.0, 0.0, 0.0), 0.16, Telegraph.ALPHA_STRONG)
	check(_only(_alphas_at(Vector3(1.3, 0.0, 0.03)), Telegraph.ALPHA_STRONG), "a thin line: solid, as it was")
	return true


func test_a_circle_and_a_blast_fill_their_timer_see_through() -> bool:
	_begin()
	_mark.show_circle(Vector3.ZERO, 3.0, 1.0)
	check(_only(_alphas_at(Vector3(0.53, 0.0, 0.41)), 0.3), "the circle's timer: the fill")
	check_near(_max(_alphas_at(Vector3(3.0 - Telegraph.RING_WIDTH * 0.5, 0.0, 0.0).rotated(Vector3.UP, TAU / Telegraph.CIRCLE_SEGMENTS * 0.5))), Telegraph.ALPHA_STRONG, "its ring: the outline", 0.006)
	var outline := Telegraph.circle_points(Vector3.ZERO, 2.0)
	_mark.show_blast(Vector3.ZERO, outline, 2.0, 1.0)
	check(_has(_alphas_at(Vector3(0.53, 0.0, 0.41)), 0.3), "the blast's timer: the fill")
	check(not _has(_alphas_at(Vector3(0.53, 0.0, 0.41)), Telegraph.ALPHA_ZONE), "not the old half-red")
	return true


## A real zone: a creep's swing on the floor.
func test_a_creep_s_swing_shows_the_floor_under_it() -> bool:
	_begin()
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Creep
	var target := Node3D.new()
	add_node(target)
	target.position = Vector3(0.0, 0.0, 1.0)
	creep.setup(target, null)
	add_node(creep)
	var drawn := false
	for i in 240:
		await physics_frames(1)
		if creep.telegraph.visible:
			drawn = true
			break
	check(drawn, "control: the creep winds up its swing")
	if drawn:
		_mark = creep.telegraph
		# Within its zone: the mean of the points of its fill, a little off its seams.
		var points: PackedVector3Array = _mark.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var ahead := Vector3.ZERO
		for point in points:
			ahead += point / points.size()
		ahead += Vector3(0.013, 0.0, 0.017)
		check(_has(_alphas_at(ahead), 0.3), "its swing: the see-through fill, got %s" % [_alphas_at(ahead)])
		check(_max(_alphas_at(ahead)) <= 0.3 + 0.006, "nothing more opaque over its middle")
	return true


## Q-18: the brute's piston strip and charge path are a full zone (0.3 / 0.85),
## their timer a second fill over the part grown with a white front across; a
## hazard on the path is lit with a ring (rules §2а.8).
func test_a_path_is_a_full_zone_its_timer_with_a_white_front() -> bool:
	_begin()
	_mark.show_path(Vector3.ZERO, Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, -1.5), 1.2, [[Vector3(0.0, 0.0, -3.0), 0.9]])
	check(_only(_alphas_at(Vector3(0.17, 0.0, -2.6)), 0.3), "past the timer: the full fill, got %s" % [_alphas_at(Vector3(0.17, 0.0, -2.6))])
	check_near(_max(_alphas_at(Vector3(0.6 - Telegraph.RING_WIDTH * 0.5, 0.0, -2.1))), Telegraph.ALPHA_STRONG, "its outline at full strength", 0.006)
	var timer := _alphas_at(Vector3(0.17, 0.0, -0.7))
	check(timer.size() == 2 and _has(timer, 0.3), "the timer: a second fill over it, got %s" % [timer])
	var front := Vector3(0.17, 0.0, -1.5 + Telegraph.TIMER_EDGE * 0.5)
	var white := false
	for surface in _mark.mesh.get_surface_count():
		var arrays := _mark.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in range(0, points.size() - 2, 3):
			if colours[i].r > 0.95 and colours[i].g > 0.95 and colours[i].b > 0.95 and Geometry2D.point_is_inside_triangle(
				Vector2(front.x, front.z), Vector2(points[i].x, points[i].z), Vector2(points[i + 1].x, points[i + 1].z), Vector2(points[i + 2].x, points[i + 2].z)
			):
				white = true
	check(white, "the timer's front: a white line across")
	var on_ring := Vector3(0.0, 0.0, -3.0) + Vector3(0.9 - Telegraph.HAZARD_RING_WIDTH * 0.5, 0.0, 0.0).rotated(Vector3.UP, TAU / Telegraph.CIRCLE_SEGMENTS * 0.5)
	check(_has(_alphas_at(on_ring), Telegraph.ALPHA_STRONG), "§2а.8 a ring round the hazard on it")
	return true
