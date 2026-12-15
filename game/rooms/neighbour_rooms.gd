## Rules §8яр.1, task 39.6 (the author on the neighbours' tour: «это не похоже на
## квартиру, это какая-то узкая лестничная клетка... люди стоят в очередь, а окна,
## куда они стоят, нет; самогонщик зачем-то вынес аппарат на лестницу»; to the
## lead's question «у каждого своё место»): each neighbour's room of his own sense,
## the old vestibule's size (EventRoom.SIZE, 6.5 x 5 m), of the props there are.
## The way in in the south wall east of the hero (as ever), the way on in the
## north wall east of its middle (EventRoom.EXIT): the west half and its walls are
## the neighbour's. His things against the walls (39.4: flush, under 0.5 m) and
## bodies all - no running through them.
##
## A room: "event" (ResidentEvents' id), "floor" (a flat's covering: "linoleum",
## "parquet"; "" its tiles; tier 2 its concrete), "kits" (his things, obstacles:
## [kit, centre, yaw]; yaw the front turned from +Z, south: -90 faces east, 90
## west, 180 north), "furniture" (obstacles not his - off the walls), "walls"
## (no body: [kit, at, yaw]), "resident" (his spot), "face" (the point he faces;
## none: the hero's spot), "thing" / "beside" (his THINGS / BESIDE prop: [spot,
## yaw, its foot x by z as it stands at yaw 0] - Resident draws it there, the room
## gives it its body), "companions" (those with him), "stencils" (painted words:
## [text key, at by the wall, height of their middle, letter height]), "lamp",
## "enemy" (§8ш.3),
## "meta" (more for his figure: the radio ham's desk_top, the height he works at).
## The stray thing stands at "resident", its body "stray" wide. A blow steps a
## neighbour back onto free floor only (§8ш.7): by his things he mostly flinches.
extends RefCounted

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
	# The queue - the corridor to the issue window: the hatch in the north wall
	# (task 40.2: its piece of wall, the lead's Meshy prop; the sign on its face over
	# the hatch), the rations stacked by it, the three in line to it.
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
	# The snitch - the landing (the stairs his by character): the mailboxes with
	# the pneumatic post, his shelf, the flight down (task 40.7: the lead's Meshy
	# flight, its landing flush with the floor, the floor cut round it - FloorWell).
	&"event_snitch": {
		"event": &"snitch", "floor": "",
		"kits": [["hall_mail", Vector2(-2.08, -2.045), 0.0], ["nb_stair_rail", Vector2(-2.58, 0.9), -90.0]],
		"walls": [["electrical", Vector2(3.23, -2.1), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-2.1, -1.0), "meta": {&"floor_well": Rect2(-3.25, -0.4, 1.34, 2.6)},
		"thing": [Vector2(-3.1, -1.05), -90.0, Vector2(0.8, 0.25)],
		"lamp": Vector2(-1.3, -0.8), "light": "cold",
	},
	# The radio ham - his room: the mast by the window it goes out of, his desk
	# with the oscilloscope, his bed; he sits at the desk (the lead via dev2: his
	# spot 0.30 m off its front edge, facing the wall, its top 0.70 m - task 40.5:
	# the lead's Meshy desk, its top's face at 0.70).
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
	# The storekeeper - the storeroom: the racks, the counter from the wall (task
	# 40.6: the lead's Meshy counter, 2.8 m), his cassettes on their shelf behind him.
	&"t2_event_storekeeper": {
		"event": &"storekeeper",
		"kits": [["nb_store_shelves", Vector2(-2.05, -2.25), 0.0], ["nb_store_counter", Vector2(-1.85, -0.6), 0.0]],
		"walls": [["loudspeaker", Vector2(3.23, -2.1), 90.0], ["upravdom_eye", Vector2(3.23, 1.6), 90.0]],
		"resident": Vector2(-1.9, -1.5),
		"thing": [Vector2(-3.04, -1.45), -90.0, Vector2(0.95, 0.42)],
		"lamp": Vector2(-1.5, -1.0), "light": "cold",
	},
	# The red corner - its stand and tribune at the north wall, the portraits,
	# a row of chairs facing them; the lecturer at his tribune, to his chairs, the
	# stand open beside him (the author on the plan's frames).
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
}
