## Rules §8н.6 (task 19, the rooms' transitions): what a room's build reads from
## the disk - the props' models and pictures, the posters, the floors, the
## hologram's figure - asked of the loader's threads at a run's start and held
## (PropPreload); none headless.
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
