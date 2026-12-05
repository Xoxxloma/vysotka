## Acceptance, rules 8g.1-6 and 8g.20-21 (task 12, D-047; 78ea5df, 8585142, R-55..R-57
## 6fe838d, c0da6ca): the places after the playtest. Built rooms are read as the game
## builds them (arena.build), every template plain and mirrored.
## 6: the washing on its lines out of the props for good, no replacement
##    (game-developer2's d6a4267).
## 20: the vents' places - the ducts, the vent box, the tech floor (R-57), plain and
##    mirrored - hold only what could be in a vent: no flat's doors (the ways in and
##    out are grates and hatches of a duct and breaches), no pipes but on the tech
##    floor («техэтаж с трубами»), no tiles, linoleum or parquet (the ducts' floor sheet
##    steel, the tech floor's concrete), no furniture or household of the flats
##    (game-developer2's 4d45789). R-59 (e26e34e): the vent box is the floor's
##    concrete vent chamber, not a duct - concrete, its barrel the guides' camp's; the
##    dive seat, the mattress, the crates, the sack, the bucket are the guides' junk;
##    no wall notice in the ducts or the vent box (game-developer2's d8dee9b), the
##    Upravdom's terminal only on the tech floor, his eye anywhere.
extends "res://tests/qa/qa_base.gd"

const VENTS_8G: Array[StringName] = [&"vent_ducts", &"vent_box", &"tech_floor"]
## Words of a flat's furniture and household in the kinds of things and decor.
const FLAT_THINGS: Array[String] = [
	"stove", "sink", "kitchen", "family", "dining", "table", "chair", "sofa", "bed",
	"wardrobe", "fridge", "tv", "laundry", "windows", "cupboard", "bath", "toilet",
	"carpet", "rug", "parquet", "linoleum",
]


## The words of a kind ("kit:family_corner_tv" -> kit, family, corner, tv).
static func _words(text: String) -> PackedStringArray:
	return text.to_lower().replace(":", "_").replace("/", "_").replace("-", "_").split("_", false)


## 20: the vents hold only what could be in a vent.
func test_the_vents_hold_only_what_could_be_in_a_vent() -> bool:
	await start_main(12602)
	no_hit_stop()
	await stage()
	for id: StringName in VENTS_8G:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			check_eq(layout.get(&"exit_look"), RoomLayout.EXIT_GRATE, "§8g.20 %s: its ways out are a duct's grates, not a flat's doors" % label)
			check(layout.surface != RoomLayout.SURFACE_TILES, "§8g.20 %s: no tiles on its floor" % label)
			if id == &"vent_ducts":
				check_eq(layout.surface, RoomLayout.SURFACE_DUCT, "§8g.20 %s: the duct's floor is sheet steel" % label)
			if id == &"tech_floor":
				check_eq(layout.surface, RoomLayout.SURFACE_CONCRETE, "§8g.20 %s: the tech floor's floor is concrete" % label)
			for patch: Dictionary in layout.floor_patches:
				check(not ["parquet", "linoleum"].has(String(patch.get("surface", ""))), "§8g.20 %s: no parquet or linoleum: %s" % [label, patch])
			var things: Array[String] = []
			for kind in layout.obstacle_kinds:
				things.append(String(kind))
			for item: Dictionary in layout.decor:
				things.append("%s/%s/%s" % [item.get("kind", ""), item.get("kit", ""), item.get("model", "")])
			var pipes_seen := things.filter(func(t: String) -> bool: return _words(t).has("pipes") or _words(t).has("pipe") or _words(t).has("mains"))
			if id == &"tech_floor":
				check(not pipes_seen.is_empty() or not layout.pipes.is_empty(), "control: the tech floor has its pipes (§8a.7)")
			else:
				check(pipes_seen.is_empty(), "§8g.20 %s: no pipes on its walls or floor: %s" % [label, pipes_seen])
				check(layout.pipes.is_empty(), "§8g.20 %s: no pipe of the hazards: %s" % [label, layout.pipes])
			var flat: Array[String] = []
			for thing: String in things:
				for word in _words(thing):
					if FLAT_THINGS.has(word):
						flat.append(thing)
						break
			check(flat.is_empty(), "§8g.20 %s: no furniture or household of the flats: %s" % [label, flat])
			if id != &"tech_floor":
				var terminals := things.filter(func(t: String) -> bool: return t.contains("upravdom_terminal"))
				check(terminals.is_empty(), "§8g.20 (R-59) %s: the Upravdom's terminal only on the tech floor: %s" % [label, terminals])
				var notices := things.filter(func(t: String) -> bool: return t.contains("wall_notice") or t.contains("holo_notice"))
				check(notices.is_empty(), "§8g.20 (R-59) %s: no wall notice in the vents: %s" % [label, notices])
			# Built: every door a grate; the enemies come by vents, hatches and breaches.
			arena.build(layout)
			await physics_frames(1)
			var looks := 0
			for node in arena.find_children("*", "", true, false):
				if node is DoorLook:
					looks += 1
					check(bool(node.call(&"is_grate")), "§8g.20 %s: the door %s looks a grate" % [label, node.get_parent().name])
			check(looks > 0, "control: %s has its doors" % label)
			for entry: EntryPoint in EntryPoints.of(arena):
				check(not [EntryPoint.KIND_DOOR, EntryPoint.KIND_FRONT].has(entry.kind), "§8g.20 %s: no enemy comes by a flat's door: %s" % [label, entry.kind])
	# The rule is the vents': a kitchen keeps its doors and tiles.
	var kitchen := RoomTemplates.make(PlaceRooms.KITCHEN, false)
	check_eq(kitchen.get(&"exit_look"), RoomLayout.EXIT_DOOR, "control: the kitchen's doors are doors")
	await finish()
	return true

