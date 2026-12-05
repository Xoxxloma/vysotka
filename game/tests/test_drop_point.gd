## Rules §8б.7 (7ea37d3; the gate's step 7 flake): the container of an elite
## knocked into a pit or off the gallery's edge, or over a chute hatch, lies at
## the nearest walkable point by the rim - over the hole nobody could take it. On
## the floor it lies where the elite died; by the shaft, in front of its edge, as
## before. The module of §8а (run/rewards 0) lies by the same rule.
extends TestCase

## A room of 24 x 16 m: a pit of 2 x 2.5 m, the gallery's edge along the south
## wall, a hatch, the shaft at the north.
const PIT := Rect2(-6.0, 0.0, 2.0, 2.5)
const EDGE := Rect2(-12.0, 6.0, 24.0, 2.0)
const HATCH := Rect2(4.0, 0.0, 1.5, 1.5)


func _arena() -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"drop_room"
	layout.size = Vector2(24.0, 16.0)
	layout.player_spawn = Vector2(0.0, 3.0)
	layout.drops = [PIT, EDGE] as Array[Rect2]
	layout.hatches = [HATCH] as Array[Rect2]
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _director(arena: Arena) -> RunDirector:
	var director := RunDirector.new()
	director.set(&"_arena", arena)
	return director


func _hit(tag: StringName) -> HitInfo:
	return HitInfo.make(999.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, tag)


func _check_reachable(arena: Arena, point: Vector3, from: Vector3, label: String) -> void:
	check(not arena.drop_at(point) and not EnvTargets.hatch_at(arena, point), "%s: not over the hole (%s)" % [label, point.snappedf(0.01)])
	check(arena.nav.is_walkable_line(point, point), "%s: walkable" % label)
	check(Enemy.flat_distance(point, from) < 3.0, "%s: by the rim, not far (%.2f m)" % [label, Enemy.flat_distance(point, from)])


func test_a_reward_over_a_hole_lies_by_its_rim() -> bool:
	var arena := _arena()
	await physics_frames(2)
	var director := _director(arena)
	var in_pit := Vector3(-5.0, 0.0, 1.2)
	_check_reachable(arena, director.call(&"_drop_point", in_pit, _hit(EnvTarget.TAGS[EnvTarget.KIND_EDGE])), in_pit, "§8б.7 knocked into the pit")
	var off_edge := Vector3(2.0, 0.0, 6.6)
	_check_reachable(arena, director.call(&"_drop_point", off_edge, _hit(EnvTarget.TAGS[EnvTarget.KIND_EDGE])), off_edge, "§8б.7 off the gallery's edge")
	var on_hatch := Vector3(4.7, 0.0, 0.7)
	_check_reachable(arena, director.call(&"_drop_point", on_hatch, _hit(EnvTarget.TAGS[EnvTarget.KIND_HATCH])), on_hatch, "§8б.7 down the hatch")
	var floor_point := Vector3(0.0, 0.0, 2.0)
	check_eq(director.call(&"_drop_point", floor_point, _hit(&"")), floor_point, "on the floor: where it died")
	# Out of the tree: freed by hand, or its resources outlive the run.
	director.free()
	return true


## §8б.7 through the elite's own drop: its container by the pit's rim, and the
## module of §8а (run/rewards 0) by the same _drop_point.
func test_the_containers_of_an_elite_knocked_into_a_pit() -> bool:
	var arena := _arena()
	await physics_frames(2)
	var director := _director(arena)
	var drum := DrumController.new()
	add_node(drum)
	director.set(&"_drum", drum)
	var elite := Node3D.new()
	add_node(elite)
	elite.global_position = Vector3(-5.2, 0.0, 1.0)
	director.call(&"_elite_drop", elite, _hit(EnvTarget.TAGS[EnvTarget.KIND_EDGE]))
	var containers: Array = director.get_augment_pickups()
	check_eq(containers.size(), 1, "control: a container")
	if containers.size() == 1:
		_check_reachable(arena, (containers[0] as Node3D).global_position, elite.global_position, "§8б.7 the container")
	director.free()
	return true
