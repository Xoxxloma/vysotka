## Task 77.6c (docs/tasks/77_playtest_task76.md; the author on tier 3: «станки убрать с лвл 2
## и вот как раз что то почтовое добавить», on the four concepts: «можешь делать все 4»):
## tier 3's «Пневмопочта» rooms (tier 2's forms t2_cable_tunnel, t2_vent_box, t2_tech_floor)
## hold the post's things in place of some workshop kits by the walls - the capsules' rack in
## the tunnel and on the technical floor, the sorter in the ducts' chamber, the parcel cart in
## the tunnel and on the technical floor, the parcel locker on the technical floor - and the
## reception (t3_reception) a parcel locker by the kiosk (.logs/game-developer-3/t77/postal_props.md).
## Tier 2's rooms keep theirs. Each is a cover that breaks (the tier's furniture, 73.3), keeps the
## ways (R-55: a touch or 2.5 m), and a wall unit shows the camera its face, never its back.
extends TestCase

const SOURCE := &"test_postal_rooms77"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const POSTAL := ["bureau_capsules", "bureau_sorter", "bureau_cart", "bureau_locker"]
const WALL_UNITS := ["bureau_capsules", "bureau_sorter", "bureau_locker"]
## What each room of the path holds on tier 3 (postal_props.md).
const WANTED: Dictionary = {
	&"t2_cable_tunnel": ["bureau_capsules", "bureau_cart"],
	&"t2_vent_box": ["bureau_sorter"],
	&"t2_tech_floor": ["bureau_capsules", "bureau_cart", "bureau_locker"],
}

var _director: RunDirector
var _arena: Arena


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies, `tiers` tiers and the roof, the run begun on tier `start`.
func _build(start: int, tiers: int = 3) -> void:
	for pair: Array in [[&"run/structure", 1.0], [&"run/tiers", float(tiers)], [&"run/roof", 1.0], [&"run/start_tier", float(start)],
			[&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"decree/force", 0.0], [&"t3/chief", 0.0]]:
		_knob(pair[0], pair[1])
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	add_node(stub)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE,
			Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, waves, scenes)


## The postal kits of `layout`: obstacle index -> kit name.
static func _postal(layout: RoomLayout) -> Dictionary:
	var out := {}
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index)).trim_prefix("kit:")
		if POSTAL.has(kind):
			out[index] = kind
	return out


## Room `id` of the vents' path started by the director as the first fighting room of the
## tier (the path's other places used up, either version), `mirrored` or not.
func _start(id: StringName, mirrored: bool) -> RoomLayout:
	var plan: TierPlan = _director.run.tier
	for index in plan.size():
		if not TierPlan.FIGHTING.has(plan.type_of(index + 1)):
			continue
		_director.run.path = TierPlan.VENT
		var used := {}
		for other: StringName in RoomTemplates.tier_pool(TierPlan.VENT, _director.run.level):
			used[TierPlan.room_key(other, not mirrored)] = true
			if other != id:
				used[TierPlan.room_key(other, mirrored)] = true
		_director.run.tier_used = used
		_director.run.room = index + 1
		_director.call(&"_start_tier_room")
		await physics_frames(2)
		return _arena.layout
	return null


## R-55 (Assemblies): obstacle `index` of `layout` a touch or a full way off every other
## solid and wall.
static func _keeps_ways(layout: RoomLayout, index: int) -> bool:
	var solids := Assemblies.solids_of(layout)
	solids.remove_at(index)
	return Assemblies.keeps_the_ways(layout.obstacles[index], layout, solids)


func test_tier_3_s_vent_rooms_hold_the_post_s_things() -> bool:
	_build(3)
	_director.begin(7761)
	await physics_frames(3)
	check_eq(_director.run.level, 3, "control: tier 3")
	for id: StringName in WANTED:
		for mirrored: bool in [false, true]:
			var layout: RoomLayout = await _start(id, mirrored)
			check_eq(layout.id, StringName(String(id) + (AssemblyPicks.MIRRORED if mirrored else "")), "control: the room started")
			var held := _postal(layout)
			var names: Array = held.values()
			for name: String in WANTED[id]:
				check(names.has(name), "%s%s holds %s (it holds %s)" % [id, " mirrored" if mirrored else "", name, names])
			for index: int in held:
				var name: String = held[index]
				var what := "%s%s: %s" % [id, " mirrored" if mirrored else "", name]
				check_eq(layout.obstacle_break(index), RoomLayout.BREAK_COVER, what + " breaks as a cover")
				check(_keeps_ways(layout, index), what + " keeps the ways (R-55) at %s" % layout.obstacles[index])
				var yaw := deg_to_rad(layout.obstacle_yaw(index))
				if WALL_UNITS.has(name):
					check(cos(yaw) > -0.5, what + " faces the camera (south or a side), yaw %.0f" % layout.obstacle_yaw(index))
				var holder := _arena.get_node_or_null("Geometry/%s/Obstacle%d" % [RoomLook.LOOK_NAME, index])
				var drawn := holder != null and holder.get_child_count() > 0 and holder.get_child(0) is Kit
				check(drawn, what + " is drawn as its kit")
	return true


