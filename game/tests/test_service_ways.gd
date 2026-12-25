## The ways behind the walls of tiers 3 and 4 (rooms/service_ways.gd; docs/levels/tier3.md §3.12, tier4.md §1.11-1.13):
## tier 2's forms as tier 2 lays them - the same blocks, ways in, hazards - holding the tier's own things, none of the
## workshops'; tier 2's own rooms keep theirs. The post's tubes run off the floor; the hole's edge is the tier's lit
## one; its ways in and out are its doors.
extends TestCase

const SERVICE_WAYS := preload("res://rooms/service_ways.gd")
const RIM := preload("res://art/service_rim.gd")
const FORMS: Array[StringName] = [&"cable_tunnel", &"vent_box", &"tech_floor"]
const SEEDS := 12
## Each tier's dress of its path and what begins its kits' names.
const OWN: Dictionary[int, Array] = {3: [TierDef.POSTAL_DRESS, "post_"], 4: [TierDef.BACKSTAGE_DRESS, "backstage_"]}


static func _place(tier: int, form: StringName, mirrored: bool, room_seed: int) -> RoomLayout:
	return RoomTemplates.make(StringName("t%d_%s" % [tier, form]), mirrored, AssemblyPicks.new(), hash([room_seed, form]), room_seed % 2 == 1)


static func _kits(layout: RoomLayout) -> Array[String]:
	var out: Array[String] = []
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index))
		if kind.begins_with(PropScale.KIT_PREFIX):
			out.append(kind.trim_prefix(PropScale.KIT_PREFIX))
	return out


func test_the_path_s_pool_is_the_tier_s_own() -> bool:
	for tier: int in OWN:
		var pool: Array = Tiers.def(tier).pools[Tiers.VENT]
		check_eq(pool.size(), FORMS.size(), "tier %d: three places" % tier)
		for id: StringName in pool:
			check(FORMS.has(PlaceKit.form_of(id)) and String(id).begins_with(Tiers.def(tier).prefix), "tier 2's form, the tier's place: %s" % id)
			check_eq(RoomTemplates.make(id).dress, OWN[tier][0], "%s wears the path's dress" % id)
			check_eq(RoomTemplates.make(id, true).dress, OWN[tier][0], "%s mirrored too" % id)
	return true


func test_they_fight_as_tier_2_s() -> bool:
	for tier: int in OWN:
		for form in FORMS:
			for room_seed in SEEDS:
				for mirrored: bool in [false, true]:
					var theirs := _place(2, form, mirrored, room_seed)
					var ours := _place(tier, form, mirrored, room_seed)
					var what := "tier %d %s%s, seed %d: " % [tier, form, " mirrored" if mirrored else "", room_seed]
					check_eq(ours.obstacles, theirs.obstacles, what + "the blocks")
					check_eq(ours.obstacle_breaks, theirs.obstacle_breaks, what + "what breaks them")
					check_eq([ours.entry_points, ours.entry_kinds], [theirs.entry_points, theirs.entry_kinds], what + "the ways in")
					check_eq([ours.panels, ours.pipes, ours.barrels, ours.drops, ours.shaft], [theirs.panels, theirs.pipes, theirs.barrels, theirs.drops, theirs.shaft], what + "the hazards")
	return true


func test_they_hold_their_own_things_alone() -> bool:
	for tier: int in OWN:
		for form in FORMS:
			for room_seed in SEEDS:
				var layout := _place(tier, form, room_seed % 3 == 0, room_seed)
				var kits := _kits(layout)
				check(kits.size() >= 3, "control: %s, seed %d holds kits: %s" % [layout.id, room_seed, kits])
				var prefix: String = OWN[tier][1]
				check(kits.all(func(kit: String) -> bool: return kit.begins_with(prefix)), "%s, seed %d: its own alone: %s" % [layout.id, room_seed, kits])
				var marks := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind", "") == "aisle_line")
				check(marks.is_empty() and layout.decals.is_empty(), "%s: no yellow line, no puddle" % layout.id)
	for form in FORMS:
		var kits := _kits(_place(2, form, false, 1))
		check(not kits.any(func(kit: String) -> bool: return kit.begins_with("post_") or kit.begins_with("backstage_")), "tier 2 keeps the workshops': %s" % [kits])
	return true


## A kit's stand-in is as big, by a wall or in the middle, and breaks as the one it stands for.
func test_each_kit_matches_the_one_it_stands_for() -> bool:
	for dress: String in SERVICE_WAYS.SETS:
		var kits: Dictionary = SERVICE_WAYS.SETS[dress]["kits"]
		for theirs: String in kits:
			var ours: String = kits[theirs]
			var a := Kit.scene_of(theirs).instantiate() as Kit
			var b := Kit.scene_of(ours).instantiate() as Kit
			check((a.block * PropScale.of_kit(theirs)).distance_to(b.block * PropScale.of_kit(ours)) < 0.03, "%s as big as %s" % [ours, theirs])
			check_eq([b.at_wall, b.break_class], [a.at_wall, a.break_class], "%s stands and breaks as %s" % [ours, theirs])
			a.free()
			b.free()
	return true


func _arena(id: StringName) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, false, AssemblyPicks.new(), 11)
	return add_node(arena) as Arena


func test_the_place_is_drawn_as_the_tier_s() -> bool:
	for tier: int in OWN:
		for form in FORMS:
			var id := StringName("t%d_%s" % [tier, form])
			var arena := _arena(id)
			await physics_frames(2)
			var dress := TierDress.of(arena.layout)
			check_eq(dress.lift_look().get_script(), RIM, "%s: the hole's edge lit in the tier's light" % id)
			check_eq(arena.find_children("*Mattress*", "", true, false).size(), 0, "%s: nobody sleeps there" % id)
			for way in EntryPoint.all_of(arena):
				check(way.get_node_or_null("Leaf") != null, "%s: a way in of its own at %s" % [id, way.position])
			var bulbs := arena.find_children("CentreBulb*", "", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
			check(bulbs.is_empty(), "%s: no bare bulb over the floor" % id)
			arena.queue_free()
			await physics_frames(1)
	return true


## Nothing of the dresses' with no body stands in the way: over the fight's floor it is flat or over the heads.
func test_things_of_no_body_lie_flat_or_by_the_walls() -> bool:
	for id: StringName in [&"t3_cable_tunnel", &"t3_vent_box", &"t3_tech_floor", &"t4_cable_tunnel", &"t4_vent_box", &"t4_tech_floor"]:
		var arena := _arena(id)
		await physics_frames(2)
		var half := arena.layout.size * 0.5
		var root := arena.find_child("Post" if String(id).begins_with("t3_") else "Backstage", true, false)
		check(root != null, "%s: furnished" % id)
		var bad := 0
		for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			for surface in node.mesh.get_surface_count():
				for at: Vector3 in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					var inside := absf(at.x) < half.x - 0.45 and at.z > -half.y + 0.45 and at.z < half.y
					bad += 1 if inside and at.y > 0.05 else 0
		check_eq(bad, 0, "%s: no point of them over the floor" % id)
		arena.queue_free()
		await physics_frames(1)
	return true
