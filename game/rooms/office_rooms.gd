## Task 71 S11 (docs/levels/tier3.md §1; the critic's plan .logs/critic/t71/plan.md,
## S11): tier 3's own four forms, laid as WorkshopRooms lays the workshops' (their
## things, ways in, hazards; the shaft, the fork's three doors, the mirror) and set
## as the institution by Offices.make (t3_<form>). Old props and grey stand-ins
## only (the author, 17 Dec: «окружение либо из старых пропов либо пока на
## заглушках, генерить его будем позже»): the kits office_* (game/rooms/kits),
## their grey boxes named Stub* - «заглушка» till the tier's own models come.
## - the department's open hall (1.1, 26 x 18): the head's glass office in the
##   middle, the open ring round it (the courier's ring, the nomenklatura's
##   pinball off the walls and the office), the triples of desks west and east,
##   a narrow way of 2 m between them and the side walls (against «Отдел»'s threes);
## - the archive (1.9, 28 x 18): columns of compact shelving north to south, 2.5 m
##   aisles (tier3.md's 2.4 grown to R-55's way), the reading room in the middle (10.4 x 8 open: the pinball), shut
##   east and west by whole columns, north and south by shelves along it - its
##   corners narrow ways of 1.8 m;
## - the reception (1.2, 24 x 16): the wall of windows across the hall (4.9 m ways at
##   the side walls, a narrow way of 2.2 m in its middle), the visitors' benches
##   south, the staff's triples north; no nomenklatura (§8ях.3);
## - the meeting hall (1.3, 24 x 16): the table flush with the far wall west of the
##   axis (task 73.4: no leg), the open floor 21 x 10 (the pinball off the walls -
##   the room of «Начальник отдела», S8).
## Between things and walls: flush (under 0.5 m), a narrow way (1.8-2.2 m, the
## critic: against the threes) or a way (2.5 m and more) - no gap of a trap (R-55).
## Task 73.3 (the author: «все шкафы и остальное сделать разрушаемыми ... и кажется
## что нужно чуть меньше пропов»): a quarter fewer things in the hall, the archive
## and the reception (the middle first), and the institution's furniture breaks in
## a fight (soften; Breakable.soften) - the columns, the walls and the doors bear.
## Task 74 (the author: «я не вижу киберпанка кроме пневмопочты»): tier 3's own
## models (assets/props/tier3) - the stand-ins swapped (the desks, the cabinets,
## the windows, the archive's inner columns the memory banks) and the machine by
## the walls, 2-4 a room, the middle no fuller (bureau_*: obstacles flush with a
## wall, covers that break like the furniture; on the walls and the floor decor);
## the floor's marks (PlaceLook.DECALS t3_*).
class_name OfficeRooms
extends RefCounted

const DEPT_HALL := &"dept_hall"
const ARCHIVE := &"archive"
const RECEPTION := &"reception"
const MEETING_HALL := &"meeting_hall"
const IDS: Array[StringName] = [DEPT_HALL, ARCHIVE, RECEPTION, MEETING_HALL]
## Task 72 (design.md §8яэ.4): the Kadrovik's hall «t3_boss_hall», 24 x 18 - tier
## 3's boss's room only (never in IDS: no other room draws it); his desk's seat - task
## 75.4 (the author: «мы обсуждали что он будет стоять у стены»): by the far wall, his
## body (1.4) 0.7 m off it - no way round behind him for the hero (0.8 m).
const BOSS_HALL := &"boss_hall"
const BOSS_HALL_ID := &"t3_boss_hall"
const BOSS_DESK := Vector2(0.0, -6.9)
## The west edge of each one's shaft at the far wall (a full way off the east wall).
const SHAFT_X: Dictionary[StringName, float] = {DEPT_HALL: 6.5, ARCHIVE: 6.5, RECEPTION: 6.5, MEETING_HALL: 6.5, BOSS_HALL: 6.5}
## The narrow way the critic asks for against the threes (m), and R-55's full way.
const NARROW := Vector2(1.8, 2.2)
const WAY := 2.5
## The open floor the nomenklatura's pinball needs (the critic: from 10 x 8 m), in
## the rooms it is met in - the rect of it in each (before the mirror).
const PINBALL := Vector2(10.0, 8.0)
const PINBALL_FLOOR: Dictionary[StringName, Rect2] = {
	DEPT_HALL: Rect2(-5.9, 1.0, 11.8, 8.0),
	ARCHIVE: Rect2(-5.2, -3.9, 10.4, 8.0),
	MEETING_HALL: Rect2(-10.5, -4.8, 21.0, 10.0),
}
## Task 73.3: the institution's own kits (office_*) - a cover where the furniture
## breaks (furniture_breaks), whatever their kit says.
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
	layout.shaft = Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), PlaceRooms.SHAFT_SIZE)
	layout.doors = RoomTemplates._door_places(layout)
	layout.doors = PlaceRooms._three_doors(layout)
	if mirrored:
		PlaceRooms._mirror(layout)
	PropScale.grow(layout)
	return layout


