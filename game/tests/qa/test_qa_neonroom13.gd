## Acceptance, rules 8d.10-14 and 22-27 in the rooms (task 13, D-048; R-62, R-64, R-67,
## R-68, R-69; game-developer's NeonKits.dress in PlaceLook): the neon as the generator
## hangs it, in every place, plain and mirrored, by five seeds of the room's dressing.
## 12 (R-62, R-67, R-68): the flats' and the stairs' rooms 3-5 sources in 2-3
##     assemblies of the house's (the Housekeeper's corner 2, every other 1); the ducts
##     and the vents' chamber 2-3 of the vents' light, the cables and the eye; the tech
##     floor so, and the Housekeeper's corner by the pump room over the count; no
##     assembly twice in a room but the hazard; no sign, poster, notice or hologram on
##     the vents' way; the agit stand on a north wall, a sign on a north or side one.
## 11: the old house's words by the room, the Housekeeper's three; «ВЫХОДА НЕТ» over no
##     way out (1.5 m off every door).
## 13: each assembly lights the floor with its colour, the hazard's beacon none; a
##     hazard's assembly by each switchboard, pipe and gas cylinder, its stripes by one
##     at a wall (R-68).
## 12 (R-64, 27): each sign and poster seen from the game's camera - its face to it,
##     the ray to its middle meeting no drawn triangle but its own assembly's.
## 12 (R-69): a sign whole on its piece of wall (over no door, no cold tube, no other
##     assembly); one cold north tube at most gives way.
## The code (game-developer): nodes with meta neon_id (variant, sources); KitLight;
## Beacon*; NeonSign*, NeonPoster*; layout.dress_seed, layout.taken_tube; NeonTube{N}.
## Till the code holds his line in place_look.gd, PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const DRESSED := "NeonKits.dress(layout, look, layout.dress_seed)"
const HOUSE: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t"]
const DUCTS: Array[StringName] = [&"vent_ducts", &"vent_box"]
const TECH := &"tech_floor"
const SEEDS: Array[int] = [0, 1, 2, 3, 4]
const HOUSE_KITS: Array[StringName] = [&"neon_upravdom", &"neon_agit", &"neon_house_sign", &"neon_upravdom_sign", &"neon_notice", &"neon_cables"]
const VENT_KITS: Array[StringName] = [&"neon_vent", &"neon_cables", &"upravdom_eye"]
const HAZARD := &"neon_hazard"
## R-67: the sources of each (the eye counts in the vents only).
const SOURCES := {
	&"neon_upravdom": 2, &"neon_agit": 1, &"neon_house_sign": 1, &"neon_upravdom_sign": 1,
	&"neon_notice": 1, &"neon_cables": 1, &"neon_hazard": 0, &"neon_vent": 1, &"upravdom_eye": 1,
}
## Rules 8d.11: the old house's words by the room, the Housekeeper's.
const HOUSE_WORDS := {
	&"kitchen_v2": ["КУХНЯ"], &"corridor_kitchen": ["КУХНЯ"], &"pillar_hall_v2": ["КРАСНЫЙ УГОЛОК"],
	&"gallery_v2": ["ПРАЧЕЧНАЯ", "ЭТАЖ 3"], &"corridor_t": ["ПРАЧЕЧНАЯ", "ЭТАЖ 3"], &"corridor_l": ["ПРАЧЕЧНАЯ", "ЭТАЖ 3"],
}
const UPRAVDOM_WORDS: Array[String] = ["ВЫХОДА НЕТ", "ЖИЛЬЦЫ ПОД ЗАЩИТОЙ", "СОБЛЮДАЙТЕ ГРАФИК"]
const COLD_KITS: Array[StringName] = [&"neon_agit", &"neon_house_sign"]
## ДЕФЕКТ Q-32 (the neon's common commit, game-developer): a sign drawn larger than its
## wall is counted - «ЖИЛЬЦЫ ПОД ЗАЩИТОЙ» in two lines drawn 5.34 m (width_of 5.05) and
## up to 3.36 m on a wall of 3: its edge under the cables beside it, its top over the
## wall (pillar_hall_v2 mirrored, seed 4). Held (a NOTE) till his line of the fix.
const Q32_FIX := "QA13: game-developer's line of the fix of Q-32"
## ДЕФЕКТ Q-33 (the same commit): the Housekeeper's eye over the count on a side wall
## while 1.2 m of the north wall stayed free beside the sign that took a cold tube's
## place (corridor_t mirrored, seed 2; R-73: the eye north first). Held till his line.
const Q33_FIX := "QA13: game-developer's line of the fix of Q-33"


