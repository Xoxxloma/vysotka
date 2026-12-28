## Tier 3's own forms (docs/levels/tier3.md §1), laid as WorkshopRooms lays the workshops' and set as the
## institution by Offices.dress (t3_<form>): the department's hall, the archive, the reception, the meeting hall.
## Things stand flush with a wall, or leave a narrow way (NARROW) or a full way - never a trap-sized gap.
class_name OfficeRooms
extends RefCounted

const DEPT_HALL := &"dept_hall"
const ARCHIVE := &"archive"
const RECEPTION := &"reception"
const MEETING_HALL := &"meeting_hall"
const IDS: Array[StringName] = [DEPT_HALL, ARCHIVE, RECEPTION, MEETING_HALL]
## The Kadrovik's hall «t3_boss_hall» (§8яэ.4): his room only, never in IDS. His desk by the far wall,
## his body 0.7 m off it - no way round behind him for the hero.
const BOSS_HALL := &"boss_hall"
const BOSS_HALL_ID := &"t3_boss_hall"
const BOSS_DESK := Vector2(0.0, -6.9)
## All his places there: [the seat, the way he faces, the desk's side leg at his right hand] - the first by the far
## wall, one by each side wall as near to it, its side leg flush with the wall's far column, clear of the clerks' door.
const BOSS_DESKS: Array[Array] = [
	[BOSS_DESK, Vector2(0.0, 1.0), false],
	[Vector2(-9.9, -2.1), Vector2(1.0, 0.0), false],
	[Vector2(9.9, -2.1), Vector2(-1.0, 0.0), true],
]
## The west edge of every one's shaft at the far wall (a full way off the east wall).
const SHAFT_X := 6.5
## The narrow way against «Отдел»'s threes, and the full way.
const NARROW := Vector2(1.8, 2.2)
const WAY := 2.5
## The open floor the nomenklatura's pinball needs, in the rooms it is met in - its rect in each (before the mirror).
const PINBALL := Vector2(10.0, 8.0)
const PINBALL_FLOOR: Dictionary[StringName, Rect2] = {
	DEPT_HALL: Rect2(-5.9, 1.0, 11.8, 8.0),
	ARCHIVE: Rect2(-5.2, -3.9, 10.4, 8.0),
	MEETING_HALL: Rect2(-10.5, -5.0, 21.0, 10.0),
}
## The institution's own kits (office_*): a cover where the furniture breaks (furniture_breaks), whatever their kit says.
const OFFICE_KIT := "kit:office_"


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match id:
		ARCHIVE:
			layout = _archive()
		RECEPTION:
			layout = _reception()
		MEETING_HALL:
			layout = _meeting_hall()
		BOSS_HALL:
			layout = _boss_hall()
		_:
			layout = _dept_hall()
	layout.id = id
	layout.calm_floor = true
	layout.shaft = Rect2(Vector2(SHAFT_X, -layout.size.y * 0.5), PlaceKit.SHAFT_SIZE)
	layout.doors = PlaceKit.door_places(layout)
	layout.doors = PlaceKit.three_doors(layout)
	if id == BOSS_HALL:
		# The way on (the first door) off the desk by the far wall, that stands after its Kadrovik.
		layout.doors = PackedVector2Array([layout.doors[2], layout.doors[1], layout.doors[0]])
	if mirrored:
		PlaceKit.mirror(layout)
	PropScale.grow(layout)
	return layout


## True when the furniture of `layout` breaks in a fight: a tier 3 place but the Kadrovik's hall (his own fight).
## The chief's pinball breaks the tables by the walls (Breakables.charge_through) and bounces off the wall behind.
static func furniture_breaks(layout: RoomLayout) -> bool:
	if layout == null or TierDef.dress_of_place(layout.id) != TierDef.OFFICE_DRESS:
		return false
	return layout.id != BOSS_HALL_ID


## Every institution kit in `layout` that bore becomes a cover (broken by blows, throws, charges; Breakables
## softens it further); columns and hazards bear. Nothing where furniture_breaks is false.
static func soften(layout: RoomLayout) -> void:
	if not furniture_breaks(layout):
		return
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)).begins_with(OFFICE_KIT) and layout.obstacle_break(index) == RoomLayout.BREAK_BEARING:
			layout.obstacle_breaks[index] = RoomLayout.BREAK_COVER


