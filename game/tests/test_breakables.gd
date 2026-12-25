## Rules §2а: the hero's blows break things - a small thing at any blow, a cover at `break/cover_hits` heavy ones, his dash through small things;
## broken: out of the way, its look sunk or swapped, debris capped by `break/debris_max` and gone after `break/debris_sec`,
## a splinter decal, Events.thing_broken; a bearing obstacle never breaks.
extends TestCase

const WALL_SLAM := preload("res://art/wall_slam_look.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const HERO := Vector3(0.0, 0.0, 6.0)
## A table across the room ahead of the hero (-Z), a stool by it, a column.
const TABLE := Rect2(-1.0, 3.6, 2.0, 0.8)
const STOOL := Rect2(3.0, 3.8, 0.5, 0.5)
const COLUMN := Rect2(-4.0, 3.6, 0.8, 0.8)

var _arena: Arena
var _broken: Array = []


func cleanup() -> void:
	super.cleanup()
	for key: StringName in Breakables.TUNING:
		Tuning.set_value(key, Breakables.TUNING[key])
	if Events.thing_broken.is_connected(_on_broken):
		Events.thing_broken.disconnect(_on_broken)


func _begin() -> void:
	for key: StringName in Breakables.TUNING:
		Tuning.set_value(key, Breakables.TUNING[key])
	var layout := RoomLayout.new()
	layout.id = &"breakables_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.obstacles = [TABLE, STOOL, COLUMN] as Array[Rect2]
	layout.obstacle_breaks = [RoomLayout.BREAK_COVER, RoomLayout.BREAK_SMALL, RoomLayout.BREAK_BEARING] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_broken.clear()
	Events.thing_broken.connect(_on_broken)


func _on_broken(thing: Node3D, break_class: StringName, cause: StringName) -> void:
	_broken.append([thing, break_class, cause])


func _thing(index: int) -> Breakable:
	for thing in Breakables.of(_arena):
		if thing.index == index:
			return thing
	return null


## The hero's blow from just south of `rect`, facing it.
func _blow(rect: Rect2, heavy: bool) -> int:
	var origin := Vector3(rect.get_center().x, 1.0, rect.end.y + 0.6)
	return Breakables.strike_arc(_arena, origin, Vector3.FORWARD, 1.2, deg_to_rad(60.0), heavy)


func test_the_room_s_things_that_break_are_its_small_ones_and_covers() -> bool:
	_begin()
	await physics_frames(2)
	check(_thing(0) != null and _thing(0).break_class == Breakable.COVER, "§2а the table: a cover")
	check(_thing(1) != null and _thing(1).break_class == Breakable.SMALL, "§2а the stool: a small thing")
	check(_thing(2) == null, "§2а the column bears: it never breaks")
	check_eq(_thing(0).hits_left(), 3, "§2а a cover takes 3 heavy blows")
	return true


func test_a_cover_takes_three_heavy_blows_and_none_of_a_series() -> bool:
	_begin()
	await physics_frames(2)
	var table := _thing(0)
	var body := _arena.get_node(^"Geometry/Obstacle0") as CollisionObject3D
	for i in 5:
		_blow(TABLE, false)
	check(not table.is_broken() and table.hits_left() == 3, "§2а the blows of a series do not take it")
	_blow(TABLE, true)
	_blow(TABLE, true)
	check(not table.is_broken() and table.hits_left() == 1, "two heavy ones: one left")
	check(body.collision_layer != 0, "control: still in the way")
	check_eq(_blow(TABLE, true), 1, "the third breaks it")
	check(table.is_broken(), "broken")
	check(_arena.layout.is_broken(0) and body.collision_layer == 0, "§2а.2 out of the way: a body, a shot go through (Arena.break_obstacle)")
	check_eq(_broken.size(), 1, "Events.thing_broken once")
	if _broken.size() == 1:
		check(_broken[0][0] == table and _broken[0][1] == Breakable.COVER and _broken[0][2] == Breakable.CAUSE_HIT, "the table, a cover, by a blow: %s" % [_broken[0]])
	var debris := Breakables.debris_count(_arena)
	check(debris >= 5 and debris <= 6, "§2а.1 a cover: 5-6 pieces of debris, %d" % debris)
	check(table.decal() != null and table.decal().is_inside_tree(), "§2а.1 a decal of splinters on the floor")
	_blow(TABLE, true)
	check_eq(_broken.size(), 1, "broken stays broken: no second break")
	return true


func test_a_small_thing_breaks_at_any_blow_without_a_hit_stop() -> bool:
	_begin()
	await physics_frames(2)
	var stops: Array[float] = []
	var on_stop := func(seconds: float) -> void: stops.append(seconds)
	Events.hit_stop_requested.connect(on_stop)
	check_eq(_blow(STOOL, false), 1, "§2а a small thing: any blow")
	Events.hit_stop_requested.disconnect(on_stop)
	check(_thing(1).is_broken(), "the stool is broken")
	check(stops.is_empty(), "§2а.9 no hit-stop for a small thing")
	var debris := Breakables.debris_count(_arena)
	check(debris >= 3 and debris <= 4, "3-4 pieces of debris, %d" % debris)
	return true


func test_debris_is_gone_after_its_seconds_and_never_more_than_its_most() -> bool:
	_begin()
	Tuning.set_value(&"break/debris_sec", 0.5)
	Tuning.set_value(&"break/debris_max", 4.0)
	await physics_frames(2)
	_blow(STOOL, false)
	_thing(0).break_now(Breakable.CAUSE_HIT)
	check(Breakables.debris_count(_arena) <= 4, "§2а.1 never more than break/debris_max: %d" % Breakables.debris_count(_arena))
	await seconds(0.7)
	check_eq(Breakables.debris_count(_arena), 0, "§2а.1 gone after break/debris_sec")
	check(_thing(0).decal() != null, "the decal stays")
	return true


func test_the_broken_look_is_sunk_while_there_is_no_broken_model() -> bool:
	_begin()
	await physics_frames(2)
	var table := _thing(0)
	check(table.look != null or not RoomLook.available(), "with the art, the table wears its look (Geometry/Look/Obstacle0)")
	if table.look == null:
		return true
	var parts := Breakable.parts_of(table.look)
	var heights: Array[float] = []
	for part in parts:
		heights.append(part.scale.y)
	table.break_now(Breakable.CAUSE_HIT)
	var swapped_count := 0
	for i in parts.size():
		var part := parts[i]
		var model := Breakable.model_of(part)
		var swapped := model != null and not model.visible and Breakable.broken_piece_of(model) != null
		if swapped:
			swapped_count += 1
		check(swapped or part.scale.y < heights[i] * 0.6, "%s: the broken model in its place, or sunk" % part.name)
	print("  parts %d, swapped for broken models %d" % [parts.size(), swapped_count])
	return true


func test_a_broken_model_stands_where_the_whole_one_stood() -> bool:
	var whole := AABB(Vector3(-0.5, 0.0, -0.3), Vector3(1.0, 0.8, 0.6))
	var broken := AABB(Vector3(-1.2, -0.1, -0.5), Vector3(2.0, 0.4, 1.2))
	var at := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 1.5), Vector3(3.0, 0.2, -1.0))
	var placed := Breakable.broken_transform(at, whole, broken)
	var whole_foot := at * Vector3(0.0, 0.0, 0.0)
	var broken_foot := placed * Vector3(broken.get_center().x, broken.position.y, broken.get_center().z)
	check(broken_foot.is_equal_approx(whole_foot), "its bottom and centre where the whole one's were: %s %s" % [broken_foot, whole_foot])
	check_near(placed.basis.get_scale().x, 1.5 * 1.0 / 2.0, "as wide as the whole one", 0.001)
	return true


