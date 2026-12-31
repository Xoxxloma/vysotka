## The furnished halls and corridors of tiers 3-4 (tier3.md §1, tier4.md §1): each holds groups of things - what people
## did there - of its own, not walls and four columns. (The meeting hall's middle is the chief's
## in his room: test_chief73; the chairs on it are an ordinary fight's.)
extends TestCase

const GAPS := preload("res://tests/stubs/room_gaps.gd")
const HEAVIES := preload("res://tests/test_corridor_heavies70.gd")
const MEETING := &"t3_meeting_hall"
const HALLS: Array[StringName] = [
	&"t3_dept_hall", &"t3_reception", &"t3_meeting_hall", &"t3_archive",
	&"t4_pillar_hall_v2", &"t4_auditorium", &"t4_gallery_v2", &"t4_courtyard",
]
const CORRIDORS: Array[StringName] = [&"t3_corridor_t", &"t3_corridor_l", &"t4_corridor_t", &"t4_corridor_l"]
const HALL_SETS := preload("res://rooms/hall_sets.gd")
## A group: a kit of this many different things at least; a hall has GROUPS_HALL, a corridor GROUPS_CORRIDOR, and one
## group stands in GROUP_ROOMS rooms of its tier at most.
const GROUP_THINGS := 3
const GROUPS_HALL := 3
const GROUPS_CORRIDOR := 2
const GROUP_ROOMS := 2
## The rooms' old furniture of three things (the head's cabin, a desk with its chairs): no group.
const OLD_KITS: Array[String] = ["office_cabin", "office_desk_triple"]
## A fight's open circle (radius, m), tier 2's halls' measure.
const OPEN_LEAST := 3.5
## The floor before an enemy's way in, m.
const WAY_FRONT := 1.5
## The gaps of R-55 that are no trap: under FLUSH, a narrow way, a full way.
const NARROW := Vector2(1.8, 2.2)
const WAY := 2.5
const LOADER := preload("res://enemies/loader.tscn")
const BRUTE := preload("res://enemies/brute.tscn")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_halls_props117"
const DIRECTOR_SEED := 7
## The widest floor with nothing on it (a circle's radius, m): tiers 1-2's halls have 2.5-6.4, these two had 7.7.
const OPEN_MOST := 6.4
## The step of the points it is measured from.
const STEP := 0.5
## A thing's edge this near a wall stands at the wall.
const AT_WALL := 1.0
## The groups of the meeting hall's floor in an ordinary fight.
const FIGHT_GROUPS := 2
## Things off the walls that a blow breaks.
const BREAKS_LEAST := 4
## The palace's burgundy kits: at the walls alone (tier4.md §1.0).
const BURGUNDY: Array[StringName] = [&"kit:palace_seat_row", &"kit:palace_sofa", &"kit:palace_banquette"]

var _arena: Arena


func test_no_hall_is_walls_and_columns() -> bool:
	for id in HALLS:
		for mirrored: bool in [false, true]:
			var layout := _fought(id, mirrored)
			var widest := _widest_open(layout)
			check(widest <= OPEN_MOST, "%s: the widest open circle %.1f m (want %.1f at most)" % [id, widest, OPEN_MOST])
			check(widest >= OPEN_LEAST, "%s: the widest open circle %.1f m (want %.1f to fight in)" % [id, widest, OPEN_LEAST])
	return true


func test_every_place_has_groups_of_its_own() -> bool:
	var rooms: Dictionary[StringName, Array] = {}
	for id in HALLS + CORRIDORS:
		var groups := _groups(_fought(id, false))
		var want := GROUPS_CORRIDOR if CORRIDORS.has(id) else GROUPS_HALL
		check(groups.size() >= want, "%s: %d groups (want %d): %s" % [id, groups.size(), want, groups])
		for group in groups:
			if not rooms.has(group):
				rooms[group] = []
			rooms[group].append(id)
	for group in rooms:
		check(rooms[group].size() <= GROUP_ROOMS, "%s stands in %s (want %d rooms at most)" % [group, rooms[group], GROUP_ROOMS])
	return true