## Task 73.3: true when the furniture of `layout` breaks in a fight - a place of
## tier 3 but the Kadrovik's hall (his own fight). Task 73.4 (the lead: «места в бою
## становилось больше»): the chief's room's too - his pinball breaks the tables by the
## walls (Breakables.charge_through) and bounces off the wall behind them.
static func furniture_breaks(layout: RoomLayout) -> bool:
	if not Offices.on(layout):
		return false
	return layout.id != BOSS_HALL_ID


## Task 73.3: every kit of the institution's in `layout` that bore is a cover
## (broken by blows, throws, charges; Breakables softens it further); the
## columns and the hazards as they were. Nothing where furniture_breaks is false.
static func soften(layout: RoomLayout) -> void:
	if not furniture_breaks(layout):
		return
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)).begins_with(OFFICE_KIT) and layout.obstacle_break(index) == RoomLayout.BREAK_BEARING:
			layout.obstacle_breaks[index] = RoomLayout.BREAK_COVER


## 1.1: the head's office 6 x 4 in the middle, a ring of 5 m round it; a triple of
## desks a side (73.3: one a side less - the west's south, the east's north gone,
## the two left 0.6 m nearer the side doors' axis: cover within 5.5 m), 2 m off
## the side walls; two columns by the
## near wall, a glass partition flush with each side wall (covers that break).
static func _dept_hall() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(26.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-6.0, -6.5), Vector2(4.5, -5.0), Vector2(-6.0, 2.0),
		Vector2(6.0, 2.0), Vector2(-9.5, -1.8), Vector2(9.5, -1.8),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		[Rect2(-7.2, 5.2, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(6.0, 5.2, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	PlaceRooms._kits(layout, [
		[&"office_cabin", Vector2(0.0, -1.0), 0.0],
		[&"office_desk_triple", Vector2(-9.5, -4.0), 0.0],
		[&"office_desk_triple", Vector2(9.5, 0.4), 0.0],
		[&"office_glass", Vector2(-11.5, 5.525), 0.0],
		[&"office_glass", Vector2(11.5, 5.525), 0.0],
		# Task 74, by the walls: the overtime's sleep pods (east, a narrow way of
		# 2 m to the shaft), the coolant (the north-west corner), two neural chairs
		# by the far wall outside the courier's ring.
		[&"bureau_pods", Vector2(12.3, -7.55), 90.0],
		[&"bureau_coolant", Vector2(-12.25, -8.05), 0.0],
		[&"bureau_neural", Vector2(-7.15, -8.275), 0.0],
		[&"bureau_neural", Vector2(5.75, -8.275), 0.0],
	])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-8.0, -8.98), 0.0],
		[&"wall_portraits", Vector2(-12.98, 6.6), -90.0],
		[&"loudspeaker", Vector2(12.98, -4.6), 90.0],
		[&"bureau_screens", Vector2(-12.98, -5.0), -90.0],
		[&"bureau_wreck", Vector2(-9.5, 7.8), 30.0],
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-13.0, 3.2)],
		[EnvTarget.KIND_PIPE, Vector2(13.0, 3.2)],
		[EnvTarget.KIND_BARREL, Vector2(-5.5, -6.8)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-13.0, -1.8), EntryPoint.KIND_DOOR],
		[Vector2(13.0, -1.8), EntryPoint.KIND_DOOR],
		[Vector2(-13.0, 7.2), EntryPoint.KIND_DOOR],
		[Vector2(-9.5, -9.0), EntryPoint.KIND_VENT],
	])
	_lamps(layout, [Vector2(-9.5, -1.8), Vector2(9.5, -1.8), Vector2(-5.0, -5.0), Vector2(5.0, 3.0), Vector2(0.0, 4.0)])
	_marks(layout, [
		["t3_zone", Vector2(0.0, -7.4), 1.8, 0.0],
		["t3_forms", Vector2(-7.0, -1.5), 1.4, 20.0],
		["t3_tracks", Vector2(9.8, 4.2), 2.2, 90.0],
		["t3_tray", Vector2(-2.0, 4.6), 1.3, 0.0],
	])
	return layout