func test_a_thing_of_a_kit_breaks_alone_and_with_what_it_stands_on() -> bool:
	_begin()
	await physics_frames(2)
	# A cup on the table and a bottle on the floor: small things of a kit.
	var holder := _arena.get_node_or_null(^"Geometry/Look/Obstacle0") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Obstacle0"
		var look := Node3D.new()
		look.name = RoomKit.LOOK_NAME
		_arena.get_node(^"Geometry").add_child(look)
		look.add_child(holder)
	var cup := _item(Vector3(TABLE.get_center().x, 0.85, TABLE.get_center().y))
	holder.add_child(cup)
	cup.global_position = Vector3(TABLE.get_center().x, 0.85, TABLE.get_center().y)
	var bottle := _item(Vector3.ZERO)
	_arena.add_child(bottle)
	bottle.global_position = Vector3(6.0, 0.1, 0.0)
	Breakables.build(_arena)
	await physics_frames(2)
	var items := Breakables.of(_arena).filter(func(thing: Breakable) -> bool: return thing.index < 0)
	check_eq(items.size(), 2, "§2а the small things of a kit break too")
	var by_bottle := Breakables.strike_arc(_arena, Vector3(6.0, 1.0, 0.8), Vector3.FORWARD, 1.2, deg_to_rad(60.0), false)
	check_eq(by_bottle, 1, "the bottle at a blow")
	_thing(0).break_now(Breakable.CAUSE_HIT)
	var cup_thing: Breakable = null
	for thing in items:
		if thing.look == cup:
			cup_thing = thing
	check(cup_thing != null and cup_thing.is_broken(), "the cup on the table broke with it")
	return true


