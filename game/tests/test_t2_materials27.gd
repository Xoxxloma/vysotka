## Task 27, §4 (docs/levels/tier2.md «Итог»): tier 2's materials made by code
## (T2Materials) - the workshops' forms on the factory's concrete (worn, oil
## glossier than the rest, shavings), tier 1's corridors and the vents as they
## were (the author, §8як.6); the walls' lower band in the factory's chipped
## paint; the machines' inventory numbers stencilled on the floor, the shop's
## name on the far wall; a screen's amber in its own map; no red in any of them.
## Slice 3: the workshops' light - pendant lamps, cold white; amber only of the
## melt and the screens (the wall things' lights off); the machines' screens on
## their own map; the press's plate in a yellow-black band.
extends TestCase

## The lights of a workshop that may be warm: the melt's, the screens', the
## press's lamp (a danger's signal), the hazards' (EnvTarget: danger), the
## plan's LED board (a screen). The house beyond the walls (a breach's, the
## pocket next door) is not the workshop's light.
const WARM_OF: Array[String] = ["Screen", "Port", "Molten", "Furnace", "Glow", "LedBoard"]


func _layout(form: StringName, mirrored: bool = false) -> RoomLayout:
	return RoomTemplates.make(StringName(RoomTemplates.T2_PREFIX + String(form)), mirrored, null, 1)


func test_the_workshops_stand_on_the_factory_s_concrete() -> bool:
	for form in Workshops.FACTORY_FORMS:
		for mirrored: bool in [false, true]:
			var layout := _layout(form, mirrored)
			check_eq(layout.surface, RoomLayout.SURFACE_FACTORY, "§4 %s: the factory's concrete" % layout.id)
			var drawn := RoomLook.floor_material(layout)
			check(drawn.albedo_texture == T2Materials.factory_floor().albedo_texture, "§4 %s: its floor drawn so" % layout.id)
	# Tier 1's corridors and the vents keep theirs.
	for form: StringName in [&"corridor_t", &"corridor_l", &"corridor_kitchen", &"vent_box", &"dormitory"]:
		check(_layout(form).surface != RoomLayout.SURFACE_FACTORY, "§8як.6 %s keeps its floor" % form)
	check_eq(RoomTemplates.make(AssemblyHall.ID).surface, RoomLayout.SURFACE_FACTORY, "the Brigade's hall: the lathe hall's concrete")
	return true


func test_the_floor_is_worn_oiled_and_strewn_with_shavings() -> bool:
	# The critic after a09953c: no camouflage - the floor's picture no oil stain,
	# its wet sheen all over (its gloss FLOOR_ROUGH, a little either side); the
	# oil a machine's (Workshops.oil). R-76 with a margin: its tone lifted.
	var floor := T2Materials.factory_floor()
	var albedo := floor.albedo_texture.get_image()
	var rough := floor.roughness_texture.get_image() if floor.roughness_texture != null else null
	check(rough != null, "§4 its gloss in a map")
	if rough == null:
		return true
	if albedo.is_compressed():
		albedo.decompress()
	var darkest := 1.0
	var bright := 0
	var glossiest := 1.0
	var roughest := 0.0
	for x in albedo.get_width():
		for y in albedo.get_height():
			var tone := albedo.get_pixel(x, y).get_luminance()
			darkest = minf(darkest, tone)
			if tone > 0.6:
				bright += 1
			var r := rough.get_pixel(x, y).r
			glossiest = minf(glossiest, r)
			roughest = maxf(roughest, r)
	check(darkest > 0.33, "§4 no dark stain in its picture: the darkest %.2f" % darkest)
	check(roughest < T2Materials.FLOOR_ROUGH + T2Materials.ROUGH_PLAY + 0.02 and glossiest > T2Materials.FLOOR_ROUGH - T2Materials.ROUGH_PLAY - 0.02, "§4 its wet sheen all over: %.2f-%.2f" % [glossiest, roughest])
	check(bright > 40, "§4 the shavings: %d bright specks" % bright)
	var stains := 0
	for form in Workshops.FACTORY_FORMS:
		var layout := _layout(form)
		for item: Dictionary in layout.decor.filter(func(i: Dictionary) -> bool: return i.get("kind") == "wet" and bool(i.get("oil", false))):
			stains += 1
			var at: Vector2 = item["at"]
			check(layout.obstacles.any(func(rect: Rect2) -> bool: return rect.grow(Workshops.OIL_OFF + 0.05).has_point(at)), "§4 %s: the oil by a machine" % layout.id)
	check(stains >= 6, "§4 the oil stains by the machines: %d" % stains)
	return true