## A check of a defect held till its fix (`fix` in the code): till then a NOTE.
func _held(ok: bool, line: String, fix: String, name: String) -> void:
	if code_holds(fix):
		check(ok, line)
	elif not ok:
		print("NOTE ДЕФЕКТ %s held: %s" % [name, line])

var _triangles: Dictionary = {}


static func _is_amber(c: Color) -> bool:
	return c.s >= 0.4 and c.h >= 0.03 and c.h <= 0.15


static func _is_cold_white(c: Color) -> bool:
	return c.s < 0.3 and c.v >= 0.7


func _dress(id: StringName, mirrored: bool, seed: int) -> RoomLayout:
	var layout := RoomTemplates.make(id, mirrored)
	layout.set(&"dress_seed", seed)
	arena.build(layout)
	await physics_frames(2)
	return layout


## The neon assemblies of the built room.
func _kits() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in arena.find_children("*", "Node3D", true, false):
		if node.has_meta(&"neon_id") and not node.is_queued_for_deletion() and (node as Node3D).is_visible_in_tree():
			out.append(node)
	return out


static func _id(kit: Node) -> StringName:
	return StringName(kit.get_meta(&"neon_id", &""))


## A sign's words (its meta, or its letters' mesh or label), lines joined by a space.
static func _text_of(kit: Node) -> String:
	var text := String(kit.get_meta(&"text", ""))
	if text.is_empty():
		for node in kit.find_children("*", "", true, false):
			if node is MeshInstance3D and (node as MeshInstance3D).mesh is TextMesh:
				text = ((node as MeshInstance3D).mesh as TextMesh).text
				break
			if node is Label3D:
				text = (node as Label3D).text
				break
	return text.replace("\n", " ").strip_edges()


## Where `kit` hangs in the room (x, z) and the way it faces (its +Z) on the floor.
func _at(kit: Node3D) -> Vector2:
	var local := arena.to_local(kit.global_position)
	return Vector2(local.x, local.z)


func _facing(kit: Node3D) -> Vector2:
	var z := (arena.global_transform.basis.inverse() * kit.global_basis.z)
	return Vector2(z.x, z.z).normalized()


static func _label(id: StringName, mirrored: bool, seed: int) -> String:
	return "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]


## R-73 (4da1104, widened in 3b1fb74): every assembly north first; one with no room
## there is not hung (another that fits is); a side wall only to make the count's lower
## bound (3 in the house, 2 on the vents' way) when nothing more fits north - the eye
## north first, then wherever it fits.
const NORTH_FIRST: Array[StringName] = [&"neon_upravdom", &"neon_agit", &"neon_notice", &"neon_house_sign", &"neon_upravdom_sign", &"neon_cables", &"neon_vent", &"upravdom_eye"]


## How much wall `kit` takes (game-developer's NeonKits.width_of: a sign by its words and
## letter, the others by their table), its letter `letter` (0: its own).
static func _wall_of(kit: Node, letter: float = 0.0) -> float:
	var neon := load("res://art/neon_kits.gd") as GDScript
	var text := String(kit.get_meta(&"text", ""))
	var own := float(kit.get_meta(&"letter", 0.0))
	for method: Dictionary in neon.get_script_method_list():
		if String(method["name"]) == "width_of":
			if (method["args"] as Array).size() >= 3:
				return float(neon.call(&"width_of", _id(kit), text, letter if letter > 0.0 else own))
			return float(neon.call(&"width_of", _id(kit), text))
	return 0.0


