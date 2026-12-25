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