func test_no_red_in_tier_2_s_materials() -> bool:
	var materials: Dictionary[String, StandardMaterial3D] = {
		"floor": T2Materials.factory_floor(), "paint": T2Materials.factory_paint(), "stripe": T2Materials.stripe(),
	}
	for name: String in materials:
		var image := materials[name].albedo_texture.get_image()
		if image.is_compressed():
			image.decompress()
		var red := 0
		for x in image.get_width():
			for y in image.get_height():
				var c := image.get_pixel(x, y)
				if c.s > 0.35 and c.v > 0.2 and (c.h < 0.05 or c.h > 0.95):
					red += 1
		check_eq(red, 0, "§4 no red in the %s" % name)
	var screen := T2Materials.screen()
	check(screen.emission_enabled and screen.emission_texture != null, "§4 a screen's light in its own map")
	check(screen.albedo_color.get_luminance() < 0.1, "its paint dark")
	check(screen.emission.h > 0.05 and screen.emission.h < 0.16, "its amber, not red: hue %.3f" % screen.emission.h)
	return true


func test_the_machines_are_numbered_and_the_shop_named() -> bool:
	var numbers := RegEx.create_from_string("^[ТСШП]-\\d{3}$")
	var named := 0
	for form in Workshops.FACTORY_FORMS:
		var layout := _layout(form)
		var machines := 0
		for index in layout.obstacles.size():
			var kind := String(layout.obstacle_kind(index))
			if kind.begins_with(PlaceRooms.KIT_PREFIX) and Workshops.NUMBERED.has(kind.trim_prefix(PlaceRooms.KIT_PREFIX)):
				machines += 1
		var stencils := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "stencil")
		var on_floor := stencils.filter(func(item: Dictionary) -> bool: return bool(item.get("floor", false)))
		check(on_floor.size() >= machines - 1 and on_floor.size() <= machines, "§4 %s: a number before each machine: %d of %d" % [layout.id, on_floor.size(), machines])
		for item: Dictionary in on_floor:
			check(numbers.search(String(item["text"])) != null, "§4 %s: an inventory number: %s" % [layout.id, item["text"]])
			check(layout.is_free(item["at"], Workshops.NUMBER_HEIGHT), "§4 %s: on free floor" % layout.id)
		if stencils.any(func(item: Dictionary) -> bool: return String(item.get("text", "")).begins_with("ЦЕХ")):
			named += 1
	check(named >= 3, "§4 the shops named on their far walls: %d" % named)
	return true


## Task 27, §4: the halls' columns (§5) with their cable bundles; the lathe
## hall's loudspeaker on a column.
func test_the_halls_columns_carry_their_cables() -> bool:
	var columns := 0
	for form in Workshops.FACTORY_FORMS:
		var layout := _layout(form)
		var bundles := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "column_cables")
		var here := 0
		for index in layout.obstacles.size():
			if layout.obstacle_kind(index) != RoomTemplates.PILLAR:
				continue
			here += 1
			var face := Vector2(layout.obstacles[index].get_center().x, layout.obstacles[index].end.y)
			check(bundles.any(func(item: Dictionary) -> bool: return (item["at"] as Vector2).distance_to(face) < 0.01), "§4 %s: the cables up its column at %s" % [layout.id, face])
		columns += here
		check(Columns.check(layout).is_empty(), "§5 %s: its columns by the rule: %s" % [layout.id, Columns.check(layout)])
	check(columns >= 14, "control: the halls' columns: %d" % columns)
	var lathe := _layout(&"lathe_hall")
	var speaker := lathe.decor.filter(func(item: Dictionary) -> bool: return item.get("kit", "") == "loudspeaker")
	check(speaker.size() == 1, "control: the lathe hall's loudspeaker")
	if speaker.size() == 1:
		var at: Vector2 = speaker[0]["at"]
		var on := false
		for index in lathe.obstacles.size():
			if lathe.obstacle_kind(index) == RoomTemplates.PILLAR and lathe.obstacles[index].grow(0.05).has_point(at):
				on = true
		check(on, "§4 the loudspeaker on a column: %s" % at)
	return true