## A free run of a north mount that would take `kit` - its wall by NeonKits.width_of, a
## sign's with the small letter (0.35 m, the lead: north by a smaller letter before a
## side wall), its top no higher than the mount's: "" when none. What hangs on the north
## wall (the other assemblies by their width, a hologram by its run) takes its run; a
## cold tube's mount counts only while no other tube has given way (R-69).
func _north_room_for(layout: RoomLayout, kit: Node3D, kits: Array[Node3D]) -> String:
	var sign := _id(kit) == &"neon_house_sign" or _id(kit) == &"neon_upravdom_sign"
	var along := _wall_of(kit, 0.35 if sign else 0.0)
	var top := arena.to_local(_box(kit).end).y
	var taken: Variant = layout.get(&"taken_tube")
	var taken_tube := int(taken) if taken is int else -1
	var busy: Array[Vector2] = []
	for other in kits:
		if other != kit and _facing(other).y > 0.9:
			var x := _at(other).x
			var half := _wall_of(other) * 0.5
			busy.append(Vector2(x - half, x + half))
	# A hologram by the north wall takes its run of it (R-70: 1.2 m).
	for holo: Node in arena.find_children("Hologram", "", true, false):
		var at := _at(holo as Node3D)
		if at.y < -layout.size.y * 0.5 + 2.0:
			busy.append(Vector2(at.x - 0.6, at.x + 0.6))
	var mounts: Variant = layout.get(&"mounts")
	if not mounts is Array:
		return ""
	for mount: Dictionary in mounts:
		var inward: Vector2 = mount.get("inward", Vector2.ZERO)
		if inward.distance_to(Vector2(0.0, 1.0)) > 0.01 or float(mount.get("top", 0.0)) < top - 0.05:
			continue
		var yields := int(mount.get("yields", -1))
		if yields >= 0 and taken_tube >= 0 and yields != taken_tube:
			continue
		var at: Vector2 = mount.get("at", Vector2.ZERO)
		var half := float(mount.get("width", 0.0)) * 0.5
		# The free runs of [at - half, at + half] once the busy ones are taken away.
		var free: Array[Vector2] = [Vector2(at.x - half, at.x + half)]
		for b in busy:
			var next: Array[Vector2] = []
			for run in free:
				if b.y <= run.x or b.x >= run.y:
					next.append(run)
					continue
				if b.x > run.x:
					next.append(Vector2(run.x, b.x))
				if b.y < run.y:
					next.append(Vector2(b.y, run.y))
			free = next
		for run in free:
			if run.y - run.x >= along - 0.01:
				return "the north mount at %s, free %.1f-%.1f for %.1f m" % [at, run.x, run.y, along]
	return ""


