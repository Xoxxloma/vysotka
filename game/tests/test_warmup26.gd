## The author's plan 26, А7 (the route in a window: the first fight room's build
## frame 0.46-0.6 s, 276 ms of it every kind of enemy warmed at once): the kinds
## are warmed in the shelter, one a frame while the hero stands
## (EnemyWarmup.warm_idle); none while he walks; none once the place is left - the
## first fight room warms what is left, at once, in its fade's dark.
extends TestCase

const KINDS: Array[String] = ["res://enemies/creep.tscn", "res://enemies/shooter.tscn"]


func test_warmed_one_a_frame_only_while_he_stands() -> bool:
	var scenes: Array[PackedScene] = []
	for path in KINDS:
		EnemyWarmup._warmed.erase(path)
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
	for path in KINDS:
		EnemyWarmup._warmed.erase(path)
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
