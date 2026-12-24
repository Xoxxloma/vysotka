## Rules §8н.11: after the third breakthrough the run's rooms take a thing of the real world now and then - a kit by a
## free piece of a wall, at most one a room, each once a run; before it the house is as it was.
extends TestCase

const THINGS := preload("res://rooms/reality_things.gd")
const POSTAL_ROOMS := preload("res://rooms/postal_rooms.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_reality_things"
const TIERS: Array[int] = [1, 2, 3, 4]
## The breakthrough the house begins to take them after, and the last.
const FIRST := 3
const LAST := 4
const SEEDS := 40
## The rooms before the boss in a run this test plays on paper: about a tier's.
const ROOMS := 9
## §2.1: the narrowest way of a fight, m.
const WAY := 3.0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


# --- what a room takes -------------------------------------------------------------------------


## Two breakthroughs: none of the tiers' things is let in, the layout stays as laid.
func test_before_the_third_breakthrough_nothing() -> bool:
	for count in FIRST:
		MetaStore.set_breakthroughs(count)
		for tier in TIERS:
			for path: StringName in Tiers.PATHS:
				var layout := _room(tier, RoomTemplates.tier_pool(path, tier)[0], false)
				var before := _shape(layout)
				check_eq(THINGS.lay(layout, _names(tier, path), _none(), 7), &"", "%d breakthroughs: tier %d %s takes nothing" % [count, tier, path])
				check_eq(_shape(layout), before, "%d breakthroughs: the room of tier %d as it was laid" % [count, tier])
	return true


## Every path of the four tiers has its own after the third, and a room to stand in.
func test_every_tier_has_its_own() -> bool:
	MetaStore.set_breakthroughs(FIRST)
	for tier in TIERS:
		for path: StringName in Tiers.PATHS:
			var laid := 0
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				for mirrored: bool in [false, true]:
					laid += 1 if THINGS.lay(_room(tier, id, mirrored), _names(tier, path), _none(), 7) != &"" else 0
			check(laid > 0, "tier %d %s: a room takes a thing" % [tier, path])
	return true


## Some wait for the fourth, and each of those finds its room then.
func test_the_last_ones_after_the_fourth() -> bool:
	var last := _all().filter(func(name: StringName) -> bool: return _after(name) == LAST)
	check(not last.is_empty(), "things of the fourth breakthrough")
	for name: StringName in last:
		MetaStore.set_breakthroughs(FIRST)
		check_eq(_rooms_of(name), 0, "%s: not after the third" % name)
		MetaStore.set_breakthroughs(LAST)
		check(_rooms_of(name) > 0, "%s: after the fourth" % name)
	return true


## Each stands against a wall, off the bodies and the holes; one with a body leaves the ways of a fight round it.
func test_it_stands_by_a_wall_in_nobodys_way() -> bool:
	MetaStore.set_breakthroughs(LAST)
	for tier in TIERS:
		for path: StringName in Tiers.PATHS:
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				for name in _names(tier, path):
					var layout := _room(tier, id, false)
					var solids := Assemblies.solids_of(layout)
					var decor := layout.decor.size()
					var one: Array[StringName] = [name]
					if THINGS.lay(layout, one, _none(), 11) == &"":
						continue
					var where := "tier %d %s: %s" % [tier, id, name]
					check_eq(layout.decor.size(), decor + (0 if _solid(name) else 1), "%s - one thing" % where)
					if _solid(name):
						_check_body(layout, solids, where)
	return true


func _check_body(layout: RoomLayout, solids: Array[Rect2], where: String) -> void:
	var body: Rect2 = layout.obstacles[layout.obstacles.size() - 1]
	check(layout.bounds().grow(0.05).encloses(body), "%s - in the room" % where)
	for solid in solids:
		check(not solid.grow(-0.02).intersects(body), "%s - off the other bodies" % where)
	for spawn in layout.enemy_spawns:
		check(not body.has_point(spawn), "%s - off the spawns" % where)
	check(Assemblies.keeps_the_ways(body, layout, solids), "%s - the ways stay" % where)
	for door in layout.doors:
		check(not body.grow(WAY * 0.5).has_point(door), "%s - off the doors" % where)


## The ones told by their own colours hang where no board's amber dyes them: whatever the look's seed hangs in the room.
func test_the_plain_ones_off_the_boards() -> bool:
	MetaStore.set_breakthroughs(LAST)
	var met := 0
	for name in _all():
		if not Assemblies.info(name)["off_boards"]:
			continue
		var one: Array[StringName] = [name]
		for tier in TIERS:
			for path: StringName in Tiers.PATHS:
				for id: StringName in RoomTemplates.tier_pool(path, tier) if _names(tier, path).has(name) else _none():
					var layout := _room(tier, id, false)
					if THINGS.lay(layout, one, _none(), 7) == &"":
						continue
					var at: Vector2 = layout.decor[layout.decor.size() - 1]["at"]
					for look_seed in 4:
						for board in LedBoard.dress(layout, add_node(Node3D.new()) as Node3D, look_seed):
							met += 1
							var off := at.distance_to(Vector2(board.position.x, board.position.z))
							check(off >= THINGS.FROM_BOARD - 0.5, "tier %d %s: %s %.1f m off a board" % [tier, id, name, off])
	check(met > 0, "control: rooms with a board and a plain thing")
	return true


## The same room by the same seed takes the same thing at the same place.
func test_the_seed_repeats_it() -> bool:
	MetaStore.set_breakthroughs(FIRST)
	var id := RoomTemplates.tier_pool(Tiers.VENT, 1)[0]
	var first := _room(1, id, false)
	var second := _room(1, id, false)
	check_eq(THINGS.lay(first, _names(1, Tiers.VENT), _none(), 7), THINGS.lay(second, _names(1, Tiers.VENT), _none(), 7), "the same thing")
	check_eq(_shape(first), _shape(second), "the same place")
	return true


## The kits: every thing of a tier's row has its scene, its models, no light and no hologram of its own.
func test_the_things_have_models_and_no_light() -> bool:
	for name in _all():
		check(_after(name) >= FIRST, "%s waits for the third breakthrough" % name)
		var kit := add_node(Kit.make(name, 1, 1.0)) as Kit
		var models := 0
		for node in kit.find_children("*", "KitItem", true, false):
			var item := node as KitItem
			if item.prop != "":
				models += 1
				var file := KitItem.FLAT_FILE if item.flat else "model.glb"
				check(ResourceLoader.exists("res://art/props/%s/%s" % [item.prop, file]), "%s: the model %s" % [name, item.prop])
			check_eq(item.holo, "", "%s: no hologram over it" % name)
		check(models > 0, "%s is a thing, not boxes" % name)
		check(kit.find_children("*", "Light3D", true, false).is_empty(), "%s: no light of its own" % name)
	return true


# --- the run -----------------------------------------------------------------------------------


## The whole run after the third: three to five things over its tiers, none twice.
func test_a_run_has_a_few() -> bool:
	MetaStore.set_breakthroughs(FIRST)
	for number in SEEDS:
		var count := _play(number)
		check(count >= 3 and count <= 5, "§8н.11 seed %d: three to five things a run, not %d" % [number, count])
	return true


func test_the_knob_off_none() -> bool:
	MetaStore.set_breakthroughs(LAST)
	Tuning.add_modifier(SOURCE, &"reality/per_tier", Tuning.Op.SET, 0.0)
	for number in 5:
		check_eq(_play(number), 0, "reality/per_tier 0: none")
	return true


## An event's room and a boss's take none, whatever is due.
func test_the_fights_and_the_rest_alone() -> bool:
	Tuning.add_modifier(SOURCE, &"reality/per_tier", Tuning.Op.SET, float(ROOMS))
	var run := RunState.new()
	run.run_seed = 5
	run.level = 1
	run.room = ROOMS
	check(THINGS.due(run, Tiers.FIGHT, ROOMS), "control: a fight's is due")
	check(THINGS.due(run, Tiers.REST, ROOMS), "a rest's too")
	for type: StringName in [Tiers.EVENT, Tiers.BOSS, Tiers.REST_BOSS]:
		check(not THINGS.due(run, type, ROOMS), "none in a room of %s" % type)
	return true


## A run on paper: rooms of its tiers in turn, its path another each fork. How many things it had; none twice.
func _play(number: int) -> int:
	var run := RunState.new()
	run.run_seed = 9000 + number
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var count := 0
	for tier in TIERS:
		run.level = tier
		for room in range(1, ROOMS + 1):
			run.room = room
			if room % 4 == 1:
				run.path = Tiers.PATHS[rng.randi_range(0, Tiers.PATHS.size() - 1)]
			if not THINGS.due(run, Tiers.FIGHT, ROOMS):
				continue
			var pool := RoomTemplates.tier_pool(run.path, tier)
			var layout := _room(tier, pool[rng.randi_range(0, pool.size() - 1)], rng.randf() < 0.5)
			var name := THINGS.lay(layout, _names(tier, run.path), run.reality.keys(), rng.randi())
			if name != &"":
				check(not run.reality.has(name), "seed %d: %s once a run" % [number, name])
				run.reality[name] = tier
				count += 1
	return count


## The director's own rooms: with two breakthroughs none, with three a tier's thing stands in one of its rooms.
func test_the_run_lays_it() -> bool:
	# Every room with none before it due: what the seed's rooms alone would leave to luck.
	Tuning.add_modifier(SOURCE, &"reality/per_tier", Tuning.Op.SET, 99.0)
	for breakthroughs: int in [FIRST - 1, FIRST]:
		MetaStore.set_breakthroughs(breakthroughs)
		var arena := add_node(Arena.new()) as Arena
		var waves := add_node(WaveDirector.new()) as WaveDirector
		var director := add_node(RunDirector.new()) as RunDirector
		var scenes: Dictionary[StringName, PackedScene] = {}
		for def in Roles.all():
			scenes[def.id] = StubEnemy.make_scene(def.id, String(def.id))
		director.setup(arena, add_node(HeroStub.new()) as Node3D, waves, scenes)
		director.begin(118)
		await physics_frames(3)
		await RunSteps.out_of_basement(director)
		await RunSteps.room_built(director)
		var laid := director.run.reality.size()
		check_eq(_things_in(arena.layout), laid, "%d breakthroughs: the room stands with what the run counted" % breakthroughs)
		check_eq(laid, 0 if breakthroughs < FIRST else 1, "%d breakthroughs: the first room" % breakthroughs)
	return true


# --- helpers -----------------------------------------------------------------------------------


## Room `id` of tier `tier` laid as the run lays it: its assemblies, tier 2's machines, tier 3's post.
func _room(tier: int, id: StringName, mirrored: bool) -> RoomLayout:
	var layout := RoomTemplates.make(id, mirrored, null, hash([id, mirrored]))
	var def := Tiers.def(tier)
	if def.postal:
		POSTAL_ROOMS.lay(layout)
	if def.machines:
		Workshops.lay(layout, 1, hash([id, mirrored]), false)
	return layout


func _names(tier: int, path: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(Tiers.def(tier).reality.get(path, []) as Array)
	return out


func _none() -> Array[StringName]:
	return []


## Every thing of the four tiers, once.
func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	for tier in TIERS:
		for path: StringName in Tiers.PATHS:
			for name in _names(tier, path):
				if not out.has(name):
					out.append(name)
	return out


## How many rooms of the tiers it is on take `name`.
func _rooms_of(name: StringName) -> int:
	var count := 0
	var one: Array[StringName] = [name]
	for tier in TIERS:
		for path: StringName in Tiers.PATHS:
			if _names(tier, path).has(name):
				for id: StringName in RoomTemplates.tier_pool(path, tier):
					count += 1 if THINGS.lay(_room(tier, id, false), one, _none(), 7) != &"" else 0
	return count


## The breakthrough `name` waits for.
func _after(name: StringName) -> int:
	var after: int = Assemblies.info(name)["after_breakthrough"]
	return after


func _solid(name: StringName) -> bool:
	return Kit.block_of(name) != Vector2.ZERO


func _things_in(layout: RoomLayout) -> int:
	var count := 0
	var all := _all()
	for item in layout.decor:
		count += 1 if all.has(StringName(str(item.get("kit", "")))) else 0
	for index in layout.obstacles.size():
		count += 1 if all.has(StringName(String(layout.obstacle_kind(index)).trim_prefix(PropScale.KIT_PREFIX))) else 0
	return count


## What the run and the look read of a layout, to compare.
func _shape(layout: RoomLayout) -> String:
	return var_to_str([layout.obstacles, layout.obstacle_kinds, layout.obstacle_yaws, layout.obstacle_breaks, layout.decor, layout.mounts])
