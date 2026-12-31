## Tier 4's places on tier 1's forms set as the palace (tier4.md §1.0, §3): its kits and marble columns, no tier 1
## junk; silk burgundy walls and muted gilt in §1.0's windows, no red of danger, none on the floor; silk over a
## marble dado, chandelier spots and sconces for light, dark wood doors.
extends TestCase

const LOOK := preload("res://art/palace_look.gd")
const DRESS := preload("res://rooms/palace/palace_dress.gd")
const AUDITORIUM := preload("res://art/auditorium_look.gd")
## Obstacle kinds a palace may hold besides its kits (the form's walls and columns).
const KINDS: Array[StringName] = [&"pillar", &"wall"]
## Decor kits a palace may hang besides its own: the Housekeeper's eye and radio point
## (§1.0 «Управдом»); the gallery's pit its rebar (the form's drop).
const DECOR_KITS: Array[String] = ["upravdom_eye", "loudspeaker", "pit_rebar"]
const FLOORS: Array[String] = ["palace_marble", "palace_parquet"]
## tier4.md §1.0 windows.
const SILK_HUE := Vector2(0.94, 0.955)
const SILK_SAT := Vector2(0.40, 0.55)
const SILK_VALUE := 0.30
const GILT_HUE := Vector2(0.10, 0.13)
const GILT_SAT := Vector2(0.30, 0.53)
const GILT_VALUE := 0.55
## Spectators in a hall at most (the frame's budget).
const AUDIENCE_MOST := 130
## A spectator's triangles at most.
const MOST_TRIANGLES := 5600


func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.tier_pool(path, 4):
			# The forms of tier 1's (a room of its own lays its own).
			if String(id).begins_with(RoomTemplates.tier_prefix(4)) and RoomForms.FIGHT_IDS.has(PlaceKit.form_of(id)) and not out.has(id):
				out.append(id)
	return out


## Red by test_qa_colors' band (saturation from 0.35, hue under 0.04 or over 0.96) or
## test_palette's (saturation over 0.3, hue over 0.958 or under 0.042).
static func _red(color: Color) -> bool:
	if color.v < 0.12:
		return false
	return (color.s >= 0.35 and (color.h < 0.04 or color.h > 0.96)) or (color.s > 0.3 and (color.h > 0.958 or color.h < 0.042))


## Burgundy or red: a warm red to violet-red hue of some saturation.
static func _burgundy(color: Color) -> bool:
	return color.s > 0.25 and color.v > 0.05 and (color.h > 0.9 or color.h < 0.04)


func test_every_place_is_set_as_the_palace() -> bool:
	var ids := _places()
	check(ids.size() >= 5, "control: tier 4's places of tier 1's forms: %s" % [ids])
	for id in ids:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			check(Palace.on(layout), "%s: a place of the palace: %s" % [label, layout.id])
			check(layout.themes.is_empty() and layout.assemblies.is_empty() and layout.places.is_empty(), "%s: no tier 1 assemblies" % label)
			check(layout.decals.is_empty(), "%s: no litter on its floor" % label)
			check(not layout.neon and layout.haze == 0.0, "%s: no house's neon, no haze" % label)
			check(layout.floor_patches.size() == 1 and bool(layout.floor_patches[0].get("whole", false)), "%s: its floor wall to wall" % label)
			if not layout.floor_patches.is_empty():
				check(FLOORS.has(String(layout.floor_patches[0].get("surface", ""))), "%s: dark marble or parquet: %s" % [label, layout.floor_patches[0].get("surface", "")])
			var wainscot := false
			for item: Dictionary in layout.decor:
				var kind := String(item.get("kind", ""))
				check(kind != "lamp" and kind != "model", "%s: no plain lamp, no rubble: %s" % [label, kind])
				if kind == "kit":
					var kit := String(item.get("kit", ""))
					check(kit.begins_with("palace_") or DECOR_KITS.has(kit), "%s: the palace's wall things: %s" % [label, kit])
				wainscot = wainscot or kind == "wainscot"
			check(wainscot, "%s: its dado" % label)
			check(layout.obstacle_kinds.size() == layout.obstacles.size() and layout.obstacle_yaws.size() == layout.obstacles.size(), "%s: its things' lists whole" % label)
			var kits := 0
			for index in layout.obstacles.size():
				var kind := String(layout.obstacle_kind(index))
				check(KINDS.has(StringName(kind)) or kind.begins_with(PropScale.KIT_PREFIX + "palace_"), "%s: no thing of tier 1: %s" % [label, kind])
				if kind.begins_with(PropScale.KIT_PREFIX):
					kits += 1
					var block := Kit.block_of(kind.trim_prefix(PropScale.KIT_PREFIX))
					var rect := layout.obstacles[index]
					check(rect.size.is_equal_approx(block) or rect.size.is_equal_approx(Vector2(block.y, block.x)), "%s: %s's body its kit's block" % [label, kind])
					var half := layout.size * 0.5
					check(rect.position.x >= -half.x - 0.01 and rect.end.x <= half.x + 0.01 and rect.position.y >= -half.y - 0.01 and rect.end.y <= half.y + 0.01, "%s: %s inside the room" % [label, kind])
			check(layout.has_shaft(), "%s: the lift shaft" % label)
			check(layout.is_free(layout.player_spawn, 0.7), "%s: the hero's way in free" % label)
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s free" % [label, spawn])
				check(not nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)).is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
			var again := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			check(again.obstacles == layout.obstacles and again.obstacle_kinds == layout.obstacle_kinds, "%s: the same in every run" % label)
	return true


