## Rules §8д.10-14 (task 13): the neon in assemblies - eight, two variants each -
## hung on the walls' mounts by the room's rules: 3-5 sources (R-62) in 2-3 of
## them, none twice; the agit stand on a north wall, the signs on a north or a
## side one (R-64); the ducts and the technical floor their own light; nothing
## of the house's on the vents' path; a hazard's assembly by each hazard.
extends TestCase

const PLACES: Array[StringName] = [
	&"kitchen_v2", &"corridor_kitchen", &"pillar_hall_v2", &"gallery_v2", &"corridor_t", &"corridor_l",
	&"vent_ducts", &"vent_box", &"tech_floor", &"hall", &"boss_lobby",
]
const SEEDS: Array[int] = [3, 41, 977]


func test_eight_assemblies_two_variants_each() -> bool:
	check_eq(NeonKits.KITS.size(), 8, "§8д.10 eight assemblies")
	for id: StringName in NeonKits.KITS:
		for variant in NeonKits.VARIANTS:
			var holder := Node3D.new()
			add_node(holder)
			var kit := NeonKits.build(id, variant, 7)
			holder.add_child(kit)
			check_eq(String(kit.name), String(id), "named by its id")
			check_eq(int(kit.get_meta(&"sources")), NeonKits.SOURCES[id], "%s: its sources (R-62)" % id)
			var light := kit.get_node_or_null(^"KitLight") as OmniLight3D
			if id == NeonKits.HAZARD:
				check(light == null, "§8д.13 the red one lights no floor")
			else:
				check(light != null and light.omni_range >= light.position.y, "§8д.13 %s lights the wall and the floor before it" % id)
				var cold := id == NeonKits.AGIT or id == NeonKits.HOUSE_SIGN
				if light != null:
					check(light.light_color.is_equal_approx(NeonLook.COLD if cold else NeonLook.AMBER), "§8д.10 %s: %s" % [id, "cold white" if cold else "amber"])
			for glow: Light3D in kit.find_children("*", "Light3D", true, false):
				check(glow.name == "KitLight", "%s: its one light (a sign's own one went: it washed it out)" % id)
	await frames(2)
	return true


func test_the_signs_words_and_letters() -> bool:
	for text: String in NeonKits.UPRAVDOM_TEXTS + ["КУХНЯ", "КРАСНЫЙ\nУГОЛОК", "ПРАЧЕЧНАЯ", "ЭТАЖ 3"]:
		for letter in text.replace("\n", "").replace(" ", ""):
			check(NeonLook.GLYPHS.has(letter), "§8д.11 the tubes have «%s» of «%s»" % [letter, text])
	var one: float = NeonLook.word_mesh("ЗАЩИТОЙ")[1]
	var two: float = NeonLook.word_mesh("ЖИЛЬЦЫ ПОД\nЗАЩИТОЙ")[1]
	check(two < one * 1.7, "two lines: as wide as the wider one, not their sum (%.2f, %.2f)" % [two, one])
	return true


## Every place, plain and mirrored, on every path, a few seeds: by §8д.12.
func test_a_rooms_neon_by_its_rules() -> bool:
	var short: Array[String] = []
	for id in PLACES:
		for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
			for path: StringName in TierPlan.PATHS:
				for seed in SEEDS:
					var layout := RoomTemplates.make(id, mirrored)
					layout.path = path
					var look := Node3D.new()
					add_node(look)
					var placed := NeonKits.dress(layout, look, seed)
					var label := "%s%s on %s, %d" % [id, " mirrored" if mirrored else "", path, seed]
					_check_room(layout, placed, label, short)
					look.queue_free()
	await frames(2)
	check(short.size() <= 3, "§8д.12 3-5 sources (2-3 in the vents) wherever the walls give room: short in %s" % [short])
	return true


func _check_room(layout: RoomLayout, placed: Array[Dictionary], label: String, short: Array[String]) -> void:
	var rule := NeonKits.rule_of(layout)
	var kits := placed.filter(func(row: Dictionary) -> bool: return row["id"] != NeonKits.HAZARD and row["id"] != NeonKits.HOLOGRAM)
	var holograms := placed.filter(func(row: Dictionary) -> bool: return row["id"] == NeonKits.HOLOGRAM)
	check(holograms.size() <= 1, "§8д.17 %s: one hologram at most" % label)
	for row: Dictionary in holograms:
		check(rule == NeonKits.RULE_HOUSE and layout.id != RoomTemplates.TIER_BOSS, "§8д.17 %s: no hologram in the vents, on the technical floor, at the boss's" % label)
		_check_on_its_mount(layout, row, label)
		var node: Node3D = row["node"]
		var stands: Vector2 = row["stands"]
		check(is_zero_approx(node.rotation.y), "R-70 %s: the hologram faces the camera" % label)
		check(stands.y <= layout.size.y * 0.5 - layout.size.y / 3.0, "R-70 %s: out of the room's south third (%.1f)" % [label, stands.y])
		check(Hologram.floor_free(layout, Hologram.slogan_floor(stands, float(row["shift"])), PlaceLook.floor_holes(layout), PlaceLook.doorways(layout)), "R-70 %s: its slogan's floor free" % label)
		check(absf(float(row["shift"])) <= Hologram.SLOGAN_SHIFT_MAX, "R-70 %s: its slogan at most 1 m aside" % label)
	var ids: Array[StringName] = []
	for row: Dictionary in kits:
		check(not ids.has(row["id"]), "§8д.12 %s: %s once" % [label, row["id"]])
		ids.append(row["id"])
		check(NeonKits.candidates(rule).has(row["id"]) or (rule == NeonKits.RULE_TECH and row["id"] == NeonKits.UPRAVDOM), "§8д.12 %s: %s may hang there" % [label, row["id"]])
		_check_on_its_mount(layout, row, label)
	check(kits.size() <= NeonKits.MAX_KITS, "§8д.12 %s: 2-3 assemblies, not %d" % [label, kits.size()])
	var range_of: Vector2i = NeonKits.SOURCES_RANGE[rule]
	var total := NeonKits.sources_in(placed)
	check(total <= range_of.y, "§8д.12 %s: no more than %d sources: %d" % [label, range_of.y, total])
	if total < range_of.x:
		short.append(label)
	if layout.path == TierPlan.VENT:
		for id: StringName in ids:
			check(not [NeonKits.AGIT, NeonKits.HOUSE_SIGN, NeonKits.UPRAVDOM_SIGN, NeonKits.NOTICE].has(id), "§8д.12 %s: nothing of the house's on the vents' path: %s" % [label, id])
	if layout.taken_tube >= 0:
		var tubes := RoomLook.tube_places(layout)
		check(layout.taken_tube < tubes.size() and bool((tubes[layout.taken_tube] as Dictionary).get("far", false)), "R-69 %s: the tube taken down a north one" % label)
	var hazards := placed.filter(func(row: Dictionary) -> bool: return row["id"] == NeonKits.HAZARD)
	check_eq(hazards.size(), layout.panels.size() + layout.pipes.size() + layout.gas.size(), "§8д.10 %s: one by each board, pipe, gas cylinder" % label)
	for row: Dictionary in hazards:
		if layout.panels.has(row["at"]) or layout.pipes.has(row["at"]):
			check(bool((row["node"] as Node).get_meta(&"stripes")), "§8д.10 %s: at a wall, its stripes" % label)