## The groups stand off every way in and every spawn, plain and mirrored.
func test_the_groups_leave_the_ways_in_free() -> bool:
	for id: StringName in HALL_SETS.SETS:
		for mirrored: bool in [false, true]:
			var layout := _fought(id, mirrored)
			for index in layout.obstacles.size():
				if not _is_group(layout, index):
					continue
				var rect := layout.obstacles[index]
				for at in layout.entry_points:
					check(at.distance_to(at.clamp(rect.position, rect.end)) >= WAY_FRONT - 0.001, "%s: %s before the way in at %s" % [layout.id, layout.obstacle_kind(index), at])
				for spawn in layout.enemy_spawns:
					check(not rect.grow(0.7).has_point(spawn), "%s: %s on the spawn %s" % [layout.id, layout.obstacle_kind(index), spawn])
	return true


## The groups of `layout`, each once.
static func _groups(layout: RoomLayout) -> Array[StringName]:
	var out: Array[StringName] = []
	for index in layout.obstacles.size():
		var kind := layout.obstacle_kind(index)
		if _is_group(layout, index) and not out.has(kind):
			out.append(kind)
	return out


## True when the thing `index` of `layout` is a kit of GROUP_THINGS different things (OLD_KITS none).
static func _is_group(layout: RoomLayout, index: int) -> bool:
	var kind := String(layout.obstacle_kind(index))
	var name := kind.trim_prefix(PropScale.KIT_PREFIX)
	if not kind.begins_with(PropScale.KIT_PREFIX) or OLD_KITS.has(name):
		return false
	var props: Dictionary[String, bool] = {}
	var kit := Kit.scene_of(name).instantiate()
	for item in kit.get_children():
		if item is KitItem:
			props[(item as KitItem).prop] = true
	kit.free()
	return props.size() >= GROUP_THINGS


func test_the_auditorium_s_floor_has_covers_that_break() -> bool:
	var layout := RoomTemplates.make(&"t4_auditorium")
	var breaking := 0
	for index in layout.obstacles.size():
		if not _at_wall(layout, layout.obstacles[index]) and layout.obstacle_break(index) != RoomLayout.BREAK_BEARING:
			breaking += 1
	check(breaking >= BREAKS_LEAST, "%d things off the walls break (want %d)" % [breaking, BREAKS_LEAST])
	return true


