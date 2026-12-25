## The ways behind the walls of the tiers over the workshops - tier 3's «Пневмопочта» (docs/levels/tier3.md §3.12), tier
## 4's «Изнанка» (docs/levels/tier4.md §1.11-1.13): tier 2's forms laid as tier 2 lays them (Workshops), the same
## blocks, ways, hazards and assemblies' places; then each workshop kit gives its block to the tier's own. How it is
## drawn - the dress (TierDef.path_dress: art/postal_look.gd, art/backstage_look.gd). No class_name: preload it.
extends RefCounted

## By dress: "kits" - workshop kit -> the kit in its block (as wide and as deep, back to the same wall); "lamp" - the
## lamps' light (PlaceLook.LAMP_COLORS); "tint" - the floor's shade; "models" - the loose things swapped ([model,
## height]; one not in it goes).
const SETS: Dictionary[String, Dictionary] = {
	TierDef.POSTAL_DRESS: {
		"kits": {
			"boiler_valves": "post_rack", "boiler_unit": "post_office", "boiler_room": "post_exchange",
			"charge_post": "post_cart", "charge_bay": "post_lockers",
			"scrap_pile": "post_dock", "scrap_bay": "post_sorter", "scrap_yard": "post_station",
			"store_crates": "post_parcels", "junk": "post_tray", "dive_seat": "post_operator",
		},
		"lamp": "office", "tint": Color(0.88, 0.85, 0.78),
		"models": {},
	},
	TierDef.BACKSTAGE_DRESS: {
		"kits": {
			"boiler_valves": "backstage_weights", "boiler_unit": "backstage_desk", "boiler_room": "backstage_power",
			"charge_post": "backstage_cases", "charge_bay": "backstage_console",
			"scrap_pile": "backstage_projector", "scrap_bay": "backstage_winch", "scrap_yard": "backstage_deck",
			"store_crates": "backstage_flats", "junk": "backstage_rail", "dive_seat": "backstage_watch",
		},
		"lamp": "office", "tint": Color(0.9, 0.85, 0.78),
		"models": {"bucket": ["stool", 0.46]},
	},
}
## The workshops' things of the walls: the tiers' own hang there instead (TierDress.furnish).
const WALL_DROPS: Array[String] = ["wall_cables", "wall_pipes", "electrical"]
## The runs in the floor (TierDress.furnish: the post's channels, the scenery's rails) of a form with no aisles of its
## own, as they lie unmirrored; clear of the fight's blocks (they are cut there).
const RUNS: Dictionary[StringName, Array] = {
	&"vent_box": [[Vector2(-2.9, -9.0), Vector2(-2.9, 9.0)], [Vector2(-12.6, 1.1), Vector2(12.6, 1.1)]],
	&"tech_floor": [[Vector2(-13.4, -2.5), Vector2(13.4, -2.5)], [Vector2(3.6, -8.4), Vector2(3.6, 8.4)]],
}


## Sets `layout` (form `form` laid, its id the tier's place: RoomTemplates.make) - as a dresser of RoomTemplates.
static func dress(layout: RoomLayout, form: StringName, picks: AssemblyPicks, room_seed: int, spread: bool, fight: bool) -> void:
	Workshops.dress(layout, form, picks, room_seed, spread, fight)
	var own: Dictionary = SETS[layout.dress]
	var kits: Dictionary = own["kits"]
	_refit(layout, kits)
	_restyle(layout, own)
	_lay_runs(layout, form)
	layout.floor_tint = own["tint"]
	layout.mounts = RoomMounts.of(layout)


## Each workshop kit's block to the tier's kit: the rect, the yaw, the ways and what breaks it as they were (each pair is
## as big, by a wall or not, and breaks alike: test_service_ways).
static func _refit(layout: RoomLayout, kits: Dictionary) -> void:
	for index in layout.obstacles.size():
		var name := String(layout.obstacle_kind(index)).trim_prefix(PropScale.KIT_PREFIX)
		if not kits.has(name):
			continue
		var own: String = kits[name]
		layout.obstacle_kinds[index] = StringName(PropScale.KIT_PREFIX + own)
		if index < layout.obstacle_scales.size():
			layout.obstacle_scales[index] = PropScale.of_kit(own)
		for row: Dictionary in layout.assemblies:
			if row["obstacle"] == index:
				row["name"] = StringName(own)


## The decor and the floor's marks: the workshops' go (the floors here are swept: no puddle, no rubble), the lamps in the tier's light, the aisles' yellow lines the
## floor's runs.
static func _restyle(layout: RoomLayout, own: Dictionary) -> void:
	var models: Dictionary = own["models"]
	var decor: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		var made := item.duplicate()
		var kit: String = item.get("kit", "")
		match item.get("kind", ""):
			"kit":
				if WALL_DROPS.has(kit):
					continue
			"model":
				if not models.has(item["model"]):
					continue
				made["model"] = models[item["model"]][0]
				made["height"] = models[item["model"]][1]
			"lamp":
				made["color"] = own["lamp"]
			"aisle_line":
				made = {"kind": "floor_run", "from": item["from"], "to": item["to"]}
			"wainscot":
				continue
		decor.append(made)
	layout.decor = decor
	layout.decals = []


static func _lay_runs(layout: RoomLayout, form: StringName) -> void:
	var flip := Vector2(-1.0, 1.0) if String(layout.id).ends_with(AssemblyPicks.MIRRORED) else Vector2.ONE
	for run: Array in RUNS.get(form, []):
		layout.decor.append({"kind": "floor_run", "from": (run[0] as Vector2) * flip, "to": (run[1] as Vector2) * flip})