## 1.1: the head's office 6 x 4 in the middle, a ring of 5 m round it; the night shift's chairs west and a triple of desks
## east within 5.5 m of the side doors' axis (cover), 2 m off the side walls; two columns by the near wall, a glass partition
## flush with each side wall (covers that break).
static func _dept_hall() -> RoomLayout:
	var layout := PlaceKit.blank(Vector2(26.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-6.0, -6.5), Vector2(4.5, -5.0), Vector2(-6.0, 2.0),
		Vector2(6.0, 2.0), Vector2(-9.5, -1.8), Vector2(9.5, -1.8),
	] as Array[Vector2])
	PlaceKit.add_things(layout, [
		[Rect2(-7.2, 5.2, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(6.0, 5.2, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	PlaceKit.add_kits(layout, [
		[&"office_cabin", Vector2(0.0, -1.0), 0.0],
		[&"office_night_shift", Vector2(-9.5, -4.0), 0.0],
		[&"office_desk_triple", Vector2(9.5, 0.4), 0.0],
		[&"office_glass", Vector2(-11.5, 5.525), 0.0],
		[&"office_glass", Vector2(11.5, 5.525), 0.0],
		# By the walls: the overtime's sleep pods (east, a narrow way of 2 m to the shaft), the chip copier
		# (the north-west corner), the chip vault and a neural chair by the far wall outside the courier's ring.
		[&"bureau_pods", Vector2(12.3, -7.55), 90.0],
		[&"bureau_chip_copier", Vector2(-12.35, -7.875), 0.0],
		[&"bureau_chip_vault", Vector2(-7.2, -8.375), 0.0],
		[&"bureau_neural", Vector2(5.75, -8.275), 0.0],
	])
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", Vector2(-8.0, -8.98), 0.0],
		[&"wall_portraits", Vector2(-12.98, 6.6), -90.0],
		[&"loudspeaker", Vector2(12.98, -4.6), 90.0],
		[&"bureau_screens", Vector2(-12.98, -5.0), -90.0],
		[&"bureau_wreck", Vector2(-9.5, 7.8), 30.0],
	])
	PlaceKit.set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-13.0, 3.2)],
		[RoomLayout.HAZARD_PIPE, Vector2(13.0, 3.2)],
		[RoomLayout.HAZARD_BARREL, Vector2(-5.5, -6.8)],
	])
	PlaceKit.set_ways(layout, [
		[Vector2(-13.0, -1.8), RoomLayout.ENTRY_DOOR],
		[Vector2(13.0, -1.8), RoomLayout.ENTRY_DOOR],
		[Vector2(-13.0, 7.2), RoomLayout.ENTRY_DOOR],
		[Vector2(-9.5, -9.0), RoomLayout.ENTRY_VENT],
	])
	_lamps(layout, [Vector2(-9.5, -1.8), Vector2(9.5, -1.8), Vector2(-5.0, -5.0), Vector2(5.0, 3.0), Vector2(0.0, 4.0)])
	_marks(layout, [
		["t3_zone", Vector2(0.0, -7.4), 1.8, 0.0],
		["t3_forms", Vector2(-7.0, -1.5), 1.4, 20.0],
		["t3_tracks", Vector2(9.8, 4.2), 2.2, 90.0],
		["t3_tray", Vector2(-2.0, 4.6), 1.3, 0.0],
	])
	return layout


