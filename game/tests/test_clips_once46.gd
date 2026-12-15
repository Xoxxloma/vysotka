## Polish backlog 29 (task 46; as InspectorLook's 53bb7acd): the ally's, the
## Brigade's, the fused's, the kamikaze's and the Host's clips were retargeted from
## the FBX on every spawn (its frame's cost). Now each model makes them once a
## process: the next one wears the first one's Animation objects in a library of
## its own - its play the same. An ally fits its clips to its seat and its front
## (they change in it): each one its own copy of the clip retargeted once.
extends TestCase

const KAMIKAZE_SCENE := preload("res://enemies/kamikaze.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")


## Every clip under `node`'s AnimationPlayers in `library`: name -> Animation.
func _clips(node: Node, library: StringName) -> Dictionary:
	var out := {}
	for each in node.find_children("*", "AnimationPlayer", true, false):
		var player := each as AnimationPlayer
		if player.has_animation_library(library):
			var lib := player.get_animation_library(library)
			for clip_name in lib.get_animation_list():
				out[clip_name] = lib.get_animation(clip_name)
	return out


## The two's clips in `library`: the same objects, each its own library.
func _shared(first: Node, second: Node, library: StringName, who: String) -> void:
	var one := _clips(first, library)
	var two := _clips(second, library)
	check(not one.is_empty(), "control: %s's clips on its model" % who)
	check_eq(two.keys(), one.keys(), "%s: the second the same clips" % who)
	for clip_name in one:
		check(two.get(clip_name) == one[clip_name], "29 %s: the clip %s the first one's object" % [who, clip_name])


func test_the_kamikaze_and_the_fused() -> bool:
	var target := add_node(Node3D.new()) as Node3D
	var pairs := []
	for scene: PackedScene in [KAMIKAZE_SCENE, FUSED_SCENE]:
		var made := []
		for i in 2:
			var enemy := scene.instantiate() as Enemy
			enemy.setup(target, null)
			enemy.position = Vector3(3.0 * i, 0.0, 0.0)
			add_node(enemy)
			made.append(enemy)
		pairs.append(made)
	await physics_frames(3)
	_shared(pairs[0][0], pairs[0][1], KamikazeLook.LIBRARY, "the kamikaze")
	_shared(pairs[1][0], pairs[1][1], FusedLook.LIBRARY, "the fused")
	var claws: Array = pairs[1].map(func(fused: Node) -> float: return float((fused.find_children("*", "FusedLook", true, false)[0] as FusedLook).claw_blow))
	check_near(claws[1], claws[0], "the fused's claw's blow the same: %.3f" % claws[0])
	return true


func test_the_brigade_s_workers() -> bool:
	var hero := add_node(Node3D.new()) as Node3D
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = hero
	add_node(brigade)
	await frames(2)
	var workers := brigade.workers.filter(func(each: BrigadeWorker) -> bool: return not each.foreman)
	check(workers.size() >= 2, "control: two workers of one model")
	if workers.size() < 2:
		return true
	_shared(workers[0], workers[1], BrigadeLook.LIBRARY, "the Brigade's worker")
	var looks: Array = workers.map(func(each: Node) -> BrigadeLook: return each.find_children("*", "BrigadeLook", true, false)[0] as BrigadeLook)
	check_near(looks[1].natural_walk_speed, looks[0].natural_walk_speed, "the same pace: %.2f" % looks[0].natural_walk_speed)
	return true


func test_an_ally_met_again() -> bool:
	for entry: Array in Basement.ALLIES:
		var who: String = entry[0]
		var first := (load("res://allies/%s.tscn" % who) as PackedScene).instantiate()
		add_node(first)
		var second := (load("res://allies/%s.tscn" % who) as PackedScene).instantiate()
		add_node(second)
		await frames(2)
		var one := _clips(first, AllyLook.LIBRARY)
		var two := _clips(second, AllyLook.LIBRARY)
		check(not one.is_empty() and two.keys() == one.keys(), "control: the ally %s's clips, the second the same" % who)
		for clip_name in one:
			var a: Animation = one[clip_name]
			var b: Animation = two.get(clip_name)
			check(b != null and b != a, "29 the ally %s: %s its own copy (fitted to its seat and front)" % [who, clip_name])
			if b == null:
				continue
			var same := a.get_track_count() == b.get_track_count() and is_equal_approx(a.length, b.length)
			for track in mini(a.get_track_count(), b.get_track_count()):
				var keys := a.track_get_key_count(track)
				same = same and keys == b.track_get_key_count(track)
				if same and keys > 0:
					same = a.track_get_key_value(track, keys - 1) == b.track_get_key_value(track, keys - 1)
			check(same, "29 the ally %s: %s the same as the first's, fitted once (not twice)" % [who, clip_name])
		first.free()
		second.free()
	return true


func test_the_host_s_gesture() -> bool:
	var made := []
	for i in 2:
		var host := (load(Host.SCENE) as PackedScene).instantiate() as Host
		host.setup(null, null)
		host.position = Vector3(4.0 * i, 0.0, 0.0)
		add_node(host)
		made.append(host)
	await physics_frames(3)
	_shared(made[0], made[1], &"host", "the Host")
	return true