func test_an_ordinary_fight_s_floor_keeps_its_ways() -> bool:
	var waves := WaveDirector.new()
	var widest := maxf(waves.body_width(BRUTE, true), waves.body_width(LOADER, true))
	waves.free()
	for id in [MEETING, &"t4_courtyard"] as Array[StringName]:
		for mirrored: bool in [false, true]:
			var layout := _fought(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			for gap in GAPS.of(layout.obstacles, layout.size):
				check(_no_trap(gap), "R-55 %s: a gap of %.2f m" % [label, gap])
			check(layout.is_free(layout.player_spawn, 0.7), "%s: the hero's way in free" % label)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s free" % [label, spawn])
			check(HEAVIES.wide_ways_count(layout, widest) >= 2, "§8яи %s: two ways for the widest" % label)
	return true


## The run lays the chairs in an ordinary fight and none in the mini-boss's room.
func test_the_chief_s_room_has_no_chairs_on_its_floor() -> bool:
	_knob(&"run/start_tier", 3.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_arena = add_node(Arena.new()) as Arena
	var director := add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in Roles.of_tier(OfficeForce.TIER) + [Roles.CHIEF, Roles.CREEP, Roles.BRUTE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(_arena, add_node(HeroStub.new(100000.0)) as HeroStub, add_node(WaveDirector.new()) as WaveDirector, scenes)
	director.begin(DIRECTOR_SEED)
	var room: Dictionary = director.plan().rooms[0]
	room["type"] = Tiers.ELITE
	# Every other place of the path taken: the draw is the meeting hall.
	for id in RoomTemplates.tier_pool(director.run.path, OfficeForce.TIER):
		if id != MEETING:
			for mirrored: bool in [false, true]:
				director.run.tier_used[TierPlan.room_key(id, mirrored)] = true
	director.start_room(1)
	check(String(_arena.layout.id).begins_with(MEETING), "control: the meeting hall: %s" % _arena.layout.id)
	var ordinary := _on_the_floor()
	check(ordinary >= FIGHT_GROUPS, "an ordinary fight in the meeting hall: %d things on the pinball's floor" % ordinary)
	room[ChiefRoom.MARK] = true
	director.start_room(1)
	check(String(_arena.layout.id).begins_with(MEETING), "control: the chief's room the meeting hall: %s" % _arena.layout.id)
	check_eq(_on_the_floor(), 0, "his room: nothing on the pinball's floor")
	return true


## The things on the pinball's floor of the room that stands.
func _on_the_floor() -> int:
	var open: Rect2 = OfficeRooms.PINBALL_FLOOR[OfficeRooms.MEETING_HALL]
	return _arena.layout.obstacles.filter(func(rect: Rect2) -> bool: return rect.intersects(open)).size()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## The gaps' counter (room_gaps.gd): a trap between two things is a trap, by a wall too; a third thing takes it away
## only when it fills it.
func test_a_trap_gap_is_still_counted() -> bool:
	var size := Vector2(40.0, 40.0)
	for wide: float in [0.5, 0.6, 1.0, 1.15, 1.7, 2.3]:
		var pair: Array[Rect2] = [Rect2(-2.0, -1.0, 2.0, 2.0), Rect2(wide, -1.0, 2.0, 2.0)]
		check(_traps(pair, size) == 1, "two things %.2f m apart: %s" % [wide, GAPS.of(pair, size)])
		var wall: Array[Rect2] = [Rect2(-20.0 + wide, -1.0, 2.0, 2.0)]
		check(_traps(wall, size) == 1, "a thing %.2f m off the wall: %s" % [wide, GAPS.of(wall, size)])
	var half: Array[Rect2] = [Rect2(-2.0, -1.0, 2.0, 2.0), Rect2(1.7, -1.0, 2.0, 2.0), Rect2(0.1, -1.0, 1.5, 1.0)]
	check(_traps(half, size) >= 1, "a third thing over half of it: still a trap: %s" % [GAPS.of(half, size)])
	var thin: Array[Rect2] = [Rect2(-2.0, -1.0, 2.0, 2.0), Rect2(1.7, -1.0, 2.0, 2.0), Rect2(0.7, -1.0, 0.3, 2.0)]
	check(_traps(thin, size) >= 1, "slits of 0.7 m by a thin thing: still a trap: %s" % [GAPS.of(thin, size)])
	var full: Array[Rect2] = [Rect2(-2.0, -1.0, 2.0, 2.0), Rect2(1.7, -1.0, 2.0, 2.0), Rect2(0.1, -1.0, 1.5, 2.0)]
	check_eq(_traps(full, size), 0, "control: filled, no gap: %s" % [GAPS.of(full, size)])
	return true


func test_the_burgundy_stays_at_the_walls() -> bool:
	var layout := RoomTemplates.make(&"t4_auditorium")
	for index in layout.obstacles.size():
		if BURGUNDY.has(layout.obstacle_kind(index)):
			check(_at_wall(layout, layout.obstacles[index]), "tier4.md 1.0: %s at %s off the wall" % [layout.obstacle_kind(index), layout.obstacles[index]])
	return true


## The room as an ordinary fight has it.
static func _fought(id: StringName, mirrored: bool) -> RoomLayout:
	var layout := RoomTemplates.make(id, mirrored)
	PlaceKit.lay_fight_kits(layout)
	return layout


static func _no_trap(gap: float) -> bool:
	return gap < GAPS.FLUSH or gap >= WAY - 0.001 or (gap >= NARROW.x - 0.001 and gap <= NARROW.y + 0.001)


static func _traps(rects: Array[Rect2], size: Vector2) -> int:
	return GAPS.of(rects, size).filter(func(gap: float) -> bool: return not _no_trap(gap)).size()


## The radius of the widest circle of `layout`'s floor that touches no thing, no pit and no wall.
static func _widest_open(layout: RoomLayout) -> float:
	var half := layout.size * 0.5
	var things := layout.obstacles + layout.drops
	var widest := 0.0
	for i in range(1, int(layout.size.x / STEP)):
		for j in range(1, int(layout.size.y / STEP)):
			var at := Vector2(i, j) * STEP - half
			var free := minf(half.x - absf(at.x), half.y - absf(at.y))
			for rect: Rect2 in things:
				free = minf(free, at.distance_to(at.clamp(rect.position, rect.end)))
			widest = maxf(widest, free)
	return widest


static func _at_wall(layout: RoomLayout, rect: Rect2) -> bool:
	var half := layout.size * 0.5
	return minf(minf(rect.position.x + half.x, half.x - rect.end.x), minf(rect.position.y + half.y, half.y - rect.end.y)) < AT_WALL
