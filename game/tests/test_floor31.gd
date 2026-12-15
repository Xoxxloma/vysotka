## Task 31.9b (rules §8ял.9, the last point; the author «больше порядка, меньше
## разрушений»): tier 2's floor in order - no tier 1's dirt and rubble (one or
## two oil stains by the machines; the puddles under the lamps kept - the lead
## on the author's lathe hall: its air, not dirt), containers in the rubble's place, the L
## corridor's collapse a stack of crates of its size and body, the holes clean
## openings (the lift's steel edge), the kits' spills the machines' shavings;
## the ventilation and tier 1 as they were.
extends TestCase

const WORKSHOP_FLOOR := preload("res://rooms/workshop_floor.gd")
const CAPITAL_PIT_SHADER := "res://art/capital_pit.gdshader"
const MESS_TEXTURES: Array[String] = ["debris_decal", "puddle_decal", "newspapers_decal", "folders_decal"]


func _tier2_rooms() -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for path: StringName in TierPlan.PATHS:
		for template in TierPlan.pool(path, 2):
			for mirrored: bool in [false, true]:
				var layout := RoomTemplates.make(template, mirrored, AssemblyPicks.new(), hash([template, mirrored]))
				Workshops.lay(layout, 1, hash([template, &"machines"]))
				out.append(layout)
	out.append(RoomTemplates.make(StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST))))
	return out


func _arena(layout: RoomLayout) -> Arena:
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func test_the_plans_floor_in_order() -> bool:
	var tidy := 0
	var vents := 0
	var swapped := 0
	for layout in _tier2_rooms():
		if not WORKSHOP_FLOOR.on(layout):
			vents += 1
			continue
		tidy += 1
		for decal in layout.decals:
			check(not WORKSHOP_FLOOR.DROP_DECALS.has(String(decal.get("kind", ""))), "§8ял.9 %s: no %s on the floor" % [layout.id, decal.get("kind", "")])
		var oil := 0
		for item: Dictionary in layout.decor:
			var kind := String(item.get("kind", ""))
			if kind == "wet" and bool(item.get("oil", false)):
				oil += 1
			elif kind == "wet":
				check(item.get("glow") == Workshops.LAMP_COLOR, "§8ял.9 %s: a wet patch only a lamp's puddle (kept)" % layout.id)
			check(not (kind == "model" and WORKSHOP_FLOOR.MODEL_SWAPS.has(String(item.get("model", "")))), "%s: no rubble model" % layout.id)
			check(not (kind == "kit" and WORKSHOP_FLOOR.KIT_SWAPS.has(String(item.get("kit", "")))), "%s: no debris kit" % layout.id)
		check(oil <= WORKSHOP_FLOOR.OIL_MOST, "§8ял.9 %s: one or two oil stains at most (%d)" % [layout.id, oil])
		for index in layout.obstacles.size():
			check(layout.obstacle_kind(index) != &"kit:collapse", "%s: no heap of collapse" % layout.id)
			if layout.obstacle_kind(index) == &"kit:crate_stack":
				swapped += 1
	check(tidy >= 16 and vents >= 4, "control: rooms in order %d, the ventilation's %d" % [tidy, vents])
	check(swapped >= 2, "control: the L corridor's collapse a stack of crates, plain and mirrored (%d)" % swapped)
	return true


func test_the_stack_is_the_collapse_s_size_and_body() -> bool:
	check_eq(Kit.block_of("crate_stack"), Kit.block_of("collapse"), "§8ял.9 the same block")
	check_eq(Kit.break_class_of("crate_stack"), Kit.break_class_of("collapse"), "the same break class (its body as it was)")
	check_eq(PropScale.of_kit("crate_stack"), PropScale.of_kit("collapse"), "the same scale")
	var plain := RoomTemplates.make(&"corridor_l")
	var tier2 := RoomTemplates.make(&"t2_corridor_l", false, AssemblyPicks.new(), 1)
	var at := -1
	for index in plain.obstacles.size():
		if plain.obstacle_kind(index) == &"kit:collapse":
			at = index
	check(at >= 0, "control: tier 1's corridor has its collapse")
	var found := false
	for index in tier2.obstacles.size():
		if tier2.obstacle_kind(index) == &"kit:crate_stack" and tier2.obstacles[index] == plain.obstacles[at]:
			found = true
	check(found, "§8ял.9 tier 2's L corridor: the stack in the collapse's rect")
	return true