## 1.9: the compact shelving's columns (1.2 wide, 2.5 m aisles), the inner pair whole (the reading room's
## east and west), the outer ones broken by a cross aisle (the ways in from the side walls); the reading room's
## north and south shelves along it, 1.8 m off the inner columns, its south corners open.
static func _archive() -> RoomLayout:
	var layout := PlaceKit.blank(Vector2(28.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-7.65, -3.0), Vector2(7.65, 2.0), Vector2(-11.35, 3.0),
		Vector2(11.35, -3.0), Vector2(-3.0, 0.0), Vector2(3.0, -7.4),
	] as Array[Vector2])
	PlaceKit.add_things(layout, [])
	var kits: Array = [
		[&"office_shelf", Vector2(-1.15, -5.4), 0.0],
		[&"bureau_chip_catalogue", Vector2(0.3, 4.675), 0.0],
		[&"bureau_auto_typist", Vector2(2.65, 4.625), 0.0],
		# The electronic archive's servers flush with the far wall's west end.
		[&"office_servers", Vector2(-12.8, -8.7), 0.0],
	]
	for side: float in [-1.0, 1.0]:
		# The inner column: 4.5 + 4.5 m from the north end; the memory banks round the reading room.
		kits.append([&"office_memory", Vector2(side * 5.8, -3.5), 90.0])
		kits.append([&"office_memory", Vector2(side * 5.8, 1.0), 90.0])
		# The outer two broken by the cross aisle (z -1.25 .. 1.25).
		for x: float in [9.5, 13.2]:
			kits.append([&"office_shelf", Vector2(side * x, -3.5), 90.0])
			if side < 0.0 or x < 13.0:
				kits.append([&"office_shelf", Vector2(side * x, 3.5), 90.0])
	# By the wall: the stamping robot east of the shaft.
	kits.append([&"bureau_stamp", Vector2(11.325, -8.2), 0.0])
	PlaceKit.add_kits(layout, kits)
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", Vector2(-9.0, -8.98), 0.0],
		[&"loudspeaker", Vector2(-13.98, 7.4 - 1.6), -90.0],
		[&"bureau_dock", Vector2(13.98, 6.2), 90.0],
		[&"bureau_wreck", Vector2(3.5, 7.2), -25.0],
	])
	PlaceKit.set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-10.6, -9.0)],
		[RoomLayout.HAZARD_PIPE, Vector2(9.0, 9.0)],
		[RoomLayout.HAZARD_BARREL, Vector2(11.2, 7.3)],
	])
	PlaceKit.set_ways(layout, [
		[Vector2(-14.0, 0.0), RoomLayout.ENTRY_DOOR],
		[Vector2(14.0, 0.0), RoomLayout.ENTRY_DOOR],
		[Vector2(-7.65, -9.0), RoomLayout.ENTRY_VENT],
		[Vector2(-14.0, 7.4), RoomLayout.ENTRY_DOOR],
	])
	_lamps(layout, [Vector2(0.0, 0.0), Vector2(-7.65, -2.0), Vector2(7.65, 2.0), Vector2(-11.35, 0.0), Vector2(11.35, 0.0)], 4.0)
	_floor(layout, "linoleum")
	_marks(layout, [
		["t3_tracks", Vector2(-11.5, 0.0), 2.2, 0.0],
		["t3_tray", Vector2(-3.0, -7.6), 1.3, 0.0],
		["t3_forms", Vector2(2.0, -1.5), 1.3, -30.0],
	])
	return layout


## 1.2: the wall of windows across the hall at z 0 (two windows a side, 2.2 m between them in the middle,
## 4.9 m ways at the side walls: the wide come round); the staff's triples north of it (a narrow way to it),
## the visitors' benches south (a full way to it), a glass partition flush with each side wall by the near one;
## no nomenklatura here (§8ях.3).
static func _reception() -> RoomLayout:
	var layout := PlaceKit.blank(Vector2(24.0, 16.0), Vector2(0.0, 6.6), [
		Vector2(-2.0, -5.5), Vector2(2.5, -6.0), Vector2(-10.5, -2.0),
		Vector2(10.5, -2.0), Vector2(-10.0, 3.0), Vector2(9.5, 3.5),
	] as Array[Vector2])
	PlaceKit.add_things(layout, [])
	var kits: Array = []
	for side: float in [-1.0, 1.0]:
		for x: float in [2.1, 6.1]:
			kits.append([&"office_window", Vector2(side * x, 0.0), 0.0])
		kits.append([&"office_desk_triple", Vector2(side * 5.2, -3.6), 0.0])
		kits.append([&"office_glass", Vector2(side * 10.5, 5.025), 0.0])
	kits.append([&"bureau_scan_bench", Vector2(4.4, 2.85), 0.0])
	kits.append([&"office_bench", Vector2(-5.0, 7.7), 180.0])
	# By the east wall: the ticket kiosk at the visitors' glass (north of it), the implant attestation terminal by the shaft.
	kits.append([&"bureau_kiosk", Vector2(11.725, 4.025), 90.0])
	kits.append([&"bureau_sedative", Vector2(11.45, 4.6), 90.0])
	kits.append([&"bureau_terminal", Vector2(11.6, -7.2), 90.0])
	# The parcel locker by the west wall flush with the visitors' glass (north of it), as the kiosk by the east one
	# (by the kiosk itself it left 0.55 m to the glass - a trap gap).
	kits.append([&"bureau_locker", Vector2(-11.65, 4.125), -90.0])
	PlaceKit.add_kits(layout, kits)
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", Vector2(-7.0, -7.98), 0.0],
		[&"wall_portraits", Vector2(-11.98, -5.6), -90.0],
		[&"loudspeaker", Vector2(11.98, 3.0), 90.0],
		[&"bureau_screens", Vector2(-5.5, -7.98), 0.0],
		[&"bureau_dock", Vector2(-11.98, 1.5), -90.0],
	])
	PlaceKit.set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-12.0, -6.4)],
		[RoomLayout.HAZARD_PIPE, Vector2(12.0, 1.6)],
		[RoomLayout.HAZARD_BARREL, Vector2(-6.0, 5.6)],
	])
	PlaceKit.set_ways(layout, [
		[Vector2(-12.0, -3.6), RoomLayout.ENTRY_DOOR],
		[Vector2(12.0, -3.6), RoomLayout.ENTRY_DOOR],
		[Vector2(-12.0, 6.6), RoomLayout.ENTRY_DOOR],
		[Vector2(-9.5, -8.0), RoomLayout.ENTRY_VENT],
	])
	_lamps(layout, [Vector2(-5.2, -3.6), Vector2(5.2, -3.6), Vector2(-5.6, 4.0), Vector2(5.6, 4.0), Vector2(0.0, -2.0)])
	_floor(layout, "concrete")
	_marks(layout, [
		["t3_zone", Vector2(-2.1, 1.4), 1.7, 0.0],
		["t3_zone", Vector2(2.1, 1.4), 1.7, 0.0],
		["t3_stamps", Vector2(-5.2, -1.4), 1.3, 15.0],
		["t3_forms", Vector2(7.2, 2.0), 1.3, 40.0],
	])
	return layout