## 12: the count, the kinds, the walls.
func test_each_room_hangs_its_neon_by_the_rules() -> bool:
	if not awaits_text(DRESSED, "rules 8d.12: the neon in the rooms"):
		return true
	await start_main(13601)
	await stage()
	var rooms := 0
	for id: StringName in HOUSE + DUCTS + [TECH]:
		for mirrored: bool in [false, true]:
			for seed: int in SEEDS:
				var layout_now := await _dress(id, mirrored, seed)
				rooms += 1
				var label := _label(id, mirrored, seed)
				var kits := _kits()
				var ids: Array[StringName] = []
				var extras: Array[StringName] = []
				for kit in kits:
					# Over the count (meta extra): the Housekeeper's sign in a room of the
					# house without his corner - his eye, no source (R-67, the art bible's
					# «три слоя времени»); his corner on the tech floor (R-68).
					if bool(kit.get_meta(&"extra", false)):
						extras.append(_id(kit))
						if _id(kit) == &"upravdom_eye":
							check_eq(int(kit.get_meta(&"sources", -1)), 0, "§8d.22 (R-67) %s: the eye over the count is no source" % label)
						continue
					ids.append(_id(kit))
					check_eq(int(kit.get_meta(&"sources", -1)), int(SOURCES.get(_id(kit), -1)), "§8d.22 (R-67) %s: %s's sources" % [label, _id(kit)])
				var own := ids.filter(func(k: StringName) -> bool: return k != HAZARD and k != &"hologram")
				if HOUSE.has(id):
					check(extras.all(func(k: StringName) -> bool: return k == &"upravdom_eye") and extras.size() <= 1, "§8d.12 %s: over the count only the Housekeeper's eye: %s" % [label, extras])
					if not extras.is_empty():
						check(not own.has(&"neon_upravdom"), "§8d.12 %s: his eye over the count only where his corner is not" % label)
				elif id == TECH:
					check(extras.all(func(k: StringName) -> bool: return k == &"neon_upravdom"), "§8d.12 (R-68) %s: over the count on the tech floor only his corner: %s" % [label, extras])
				else:
					check(extras.is_empty(), "§8d.12 %s: nothing over the count in the ducts: %s" % [label, extras])
				var once := {}
				for k: StringName in own:
					check(not once.has(k), "§8d.12 %s: %s twice in a room" % [label, k])
					once[k] = true
				var sources := 0
				for k: StringName in own:
					sources += int(SOURCES.get(k, 0))
				if HOUSE.has(id):
					check(own.all(func(k: StringName) -> bool: return HOUSE_KITS.has(k)), "§8d.10 %s: the house's assemblies only: %s" % [label, own])
					check(sources >= 3 and sources <= 5, "§8d.12 (R-62, R-67) %s: 3-5 sources: %d of %s" % [label, sources, own])
					check(own.size() >= 2 and own.size() <= 3, "§8d.12 %s: 2-3 assemblies: %s" % [label, own])
				else:
					# The tech floor: the Housekeeper's corner by the pump room, over the count
					# (R-68): only where its assembly stands.
					if id == TECH and (own.has(&"neon_upravdom") or extras.has(&"neon_upravdom")):
						var pump := arena.find_children("Assembly_tech_pump_room", "", true, false)
						var corner: Node3D = kits.filter(func(kit: Node3D) -> bool: return _id(kit) == &"neon_upravdom")[0]
						var near := pump.any(func(p: Node) -> bool: return _at(p as Node3D).distance_to(_at(corner)) <= 3.5)
						check(near, "§8d.10 (R-68) %s: the Housekeeper's corner on the tech floor only by the pump room: %s" % [label, "no pump room" if pump.is_empty() else "%.1f m off it" % _at(pump[0] as Node3D).distance_to(_at(corner))])
					var lights := own.filter(func(k: StringName) -> bool: return k != &"neon_upravdom" or id != TECH)
					check(lights.all(func(k: StringName) -> bool: return VENT_KITS.has(k)), "§8d.12 (R-68) %s: the vents' light, the cables and the eye only: %s" % [label, own])
					var counted := 0
					for k: StringName in lights:
						counted += int(SOURCES.get(k, 0))
					check(counted >= 2 and counted <= 3, "§8d.12 (R-58, R-68) %s: 2-3 sources of the vents' light, the cables, the eye: %d of %s" % [label, counted, lights])
					for name: String in ["NeonSign", "NeonPoster", "Notice", "Hologram"]:
						check(arena.find_children(name + "*", "", true, false).is_empty(), "§8d.12 (R-68) %s: no %s on the vents' way" % [label, name])
				# The walls: the agit stand on a north one, a sign on a north or side one; the
				# screens, the signs and the corner north first (R-73).
				for kit in kits:
					var k := _id(kit)
					var face := _facing(kit)
					if k == &"neon_agit":
						check(face.y > 0.9, "§8d.12 (R-64) %s: the agit stand on a north wall: facing %s" % [label, face])
					if k == &"neon_house_sign" or k == &"neon_upravdom_sign":
						check(face.y > -0.1, "§8d.12 (R-64) %s: the sign %s on a north or side wall: facing %s" % [label, k, face])
					if NORTH_FIRST.has(k) and absf(face.x) > 0.9:
						var room := _north_room_for(layout_now, kit, kits)
						var room_line := "§8d.12 (R-73) %s: %s on a side wall while the north had room for it: %s" % [label, k, room]
						if k == &"upravdom_eye":
							_held(room.is_empty(), room_line, Q33_FIX, "Q-33")
						else:
							check(room.is_empty(), room_line)
						# A side wall only to make the lower bound: what is not on a side
						# wall gives less than it (the eye aside: it hangs where it fits).
						if k != &"upravdom_eye" and not bool(kit.get_meta(&"extra", false)):
							var low := 3 if HOUSE.has(id) else 2
							var north_sources := 0
							for other in kits:
								if absf(_facing(other).x) <= 0.9 and not bool(other.get_meta(&"extra", false)) and _id(other) != HAZARD:
									north_sources += int(SOURCES.get(_id(other), 0))
							check(north_sources < low, "§8d.12 (R-73) %s: %s on a side wall though the others give %d (the lower bound %d)" % [label, k, north_sources, low])
	check(rooms >= 60, "control: rooms dressed: %d" % rooms)
	await finish()
	return true


