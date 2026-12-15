## Polish backlog 30 (task 46; QA's measure: the test run's statics +110 MB, the
## game 150-300 MB of pictures for the session after the first neighbour's room):
## the neighbours' caches held what they made strongly - NeighbourLook's lifted
## paints (and with them their toons and mipmapped pictures), its clips, HeldThings'
## dimmed paints of the goods. Now each is held weakly: it goes with the room that
## wears it, and a neighbour met again makes his anew. The look the same.
extends TestCase

const SOURCE := &"test_neighbour_caches46"
const MAIN_SCENE := preload("res://main.tscn")
const NEIGHBOUR_LOOK := preload("res://art/neighbour_look.gd")
const HELD := preload("res://art/held_things.gd")

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


## The real scene on the neighbours' tour, in the moonshiner's room (his jug: a held
## arm and his gestures).
func _moonshiner() -> Node:
	Tuning.add_modifier(SOURCE, &"event/tour", Tuning.Op.SET, 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4601)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	(_director.get(&"_f1_part") as Node).call(&"start_tour", 1, 1)
	await physics_frames(2)
	_director.run.room = NeighbourTour.STOPS[1].find(ResidentEvents.MOONSHINE) + 1
	_director.call(&"_start_tier_room")
	await physics_frames(4)
	return _director.resident()


func test_a_neighbour_s_paints_and_clips_go_with_his_room() -> bool:
	var who := await _moonshiner()
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and look.has_model() and look.get_script() == NEIGHBOUR_LOOK, "control: the moonshiner's own model")
	if look == null or not look.has_model():
		return true
	var ids: Array[int] = []
	for node in look.find_children("*", "MeshInstance3D", true, false):
		var paint := (node as MeshInstance3D).material_override
		if paint != null and not ids.has(paint.get_instance_id()):
			ids.append(paint.get_instance_id())
	var lifted := ids.size()
	check(lifted > 0, "control: his paints lifted")
	var library := look.animation_player.get_animation_library(NEIGHBOUR_LOOK.LIBRARY)
	for clip_name in library.get_animation_list():
		ids.append(library.get_animation(clip_name).get_instance_id())
	check(ids.size() - lifted >= 3, "control: his stand and his two gestures (%d clips)" % (ids.size() - lifted))
	check(NEIGHBOUR_LOOK._lifted.values().any(func(ref: WeakRef) -> bool: return ref != null and ref.get_ref() != null), "control: the lifted kept while worn (a neighbour met again within the room finds them)")
	look = null
	who = null
	library = null
	_close()
	await physics_frames(2)
	var alive := ids.filter(func(id: int) -> bool: return is_instance_id_valid(id))
	check(alive.is_empty(), "30: his room gone, his lifted paints and clips with it: %d of %d left" % [alive.size(), ids.size()])
	return true


func test_the_goods_dimmed_go_with_them() -> bool:
	var goods := HELD.goods(&"ration_stack") as Node3D
	check(goods != null, "control: the rations' stack (its finds' models)")
	if goods == null:
		return true
	var ids: Array[int] = []
	for node in goods.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var dim := mesh.get_surface_override_material(surface)
			if dim != null and not ids.has(dim.get_instance_id()):
				ids.append(dim.get_instance_id())
	check(not ids.is_empty(), "control: the goods' paints dimmed")
	var again := HELD.goods(&"ration_stack") as Node3D
	var shared := false
	for node in again.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var dim := mesh.get_surface_override_material(surface)
			shared = shared or (dim != null and ids.has(dim.get_instance_id()))
	check(shared, "a second stack while the first stands: the same dimmed copies")
	goods.free()
	again.free()
	var alive := ids.filter(func(id: int) -> bool: return is_instance_id_valid(id))
	check(alive.is_empty(), "30: the goods gone, their dimmed copies with them: %d left" % alive.size())
	return true
