## Task 65.14 (the author on build autonomous-2: «портреты, которые светятся
## неоном, почему-то висят под углом к стене и выглядят странно»): the lit poster
## (§8е.6в, LightPoster: a print in a light box, a neon tube round it) hangs flat
## on the wall it is on - its picture parallel to that wall, facing into the room,
## its box against the wall, nothing of it into the wall or far out of it - on
## every wall it takes: the north one and the side ones, the room's own walls and
## an inner wall's face, plain rooms and mirrored, tier 1's places and tier 2's.
## Red on the old code: the box stood LightPoster.OUT 0.5 m off the wall on its
## brackets, leaned back TILT_DEG 22 (light_poster.gd, _build: box.rotation.x).
extends TestCase

const SOURCE := &"test_lit_poster_flat65"
## Its picture's normal off the wall's, at most (degrees).
const ANGLE_MAX_DEG := 1.0
## The farthest any of it stands out of the wall's face, and how near its back
## comes to it (m): a box on the wall, not on brackets off it.
const OUT_MAX := 0.3
const BACK_MAX := 0.05
const INTO_WALL := 0.005


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func test_the_lit_poster_hangs_flat_on_its_wall() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the rooms are grey")
		return true
	# Every room of the house's rule its lit poster (no hologram in its place).
	Tuning.add_modifier(SOURCE, Hologram.CHANCE_KEY, Tuning.Op.SET, 0.0)
	var sides: Dictionary[String, int] = {}
	var seen := 0
	for id in _ids():
		for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored, null, 6514)
			arena.layout.dress_seed = hash([6514, id, mirrored])
			add_node(arena)
			await physics_frames(1)
			for node in arena.find_children("*", "", true, false):
				if node is LightPoster:
					var side := _check_flat(arena, node as LightPoster, "%s%s" % [id, " mirrored" if mirrored else ""])
					sides[side] = sides.get(side, 0) + 1
					seen += 1
			arena.queue_free()
			await physics_frames(1)
	check(seen >= 6, "control: lit posters in the rooms: %d %s" % [seen, sides])
	check(sides.get("north", 0) >= 1, "control: a lit poster on a north wall: %s" % sides)
	check(sides.get("east", 0) + sides.get("west", 0) >= 1, "control: a lit poster on a side wall: %s" % sides)
	return true


## The rooms its posters hang in: tier 1's places and pools, tier 2's, the bosses'
## and the rest's. Not the long corridor of task 2 (CorridorTemplate): only the old
## stream `level/waves_set` 2 has it, and its mount on the hall wall's south face
## runs under the niche's back that abuts it (RoomMounts._lines) - the lead's.
func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in RoomTemplates.IDS:
		if id != CorridorTemplate.ID:
			out.append(id)
	for pool: Dictionary in [RoomTemplates.TIER_POOL, RoomTemplates.TIER2_POOL]:
		for ids: Array in pool.values():
			for id: StringName in ids:
				if not out.has(id):
					out.append(id)
	for id: StringName in [RoomTemplates.TIER_BOSS, RoomTemplates.TIER2_BOSS, RoomTemplates.TIER_REST]:
		if not out.has(id):
			out.append(id)
	return out


## Checks `poster` in `arena` lies flat on its wall; the wall's side ("north",
## "east", "west", "south", "inner").
func _check_flat(arena: Arena, poster: LightPoster, label: String) -> String:
	var layout := arena.layout
	var origin := arena.to_local(poster.global_position)
	var at := Vector2(origin.x, origin.z)
	var wall := layout.inward_normal(at)
	check(wall != Vector2.ZERO, "%s: the lit poster on a wall: %s" % [label, at])
	if wall == Vector2.ZERO:
		return "none"
	var normal := Vector3(wall.x, 0.0, wall.y)
	var face_node := poster.find_child("Picture", true, false) as Node3D
	check(face_node != null, "control %s: its picture" % label)
	if face_node != null:
		var face := (arena.global_basis.inverse() * face_node.global_basis.z).normalized()
		var off := rad_to_deg(face.angle_to(normal))
		check(off <= ANGLE_MAX_DEG, "%s: its picture parallel to its wall, facing into the room: %.1f deg off (face %s, wall %s)" % [label, off, face, wall])
	# Each of its meshes between the wall's face and OUT_MAX out of it; its back on it.
	var nearest := INF
	var farthest := -INF
	for node in poster.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box := mesh.get_aabb()
		var to_arena := arena.global_transform.affine_inverse() * mesh.global_transform
		for i in 8:
			var out := (to_arena * box.get_endpoint(i) - origin).dot(normal)
			nearest = minf(nearest, out)
			farthest = maxf(farthest, out)
	check(nearest >= -INTO_WALL, "%s: none of it into the wall: %.3f m" % [label, nearest])
	check(nearest <= BACK_MAX, "%s: its back against the wall: %.3f m off" % [label, nearest])
	check(farthest <= OUT_MAX, "%s: flat on the wall, at most %.2f m out of it: %.3f m" % [label, OUT_MAX, farthest])
	var half := layout.size * 0.5
	if absf(at.y + half.y) <= 0.05:
		return "north"
	if absf(at.y - half.y) <= 0.05:
		return "south"
	if absf(absf(at.x) - half.x) <= 0.05:
		return "east" if at.x > 0.0 else "west"
	return "inner"
