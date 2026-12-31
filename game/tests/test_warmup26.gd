## Enemy kinds are warmed in the shelter one a frame while the hero stands (EnemyWarmup.warm_idle), so the first
## fight room's build frame does not warm them all at once; none while he walks or once the place is left - the
## first fight room warms what is left at once, in its fade's dark.
extends TestCase

const KINDS: Array[String] = ["res://enemies/creep.tscn", "res://enemies/shooter.tscn"]


func test_warmed_one_a_frame_only_while_he_stands() -> bool:
	var scenes: Array[PackedScene] = []
	EnemyWarmup.forget(KINDS)
	for path in KINDS:
		scenes.append(load(path) as PackedScene)
	var parent := Node3D.new()
	add_node(parent)
	var body := Node3D.new()
	add_node(body)
	var flags := {"idle": false, "alive": true}
	EnemyWarmup.warm_idle(parent, scenes, body,
		func() -> bool: return flags["idle"],
		func() -> bool: return flags["alive"])
	await frames(6)
	check(not EnemyWarmup.is_warmed(scenes[0]), "none while he walks")
	check_eq(_built(parent), 0, "nothing built while he walks")
	flags["idle"] = true
	await frames(1)
	check(EnemyWarmup.is_warmed(scenes[0]) and not EnemyWarmup.is_warmed(scenes[1]), "one kind on his first still frame")
	await frames(2)
	check(EnemyWarmup.is_warmed(scenes[1]), "the next on a frame after")
	await frames(EnemyWarmup.WARM_FRAMES + 3)
	check_eq(_built(parent), 0, "each gone after its frames")
	return true


func test_none_once_the_place_is_left() -> bool:
	var scenes: Array[PackedScene] = []
	EnemyWarmup.forget(KINDS)
	for path in KINDS:
		scenes.append(load(path) as PackedScene)
	var parent := Node3D.new()
	add_node(parent)
	var body := Node3D.new()
	add_node(body)
	var flags := {"alive": true}
	EnemyWarmup.warm_idle(parent, scenes, body,
		func() -> bool: return false,
		func() -> bool: return flags["alive"])
	await frames(2)
	flags["alive"] = false
	await frames(3)
	check(not EnemyWarmup.is_warmed(scenes[0]) and not EnemyWarmup.is_warmed(scenes[1]), "left before he stood: none warmed - the fight room's warm-up takes them")
	# The first fight room's: at once.
	var built := EnemyWarmup.warm(parent, scenes, Vector3.ZERO)
	check_eq(built, 2, "the fight room warms both at once")
	return true


func _built(parent: Node) -> int:
	var count := 0
	for child in parent.get_children():
		if String(child.name).begins_with("Warmup_"):
			count += 1
	return count


## A kind's first body in a fight measures nothing: its warm-up measured how high it stands in every clip it may move
## on (CharacterVisual.ground_lifts) - the runs a creep draws, the stun's sway - on each of the kind's models.
func test_a_warmed_kind_has_its_lifts_measured() -> bool:
	EnemyWarmup.forget()
	var room := Node3D.new()
	add_node(room)
	var scenes: Array[PackedScene] = [Roles.packed_scene_of(&"creep"), Roles.packed_scene_of(&"department")]
	check_eq(EnemyWarmup.warm(room, scenes, Vector3.ZERO), 1 + DepartmentLook.CLERKS.size(), "a body for each model")
	var models := {}
	for look: CharacterVisual in room.find_children("*", "CharacterVisual", true, false):
		models[look.model_name] = true
		var swayed := look.ground_lifts.keys().filter(func(clip: String) -> bool: return clip.ends_with("/dizzy"))
		check(not swayed.is_empty(), "%s: the stun's sway" % look.model_name)
		check(look.ground_lifts.has(look.run_animation) and (look.idle_animation.is_empty() or look.ground_lifts.has(look.idle_animation)), "%s: its stand and its run" % look.model_name)
		if look is CreepLook:
			for move in CreepLook.runs():
				check(look.ground_lifts.keys().any(func(clip: String) -> bool: return clip.get_file() == move), "a creep's %s" % move)
	check_eq(models.size(), 1 + DepartmentLook.CLERKS.size(), "each clerk's model")
	return true
