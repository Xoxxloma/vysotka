## Task 79.6 (docs/tasks/79_playtest_task78.md; design.md §8яэ.4; the author on task-78: «у последнего
## босса когда он дает волну штамп и крест накрест две линии - от линий тяжело уйти у них слишком
## мелкое окно ... будто нужно либо дыры в линиях именно на тройную атаку сделать проще»; «в целом темп
## и качество драки с боссом хорошее»): the crossed lines' gaps wider (kadr/res_gap_cross), and while
## they go no stamp lies in their gaps; a line alone and his tempo as before.
## Red on the old code: the crossed gaps were kadr/res_gap 3 m, a volley on a hero in the crossed gaps
## laid its plate on him there (tests 1-2).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const SOURCE := &"test_kadrovik79"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	super()


## Him standing, not fighting (his intro long), the hero at `hero_at`.
func _still(hero_at: Vector3) -> Kadrovik:
	Tuning.add_modifier(SOURCE, &"kadr/intro_sec", Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"kadr_test"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero_at.x, hero_at.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero_at
	add_node(_player)
	_player.control_enabled = false
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	kadr.position = Vector3(0.0, 0.0, -6.0)
	_arena.add_child(kadr)
	return kadr


func _clear() -> void:
	for group: StringName in [STAMP.GROUP, RESOLUTION.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.free()


func test_the_crossed_gaps_wider_a_line_alone_as_before() -> bool:
	check_near(Kadrovik.TUNING[&"kadr/res_gap"], 3.0, "a line alone: kadr/res_gap 3 m as before")
	check_near(Kadrovik.TUNING[&"kadr/res_gap_cross"], 4.5, "79.6 the crossed two: kadr/res_gap_cross 4.5 m")
	var kadr := _still(Vector3(2.0, 0.0, 3.0))
	await physics_frames(2)
	kadr.section = 1
	_clear()
	kadr.moves.call(&"run", &"circular+resolution_cross")
	var lines := tree.get_nodes_in_group(RESOLUTION.GROUP)
	check_eq(lines.size(), 2, "control: two lines with the ring")
	for line in lines:
		check_near(float(line.get(&"gap")), 4.5, "79.6 each crossed line's gap 4.5 m")
	_clear()
	kadr.moves.call(&"run", &"resolution")
	lines = tree.get_nodes_in_group(RESOLUTION.GROUP)
	check(lines.size() == 1 and is_equal_approx(float(lines[0].get(&"gap")), 3.0), "a line alone keeps its 3 m gap")
	return true


func test_no_stamp_in_the_crossed_gaps() -> bool:
	var kadr := _still(Vector3(2.0, 0.0, 3.0))
	await physics_frames(2)
	kadr.section = 1
	_clear()
	kadr.moves.call(&"run", &"circular+resolution_cross")
	var lines := tree.get_nodes_in_group(RESOLUTION.GROUP)
	check_eq(lines.size(), 2, "control: the crossed two")
	if lines.size() != 2:
		return true
	# The hero where both gaps meet: the volley aimed at him, the run, the row across him.
	var meet := Vector3.ZERO
	for line in lines:
		if bool(line.get(&"along_z")):
			meet.x = float(line.get(&"gap_at"))
		else:
			meet.z = float(line.get(&"gap_at"))
	_player.global_position = meet
	await physics_frames(1)
	var half := Kadrovik.TUNING[&"kadr/stamp_size"] * 0.5
	for step: StringName in [&"stamp", &"stamp_run", &"visa_across"]:
		for node in tree.get_nodes_in_group(STAMP.GROUP):
			node.free()
		kadr.moves.call(&"run", step)
		await seconds(1.0)
		var stamps := tree.get_nodes_in_group(STAMP.GROUP)
		check(not stamps.is_empty(), "control: %s laid its stamps" % step)
		for stamp in stamps:
			var at := (stamp as Node3D).global_position
			for line in lines:
				if not is_instance_valid(line):
					continue
				var on := at.x if bool(line.get(&"along_z")) else at.z
				check(absf(on - float(line.get(&"gap_at"))) >= float(line.get(&"gap")) * 0.5 + half - 0.01,
					"79.6 %s: no plate in a crossed gap (%.2f off its centre, %.2f the clear)" % [step, absf(on - float(line.get(&"gap_at"))), float(line.get(&"gap")) * 0.5 + half])
	return true


## With no crossed lines a stamp lies where it is aimed, as before (the line and its gap's stamp of 78.5 too).
func test_stamps_elsewhere_as_before() -> bool:
	var kadr := _still(Vector3(2.0, 0.0, 3.0))
	await physics_frames(2)
	kadr.section = 1
	_clear()
	kadr.moves.call(&"run", &"resolution+stamp_gap")
	var lines := tree.get_nodes_in_group(RESOLUTION.GROUP)
	var stamps := tree.get_nodes_in_group(STAMP.GROUP)
	if lines.size() == 1 and stamps.size() == 1:
		var at := (stamps[0] as Node3D).global_position
		var across := at.x if bool(lines[0].get(&"along_z")) else at.z
		check_near(across, float(lines[0].get(&"gap_at")), "78.5 a line alone: its stamp in its gap as before", 0.01)
	else:
		check(false, "control: the line and its stamp")
	return true
