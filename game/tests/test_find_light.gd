## The light over a find the hero is to take (pickups/find_beam_look.gd): an upgrade, an augmentation and a trophy are
## seen without a search - up in a cleared room, dark in a fight, breathing with no blink, at the screen's edge toward a
## find out of the frame. No colour of a signal: the finds cold white, the trophy amber. The scrap keeps its own look.
extends TestCase

const STUB_DIRECTOR := preload("res://tests/stubs/director_stub.gd")
const FIGHT := RunDirector.State.FIGHT
const CLEARED := RunDirector.State.CLEARED

var _camera: Camera3D
var _director: STUB_DIRECTOR


func _room(state: RunDirector.State) -> void:
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 14.0, 10.0)
	_camera.rotation.x = deg_to_rad(-55.0)
	add_node(_camera)
	_camera.make_current()
	_director = STUB_DIRECTOR.new()
	add_node(_director)
	_director.add_to_group(Groups.RUN_DIRECTOR)
	_director.state = state


func _lay(pickup: Node3D, at: Vector3 = Vector3.ZERO) -> Node3D:
	pickup.position = at
	return add_node(pickup) as Node3D


func _trophy() -> AugmentPickup:
	var pickup := AugmentPickup.new()
	pickup.trophy = true
	return pickup


func _part(pickup: Node3D, part: String) -> MeshInstance3D:
	return pickup.get_node(NodePath("Beam/" + part)) as MeshInstance3D


func _light(part: MeshInstance3D) -> Color:
	return (part.material_override as StandardMaterial3D).albedo_color


func test_every_find_to_take_stands_in_its_light() -> bool:
	_room(CLEARED)
	var trophy := _lay(_trophy(), Vector3(4.0, 0.0, 0.0))
	var finds: Array[Node3D] = [_lay(UpgradePickup.new()), _lay(AugmentPickup.new(), Vector3(-4.0, 0.0, 0.0)), trophy]
	await seconds(1.0)
	for find in finds:
		for part: String in ["Column", "Through", "Pool"]:
			check(_part(find, part).visible and _light(_part(find, part)).a > 0.1, "%s: its %s up" % [find.name, part])
		var tint := _light(_part(find, "Column"))
		if find == trophy:
			check_eq(Color(tint, 1.0), FindLook.AMBER, "the trophy's amber")
		else:
			check(tint.s < 0.2 and tint.v > 0.8, "a cold white, no signal: %s" % tint)
		for lamp in find.find_children("*", "Light3D", true, false):
			var lit := (lamp as Light3D).light_color
			check(absf(lit.h - Palette.HERO.h) > 0.05 or lit.s < 0.2, "no lamp of the hero's teal: %s" % lit)
	var scrap := RewardPickup.new()
	scrap.parcel = true
	_lay(scrap, Vector3(0.0, 0.0, 3.0))
	check(scrap.get_node_or_null(^"Beam") == null, "the scrap as it was")
	return true


func test_dark_in_a_fight_up_when_the_room_is_cleared() -> bool:
	_room(FIGHT)
	var find := _lay(AugmentPickup.new(), Vector3(40.0, 0.0, 0.0))
	await seconds(1.0)
	for part: String in ["Column", "Through", "Pool", "Edge"]:
		check(not _part(find, part).visible, "an elite's container in the middle of the fight: no %s" % part)
	_director.set_state(CLEARED)
	await seconds(1.0)
	for part: String in ["Column", "Through", "Pool", "Edge"]:
		check(_part(find, part).visible, "the room cleared: its %s" % part)
	return true


func test_it_breathes_and_never_blinks() -> bool:
	_room(CLEARED)
	var column := _part(_lay(UpgradePickup.new()), "Column")
	await seconds(1.0)
	var most := 0.0
	var least := INF
	var turns := 0
	var before := _light(column).a
	var way := 0.0
	const LONG := 6.0
	for i in roundi(LONG * 10.0):
		await seconds(0.1)
		var now := _light(column).a
		if way != 0.0 and signf(now - before) != way:
			turns += 1
		way = signf(now - before)
		before = now
		most = maxf(most, now)
		least = minf(least, now)
	check(least > most * 0.75, "never near out: %.2f of %.2f" % [least, most])
	check(turns >= 3 and turns <= 6, "up and down once in 2-3 s: %d turns in %.0f s" % [turns, LONG])
	return true


func test_out_of_the_frame_the_edge_toward_it_is_lit() -> bool:
	_room(CLEARED)
	var find := _lay(UpgradePickup.new())
	var edge := _part(find, "Edge")
	await seconds(1.0)
	check(not edge.visible, "in the frame: nothing at the edge")
	var screen := _camera.get_viewport().get_visible_rect()
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		find.position = way * 40.0
		await seconds(0.5)
		check(edge.visible, "%s of the frame: the edge lit" % way)
		var off := _camera.unproject_position(edge.global_position) - screen.get_center()
		var toward := off / (screen.size * 0.5)
		check(toward.dot(Vector2(way.x, way.z)) > 0.8, "at the side it lies on: %s" % toward)
	find.position = Vector3.ZERO
	await seconds(0.5)
	check(not edge.visible, "back in the frame: out")
	return true