## tier4.md §1.0: a form's places and things get the palace's kits (the hall of the
## stage and the chair rows: a presidium's tables and banquettes); its heaps columns.
func test_the_forms_things_become_the_palace_s() -> bool:
	var hall := RoomTemplates.make(&"t4_pillar_hall_v2", false, AssemblyPicks.new(), 7)
	var kinds: Array[String] = []
	for index in hall.obstacles.size():
		kinds.append(String(hall.obstacle_kind(index)))
	check(kinds.has("kit:palace_presidium_table") and kinds.has("kit:palace_banquette"), "the stage a presidium's tables, the chair rows banquettes: %s" % [kinds])
	var court := RoomTemplates.make(&"t4_courtyard", false, AssemblyPicks.new(), 7)
	var plain := RoomTemplates.make(&"courtyard", false, AssemblyPicks.new(), 7)
	check_eq(court.obstacles.slice(0, plain.obstacles.size()), plain.obstacles, "the courtyard's heaps keep their bodies")
	for index in plain.obstacles.size():
		check_eq(court.obstacle_kind(index), PlaceKit.PILLAR, "a heap of junk a marble column")
	return true


func test_the_colours_by_tier4_1_0() -> bool:
	var silk := LOOK.silk().albedo_texture.get_image()
	check(silk != null and not silk.is_empty(), "control: the silk's picture")
	if silk != null and not silk.is_empty():
		var wrong := 0
		for y in silk.get_height():
			for x in silk.get_width():
				var c := silk.get_pixel(x, y) * LOOK.silk().albedo_color
				if _red(c) or c.h < SILK_HUE.x or c.h > SILK_HUE.y or c.s < SILK_SAT.x or c.s > SILK_SAT.y or c.v > SILK_VALUE:
					wrong += 1
		check_eq(wrong, 0, "§1.0: the walls' silk burgundy in its first window, no red of danger")
	var gilt := LOOK.gilt().albedo_color
	check(gilt.h >= GILT_HUE.x and gilt.h <= GILT_HUE.y and gilt.s >= GILT_SAT.x and gilt.s <= GILT_SAT.y and gilt.v <= GILT_VALUE, "§1.0: the gilt muted: %s (h %.3f s %.2f v %.2f)" % [gilt, gilt.h, gilt.s, gilt.v])
	check(not (gilt.h >= 0.1 and gilt.h <= 0.145 and gilt.s >= 0.6 and gilt.v >= 0.6), "§1.0: not the three's ochre")
	for surface: String in FLOORS:
		var texture := load(RoomKit.FLOOR_DIR + PlaceLook.SURFACES[surface]) as Texture2D
		check(texture != null, "control: %s's picture" % surface)
		if texture == null:
			continue
		var image := texture.get_image().duplicate() as Image
		if image.is_compressed():
			image.decompress()
		var red := 0
		var light := 0
		var seen := 0
		for y in range(0, image.get_height(), 8):
			for x in range(0, image.get_width(), 8):
				var c := image.get_pixel(x, y)
				seen += 1
				if _burgundy(c) or _red(c):
					red += 1
				if c.get_luminance() > 0.5:
					light += 1
		check_eq(red, 0, "§1.0: no burgundy and no red on the floor (%s)" % surface)
		check(light <= seen / 100, "§1.0: the floor dark (%s: %d light points of %d)" % [surface, light, seen])
	return true


