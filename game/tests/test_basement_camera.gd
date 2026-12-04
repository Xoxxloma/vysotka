## The camera in the basement (rules §8з, the lead after d81ff47): no fight there -
## the camera `camera/basement_distance` (0.7) of its distance nearer, the small
## room filling the frame, the hero by its south wall in view; out through its
## door, at the fight's distance again.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RIG_SCENE := preload("res://camera/camera_rig.tscn")
const SOURCE := &"test_basement_camera"


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func test_the_rig_comes_nearer_by_its_knob() -> bool:
	var rig := RIG_SCENE.instantiate() as CameraRig
	add_node(rig)
	await frames(1)
	var far := Tuning.f(&"camera/distance", CameraRig.TUNING_DEFAULTS[&"camera/distance"])
	rig.advance(0.016)
	check_near(rig.camera.position.length(), far, "control: the fight's distance", 0.01)
	check_near(CameraRig.TUNING_DEFAULTS[&"camera/basement_distance"], 0.7, "the lead: about 0.7 of it")
	rig.close = true
	rig.advance(0.016)
	check_near(rig.camera.position.length(), far * 0.7, "in the basement 0.7 of it", 0.01)
	return true


func test_nearer_in_the_basement_and_far_again_out_of_it() -> bool:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var rig: CameraRig = scene.get(&"camera_rig")
	var player: Player = scene.get(&"player")
	var arena: Arena = scene.get(&"arena")
	check(director.in_basement(), "control: the run begins in the basement")
	check(rig.close, "§8з the camera nearer there")
	# The hero by the south wall: in the frame, not behind a wall.
	player.call(&"teleport", Vector3(0.0, 0.0, arena.layout.size.y * 0.5 - 0.8))
	await frames(30)
	var camera := tree.root.get_camera_3d()
	var on_screen := camera.unproject_position(player.global_position + Vector3(0.0, 1.0, 0.0))
	var screen := tree.root.get_visible_rect()
	check(screen.grow(-20.0).has_point(on_screen), "the hero by the south wall in the frame: %s in %s" % [on_screen, screen.size])
	var door := arena.get_doors()[0]
	door.entered.emit(door.kind)
	await frames(5)
	check_eq(director.run.room, 1, "control: up into room 1")
	check(not rig.close, "out of the basement the fight's distance again")
	return true
