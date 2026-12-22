## Task 29, §2 (the author): the freight lift through a shaft on tiers 1-2 - a
## warning (the lamp lit and blinking, a light growing, the hum), then the pass
## up or down (the clang, the thud as its floor goes by the room's), the cabin
## hidden again; every `lift/period_min`..`max` s. No body: nothing is stopped
## by it. Over `lift/cut_from` it dissolves (lift_cut.gdshader). Not in the
## ventilation, not in the furnace, not in the shaft room - its cabin hangs
## still in its shaft (the lead). Off in the tests unless pinned (TestCase).
## §3: its load - 1 to 3 of its tier's ready props on its platform, each a model
## and cut; empty at times; on tier 2 at times a still meat proxy, its cable up
## the shaft. The lead after 339a377: the warning reads - the lamp's halo, the
## light a band on the well's walls. §4: at psychosis 70+ now and then (once a
## room) a thing of the real world rides in it - the empty car seat, the drip
## stand, or warm headlights out of an empty cabin; reality's warm palette, no
## violet, no glow.
extends TestCase


## The drum's psychosis as the lift reads it (DrumController's group).
class FakeDrum extends Node:
	var total: float = 0.0

	func psychosis_total() -> float:
		return total

	func psychosis_shown() -> bool:
		return true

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
	# Its cabin's cargo (the meat proxy's cut: test_a_still_meat_proxy_its_cable_up_the_shaft).
	Tuning.add_modifier(SOURCE, &"lift/meat_chance", Tuning.Op.SET, 0.0)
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


func _warned(id: StringName, knobs: Dictionary) -> FreightLift:
	for key: StringName in knobs:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, float(knobs[key]))
	var arena := _arena(id)
	await physics_frames(1)
	var lift := _lift(arena)
	if lift == null:
		return null
	await seconds(PERIOD + WARN * 0.6)
	return lift


func test_its_load_by_tier() -> bool:
	var flats := FreightLift.CARGO_FLATS.map(func(kind: Array) -> String: return String(kind[0]))
	var workshops := FreightLift.CARGO_WORKSHOPS.map(func(kind: Array) -> String: return String(kind[0]))
	for pair: Array in [[&"kitchen_v2", flats], [&"t2_lathe_hall", workshops]]:
		var lift: FreightLift = await _warned(pair[0], {&"lift/empty_chance": 0.0, &"lift/meat_chance": 0.0})
		check(lift != null and lift.phase == FreightLift.Phase.WARN, "control: %s's lift warning" % pair[0])
		if lift == null:
			continue
		check(lift.loaded.size() >= 1 and lift.loaded.size() <= 3, "§3 %s: 1-3 things: %s" % [pair[0], lift.loaded])
		check(lift.loaded.all(func(name: String) -> bool: return (pair[1] as Array).has(name)), "§3 %s: its tier's props: %s" % [pair[0], lift.loaded])
		var load := lift.cabin.get_node_or_null(NodePath(FreightLift.LOAD_NAME)) as Node3D
		check(load != null and load.get_child_count() == lift.loaded.size(), "on its platform")
		if load != null:
			var inner := lift.hole.size * 0.5
			for thing: Node in load.get_children():
				var meshes := thing.find_children("*", "MeshInstance3D", true, false)
				check(not meshes.is_empty() and meshes.all(func(mesh: Node) -> bool: return not ((mesh as MeshInstance3D).mesh is BoxMesh)), "%s a model" % thing.name)
				check(meshes.all(func(mesh: Node) -> bool: return ((mesh as MeshInstance3D).material_override as ShaderMaterial) != null and ((mesh as MeshInstance3D).material_override as ShaderMaterial).shader == FreightLift.CUT_SHADER), "%s cut over the cut" % thing.name)
				var at := (thing as Node3D).position
				check(absf(at.x) < inner.x and absf(at.z) < inner.y, "%s inside the cabin: %s" % [thing.name, at])
		Tuning.remove_modifiers(SOURCE)
		var room: Node = lift
		while room != null and not room is Arena:
			room = room.get_parent()
		if room != null:
			room.queue_free()
		await physics_frames(1)
	return true