## 11: the words by the room; «ВЫХОДА НЕТ» over no door.
func test_the_signs_words_by_the_room() -> bool:
	if not awaits_text(DRESSED, "rules 8d.11: the signs' words"):
		return true
	await start_main(13602)
	await stage()
	var signs := 0
	for id: StringName in HOUSE:
		for mirrored: bool in [false, true]:
			for seed: int in SEEDS:
				var layout := await _dress(id, mirrored, seed)
				var label := _label(id, mirrored, seed)
				for kit in _kits():
					var text := _text_of(kit)
					match _id(kit):
						&"neon_house_sign":
							signs += 1
							check((HOUSE_WORDS[id] as Array).has(text), "§8d.11 %s: the old house's sign says «%s», the rules %s" % [label, text, HOUSE_WORDS[id]])
						&"neon_upravdom_sign":
							signs += 1
							check(UPRAVDOM_WORDS.has(text), "§8d.11 %s: the Housekeeper's sign says «%s»" % [label, text])
							if text == "ВЫХОДА НЕТ":
								for door: Vector2 in layout.doors:
									check(_at(kit).distance_to(door) >= 1.5, "§8d.11 (§8g.19) %s: «ВЫХОДА НЕТ» over no door: %.2f m off the door at %s" % [label, _at(kit).distance_to(door), door])
	check(signs >= 10, "control: signs read: %d" % signs)
	await finish()
	return true


## The drawn box of `node` on the floor (x, z) and its top.
static func _box(node: Node) -> AABB:
	var box := AABB()
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m: Node in meshes:
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box