func test_the_walls_lower_band_is_the_factory_s_paint() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = _layout(&"lathe_hall")
	add_node(arena)
	RoomLook.enabled = before
	await physics_frames(1)
	var band := arena.find_child("Wainscot", true, false)
	check(band != null and band.get_child_count() > 0, "control: the lower band")
	if band != null and band.get_child_count() > 0:
		var piece := band.get_child(0) as MeshInstance3D
		var paint := (piece.mesh as BoxMesh).material as StandardMaterial3D if piece.mesh is BoxMesh else piece.material_override as StandardMaterial3D
		# (Task 30.13: a classic hall's lower band the dark stone dado, ClassicHall.)
		var wanted := ClassicHall.dado().albedo_texture if ClassicHall.on(arena.layout) else T2Materials.factory_paint().albedo_texture
		check(paint != null and paint.albedo_texture == wanted, "§4 the factory's chipped paint (30.13: a classic hall's stone dado)")
	var stencils := arena.find_children("Stencil*", "MeshInstance3D", true, false)
	check(stencils.size() >= 2, "§4 the stencils drawn: %d" % stencils.size())
	return true


func test_the_workshops_light_cold_amber_of_the_melt_and_screens() -> bool:
	for form in Workshops.FACTORY_FORMS:
		var layout := _layout(form)
		for item: Dictionary in layout.decor:
			match String(item.get("kind", "")):
				"lamp":
					check(item.get("color") == Workshops.LAMP_COLOR and bool(item.get("shade", false)), "§4 %s: a pendant lamp, cold white: %s" % [layout.id, item])
				"kit":
					check(bool(item.get("dark", false)), "§4 %s: %s's light off" % [layout.id, item.get("kit")])
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for form: StringName in [&"lathe_hall", &"foundry", &"sewing_hall"]:
		var before := RoomLook.enabled
		RoomLook.enabled = true
		var arena := Arena.new()
		arena.layout = _layout(form)
		add_node(arena)
		RoomLook.enabled = before
		await physics_frames(1)
		var shades := arena.find_children("Shade", "Node3D", true, false)
		check(not shades.is_empty(), "§4 %s: the lamps' shades" % form)
		# §8як.11 (the lead, task 28): a shade marks the stencil as a column - an
		# enemy under it shows through.
		for shade in shades:
			for mesh in shade.find_children("*", "MeshInstance3D", true, false):
				check((mesh as MeshInstance3D).material_overlay == SeeThrough.column_mask(), "§8як.11 %s: the shade's %s marked" % [form, mesh.name])
		var warm := 0
		for node in arena.find_children("*", "Light3D", true, false):
			var light := node as Light3D
			var c := light.light_color
			if c.s < 0.25 or (c.h > 0.17 and c.h < 0.9):
				continue
			var local := arena.to_local(light.global_position)
			if not arena.layout.bounds().has_point(Vector2(local.x, local.z)):
				continue
			warm += 1
			var allowed := false
			var up: Node = light
			while up != null and up != arena:
				if up is MachinePress or up is EnvTarget or WARM_OF.any(func(name: String) -> bool: return String(up.name).begins_with(name)):
					allowed = true
				up = up.get_parent()
			check(allowed, "§4 %s: a warm light only of the melt or a screen: %s" % [form, arena.get_path_to(light)])
		if form == &"lathe_hall":
			var screens := arena.find_children("Screen*", "", true, false).filter(func(n: Node) -> bool: return n is KitItem and (n as KitItem).screen)
			check(not screens.is_empty(), "§4 control: the lathes' screens")
			for item: Node in screens:
				var meshes := item.find_children("*", "MeshInstance3D", true, false)
				check(not meshes.is_empty() and (meshes[0] as MeshInstance3D).mesh.surface_get_material(0) == T2Materials.screen(), "§4 a screen's light in its own map")
		arena.queue_free()
		await physics_frames(1)
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	add_node(press)
	await physics_frames(1)
	var band := press.get_node_or_null(^"Band")
	check(band != null and band.get_child_count() == 4 and band.is_in_group(ShaftLook.MARKINGS_GROUP), "§4 the press's plate in a yellow-black band")
	if band != null and band.get_child_count() > 0:
		check(((band.get_child(0) as MeshInstance3D).mesh as BoxMesh).material == T2Materials.stripe(), "of the workshops' stripe")
	return true