func _item(_at: Vector3) -> Node3D:
	var item := Node3D.new()
	item.name = "Cup"
	item.add_to_group(Groups.BREAKABLE)
	item.set_meta(&"break_class", Breakable.SMALL)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.2, 0.2, 0.2)
	mesh.mesh = box
	item.add_child(mesh)
	return item


## The hero's blows through the fists: a punch of a series leaves a cover be, the
## finisher and the strike out of a dash count.
func test_the_fists_strike_the_things_in_their_arc() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(Vector3(TABLE.get_center().x, 0.0, TABLE.end.y + 0.7))
	player.set_aim_override(Vector3.FORWARD)
	await physics_frames(5)
	var fists := player.get_node(^"WeaponMount/Fists") as Fists
	var table := _thing(0)
	# The arc of the fists (§8м: Fists._strike takes its arc).
	var arc: float = Fists.TUNING[&"fists/arc_deg"]
	fists.call(&"_strike", Vector3.FORWARD, 10.0, 0.0, &"", arc)
	check_eq(table.hits_left(), 3, "a punch of a series: the cover stands")
	fists.call(&"_strike", Vector3.FORWARD, 10.0, 0.0, Fists.FINISHER_TAG, arc)
	fists.call(&"_strike", Vector3.FORWARD, 10.0, 0.0, Fists.DASH_STRIKE_TAG, arc)
	check_eq(table.hits_left(), 1, "the finisher and the strike out of a dash: heavy")
	return true


func test_the_hero_s_dash_breaks_the_small_things_he_runs_through() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(Vector3(STOOL.get_center().x, 0.0, STOOL.end.y + 2.0))
	player.set_aim_override(Vector3.FORWARD)
	await physics_frames(70)
	check(not _thing(1).is_broken(), "control: whole before the dash")
	await physics_frames(1)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await seconds(0.5)
	check(_thing(1).is_broken(), "§2а the dash breaks a small thing")
	if not _broken.is_empty():
		check_eq(_broken[0][2], Breakable.CAUSE_DASH, "by the dash")
	check(not _thing(0).is_broken(), "never a cover")
	return true


## A part that wears a prop with a broken model is swapped for it, standing where
## it stood; one already broken (its meta *_broken) or saying nothing is not.
func test_a_part_wearing_a_prop_is_swapped_for_its_broken_model() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	var item := Node3D.new()
	item.set_meta(&"prop", "stool")
	holder.add_child(item)
	var model := Node3D.new()
	model.name = "Model"
	model.set_meta(&"prop", "stool")
	model.position = Vector3(0.1, 0.0, 0.2)
	item.add_child(model)
	check(Breakable.model_of(item) == model, "the model, deepest first: what is drawn")
	check_eq(Breakable.prop_of(model), "stool", "its prop by its meta")
	var broken := Node3D.new()
	broken.set_meta(&"prop", "stool_broken")
	check_eq(Breakable.prop_of(broken), "", "already broken: nothing to swap")
	broken.free()
	# Out of the tree, freed here, or they leak.
	var bare := Node3D.new()
	check_eq(Breakable.prop_of(bare), "", "saying nothing: nothing to swap")
	bare.free()
	if PropModels.scene_of("stool_broken") == null:
		check(true, "no broken stool in this clone: the stand-in is tested above")
		return true
	var thing := Breakable.new().setup(Breakable.SMALL, -1, Rect2(-0.3, -0.3, 0.6, 0.6), holder, null)
	add_node(thing)
	thing.break_now(Breakable.CAUSE_HIT)
	var swapped := Breakable.broken_piece_of(model)
	check(swapped != null and not model.visible, "the broken stool in its place, the whole one hidden")
	if swapped != null:
		check(swapped.get_parent() == item and (swapped.get_meta(&"prop", "") == "" or str(swapped.get_meta(&"prop", "")).ends_with("_broken")), "beside the whole one, never swapped again")
	return true


