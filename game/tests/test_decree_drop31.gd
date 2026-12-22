## Task 31 (the full check of 07b3068: a mesh, two materials and a shader alive
## at the process's exit - suspected a decree's Telegraph unhooked and queued;
## QA's --verbose found the hero's ring, this kept safe all the same): a decree's
## own nodes and the decree itself are never left out of the tree alive. Its
## room freed (a test's cleanup, the run's end) takes them at once; a decree
## out of the tree frees what it holds; the director's end of a decree leaves
## nothing hanging (Decree.drop).
extends TestCase

const LAYOUT_SIZE := Vector2(16.0, 12.0)


## A plain decree of the base class's hooks (no script of the six).
class Plain:
	extends Decree


func _room() -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"drop_room"
	layout.size = LAYOUT_SIZE
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _mesh(name: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	mesh.mesh = BoxMesh.new()
	return mesh


## Its room freed as a test's cleanup frees it: its own nodes go with it - none
## alive a moment after (they were unhooked and left for a delete queue).
func test_its_room_freed_takes_its_nodes_at_once() -> bool:
	var arena := _room()
	await physics_frames(2)
	var geometry := arena.get_node(^"Geometry")
	var decree := Plain.new()
	decree.setup(null, arena, null, null, 1)
	geometry.add_child(decree)
	decree.start()
	var mesh := decree.own(_mesh("Owned")) as MeshInstance3D
	var telegraph := decree.own(Telegraph.new()) as Telegraph
	check(mesh.get_parent() == geometry and telegraph.get_parent() == geometry, "control: under the room's geometry")
	var ids: Array[int] = [mesh.get_instance_id(), telegraph.get_instance_id(), decree.get_instance_id()]
	arena.get_parent().remove_child(arena)
	arena.free()
	for id in ids:
		check(not is_instance_id_valid(id), "its node %d gone with the room at once" % id)
	return true


## A decree never in the tree holds its own nodes itself: freed, it frees them.
func test_out_of_the_tree_it_frees_what_it_holds() -> bool:
	var decree := Plain.new()
	var mesh := decree.own(_mesh("Held")) as MeshInstance3D
	check(mesh.get_parent() == decree, "control: held by the decree")
	var mesh_id := mesh.get_instance_id()
	var decree_id := decree.get_instance_id()
	decree.finish()
	Decree.drop(decree)
	check(not is_instance_id_valid(decree_id), "out of the tree: the decree freed at once")
	check(not is_instance_id_valid(mesh_id), "and the node it held with it")
	return true


## Decree.drop: in the tree queued, out of it with no parent freed at once.
func test_drop() -> bool:
	var arena := _room()
	await physics_frames(1)
	var in_tree := _mesh("InTree")
	arena.add_child(in_tree)
	Decree.drop(in_tree)
	check(is_instance_valid(in_tree) and in_tree.is_queued_for_deletion(), "in the tree: queued")
	var loose := _mesh("Loose")
	var loose_id := loose.get_instance_id()
	Decree.drop(loose)
	check(not is_instance_id_valid(loose_id), "out of the tree, no parent: freed at once")
	await physics_frames(1)
	check(not is_instance_valid(in_tree), "the queued one gone the next frame")
	return true


## The director's end of a decree in a run: nothing of it left out of the tree.
func test_the_director_s_end_leaves_nothing_hanging() -> bool:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31033)
	var scene: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(scene)
	await physics_frames(4)
	var director := scene.get(&"director") as RunDirector
	var waited := 0
	while director.state != RunDirector.State.FIGHT and waited < 600:
		await physics_frames(1)
		waited += 1
	Decree.scripts[&"jog"] = Plain
	var decree := director.start_decree(&"jog")
	check(decree != null, "control: a decree in the fight")
	if decree == null:
		Decree.scripts.clear()
		return true
	var mesh := decree.own(_mesh("RunOwned")) as MeshInstance3D
	var ids: Array[int] = [decree.get_instance_id(), mesh.get_instance_id()]
	director.ctx.decrees.end_decree()
	check(director.decree() == null, "no decree after its end")
	await physics_frames(2)
	for id in ids:
		check(not is_instance_id_valid(id), "its node %d gone" % id)
	Decree.scripts.clear()
	scene.get_parent().remove_child(scene)
	scene.free()
	return true
