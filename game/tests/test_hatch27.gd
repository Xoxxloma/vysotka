## Task 27, §6 (the author's bugs/2_hatch.png: a black square in the floor at
## the wall, the model's lid askew and smaller than the hole): the chute's
## hatch is Godot's geometry - a steel frame flush with the floor over the
## hole's edge, the black (or the well's dark) only inside it; the well with
## its rungs down the wall's side; the lid open beside it on its hinges, on
## free floor, or stood against the wall. Every hatch of both tiers' forms,
## both ways round, on SEEDS seeds; built in the grey room and with the art.
extends TestCase

const SEEDS := 6


func _ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.append_array(RoomTemplates.FIGHT_IDS)
	ids.append(RoomTemplates.TIER_BOSS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	return ids


func test_every_hatch_has_its_lid_on_free_floor() -> bool:
	var hatches := 0
	var lying := 0
	var bad: Array[String] = []
	var with_hatch: Array[StringName] = []
	for id in _ids():
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				for rect in layout.hatches:
					hatches += 1
					if not with_hatch.has(id):
						with_hatch.append(id)
					var label := "%s%s seed %d %s" % [id, " (mirrored)" if mirrored else "", seed, rect]
					var inward := EnvTargets._wall_side(layout, rect)
					var lid := EnvTargets.hatch_lid(layout, rect, inward)
					if not lid.has_area():
						continue
					lying += 1
					if not EnvTargets._lid_free(layout, lid, rect):
						bad.append("%s: the lid on things" % label)
					if lid.intersects(rect.grow(-0.001)):
						bad.append("%s: the lid over its hole" % label)
					# Beside it: they share an edge across the wall, as long as its side.
					var shared := rect.grow(0.001).intersection(lid.grow(0.001))
					if maxf(shared.size.x, shared.size.y) < minf(rect.size.x, rect.size.y) - 0.01:
						bad.append("%s: the lid not on its hinges' edge: %s" % [label, lid])
	check(hatches >= 20, "control: hatches looked at: %d in %s" % [hatches, with_hatch])
	check(lying * 2 >= hatches, "most lids lie beside: %d of %d" % [lying, hatches])
	check(bad.is_empty(), "§6 the lids: %d\n%s" % [bad.size(), "\n".join(bad)])
	return true


func test_the_hatch_is_a_frame_a_well_and_its_lid() -> bool:
	var before := RoomLook.enabled
	RoomLook.enabled = false
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"courtyard", false)
	add_node(arena)
	RoomLook.enabled = before
	await physics_frames(1)
	check(not arena.layout.hatches.is_empty(), "control: the courtyard has a hatch")
	if arena.layout.hatches.is_empty():
		return true
	var rect := arena.layout.hatches[0]
	var hatch := arena.get_node(^"Geometry/Hatch0") as Node3D
	# Its frame: over the hole's edge, flush with the floor.
	var frame := hatch.get_node_or_null(^"Frame")
	check(frame != null and frame.get_child_count() == 4, "§6 the frame: four bars")
	var outer := Rect2()
	if frame != null:
		for node in frame.get_children():
			var bar := node as MeshInstance3D
			var drawn := bar.global_transform * bar.get_aabb()
			var flat := Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)
			outer = flat if not outer.has_area() else outer.merge(flat)
			check(drawn.end.y <= EnvTargets.HATCH_FRAME_HIGH + 0.001 and drawn.end.y > 0.0, "§6 the frame flush with the floor: its top %.3f" % drawn.end.y)
	check(outer.is_equal_approx(rect.grow(EnvTargets.HATCH_FRAME_OUT)), "§6 the frame past the hole's edge: %s, the hole %s" % [outer, rect])
	# The black only inside it.
	var pit := hatch.get_node(^"Pit") as MeshInstance3D
	var sheet := pit.global_transform * pit.get_aabb()
	check(rect.grow(-EnvTargets.HATCH_FRAME + 0.001).encloses(Rect2(sheet.position.x, sheet.position.z, sheet.size.x, sheet.size.z)), "§6 no black round the frame: %s" % sheet)
	check(sheet.position.y < EnvTargets.HATCH_FRAME_HIGH, "under the frame's top")
	# The well, its rungs.
	var well := hatch.get_node_or_null(NodePath(ShaftLook.WELL_NAME)) as MeshInstance3D
	check(well != null, "§6 the well")
	if well != null:
		var deep := well.global_transform * well.get_aabb()
		check_near(deep.position.y, -EnvTargets.HATCH_DEPTH, "§6 %.1f m deep" % EnvTargets.HATCH_DEPTH, 0.01)
	var rungs := hatch.get_node_or_null(^"Rungs")
	check(rungs != null and rungs.get_child_count() == EnvTargets.HATCH_RUNGS * 3, "§6 the rungs: %d" % (rungs.get_child_count() if rungs != null else 0))
	# The lid: open beside it on its two hinges, or against the wall.
	var lid := hatch.get_node_or_null(^"Lid")
	check(lid != null, "§6 the lid")
	if lid != null:
		var hinges := lid.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Hinge"))
		check_eq(hinges.size(), 2, "§6 on two hinges")
		var face := lid.get_node(^"Plate/Sheet") as MeshInstance3D
		var drawn := face.global_transform * face.get_aabb()
		var flat := Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)
		var inward := EnvTargets._wall_side(arena.layout, rect)
		var lying := EnvTargets.hatch_lid(arena.layout, rect, inward)
		if lying.has_area():
			check(not flat.intersects(rect.grow(-0.01)), "§6 the lid beside the hole, not over it: %s" % flat)
			check(lying.grow(0.01).encloses(flat), "§6 the lid where it lies: %s in %s" % [flat, lying])
			check(drawn.end.y < 0.15, "§6 lying on the floor: %.2f" % drawn.end.y)
		else:
			check(drawn.size.y > 1.0, "§6 stood up against the wall: %.2f" % drawn.size.y)
	# Without the art: the floor is whole, the black sheet its look.
	check(pit.visible, "the grey room: the black sheet in the opening")
	return true


## With the art (ShaftLook): the floor cut round every hatch, its black sheet
## hidden - the well seen; in every form of both tiers with a hatch.
func test_with_the_art_the_floor_opens_round_every_hatch() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the hatches stay black sheets")
		return true
	var rooms := 0
	for id in _ids():
		var layout := RoomTemplates.make(id, false)
		if layout.hatches.is_empty():
			continue
		rooms += 1
		var before := RoomLook.enabled
		RoomLook.enabled = true
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		RoomLook.enabled = before
		await physics_frames(1)
		var around := arena.get_node(^"Geometry/Floor").get_node_or_null(NodePath(ShaftLook.FLOOR_NAME))
		check(around != null, "%s: the floor drawn round its holes" % id)
		for index in layout.hatches.size():
			var rect := layout.hatches[index]
			var hatch := arena.get_node(NodePath("Geometry/" + EnvTargets.HATCH_NAME % index))
			check(not (hatch.get_node(^"Pit") as MeshInstance3D).visible, "%s hatch %d: the black sheet gives way to the well" % [id, index])
			if around != null:
				for node in around.find_children("*", "MeshInstance3D", false, false):
					var mesh := node as MeshInstance3D
					var drawn := mesh.global_transform * mesh.get_aabb()
					check(not Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z).intersects(rect.grow(-0.001)), "%s hatch %d: no floor over it" % [id, index])
		arena.queue_free()
		await physics_frames(1)
	check(rooms >= 3, "control: rooms with a hatch: %d" % rooms)
	return true
