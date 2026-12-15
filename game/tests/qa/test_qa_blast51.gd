## Acceptance, task 51 point 6 (docs/tasks/51_playtest_task50.md; rules §10's line of the beacons: «маячок
## баллона пропадает вместе со взорванным баллоном»), the author on build task-50: «баллон (проп)
## взрывается тоже крайне плохо + баг после взрыва красная точка над ним остается».
## In the real game (main.tscn, the kitchen's room with its gas cylinders): a creep sent into a cylinder
## by the hero's strong strike (RMB) blows it up; then
## - no red beacon over the place where it stood (the other cylinder keeps its own);
## - its blast is seen as it blows (something of it in the air at once) and is over: 4 s later nothing
##   hangs in the air where it stood - no prop, no lamp, no glow, no smoke;
## - what is left of it lies on the floor.
## How the blast looks (the fireball, the smoke, the mark) is the author's to see; its reach and damage
## are test_qa_env's and test_qa_hazards10's.
## Read by the code's names: EnvTargets.targets(arena) (kind barrel, model_override gas_cylinder), the
## room's look's lamps «Beacon…», EnvTarget.is_ready().
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const TOUGH := {
	&"creep/hp": 500.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"psychosis/bonus_max": 0.0,
	&"env/pipe_period": 1000.0, &"env/count_min": 4.0, &"env/count_max": 4.0, &"drum/preset": 1.0,
	&"grab/enabled": 0.0, &"player/max_hp": 100000.0,
}
const GAS_MODEL := "gas_cylinder"
## Higher than this over the floor a thing is «in the air» (what is left of a cylinder lies lower).
const IN_THE_AIR := 0.5
## «Над ним»: this near the place where it stood, flat.
const NEAR := 0.7
## The blast over: its fire and smoke gone by then.
const BLAST_OVER := 4.0


func _cylinders() -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	for target in EnvTargets.targets(arena):
		if target.kind == EnvTarget.KIND_BARREL and String(target.get(&"model_override")) == GAS_MODEL:
			out.append(target)
	return out


## The red beacons of the room's look seen within NEAR of `at`.
func _beacons(at: Vector3) -> int:
	var count := 0
	for node in arena.find_children("Beacon*", "", true, false):
		var lamp := node as Node3D
		if lamp != null and lamp.is_visible_in_tree() and not lamp.is_queued_for_deletion() and flat_distance(lamp.global_position, at) <= NEAR:
			count += 1
	return count


## The visible things of the scene in the air within NEAR of `at` - not lights (a lamp's glass is a
## mesh), not the hero's or an enemy's own.
func _in_the_air(at: Vector3) -> PackedStringArray:
	var out := PackedStringArray()
	for node in tree.root.find_children("*", "VisualInstance3D", true, false):
		var seen := node as VisualInstance3D
		if not seen.is_visible_in_tree() or seen.is_queued_for_deletion() or seen is Light3D:
			continue
		if player.is_ancestor_of(seen) or waves.is_ancestor_of(seen):
			continue
		if seen.global_position.y > IN_THE_AIR and flat_distance(seen.global_position, at) <= NEAR:
			out.append("%s (%.2f m up)" % [tree.root.get_path_to(seen), seen.global_position.y])
	return out


## Red things seen in the air within NEAR of `at`: a mesh whose material is the danger's red.
func _red_in_the_air(at: Vector3) -> PackedStringArray:
	var out := PackedStringArray()
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree() or mesh.is_queued_for_deletion() or mesh.mesh == null:
			continue
		if mesh.global_position.y <= IN_THE_AIR or flat_distance(mesh.global_position, at) > NEAR:
			continue
		var materials: Array[Material] = [mesh.material_override]
		for surface in mesh.mesh.get_surface_count():
			materials.append(mesh.get_active_material(surface))
		for material in materials:
			var base := material as BaseMaterial3D
			if base == null:
				continue
			var colour := base.emission if base.emission_enabled else base.albedo_color
			if COLORS.signal_of(colour) == COLORS.RED:
				out.append("%s %s" % [arena.get_path_to(mesh), colour.to_html()])
				break
	return out


func test_a_blown_cylinder_leaves_no_red_beacon_and_nothing_in_the_air() -> bool:
	await start_main(51601, TOUGH)
	no_hit_stop()
	await stage()
	# The cylinders stand in the kitchen (test_qa_hazards10's way: the room built for the test).
	arena.build(PlaceRooms.make(PlaceRooms.KITCHEN))
	await physics_frames(3)
	var cylinders := _cylinders()
	check(cylinders.size() >= 2, "control: the kitchen's gas cylinders: %d" % cylinders.size())
	if cylinders.size() < 2:
		await finish()
		return true
	var blown := cylinders[0]
	var kept := cylinders[1]
	var at := flat(blown.global_position)
	check_eq(_beacons(at), 1, "control: a red beacon over the cylinder while it stands")
	check(not _red_in_the_air(at).is_empty(), "control: the beacon's red seen over it while it stands")
	check(not _in_the_air(at).is_empty(), "control: the cylinder and its beacon stand in the air")
	check_eq(_beacons(flat(kept.global_position)), 1, "control: the other cylinder's beacon")
	# A creep 1 m into the room from it, the hero behind the creep: his strong strike sends it in.
	var toward := flat(arena.to_global(Vector3.ZERO) - at)
	var out := toward.normalized() if toward.length() > 0.5 else Vector3.RIGHT
	var creep := spawn(&"creep", at + out * 1.0)
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		await physics_frames(1)
	creep.global_position = at + out * 1.0
	creep.clear_knockback()
	place_player(creep.global_position + out * 1.6)
	aim(-out)
	await physics_frames(2)
	await tap(&"grab")
	var blew := clock.now + 1.5
	while blown.is_ready() and clock.now < blew:
		await physics_frames(1)
	check(not blown.is_ready(), "control: the creep sent by the strong strike blew the cylinder up")
	await physics_frames(2)
	check_eq(_beacons(at), 0, "task 51.6 the author: no red beacon left over the blown cylinder")
	check(_red_in_the_air(at).is_empty(), "task 51.6 no red point over it: %s" % ", ".join(_red_in_the_air(at)))
	check_eq(_beacons(flat(kept.global_position)), 1, "task 51.6 the other cylinder keeps its beacon")
	check(not _in_the_air(at).is_empty(), "task 51.6 its blast seen as it blows: something of it in the air at once")
	# The hero and the creep out of the place; the blast over.
	place_player(at + out * 6.0)
	if is_instance_valid(creep):
		kill(creep)
	await game_seconds(BLAST_OVER)
	var left := _in_the_air(at)
	check(left.is_empty(), "task 51.6 the blast over: nothing hangs in the air where it stood: %s" % ", ".join(left))
	check_eq(_beacons(at), 0, "task 51.6 and no beacon back")
	var lying := 0
	for node in blown.find_children("*", "VisualInstance3D", true, false):
		var seen := node as VisualInstance3D
		if seen.is_visible_in_tree() and not (seen is Light3D) and seen.global_position.y <= IN_THE_AIR:
			lying += 1
	check(lying >= 1, "task 51.6 what is left of it lies on the floor: %d part(s)" % lying)
	check_eq(_beacons(flat(kept.global_position)), 1, "task 51.6 the other cylinder's beacon still there")
	await finish()
	return true
