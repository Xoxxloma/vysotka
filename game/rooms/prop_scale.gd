## Prop scale (§8г.1): from the camera above props read small, so each grows by `props/scale` times its
## category's knob (furniture, appliances, junk). The frame of the house (NONE) and flat litter keep their
## size; hazards grow with their bodies and reach. A room reads the knobs when it is made.
class_name PropScale
extends RefCounted

## An obstacle of kind "props:<model>[,<model>...]" is those things, side
## by side along its longer side, turned by its yaw; a few turned a little more
## (THINGS_JITTER degrees): a pile, not a row.
const THINGS_PREFIX := "props:"
## An obstacle of kind "kit:<name>" is the kit `name` (Kit, game/rooms/kits).
const KIT_PREFIX := "kit:"

const TUNING: Dictionary[StringName, float] = {
	&"props/scale": 1.3,
	&"props/scale_furniture": 1.0,
	&"props/scale_appliance": 1.0,
	&"props/scale_junk": 1.0,
}
const FURNITURE := &"furniture"
const APPLIANCE := &"appliance"
const JUNK := &"junk"
## Not a prop: it keeps its size.
const NONE := &""
## The category of each kit (game/rooms/kits). A kit not here is NONE.
const KITS: Dictionary[String, StringName] = {
	"barricade": JUNK, "chair_row": FURNITURE, "collapse": JUNK, "crate_stack": JUNK, "construction": JUNK,
	"dining_table": FURNITURE, "dive_seat": FURNITURE, "edge_debris": JUNK,
	"electrical": APPLIANCE, "family_corner": APPLIANCE, "family_corner_tv": APPLIANCE,
	"fled": JUNK, "hangers": FURNITURE, "junk": JUNK, "pit_rebar": NONE,
	"scattered_chairs": FURNITURE, "shards": NONE, "sink": FURNITURE, "stage": NONE,
	"stove_island": APPLIANCE, "threshold": JUNK, "upravdom_eye": APPLIANCE,
	"upravdom_terminal": APPLIANCE, "wall_cables": NONE, "wall_kitchen": FURNITURE,
	"wall_neon": APPLIANCE, "wall_notice": APPLIANCE, "wall_pipes": NONE, "wall_pipes_run": NONE, "wall_shelf_high": FURNITURE, "wall_pipes_top": NONE,
	"wall_portraits": FURNITURE, "wall_stand": FURNITURE,
	# The assemblies (§8д.1): they grow whole, as a kit on the floor.
	"kitchen_pots": APPLIANCE, "kitchen_sink": FURNITURE, "kitchen_stove_row": APPLIANCE,
	"kitchen_dinner": FURNITURE, "kitchen_commons": FURNITURE,
	"flat_bundles": JUNK, "flat_coats": FURNITURE, "flat_barricade": FURNITURE,
	"flat_kids": FURNITURE, "flat_shelter": FURNITURE,
	"hall_chute": JUNK, "hall_mail": FURNITURE, "hall_bench": FURNITURE,
	"hall_repair": JUNK, "hall_landing": JUNK,
	"vent_fan": APPLIANCE, "vent_damper": APPLIANCE, "vent_open_duct": JUNK,
	"vent_lair": JUNK, "vent_guides_camp": FURNITURE,
	"tech_valves": APPLIANCE, "tech_cabinets": APPLIANCE, "tech_generator": APPLIANCE,
	"tech_pump_room": APPLIANCE,
	"junk_crates": JUNK, "junk_tyres": JUNK, "junk_wrecks": JUNK,
	# The basement (§8з): laid tight at its size - it keeps it.
	"basement_bench": NONE, "basement_board": NONE, "basement_cabinet": NONE,
	"basement_clinic": NONE, "basement_desk": NONE, "basement_generator": NONE,
	"basement_seat": NONE, "basement_trolley": NONE,
	# The shelter's everyday corner and its stores (§8к.3).
	"basement_bed": NONE, "basement_heater": NONE, "basement_radio": NONE,
	"basement_stores": NONE,
	# §8к.9: the dense zones - the teacher's archive, files and pile, the crates
	# by the door, the crew's table, the water.
	"basement_archive": NONE, "basement_crates": NONE, "basement_files": NONE,
	"basement_pile": NONE, "basement_table": NONE, "basement_water": NONE,
	# The stairs' flight between the tiers (§8с.2): the house's frame, not a prop.
	"stair_flight": NONE,
	# The roof's kits (§8ф.2): laid to the metre (the gaps, the bot's ways) - they keep their size.
	"roof_core": NONE, "roof_antenna": NONE, "roof_booth": NONE, "roof_vent": NONE,
	"roof_tank": NONE, "roof_hatch": NONE,
	# Rules §8с.4: the workshops' assemblies, grown whole.
	"shop_bench": APPLIANCE, "shop_machine_row": APPLIANCE, "shop_line": APPLIANCE,
	"charge_post": APPLIANCE, "charge_bay": APPLIANCE,
	"scrap_pile": JUNK, "scrap_bay": JUNK, "scrap_yard": JUNK,
	"honor_small": FURNITURE, "honor_board": FURNITURE,
	"boiler_valves": APPLIANCE, "boiler_unit": APPLIANCE, "boiler_room": APPLIANCE,
	"store_crates": JUNK, "store_rack": JUNK, "store_aisle": JUNK,
	# Tier 2's stand-ins (§8яв.7): the halls' ways are measured on them, so none grows.
	"cnc_lathe": NONE, "machine_stub": NONE, "guard_booth": NONE, "locker_bench": NONE, "assembly_line": NONE, "cupola": NONE, "mould_row": NONE,
	"slag_heap": NONE, "oil_barrels": NONE, "ladle_hoist": NONE, "crane_bridge": NONE,
	# Tier 2's props: at their own size too.
	"factory_gates": NONE, "parts_bin": NONE, "pouring_robot": NONE,
	"truss_run": NONE, "loudspeaker": NONE, "sewing_row": NONE, "mannequins": NONE,
	"cloth_rolls": NONE, "overall_rack": NONE, "cutting_table": NONE, "winch": NONE,
	"cable_trunks": NONE, "lift_cage": NONE, "lockers": NONE, "helmet_shelf": NONE,
	"battery_rack": NONE, "turnstiles": NONE, "soda_machine": NONE, "honor_empty": NONE,
	"locker_row": NONE, "soda_corner": NONE,
	"bunk_bed": NONE, "punch_clock": NONE, "sewing_row_fallen": NONE, "shop_stand": NONE, "house_camera": NONE,
	# The things of the real world (§8н.11): the van's parts and what the three left by it, at their size.
	"real_van_door": NONE, "real_van_front": NONE, "real_wheel": NONE, "real_tyre": NONE, "real_seat": NONE,
	"real_drip": NONE, "real_jacket": NONE, "real_notebook": NONE, "real_days": NONE,
	# The scanning gate's posts flush with the turnstiles.
	"steam_press": NONE, "scrap_basket": NONE, "sand_box": NONE, "scan_gate": NONE, "scan_gate_post": NONE,
	# The lathe hall's and the foundry's: laid flush with their neighbours and walls - no gap of a trap.
	"workbench": NONE, "blank_rack": NONE, "parts_pallet": NONE, "hand_cart": NONE, "forklift_broken": NONE,
	"ingot_moulds": NONE, "ingot_pallet": NONE, "furnace_panel": NONE, "foundry_tools": NONE, "brick_stack": NONE,
	"chain_hoist": NONE,
	# The neighbours' own rooms (§8яр.1): laid to the metre, each thing flush with its wall.
	"nb_stoves": NONE, "nb_kitchen_table": NONE, "nb_kitchen_sink": NONE, "nb_laundry": NONE,
	"nb_issue_window": NONE, "nb_stair_rail": NONE, "nb_radio_desk": NONE, "nb_cot": NONE,
	"nb_wardrobe": NONE, "nb_window": NONE, "nb_radiator": NONE, "nb_wall_clock": NONE,
	"nb_storeroom": NONE, "nb_store_shelves": NONE, "nb_store_counter": NONE, "nb_tribune": NONE,
	"nb_chair_row": NONE, "nb_thing": NONE, "nb_window_mast": NONE,
	"nb_twin_desks": NONE, "nb_twin_coats": NONE, "nb_keeper_tea": NONE, "nb_keeper_chair": NONE, "nb_shawl_stool": NONE,
	"nb_wait_row": NONE, "nb_bicycle": NONE, "nb_sleeper_desk": NONE, "nb_slippers": NONE, "nb_parcels": NONE,
	"nb_walk_belt": NONE, "nb_strap": NONE, "nb_spotlight": NONE, "nb_singer_chair": NONE, "nb_scripts": NONE,
	"nb_prompt_glass": NONE, "nb_script_lines": NONE, "nb_piano": NONE, "nb_tuning_forks": NONE, "nb_felt": NONE,
	"nb_barre": NONE, "nb_ballet_chair": NONE, "nb_dive_pair": NONE, "nb_guest_table": NONE,
	# Tier 3's office kits: the narrow ways round them are measured on them, so none grows.
	"office_desk_triple": NONE, "office_cabin": NONE, "office_tribune": NONE, "office_plan": NONE,
	"office_shelf": NONE, "office_shelf_short": NONE,
	"office_window": NONE, "office_bench": NONE, "office_table": NONE, "office_paper": NONE,
	"office_glass": NONE, "office_cabinets": NONE, "office_servers": NONE, "office_boxes": NONE,
	# Tier 3's own models (assets/props/tier3): laid to the metre as well.
	"office_cartridges": NONE, "office_memory": NONE, "bureau_pods": NONE, "bureau_coolant": NONE,
	"bureau_neural": NONE, "bureau_stamp": NONE, "bureau_disposer": NONE, "bureau_kiosk": NONE,
	"bureau_terminal": NONE, "bureau_screens": NONE, "bureau_dock": NONE, "bureau_wreck": NONE,
	# Tier 3's and 4's ways behind the walls (rooms/service_ways.gd): each as big as the workshop kit it stands for.
	"post_rack": NONE, "post_cart": NONE, "post_parcels": NONE, "post_dock": NONE, "post_sorter": NONE,
	"post_lockers": NONE, "post_office": NONE, "post_station": NONE, "post_exchange": NONE, "post_tray": NONE,
	"post_operator": NONE,
	"backstage_weights": NONE, "backstage_cases": NONE, "backstage_flats": NONE, "backstage_projector": NONE,
	"backstage_winch": NONE, "backstage_console": NONE, "backstage_desk": NONE, "backstage_deck": NONE,
	"backstage_power": NONE, "backstage_rail": NONE, "backstage_watch": NONE,
	# Tier 3's postal things one a kit: laid to the metre.
	"bureau_capsules": NONE, "bureau_sorter": NONE, "bureau_cart": NONE, "bureau_locker": NONE,
	# Tier 3's cyberpunk furniture (tools/models/props/bureau_props.py), one thing a kit.
	"bureau_scan_bench": NONE, "bureau_chip_vault": NONE, "bureau_holo_table": NONE, "bureau_plug_chair": NONE,
	"bureau_sedative": NONE, "bureau_tree": NONE, "bureau_chip_copier": NONE, "bureau_chip_catalogue": NONE,
	"bureau_auto_typist": NONE, "bureau_ration_counter": NONE,
	# Tier 4's props (tools/models/props/tier4_kits.py), one thing a kit sized by tier4.md §3.
	"office_checkpoint": NONE, "office_delegates": NONE,
	"office_lesson": NONE, "office_mail": NONE, "office_moving": NONE,
	"office_night_shift": NONE, "office_queue": NONE, "office_radio": NONE,
	"office_shredding": NONE, "office_stampers": NONE, "office_tea": NONE,
	"office_tv": NONE, "palace_dressing": NONE, "palace_exhibit": NONE,
	"palace_fireside": NONE, "palace_buffet": NONE, "palace_garden": NONE,
	"palace_orchestra": NONE, "palace_kitchen": NONE, "palace_neuro_watch": NONE,
	"palace_projector_crew": NONE, "palace_rehearsal": NONE, "palace_rigging": NONE,
	"palace_scenery_store": NONE, "palace_stage_manager": NONE,
	"palace_armchair": NONE, "palace_ballet_barre": NONE, "palace_balustrade": NONE,
	"palace_banquet_chair": NONE, "palace_banquet_spread": NONE, "palace_banquet_table": NONE, "palace_banquette": NONE,
	"palace_box_parapet": NONE, "palace_buffet_automat": NONE, "palace_bust_pedestal": NONE,
	"palace_centerpiece": NONE, "palace_chandelier": NONE, "palace_cloches": NONE, "palace_console_table": NONE,
	"palace_cooling_grille": NONE, "palace_costume_rail": NONE, "palace_counterweights": NONE,
	"palace_display_case": NONE, "palace_door": NONE, "palace_dumbwaiter_hatch": NONE,
	"palace_fireworks_crate": NONE, "palace_flight_case": NONE, "palace_floor_urn": NONE,
	"palace_fly_batten": NONE, "palace_footlights": NONE, "palace_holo_fireplace": NONE,
	"palace_holo_projector": NONE, "palace_hydro_column": NONE, "palace_makeup_station": NONE,
	"palace_music_stands": NONE, "palace_palm_tub": NONE, "palace_panel_switch": NONE,
	"palace_portrait_screen": NONE, "palace_presidium_table": NONE, "palace_projection_console": NONE,
	"palace_prompter_box": NONE, "palace_rigging_winch": NONE, "palace_scenery_flat": NONE,
	"palace_sconce": NONE, "palace_seat_row": NONE, "palace_service_door": NONE, "palace_sm_console": NONE,
	"palace_sofa": NONE, "palace_stage_lift": NONE, "palace_switch_cabinets": NONE, "palace_waiter_drone": NONE,
}
## The kits that hang on a wall: their things grow where they hang, not up it.
const ON_WALLS: Array[String] = [
	"electrical", "upravdom_eye", "upravdom_terminal", "wall_cables", "wall_kitchen",
	"wall_neon", "wall_notice", "wall_pipes", "wall_portraits", "wall_stand", "wall_pipes_run", "wall_shelf_high", "wall_pipes_top", "bureau_screens", "bureau_dock",
]
## The category of each model a room puts by itself (an obstacle "props:", a
## decor "model", a hazard's). A model not here is NONE.
const MODELS: Dictionary[String, StringName] = {
	"fridge_old": APPLIANCE, "chandelier_fallen": FURNITURE, "rubble_pile": JUNK,
	"mattress": FURNITURE, "crate_scrap": JUNK, "sack": JUNK, "bucket": JUNK,
	"electrical_panel": APPLIANCE, "pipe_cluster": APPLIANCE, "barrel": JUNK,
	"gas_cylinder": APPLIANCE,
}
## A kit's thing this flat (or flatter), and no wider, is litter.
const LITTER_HEIGHT := 0.05
const LITTER_WIDTH := 0.5
## An obstacle this near a wall stands against it: it grows away from the wall.
const WALL_TOUCH := 0.05


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## How much a prop of `category` grows now (1 for NONE).
static func of(category: StringName) -> float:
	if category == NONE:
		return 1.0
	return maxf(tuned(&"props/scale") * tuned(StringName("props/scale_" + String(category))), 0.05)


