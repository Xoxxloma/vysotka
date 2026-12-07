## Tier 2, No. 51 (tier2.md §6, the lead): the shift's big plan board in the
## Brigade's arena - the plan board's model x2.5 of its file, hung by cables
## beside the north door over the north-west lathe, its case's bottom 3.4 m;
## «ПЛАН N %» (HUD_PLAN) still in its panel even at 100 %; from the game's camera
## it covers no floor and stands clear of the wall's board over the door. The
## Brigade tells it the plan, «досрочно» and the plan failed; the wall's board
## the events and, between them, its own slogans; no shift board - the wall's
## the plan as ever (dev3's tests).
extends TestCase

var _hero: Node3D


func _arena() -> Arena:
	var arena := Arena.new()
	arena.layout = AssemblyHall.make()
	add_node(arena)
	return arena


func test_it_hangs_beside_the_door_x2_5() -> bool:
	var arena := _arena()
	await frames(3)
	var boards := arena.find_children(ShiftBoard.NAME, "ShiftBoard", true, false)
	check_eq(boards.size(), 1, "No. 51 the shift's board in the Brigade's arena")
	if boards.is_empty():
		return true
	var board := boards[0] as ShiftBoard
	var at := Vector2(board.global_position.x, board.global_position.z)
	check(at.distance_to(AssemblyHall.SHIFT_BOARD) < 0.05, "beside the door, over the north-west lathe: %s" % at)
	var case := board.find_child("PlanCase", false, false) as Node3D
	check(case != null, "the plan board's model its case")
	if case != null:
		check_near(case.global_basis.get_scale().x, ShiftBoard.MODEL_SCALE, "x2.5 of its file", 0.01)
		var low := INF
		for node in case.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			low = minf(low, (mesh.global_transform * mesh.get_aabb()).position.y)
		check_near(low, AssemblyHall.SHIFT_LOW, "its case's bottom at 3.4 m", 0.05)
	check(board.fits(Strings.of(Brigade.SHIFT_PLAN) % 100), "«ПЛАН 100 %%» still in its panel (%d columns)" % board.columns)
	var cables := 0
	for node in board.get_children():
		if String(node.name).begins_with("Cable"):
			cables += 1
			check((node as Node3D).global_position.y > AssemblyHall.SHIFT_LOW + 2.0, "a cable up into the ceiling")
	check_eq(cables, 2, "hung by two cables")
	# From the game's camera (its middle): the bottom of its case falls past the
	# north wall (no floor under it hidden) and clear of the wall's board.
	var pitch := deg_to_rad(55.0)
	var eye := Vector3(at.x, 0.0, 0.0) + Vector3(0.0, sin(pitch), cos(pitch)) * 24.0
	var edge := Vector3(at.x, AssemblyHall.SHIFT_LOW, at.y + (LedBoard.PLAN_FRONT - LedBoard.PLAN_BACK) * ShiftBoard.MODEL_SCALE)
	var floor_z := eye.z + (edge.z - eye.z) * eye.y / (eye.y - edge.y)
	check(floor_z < -AssemblyHall.SIZE.y * 0.5, "covers no floor: its bottom's ray meets the floor past the wall (%.2f)" % floor_z)
	var walls := arena.find_children("LedBoard*", "LedBoard", true, false).filter(func(node: Node) -> bool: return not node is ShiftBoard)
	for node in walls:
		var wall := node as LedBoard
		var apart := absf(wall.global_position.x - board.global_position.x)
		check(apart > (wall.length + board.columns * LedBoard.PITCH * ShiftBoard.DOT_SCALE) * 0.5, "clear of the wall's board over the door: %.2f m apart" % apart)
	return true


func _brigade() -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


func test_the_plan_on_it_the_events_on_the_wall() -> bool:
	var wall := LedBoard.new()
	wall.breakthroughs = 0
	add_node(wall)
	var shift := ShiftBoard.new()
	shift.plan_case = true
	shift.plan_scale = ShiftBoard.SCALE
	shift.breakthroughs = 0
	add_node(shift)
	shift.position = Vector3(-3.0, 0.0, -6.0)
	var brigade := _brigade()
	await physics_frames(4)
	check(brigade.call(&"_board") == wall, "control: the wall's board the events'")
	check(shift.still and shift.shown == Strings.of(Brigade.SHIFT_PLAN) % roundi(brigade.plan), "No. 51 «ПЛАН N %%» on the shift's board: %s" % shift.shown)
	check(not wall.still, "the wall's board its own slogans meanwhile")
	# An event on the wall, then its slogans again.
	brigade.show_on_wall("СОБЫТИЕ", 0.5)
	check(wall.still and wall.shown == "СОБЫТИЕ", "an event on the wall")
	await seconds(0.7)
	check(not wall.still, "its slogans after it")
	# «Досрочно» the shift's board's; the wall's events go on in it.
	brigade.add_plan(100.0)
	check_eq(shift.shown, Strings.of(Brigade.PLAN_DONE_TEXT), "«ПЛАН ВЫПОЛНЕН ДОСРОЧНО» on the shift's board")
	check(shift.is_flashing(), "flashing")
	brigade.show_on_wall("СОБЫТИЕ 2", 0.5)
	check_eq(wall.shown, "СОБЫТИЕ 2", "the wall's event not held by «досрочно»")
	await seconds(3.0)
	check(shift.shown == Strings.of(Brigade.SHIFT_PLAN) % roundi(brigade.plan), "the plan again after it: %s" % shift.shown)
	return true
