## Task 90 (the author's playtest, seed 994783: «в комнате 3 уровня вход в секретную
## локацию оказался ЗА СТОЛОМ, сначала пришлось его сломать»): every door place of a
## room a run builds - the way on, a fork's doors and the easter's door (the room's
## second place, run/director/easter.gd) - stands free: no thing, no cover, no shaft on
## its doorway or on the floor before it, and the hero walks there from where he comes
## in. Every tier's pools (each path, plain and mirrored, a fork's doors together and
## spread; tier 2's machines and tier 3's post laid as the director lays them), the
## rest rooms and the residents' rooms; and the easter's door the director opens.
extends TestCase

const POSTAL_ROOMS := preload("res://rooms/postal_rooms.gd")
## The hero's half-width (Player's capsule 0.4 and a margin) - the floor before a door
## is free for a body of it, the route found for it.
const HERO_RADIUS := 0.45
## The floor before a door the hero stands on to go through: this far in from the wall.
const FRONT := 0.9
## The tiers whose rooms a run builds today (RoomTemplates' pools: 1, 2, 3).
const TIERS := 3
const SOURCE := &"test_door_reach90"
const EASTER := preload("res://run/director/easter.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
## The author's seed (playtest_20261221_173944) and a few more.
const SEEDS: Array[int] = [994783, 9001, 9002, 9003]

var _director: RunDirector
var _arena: Arena
var _waves: WaveDirector


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Upgrades.clear()
	if tree != null:
		tree.paused = false
	super()


## The rooms a run of tier `tier` builds that have two door places or more.
func _ids(tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
		for id in RoomTemplates.tier_pool(path, tier):
			if not out.has(id):
				out.append(id)
	out.append(StringName(RoomTemplates.tier_prefix(tier) + String(LevelTable.REST_TEMPLATE)))
	if tier == 1:
		for id in RoomTemplates.FIGHT_IDS:
			if not out.has(id):
				out.append(id)
		for id in EventRoom.IDS:
			out.append(id)
	return out


## The problems of door place `point` of `layout` ("" none).
static func _door_problem(layout: RoomLayout, point: Vector2, nav: RoomNav) -> String:
	var normal := layout.inward_normal(point)
	if normal == Vector2.ZERO:
		return "off the walls"
	var along := Vector2(normal.y, -normal.x)
	var spawn := layout.player_spawn
	# The doorway's width, FRONT deep: no body of the room (a thing, a cover, the shaft) in it.
	for offset: float in [-Door.WIDTH * 0.25, 0.0, Door.WIDTH * 0.25]:
		var at := point + along * offset + normal * FRONT
		if not layout.is_free(at, HERO_RADIUS * 0.5):
			return "a body in the doorway at %s" % at
	var front := point + normal * FRONT
	if not layout.is_free(front, HERO_RADIUS):
		return "no room for the hero before it at %s" % front
	var path := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(front.x, 0.0, front.y))
	if path.is_empty() or Vector2(path[path.size() - 1].x, path[path.size() - 1].z).distance_to(front) > 0.6:
		return "no route from the way in"
	return ""


## The problems of every door place of `layout` (its label in each).
static func _problems(layout: RoomLayout) -> Array[String]:
	var out: Array[String] = []
	var nav := RoomNav.new(layout, HERO_RADIUS)
	for index in layout.doors.size():
		var problem := _door_problem(layout, layout.doors[index], nav)
		if problem != "":
			out.append("%s door %d %s: %s" % [layout.id, index, layout.doors[index], problem])
	return out


## Every door place of every room a run builds is free and reached (the fork's doors
## together and spread; tier 3's post laid as the director lays it).
func test_every_door_place_of_every_room_is_free_and_reached() -> bool:
	var problems: Array[String] = []
	var rooms := 0
	for tier in range(1, TIERS + 1):
		for id in _ids(tier):
			for mirrored: bool in [false, true]:
				if mirrored and not RoomTemplates.can_mirror(id):
					continue
				for spread: bool in [false, true]:
					var layout := RoomTemplates.make(id, mirrored, null, 90 + tier, spread)
					if tier >= 3:
						POSTAL_ROOMS.lay(layout)  # 77.6c: as the director lays tier 3's post.
					elif tier == 2:
						Workshops.lay(layout, 3 if spread else 1, 90, spread)  # §8с.5: its machines.
					if layout.doors.size() < 2:
						continue
					rooms += 1
					problems.append_array(_problems(layout))
	check(rooms > 60, "control: the sweep built %d rooms of two doors and more" % rooms)
	check(problems.is_empty(), "every door place free and reached; not: %s" % ["; ".join(problems)])
	return true


## The author's room: tier 3's meeting hall, the second place (the easter's door of
## seed 994783) clear of the tables along its far wall.
func test_the_meeting_hall_s_second_door_is_clear_of_its_tables() -> bool:
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(&"t3_meeting_hall", mirrored, null, 994783, false)
		check(layout.doors.size() >= 2, "control: %s has a second place" % layout.id)
		var problems := _problems(layout)
		check(problems.is_empty(), "the meeting hall's doors are free: %s" % [problems])
	return true




# --- through the director ----------------------------------------------------------------


## A run on tier 3 (stub enemies, the real hero), every tier's easter shown (`easter/force`).
func _build() -> void:
	for pair: Array in [[&"run/structure", 1.0], [&"run/tiers", 3.0], [&"run/start_tier", 3.0], [&"run/rewards", 1.0], [&"drum/preset", 7.0], [&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0], [&"easter/force", 1.0], [&"easter/only", 3.0]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	MetaStore.new_game()
	MetaPerks.open_tier(3)
	_arena = add_node(Arena.new()) as Arena
	var player := add_node(PLAYER_SCENE.instantiate()) as Node3D
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Кадровик")}
	for role: StringName in RunDirector.DEFAULT_SCENE_PATHS:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, player, _waves, scenes)


## The author's seed and others: the easter's door the director opens on tier 3 stands
## free and the hero walks to it from where he comes in.
func test_the_easter_door_the_director_opens_is_free_and_reached() -> bool:
	_build()
	for seed: int in SEEDS:
		_director.begin(seed)
		await physics_frames(3)
		if _director.on_stairs():
			_director.basement_talk().exit_asked.emit()
			await physics_frames(4)
		check_eq(_director.run.level, 3, "control: tier 3 (seed %d)" % seed)
		var shown := false
		for step in 12:
			if _director.state == RunDirector.State.FIGHT:
				_waves.stop()
				_director._on_room_cleared()
				await physics_frames(2)
			var doors := _arena.get_doors()
			if doors.size() >= 2 and doors[1].is_open() and doors[1].kind == EASTER.KIND_DOOR:
				shown = true
				var layout := _arena.layout
				var problems := _problems(layout)
				check(problems.is_empty(), "seed %d room %d (%s): its doors free and reached: %s" % [seed, _director.run.room, layout.id, problems])
				break
			var next := doors.filter(func(door: Door) -> bool: return door.is_open() and door.kind != EASTER.KIND_DOOR)
			if next.is_empty() or _director.room_type() == TierPlan.BOSS:
				break
			(next[0] as Door).entered.emit((next[0] as Door).kind)
			await physics_frames(3)
		check(shown, "control: seed %d shows the Night shift's door" % seed)
	return true