## 1.9: the compact shelving's columns (1.2 wide, 2.5 m aisles), the inner pair
## whole (the reading room's east and west), the outer ones broken by a cross aisle
## (the ways in from the side walls); the reading room's north and south shelves
## along it, 1.8 m off the inner columns. 73.3: the short ones of the reading room
## and of the inner columns gone (its south corners open), the east's outer south.
static func _archive() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(28.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-7.65, -3.0), Vector2(7.65, 2.0), Vector2(-11.35, 3.0),
		Vector2(11.35, -3.0), Vector2(-3.0, 0.0), Vector2(3.0, -7.4),
	] as Array[Vector2])
	PlaceRooms._things(layout, [])
	var kits: Array = [
		[&"office_shelf", Vector2(-1.15, -5.4), 0.0],
		[&"office_shelf", Vector2(1.15, 4.7), 180.0],
		# The electronic archive's servers flush with the far wall's west end.
		[&"office_servers", Vector2(-12.8, -8.7), 0.0],
	]
	for side: float in [-1.0, 1.0]:
		# The inner column: 4.5 + 4.5 m from the north end - task 74: the memory
		# banks round the reading room (the archivist's arm over some).
		kits.append([&"office_memory", Vector2(side * 5.8, -3.5), 90.0])
		kits.append([&"office_memory", Vector2(side * 5.8, 1.0), 90.0])
		# The outer two broken by the cross aisle (z -1.25 .. 1.25).
		for x: float in [9.5, 13.2]:
			kits.append([&"office_shelf", Vector2(side * x, -3.5), 90.0])
			if side < 0.0 or x < 13.0:
				kits.append([&"office_shelf", Vector2(side * x, 3.5), 90.0])
	# Task 74, by the walls: the stamping robot east of the shaft, the paper
	# disposer where the east's outer south column was (a way of 2.5 m to the next).
	kits.append([&"bureau_stamp", Vector2(11.325, -8.2), 0.0])
	kits.append([&"bureau_disposer", Vector2(13.325, 3.05), 90.0])
	PlaceRooms._kits(layout, kits)
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-9.0, -8.98), 0.0],
		[&"loudspeaker", Vector2(-13.98, 7.4 - 1.6), -90.0],
		[&"bureau_dock", Vector2(13.98, 6.2), 90.0],
		[&"bureau_wreck", Vector2(3.5, 7.2), -25.0],
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-10.6, -9.0)],
		[EnvTarget.KIND_PIPE, Vector2(9.0, 9.0)],
		[EnvTarget.KIND_BARREL, Vector2(11.2, 7.3)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-14.0, 0.0), EntryPoint.KIND_DOOR],
		[Vector2(14.0, 0.0), EntryPoint.KIND_DOOR],
		[Vector2(-7.65, -9.0), EntryPoint.KIND_VENT],
		[Vector2(-14.0, 7.4), EntryPoint.KIND_DOOR],
	])
	_lamps(layout, [Vector2(0.0, 0.0), Vector2(-7.65, -2.0), Vector2(7.65, 2.0), Vector2(-11.35, 0.0), Vector2(11.35, 0.0)], 4.0)
	_marks(layout, [
		["t3_tracks", Vector2(-11.5, 0.0), 2.2, 0.0],
		["t3_tray", Vector2(-3.0, -7.6), 1.3, 0.0],
		["t3_forms", Vector2(2.0, -1.5), 1.3, -30.0],
	])
	return layout


