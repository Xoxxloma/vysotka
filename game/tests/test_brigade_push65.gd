## Rules §8яш.1, §8у.13, §8ящ.3: the Brigade's workers take no wall's blow and fly into nobody; a strong blow pushes a worker a little
## (BrigadeWorker.PUSH_SHARE, its chain holds it) - by a wall no slam, no crack, no stun, its chain whole.
extends TestCase

const SOURCE := &"test_brigade_push65"
## §8ящ.3 the strong strike's push in the loop; the worker's share of a push.
const PUSH := 17.0
const SHARE := 0.35
## The floor between the end worker and the wall west of it.
const GAP := 1.0

var _slammed: Array[Node3D] = []


func cleanup() -> void:
	if Events.wall_slammed.is_connected(_on_slammed):
		Events.wall_slammed.disconnect(_on_slammed)
	Tuning.remove_modifiers(SOURCE)
	super()


func _on_slammed(body: Node3D, _hit: HitInfo) -> void:
	_slammed.append(body)


## A wall (the world's layer) whose east face stands at x = `face`.
func _wall(face: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 3.0, 20.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(face - 0.5, 1.5, 0.0)


## The Brigade standing in a long break, its line along x; its west end worker.
func _brigade() -> Brigade:
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	add_node(brigade)
	brigade.begin_break(60.0)
	return brigade


func test_a_worker_struck_toward_a_wall_is_pushed_and_never_slams() -> bool:
	var brigade := _brigade()
	await physics_frames(3)
	var worker: BrigadeWorker = brigade.workers[0]
	for other: BrigadeWorker in brigade.workers:
		if other.global_position.x < worker.global_position.x:
			worker = other
	var start := worker.global_position
	_wall(start.x - worker.body_radius - GAP)
	await physics_frames(2)
	_slammed.clear()
	Events.wall_slammed.connect(_on_slammed)
	var bar := brigade.health.hp
	worker.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.LEFT, PUSH, Strike.TAG))
	check_near(worker.knockback_velocity().length(), PUSH * SHARE, "§8у.13 the strike pushes a worker: 0.35 of 17 = 5.95 m/s", 0.05)
	await seconds(0.6)
	check(Flat.of(worker.global_position).distance_to(Flat.of(start)) > 0.3, "§8у.13 it moved: %.2f m" % Flat.of(worker.global_position).distance_to(Flat.of(start)))
	check(_slammed.is_empty(), "§8яш.1 a worker takes no wall's blow: %s" % [_slammed])
	check(tree.get_nodes_in_group(preload("res://art/wall_slam_look.gd").CRACK_GROUP).is_empty(), "§8яш.1 no crack of a wall's blow on the floor")
	check(not worker.is_stunned(), "§8у.13 a strong blow only pushes it: no stun")
	check(bar - brigade.health.hp < 5.0, "§8яш.1 the bar takes the blow alone (1, ×1.25 in a break), no wall's 30-45: %.1f" % (bar - brigade.health.hp))
	for chain: BrigadeChain in brigade.chains:
		if chain.a == worker or chain.b == worker:
			check(not chain.is_torn(), "§8у.14 its chain not torn by the push: %.2f of %.2f" % [chain.span(), chain.length])
	return true


## §8у.13: its chain holds it - a push far stronger than the strike's across the line stops once a piece of its chain is drawn to
## `t2boss/push_stretch` of its length: never torn, never drawn out.
func test_its_chain_holds_a_worker_short_of_tearing() -> bool:
	var brigade := _brigade()
	await physics_frames(3)
	check_near(BrigadeWorker.HOLD_TUNING[&"t2boss/push_stretch"], 1.2, "the rule: `t2boss/push_stretch` 1.2")
	var worker: BrigadeWorker = brigade.workers[2]
	var start := worker.global_position
	worker.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.BACK, 40.0, Strike.TAG))
	var longest := 0.0
	for tick in 60:
		await physics_frames(1)
		for chain: BrigadeChain in brigade.chains:
			if chain.a == worker or chain.b == worker:
				longest = maxf(longest, chain.span() / chain.length)
	check(Flat.of(worker.global_position).distance_to(Flat.of(start)) > 0.8, "control: the push took it off its place: %.2f m" % Flat.of(worker.global_position).distance_to(Flat.of(start)))
	check(longest < BrigadeChain.TORN_SHARE, "§8у.13, §8у.14 its chain held it short of tearing: %.2f of its length" % longest)
	check(longest > 1.1, "control: the chain drawn near its hold: %.2f" % longest)
	return true