## 13 (R-68): every light to the floor in its colour; the beacons none; a hazard's
## assembly by each switchboard, pipe and gas cylinder, striped by one at a wall.
func test_every_light_on_the_floor_and_a_beacon_by_each_hazard() -> bool:
	if not awaits_text(DRESSED, "rules 8d.13: the neon's light in the rooms"):
		return true
	await start_main(13603)
	await stage()
	for id: StringName in HOUSE + DUCTS + [TECH]:
		for mirrored: bool in [false, true]:
			for seed: int in SEEDS.slice(0, 2):
				var layout := await _dress(id, mirrored, seed)
				var label := _label(id, mirrored, seed)
				var kits := _kits()
				for kit in kits:
					var k := _id(kit)
					var lights := kit.find_children("*", "Light3D", true, false)
					if k == HAZARD:
						check(lights.is_empty(), "§8d.13 %s: the hazard's beacon puts no light on the floor" % label)
						continue
					check(not lights.is_empty(), "§8d.13 %s: %s lights its wall and the floor" % [label, k])
					for light: Light3D in lights:
						var height := arena.to_local(light.global_position).y
						var reach := (light as OmniLight3D).omni_range if light is OmniLight3D else ((light as SpotLight3D).spot_range if light is SpotLight3D else 0.0)
						check(reach > height + 0.3, "§8d.13 %s: %s's light reaches the floor - %.1f m from %.1f m" % [label, k, reach, height])
						var wanted := _is_cold_white(light.light_color) if COLD_KITS.has(k) else _is_amber(light.light_color)
						check(wanted, "§8d.13 %s: %s's spot of its colour: %s" % [label, k, light.light_color])
				for beacon: Node in arena.find_children("Beacon*", "", true, false):
					check(beacon.find_children("*", "Light3D", true, false).is_empty(), "§8d.13 %s: the beacon %s puts no red on the floor" % [label, beacon.name])
				var hazards: Array = kits.filter(func(kit: Node3D) -> bool: return _id(kit) == HAZARD)
				for key: String in ["panels", "pipes", "gas"]:
					var points: Variant = layout.get(key)
					if not (points is PackedVector2Array or points is Array):
						continue
					for p: Vector2 in points:
						var by := hazards.filter(func(kit: Node3D) -> bool: return _at(kit).distance_to(p) <= 2.0)
						check(not by.is_empty(), "§8d.12 (R-68) %s: the hazard's assembly by the %s at %s" % [label, key, p])
						if key != "gas" and not by.is_empty():
							check(bool((by[0] as Node).get_meta(&"stripes", false)), "§8d.10 (R-68) %s: the %s at %s on a wall - its stripes" % [label, key, p])
	await finish()
	return true


func _tri(mesh: Mesh) -> TriangleMesh:
	var key := mesh.get_rid().get_id()
	if not _triangles.has(key):
		_triangles[key] = mesh.generate_triangle_mesh()
	return _triangles[key]


## What the room draws on `from`-`to` but under `own`: the meshes it crosses.
func _drawn_on(from: Vector3, to: Vector3, own: Node) -> Array[String]:
	var out: Array[String] = []
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or own.is_ancestor_of(m):
			continue
		if not (m.global_transform * m.get_aabb()).intersects_segment(from, to):
			continue
		var tri := _tri(m.mesh)
		var crossed := true
		if tri != null and tri.has_method(&"intersect_segment"):
			var local := m.global_transform.affine_inverse()
			crossed = not (tri.call(&"intersect_segment", local * from, local * to) as Dictionary).is_empty()
		if crossed:
			out.append(String(arena.get_path_to(m)))
	return out


