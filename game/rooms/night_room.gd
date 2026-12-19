## Task 83.4 (rules §8яяа.7): the Night shift's place (a nod to «Hotline Miami») - an
## open-plan office of tier 3 at night, 26 x 18 m, of tier 3's props (nothing ordered):
## the head's glass cabin in the north middle, two wings of desk triples behind glass
## partitions, the south half open with two tables and two pillars; the hero in by
## the south wall. No door (the way out is the win or the third death, run/director/
## easter.gd); no lamp of the house (the look turns every lamp of the room off and
## lays its neon strips, NEON - run/easter/night_look.gd).
## The enemies' places (night_shift.gd lays them by the seed): the clerks of «Отдел»
## by threes in three wings (SQUADS), the typists in the far corners and before the
## cabin (TYPISTS), the couriers on the south flanks (COURIERS) - each over
## SPAWN_CLEAR m from the hero's way in: none sees him as he comes.
## No class_name: preload("res://rooms/night_room.gd").
extends RefCounted

const ID := &"easter_night_shift"
const SIZE := Vector2(26.0, 18.0)
const SPAWN := Vector2(0.0, 7.6)
## No enemy place nearer to the hero's way in (m).
const SPAWN_CLEAR := 7.5
## The clerks' wings: three places each, a squad of three (DepartmentSquad) together.
const SQUADS: Array = [
	[Vector2(-7.4, -2.8), Vector2(-11.3, -2.8), Vector2(-9.4, 2.0)],
	[Vector2(7.4, -2.8), Vector2(11.3, -2.8), Vector2(9.4, 2.0)],
	[Vector2(-4.6, -7.6), Vector2(4.6, -7.6), Vector2(0.0, -7.6)],
]
const TYPISTS: Array[Vector2] = [Vector2(-11.6, -7.6), Vector2(11.6, -7.6), Vector2(0.0, -0.2)]
const COURIERS: Array[Vector2] = [Vector2(-11.0, 5.0), Vector2(11.0, 5.0)]
## The neon strips: [from, to, colour] on the floor along the walls, the partitions
## and the cabin (a straight-down camera sees a floor line, not a wall's face); each
## with its light (night_look.gd). The colours none of the signals': amber and blue
## (no red - the enemies'; no teal - the hero's; no violet).
const AMBER := Color(1.0, 0.62, 0.18)
const BLUE := Color(0.3, 0.45, 1.0)
const NEON: Array = [
	[Vector2(-12.6, -8.75), Vector2(-5.0, -8.75), AMBER],
	[Vector2(5.0, -8.75), Vector2(12.6, -8.75), AMBER],
	[Vector2(-12.75, -2.6), Vector2(-12.75, 1.6), BLUE],
	[Vector2(12.75, -2.6), Vector2(12.75, 1.6), BLUE],
	[Vector2(-5.85, -7.4), Vector2(-5.85, -4.6), BLUE],
	[Vector2(5.85, -7.4), Vector2(5.85, -4.6), BLUE],
	[Vector2(-5.85, -1.6), Vector2(-5.85, 1.2), AMBER],
	[Vector2(5.85, -1.6), Vector2(5.85, 1.2), AMBER],
	[Vector2(-3.0, -1.25), Vector2(3.0, -1.25), AMBER],
	[Vector2(-12.75, 3.0), Vector2(-12.75, 6.4), AMBER],
	[Vector2(12.75, 3.0), Vector2(12.75, 7.2), AMBER],
	[Vector2(-9.0, 8.75), Vector2(-3.0, 8.75), BLUE],
	[Vector2(3.0, 8.75), Vector2(9.0, 8.75), BLUE],
]
## [kit, centre, yaw] (yaw: the front from +Z; 90 turns it across).
const KITS: Array = [
	[&"office_cabin", Vector2(0.0, -3.5), 0.0],
	[&"office_desk_triple", Vector2(-9.4, -5.4), 0.0],
	[&"office_desk_triple", Vector2(-9.4, -0.5), 0.0],
	[&"office_desk_triple", Vector2(9.4, -5.4), 0.0],
	[&"office_desk_triple", Vector2(9.4, -0.5), 0.0],
	[&"office_glass", Vector2(-5.6, -6.0), 90.0],
	[&"office_glass", Vector2(-5.6, -0.2), 90.0],
	[&"office_glass", Vector2(5.6, -6.0), 90.0],
	[&"office_glass", Vector2(5.6, -0.2), 90.0],
	[&"office_table", Vector2(-6.6, 5.4), 0.0],
	[&"office_table", Vector2(6.6, 5.4), 0.0],
	[&"office_servers", Vector2(-8.4, -8.65), 0.0],
	[&"office_servers", Vector2(8.4, -8.65), 0.0],
	[&"office_cabinets", Vector2(-12.65, -4.2), 90.0],
	[&"office_cabinets", Vector2(12.65, -4.2), -90.0],
	[&"bureau_coolant", Vector2(-12.2, 7.9), 0.0],
	[&"bureau_cart", Vector2(12.1, 8.2), 0.0],
]


## The Night shift's office.
static func make() -> RoomLayout:
	var layout := PlaceRooms._base(SIZE, SPAWN, places())
	layout.id = ID
	layout.calm_floor = true
	layout.themes.assign([])
	PlaceRooms._things(layout, [
		[Rect2(-3.6, 2.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(2.4, 2.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array()
	PlaceRooms._ways(layout, [[Vector2(0.0, SIZE.y * 0.5), EntryPoint.KIND_DOOR]])
	layout.surface = RoomLayout.SURFACE_TILES
	layout.floor_patches = [{
		"rect": layout.bounds(), "surface": Offices.FLOOR_DEFAULT, "whole": true, "lift": Offices.FLOOR_LIFT,
	}] as Array[Dictionary]
	layout.floor_tint = Offices.FLOOR_TINT
	layout.neon = false
	layout.haze = 0.0
	layout.decals = [
		{"at": Vector2(-2.0, 5.6), "size": 1.4, "kind": "folders", "yaw": 25.0},
		{"at": Vector2(9.0, 3.6), "size": 1.2, "kind": "newspapers", "yaw": 70.0},
		{"at": Vector2(-9.0, -7.4), "size": 1.3, "kind": "t3_forms", "yaw": 10.0},
	] as Array[Dictionary]
	PropScale.grow(layout)
	return layout


## Every enemy place of the room (its enemy spawns too).
static func places() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for squad: Array in SQUADS:
		for at: Vector2 in squad:
			out.append(at)
	out.append_array(TYPISTS)
	out.append_array(COURIERS)
	return out