func _arena(id: StringName) -> Arena:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, false, null, 2)
	add_node(arena)
	RoomLook.enabled = before
	return arena


func test_a_palace_room_s_look() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for id: StringName in [&"t4_pillar_hall_v2", &"t4_corridor_t"]:
		var arena := _arena(id)
		await physics_frames(1)
		var layout := arena.layout
		var wall := arena.get_node(^"Geometry/WallWest").find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
		check(wall.material_override == LOOK.silk(), "%s: the walls burgundy silk" % id)
		var dado := 0
		var rail := 0
		for node in arena.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var material: Material = mesh.material_override if mesh.material_override != null else (mesh.mesh.surface_get_material(0) if mesh.mesh != null and mesh.mesh.get_surface_count() > 0 else null)
			if material == LOOK.dado():
				dado += 1
			if material == LOOK.gilt():
				rail += 1
		check(dado > 0, "%s: a dark marble dado" % id)
		check(rail > 0, "%s: its gilt rail" % id)
		check(arena.find_children("CentreBulb*", "", true, false).is_empty(), "%s: no house's bulbs" % id)
		for node in arena.find_children("CentreLamp*", "Light3D", true, false):
			var tint := (node as Light3D).light_color
			check(tint.s <= 0.05 and tint.b - tint.g <= 0.03, "%s: §1.0 the hall's light cold neutral white: %s" % [id, tint])
		var sconces := arena.find_children("SconceLight*", "OmniLight3D", true, false)
		check(not sconces.is_empty(), "%s: sconces on its walls" % id)
		for node in sconces:
			var light := node as OmniLight3D
			check(light.omni_range < light.global_position.y, "%s: %s short of the floor (no pool)" % [id, light.name])
		check(arena.find_children("LampLight", "", true, false).is_empty(), "%s: no plain lamp over the floor" % id)
		var chandeliers := arena.find_children("PalaceChandelier*", "", true, false)
		check(not chandeliers.is_empty() and chandeliers.size() == RoomLook.lamp_spots(layout).size(), "%s: a chandelier's spot in every centre lamp's place: %d" % [id, chandeliers.size()])
		for holder in chandeliers:
			check(not (holder as Node3D).find_children("Spot", "SpotLight3D", true, false).is_empty(), "%s: %s lights its spot" % [id, holder.name])
		var doors := arena.get_doors()
		check(not doors.is_empty(), "control: %s has doors" % id)
		for door in doors:
			var look := door.get_node_or_null(^"Look")
			if PropModels.scene_of(LOOK.PALACE_DOOR) != null:
				check(look != null and str(look.get_meta(DoorLook.LOOK_META, "")) == LOOK.PALACE_DOOR, "%s: its door the palace's dark wood" % id)
		var ways := 0
		for node in arena.find_children("*", "", true, false):
			if node is EntryPoint:
				ways += 1
				check((node as EntryPoint).shop, "%s: its ways in clean, no worn iron" % id)
		check(ways > 0, "control: %s has ways in" % id)
		arena.queue_free()
		await physics_frames(1)
	return true


## tier4.md §1.1: the auditorium's look - the curtain's burgundy velvet with the evening's programme (cold
## white), lit from below by the footlights alone; no far windows; the boxes in the side walls with the
## holographic spectators (within the hall's budget), clapping at a blow at an enemy and at the hero.
## tier4.md §1.1: a box behind each parapet - within its own space past the wall, a chair under every spectator, its
## portieres and a dim cold light of its own; the wall's cut and the house's dark mass keep off it.
func _the_boxes(look: Node, layout: RoomLayout, boxes: Array[Dictionary]) -> void:
	var chairs := 0
	for node: MultiMeshInstance3D in look.find_children("Chairs*", "MultiMeshInstance3D", true, false):
		chairs += node.multimesh.instance_count
	var spots := 0
	for block in PalaceRooms.audience(layout):
		spots += (block["seats"] as Array).size()
	check_eq(chairs, spots, "a chair under every spectator")
	check_eq(look.find_children("PortiereFar", "MeshInstance3D", true, false).size(), boxes.size(), "every opening's portieres")
	for lamp: OmniLight3D in look.find_children("BoxLight", "OmniLight3D", true, false):
		check(lamp.light_color.s <= 0.05 and lamp.light_cull_mask & 1 == 0, "§1.0: a box's light cold white, off the hall's floor")
	var shells := look.find_children("Shell", "Node3D", true, false)
	check_eq(shells.size(), boxes.size(), "a box behind every parapet's section")
	for index in mini(shells.size(), boxes.size()):
		var room: Rect2 = boxes[index]["room"]
		var mesh := shells[index].get_child(0) as MeshInstance3D
		var drawn := mesh.global_transform * mesh.get_aabb()
		var past := Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z).intersection(room.grow(0.01))
		check(past.size.is_equal_approx(room.size) or past.get_area() > room.get_area() * 0.98, "its walls fill its space: %s of %s" % [past, room])
	for node: MeshInstance3D in look.get_parent().find_children("*", "MeshInstance3D", false, false):
		if not (String(node.name).contains("Cut") or String(node.name).begins_with("Outside")) or node.position.y < 2.9:
			continue
		var over := node.transform * node.get_aabb()
		for box in boxes:
			var room: Rect2 = box["room"]
			check(not Rect2(over.position.x, over.position.z, over.size.x, over.size.z).grow(-0.01).intersects(room), "%s off the box %s" % [node.name, room])


