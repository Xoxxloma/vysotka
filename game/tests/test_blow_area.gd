extends TestCase
## Where an area blow lands (BlowArea): each shape takes the points in it and none past its edges, strikes the hero in
## it and not one behind a wall, and is drawn; the bag of ids sent one after another (core/shuffle.gd bag) keeps its
## counts and repeats none while another is left.

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const CREEP := preload("res://enemies/creep.tscn")
const SHUFFLE := preload("res://core/shuffle.gd")
const AT := Vector3(1.0, 0.0, -2.0)


func test_each_shape_takes_what_is_in_it() -> bool:
	var circle := BlowArea.circle(AT, 2.0)
	check(circle.has(AT) and circle.has(AT + Vector3(1.9, 1.0, 0.0)), "in the circle, any height")
	check(not circle.has(AT + Vector3(2.1, 0.0, 0.0)), "past the circle")
	var ring := BlowArea.ring(AT, 2.0, 5.0)
	check(ring.has(AT + Vector3(0.0, 0.0, 3.0)), "in the ring")
	check(not ring.has(AT + Vector3(0.0, 0.0, 1.5)) and not ring.has(AT + Vector3(0.0, 0.0, 5.5)), "the ring's hole and outside")
	var sector := BlowArea.sector(AT, Vector3.RIGHT, 60.0, 7.0)
	check(sector.has(AT + Vector3(6.0, 0.0, 0.0)) and sector.has(AT + Vector3(5.0, 0.0, 2.7)), "in the sector, to 30 degrees")
	check(not sector.has(AT + Vector3(5.0, 0.0, 3.2)) and not sector.has(AT + Vector3(-1.0, 0.0, 0.0)), "beside and behind it")
	var strip := BlowArea.strip(AT, Vector3.BACK, 6.0, 1.4)
	check(strip.has(AT + Vector3(0.6, 0.0, 5.9)), "in the strip")
	check(not strip.has(AT + Vector3(0.8, 0.0, 3.0)) and not strip.has(AT + Vector3(0.0, 0.0, -0.2)), "beside and behind the strip")
	return true


## Round a block: so far from its edge on every side of it; a ring of that, a sector seen from its middle.
func test_round_a_block() -> bool:
	var rect := Rect2(-1.0, -3.0, 2.0, 6.0)
	var whole := BlowArea.round_block(rect, 1.5)
	check(whole.has(Vector3(2.4, 0.0, 2.9)) and whole.has(Vector3(0.0, 0.0, -4.4)), "by its side, behind its end")
	check(not whole.has(Vector3(2.6, 0.0, 0.0)) and not whole.has(Vector3(2.3, 0.0, 4.3)), "past it, past its corner")
	var ring := whole.band(0.5, 1.5)
	check(ring.has(Vector3(2.0, 0.0, 0.0)) and not ring.has(Vector3(1.3, 0.0, 0.0)) and not ring.has(Vector3(0.0, 0.0, 0.0)), "a ring of it")
	var sector := BlowArea.block_sector(rect, 1.5, Vector3.RIGHT, 80.0)
	check(sector.has(Vector3(2.4, 0.0, 1.0)), "in its sector")
	check(not sector.has(Vector3(-2.0, 0.0, 0.0)) and not sector.has(Vector3(0.0, 0.0, 4.0)), "behind it, by its end")
	check_near(sector.block_reach(Vector3.BACK, 1.5), 4.5, "so far out at its end", 0.01)
	return true


func test_the_hero_in_it_is_struck_and_its_red_drawn() -> bool:
	var room := FIGHT.new(self, Vector3(3.0, 0.0, 0.0), Vector2(20.0, 16.0))
	var body := room.enemy(CREEP, Vector3(-5.0, 0.0, 0.0))
	await physics_frames(3)
	var telegraph := body.make_telegraph()
	var shapes: Array[BlowArea] = [
		BlowArea.circle(Vector3.ZERO, 4.0), BlowArea.ring(Vector3.ZERO, 2.0, 4.0),
		BlowArea.sector(Vector3.ZERO, Vector3.RIGHT, 60.0, 4.0), BlowArea.strip(Vector3.ZERO, Vector3.RIGHT, 4.0, 1.0),
		BlowArea.round_block(Rect2(-1.0, -2.0, 2.0, 4.0), 2.5), BlowArea.round_block(Rect2(-1.0, -2.0, 2.0, 4.0), 2.5).band(1.0, 2.5),
		BlowArea.block_sector(Rect2(-1.0, -2.0, 2.0, 4.0), 2.5, Vector3.RIGHT, 80.0),
	]
	for area in shapes:
		check_eq(area.victims(body).size(), 1, "the hero in it")
		telegraph.clear()
		area.draw(telegraph, area.outline(body), 0.5)
		check(telegraph.visible, "its red is drawn")
	check(BlowArea.ring(Vector3.ZERO, 4.0, 6.0).victims(body).is_empty(), "short of the ring")
	check(BlowArea.sector(Vector3.ZERO, Vector3.LEFT, 60.0, 4.0).victims(body).is_empty(), "behind the sector")
	room.close()
	return true


func test_a_bag_keeps_its_counts_and_repeats_none() -> bool:
	for draw_seed in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = draw_seed
		var bag := SHUFFLE.bag({&"a": 3, &"b": 2, &"c": 1}, &"b", rng)
		check_eq(bag.size(), 6, "all of them")
		check_eq([bag.count(&"a"), bag.count(&"b"), bag.count(&"c")], [3, 2, 1], "each its count")
		check(bag[0] != &"b", "not the last one sent first")
		for index in range(1, bag.size()):
			check(bag[index] != bag[index - 1], "seed %d: %s" % [draw_seed, bag])
	return true
