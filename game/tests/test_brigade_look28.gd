## Task 28, §5: the Brigade on its own models (BrigadeLook) - the workers on the
## worker's model, the foreman on the brigadier's (its board a mesh of its own on
## Spine2, BoardFace at its panel); their bodies the author's table's (task 28,
## §3): the worker 2.4 m, radius 0.6, the foreman 2.6 m, radius 0.75; their clips
## on their skeletons, their pace measured on them (a borrowed clip has no travel
## of its own); the visor's quad over each model's slit.
extends TestCase

var _hero: Node3D


func _brigade() -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


func _capsule(worker: BrigadeWorker) -> CapsuleShape3D:
	return (worker.get_node(^"CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D


func test_the_workers_and_the_foreman_on_their_models() -> bool:
	var brigade := _brigade()
	await frames(2)
	var foreman: BrigadeWorker = null
	var worker: BrigadeWorker = null
	for each in brigade.workers:
		if each.foreman:
			foreman = each
		elif worker == null:
			worker = each
	check(foreman != null and worker != null, "control: a foreman and a worker")
	if foreman == null or worker == null:
		return true
	for pair: Array in [[worker, BrigadeWorker.WORKER_BODY, BrigadeLook.WORKER_MODEL], [foreman, BrigadeWorker.FOREMAN_BODY, BrigadeLook.FOREMAN_MODEL]]:
		var each := pair[0] as BrigadeWorker
		var body: Vector2 = pair[1]
		var capsule := _capsule(each)
		check(absf(capsule.height - body.x) < 0.001 and absf(capsule.radius - body.y) < 0.001 and absf(each.body_radius - body.y) < 0.001,
			"§3 %s's body %.2f x %.2f: %.2f x %.2f" % [each.name, body.x, body.y, capsule.height, capsule.radius])
		var hurt := ((each.get_node(^"Hurtbox/CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D)
		check(absf(hurt.height - body.x) < 0.001, "its hurtbox the same height (the bar over it)")
		var look := each.get_node(^"Visual/Look") as BrigadeLook
		check(look != null, "control: BrigadeLook")
		if look == null:
			continue
		if not look.has_model():
			check(not ResourceLoader.exists(ArtModel.character_path(pair[2])), "the model's file is there: it loads")
			continue
		check_eq(look.model_name, pair[2], "§5 %s on its own model" % each.name)
		for clip: String in BrigadeLook.CLIPS:
			check(look.animation_player.has_animation("%s/%s" % [BrigadeLook.LIBRARY, clip]), "%s: its clip %s" % [each.name, clip])
		check(look.natural_walk_speed > 0.3 and look.natural_walk_speed < 3.0 and look.natural_run_speed > 2.0 and look.natural_run_speed < 10.0,
			"%s: its paces measured on its clips: %.2f, %.2f m/s" % [each.name, look.natural_walk_speed, look.natural_run_speed])
		check(each.visor != null and each.visor.get_parent() is BoneAttachment3D, "§8яд.7 its visor's quad on its head")
	var board := foreman.find_child("Board", true, false) as MeshInstance3D
	check(board != null, "§5 the foreman's board a mesh of its own")
	var face := foreman.find_child("BoardFace", true, false) as Node3D
	check(face != null and face.get_parent() is BoneAttachment3D and (face.get_parent() as BoneAttachment3D).bone_name.ends_with("Spine2"), "BoardFace on Spine2 (the House's text)")
	check(worker.find_child("Board", true, false) == null, "no board on a worker")
	return true
