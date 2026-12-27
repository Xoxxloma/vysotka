## The Conductor's stage (art/boss_stage_look.gd, rooms/boss_stage_rooms.gd): a theatre round a whole floor - its
## curtain, its boxes, its rings of sound, its last dark, its chandelier.
extends TestCase

const LOOK := preload("res://art/boss_stage_look.gd")
const ROOMS := preload("res://rooms/boss_stage_rooms.gd")

var _arena: Arena


func _stage() -> LOOK:
	Stage.add_lighting(add_node(Node3D.new()))
	_arena = Arena.new()
	_arena.layout = RoomTemplates.make(&"t4_boss_stage", false, AssemblyPicks.new(), 1, false)
	add_node(_arena)
	await frames(2)
	return _arena.find_child("BossStageLook", true, false) as LOOK


func test_the_theatre_stands_off_the_floor() -> bool:
	var look := await _stage()
	var floor_rect := _arena.layout.bounds()
	check(floor_rect.size.is_equal_approx(PalaceRooms.BOSS_STAGE_SIZE), "the floor is whole")
	check(not ROOMS.portal(_arena.layout).intersects(floor_rect), "the deep stage is past the wall")
	var boxes := ROOMS.boxes(_arena.layout)
	for box in boxes:
		check(not box.room.intersects(floor_rect), "a box is past the wall")
		for door in PalaceRooms.BOSS_STAGE_DOORS:
			check(absf(box.at.x - door.x) > 1.0 or absf(box.at.y - door.y) > (ROOMS.BOX_WIDE + Door.WIDTH) * 0.5, "no box on a way out")
	check(look.find_children("TheatreBox*", "", true, false).size() == boxes.size(), "each box drawn")
	check(look.find_children("*", "CollisionObject3D", true, false).is_empty(), "no body of its own")
	var house := _arena.find_child("ClassicWalls", true, false)
	check(house == null or house.get_child_count() == 0, "no piece of the house's cornice on its walls")
	return true


func test_the_curtain_opens_and_closes() -> bool:
	var look := await _stage()
	check_near(look.portal.aside(), 0.0, "closed as the fight begins")
	check(not look.portal.picture.is_visible_in_tree(), "nothing of the scene over the closed curtain")
	look.curtain(true)
	await seconds(2.0)
	check_near(look.portal.aside(), 1.0, "drawn aside")
	check(look.portal.picture.is_visible_in_tree(), "the colonnade is set behind it")
	look.curtain(false)
	await seconds(2.0)
	check_near(look.portal.aside(), 0.0, "and closed again")
	check(not look.portal.picture.is_visible_in_tree(), "and the scene gone with it")
	return true


func test_a_ring_a_section() -> bool:
	var look := await _stage()
	check(not look.sound.visible, "none before the orchestra plays")
	look.rings(3)
	await seconds(1.0)
	check(look.sound.visible, "the rings are there")
	look.rings(0)
	await seconds(1.0)
	check(not look.sound.visible, "all flown apart")
	return true


func test_the_last_dark_keeps_the_figures_light() -> bool:
	var look := await _stage()
	var figures := tree.get_first_node_in_group(RoomLook.FIGURE_MOON_GROUP) as Light3D
	var moon := tree.get_first_node_in_group(RoomLook.MOON_GROUP) as Light3D
	var were := Vector2(figures.light_energy, moon.light_energy)
	var hall := tree.get_first_node_in_group(HoloAudience.GROUP) as HoloAudience
	var watched := hall.lit
	var who := Node3D.new()
	add_node(who)
	who.position = Vector3(3.0, 0.0, 2.0)
	look.dark.fall(true, who)
	await seconds(1.2)
	check_near(figures.light_energy, were.x, "the hero and the enemy are lit as before")
	check(moon.light_energy < were.y * 0.5, "the hall is dark")
	check(hall.lit < watched * 0.5, "its people too")
	check(look.dark.visible and Flat.of(look.dark.global_position).distance_to(who.position) < 1.5, "the one light left is on him")
	look.dark.fall(false)
	await seconds(1.2)
	check_near(moon.light_energy, were.y, "the light given back")
	check_near(hall.lit, watched, "to its people as well")
	look.dark.fall(true, who)
	await seconds(1.2)
	_arena.queue_free()
	await frames(3)
	check_near(moon.light_energy, were.y, "given back when he is gone with the room")
	return true


## Its spot is the hall's light: it lights the boards till the orchestra begins, and never over the fight's red.
func test_the_chandeliers_spot_goes_as_the_orchestra_begins() -> bool:
	var look := await _stage()
	check_eq(_spots(look), 1, "it hangs over the stage as he waits")
	look.rings(3)
	await seconds(1.0)
	check_eq(_spots(look), 0, "out as the orchestra begins")
	look.rings(0)
	await seconds(1.0)
	check_eq(_spots(look), 0, "and stays out")
	return true


## The chandeliers' spots on the floor now.
func _spots(look: LOOK) -> int:
	var out := 0
	for node: Node3D in look.find_children("BigChandelier*", "", false, false):
		out += int((node.get_node(^"Pattern") as Node3D).is_visible_in_tree())
	return out
