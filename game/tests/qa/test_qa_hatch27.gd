## Acceptance, task 27 section 6 (the author's bugs/2_hatch.png: a black square in the floor by a
## wall, the lid askew and smaller than the hole - a broken model; game-developer2's hatch of Godot's
## geometry): every hatch of tiers 1 and 2, every room plain and mirrored. By the task:
##   - the frame covers the hole's edge - no black round it (its outside past the hole's rect);
##   - the black only inside the frame (the pit within the hole);
##   - open: the depth seen (a well under the floor), rungs as steps;
##   - the lid thrown back lies by it on the floor, on its hinges (or, with no free floor, stands
##     by the wall - game-developer2).
## PENDING till `func hatch_lid(` (game-developer2's EnvTargets.hatch_lid).
extends "res://tests/qa/qa_base.gd"

const MARK := "static func hatch_lid("
## The frame's outside this far past the hole's rect at least (covers its edge).
const OVER := 0.03
## The pit's black within the hole's rect, this slack.
const INSIDE := 0.01
## The depth seen: the well this deep under the floor at least.
const DEPTH := 1.0
## The lid by the hole: this near its rect; lying - its top this low.
const NEAR := 1.0
const LYING := 0.3


static func _rooms() -> Array[StringName]:
	var out: Array[StringName] = []
	for tier: int in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				if not out.has(id):
					out.append(id)
	for id: StringName in [RoomTemplates.TIER_BOSS, RoomTemplates.TIER_REST]:
		if not out.has(id):
			out.append(id)
	return out


## The world box of the visible meshes under `node`; AABB() for none.
static func _box(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for mesh: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		var instance := mesh as MeshInstance3D
		if instance == null or instance.mesh == null or not instance.is_visible_in_tree():
			continue
		var b := instance.global_transform * instance.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func _flat(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


## Task 27 §6: each hatch as built - its frame over the hole's edge, its black inside, its depth and
## rungs, its lid by it on the floor on hinges.
func test_every_hatch_framed_open_its_lid_by_it() -> bool:
	if not awaits_text(MARK, "task 27 §6: the hatch (game-developer2's hatch of Godot's geometry)"):
		return true
	await start_main(27601)
	var seen := 0
	for id in _rooms():
		# Plain and mirrored, on SEEDS (task 27 §6: «на всех сидах»; the lid's place by the room's
		# free floor, its things laid by the seed).
		for variant: Array in [[false, 1], [false, 2], [false, 3], [true, 1], [true, 2], [true, 3]]:
			var mirrored: bool = variant[0]
			var layout := RoomTemplates.make(id, mirrored, null, int(variant[1]))
			arena.build(layout)
			await physics_frames(2)
			# The hatches as built (EnvTargets may lay them at the build).
			if layout.hatches.is_empty():
				continue
			for n in layout.hatches.size():
				var label := "%s%s seed %d hatch %d" % [id, " mirrored" if mirrored else "", int(variant[1]), n]
				var local: Rect2 = layout.hatches[n]
				var at := arena.to_global(Vector3(local.position.x, 0.0, local.position.y))
				var hole := Rect2(at.x, at.z, local.size.x, local.size.y)
				var hatch := arena.get_node_or_null("Geometry/Hatch%d" % n)
				check(hatch != null, "§6 %s built (Geometry/Hatch%d)" % [label, n])
				if hatch == null:
					continue
				seen += 1
				var frame := hatch.find_child("Frame", true, false)
				var pit := hatch.find_child("Pit", true, false)
				var well := hatch.find_child("Well", true, false)
				var rungs := hatch.find_child("Rungs", true, false)
				var lid := hatch.find_child("Lid", true, false)
				check(frame != null and well != null and rungs != null and lid != null, "§6 %s: a frame, a well, rungs and a lid" % label)
				if frame != null:
					var outside := _flat(_box(frame))
					check(outside.encloses(hole.grow(OVER)), "§6 %s: the frame covers the hole's edge - %s over %s" % [label, outside, hole])
				if pit != null and _box(pit).size != Vector3.ZERO:
					check(hole.grow(INSIDE).encloses(_flat(_box(pit))), "§6 %s: the black only inside the frame - the pit %s within the hole %s" % [label, _flat(_box(pit)), hole])
				if well != null:
					check(_box(well).position.y <= -DEPTH, "§6 %s: the depth seen - the well down to %.2f m" % [label, _box(well).position.y])
				if rungs != null:
					check(rungs.find_children("*", "MeshInstance3D", true, false).size() + (1 if rungs is MeshInstance3D else 0) >= 1, "§6 %s: rungs as steps" % label)
				if lid != null:
					var box := _box(lid)
					check(_gap(_flat(box), hole) <= NEAR, "§6 %s: the lid by the hole: %.2f m off" % [label, _gap(_flat(box), hole)])
					check(box.position.y >= -0.05, "§6 %s: the lid on the floor, not in the hole: its bottom %.2f m" % [label, box.position.y])
					var lying := box.end.y <= LYING
					var by_wall := minf(minf(box.position.x - arena.to_global(Vector3(layout.bounds().position.x, 0, 0)).x, arena.to_global(Vector3(layout.bounds().end.x, 0, 0)).x - box.end.x), minf(box.position.z - arena.to_global(Vector3(0, 0, layout.bounds().position.y)).z, arena.to_global(Vector3(0, 0, layout.bounds().end.y)).z - box.end.z)) <= 0.3
					check(lying or by_wall, "§6 %s: the lid lies thrown back (top %.2f m) or stands by the wall" % [label, box.end.y])
					check(lid.find_child("Hinge0", true, false) != null and lid.find_child("Hinge1", true, false) != null, "§6 %s: the lid on its hinges" % label)
	check(seen >= 2, "control: hatches looked at: %d" % seen)
	await finish()
	return true
