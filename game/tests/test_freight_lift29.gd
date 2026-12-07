## Task 29, §2 (the author): the freight lift through a shaft on tiers 1-2 - a
## warning (the lamp lit and blinking, a light growing, the hum), then the pass
## up or down (the clang, the thud as its floor goes by the room's), the cabin
## hidden again; every `lift/period_min`..`max` s. No body: nothing is stopped
## by it. Over `lift/cut_from` it dissolves (lift_cut.gdshader). Not in the
## ventilation, not in the furnace, not in the shaft room - its cabin hangs
## still in its shaft (the lead). Off in the tests unless pinned (TestCase).
extends TestCase

const SOURCE := &"test_freight_lift29"
const PERIOD := 0.3
const WARN := 0.4
const PASS := 0.5

var _events: Array[String] = []


func pinned() -> Dictionary:
	return {&"lift/on": 1.0, &"lift/period_min": PERIOD, &"lift/period_max": PERIOD, &"lift/warn": WARN, &"lift/pass": PASS}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	for pair: Array in [[Events.lift_warned, _on_warned], [Events.lift_passed, _on_passed], [Events.lift_clanged, _on_clanged]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	super()


func _on_warned(_at: Vector3, _up: bool) -> void:
	_events.append("warned")


func _on_passed(_at: Vector3, _up: bool) -> void:
	_events.append("passed")


func _on_clanged(_at: Vector3) -> void:
	_events.append("clanged")


func _arena(id: StringName) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id)
	add_node(arena)
	return arena


func _lift(arena: Arena) -> FreightLift:
	return arena.find_child(FreightLift.NAME, true, false) as FreightLift


func test_a_warning_then_a_pass_then_it_is_gone() -> bool:
	Events.lift_warned.connect(_on_warned)
	Events.lift_passed.connect(_on_passed)
	Events.lift_clanged.connect(_on_clanged)
	var arena := _arena(&"t2_lathe_hall")
	await physics_frames(2)
	var lift := _lift(arena)
	check(lift != null, "control: the lathe hall's lift")
	if lift == null:
		return true
	check_eq(lift.phase, FreightLift.Phase.IDLE, "at first it waits")
	await seconds(PERIOD + WARN * 0.5)
	check_eq(lift.phase, FreightLift.Phase.WARN, "§2 then the warning")
	var lamp := arena.find_child(ShaftLook.LAMP_NAME, true, false)
	check(lamp != null and not lamp.find_children("*", "OmniLight3D", true, false).is_empty(), "§2 the shaft's amber lamp lit")
	check(lift.find_child("LiftGlow", false, false) != null, "§2 a light grows from where it comes")
	check(lift.cabin == null or not lift.cabin.visible, "no cabin yet")
	await seconds(WARN * 0.5 + PASS * 0.3)
	check_eq(lift.phase, FreightLift.Phase.PASS, "§2 then the pass")
	check(lift.cabin != null and lift.cabin.visible, "the cabin going by")
	if lift.cabin != null:
		check(lift.cabin.find_children("*", "CollisionObject3D", true, false).is_empty(), "§2 no body: it stops no one")
		check(lift.cabin.get_node_or_null(^"Model") != null or not ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join(FreightLift.CABIN_PROP).path_join("model.glb")), "the cabin's model (the author's C)")
		check(lift.cabin.get_node_or_null(^"Panel") != null, "its amber panel on its post (H8)")
		var meshes := lift.cabin.find_children("*", "MeshInstance3D", true, false)
		var cut := meshes.all(func(node: Node) -> bool:
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as ShaderMaterial
				if material == null or material.shader != FreightLift.CUT_SHADER or not is_equal_approx(float(material.get_shader_parameter(&"cut_from")), FreightLift.tuned(&"lift/cut_from")):
					return false
			return true)
		check(not meshes.is_empty() and cut, "§2 all of it dissolves over %.1f m" % FreightLift.tuned(&"lift/cut_from"))
	await seconds(PASS)
	check_eq(lift.phase, FreightLift.Phase.IDLE, "waits again")
	check(lift.cabin != null and not lift.cabin.visible, "the cabin gone")
	check(lamp != null and lamp.find_children("*", "OmniLight3D", true, false).is_empty(), "the lamp dark again")
	check_eq(lift.passes, 1, "one pass")
	check_eq(_events, ["warned", "passed", "clanged"] as Array[String], "the hum, the clang, the joint's thud")
	return true


func test_its_waits_and_ways() -> bool:
	var arena := _arena(&"kitchen_v2")
	await physics_frames(1)
	var lift := _lift(arena)
	check(lift != null, "control: the kitchen's lift (tier 1)")
	if lift == null:
		return true
	Tuning.add_modifier(SOURCE, &"lift/period_min", Tuning.Op.SET, 20.0)
	Tuning.add_modifier(SOURCE, &"lift/period_max", Tuning.Op.SET, 40.0)
	var ups := 0
	for i in 60:
		var wait := lift.next_wait()
		check(wait >= 20.0 and wait <= 40.0, "§2 every 20-40 s: %.1f" % wait)
		if lift.choose_up():
			ups += 1
	check(ups > 10 and ups < 50, "§2 up or down at random: %d up of 60" % ups)
	return true


func test_off_it_never_comes() -> bool:
	Tuning.add_modifier(SOURCE, &"lift/on", Tuning.Op.SET, 0.0)
	var arena := _arena(&"t2_lathe_hall")
	await seconds(PERIOD + WARN + PASS + 0.3)
	var lift := _lift(arena)
	check(lift != null and lift.phase == FreightLift.Phase.IDLE and lift.passes == 0 and lift.cabin == null, "lift/on 0: none")
	return true


func test_none_in_the_vents_the_furnace_or_the_shaft_room() -> bool:
	for id: StringName in [&"vent_box", &"t2_foundry", &"t2_shaft_room"]:
		var arena := _arena(id)
		await physics_frames(1)
		check(_lift(arena) == null, "%s: no lift through it" % id)
		check(not FreightLift.runs_in(arena.layout), "%s: runs_in false" % id)
		arena.queue_free()
		await physics_frames(1)
	var shaft_room := _arena(&"t2_shaft_room")
	await physics_frames(2)
	var cabins := shaft_room.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is KitItem and (node as KitItem).prop == FreightLift.CABIN_PROP)
	check_eq(cabins.size(), 1, "the shaft room: the cabin hangs still in its shaft (the lead)")
	if not cabins.is_empty():
		var item := cabins[0] as KitItem
		var at := shaft_room.to_local(item.global_position)
		check(shaft_room.layout.shaft.has_point(Vector2(at.x, at.z)) and at.y < 0.0, "in the shaft, its floor under the edge: %s" % at)
		check(at.y + item.size.y <= FreightLift.tuned(&"lift/cut_from") + 0.01, "its top under the cut: %.2f m" % (at.y + item.size.y))
	return true


func test_the_stand_in_without_its_model() -> bool:
	var cabin := FreightLift.build_cabin(Rect2(0.0, 0.0, 3.0, 3.0))
	add_node(cabin)
	FreightLift.cut(cabin)
	await physics_frames(1)
	check(cabin.find_children("Cable*", "MeshInstance3D", true, false).size() == FreightLift.CABLES, "its cables up")
	check(cabin.get_node_or_null(^"Model") != null or cabin.get_node_or_null(^"StandIn") != null, "a model or the stand-in of geometry")
	var stand_in := FreightLift._stand_in(Vector2(2.7, 2.7))
	add_node(stand_in)
	check(stand_in.get_child_count() >= 5, "the stand-in: a platform, posts and a frame")
	return true