## 1.3: the table off the centre, its bar flush with the far wall west of the axis; columns flush with the side
## walls (a pair by the bar's south, a pair in the near corners). The speaker's tribune and the house's plan beside the
## table; by the near wall the secretaries' desks behind a glass partition (its groups: hall_sets.gd). The floor between is
## open wall to wall for the chief's pinball (PINBALL_FLOOR); an ordinary fight has the delegates' chairs on it
## and the house's plan on a table (RoomLayout.fight_kits).
static func _meeting_hall() -> RoomLayout:
	var layout := PlaceKit.blank(Vector2(24.0, 16.0), Vector2(0.0, 6.6), [
		Vector2(-6.0, -4.2), Vector2(5.0, -6.8), Vector2(-9.0, 1.0),
		Vector2(7.0, 1.0), Vector2(-1.5, 5.4), Vector2(5.0, 4.2),
	] as Array[Vector2])
	PlaceKit.add_things(layout, [
		[Rect2(-12.0, -2.9, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(10.8, -2.9, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(-12.0, 6.8, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(10.8, 6.8, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	PlaceKit.add_kits(layout, [
		# The table's bar flush with the far wall, no leg: two sections west of the second door place (-3.5, its
		# doorway Door.WIDTH) and clear of the vent's mouth - a third would stand on the easter's doorway.
		[&"bureau_holo_table", Vector2(-6.55, -7.55), 0.0],
		[&"bureau_plug_chair", Vector2(-7.6, -6.55), 172.0],
		[&"bureau_plug_chair", Vector2(-6.6, -6.55), 180.0],
		[&"bureau_plug_chair", Vector2(-5.6, -6.55), 190.0],
		# The coolant in the north-east corner, off the pinball's floor.
		[&"bureau_coolant", Vector2(11.25, -7.05), 0.0],
		[&"office_tribune", Vector2(-4.5, -5.25), 0.0],
		[&"office_plan", Vector2(-0.6, -5.5), 0.0],
		# The secretaries by the near wall.
		[&"office_desk_triple", Vector2(5.5, 6.7), 180.0],
		[&"office_glass", Vector2(7.125, 6.5), 90.0],
	])
	layout.fight_kits = [
		[&"office_delegates", Vector2(-4.6, -0.6), 0.0],
		# The long holographic table, the delegates' chairs plugged in along it.
		[&"bureau_holo_table", Vector2(1.725, -0.8), 0.0],
		[&"bureau_holo_table", Vector2(4.975, -0.8), 0.0],
		[&"bureau_plug_chair", Vector2(1.35, -1.75), 0.0],
		[&"bureau_plug_chair", Vector2(2.35, -1.75), -8.0],
		[&"bureau_plug_chair", Vector2(3.35, -1.75), 6.0],
		[&"bureau_plug_chair", Vector2(3.35, 0.15), 180.0],
		[&"bureau_plug_chair", Vector2(4.35, 0.15), 171.0],
		[&"bureau_plug_chair", Vector2(5.35, 0.15), 195.0],
	]
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", Vector2(-7.0, -7.98), 0.0],
		[&"wall_portraits", Vector2(-11.98, 3.0), -90.0],
		[&"loudspeaker", Vector2(11.98, -6.0), 90.0],
	])
	PlaceKit.set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-12.0, -6.0)],
		[RoomLayout.HAZARD_PIPE, Vector2(12.0, 4.0)],
		[RoomLayout.HAZARD_BARREL, Vector2(-9.5, 6.0)],
	])
	PlaceKit.set_ways(layout, [
		[Vector2(-12.0, 1.0), RoomLayout.ENTRY_DOOR],
		[Vector2(12.0, 1.0), RoomLayout.ENTRY_DOOR],
		[Vector2(-12.0, 4.5), RoomLayout.ENTRY_DOOR],
		[Vector2(-10.6, -8.0), RoomLayout.ENTRY_VENT],
	])
	_lamps(layout, [Vector2(-5.5, -6.0), Vector2(-8.5, 1.0), Vector2(-0.5, 1.5), Vector2(6.0, 4.0), Vector2(2.0, 4.0)])
	return layout


## The Kadrovik's hall: his desks (BOSS_DESKS: the boss's own, no things of the room) - by the far wall between
## its filing cabinets and by the side walls; the floor before them open (his stamps, his line, his archive); a column flush with each
## side wall north and south, the waiting benches by the near wall.
static func _boss_hall() -> RoomLayout:
	var layout := PlaceKit.blank(Vector2(24.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-8.0, -6.0), Vector2(8.0, -6.0), Vector2(-9.0, 3.0),
		Vector2(9.0, 3.0), Vector2(-5.0, 6.0), Vector2(5.0, 6.0),
	] as Array[Vector2])
	PlaceKit.add_things(layout, [
		[Rect2(-12.0, -5.0, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(10.8, -5.0, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(-12.0, 4.0, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(10.8, 4.0, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	PlaceKit.add_kits(layout, [
		[&"office_cabinets", Vector2(-4.0, -8.7), 0.0],
		[&"office_cabinets", Vector2(4.0, -8.7), 0.0],
		[&"office_bench", Vector2(-6.0, 8.7), 180.0],
		[&"office_bench", Vector2(6.0, 8.7), 180.0],
	])
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", Vector2(-8.0, -8.98), 0.0],
		[&"wall_portraits", Vector2(-11.98, 0.0), -90.0],
		[&"loudspeaker", Vector2(11.98, -2.0), 90.0],
	])
	PlaceKit.set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-12.0, -7.0)],
		[RoomLayout.HAZARD_PIPE, Vector2(12.0, 6.5)],
	])
	PlaceKit.set_ways(layout, [
		[Vector2(-12.0, 1.5), RoomLayout.ENTRY_DOOR],
		[Vector2(12.0, 1.5), RoomLayout.ENTRY_DOOR],
		[Vector2(-12.0, 6.5), RoomLayout.ENTRY_DOOR],
		[Vector2(10.0, -9.0), RoomLayout.ENTRY_VENT],
	])
	_lamps(layout, [Vector2(0.0, -5.5), Vector2(0.0, 1.5), Vector2(-7.0, -4.0), Vector2(7.0, -4.0), Vector2(-6.0, 4.0), Vector2(6.0, 4.0)])
	return layout


## The floor's marks of tier 3: [kind (RoomKit.DECALS), at, size, yaw].
static func _marks(layout: RoomLayout, marks: Array) -> void:
	for mark: Array in marks:
		layout.decals.append({"kind": mark[0], "at": mark[1], "size": float(mark[2]), "yaw": float(mark[3])})


## tier3.md §4: the institution's light - even ceiling panels, softer than the workshops' lamps; their cold
## neutral white is the institution's dress's (Offices.redress).
static func _lamps(layout: RoomLayout, spots: Array[Vector2], energy: float = 4.5) -> void:
	for at in spots:
		layout.decor.append({"kind": "lamp", "at": at, "height": 3.0, "energy": energy, "angle": 62.0})
	layout.surface = RoomLayout.SURFACE_TILES
	layout.neon = false
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [] as Array[Dictionary]


## The room's own floor wall to wall (a PlaceLook surface): the institution's dress keeps it (Offices.redress),
## a room without one gets the dress's parquet.
static func _floor(layout: RoomLayout, surface: String) -> void:
	layout.floor_patches = [{"rect": layout.bounds(), "surface": surface, "whole": true}] as Array[Dictionary]