## Tier 2's drops clean openings - the lift's steel edge, a well below, no broken
## rim, no black void - the gallery's edge too (31.9c, rules §8ял.9: a service
## trench, no city); tier 1's gallery: its fallen edge a broken rim over the well
## of the floor below with a makeshift fence, its pits as they were; no city's
## lights on either.
func test_the_holes_are_clean_openings() -> bool:
	var edges := 0
	var galleries := 0
	for layout in _tier2_rooms():
		if layout.drops.is_empty():
			continue
		var arena := _arena(layout)
		await physics_frames(1)
		var geometry := arena.get_node(^"Geometry")
		var rims := geometry.find_children("Rim", "Node3D", true, false).size()
		var pits := geometry.find_children("PitEdge*", "Node3D", false, false).size()
		# «Капремонт»'s wells (its shader; the shaft's own Well is no hole's).
		var wells := geometry.find_children("Well", "MeshInstance3D", true, false).filter(func(node: Node) -> bool:
			var material := (node as MeshInstance3D).material_override as ShaderMaterial
			return material != null and material.shader != null and material.shader.resource_path == CAPITAL_PIT_SHADER).size()
		var voids := geometry.find_children("Void", "Node3D", true, false).size()
		if WORKSHOP_FLOOR.on(layout):
			check_eq(rims, 0, "§8ял.9 %s: no broken rim round its drops" % layout.id)
			check_eq(pits, layout.drops.size(), "%s: each drop a clean opening's steel edge" % layout.id)
			check_eq(wells, layout.drops.size(), "%s: a well under each drop" % layout.id)
			check_eq(voids, 0, "%s: no black void" % layout.id)
			check(arena.find_children("CollapseFence*", "Node3D", true, false).is_empty(), "31.9c %s: no makeshift fence on tier 2" % layout.id)
			check(arena.find_children("CityLight*", "Node", true, false).is_empty() and arena.find_children("CityHaze", "Node", true, false).is_empty(), "31.9c %s: no city's lights" % layout.id)
			edges += pits
			if String(layout.id).contains("gallery"):
				galleries += 1
		arena.queue_free()
		await physics_frames(1)
	check(edges >= 2, "control: drops of tier 2 edged: %d" % edges)
	check(galleries >= 2, "control: tier 2's gallery, plain and mirrored: %d" % galleries)
	# Tier 1's gallery, plain and mirrored: its fallen edge over the floor below.
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(&"gallery_v2", mirrored)
		var gallery := _arena(layout)
		await physics_frames(1)
		var geometry := gallery.get_node(^"Geometry")
		var label := "tier 1 gallery%s" % (" mirrored" if mirrored else "")
		check(geometry.find_children("Rim", "Node3D", true, false).size() >= layout.drops.size(), "%s: its broken rims kept" % label)
		check(geometry.find_children("PitEdge*", "Node3D", false, false).is_empty(), "%s: no steel edge" % label)
		var wells := geometry.find_children("Well", "MeshInstance3D", true, false).filter(func(node: Node) -> bool:
			var material := (node as MeshInstance3D).material_override as ShaderMaterial
			return material != null and material.shader != null and material.shader.resource_path == CAPITAL_PIT_SHADER).size()
		check_eq(wells, 1, "31.9c %s: the floor below under its fallen edge" % label)
		check_eq(geometry.find_children("Void", "Node3D", true, false).size(), layout.drops.size() - 1, "31.9c %s: no black void there, its pits as they were" % label)
		check(not gallery.find_children("CollapseFence*", "Node3D", true, false).is_empty(), "31.9c %s: its makeshift fence of boards and a tape" % label)
		check(gallery.find_children("CityLight*", "Node", true, false).is_empty() and gallery.find_children("CityHaze", "Node", true, false).is_empty(), "31.9c %s: no city's lights" % label)
		gallery.queue_free()
		await physics_frames(1)
	return true


## The kits' spills and the floor's decals of a built room of tier 2 in order;
## the ventilation's as they were.
func test_no_mess_drawn_on_the_floor() -> bool:
	var checked := 0
	var vent_mess := 0
	for layout in _tier2_rooms():
		var arena := _arena(layout)
		await physics_frames(1)
		var mess := 0
		var shavings := 0
		for node in arena.find_children("*", "Decal", true, false):
			var texture := (node as Decal).texture_albedo
			var path := texture.resource_path if texture != null else ""
			for name in MESS_TEXTURES:
				if path.contains(name):
					mess += 1
			if path.contains("shavings_decal"):
				shavings += 1
		if WORKSHOP_FLOOR.on(layout):
			checked += 1
			check_eq(mess, 0, "§8ял.9 %s: no dirt, rubble, paper or puddle drawn" % layout.id)
		else:
			vent_mess += mess
		arena.queue_free()
		await physics_frames(1)
	check(checked >= 16, "control: rooms in order drawn: %d" % checked)
	check(vent_mess > 0, "control: the ventilation's mess as it was (%d)" % vent_mess)
	check(Kit.spill_swaps.is_empty(), "the spills' swap cleared after each room")
	return true


func test_the_concrete_has_no_damp() -> bool:
	check(DuctSurfaces.concrete(true) != DuctSurfaces.concrete(), "§8ял.9 tier 2's concrete its own")
	var corridor := RoomTemplates.make(&"t2_corridor_t", false, AssemblyPicks.new(), 1)
	if corridor.surface == RoomLayout.SURFACE_CONCRETE:
		check(RoomLook.floor_material(corridor).albedo_texture == RoomLook._tinted(DuctSurfaces.concrete(true), corridor.floor_tint).albedo_texture, "tier 2's corridor on the clean concrete")
	var image := DuctSurfaces.concrete(true).albedo_texture.get_image()
	var darkest := 1.0
	for y in range(3, image.get_height(), 7):
		for x in range(3, image.get_width(), 7):
			darkest = minf(darkest, image.get_pixel(x, y).get_luminance())
	var damp := DuctSurfaces.concrete().albedo_texture.get_image()
	var darkest_damp := 1.0
	for y in range(3, damp.get_height(), 7):
		for x in range(3, damp.get_width(), 7):
			darkest_damp = minf(darkest_damp, damp.get_pixel(x, y).get_luminance())
	check(darkest > darkest_damp + 0.03, "no damp's dark blots: darkest %.3f against %.3f" % [darkest, darkest_damp])
	return true
