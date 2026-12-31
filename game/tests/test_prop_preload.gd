## §8н.6 (the rooms' transitions): what a room's build reads from the disk - props' models and pictures, posters,
## floors, the hologram's figure - asked of the loader's threads at a run's start and held (PropPreload).
extends TestCase


func test_the_paths_are_what_a_room_reads() -> bool:
	var paths := PropPreload.paths()
	check(paths.size() > 80, "the props' models and pictures: %d" % paths.size())
	check(paths.has("res://art/props/barrel/model.glb"), "a prop's model")
	check(paths.has("res://art/props/posters/poster_tower_1.png"), "a poster")
	check(paths.has(PropPreload.HOLOGRAM), "the hologram's figure")
	var floors := 0
	for path in paths:
		if path.begins_with(PropPreload.FLOOR_DIR):
			floors += 1
	check(floors > 0, "the floors' pictures")
	for path in paths:
		check(ResourceLoader.exists(path), "%s loads" % path)
	return true


## A choice of cards reads nothing from the disk as it opens: every picture a card may show is among the paths.
func test_the_cards_pictures_are_loaded_before_a_choice() -> bool:
	var paths := PropPreload.paths()
	var pictures: Array[String] = []
	for id: StringName in Upgrades.pool():
		pictures.append(CardKind.poster_path(id))
	for id: StringName in ModuleDb.augment_actives() + ModuleDb.passive_ids():
		pictures.append(CardKind.icon_path(id))
	pictures.assign(pictures.filter(func(path: String) -> bool: return ResourceLoader.exists(path)))
	check(not pictures.is_empty(), "control: the cards have pictures")
	var late := pictures.filter(func(path: String) -> bool: return not paths.has(path))
	check(late.is_empty(), "read from the disk as the choice opens: %s" % [late])
	return true


func test_headless_asks_nothing_and_a_request_is_held() -> bool:
	var before := PropPreload.asked()
	check_eq(PropPreload.start(), 0, "headless: nothing asked (the tests' timing as it was)")
	check_eq(PropPreload.asked(), before, "none")
	var some: PackedStringArray = ["res://art/props/posters/poster_tower_1.png", "res://art/props/barrel/model.glb"]
	PropPreload.request(some)
	check(PropPreload.asked() >= 2, "asked")
	# The loader's threads by the wall clock (frames run fast with --fixed-fps).
	var until := Time.get_ticks_msec() + 30000
	while not PropPreload.is_done() and Time.get_ticks_msec() < until:
		await frames(1)
	check(PropPreload.is_done(), "loaded and held")
	check(PropPreload.held() >= 2, "held: %d" % PropPreload.held())
	check_eq(PropPreload.request(some), 0, "never asked twice")
	return true


## §8н.6: the paper posters' pictures made in the worker threads, the same as
## made at once.
func test_the_paper_pictures_baked_in_the_workers_are_the_same() -> bool:
	PosterLook.bake_pictures()
	var until := Time.get_ticks_msec() + 30000
	var all := false
	while not all and Time.get_ticks_msec() < until:
		PosterLook.collect_pictures()
		all = true
		for file in PosterLook.PAPER:
			for fade: float in ([0.0] if PosterLook.TORN.has(file) else PosterLook.FADES):
				all = all and PosterLook.has_picture(file, fade)
		await frames(1)
	check(all, "every paper picture made")
	var file: String = PosterLook.PAPER[2]
	var fade: float = PosterLook.FADES[0]
	var baked := PosterLook.picture(file, fade).get_image()
	var now := PosterLook._source_image(file)
	PosterLook._paper_pixels(now, fade)
	check_eq(baked.get_size(), now.get_size(), "the same size")
	for at: Vector2i in [Vector2i(10, 10), Vector2i(128, 100), Vector2i(200, 250)]:
		check(baked.get_pixelv(at).is_equal_approx(now.get_pixelv(at)), "the same pixel at %s" % at)
	return true


## §8н.6: two holograms with one slogan share its mesh (made once a launch).
func test_the_holograms_share_their_slogans_meshes() -> bool:
	var first := Hologram.new()
	first.seed = 11
	add_node(first)
	var second := Hologram.new()
	second.seed = 11
	add_node(second)
	await frames(1)
	check_eq(first.slogan_text(), second.slogan_text(), "control: one slogan")
	var layer_a := first.slogan.get_child(0) as MeshInstance3D
	var layer_b := second.slogan.get_child(0) as MeshInstance3D
	check(layer_a.mesh == layer_b.mesh, "one mesh, not two")
	check(layer_a.mesh == Hologram.slogan_mesh(first.slogan_text()), "the shared one")
	return true


## A hologram's room pays for its letters as it is built: none of its ad's slogans is made at its first show in a fight.
func test_a_hologram_brings_all_its_slogans() -> bool:
	var ad := Hologram.new()
	ad.seed = 11
	add_node(ad)
	var words := HoloAds.slogan_keys(ad.ad_id).map(func(key: StringName) -> String: return Strings.world(key))
	check(words.size() > 1, "control: it has more than the one it shows")
	var kept: Array[TextMesh] = []
	var made := Performance.get_monitor(Performance.OBJECT_COUNT)
	for text: String in words:
		kept.append(Hologram.slogan_mesh(text))
	check_eq(Performance.get_monitor(Performance.OBJECT_COUNT), made, "none of its slogans is a new mesh")
	var control := Hologram.slogan_mesh("НЕТ ТАКОГО")
	check(Performance.get_monitor(Performance.OBJECT_COUNT) > made and control != null, "control: another's is")
	return true