## Inside a mount of the layout, on its line, facing into the room; the agit
## stand on a north one, the signs on a north or a side one; its text the room's.
func _check_on_its_mount(layout: RoomLayout, row: Dictionary, label: String) -> void:
	var at: Vector2 = row["at"]
	var width := Hologram.WALL_RUN if row["id"] == NeonKits.HOLOGRAM else NeonKits.width_of(row["id"], String(row["text"]))
	var found: Dictionary = {}
	for mount: Dictionary in layout.mounts:
		# R-69: a cold tube's wall only for the one tube taken down in the room.
		var tube := int(mount.get("yields", -1))
		if tube >= 0 and tube != layout.taken_tube:
			continue
		var inward: Vector2 = mount["inward"]
		var along := Vector2(inward.y, -inward.x)
		var off: Vector2 = at - (mount["at"] as Vector2)
		if absf(off.dot(inward)) < 0.01 and absf(off.dot(along)) + width * 0.5 <= float(mount["width"]) * 0.5 + 0.01 and inward.is_equal_approx(row["inward"]):
			# Mounts of one wall overlap: the one with the most floor before it.
			if found.is_empty() or float(mount["depth"]) > float(found["depth"]):
				found = mount
	check(not found.is_empty(), "§8д.12 %s: %s wholly on a mount of its wall" % [label, row["id"]])
	var node: Node3D = row["node"]
	var inward: Vector2 = row["inward"]
	if row["id"] != NeonKits.HOLOGRAM:
		check(absf(angle_difference(node.rotation.y, atan2(inward.x, inward.y))) < 0.001, "%s: %s faces into the room" % [label, row["id"]])
	if found.is_empty():
		return
	var side := StringName(found["side"])
	if row["id"] == NeonKits.HOLOGRAM:
		check([RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(side), "R-70 %s: the hologram at a north or a side wall" % label)
	if row["id"] == NeonKits.AGIT:
		check(side == RoomMounts.NORTH, "R-64 %s: the agit stand on a north wall" % label)
	if row["id"] == NeonKits.HOUSE_SIGN or row["id"] == NeonKits.UPRAVDOM_SIGN:
		check([RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(side), "R-64 %s: a sign north or on a side" % label)
	if row["id"] == NeonKits.HOUSE_SIGN:
		var texts: Array = NeonKits.HOUSE_TEXTS.get(layout.id, [NeonKits.HOUSE_DEFAULT])
		check(texts.has(row["text"]), "§8д.11 %s: «%s» belongs to the room" % [label, row["text"]])


## holo/chance (§8д.17): 0 - none anywhere; 1 - one wherever a house room has
## the place for it (the rest's hall has).
func test_the_hologram_by_its_chance() -> bool:
	for chance: float in [0.0, 1.0]:
		Tuning.add_modifier(&"test_neon_kits", Hologram.CHANCE_KEY, Tuning.Op.SET, chance)
		var with_one: Array[StringName] = []
		for id in PLACES:
			var layout := RoomTemplates.make(id, false)
			layout.path = TierPlan.FLATS
			var look := Node3D.new()
			add_node(look)
			var placed := NeonKits.dress(layout, look, 5)
			if placed.any(func(row: Dictionary) -> bool: return row["id"] == NeonKits.HOLOGRAM):
				with_one.append(id)
			look.queue_free()
		Tuning.remove_modifiers(&"test_neon_kits")
		if chance == 0.0:
			check(with_one.is_empty(), "holo/chance 0: none: %s" % [with_one])
		else:
			for id: StringName in [&"hall", &"corridor_kitchen"]:
				check(with_one.has(id), "R-70 holo/chance 1: %s has one: %s" % [id, with_one])
			check(not with_one.has(&"vent_ducts") and not with_one.has(&"tech_floor") and not with_one.has(&"boss_lobby"), "none in the vents, the technical floor, the boss's: %s" % [with_one])
	await frames(2)
	return true