func test_tier_2_s_vent_rooms_keep_the_workshop() -> bool:
	_build(2)
	_director.begin(7762)
	await physics_frames(3)
	check_eq(_director.run.level, 2, "control: tier 2")
	for id: StringName in WANTED:
		var layout: RoomLayout = await _start(id, false)
		check_eq(layout.id, id, "control: the room started")
		check(_postal(layout).is_empty(), "%s on tier 2 holds nothing of the post's: %s" % [id, _postal(layout).values()])
	return true


## The post is tier 3's: tier 4's «Изнанка» walks the same forms (RoomTemplates.TIER4_POOL)
## and holds none of its things - the workshop kits by its walls stay.
func test_tier_4_s_backstage_holds_nothing_of_the_post_s() -> bool:
	_build(4, 4)
	_director.begin(7764)
	await physics_frames(3)
	check_eq(_director.run.level, 4, "control: tier 4")
	check(not _director.on_roof(), "control: not the roof")
	for id: StringName in WANTED:
		for mirrored: bool in [false, true]:
			var layout: RoomLayout = await _start(id, mirrored)
			var what := "%s%s on tier 4" % [id, " mirrored" if mirrored else ""]
			check_eq(layout.id, StringName(String(id) + (AssemblyPicks.MIRRORED if mirrored else "")), "control: the room started")
			check(_postal(layout).is_empty(), what + " holds nothing of the post's: %s" % [_postal(layout).values()])
			var workshop := 0
			for index: int in layout.obstacles.size():
				var kind := String(layout.obstacle_kind(index))
				workshop += 1 if kind.begins_with("kit:") and not POSTAL.has(kind.trim_prefix("kit:")) else 0
			check(workshop > 0, what + " keeps its workshop kits")
	return true


func test_the_reception_has_a_parcel_locker_by_a_wall() -> bool:
	var layout := RoomTemplates.make(&"t3_reception")
	var held := _postal(layout)
	check_eq(held.values(), ["bureau_locker"], "the reception's postal thing: the parcel locker")
	for index: int in held:
		var rect := layout.obstacles[index]
		var half := layout.size * 0.5
		var off_wall := minf(minf(rect.position.x + half.x, half.x - rect.end.x), minf(rect.position.y + half.y, half.y - rect.end.y))
		check(off_wall < 0.01, "flush with a wall (%.2f m off)" % off_wall)
		check(_keeps_ways(layout, index), "keeps the ways (R-55) at %s" % rect)
		check_eq(layout.obstacle_break(index), RoomLayout.BREAK_COVER, "breaks as the tier's furniture")
	return true


func test_the_postal_models_are_there_without_signal_colours() -> bool:
	for prop: String in ["capsule_rack", "capsule_sorter", "parcel_cart", "parcel_locker"]:
		check(ObstacleLook.scene_of(prop) != null, prop + "'s model loads")
		var picture := load(ObstacleLook.PROPS_DIR.path_join(prop).path_join("model_0.png")) as Texture2D
		check(picture != null, prop + "'s texture")
		if picture == null:
			continue
		var image := picture.get_image()
		if image.is_compressed():
			image.decompress()
		image.resize(128, 128)
		var hits := 0
		for y in image.get_height():
			for x in image.get_width():
				var c := image.get_pixel(x, y)
				var red := c.r > 0.45 and c.r - maxf(c.g, c.b) > 0.2
				var teal := c.b > 0.4 and c.g > 0.35 and c.r < c.g - 0.15
				hits += 1 if red or teal else 0
		check_eq(hits, 0, prop + ": no red, no teal in its texture")
	return true
