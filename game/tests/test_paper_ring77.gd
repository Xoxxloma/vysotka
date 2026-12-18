## Task 77.5 (docs/tasks/77_playtest_task76.md; the author: «круг бумаг у босса сломан -
## листы слишком близко друг к другу и не читаются плюс сама текстура сломалась и временами
## улетает куда то за предел экрана»): the Kadrovik's ring of sheets («Циркуляр»). Its sheets
## apart - a gap of a sheet at least between two, each read as a sheet from above, and still
## a ring of them (no more than two steps apart); each keeps its place round the ring as it
## grows, never jumping round it from tick to tick; drawn where they are set (no physics
## interpolation, which drew a sheet stretched between two far places); its red band a
## mesh the renderer holds whole.
extends TestCase

const CIRCULAR := preload("res://enemies/kadr_circular.gd")
## A sheet's width along the band (the Kadrovik's paper: 0.42 m).
const SHEET := 0.42
## The most between two neighbours while the ring is not past its last doubling (task 77.5:
## 0.9 m to twice that along the band; a chord is a hair shorter than its arc).
const MOST_APART := 1.85
## RenderingServer::MAX_MESH_SURFACES.
const MESH_SURFACES := 256
const HALL := Rect2(-15.0, -15.0, 30.0, 30.0)


func _ring(speed: float, gaps: Array[Vector2] = []) -> Node3D:
	var ring: Node3D = CIRCULAR.new().setup(null, Vector3.ZERO, HALL, 2.0, speed, 0.6, 0.1, 16.0, 4.0, gaps)
	add_node(ring)
	return ring


func _spots(ring: Node3D) -> PackedVector3Array:
	return ring.call(&"sheet_spots") as PackedVector3Array


func _nearest(spots: PackedVector3Array, index: int) -> float:
	var nearest := INF
	for j in spots.size():
		if j != index:
			nearest = minf(nearest, spots[j].distance_to(spots[index]))
	return nearest


func test_sheets_apart_and_still_a_ring() -> bool:
	var ring := _ring(4.0)
	var looked := 0
	var close := 0
	var sparse := 0
	var worst := Vector2(INF, 0.0)
	while is_instance_valid(ring) and float(ring.call(&"reach")) < 14.0:
		await physics_frames(1)
		var spots := _spots(ring)
		if spots.size() < 2:
			continue
		looked += 1
		for i in spots.size():
			var nearest := _nearest(spots, i)
			worst = Vector2(minf(worst.x, nearest), maxf(worst.y, nearest))
			close += 1 if nearest < SHEET * 2.0 else 0
			sparse += 1 if nearest > MOST_APART else 0
	check(looked > 20, "looked at it as it went: %d ticks" % looked)
	check_eq(close, 0, "a sheet's gap at least between two (nearest %.2f m)" % worst.x)
	check_eq(sparse, 0, "still a ring of sheets (farthest neighbour %.2f m)" % worst.y)
	return true


func test_each_sheet_keeps_its_place() -> bool:
	var ring := _ring(4.0)
	var before := PackedFloat32Array()
	var jumped := 0
	var ticks := 0
	while is_instance_valid(ring) and float(ring.call(&"reach")) < 14.0:
		await physics_frames(1)
		var now := PackedFloat32Array()
		for spot in _spots(ring):
			now.append(atan2(spot.z, spot.x))
		# Every sheet of the tick before is there at the same angle (the hall's walls are
		# past 14 m: none is cut away).
		for angle in before:
			var kept := false
			for other in now:
				kept = kept or absf(angle_difference(angle, other)) < 0.001
			jumped += 0 if kept else 1
		if not before.is_empty():
			ticks += 1
		before = now
	check(ticks > 20, "ticks looked at: %d" % ticks)
	check_eq(jumped, 0, "no sheet moved round the ring")
	return true


func test_sheets_drawn_where_set() -> bool:
	var ring := _ring(4.0)
	await physics_frames(2)
	var sheets := ring.get_node_or_null(^"Sheets") as Node3D
	check(sheets != null, "its sheets")
	if sheets != null:
		check(not sheets.is_physics_interpolated(), "not physics-interpolated (as its red band)")
	return true


func test_band_mesh_held_whole() -> bool:
	# All inside the hall, no gaps: the most pieces its band ever has.
	var ring := _ring(1.0)
	var most := 0
	while is_instance_valid(ring) and float(ring.call(&"reach")) < 2.6:
		await physics_frames(1)
		var band := ring.get_node_or_null(^"Ring") as MeshInstance3D
		if band != null and band.mesh != null:
			most = maxi(most, band.mesh.get_surface_count())
	check(most > 0, "its band drawn")
	check(most <= MESH_SURFACES, "its band's pieces in one mesh: %d of %d" % [most, MESH_SURFACES])
	return true
