## Task 40.12 (docs/tasks/40_playtest_tour2.md; the author on the second tour:
## «обводка приемника очень черная и выделяется»): the radio ham's set on his table
## is a prop of his room, as the scope beside it on his desk - its model's own
## paint lifted as every prop's (PropLight.LIFT), its shadow on the table, no toon:
## no ink line round it (the toon's next pass) and none on its edges; out of reach
## of a mode's switch of the scene (ArtToon.set_mode: its group's roots and what is
## under them).
extends TestCase

const SOURCE := &"test_radio_set40"
const MAIN_SCENE := preload("res://main.tscn")
const HELD_THINGS := preload("res://art/held_things.gd")
const SCOPE := "oscilloscope"

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


## The real scene on the neighbours' tour, in the radio ham's room (the author's
## way there; test_neighbour_stance39's).
func _in_his_room() -> Resident:
	Tuning.add_modifier(SOURCE, &"event/tour", Tuning.Op.SET, 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4012)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	for tier in [1, 2]:
		var stops: Array = NeighbourTour.STOPS[tier]
		if stops.has(ResidentEvents.RADIO):
			(_director.get(&"_f1_part") as Node).call(&"start_tour", tier, 1)
			await physics_frames(2)
			_director.run.room = stops.find(ResidentEvents.RADIO) + 1
			_director.call(&"_start_tier_room")
			await physics_frames(4)
	return _director.resident()


func test_his_set_on_the_table_a_prop_of_his_room_no_ink() -> bool:
	var who := await _in_his_room()
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and look.has_model(), "control: the radio ham drawn")
	if look == null or not look.has_model():
		return true
	var radio := look.get_node_or_null(^"Held_set") as Node3D
	check(radio != null and radio.has_meta(HELD_THINGS.MODEL_META), "control: his set on its model")
	var scope := _kit_prop(SCOPE)
	check(scope != null, "control: the scope on his desk")
	if radio == null or scope == null:
		return true
	# The scope as a prop of the room is: its paint lifted, no toon, its shadow on.
	check(_props_paints(scope, "the scope") > 0, "control: the scope's surfaces read")
	check(_props_paints(radio, "40.12 his set") > 0, "control: his set's surfaces read")
	var at: Node = radio
	while at != null:
		check(not at.is_in_group(ArtToon.GROUP), "40.12 his set out of the toon's mode switches (%s)" % at.name)
		at = at.get_parent()
	for node in radio.find_children("*", "Node", true, false):
		check(not node.is_in_group(ArtToon.GROUP), "40.12 nothing of his set in the toon's group (%s)" % node.name)
	return true


## The kit thing of prop `prop_name` in the room (KitItem marks itself so).
func _kit_prop(prop_name: String) -> Node3D:
	for node in (_scene.get(&"arena") as Node).find_children("*", "Node3D", true, false):
		if node is KitItem and node.visible and String(node.get_meta(&"prop", "")) == prop_name:
			return node as Node3D
	return null


## Checks each drawn surface under `root` as a prop's: a StandardMaterial3D (no
## toon shader, no ink pass after it), its paint its model's times PropLight.LIFT,
## its shadow cast. Returns how many surfaces it read.
func _props_paints(root: Node3D, what: String) -> int:
	var read := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		check(mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s's %s casts its shadow" % [what, mesh.name])
		for surface in mesh.mesh.get_surface_count():
			read += 1
			var drawn := mesh.get_active_material(surface)
			check(drawn is StandardMaterial3D, "%s's %s/%d a prop's paint, no toon: %s" % [what, mesh.name, surface, drawn])
			if not drawn is StandardMaterial3D:
				continue
			check(drawn.next_pass == null, "%s's %s/%d no ink round it" % [what, mesh.name, surface])
			var own := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if own == null:
				continue
			var lifted := Color(own.albedo_color.r * PropLight.LIFT, own.albedo_color.g * PropLight.LIFT, own.albedo_color.b * PropLight.LIFT, own.albedo_color.a)
			var colour := (drawn as StandardMaterial3D).albedo_color
			check(Vector3(colour.r - lifted.r, colour.g - lifted.g, colour.b - lifted.b).length() < 0.002, "%s's %s/%d lifted as every prop's: %s, its model's %s" % [what, mesh.name, surface, colour, own.albedo_color])
			check((drawn as StandardMaterial3D).albedo_texture == own.albedo_texture, "%s's %s/%d its model's own picture" % [what, mesh.name, surface])
	return read
