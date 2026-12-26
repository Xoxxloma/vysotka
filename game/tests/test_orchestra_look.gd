## The sections of the Conductor's orchestra (art/orchestra_section_look.gd): they play without a stop, a warning shows
## on themselves, broken they are no danger, in the end they lie on their stands.
extends TestCase

const LOOK := preload("res://art/orchestra_section_look.gd")
## The musicians each section has on its riser (docs/tasks/121_conductor_rework.md, «Сцена»).
const PEOPLE: Dictionary[StringName, int] = {LOOK.STRINGS: 3, LOOK.BRASS: 2, LOOK.DRUMS: 1}
const WARN := 0.9


func _section(kind: StringName) -> LOOK:
	var look := LOOK.new()
	add_node(look)
	look.build(kind)
	return look


## The right hand of each of its musicians.
func _hands(look: LOOK) -> Array[Vector3]:
	return _bones(look, "RightHand")


func _bones(look: LOOK, bone: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for each in look.musicians:
		var skeleton := each.look.skeleton
		var index := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone)
		out.append((skeleton.global_transform * skeleton.get_bone_global_pose(index)).origin)
	return out


static func _moved(one: Array[Vector3], two: Array[Vector3]) -> Array[float]:
	var out: Array[float] = []
	for index in one.size():
		out.append(one[index].distance_to(two[index]))
	return out


func test_each_section_plays_all_the_time() -> bool:
	for kind in PEOPLE:
		var look := _section(kind)
		check_eq(look.musicians.size(), PEOPLE[kind], "%s: its musicians" % kind)
		await seconds(0.3)
		var longest: Array[float] = []
		longest.resize(look.musicians.size())
		longest.fill(0.0)
		var was := _hands(look)
		for turn in 8:
			await seconds(0.25)
			var moved := _moved(was, _hands(look))
			for index in moved.size():
				longest[index] = maxf(longest[index], moved[index])
		for index in longest.size():
			check(longest[index] > 0.03, "%s: the musician %d moves as he plays: %.2f m" % [kind, index, longest[index]])
		look.queue_free()
	return true


func test_a_warning_shows_on_the_section() -> bool:
	for kind in PEOPLE:
		var look := _section(kind)
		await seconds(0.3)
		var cold := look.spot.light_color
		var played := _hands(look)
		look.warn(&"legato", WARN)
		await seconds(WARN * 0.95)
		for index in played.size():
			check(_moved(played, _hands(look))[index] > 0.15, "%s: the musician %d takes his instrument up" % [kind, index])
		var red := look.spot.light_color
		check(red.r - red.g > cold.r - cold.g + 0.4, "%s: its light is red" % kind)
		look.strike(&"legato")
		await seconds(1.2)
		check_eq(look.state, LOOK.State.PLAYING, "%s: it plays on after its blow" % kind)
		check(look.spot.light_color.is_equal_approx(cold), "%s: its light as it was" % kind)
		look.queue_free()
	return true


func test_a_broken_section_is_no_danger() -> bool:
	for kind in PEOPLE:
		var look := _section(kind)
		await seconds(0.3)
		var played := _hands(look)
		look.silence()
		await seconds(1.0)
		var hung := _hands(look)
		await seconds(0.5)
		var still := _moved(hung, _hands(look))
		check(not look.spot.visible, "%s: the light off it" % kind)
		for index in played.size():
			check(_moved(played, hung)[index] > 0.1, "%s: the musician %d lets his instrument down" % [kind, index])
			check(still[index] < 0.06, "%s: he plays no more: %.2f m" % [kind, still[index]])
			check(not look.musicians[index].look.spot.visible, "%s: no red under the musician %d" % [kind, index])
		look.warn(&"legato", WARN)
		check_eq(look.state, LOOK.State.SILENT, "%s: silent, it warns of nothing" % kind)
		look.revive()
		await seconds(1.0)
		check(look.spot.visible and look.musicians[0].look.spot.visible, "%s: whole again, it plays" % kind)
		look.queue_free()
	return true


func test_in_the_end_they_lie_on_their_stands() -> bool:
	for kind: StringName in [LOOK.STRINGS, LOOK.BRASS]:
		var look := _section(kind)
		await seconds(0.3)
		var stood := _bones(look, "Head")
		look.collapse()
		await seconds(2.0)
		var lie := _bones(look, "Head")
		for index in stood.size():
			check(lie[index].y < stood[index].y - 0.8, "%s: the musician %d is down: %.2f m from %.2f" % [kind, index, lie[index].y, stood[index].y])
		await seconds(1.0)
		var stirred: float = _moved(lie, _bones(look, "Head")).max()
		check(stirred < 0.05, "%s: and stay there" % kind)
		look.queue_free()
	return true


func test_the_lid_claps_and_the_mallets_beat() -> bool:
	var look := _section(LOOK.DRUMS)
	var pianist := look.musicians[0].look as LOOK.PIANIST
	var lids := Vector2(INF, -INF)
	for frame in 60:
		await tree.process_frame
		lids = Vector2(minf(lids.x, pianist.lid_open()), maxf(lids.y, pianist.lid_open()))
	check(lids.y - lids.x > 0.1, "the lid goes up and down to the waltz: %.2f-%.2f" % [lids.x, lids.y])
	look.silence()
	await seconds(1.0)
	check(pianist.lid_open() < 0.05, "broken, it is shut")
	return true