static func of_kit(name: String) -> float:
	return of(KITS.get(name, NONE))


static func of_model(name: String) -> float:
	return of(MODELS.get(name, NONE))


## An obstacle of `kind` ("kit:<name>", "props:<model>[,...]"; others 1).
static func of_obstacle(kind: StringName) -> float:
	var text := String(kind)
	if text.begins_with(KIT_PREFIX):
		return of_kit(text.trim_prefix(KIT_PREFIX))
	if text.begins_with(THINGS_PREFIX):
		var names := text.trim_prefix(THINGS_PREFIX).split(",")
		return of_model(names[0]) if not names.is_empty() else 1.0
	return 1.0


static func on_wall(kit: String) -> bool:
	return ON_WALLS.has(kit)


## A kit's thing of `size` that is litter (it keeps its size).
static func is_litter(size: Vector3) -> bool:
	return size.y <= LITTER_HEIGHT and maxf(size.x, size.z) <= LITTER_WIDTH


## Grows `layout`'s props as the knobs say: each obstacle's rect about its
## middle - or away from the wall it stands against - inside the room, and its
## scale into layout.obstacle_scales for its look. An obstacle whose scale is
## already said (> 0: an island's thing, laid at its size) is left as it is.
static func grow(layout: RoomLayout) -> void:
	var scales: Array[float] = []
	var half := layout.size * 0.5
	for index in layout.obstacles.size():
		if index < layout.obstacle_scales.size() and layout.obstacle_scales[index] > 0.0:
			scales.append(layout.obstacle_scales[index])
			continue
		var scale := of_obstacle(layout.obstacle_kind(index))
		scales.append(scale)
		if is_equal_approx(scale, 1.0):
			continue
		var rect := layout.obstacles[index]
		var size := rect.size * scale
		var at := rect.get_center() - size * 0.5
		if rect.position.x + half.x < WALL_TOUCH:
			at.x = rect.position.x
		elif half.x - rect.end.x < WALL_TOUCH:
			at.x = rect.end.x - size.x
		if rect.position.y + half.y < WALL_TOUCH:
			at.y = rect.position.y
		elif half.y - rect.end.y < WALL_TOUCH:
			at.y = rect.end.y - size.y
		at.x = clampf(at.x, -half.x, half.x - size.x)
		at.y = clampf(at.y, -half.y, half.y - size.y)
		layout.obstacles[index] = Rect2(at, size)
	layout.obstacle_scales = scales
