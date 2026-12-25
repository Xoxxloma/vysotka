## Which of the art a tier alone asks for: by the level, the folders of art/props and art/characters its rooms, its
## enemies and its boss are built of (PropPreload loads a level's as the run comes to it and lets the others' go).
## A folder in no list is every level's: a new thing needs no row here, a row only saves the memory. A row that is
## wrong costs a read from the disk as the room is built, nothing else.
## No class_name: preload("res://run/tier_art.gd").
extends RefCounted

## The roof's rows: its level is the one after the last tier (Tiers.is_roof).
const ROOF := 0
const PROPS: Dictionary[int, Array] = {
	1: [
		"basin", "bicycle", "building_pile", "chair", "chair_broken", "chairs_row_broken", "chairs_row_fallen",
		"coat_rack", "crate_scrap_broken", "dive_chair", "door_bricked", "door_communal_worn", "door_iron_wrecked",
		"duct_damper", "gas_cylinder", "healer_sprayer", "holo_tv", "mailboxes", "mattress", "mop", "pneumo_mail",
		"pram", "sink_cabinet", "slab_collapsed", "sled", "stool_broken", "table_communal_broken", "toys_pile",
		"tribune", "valve_manifold", "vent_fan", "wall_portrait", "wall_stand", "wardrobe",
	],
	2: [
		"ai_module_big", "ai_module_broken", "ai_module_small", "assembly_line", "aug_vending", "battery_pack",
		"battery_rack", "bench", "blank_rack", "brick_stack", "bunk_bed", "chain_hoist", "chair", "chair_broken",
		"clamp_bracket", "cloth_rolls", "cnc_lathe", "coat_rack", "control_cabinet", "conveyor_end", "cooling_block",
		"crane_bridge", "cupola", "cutting_table", "dive_chair", "fabric_arm", "factory_gates", "forklift_broken",
		"foundry_tools", "furnace_panel", "gas_cylinder", "hand_cart", "helmet_shelf", "house_camera",
		"ingot_moulds", "ingot_pallet", "junction_box", "ladle_hoist", "lathe_broken", "lift_cabin", "mannequin",
		"mattress", "mould_row", "overall_rack", "parts_bin", "parts_pallet", "plan_board", "pouring_robot", "pram",
		"robot_arm", "sand_box", "servo", "sewing_fallen", "sewing_row", "shop_lamp", "slag_heap", "sled",
		"steam_press", "tribune", "valve_manifold", "wall_portrait", "workbench", "worker_chair", "worker_port",
	],
	3: [
		"archivist_arm", "attestation_terminal", "aug_vending", "auto_typist", "avatar_window", "bench",
		"capsule_rack", "capsule_sorter", "cartridge_cabinet", "chair", "chip_catalogue", "chip_copier",
		"chip_vault", "clerk_chair", "clerk_desk", "coat_rack", "control_cabinet", "coolant_tubes", "drone_dock",
		"drone_wreck_office", "hand_cart", "held_briefcase", "held_radio_set", "held_string_bag", "holo_table",
		"holo_tv", "issue_window", "memory_bank", "neural_chair", "office_lift_portal", "paper_disposer",
		"parcel_cart", "parcel_locker", "plug_chair", "pram", "radio_desk", "ration_counter", "scan_bench",
		"sedative_dispenser", "sleep_pods", "stamp_robot", "surveillance_wall", "ticket_kiosk", "tree_capsule",
		"tribune", "wall_portrait", "wall_stand",
	],
	4: [
		"mannequin", "palace_armchair", "palace_ballet_barre", "palace_balustrade", "palace_banquet_chair",
		"palace_banquet_table", "palace_banquette", "palace_box_parapet", "palace_buffet_automat",
		"palace_bust_pedestal", "palace_centerpiece", "palace_chandelier", "palace_cloches", "palace_console_table",
		"palace_cooling_grille", "palace_costume_rail", "palace_counterweights", "palace_display_case",
		"palace_door", "palace_dumbwaiter_hatch", "palace_fireworks_crate", "palace_flight_case", "palace_floor_urn",
		"palace_footlights", "palace_holo_fireplace", "palace_holo_projector", "palace_hydro_column",
		"palace_lift_portal", "palace_makeup_station", "palace_music_stands", "palace_palm_tub",
		"palace_panel_switch", "palace_portrait_screen", "palace_presidium_table", "palace_projection_console",
		"palace_prompter_box", "palace_rigging_winch", "palace_scenery_flat", "palace_sconce", "palace_seat_row",
		"palace_service_door", "palace_sm_console", "palace_sofa", "palace_switch_cabinets", "palace_waiter_drone",
	],
}
## The enemies' and the bosses': a tier's vents take the force of the tier below, so its enemies stay.
const CHARACTERS: Dictionary[int, Array] = {
	1: [
		"boss_triple", "brute", "creep_blades", "healer", "jumper", "kamikaze", "shooter",
	],
	2: [
		"brigade_worker", "brigadier", "brute", "creep_blades", "fixer", "fused", "healer", "inspector", "jumper",
		"kamikaze", "loader", "meat_proxy", "shock", "shooter", "welder",
	],
	3: [
		"copier", "courier", "department_projector", "department_tablets", "department_terminal", "fixer",
		"fused", "inspector", "loader", "meat_proxy", "nomenklatura", "shock", "shredder", "typist", "welder",
	],
	4: [
		"ballerina", "bell_singer", "conductor", "copier", "corps_ballet", "courier", "department_projector",
		"department_tablets", "department_terminal", "nomenklatura", "pianist", "shredder", "trumpeter", "typist",
		"violinist",
	],
	ROOF: ["fixer", "fused", "inspector", "loader", "meat_proxy", "shock", "welder"],
}


## The props' folders that level `level` does not ask for: the other tiers'.
static func foreign_props(level: int) -> PackedStringArray:
	return PackedStringArray(_foreign(PROPS, level).keys())


## The characters' folders that level `level` does not ask for: the other tiers' enemies and residents.
static func foreign_characters(level: int) -> PackedStringArray:
	var out := _foreign(CHARACTERS, level)
	var here := {}
	for id: StringName in ResidentEvents.ids():
		var def := ResidentEvents.def(id)
		var into := here if def.tier == 0 or def.tier == level else out
		for model: String in [def.model] + def.companions:
			into[model] = true
	for model: String in here:
		out.erase(model)
	return PackedStringArray(out.keys())


static func _foreign(kind: Dictionary[int, Array], level: int) -> Dictionary:
	var out := {}
	for each: int in kind:
		for folder: String in kind[each]:
			out[folder] = true
	for folder: String in kind.get(_row(level), []):
		out.erase(folder)
	return out


## Level `level`'s force may bring a role of tier `of`: its own, the tier's below, those of no tier.
static func brings(of: int, level: int) -> bool:
	if Tiers.is_roof(level):
		return of <= 2
	return of == 0 or of == level or of == level - 1


static func _row(level: int) -> int:
	return ROOF if Tiers.is_roof(level) else level