func test_the_auditorium_s_look() -> bool:
	var layout := RoomTemplates.make(&"t4_auditorium", false, AssemblyPicks.new(), 3)
	check(not layout.decor.any(func(item: Dictionary) -> bool: return String(item.get("kind", "")) == "windows"), "no windows on the curtain's wall")
	check(FLOORS.has(String(layout.floor_patches[0].get("surface", ""))) if not layout.floor_patches.is_empty() else false, "its ball floor the palace's parquet")
	var velvet := AUDITORIUM.velvet().albedo_color
	check(velvet.h >= SILK_HUE.x and velvet.h <= SILK_HUE.y and velvet.s >= SILK_SAT.x and velvet.s <= SILK_SAT.y and velvet.v <= SILK_VALUE and not _red(velvet), "§1.0: the velvet burgundy in its window: h %.3f s %.2f v %.2f" % [velvet.h, velvet.s, velvet.v])
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var arena := _arena(&"t4_auditorium")
	await physics_frames(2)
	var look := arena.find_child("AuditoriumLook", true, false)
	check(look != null, "control: the auditorium's look")
	if look == null:
		return true
	var curtain := look.get_node_or_null(^"Curtain") as MeshInstance3D
	check(curtain != null and curtain.material_override == AUDITORIUM.velvet(), "the curtain velvet")
	var program := look.get_node_or_null(^"Programme") as Label3D
	check(program != null and program.text == Strings.of(AUDITORIUM.PROGRAM_KEY), "the evening's programme on the curtain")
	if program != null:
		check(program.outline_size == 0 and program.modulate.s <= 0.05, "the programme cold white with no contour (static's is the glitch's)")
	var uplights := look.find_children("Uplight*", "SpotLight3D", false, false)
	check(not uplights.is_empty(), "the footlights light the curtain")
	for node in uplights:
		var light := node as SpotLight3D
		check(light.light_cull_mask == 1 << (AUDITORIUM.OWN_LAYER - 1) and curtain != null and curtain.layers & light.light_cull_mask != 0, "%s on the curtain alone, not the floor" % light.name)
	var halls: Array[HoloAudience] = []
	for node in look.find_children("*", "Node3D", true, false):
		if node is HoloAudience:
			halls.append(node as HoloAudience)
	var boxes := PalaceRooms.boxes(arena.layout)
	check_eq(halls.size(), boxes.size(), "§1.1: spectators in every box")
	var seats := 0
	for hall in halls:
		seats += hall.taken
		for part in hall.halls:
			var mesh := part.multimesh.mesh
			check(mesh.get_faces().size() / 3 <= MOST_TRIANGLES, "%s: within the hall's budget (%d triangles)" % [part.name, mesh.get_faces().size() / 3])
	check(seats > 0 and seats <= AUDIENCE_MOST, "spectators in the boxes, within the budget: %d" % seats)
	_the_boxes(look, arena.layout, boxes)
	var someone := Actor.new()
	add_node(someone)
	Events.enemy_hit.emit(someone, HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check(halls.all(func(hall: HoloAudience) -> bool: return hall.is_clapping()), "a blow at an enemy - the hall claps")
	await seconds(HoloAudience.CLAP_SEC + 0.2)
	check(halls.all(func(hall: HoloAudience) -> bool: return not hall.is_clapping()), "then still")
	Events.player_hit.emit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	check(halls.all(func(hall: HoloAudience) -> bool: return hall.is_clapping()), "a blow at the hero - the hall claps as well")
	arena.queue_free()
	await physics_frames(1)
	return true
