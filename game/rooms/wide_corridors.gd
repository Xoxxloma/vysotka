## Task 77.7 (the author on build task-76b: «пневмопочта удачная идея сделать уровень
## широким коридором - кажется такое нужно унести и на уровни ниже (в том плане что у
## нас там сейчас есть Г образный коридор и по моему еще один вид) вот еще такой туда же
## добавить»): the wide straight corridor of tiers 1 and 2, after the room he played
## on tier 3's «Пневмопочта» - tier 2's cable tunnel (WorkshopRooms, 34 x 9: the hero
## in at its west end, the doors out at its east one, the frame's columns flush with
## both walls, the ambush's holes in them). Made by the rule of task 4 as PlaceRooms'
## places and held by the same tests as every fighting template (RoomTemplates.IDS,
## FIGHT_IDS): the hero in at the west end (on the near half: the shaft and the doors
## on the far wall), the three doors out together at the far wall's east end, the
## lift shaft by them, ways in by the far wall's vent, the near wall's front doors and
## the east end's breach; 34 x 10 - a metre wider than the tunnel (the stairs' path
## brings x1.3 creeps). One frame, two dresses:
## - wide_corridor (tier 1, «Дно», the stairs' path by the T and L corridors): the
##   house's basement main - the heating mains on their supports along the far wall,
##   a concrete casing of the ventilation (a box) in the middle; the pump room's and
##   the bottom's assemblies (TECH, COMMON);
## - cable_corridor (tier 2, «Цеха», as t2_cable_corridor on «Склад» by its corridors):
##   the factory's cable gallery - the mains as below, a boiler unit in the middle,
##   cable trays and switchboards on the walls; set as the workshops' tunnels
##   (Workshops.TUNNEL_FORMS: the boiler room, the charging, the take-apart).
## Its share among the places of its path: the knob tier/wide_corridor_weight (pick).
## Not a class (tools/code_rules_classes.txt): RoomTemplates.WideCorridors.
extends RefCounted

const WIDE := &"wide_corridor"
const CABLE := &"cable_corridor"
const IDS: Array[StringName] = [WIDE, CABLE]
const SIZE := Vector2(34.0, 10.0)
## The west edge of the shaft (it touches the far wall; the frame's columns 0.2 m off
## its east edge, the far wall's place 0.2 m off its west one - a hole's touch).
const SHAFT_X: Dictionary[StringName, float] = {WIDE: 1.6, CABLE: 1.6}
## The doors out, together at the far wall's east end (door 0 the middle one).
const DOORS: Array[Vector2] = [Vector2(11.5, -5.0), Vector2(15.0, -5.0), Vector2(8.0, -5.0)]
## The frame's columns' west edges: a pair (north, south) flush with both walls at each.
const COLUMNS: Array[float] = [-12.2, -5.0, 4.8]
const COLUMN := 1.2
const TUNING: Dictionary[StringName, float] = {
	## The weight of a wide corridor among the free places of its path when the
	## tier's plan picks one (TierPlan.pick_room): 1 as often as any other place
	## (the T and the L corridors), 2 twice as often, 0 never while another is free.
	&"tier/wide_corridor_weight": 1.0,
}
## §8г.21: what may be in each (tier 2's set as the workshops over it, Workshops.redress).
## Literals: PlaceRooms.PASSPORTS holds the first (its QA reads it there).
const PASSPORT_WIDE := {
	"themes": [&"tech", &"common"],
	"surfaces": [&"concrete"], "patches": [],
	"exits": &"door", "ways": [&"front", &"vent", &"breach"],
	"obstacles": [&"pillar", &"mains", &"duct", &"kit:junk"],
	"kits": ["junk", "electrical", "upravdom_eye", "wall_pipes", "wall_cables"],
	"models": [],
	"hazards": ["panels", "pipes", "barrels"],
	"decor": ["kit", "lamp"],
	"decals": ["puddle", "debris"],
}
const PASSPORT_CABLE := {
	"themes": [&"tech", &"common"],
	"surfaces": [&"concrete"], "patches": [],
	"exits": &"door", "ways": [&"front", &"vent", &"breach"],
	"obstacles": [&"pillar", &"mains", &"kit:boiler_unit", &"kit:junk"],
	"kits": ["boiler_unit", "junk", "electrical", "upravdom_eye", "wall_pipes", "wall_cables"],
	"models": [],
	"hazards": ["panels", "pipes", "barrels"],
	"decor": ["kit", "lamp"],
	"decals": ["puddle", "debris"],
}
const PASSPORTS: Dictionary[StringName, Dictionary] = {WIDE: PASSPORT_WIDE, CABLE: PASSPORT_CABLE}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func passport(id: StringName) -> Dictionary:
	return PASSPORTS.get(id, {})


