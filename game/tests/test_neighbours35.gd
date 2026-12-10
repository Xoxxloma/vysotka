## Task 35.7 (tasks/35-neighbours.md, the author's picks; slice 1): each resident of
## an event room on his own model (ResidentEvents.MODELS - the neighbours'
## art/characters/<name>), standing on his clip of our Mixamo library, in his own
## picture lifted lighter than the enemies (the lead: «не враг» by the tone); the
## queue three - the woman and, silent, the man and the old man in line by her on
## free floor off the doorways, facing their goods.
extends TestCase

const SOURCE := &"test_neighbours35"
const MAIN_SCENE := preload("res://main.tscn")
const NEIGHBOUR_LOOK := "res://art/neighbour_look.gd"
## Each event's neighbour (the author's picks; the fixer off shift: slice 4).
const OWN: Dictionary[StringName, String] = {
	&"moonshine": "moonshiner", &"queue": "queue_woman", &"snitch": "snitch", &"radio": "radio_ham",
	&"granny": "granny", &"foreman": "foreman", &"storekeeper": "storekeeper", &"red_corner": "lecturer",
}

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


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene on `tier` in its event room with `event`: its resident.
func _in_the_event(event: StringName, tier: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 35 + tier)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in _director.run.tier.size():
		if _director.run.tier.type_of(index + 1) == TierPlan.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = event
	_director.call(&"_start_tier_room")
	await physics_frames(6)
	return _director.resident()


func test_each_resident_his_own_model_standing_lifted() -> bool:
	for event: StringName in OWN:
		var tier := 1 if ResidentEvents.TIERS[event] == 1 else 2
		var who := await _in_the_event(event, tier)
		check(who != null, "control: %s's resident" % event)
		if who == null:
			_close()
			continue
		check_eq(who.model, OWN[event], "35.7 %s: his own model" % event)
		var look := who.get_node_or_null(^"Look") as CharacterVisual
		check(look != null and look.has_model(), "35.7 %s: his model drawn" % event)
		if look != null and look.has_model():
			check(look.get_script() != null and look.get_script().resource_path == NEIGHBOUR_LOOK, "35.7 %s: a neighbour's look" % event)
			check(look.current_animation().begins_with("neighbour/"), "35.7 %s: standing on his clip (%s)" % [event, look.current_animation()])
			var lifted := 0
			var drawn := 0
			for mesh in look.body_meshes():
				var toon := mesh.material_override as ShaderMaterial
				if toon == null:
					continue
				drawn += 1
				var colour: Color = toon.get_shader_parameter(&"albedo_color")
				if bool(toon.get_shader_parameter(&"use_texture")) and colour.r > 1.2:
					lifted += 1
			check(drawn > 0 and lifted == drawn, "35.7 %s: his own picture lifted (%d of %d)" % [event, lifted, drawn])
		_close()
	return true


func test_the_queue_three_in_line_by_their_goods() -> bool:
	var who := await _in_the_event(&"queue", 1)
	check(who != null, "control: the queue's resident")
	if who == null:
		return true
	var with_her := who.find_children("With_*", "Node3D", false, false)
	check_eq(with_her.size(), 2, "35.7 the queue three: the woman and two silent")
	var names: Array[String] = []
	var spots: Array[Vector3] = [who.position]
	var doorways := PlaceLook.doorways(who.layout)
	for node in with_her:
		var figure := node as CharacterVisual
		names.append(String(figure.model_name))
		var at := who.position + figure.position
		check(who.layout.is_free(Vector2(at.x, at.z), Resident.BODY_RADIUS), "35.7 %s on free floor (%s)" % [figure.model_name, at])
		check(not doorways.any(func(way: AABB) -> bool: return way.has_point(Vector3(at.x, 0.5, at.z))), "35.7 %s off the doorways" % figure.model_name)
		for other in spots:
			check(Vector2(at.x - other.x, at.z - other.z).length() >= Resident.BODY_RADIUS * 1.5, "35.7 %s apart from the others" % figure.model_name)
		spots.append(at)
		check(figure.has_model() and figure.current_animation().begins_with("neighbour/"), "35.7 %s drawn, standing" % figure.model_name)
	names.sort()
	check_eq(names, ["queue_man", "queue_oldman"], "35.7 the man with his case and the old man with his can")
	return true