## 1.2: the wall of windows across the hall at z 0 (two windows a side, 2.2 m
## between them in the middle, 4.9 m ways at the side walls: the wide come round;
## 73.3: the middle one of three gone, and the outer bench a side); the staff's triples
## north of it (a narrow way to it), the visitors' benches south (a full way to
## it), a glass partition flush with each side wall by the near one.
static func _reception() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(24.0, 16.0), Vector2(0.0, 6.6), [
		Vector2(-2.0, -5.5), Vector2(2.5, -6.0), Vector2(-10.5, -2.0),
		Vector2(10.5, -2.0), Vector2(-10.0, 3.0), Vector2(9.5, 3.5),
	] as Array[Vector2])
	PlaceRooms._things(layout, [])
	var kits: Array = []
	for side: float in [-1.0, 1.0]:
		for x: float in [2.1, 6.1]:
			kits.append([&"office_window", Vector2(side * x, 0.0), 0.0])
		kits.append([&"office_desk_triple", Vector2(side * 5.2, -3.6), 0.0])
		kits.append([&"office_bench", Vector2(side * 4.4, 3.15), 0.0])
		kits.append([&"office_glass", Vector2(side * 10.5, 5.025), 0.0])
	# Task 74, by the east wall: the ticket kiosk at the visitors' glass (north of it), the
	# implant attestation terminal by the shaft.
	kits.append([&"bureau_kiosk", Vector2(11.725, 4.625), 90.0])
	kits.append([&"bureau_terminal", Vector2(11.6, -7.2), 90.0])
	# Task 77.6c: the parcel locker by the west wall flush with the visitors' glass (north of
	# it), as the kiosk by the east one (by the kiosk itself it left 0.55 m to the glass, R-55).
	kits.append([&"bureau_locker", Vector2(-11.65, 4.125), -90.0])
	PlaceRooms._kits(layout, kits)
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-7.0, -7.98), 0.0],
		[&"wall_portraits", Vector2(-11.98, -5.6), -90.0],
		[&"loudspeaker", Vector2(11.98, 3.0), 90.0],
		[&"bureau_screens", Vector2(-5.5, -7.98), 0.0],
		[&"bureau_dock", Vector2(-11.98, 1.5), -90.0],
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-12.0, -6.4)],
		[EnvTarget.KIND_PIPE, Vector2(12.0, 1.6)],
		[EnvTarget.KIND_BARREL, Vector2(-6.0, 5.6)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-12.0, -3.6), EntryPoint.KIND_DOOR],
		[Vector2(12.0, -3.6), EntryPoint.KIND_DOOR],
		[Vector2(-12.0, 6.6), EntryPoint.KIND_DOOR],
		[Vector2(-9.5, -8.0), EntryPoint.KIND_VENT],
	])
	_lamps(layout, [Vector2(-5.2, -3.6), Vector2(5.2, -3.6), Vector2(-5.6, 4.0), Vector2(5.6, 4.0), Vector2(0.0, -2.0)])
	_marks(layout, [
		["t3_zone", Vector2(-2.1, 1.4), 1.7, 0.0],
		["t3_zone", Vector2(2.1, 1.4), 1.7, 0.0],
		["t3_stamps", Vector2(-5.2, -1.4), 1.3, 15.0],
		["t3_forms", Vector2(7.2, 2.0), 1.3, 40.0],
	])
	return layout