## True when `template` (a place of any tier: t2_<form> too) is a wide corridor.
static func is_wide(template: StringName) -> bool:
	return IDS.has(RoomTemplates.form_of(template))


## The place TierPlan.pick_room takes of `free` ({template, mirrored, path}): every
## one alike (the old pick, the same draw of `rng`) while the weight is 1 or no wide
## corridor is free; else by weight - a wide corridor tier/wide_corridor_weight, any
## other 1 (all of them nothing: the old pick - the path still gives a room).
static func pick(free: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var weight := maxf(tuned(&"tier/wide_corridor_weight"), 0.0)
	var wide := free.filter(func(item: Dictionary) -> bool: return is_wide(item["template"])).size()
	var total := float(free.size() - wide) + weight * float(wide)
	if wide == 0 or is_equal_approx(weight, 1.0) or total <= 0.0:
		return free[rng.randi_range(0, free.size() - 1)]
	var roll := rng.randf() * total
	for item in free:
		roll -= weight if is_wide(item["template"]) else 1.0
		if roll < 0.0:
			return item
	return free[free.size() - 1]


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout := _cable() if id == CABLE else _wide()
	layout.id = id
	layout.calm_floor = true
	layout.shaft = Rect2(Vector2(SHAFT_X[id], -SIZE.y * 0.5), PlaceRooms.SHAFT_SIZE)
	layout.doors = PackedVector2Array(DOORS)
	if mirrored:
		PlaceRooms._mirror(layout)
	PropScale.grow(layout)
	return layout


## The frame both lay: the hero in at the west end, the six enemies' spawns along
## it; the columns' pairs flush with both walls, the mains on their supports along
## the far wall between the second column and the shaft (the pipes); the places - a
## large one by the far wall between the first two columns (flush with them: the
## pump room), a medium one in the middle of the east half (a cover the hero hides
## behind: a full way round it), a small one by the near wall at the second column,
## a small one in the near east corner; the junk that makes up the covers that break flush
## with two columns.
static func _frame() -> RoomLayout:
	var layout := PlaceRooms._base(SIZE, Vector2(-15.0, 2.0), [
		Vector2(-9.0, 2.8), Vector2(-1.5, -2.5), Vector2(3.5, 2.0),
		Vector2(14.0, -1.5), Vector2(13.5, 1.5), Vector2(9.0, 3.0),
	] as Array[Vector2])
	var things: Array = []
	for x: float in COLUMNS:
		things.append([Rect2(x, -SIZE.y * 0.5, COLUMN, COLUMN), RoomTemplates.PILLAR, 0.0])
		things.append([Rect2(x, SIZE.y * 0.5 - COLUMN, COLUMN, COLUMN), RoomTemplates.PILLAR, 0.0])
	things.append([Rect2(COLUMNS[1] + COLUMN, -SIZE.y * 0.5, SHAFT_X[WIDE] - 0.2 - COLUMNS[1] - COLUMN, 1.0), PlaceRooms.MAINS, 0.0])
	PlaceRooms._things(layout, things)
	PlaceRooms._places(layout, [
		[Rect2(-11.0, -5.0, 6.0, 3.12), PlaceRooms.LARGE, PlaceRooms.AT_NORTH],
		[Rect2(8.0, -1.45, 3.6, 2.9), PlaceRooms.MEDIUM],
		[Rect2(-7.0, 3.0, 2.0, 2.0), PlaceRooms.SMALL, PlaceRooms.AT_SOUTH],
		[Rect2(15.0, 3.0, 2.0, 2.0), PlaceRooms.SMALL, PlaceRooms.AT_SOUTH],
	])
	layout.spare_junk.assign([
		{"at": Vector2(6.8, 4.58), "yaw": 180.0},
		{"at": Vector2(-13.0, 4.58), "yaw": 180.0},
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_PIPE, Vector2(-17.0, -2.5)],
		[EnvTarget.KIND_PANEL, Vector2(17.0, -2.5)],
		[EnvTarget.KIND_BARREL, Vector2(12.5, 2.8)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-14.6, -5.0), EntryPoint.KIND_VENT],
		[Vector2(-9.0, 5.0), EntryPoint.KIND_FRONT],
		[Vector2(3.0, 5.0), EntryPoint.KIND_FRONT],
		[Vector2(17.0, 0.5), EntryPoint.KIND_BREACH],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.surface = RoomLayout.SURFACE_CONCRETE
	return layout


## Tier 1's: the casing of the ventilation in the middle before the mains, the pipes
## and the switchboard on the walls; dim, as a basement.
static func _wide() -> RoomLayout:
	var layout := _frame()
	PlaceRooms._things_more(layout, [[Rect2(-2.8, -0.6, 2.8, 1.2), PlaceRooms.DUCT, 0.0]])
	PlaceRooms._dress(layout, [
		[&"wall_pipes", Vector2(-16.0, -4.98), 0.0],
		[&"upravdom_eye", Vector2(-8.0, -4.98), 0.0],
		[&"electrical", Vector2(16.98, 3.0), 90.0],
		[&"wall_cables", Vector2(-16.98, 0.5), -90.0],
	])
	_lamps(layout, [Vector2(-13.5, 0.0), Vector2(-6.0, 2.5), Vector2(0.0, -0.5), Vector2(8.5, 2.0), Vector2(14.0, 0.0)], 4.0)
	layout.decals = [
		{"at": Vector2(-4.0, 2.4), "size": 1.8, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(11.0, 1.5), "size": 2.0, "kind": "debris", "yaw": 70.0},
		{"at": Vector2(-11.5, -2.4), "size": 1.6, "kind": "debris", "yaw": 140.0},
	] as Array[Dictionary]
	return layout


## Tier 2's: a boiler unit in the middle before the mains, the cable trays and the
## switchboards on the walls.
static func _cable() -> RoomLayout:
	var layout := _frame()
	PlaceRooms._kits(layout, [[&"boiler_unit", Vector2(-0.6, 0.3), 0.0]])
	PlaceRooms._dress(layout, [
		[&"wall_cables", Vector2(-16.0, -4.98), 0.0],
		[&"wall_cables", Vector2(-8.0, -4.98), 0.0],
		[&"electrical", Vector2(-16.98, 0.5), -90.0],
		[&"upravdom_eye", Vector2(16.98, 3.0), 90.0],
	])
	_lamps(layout, [Vector2(-13.5, 0.0), Vector2(-6.0, 2.5), Vector2(-1.0, 0.0), Vector2(4.0, 1.5), Vector2(8.5, 2.0), Vector2(14.0, 0.0)], 4.5)
	layout.decals = [
		{"at": Vector2(-3.0, 2.4), "size": 1.8, "kind": "puddle", "yaw": 10.0},
		{"at": Vector2(11.0, 1.5), "size": 2.0, "kind": "debris", "yaw": 80.0},
	] as Array[Dictionary]
	layout.neon = false
	return layout


static func _lamps(layout: RoomLayout, spots: Array[Vector2], energy: float) -> void:
	for at in spots:
		layout.decor.append({"kind": "lamp", "at": at, "height": 2.6, "energy": energy, "angle": 50.0})