## §8ю.4: every character's models and clips asked too - the Trio's (her room's
## build), and any new one by its folder.
func test_the_characters_models_and_the_trio_are_asked() -> bool:
	var paths := PropPreload.paths()
	for path in ["res://art/characters/boss_triple/fixed.glb", "res://art/characters/boss_triple/fixed_extra.glb",
			"res://art/characters/boss_triple/anims/mixamo/walk_cook.fbx", "res://art/characters/brute/fixed.glb",
			Roles.BOSS_SCENE]:
		check(paths.has(path), "§8ю.4 asked: %s" % path)
	check_eq(paths.count(PropPreload.HOLOGRAM), 1, "the hologram's figure once")
	for path in paths:
		check(ResourceLoader.exists(path), "%s loads" % path)
	return true


## The tiers' art apart (run/tier_art.gd): what a tier alone asks for is no other's, and nothing of the whole is
## forgotten - each path is some level's.
func test_each_level_asks_for_its_own_art() -> bool:
	const LATHE := "res://art/props/cnc_lathe/model.glb"
	const CREEP := "res://art/characters/creep_blades/fixed.glb"
	const BARREL := "res://art/props/barrel/model.glb"
	var of_all: Dictionary[String, bool] = {}
	for level in range(1, Tiers.levels() + 1):
		var paths := PropPreload.paths_for(level)
		check_eq(paths.has(LATHE), level == 2, "the workshops' lathe on level %d" % level)
		check(paths.has(BARREL), "a barrel, every level's, on level %d" % level)
		check(paths.has(MusicVariants.path_of(Tiers.def(level).music)), "the music of level %d's fights" % level)
		for path in paths:
			of_all[path] = true
	check(PropPreload.paths_for(1).has(CREEP) and not PropPreload.paths_for(4).has(CREEP), "the creep below, not in the palace")
	var forgotten := Array(PropPreload.paths()).filter(func(path: String) -> bool: return not of_all.has(path))
	check(forgotten.is_empty(), "art no level asks for: %s" % [forgotten])
	return true


## Every place of a tier is built of art its level has loaded: a row of tier_art.gd that takes a thing from a tier
## whose rooms show it makes the door read it from the disk.
func test_a_tiers_places_are_built_of_its_own_art() -> bool:
	var arena := Arena.new()
	add_node(arena)
	for level in range(1, Tiers.count() + 1):
		var paths := PropPreload.paths_for(level)
		var def := Tiers.def(level)
		var places: Array[StringName] = [def.boss.arena, StringName(def.prefix + String(PlaceKit.TIER_REST))]
		for path: StringName in def.pools:
			places.append_array(def.pools[path])
		var late: Dictionary[String, StringName] = {}
		var shown := 0
		for place in places:
			var layout := RoomTemplates.make(place, false, null, 4242 + level)
			layout.dress_seed = 77 + level
			arena.build(layout)
			# A meat proxy finds its stance over a few frames in the tree.
			await frames(6)
			for node in arena.find_children("*", "", true, false):
				var file := node.scene_file_path
				if not file.begins_with("res://art/") or node.is_queued_for_deletion():
					continue
				shown += 1
				if not paths.has(file):
					late[file] = place
		check(shown > 0, "control: tier %d's places show models" % level)
		check(late.is_empty(), "tier %d reads from the disk at the door: %s" % [level, late])
	return true


## The next tier's art taken: its own held, the last one's let go, by the models' shelves and copies too.
func test_art_taken_lets_the_rest_go() -> bool:
	const LATHE := "res://art/props/cnc_lathe/model.glb"
	const DESK := "res://art/props/clerk_desk/model.glb"
	const BARREL := "res://art/props/barrel/model.glb"
	PropPreload.take([LATHE, BARREL])
	await _loads_done()
	var item := KitItem.new()
	item.prop = "cnc_lathe"
	item.size = Vector3(2.4, 1.5, 0.9)
	add_node(item)
	item.dress(RandomNumberGenerator.new(), false)
	check(PropModels.scene_of("cnc_lathe") != null and ResourceLoader.has_cached(LATHE), "control: the lathe held and drawn")
	item.free()
	PropPreload.take([DESK, BARREL])
	await _loads_done()
	check(not ResourceLoader.has_cached(LATHE), "the lathe gone from the memory")
	check(ResourceLoader.has_cached(DESK) and ResourceLoader.has_cached(BARREL), "the desk and the barrel held")
	# Back and forth, the loads not done: what is taken last is held, nothing left behind.
	PropPreload.take([LATHE])
	PropPreload.take([DESK])
	PropPreload.take([LATHE, BARREL])
	await _loads_done()
	check(ResourceLoader.has_cached(LATHE) and PropModels.scene_of("cnc_lathe") != null, "the lathe again, on the shelf too")
	check(not ResourceLoader.has_cached(DESK), "the desk gone")
	return true


func _loads_done() -> void:
	var until := Time.get_ticks_msec() + 60000
	while not PropPreload.is_done() and Time.get_ticks_msec() < until:
		await frames(1)
	check(PropPreload.is_done(), "control: the loads done: %d of %d" % [PropPreload.held(), PropPreload.asked()])