## 1.3 (S8, the lead: «длинный стол не в центре»): the T of the table west of the
## axis - its bar of three sections 2.5 m off the far wall (2.6 m off the west
## one), its leg of three 5.4 m off the west wall; columns flush with the side
## walls (a pair by the bar's south, a pair in the near corners), two benches of the
## waiting by the near wall (covers that break). East of the leg its open floor
## (PINBALL_FLOOR: the chief's pinball off the walls and the table).
static func _meeting_hall() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(24.0, 16.0), Vector2(0.0, 6.6), [
		Vector2(-6.0, -4.2), Vector2(5.0, -6.8), Vector2(-9.0, 1.0),
		Vector2(7.0, 1.0), Vector2(-2.5, 5.0), Vector2(5.0, 5.0),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		[Rect2(-12.0, -2.9, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(10.8, -2.9, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-12.0, 6.8, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(10.8, 6.8, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	PlaceRooms._kits(layout, [
		# Task 73.4 (the author: «стол из его комнаты либо убрать либо расставить по
		# стенам»): the table's bar flush with the far wall, its leg gone.
		# Task 90 (the author: «вход в секретную локацию оказался ЗА СТОЛОМ»): two of
		# them, west of the second door place (-3.5, its doorway Door.WIDTH) and clear of
		# the vent's mouth - the third stood on that doorway (the easter's door, a fork's).
		[&"office_table", Vector2(-8.8, -6.9), 0.0],
		[&"office_table", Vector2(-6.2, -6.9), 0.0],
		[&"office_bench", Vector2(-5.2, 7.7), 180.0],
		[&"office_bench", Vector2(5.2, 7.7), 180.0],
		# Task 74: the coolant in the north-east corner, off the pinball's floor.
		[&"bureau_coolant", Vector2(11.25, -7.05), 0.0],
	])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-7.0, -7.98), 0.0],
		[&"wall_portraits", Vector2(-11.98, 3.0), -90.0],
		[&"loudspeaker", Vector2(11.98, -6.0), 90.0],
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-12.0, -6.0)],
		[EnvTarget.KIND_PIPE, Vector2(12.0, 4.0)],
		[EnvTarget.KIND_BARREL, Vector2(-9.5, 6.0)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-12.0, 1.0), EntryPoint.KIND_DOOR],
		[Vector2(12.0, 1.0), EntryPoint.KIND_DOOR],
		[Vector2(-12.0, 4.5), EntryPoint.KIND_DOOR],
		[Vector2(-10.6, -8.0), EntryPoint.KIND_VENT],
	])
	_lamps(layout, [Vector2(-5.5, -6.0), Vector2(-8.5, 1.0), Vector2(2.0, -1.0), Vector2(6.0, 4.0), Vector2(2.0, 4.0)])
	return layout


## Task 72: the Kadrovik's hall - his desk (BOSS_DESK: the boss's own body, no thing
## of the room; task 75.4 by the far wall, between its filing cabinets), the floor
## before it open (his stamps, his line, his archive); a column flush with each side
## wall north and south, the waiting benches by the near wall.
static func _boss_hall() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(24.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-8.0, -6.0), Vector2(8.0, -6.0), Vector2(-9.0, 3.0),
		Vector2(9.0, 3.0), Vector2(-5.0, 6.0), Vector2(5.0, 6.0),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		[Rect2(-12.0, -5.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(10.8, -5.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-12.0, 4.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(10.8, 4.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	PlaceRooms._kits(layout, [
		[&"office_cabinets", Vector2(-4.0, -8.7), 0.0],
		[&"office_cabinets", Vector2(4.0, -8.7), 0.0],
		[&"office_bench", Vector2(-6.0, 8.7), 180.0],
		[&"office_bench", Vector2(6.0, 8.7), 180.0],
	])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-8.0, -8.98), 0.0],
		[&"wall_portraits", Vector2(-11.98, 0.0), -90.0],
		[&"loudspeaker", Vector2(11.98, -2.0), 90.0],
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-12.0, -7.0)],
		[EnvTarget.KIND_PIPE, Vector2(12.0, 6.5)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-12.0, 1.5), EntryPoint.KIND_DOOR],
		[Vector2(12.0, 1.5), EntryPoint.KIND_DOOR],
		[Vector2(-12.0, 6.5), EntryPoint.KIND_DOOR],
		[Vector2(10.0, -9.0), EntryPoint.KIND_VENT],
	])
	_lamps(layout, [Vector2(0.0, -5.5), Vector2(0.0, 1.5), Vector2(-7.0, -4.0), Vector2(7.0, -4.0), Vector2(-6.0, 4.0), Vector2(6.0, 4.0)])
	return layout


## Task 74: the floor's marks of tier 3 - [kind (PlaceLook.DECALS), at, size, yaw].
static func _marks(layout: RoomLayout, marks: Array) -> void:
	for mark: Array in marks:
		layout.decals.append({"kind": mark[0], "at": mark[1], "size": float(mark[2]), "yaw": float(mark[3])})


## tier3.md §4: the institution's light - even ceiling panels of cold neutral
## white (Offices.LAMP_COLOR), softer than the workshops' lamps.
static func _lamps(layout: RoomLayout, spots: Array[Vector2], energy: float = 4.5) -> void:
	for at in spots:
		layout.decor.append({"kind": "lamp", "at": at, "height": 3.0, "energy": energy, "angle": 62.0, "color": Offices.LAMP_COLOR})
	layout.surface = RoomLayout.SURFACE_TILES
	layout.neon = false
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [] as Array[Dictionary]