## 12 (R-64, 27): each sign and poster seen from the game's camera (the hero on the
## room's open middle): its face to the camera, the ray to its middle meeting no drawn
## triangle but its own assembly's.
func test_each_sign_and_poster_seen_from_the_camera() -> bool:
	if not awaits_text(DRESSED, "rules 8d.12 (R-64): the neon seen"):
		return true
	await start_main(13604, {&"creep/damage": 0.0, &"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	var seen := 0
	for id: StringName in HOUSE:
		for mirrored: bool in [false, true]:
			for seed: int in SEEDS:
				await _dress(id, mirrored, seed)
				var label := _label(id, mirrored, seed)
				var open: Vector2 = arena.nav.nearest_open(Vector2.ZERO)
				place_player(arena.to_global(Vector3(open.x, 0.0, open.y)))
				var camera := tree.root.get_camera_3d()
				camera.get_parent().call(&"snap_to_target")
				var eye := camera.global_position
				for kit in _kits():
					for face_node: Node in kit.find_children("NeonSign*", "Node3D", true, false) + kit.find_children("NeonPoster*", "Node3D", true, false):
						var node := face_node as Node3D
						var middle := _box(node).get_center()
						var face := node.global_basis.z.normalized()
						check(face.dot((eye - middle).normalized()) > 0.1, "§8d.12 (R-64) %s: %s of %s turned to the camera: cos %.2f" % [label, node.name, _id(kit), face.dot((eye - middle).normalized())])
						var drawn := _drawn_on(eye, middle + face * 0.05, kit)
						check(drawn.is_empty(), "§8d.12 (R-64, 27) %s: %s of %s - the camera's ray meets %s" % [label, node.name, _id(kit), drawn])
						seen += 1
	check(seen >= 30, "control: signs and posters looked at: %d" % seen)
	await finish()
	return true


## The Housekeeper's screens of the built room (the corner's monitor, the notice).
func _screens() -> Array[Node]:
	var out: Array[Node] = []
	for node in arena.find_children("*", "", true, false):
		if (String(node.name) == "Monitor" or String(node.name) == "Notice") and node.has_method(&"is_violet") and not node.is_queued_for_deletion():
			out.append(node)
	return out


## A room of the house dressed with screens: the first seed that gives some.
func _with_screens(id: StringName) -> bool:
	for seed in 12:
		await _dress(id, false, seed)
		if not _screens().is_empty():
			return true
	return false


## Art bible §2 («во время сбоя у героя мониторы комнаты на мгновение идут фиолетовой
## рябью»): at the hero's glitch fired through the drum every screen of the room
## ripples violet; none before it, none at a module's shot; each its own within 1 s.
func test_the_screens_ripple_at_the_heros_glitch() -> bool:
	if not awaits_text(DRESSED, "art bible §2: the screens at the hero's glitch"):
		return true
	var rooms := 0
	for id: StringName in [&"kitchen_v2", &"corridor_l", &"gallery_v2", &"pillar_hall_v2"]:
		await start_main(13606, {&"drum/mode": 1.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
		no_hit_stop()
		await stage()
		if not await _with_screens(id):
			await finish()
			continue
		rooms += 1
		var screens := _screens()
		for node in screens:
			check(not bool(node.call(&"is_violet")), "art bible §2, %s: %s not violet before the glitch" % [id, node.name])
		var open: Vector2 = arena.nav.nearest_open(Vector2.ZERO)
		place_player(arena.to_global(Vector3(open.x, 0.0, open.y)))
		aim(Vector3.RIGHT)
		spawn(&"creep", arena.to_global(Vector3(open.x + 4.0, 0.0, open.y)))
		await physics_frames(2)
		drum.drum.hammer = 4
		await tap(&"drum_fire")
		await physics_frames(2)
		check(not fired.is_empty() and fired[fired.size() - 1].get("outcome", &"") != Drum.OUT_GLITCH, "control: %s: a module shot" % id)
		for node in screens:
			check(not bool(node.call(&"is_violet")), "art bible §2, %s: %s not violet at a shot that is no glitch" % [id, node.name])
		drum.advance(drum.cooldown_left() + 0.001)
		drum.drum.load_glitch()
		drum.drum.hammer = Drum.BLACK
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await physics_frames(2)
		check(not drum.drum.glitch_loaded, "control: %s: the glitch fired" % id)
		for node in screens:
			check(bool(node.call(&"is_violet")), "art bible §2, %s: at the hero's glitch %s ripples violet" % [id, node.name])
		await game_seconds(1.0)
		for node in screens:
			check(is_instance_valid(node) and not bool(node.call(&"is_violet")), "art bible §2, %s: %s its own look again within 1 s" % [id, node.name])
		await finish()
	check(rooms >= 2, "control: rooms with screens: %d" % rooms)
	return true


## §8г.19 as §8д.18 keeps it for the screens: on psychosis 40+ some of the room's screens
## ripple violet, not all; under 40 none.
func test_psychosis_40_ripples_some_screens() -> bool:
	if not awaits_text(DRESSED, "rules 8g.19: the screens at 40+"):
		return true
	for total: float in [30.0, 45.0, 75.0]:
		var screens_seen := 0
		var violet := 0
		for id: StringName in [&"kitchen_v2", &"corridor_l", &"gallery_v2", &"pillar_hall_v2", &"corridor_t"]:
			await start_main(13607, {&"drum/preset": 7.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
			await stage()
			if not await _with_screens(id):
				await finish()
				continue
			drum.call(&"set_psychosis_total", total)
			var screens := _screens()
			var ever := {}
			for t in 600:
				await physics_frames(1)
				for node in screens:
					if is_instance_valid(node) and bool(node.call(&"is_violet")):
						ever[node] = true
			screens_seen += screens.size()
			violet += ever.size()
			await finish()
		check(screens_seen >= 3, "control: %.0f: screens watched: %d" % [total, screens_seen])
		if total < 40.0:
			check_eq(violet, 0, "§8g.19 psychosis %.0f: no screen ripples violet" % total)
		else:
			check(violet > 0 and violet < screens_seen, "§8g.19 psychosis %.0f: some screens ripple violet, not all: %d of %d" % [total, violet, screens_seen])
	return true


## 12 (R-69): a sign whole on its piece of wall - over no door, no cold tube shown, no
## other assembly (side by side they may be, not over each other); one north tube at
## most gives way.
func test_a_sign_fits_its_wall_and_one_tube_at_most_yields() -> bool:
	if not awaits_text(DRESSED, "rules 8d.12 (R-69): the crowded walls"):
		return true
	await start_main(13605)
	await stage()
	for id: StringName in HOUSE:
		for mirrored: bool in [false, true]:
			for seed: int in SEEDS:
				var layout := await _dress(id, mirrored, seed)
				var label := _label(id, mirrored, seed)
				var kits := _kits()
				var tubes := arena.find_children("NeonTube*", "Node3D", true, false).filter(func(t: Node) -> bool: return not t.is_queued_for_deletion())
				# One tube at most gives way (layout.taken_tube, one index): it is taken
				# down, its light with it.
				var taken: Variant = layout.get(&"taken_tube")
				if taken is int and int(taken) >= 0:
					check(tubes.all(func(t: Node) -> bool: return String(t.name) != "NeonTube%d" % int(taken)), "§8d.12 (R-69) %s: the tube given way (%d) taken down" % [label, taken])
					check(arena.find_children("NeonLight%d" % int(taken), "", true, false).filter(func(t: Node) -> bool: return not t.is_queued_for_deletion()).is_empty(), "§8d.12 (R-69) %s: the tube given way (%d) its light taken down too" % [label, taken])
				for kit in kits:
					var k := _id(kit)
					if k != &"neon_house_sign" and k != &"neon_upravdom_sign":
						continue
					var box := _box(kit)
					var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-0.05)
					for tube: Node in tubes:
						if (tube as Node3D).is_visible_in_tree():
							var t := _box(tube)
							check(not flat.intersects(Rect2(t.position.x, t.position.z, t.size.x, t.size.z)) or t.end.y < box.position.y or t.position.y > box.end.y, "§8d.12 (R-69) %s: the sign «%s» over the cold tube %s" % [label, _text_of(kit), tube.name])
					# Two assemblies may share a piece of wall side by side (the lead: a bundle of
					# several sources is the author's idea) - not over each other.
					for other in kits:
						if other == kit or _id(other) == HAZARD:
							continue
						var o := _box(other)
						_held(not box.grow(-0.02).intersects(o.grow(-0.02)), "§8d.12 (R-69) %s: the sign «%s» over %s" % [label, _text_of(kit), _id(other)], Q32_FIX, "Q-32")
					# Whole on its wall: no higher than the room's wall.
					var top := arena.to_local(box.end).y
					_held(top <= Arena.WALL_HEIGHT + 0.05, "§8d.12 (R-69) %s: the sign «%s» whole on its wall - drawn to %.2f m, the wall %.1f" % [label, _text_of(kit), top, Arena.WALL_HEIGHT], Q32_FIX, "Q-32")
					for door: Vector2 in layout.doors:
						var a := arena.to_local(box.position)
						var b := arena.to_local(box.end)
						var span := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z)))
						check(not span.grow(0.0).intersects(Rect2(door - Vector2(1.4, 1.4), Vector2(2.8, 2.8))), "§8d.12 (R-69) %s: the sign «%s» over the door at %s" % [label, _text_of(kit), door])
	await finish()
	return true