func test_empty_at_times() -> bool:
	var lift: FreightLift = await _warned(&"t2_lathe_hall", {&"lift/empty_chance": 1.0})
	check(lift != null and lift.loaded.is_empty(), "§3 an empty cabin: %s" % [str(lift.loaded if lift != null else [])])
	return true


func test_a_still_meat_proxy_its_cable_up_the_shaft() -> bool:
	var lift: FreightLift = await _warned(&"t2_lathe_hall", {&"lift/empty_chance": 0.0, &"lift/meat_chance": 1.0})
	check(lift != null and lift.loaded == ([FreightLift.MEAT] as Array[String]), "§3 tier 2: a meat proxy in it")
	if lift == null:
		return true
	var load := lift.cabin.get_node(NodePath(FreightLift.LOAD_NAME))
	var figure := load.get_node_or_null(^"Figure") as MeatProxies.Figure
	check(figure != null, "its figure")
	var cable := load.get_node_or_null(^"FigureCable") as MeshInstance3D
	check(cable != null, "its cable up the shaft")
	if figure != null:
		check(figure.cable != null and not figure.cable.visible, "not its cable down to the floor")
	if cable != null:
		check(cable.get_aabb().end.y > 5.0, "the cable going up: %.1f m" % cable.get_aabb().end.y)
	# The lead after task 33's full check: the figure, its port's bits and its cable
	# dissolve over the cut as the rest of the cabin (the figure its toon's own cut,
	# its ink line's too).
	var uncut: Array[String] = []
	for node in load.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if SeeThrough.is_copy(mesh):
			# Its see-through copy keeps its own silhouette material (not the body's toon).
			check(not _cut_at(mesh.get_active_material(0), FreightLift.tuned(&"lift/cut_from")), "its see-through copy %s keeps its own" % mesh.name)
			continue
		for surface in mesh.mesh.get_surface_count():
			if not _cut_at(mesh.get_active_material(surface), FreightLift.tuned(&"lift/cut_from")):
				uncut.append("%s/%d" % [load.get_path_to(mesh), surface])
	check(uncut.is_empty(), "the meat proxy, its port and cable cut over %.1f m: uncut %s" % [FreightLift.tuned(&"lift/cut_from"), uncut])
	var flats: FreightLift = await _warned(&"kitchen_v2", {&"lift/empty_chance": 0.0, &"lift/meat_chance": 1.0})
	check(flats != null and not flats.loaded.has(FreightLift.MEAT), "tier 1: none")
	return true


## `material` dissolving over `from`: lift_cut.gdshader's, or a toon's with its cut
## on (and its ink line's).
func _cut_at(material: Material, from: float) -> bool:
	var shader := material as ShaderMaterial
	if shader == null or not is_equal_approx(float(shader.get_shader_parameter(&"cut_from")), from):
		return false
	if shader.shader == FreightLift.CUT_SHADER:
		return true
	if shader.shader != ArtToon.TOON_SHADER:
		return false
	var ink := shader.next_pass as ShaderMaterial
	return ink == null or is_equal_approx(float(ink.get_shader_parameter(&"cut_from")), from)


## The lead after task 33's full check: the lift's draws by its room - the same
## room the same loads pass by pass, never the clock's; another dress seed, others.
func test_its_draws_by_the_room() -> bool:
	var first: Array = []
	for attempt in 2:
		var lift: FreightLift = await _warned(&"t2_lathe_hall", {&"lift/empty_chance": 0.0, &"lift/meat_chance": 0.0})
		check(lift != null, "control: the lift")
		if lift == null:
			return true
		var drawn := [lift.up, lift.loaded.duplicate()]
		if attempt == 0:
			first = drawn
		else:
			check_eq(drawn, first, "the same room: the same first pass (no clock in its seed)")
	var one := RoomTemplates.make(&"t2_lathe_hall")
	var other := RoomTemplates.make(&"t2_lathe_hall")
	other.dress_seed = 17
	var a := FreightLift.make(one, one.shaft, 0.0)
	var b := FreightLift.make(other, other.shaft, 0.0)
	check(a.get(&"_seed_base") != b.get(&"_seed_base"), "another dress seed: another draw")
	a.free()
	b.free()
	return true


