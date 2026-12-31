## The post's things of tier 3's halls (tier3.md §3.12): the reception's parcel locker, the models of the pneumatic post.
## The way behind the walls - test_service_ways.
extends TestCase

const LOCKER := &"kit:bureau_locker"


func test_the_reception_has_a_parcel_locker_by_a_wall() -> bool:
	var layout := RoomTemplates.make(&"t3_reception")
	var held: Array[int] = []
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == LOCKER:
			held.append(index)
	check_eq(held.size(), 1, "the reception's postal thing: the parcel locker")
	for index in held:
		var rect := layout.obstacles[index]
		var half := layout.size * 0.5
		var off_wall := minf(minf(rect.position.x + half.x, half.x - rect.end.x), minf(rect.position.y + half.y, half.y - rect.end.y))
		check(off_wall < 0.01, "flush with a wall (%.2f m off)" % off_wall)
		var solids := Assemblies.solids_of(layout)
		solids.remove_at(index)
		check(Assemblies.keeps_the_ways(rect, layout, solids), "keeps the ways (R-55) at %s" % rect)
		check_eq(layout.obstacle_break(index), RoomLayout.BREAK_COVER, "breaks as the tier's furniture")
	return true


func test_the_postal_models_are_there_without_signal_colours() -> bool:
	for prop: String in ["capsule_rack", "capsule_sorter", "parcel_cart", "parcel_locker"]:
		check(PropModels.scene_of(prop) != null, prop + "'s model loads")
		var picture := load(PropModels.PROPS_DIR.path_join(prop).path_join("model_0.png")) as Texture2D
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