## The lead after slice 3 (the references): the workshops' wet floor - a
## puddle catching each lamp's cold under it; their far walls' tall windows,
## clear of the doors; cables on the floor from the columns' bundles to the
## machines; the yellow-black hatched zones at the lines' ends and the
## cupola's front, on free floor.
func test_the_workshops_wet_floor_windows_cables_and_zones() -> bool:
	var cabled := 0
	var zoned := 0
	var raised := 0
	for form in Workshops.FACTORY_FORMS:
		var layout := _layout(form)
		var lamps := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "lamp")
		var wet := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "wet" and not bool(item.get("oil", false)))
		check(lamps.is_empty() or not wet.is_empty(), "§4 %s: puddles under its lamps: %d" % [layout.id, wet.size()])
		for puddle: Dictionary in wet:
			check(puddle.get("glow") == Workshops.LAMP_COLOR, "§4 %s: a puddle catching the lamps' cold" % layout.id)
			check(lamps.any(func(lamp: Dictionary) -> bool: return (lamp["at"] as Vector2).distance_to(puddle["at"]) <= Workshops.WET_OFF + 0.01), "§4 %s: under a lamp" % layout.id)
			check(layout.is_free(puddle["at"], float(puddle["size"]) * Workshops.WET_FREE), "§4 %s: on free floor" % layout.id)
		var windows := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "windows" and bool(item.get("tall", false)))
		# Task 31.9c (the lead): the double far wall's upper row counted with the low
		# windows; a 3 m far wall with doors along it (the small shop) may have none.
		var count := windows.size() + ClassicHall.upper_windows(layout).size()
		if ClassicHall.raised(layout):
			raised += 1
			check(count >= 2, "§4 %s: tall windows on its far wall: %d" % [layout.id, count])
		for window: Dictionary in windows:
			var x := (float(window["from"]) + float(window["to"])) * 0.5
			for door in layout.doors:
				if door.y < -layout.size.y * 0.5 + 1.0:
					# Task 31.9c: off the door's steel frame by a pier (test_window_doors31 measures the drawn ones).
					check(absf(door.x - x) >= Door.WIDTH * 0.5 + DoorLook.SHOP_FRAME + Workshops.FAR_WINDOWS.WINDOW_PIER + Workshops.FAR_WINDOWS.window_half(layout) - 0.01, "§4 %s: a window clear of the door: %.1f" % [layout.id, x])
		for cable: Dictionary in layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "floor_cable"):
			cabled += 1
			var points: PackedVector2Array = cable["points"]
			var from := points[0]
			check(layout.obstacles.any(func(rect: Rect2) -> bool: return rect.grow(0.2).has_point(from)), "§4 %s: a cable from a column" % layout.id)
		for zone: Dictionary in layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "hatch_zone"):
			zoned += 1
			check(layout.is_free((zone["rect"] as Rect2).get_center(), 0.02), "§4 %s: a hatched zone on free floor" % layout.id)
	check(raised >= 4, "control: the double far walls counted: %d" % raised)
	check(cabled >= 4, "§4 cables on the floor: %d" % cabled)
	check(zoned >= 2, "§4 hatched zones: %d" % zoned)
	return true


## Task 27, §4 (tier2.md «Во всех комнатах яруса»): the Housekeeper in every
## workshop - its plan's LED board over the north door, its loudspeaker on a
## column, its eye on a column (on the walls where a room has none: the checkpoint).
func test_the_housekeeper_in_every_workshop() -> bool:
	var rooms: Array[RoomLayout] = []
	for form in Workshops.FACTORY_FORMS:
		rooms.append(_layout(form))
	rooms.append(RoomTemplates.make(Stairway.ID))
	for layout in rooms:
		var columns: Array[Rect2] = []
		for index in layout.obstacles.size():
			if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
				columns.append(layout.obstacles[index])
		check(Array(layout.doors).any(func(door: Vector2) -> bool: return layout.inward_normal(door).is_equal_approx(Vector2(0.0, 1.0))), "§4 %s: a north door - the plan's board over it" % layout.id)
		# Task 28 (No. 53): the workshops' eye the house's camera - on a column, or
		# on the crane's bridge where the hall has one; the checkpoint's as before.
		var crane := layout.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "crane_bridge")
		var eye := "upravdom_eye" if layout.id == Stairway.ID else Workshops.HOUSE_CAMERA
		for kit: String in ["loudspeaker", eye]:
			var found := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "kit" and item.get("kit") == kit)
			if kit == Workshops.HOUSE_CAMERA and crane:
				check(found.is_empty(), "§4 %s: its camera on the crane's bridge, none on a column" % layout.id)
				continue
			check(not found.is_empty(), "§4 %s: its %s" % [layout.id, kit])
			if columns.is_empty():
				continue
			for item: Dictionary in found:
				var at: Vector2 = item["at"]
				check(columns.any(func(column: Rect2) -> bool: return column.grow(0.05).has_point(at)), "§4 %s: its %s on a column: %s" % [layout.id, kit, at])
	return true