func test_the_warning_reads() -> bool:
	var lift: FreightLift = await _warned(&"t2_lathe_hall", {&"lift/blink": 0.01})
	check(lift != null, "control: the lift")
	if lift == null:
		return true
	var halo := lift.get_parent().find_child("LampHalo", true, false) as MeshInstance3D
	check(halo != null and halo.visible, "the lamp's halo: a spot on the well's wall")
	var band := lift.get_node_or_null(^"WellLight") as Node3D
	check(band != null and band.visible and band.get_child_count() == 4, "the light a band on the well's four walls")
	check(ShaftLook.LAMP_SIZE.x >= 0.3, "the lamp large: %.2f m" % ShaftLook.LAMP_SIZE.x)
	return true


func _drum(total: float) -> void:
	var drum := FakeDrum.new()
	drum.total = total
	drum.add_to_group(Groups.DRUM_CONTROLLER)
	add_node(drum)


func test_a_thing_of_the_real_world_at_psychosis_70() -> bool:
	_drum(80.0)
	var lift: FreightLift = await _warned(&"t2_lathe_hall", {&"lift/reality_chance": 1.0, &"lift/empty_chance": 0.0})
	check(lift != null, "control: the lift")
	if lift == null:
		return true
	check(lift.reality, "§4 psychosis 80: a thing of the real world")
	var kinds := FreightLift.REALITY.map(func(kind: Array) -> String: return String(kind[0]))
	check(lift.loaded.size() == 1 and kinds.has(lift.loaded[0]), "§4 one of the story's things: %s" % [lift.loaded])
	var glow := lift.get_node_or_null(^"LiftGlow") as OmniLight3D
	check(glow != null and glow.light_color.h > 0.04 and glow.light_color.h < 0.1 and glow.light_color.s < 0.5, "§4 reality's warm light, pale (no ochre, no violet): %s" % (glow.light_color if glow != null else Color()))
	var load := lift.cabin.get_node(NodePath(FreightLift.LOAD_NAME))
	for mesh: Node in load.find_children("*", "MeshInstance3D", true, false):
		var paint := (mesh as MeshInstance3D).material_override as ShaderMaterial
		# (Unset - the shader's default 0 - reads null.)
		var energy: Variant = paint.get_shader_parameter(&"emission_energy") if paint != null else null
		check(paint != null and (energy == null or float(energy) <= 0.01), "§4 no glow on it: %s" % mesh.name)
	if lift.loaded == (["headlights"] as Array[String]):
		var beams := load.find_children("Headlight", "SpotLight3D", true, false)
		check(beams.size() >= 1 and beams.all(func(beam: Node) -> bool: return (beam as SpotLight3D).light_color.h < 0.1), "§4 two warm beams out of the empty cabin")
	else:
		check(load.get_child_count() == 1, "§4 the thing on its platform")
	# Once a room: its next pass carries the tier's load again.
	await seconds(WARN * 0.5 + PASS + PERIOD + WARN * 0.3)
	check_eq(lift.phase, FreightLift.Phase.WARN, "control: the next warning")
	check(not lift.reality, "§4 once a room at most")
	return true


func test_none_under_psychosis_70() -> bool:
	_drum(60.0)
	var lift: FreightLift = await _warned(&"t2_lathe_hall", {&"lift/reality_chance": 1.0})
	check(lift != null and not lift.reality, "§4 psychosis 60: none")
	return true


func test_the_things_are_the_story_s() -> bool:
	# docs/story.md «Кузов» (the car seat, the drip), «Крыша» (the headlights).
	var kinds := FreightLift.REALITY.map(func(kind: Array) -> String: return String(kind[0]))
	check_eq(kinds, ["car_seat", "drip_stand", "headlights"], "§4 the story's things only")
	for kind: Array in FreightLift.REALITY:
		if String(kind[1]) != "":
			check(ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join(String(kind[1])).path_join("model.glb")), "its ready prop: %s" % kind[1])
	var warm := FreightLift.REALITY_WARM
	check(warm.h < 0.1 and warm.s < 0.5, "reality's palette warm and pale: %s" % warm)
	return true
