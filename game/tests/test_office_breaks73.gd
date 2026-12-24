## Tier 3's breakable furniture: every institution thing breaks in a fight (any hero's blow, a heavy one more;
## an enemy's blow on the hero by it; a module; a thrown enemy) and stops blocking the way; the columns bear;
## the Kadrovik's hall and the chief's room keep their own; the hall, archive and reception have ~1/4 fewer things.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_office_breaks73"
const HALL_SETS := preload("res://rooms/hall_sets.gd")
## The institution's things (its kits) in the three rooms before the cut.
const BEFORE: Dictionary[StringName, int] = {&"t3_dept_hall": 7, &"t3_archive": 19, &"t3_reception": 14}
const DESK := Rect2(-1.5, 2.0, 3.0, 2.6)
const BENCH := Rect2(3.0, 2.0, 2.4, 0.6)
const COLUMN := Rect2(-5.0, 2.0, 1.2, 1.2)

var _arena: Arena


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in Breakables.TUNING:
		Tuning.set_value(key, Breakables.TUNING[key])


func _office_kits(layout: RoomLayout) -> Array[int]:
	var out: Array[int] = []
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)).begins_with(OfficeRooms.OFFICE_KIT):
			out.append(index)
	return out


func test_the_institution_s_furniture_breaks_its_columns_bear() -> bool:
	for id: StringName in [&"t3_dept_hall", &"t3_archive", &"t3_reception", &"t3_corridor_t", &"t3_corridor_l"]:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			check(OfficeRooms.furniture_breaks(layout), "%s: its furniture breaks" % id)
			var kits := _office_kits(layout)
			check(not kits.is_empty(), "%s: things of the institution" % id)
			for index in kits:
				check(layout.obstacle_break(index) != RoomLayout.BREAK_BEARING, "%s: %s breaks" % [id, layout.obstacle_kind(index)])
			for index in layout.obstacles.size():
				if layout.obstacle_kind(index) == PlaceKit.PILLAR:
					check_eq(layout.obstacle_break(index), RoomLayout.BREAK_BEARING, "%s: a column bears" % id)
	return true


## The chief's room's tables by the walls break too (TestChief73).
func test_the_kadrovik_s_hall_keeps_its() -> bool:
	for id: StringName in [OfficeRooms.BOSS_HALL_ID]:
		var layout := RoomTemplates.make(id)
		check(not OfficeRooms.furniture_breaks(layout), "%s: not this task's" % id)
		for index in _office_kits(layout):
			var name := String(layout.obstacle_kind(index)).trim_prefix(PropScale.KIT_PREFIX)
			check_eq(layout.obstacle_break(index), Kit.break_class_of(name), "%s: %s as its kit says" % [id, name])
	check(not OfficeRooms.furniture_breaks(RoomTemplates.make(&"t2_sewing_hall")), "tier 2 as it was")
	return true


## The old furniture only: the author's word of 25 Dec (task 117, more things and groups) goes before 73.3's quarter.
func test_a_quarter_fewer_things() -> bool:
	var before := 0
	var now := 0
	for id: StringName in BEFORE:
		var count := _office_kits(RoomTemplates.make(id)).size() - _groups(RoomTemplates.make(id))
		check(count < BEFORE[id], "%s: fewer than %d: %d" % [id, BEFORE[id], count])
		before += BEFORE[id]
		now += count
	var share := 1.0 - float(now) / float(before)
	check(share >= 0.2 and share <= 0.35, "about a quarter fewer: %.0f %% (%d of %d)" % [share * 100.0, now, before])
	return true


## How many groups of things (hall_sets.gd's kits) stand in `layout`.
func _groups(layout: RoomLayout) -> int:
	var names: Dictionary[StringName, bool] = {}
	for id: StringName in HALL_SETS.SETS:
		for kit: Array in HALL_SETS.SETS[id]:
			names[StringName(PropScale.KIT_PREFIX + String(kit[0]))] = true
	return layout.obstacle_kinds.filter(func(kind: StringName) -> bool: return names.has(kind)).size()


func _begin(id: StringName) -> void:
	for key: StringName in Breakables.TUNING:
		Tuning.set_value(key, Breakables.TUNING[key])
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = Vector2(20.0, 16.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	layout.obstacles = [DESK, BENCH, COLUMN] as Array[Rect2]
	layout.obstacle_breaks = [RoomLayout.BREAK_COVER, RoomLayout.BREAK_COVER, RoomLayout.BREAK_BEARING] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)


func _thing(index: int) -> Breakable:
	for thing in Breakables.of(_arena):
		if thing.index == index:
			return thing
	return null


func test_any_blow_breaks_it_a_big_one_after_more() -> bool:
	_begin(&"t3_test_room")
	await physics_frames(2)
	var desk := _thing(0)
	var bench := _thing(1)
	check(desk != null and bench != null, "both breakable")
	check(_thing(2) == null, "the column bears")
	if desk == null or bench == null:
		return true
	var small := roundi(Tuning.default_of(&"break/office_hits"))
	var big := roundi(Tuning.default_of(&"break/office_hits_big"))
	check(big > small and small >= 2, "a big one takes more: %d, %d" % [small, big])
	for i in small - 1:
		check(not bench.strike(false), "blow %d of a light series: still stands" % (i + 1))
	check(bench.strike(false), "blow %d: the bench breaks" % small)
	check(_arena.layout.is_broken(1), "the way through it free")
	# A heavy blow counts for more: the desk falls in fewer.
	var blows := 0
	while not desk.is_broken() and blows < big:
		desk.strike(true)
		blows += 1
	check(desk.is_broken(), "the desk breaks under heavy blows")
	check(blows < big, "heavy blows count more: %d of %d" % [blows, big])
	check(_arena.layout.is_broken(0), "the desk's way free")
	return true


func test_tier_one_s_cover_keeps_its_rule() -> bool:
	_begin(&"test_room_tier_one")
	await physics_frames(2)
	var desk := _thing(0)
	check(desk != null and not desk.soft, "a cover of tier 1")
	if desk == null:
		return true
	for i in 10:
		desk.strike(false)
	check(not desk.is_broken(), "§2а: light blows do not take a cover")
	return true


func test_a_module_breaks_it_whole() -> bool:
	_begin(&"t3_test_room")
	await physics_frames(2)
	var broken := Breakables.module_blast(_arena, Vector3(0.0, 0.0, 5.0), Breakables.MODULE_REACH)
	check(_thing(0) != null and _thing(0).is_broken(), "the desk within reach broke whole")
	check(broken.has(_thing(0)), "the module's")
	check(not _thing(1).is_broken(), "the bench out of reach stands")
	return true


func test_an_enemy_s_blow_on_the_hero_lands_on_it() -> bool:
	_begin(&"t3_test_room")
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(4.2, 0.0, 3.2)
	add_node(player)
	await physics_frames(3)
	var bench := _thing(1)
	var desk := _thing(0)
	if bench == null or desk == null:
		check(false, "breakable")
		return true
	var left := bench.hits_left()
	var hit := HitInfo.new()
	hit.amount = 1.0
	Events.player_hit.emit(hit)
	check_eq(bench.hits_left(), left - 1, "the bench by him took the blow")
	check_eq(desk.hits_left(), roundi(Tuning.default_of(&"break/office_hits_big")), "the desk far from him did not")
	return true