## 20 (8cb1c32, the lead after the author's playtest): the tech floor's mains lie low -
## nothing of them above 0.8 m over the floor (rows of pipes on posts read from above as
## a fence) - their body as before: the hero cannot walk through them. Plain and
## mirrored.
func test_the_tech_floors_mains_lie_low() -> bool:
	await start_main(12603)
	no_hit_stop()
	await stage()
	for mirrored: bool in [false, true]:
		var label := "tech_floor%s" % (" mirrored" if mirrored else "")
		arena.build(RoomTemplates.make(&"tech_floor", mirrored))
		await physics_frames(2)
		var groups := arena.find_children("Mains", "Node3D", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
		check(not groups.is_empty(), "control: %s has its mains" % label)
		var space := player.get_world_3d().direct_space_state
		for group: Node3D in groups:
			var top := -INF
			for mesh: Node in group.find_children("*", "MeshInstance3D", true, false):
				var m := mesh as MeshInstance3D
				if m.mesh != null and m.is_visible_in_tree():
					top = maxf(top, (m.global_transform * m.mesh.get_aabb()).end.y)
			check(top <= 0.8 + 0.01, "§8g.20 (8cb1c32) %s: the mains %s lie low - %.2f m at the top (0.8 at most)" % [label, group.get_parent().name, top])
			var query := PhysicsPointQueryParameters3D.new()
			query.position = group.global_position + Vector3.UP * 0.9
			query.collision_mask = Layers.WORLD
			check(not space.intersect_point(query, 1).is_empty(), "§8g.20 (8cb1c32) %s: the mains %s keep their body - solid at the hero's chest" % [label, group.get_parent().name])
	await finish()
	return true


## Words of a washing line in a node's name or a decor's and a kit's kind.
## (Not "cloth": a tablecloth is no washing.)
const WASHING := ["laundry", "washing", "clothesline"]


static func _washing_word(text: String) -> String:
	var low := text.to_lower()
	for word: String in WASHING:
		if low.contains(word):
			return word
	return ""


## 6: no room of any template, plain or mirrored, has a washing line - not in its
## layout's decor or kits, not among the nodes the room is built of.
func test_no_washing_line_in_any_room() -> bool:
	await start_main(12601)
	no_hit_stop()
	await stage()
	var rooms := 0
	for id: StringName in RoomTemplates.IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			for item: Dictionary in layout.decor:
				var word := _washing_word(String(item.get("kind", "")) + " " + String(item.get("kit", "")))
				check(word.is_empty(), "§8g.6 %s: no washing in its decor (%s)" % [label, item])
			for kind in layout.obstacle_kinds:
				check(_washing_word(String(kind)).is_empty(), "§8g.6 %s: no washing among its things (%s)" % [label, kind])
			arena.build(layout)
			await physics_frames(1)
			rooms += 1
			var found: Array[String] = []
			for node in arena.find_children("*", "", true, false):
				if not _washing_word(String(node.name)).is_empty():
					found.append(String(node.name))
			check(found.is_empty(), "§8g.6 %s: no washing among the built room's nodes: %s" % [label, found])
	check(rooms >= 20, "control: rooms built: %d" % rooms)
	await finish()
	return true
