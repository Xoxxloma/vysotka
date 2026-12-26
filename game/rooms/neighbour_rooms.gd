## Rules §8яр.1: each neighbour's room of its own sense, EventRoom.SIZE, of the existing props. The way in is in the
## south wall, the way on in the north wall (EventRoom.EXIT); the west half is the neighbour's. His things stand flush
## against the walls and all have bodies, so nobody runs through them.
extends RefCounted

const PALACE_DRESS := preload("res://rooms/palace/palace_dress.gd")

## A room, by its id - its tier's prefix, "event_", its event: "event" (ResidentEvents' id; none: the tier's room of no
## one's own, EventRoom.COMMON), "floor" (its covering, PlaceLook's; none: its tier's, GROUNDS), "kits" (his things, obstacles:
## [kit, centre, yaw]; yaw the front turned from +Z, south: -90 faces east, 90
## west, 180 north), "furniture" (obstacles not his - off the walls), "walls"
## (no body: [kit, at, yaw]), "resident" (his spot), "face" (the point he faces;
## none: the hero's spot), "thing" / "beside" (his THINGS / BESIDE prop: [spot,
## yaw, its foot x by z as it stands at yaw 0] - Resident draws it there, the room
## gives it its body; none: his things are the kits), "companions" (those with him), "stencils" (painted words:
## [text key, at by the wall, height of their middle, letter height]), "lamp",
## "light" (its colour), "dim" (its share of the light; 1), "enemy" (§8ш.3), "meta" (more for his figure: the radio ham's desk_top, the height he works at;
## seat_spot, the seat among the kits he sits in - Resident.SEAT_META; body_foot, what he stands on - Resident.FOOT_META).
## The stray thing stands at "resident", its body "stray" wide. A blow steps a
## neighbour back onto free floor only (§8ш.7): by his things he mostly flinches.
const ROOMS: Dictionary[StringName, Dictionary] = {
	# Tier 1. The moonshiner - the communal kitchen: his still in the corner, his
	# barrel and two gas stoves along the wall by it, the common table, the sink,
	# the laundry over them.
	&"event_moonshine": {
		"event": &"moonshine", "floor": "linoleum",
		"kits": [["nb_stoves", Vector2(-0.9, -2.15), 0.0], ["nb_kitchen_table", Vector2(-2.675, -1.275), -90.0], ["nb_kitchen_sink", Vector2(-3.0, -0.1), -90.0]],
		"walls": [["wall_kitchen", Vector2(-0.9, -2.48), 0.0], ["nb_laundry", Vector2(-2.35, -2.15), 0.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.45, -0.85),
		"thing": [Vector2(-2.7, -2.2), 0.0, Vector2(1.0, 0.6)],
		"beside": [Vector2(-1.93, -2.22), 0.0, Vector2(0.54, 0.54)],
		"lamp": Vector2(-1.3, -0.8), "light": "warm",
	},
	# The queue - the corridor to the issue window: the hatch in the north wall (its own piece of wall,
	# the sign over it), the rations stacked by it, the three in line to it.
	&"event_queue": {
		"event": &"queue", "floor": "",
		"kits": [["nb_issue_window", Vector2(-1.75, -2.32), 0.0]],
		"walls": [["wall_notice", Vector2(-3.23, 0.3), -90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"stencils": [[&"ROOM_ISSUE_WINDOW", Vector2(-1.75, -2.1), 2.0, 0.12], [&"ROOM_ISSUE_LIST", Vector2(-1.75, -2.1), 1.85, 0.085]],
		"resident": Vector2(-1.75, -1.45), "face": Vector2(-1.75, -2.3),
		"companions": [Vector2(-1.75, -0.6), Vector2(-1.75, 0.25)],
		"thing": [Vector2(-2.96, -1.95), -90.0, Vector2(1.0, 0.55)],
		"lamp": Vector2(-1.75, -1.2), "light": "cold",
	},
	# The snitch - the landing: the mailboxes with the pneumatic post, his shelf, the flight down
	# (its landing flush with the floor, the floor cut round it - FloorWell).
	&"event_snitch": {
		"event": &"snitch", "floor": "",
		"kits": [["hall_mail", Vector2(-2.08, -2.045), 0.0], ["nb_stair_rail", Vector2(-2.58, 0.9), -90.0]],
		"walls": [["electrical", Vector2(3.23, -2.1), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-2.1, -1.0), "meta": {&"floor_well": Rect2(-3.25, -0.4, 1.34, 2.6)},
		"thing": [Vector2(-3.1, -1.05), -90.0, Vector2(0.8, 0.25)],
		"lamp": Vector2(-1.3, -0.8), "light": "cold",
	},
	# The radio ham - his room: the mast by the window, his desk with the oscilloscope, his bed; he sits
	# at the desk, 0.30 m off its front edge, facing the wall, its top at 0.70 m.
	&"event_radio": {
		"event": &"radio", "floor": "parquet",
		"kits": [["nb_radio_desk", Vector2(-2.75, -0.475), -90.0], ["nb_cot", Vector2(-2.8, 1.325), -90.0]],
		"walls": [["nb_window_mast", Vector2(-2.3, -2.49), 0.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-2.175, -0.475), "face": Vector2(-3.0, -0.475), "meta": {&"desk_top": 0.7},
		"thing": [Vector2(-2.3, -1.9), 0.0, Vector2(1.8, 1.2)],
		"lamp": Vector2(-1.3, -0.8), "light": "warm",
	},
	# The granny - her room: the wardrobe, her chair by it, the window with the
	# radiator under it, the clock, the portraits over her bed.
	&"event_granny": {
		"event": &"granny", "floor": "parquet",
		"kits": [["nb_wardrobe", Vector2(-2.725, -2.15), 0.0], ["nb_cot", Vector2(-2.8, -0.775), -90.0]],
		"walls": [["nb_window", Vector2(-0.9, -2.49), 0.0], ["nb_radiator", Vector2(-0.9, -2.49), 0.0], ["nb_wall_clock", Vector2(-1.9, -2.49), 0.0], ["wall_portraits", Vector2(-3.23, -0.775), -90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.45, -1.35),
		"thing": [Vector2(-1.9, -2.2), 0.0, Vector2(0.45, 0.5)],
		"lamp": Vector2(-1.3, -0.8), "light": "warm",
	},
	# The stray thing on tier 1 - a flat's storeroom, bare: boxes in its corner.
	&"event_stray_thing": {
		"event": &"stray_thing", "floor": "",
		"furniture": [["nb_storeroom", Vector2(-2.25, -2.15), 0.0]],
		"walls": [["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-0.75, -2.15), "stray": Vector2(0.6, 0.6),
		"lamp": Vector2(-0.9, -0.8), "light": "cold",
	},
	# Tier 2. The foreman - the workshop's edge at the honour board, his tribune
	# before it, a bench and a parts bin; the rival of his competition east.
	&"t2_event_foreman": {
		"event": &"foreman",
		"kits": [["workbench", Vector2(-2.85, -0.6), -90.0], ["parts_bin", Vector2(-2.75, 0.6), 0.0]],
		"walls": [["honor_empty", Vector2(-1.75, -2.48), 0.0], ["loudspeaker", Vector2(-3.23, 1.6), -90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-0.85, -1.55),
		"thing": [Vector2(-1.6, -2.15), 0.0, Vector2(0.6, 0.6)],
		"lamp": Vector2(-1.3, -0.8), "light": "cold", "enemy": Vector2(2.2, -0.3),
	},
	# The storekeeper - the storeroom: the racks, the counter from the wall, his cassettes on their shelf behind him.
	&"t2_event_storekeeper": {
		"event": &"storekeeper",
		"kits": [["nb_store_shelves", Vector2(-2.05, -2.25), 0.0], ["nb_store_counter", Vector2(-1.85, -0.6), 0.0]],
		"walls": [["loudspeaker", Vector2(3.23, -2.1), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.9, -1.5),
		"thing": [Vector2(-3.04, -1.45), -90.0, Vector2(0.95, 0.42)],
		"lamp": Vector2(-1.5, -1.0), "light": "cold",
	},
	# The red corner - its stand and tribune at the north wall, the portraits, a row of chairs facing them;
	# the lecturer at his tribune, the stand open beside him.
	&"t2_event_red_corner": {
		"event": &"red_corner",
		"kits": [["nb_tribune", Vector2(-0.8, -2.25), 0.0]],
		"furniture": [["nb_chair_row", Vector2(-2.15, 0.3), 0.0]],
		"walls": [["wall_portraits", Vector2(-3.23, -1.0), -90.0], ["loudspeaker", Vector2(3.23, -2.1), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-0.8, -1.55), "face": Vector2(-2.15, 0.3),
		"thing": [Vector2(-2.2, -2.3), 0.0, Vector2(1.2, 0.4)],
		"lamp": Vector2(-1.5, -1.0), "light": "cold",
	},
	# The fixer off shift - the locker room: the lockers, the bench, the rack of
	# overalls; he sits on his crate by the bench.
	&"t2_event_off_shift": {
		"event": &"off_shift",
		"kits": [["lockers", Vector2(-1.75, -2.2), 0.0], ["locker_bench", Vector2(-3.08, -1.0), -90.0], ["overall_rack", Vector2(-2.95, 1.1), -90.0]],
		"walls": [["loudspeaker", Vector2(3.23, -2.1), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-2.0, -1.0),
		"lamp": Vector2(-1.5, -1.0), "light": "cold",
	},
	# The stray thing on tier 2 - the tier's bare back room: a parts bin, a scrap basket.
	&"t2_event_stray_thing": {
		"event": &"stray_thing",
		"furniture": [["parts_bin", Vector2(-2.75, -2.0), 0.0], ["scrap_basket", Vector2(-1.9, -2.15), 0.0]],
		"walls": [["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-0.9, -2.15), "stray": Vector2(0.6, 0.6),
		"lamp": Vector2(-0.9, -0.8), "light": "cold",
	},
	# Tier 3, the Institution. The deputy - the copier of chips he is off, a chair in the scanner's ring; two of
	# everything he has, the second paler: the desks, the coats, the clocks.
	&"t3_event_deputy": {
		"event": &"deputy",
		"kits": [["bureau_chip_copier", Vector2(-2.6, -1.375), 0.0], ["nb_twin_desks", Vector2(-0.86, -1.9), 0.0], ["nb_twin_coats", Vector2(-2.97, 0.5), -90.0]],
		"walls": [["nb_wall_clock", Vector2(-1.5, -2.47), 0.0, 0.15], ["nb_wall_clock", Vector2(-0.95, -2.47), 0.0, 0.15], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.2, -0.75), "face": Vector2(0.1, 2.6),
		"lamp": Vector2(-1.3, -0.8), "light": "office", "dim": 0.35,
	},
	# The keeper of the chips - the store of the gone ones': the catalogue, the vault with its lit cells, her chair
	# with the earphones by it, the kettle and the one warm lamp.
	&"t3_event_chip_keeper": {
		"event": &"chip_keeper",
		"kits": [["bureau_chip_catalogue", Vector2(-1.82, -1.92), 0.0], ["bureau_chip_vault", Vector2(-2.62, -0.6), -90.0], ["nb_keeper_tea", Vector2(-0.08, -2.22), 0.0], ["nb_keeper_chair", Vector2(-2.83, 0.6), -90.0]],
		"walls": [["bureau_dock", Vector2(3.23, -2.0), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.35, -0.6), "face": Vector2(-0.9, 2.6),
		"lamp": Vector2(-1.3, -0.7), "light": "warm", "dim": 0.35,
	},
	# Window No. 7 - her young face on the screen, her own stool with the shawl by it; the numbers' kiosk, the row of
	# those told to come tomorrow - their things left on it, the calming dispenser.
	&"t3_event_window_seven": {
		"event": &"window_seven", "floor": "linoleum",
		"kits": [["office_window", Vector2(-1.6, -2.15), 0.0], ["nb_shawl_stool", Vector2(-2.93, -2.2), 0.0], ["bureau_kiosk", Vector2(-0.3, -2.2), 0.0], ["nb_wait_row", Vector2(-2.97, -0.35), -90.0], ["bureau_sedative", Vector2(-2.69, 1.1), -90.0]],
		"walls": [["wall_stand", Vector2(3.23, -2.0), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.6, -1.2), "face": Vector2(-1.0, 2.6),
		"lamp": Vector2(-0.4, -0.6), "light": "office", "dim": 0.35,
	},
	# The overtime sleeper - the three pods, his slippers before the last; the bicycle he teaches a child on in his
	# sleep; his desk, its calls the chip answers.
	&"t3_event_overtime_sleeper": {
		"event": &"overtime_sleeper",
		"kits": [["bureau_pods", Vector2(-1.8, -1.79), 0.0], ["nb_sleeper_desk", Vector2(-2.84, -0.4), -90.0], ["nb_bicycle", Vector2(-2.2, 2.2), 180.0]],
		"walls": [["nb_slippers", Vector2(-0.55, -0.85), 0.0], ["bureau_dock", Vector2(3.23, -2.0), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.15, -0.65), "face": Vector2(-2.6, 1.7),
		"lamp": Vector2(0.1, -0.5), "light": "office", "dim": 0.35,
	},
	# The courier - the parcel locker, on its hook the strap that once held him to it, the treadmill he runs
	# on; his cart, the parcels to a house no register has, a drone that tried before him.
	&"t3_event_delivery_man": {
		"event": &"delivery_man", "floor": "concrete",
		"kits": [["bureau_locker", Vector2(-1.9, -2.14), 0.0], ["bureau_cart", Vector2(-2.74, -0.7), -90.0], ["nb_parcels", Vector2(-0.46, -2.14), 0.0]],
		"walls": [["nb_walk_belt", Vector2(-1.15, -0.85), 0.0], ["nb_strap", Vector2(-1.9, -1.78), 0.0], ["bureau_wreck", Vector2(-2.6, 0.95), -40.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.15, -0.85), "face": Vector2(-1.15, 2.6), "meta": {&"seat_spot": Vector3(-1.15, 0.12, -0.85), &"body_foot": Vector2(1.1, 1.76)},
		"lamp": Vector2(-0.1, -0.6), "light": "office", "dim": 0.35,
	},
	# Tier 3's room of no one's own: a reception - the servers, the numbers' kiosk, a bench, the terminal.
	&"t3_event_reception": {
		"kits": [["office_servers", Vector2(-2.04, -2.2), 0.0], ["bureau_kiosk", Vector2(-0.5, -2.2), 0.0], ["bureau_terminal", Vector2(-2.84, 1.4), -90.0], ["office_bench", Vector2(-2.03, 2.18), 180.0]],
		"walls": [["wall_stand", Vector2(-3.23, -0.6), -90.0], ["bureau_dock", Vector2(3.23, -2.0), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.9, -0.8),
		"lamp": Vector2(-1.2, -0.6), "light": "office",
	},
	# The stray thing on tier 3 - an archive's back corner: the cabinets, the paper.
	&"t3_event_stray_thing": {
		"event": &"stray_thing",
		"furniture": [["office_cabinets", Vector2(-2.24, -2.19), 0.0], ["office_paper", Vector2(-2.84, -1.0), -90.0]],
		"walls": [["bureau_dock", Vector2(3.23, -2.0), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-0.75, -2.15), "stray": Vector2(0.6, 0.6),
		"lamp": Vector2(-0.9, -0.8), "light": "office",
	},
	# Tier 4, the Palace. The lightman - a dark stage: he stands at his spotlight, a hand on its bar, its beam on the empty
	# boards kept for her; her chair, shoes and microphone, the stage's switches.
	&"t4_event_lightman": {
		"event": &"lightman", "floor": "palace_parquet",
		"kits": [["nb_spotlight", Vector2(-2.72, -1.9), 0.0], ["nb_singer_chair", Vector2(-0.6, -2.12), 0.0], ["palace_panel_switch", Vector2(-2.87, 1.8), -90.0], ["palace_flight_case", Vector2(-2.91, -0.85), -90.0]],
		"walls": [["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.875, -2.18), "face": Vector2(-2.555, -0.3),
		"lamp": Vector2(0.2, -0.5), "light": "office", "dim": 0.3,
	},
	# The prompter - his box and its console, the words running ahead on their glass, the plays in piles, their pages on
	# a line.
	&"t4_event_prompter": {
		"event": &"prompter", "floor": "palace_parquet",
		"kits": [["palace_sm_console", Vector2(-2.54, -2.12), 0.0], ["palace_prompter_box", Vector2(-1.4, -2.13), 0.0], ["nb_scripts", Vector2(-0.4, -2.2), 0.0], ["nb_prompt_glass", Vector2(-3.02, -0.8), -90.0], ["palace_banquette", Vector2(-3.0, 0.75), -90.0]],
		"walls": [["nb_script_lines", Vector2(-1.5, -2.48), 0.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.3, -0.85), "face": Vector2(-0.9, 2.6),
		"lamp": Vector2(-1.4, -0.8), "light": "warm", "dim": 0.35,
	},
	# The tuner - the piano no one plays, its lid up, the forks by their pitch, his felt and the scope that hears it.
	&"t4_event_tuner": {
		"event": &"tuner",
		"kits": [["nb_piano", Vector2(-2.45, -1.73), 0.0], ["nb_tuning_forks", Vector2(-0.68, -2.22), 0.0], ["nb_felt", Vector2(-2.97, -0.35), -90.0]],
		"walls": [["palace_portrait_screen", Vector2(-3.23, 1.0), -90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.25, -0.75), "face": Vector2(-1.0, 2.6),
		"lamp": Vector2(-1.3, -0.8), "light": "office", "dim": 0.35,
	},
	# The fifth from the left - the barre at the mirrors, twelve pairs under it and twelve lights over it, the fifth
	# late; the chair she sat down on, the tutus.
	&"t4_event_fifth_left": {
		"event": &"fifth_left", "floor": "palace_parquet",
		"kits": [["nb_barre", Vector2(-1.62, -2.26), 0.0], ["nb_ballet_chair", Vector2(-1.75, -1.71), 0.0], ["palace_costume_rail", Vector2(-2.94, 0.1), -90.0]],
		"walls": [["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.75, -0.98), "face": Vector2(0.6, 2.6), "meta": {&"seat_spot": Vector3(-1.75, 0.0, -1.71)},
		"lamp": Vector2(-1.5, -0.8), "light": "office", "dim": 0.35,
	},
	# The guest - his seat of the dive lit, the lady's at his right dark, her glove and fan on it; the crystal the seats
	# show him, the urn, the evening's portrait.
	&"t4_event_guest": {
		"event": &"guest",
		"kits": [["nb_dive_pair", Vector2(-1.79, -1.7), 0.0], ["nb_guest_table", Vector2(-0.05, -2.22), 0.0], ["palace_floor_urn", Vector2(-2.98, 0.75), 0.0]],
		"walls": [["palace_portrait_screen", Vector2(-3.23, 0.0), -90.0], ["palace_sconce", Vector2(-1.8, -2.48), 0.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-2.54, -0.52), "face": Vector2(-2.3, 2.6), "meta": {&"seat_spot": Vector3(-2.54, 0.15, -1.66)},
		"lamp": Vector2(-1.4, -0.7), "light": "warm", "dim": 0.35,
	},
	# Tier 4's room of no one's own: a foyer's corner - a banquette between the columns of light.
	&"t4_event_foyer": {
		"kits": [["palace_hydro_column", Vector2(-2.87, -2.12), 0.0], ["palace_banquette", Vector2(-1.65, -2.27), 0.0], ["palace_hydro_column", Vector2(-0.43, -2.12), 0.0], ["palace_console_table", Vector2(-2.4, 2.32), 180.0]],
		"walls": [["palace_portrait_screen", Vector2(-3.23, 0.9), -90.0], ["palace_sconce", Vector2(-1.65, -2.48), 0.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.9, -0.55),
		"lamp": Vector2(-1.2, -0.6), "light": "office",
	},
	# The stray thing on tier 4 - the cloakroom's back: the costumes, a travelling case.
	&"t4_event_stray_thing": {
		"event": &"stray_thing", "floor": "palace_parquet",
		"furniture": [["palace_costume_rail", Vector2(-2.33, -2.18), 0.0], ["palace_flight_case", Vector2(-2.9, -1.15), -90.0]],
		"walls": [["palace_sconce", Vector2(-3.23, 0.6), -90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-0.75, -2.15), "stray": Vector2(0.6, 0.6),
		"lamp": Vector2(-0.9, -0.8), "light": "office",
	},
}

## What lies under a tier's rooms, by its places' prefix (TierDef.prefix); a prefix not here: the house's tiles.
## "floor" its rooms' covering where a room names none, "lifts" a covering's shade (RoomLayout.floor_patches' "lift"),
## "surface" and "tint" the layout's own, "wainscot" the dado along its walls, "door" the way in and the way on
## alike a door of the tier's own ([model, size]; none: both the house's leaf). The Institution's floor lifted over its
## halls' (Offices.FLOOR_LIFT): one lamp lights the small room.
const OFFICE_LIFT := Color(1.35, 1.3, 1.25)
const GROUNDS: Dictionary[String, Dictionary] = {
	"t2_": {"surface": RoomLayout.SURFACE_CONCRETE, "tint": Workshops.FLOOR_TINT, "wainscot": true},
	"t3_": {
		"floor": Offices.FLOOR_DEFAULT, "tint": Offices.FLOOR_TINT, "wainscot": true,
		"lifts": {"parquet": OFFICE_LIFT, "linoleum": Color(1.45, 1.22, 1.08), "concrete": OFFICE_LIFT},
	},
	"t4_": {"floor": PALACE_DRESS.FLOOR_DEFAULT, "lifts": PALACE_DRESS.FLOOR_LIFTS, "wainscot": true, "door": [PALACE_DRESS.DOOR, PALACE_DRESS.DOOR_SIZE]},
}
