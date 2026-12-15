## Rules §8с.2 (task 21, idea 3): the stairs between the tiers - room 0 of tier
## 2 after the Trio's fall. No fight: no enemies, hazards, ways in or waves; a
## rest as the one in the middle of a tier (RunDirector); the way up - a door as
## the shelter's, shut, E at it (BasementExit) - in the middle of the north wall,
## the hero in at the south. Since task 24 the checkpoint (below). Between things
## and walls flush (under 0.5 m) or a way (2.5 m and more: R-55, Assemblies.TOUCH
## and WAY - the soak bot's).
class_name Stairway
extends RefCounted

const ID := &"stairway"
## Rules §8яв.4, §8яв.6а (task 24): tier 2's way in - the checkpoint and the
## locker room (it was the stairs' landing): the turnstiles across it (their
## readers' amber eyes), a cargo gate open among them (4.7 m, the critic's
## 98c19c0: the way to E), the lockers, the locker row with its bench, the soda
## machine (aug_vending), the honour board with empty frames (art bible: no
## faces, no text), cold lamps; the workshops' concrete, walls in two tones.
## Task 30.6 (the author: «турникеты повёрнуты почему-то боком»): each turnstile
## of the rows (kits/turnstiles.tscn) lets you through along the way in, south
## to north - its cabinet along the way, its arms west across its lane, its
## reader's head south toward the way in. A cabinet is 0.72 m long in the row's
## 0.5 m block: its south end flush with the block (the camera's side, the punch
## clock's), its north end 0.22 m out (drawing only, behind it from the camera).
const SIZE := Vector2(14.0, 10.0)
const SPAWN := Vector2(-1.5, 3.6)
## The way up to tier 2's room 1, the north wall's middle.
const DOOR := Vector2(0.0, -5.0)
## The cargo gate in the turnstiles' row: open, this wide (two turnstiles flush
## with the west wall, one with the east; R-55: flush or 2.5 m) - between the
## scanning gate's posts (SCAN_GATE).
const GATE := Rect2(-0.58, -1.55, 4.26, 0.5)
## Tier-2 props, batch C (No. 49, the lead): the scanning gate over the whole cargo
## gate (4.7 m between the turnstiles' rows), its posts flush with the rows (their
## blocks 0.22 m: the rows go on), its bar with its dim amber panel 2.07 m over the
## way (the model cut, its bar alone stretched: tools/models/props/scan_gate.py).
const SCAN_GATE := Vector2(-0.69, -1.3)
const SCAN_POST := Vector2(3.79, -1.3)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["turnstiles", Vector2(-5.45, -1.3), 0.0],
	["turnstiles", Vector2(-2.35, -1.3), 0.0],
	["turnstiles", Vector2(5.45, -1.3), 0.0],
	["lockers", Vector2(-5.5, -4.7), 0.0],
	["locker_row", Vector2(-6.25, 3.3), -90.0],
	["soda_machine", Vector2(6.5, 4.4), 90.0],
	# Task 27, §4 (the critic after a09953c, checkpoint_1.png): the guard's booth
	# against the west wall by the turnstiles (glass over its lower walls, its
	# desk's amber screens, a lamp inside); a bench against the north lockers;
	# lockers along the east wall too - each flush with its neighbours (§8с.2).
	["guard_booth", Vector2(-6.1, 0.275), -90.0],
	["locker_bench", Vector2(-6.1, -4.23), 0.0],
	["lockers", Vector2(6.7, -3.3), 90.0],
	# Tier-2 props, batch B: the punch clock flush with the east turnstiles' end and the wall.
	["punch_clock", Vector2(6.7, -0.45), 90.0],
	# Batch C: the scanning gate's posts (SCAN_GATE, SCAN_POST: constants can't be read here).
	["scan_gate", Vector2(-0.69, -1.3), 0.0],
	["scan_gate_post", Vector2(3.79, -1.3), 0.0],
]
## The Housekeeper's eye and the honour board on the north wall east of the door.
const EYE := Vector2(5.8, -4.98)
const HONOR := Vector2(3.4, -4.98)
## No. 58's stand: on the north wall between the lockers and the door (seen from above).
const STAND := Vector2(-2.6, -4.98)


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array()
	layout.calm_floor = true
	layout.themes.assign([])
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", EYE, 0.0],
		[&"honor_empty", HONOR, 0.0],
		# Tier-2 props, No. 58 (tier2.md §7): the shop's stand, its posters lit by goosenecks.
		[&"shop_stand", STAND, 0.0],
		[&"wall_pipes", Vector2(6.98, 2.2), 90.0],
		# Task 27, §4 (tier2.md: the Housekeeper in every room of the tier): its
		# loudspeaker on the west wall between the lockers and the turnstiles.
		[&"loudspeaker", Vector2(-6.98, -3.0), -90.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Stairs", "at": Vector2(0.0, -2.6), "height": 2.7, "energy": 3.5, "angle": 80.0, "soft": 1.6, "color": "cold", "bulb": true},
		{"kind": "lamp", "name": "Lamp_Flight", "at": Vector2(-1.0, 2.2), "height": 2.9, "energy": 2.5, "angle": 70.0, "soft": 1.4, "color": "cold", "bulb": true},
		# The cargo gate's lane, marked (§8яв.6: the walkways yellow).
		{"kind": "aisle_line", "from": Vector2(GATE.position.x + 0.3, -4.4), "to": Vector2(GATE.position.x + 0.3, 2.6), "yellow": true},
		{"kind": "aisle_line", "from": Vector2(GATE.end.x - 0.3, -4.4), "to": Vector2(GATE.end.x - 0.3, 2.6), "yellow": true},
		{"kind": "wainscot"},
	] as Array[Dictionary])
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.floor_tint = Workshops.FLOOR_TINT
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(1.6, 0.4), "size": 1.6, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-1.2, -2.4), "size": 1.2, "kind": "puddle", "yaw": 70.0},
	] as Array[Dictionary]
	return layout
