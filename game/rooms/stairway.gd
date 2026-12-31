## The stairs between the tiers (§8с.2): room 0 of tier 2 after the Trio's fall, no fight - a rest
## and the way up through a shut door (BasementExit). Things and walls flush or a way apart (Assemblies).
class_name Stairway
extends RefCounted

const ID := &"stairway"
## Tier 2's way in (§8яв.4, §8яв.6а): the checkpoint and locker room - turnstiles across it with an open
## cargo gate, lockers, the soda machine, the honour board with empty frames (no faces, no text).
## Each turnstile lets you through south to north: its reader faces the way in; a cabinet sticks 0.22 m
## out of its row's block on the north, the side the camera never sees.
const SIZE := Vector2(14.0, 10.0)
const SPAWN := Vector2(-1.5, 3.6)
## The way up to tier 2's room 1, the north wall's middle.
const DOOR := Vector2(0.0, -5.0)
## The cargo gate in the turnstiles' row: open, this wide (turnstiles flush with the walls or a way
## apart, Assemblies) - between the scanning gate's posts (SCAN_GATE).
const GATE := Rect2(-0.58, -1.55, 4.26, 0.5)
## The scanning gate over the whole cargo gate, its posts flush with the rows, its bar stretched over
## the way (tools/models/props/scan_gate.py).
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
	# The guard's booth by the turnstiles, a bench against the north lockers, lockers along the east
	# wall too - each flush with its neighbours (§8с.2).
	["guard_booth", Vector2(-6.1, 0.275), -90.0],
	["locker_bench", Vector2(-6.1, -4.23), 0.0],
	["lockers", Vector2(6.7, -3.3), 90.0],
	# The punch clock flush with the east turnstiles' end and the wall.
	["punch_clock", Vector2(6.7, -0.45), 90.0],
	# The scanning gate's posts (SCAN_GATE, SCAN_POST: constants can't be read here).
	["scan_gate", Vector2(-0.69, -1.3), 0.0],
	["scan_gate_post", Vector2(3.79, -1.3), 0.0],
]
## The Housekeeper's eye and the honour board on the north wall east of the door.
const EYE := Vector2(5.8, -4.98)
const HONOR := Vector2(3.4, -4.98)
## The shop's stand: on the north wall between the lockers and the door (seen from above).
const STAND := Vector2(-2.6, -4.98)


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array()
	layout.calm_floor = true
	layout.themes.assign([])
	PlaceKit.add_kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", EYE, 0.0],
		[&"honor_empty", HONOR, 0.0],
		# The shop's stand (tier2.md §7), its posters lit by goosenecks.
		[&"shop_stand", STAND, 0.0],
		[&"wall_pipes", Vector2(6.98, 2.2), 90.0],
		# The Housekeeper's loudspeaker (in every room of the tier) on the west wall.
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