## The dust is soft round clouds - a radial picture fading at its edge - 4 to 8, light grey and see-through, gone within 1 s;
## small dark chips fly besides the debris and are no debris (no cap, no count).
func test_the_dust_is_soft_round_clouds_and_dark_chips_fly() -> bool:
	_begin()
	await physics_frames(2)
	var cloud := DustCloud.puff(Vector3(5.0, 0.0, 5.0), _arena)
	check(cloud.puff_count() >= DustCloud.PUFFS_MIN and cloud.puff_count() <= DustCloud.PUFFS_MAX, "4-8 puffs: %d" % cloud.puff_count())
	var picture := DustCloud.soft_texture()
	check(picture.fill == GradientTexture2D.FILL_RADIAL, "round")
	check_near(picture.gradient.sample(1.0).a, 0.0, "nothing at its edge", 0.001)
	check(picture.gradient.sample(0.0).a > 0.9, "dense at its middle")
	for mesh in cloud.find_children("*", "MeshInstance3D", false, false):
		var material := (mesh as MeshInstance3D).material_override as StandardMaterial3D
		check(material.albedo_texture == picture and material.albedo_color.a < 0.7 and material.albedo_color.r > 0.6, "light grey, see-through, soft")
	await seconds(DustCloud.SEC + 0.1)
	check(not is_instance_valid(cloud), "gone within 1 s")
	_thing(1).break_now(Breakable.CAUSE_HIT)
	var chips := _arena.get_tree().get_nodes_in_group(Breakables.CHIPS_GROUP)
	check(chips.size() >= Breakables.CHIPS.x, "dark chips fly: %d" % chips.size())
	check(not chips.is_empty() and ((chips[0] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.v < 0.3, "dark")
	check(Breakables.debris_count(_arena) <= 4, "and are no debris")
	await seconds(Breakables.CHIP_SEC.y + 0.1)
	check(_arena.get_tree().get_nodes_in_group(Breakables.CHIPS_GROUP).is_empty(), "gone within 1.4 s")
	return true


## Engineering §11.1: a crowd pushed into itself raises a dozen clouds in one tick, so no puff brings a material or a
## mesh of its own; each fades by itself all the same.
func test_a_dozen_clouds_make_no_look_of_their_own() -> bool:
	_begin()
	await physics_frames(2)
	var looks: Dictionary[Material, bool] = {}
	var meshes: Dictionary[Mesh, bool] = {}
	for index in 12:
		var cloud := WALL_SLAM.dust(Vector3(float(index) * 0.5, 0.0, 5.0), _arena)
		for mesh: MeshInstance3D in cloud.find_children("*", "MeshInstance3D", false, false):
			looks[mesh.material_override] = true
			meshes[mesh.mesh] = true
	check_eq(looks.size(), 2, "the light grey and the dark one, no more")
	check_eq(meshes.size(), 1, "one quad")
	var older := DustCloud.puff(Vector3(2.0, 0.0, 2.0), _arena)
	await seconds(DustCloud.SEC * 0.4)
	var younger := DustCloud.puff(Vector3(4.0, 0.0, 2.0), _arena)
	var faded: Array[float] = []
	for cloud: DustCloud in [older, younger]:
		faded.append((cloud.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D).transparency)
	check(faded[0] > faded[1] + 0.2, "the older the fainter, each by itself: %s" % [faded])
	return true