## The critic after a09953c: the foundry's pit - the melt's glow from its middle
## to its edge in its emission, its sparks, the ladle on chains of primitives.
func test_the_foundry_pit_glows_sparks_and_its_ladle_hangs_on_chains() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = _layout(&"foundry")
	add_node(arena)
	RoomLook.enabled = before
	await physics_frames(1)
	var molten: MeshInstance3D = null
	for node in arena.find_children("Molten", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh is PlaneMesh:
			molten = node
	check(molten != null, "control: the melt")
	if molten != null:
		var hot := (molten.mesh as PlaneMesh).material as StandardMaterial3D
		check(hot != null and hot.emission_enabled and hot.emission_texture != null, "§4 the melt's glow in a map of its own")
		if hot != null and hot.emission_texture != null:
			var glow := hot.emission_texture.get_image()
			var middle := glow.get_pixel(glow.get_width() / 2, glow.get_height() / 2).r
			var edge := glow.get_pixel(1, glow.get_height() / 2).r
			check(middle > edge + 0.3, "§4 from the middle (%.2f) to the edge (%.2f)" % [middle, edge])
	check(arena.find_child("Sparks", true, false) is GPUParticles3D, "§4 the melt's sparks")
	# Task 28 (batch A, No. 17): the ladle on its model when its file is there.
	var on_model := ObstacleLook.scene_of(PlaceLook.LADLE_MODEL) != null
	check(on_model or (arena.find_child("LadleBody", true, false) != null and arena.find_child("LadleRim", true, false) != null), "§4 the ladle of primitives (or on its model)")
	var links := arena.find_children("Link*", "MeshInstance3D", true, false).size()
	check(links >= 30, "§4 its chains of links: %d" % links)
	return true


## The critic after a09953c with the lead: the lathe hall's columns in rows against
## its side walls' mass (each against a lathe), its middle free; the grey
## stand-ins of the lathes in rows along the yellow walkways either side of the
## line, a full way off it. The checkpoint: the guard's booth, a bench, lockers
## on two walls.
func test_the_lathe_hall_rows_and_the_checkpoint_s_things() -> bool:
	for mirrored: bool in [false, true]:
		var hall := RoomTemplates.make(&"t2_lathe_hall", mirrored)
		var lathes: Array[Rect2] = []
		var line: Array[Rect2] = []
		var stubs: Array[Rect2] = []
		var columns: Array[Rect2] = []
		for index in hall.obstacles.size():
			match String(hall.obstacle_kind(index)):
				"kit:cnc_lathe":
					lathes.append(hall.obstacles[index])
				"kit:assembly_line":
					line.append(hall.obstacles[index])
				"kit:machine_stub":
					stubs.append(hall.obstacles[index])
				"pillar":
					columns.append(hall.obstacles[index])
		check_eq(columns.size(), 4, "§4 the lathe hall's columns: 2 x 2")
		for column in columns:
			check(lathes.any(func(lathe: Rect2) -> bool: return Assemblies.apart(column, lathe) < 0.01), "§4 against a lathe at a side wall: %s" % column)
			check(absf(column.get_center().x) > hall.size.x * 0.5 - 3.0, "§4 by a side wall, the middle free: %s" % column)
		check_eq(stubs.size(), 8, "§4 the stand-ins: two rows")
		for stub in stubs:
			for piece in line:
				var gap := Assemblies.apart(stub, piece)
				check(gap >= Assemblies.WAY - 0.01, "§4 a full way off the line: %.2f" % gap)
		check(Columns.check(hall).is_empty(), "§5 by the rule: %s" % Columns.check(hall))
	var checkpoint := RoomTemplates.make(Stairway.ID)
	var kinds := checkpoint.obstacle_kinds.map(func(kind: StringName) -> String: return String(kind))
	check(kinds.has("kit:guard_booth"), "§4 the checkpoint's guard booth")
	check(kinds.has("kit:locker_bench"), "§4 its bench")
	check(kinds.count("kit:lockers") >= 2, "§4 lockers on two walls")
	return true
