## A room left at once takes along what its fight left lying: no corpse, no dust and no mark of it in the room built
## next, whichever door led there. The bodies of the ones still standing are the waves' own to take away.
extends "res://tests/qa/qa_base.gd"

const WALL_SLAM := preload("res://art/wall_slam_look.gd")
const SEED := 4242
## The next room built, seconds of frames at most.
const DARK_LIMIT := 3.0


func _corpses() -> Array[Node]:
	return tree.get_nodes_in_group(CharacterVisual.CORPSES_GROUP).filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion())


## The room's enemies killed as they come, the first open door taken the moment it opens; the corpses lying then.
func _out_at_once() -> int:
	await clear_room()
	var room: int = director.run.room
	for step in 120:
		RunSteps.answer_finds(director)
		if not open_doors().is_empty():
			break
		await physics_frames(1)
	var lying := _corpses().size()
	var door := open_doors()[0]
	door.entered.emit(door.kind)
	for step in ceili(DARK_LIMIT * 60.0):
		if director.run.room != room and director.room_fade() != null and not director.room_fade().coming:
			break
		await physics_frames(1)
	await physics_frames(3)
	check(director.run.room != room, "control: the next room built")
	return lying


func test_a_room_left_at_once_leaves_no_corpse_in_the_next() -> bool:
	await start_main(SEED)
	var met := 0
	for step in 3:
		met += await _out_at_once()
		check(_corpses().is_empty(), "room %d: %d corpse(s) of the room before in it" % [director.run.room, _corpses().size()])
	check(met > 0, "control: corpses lay as the rooms were left")
	await finish()
	return true


## The look of a blow by the waves' enemies, of a shot by the drum's effects; an enemy still standing as the room is
## rebuilt is not the leavings'.
func test_the_dust_and_the_marks_go_with_their_room() -> bool:
	await start_main(SEED)
	var enemy := spawn(&"creep", Vector3.ZERO)
	var looks: Array[Node3D] = [
		ChamberFx.dust_ring(waves, Vector3.ZERO, 1.0),
		WALL_SLAM.crack(enemy, Vector3(4.0, 0.0, 0.0), Vector3.LEFT),
		ChamberFx.dust_ring(effects, Vector3.ZERO, 1.0),
	]
	check(looks.all(func(look: Node3D) -> bool: return look != null), "control: the looks are there")
	arena.rebuilding.emit()
	check(not enemy.is_queued_for_deletion(), "an enemy standing is not swept with the looks")
	await _out_at_once()
	for look: Variant in looks:
		check(not is_instance_valid(look), "gone with its room: %s" % (str(look) if is_instance_valid(look) else ""))
	await finish()
	return true
