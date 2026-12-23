## The camera in the basement (rules §8з, §8к.3): no fight there - nearer by `camera/basement_distance`
## of its distance, the room filling the frame, the hero by its south wall in view; out by E at its
## door, at the fight's distance again.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const RIG_SCENE := preload("res://camera/camera_rig.tscn")
const SOURCE := &"test_basement_camera"


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)


func test_the_rig_comes_nearer_by_its_knob() -> bool:
	var rig := RIG_SCENE.instantiate() as CameraRig
	add_node(rig)
	await frames(1)
	var far := Tuning.f(&"camera/distance", CameraRig.TUNING_DEFAULTS[&"camera/distance"])
	rig.advance(0.016)
	check_near(rig.camera.position.length(), far, "control: the fight's distance", 0.01)
	var share: float = CameraRig.TUNING_DEFAULTS[&"camera/basement_distance"]
	check_near(share, 0.7, "§8к.3 (R-82) about 0.7 of it")
	rig.close = true
	rig.advance(0.016)
	check_near(rig.camera.position.length(), far * share, "in the basement that share of it", 0.01)
	return true


func test_nearer_in_the_basement_and_far_again_out_of_it() -> bool:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(director)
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
	# §8к.5: out by E at its door.
	player.call(&"teleport", director.basement_exit().exit_from())
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await RunSteps.room_built(director)
	# §8н.7: a new game's first run goes through the hall (its camera the shelter's) into room 1.
	await RunSteps.through_the_hall(director)
	check_eq(director.run.room, 1, "control: up into room 1")
	check(not rig.close, "out of the basement the fight's distance again")
	return true
