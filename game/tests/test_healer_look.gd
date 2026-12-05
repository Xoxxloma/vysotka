## The healer's model (the author's pest exterminator, assets/characters/healer,
## the lead after 4e42820): the capsule gives way to the model with its Meshy
## clips; the sprayer's canister hangs from its left palm, the lance lies in its
## right palm along the forearm, the pale green hose joins them; the beam comes
## out of the nozzle; beaming it sprays on the move. Its picture keeps none of
## the hero's teal and the glitch's violet.
extends TestCase

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const MODEL := "res://art/characters/healer/fixed.glb"
## A part is in a palm when its held point is this near it.
const IN_HAND := 0.08

var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _look(healer: Support) -> HealerLook:
	return healer.get_node_or_null(^"Visual/Look") as HealerLook


func test_it_wears_its_model_its_clips_and_the_sprayer() -> bool:
	_begin()
	var healer := _enemy(SUPPORT_SCENE, Vector3.ZERO) as Support
	await physics_frames(3)
	var look := _look(healer)
	check(look != null, "the healer has its look")
	if look == null or not ResourceLoader.exists(MODEL) or not ArtModel.models_on():
		check(not ResourceLoader.exists(MODEL), "the model is there: the look must take it")
		return true
	check(look.has_model(), "the model is in")
	for clip: String in [HealerLook.IDLE, HealerLook.WALK, HealerLook.RUN, HealerLook.HIT, "dying_backwards"]:
		check(look.animation_player.has_animation(clip), "its clip %s" % clip)
	check(not (healer.get_node(^"Visual/Mesh") as MeshInstance3D).visible, "the grey capsule is hidden")
	check(look.canister != null and look.lance != null and look.hose != null, "the canister, the lance and the hose are in")
	if look.canister == null or look.lance == null:
		return true
	var left: Vector3 = look.call(&"_palm", HealerLook.LEFT_HAND, HealerLook.LEFT_TIP)
	var right: Vector3 = look.call(&"_palm", HealerLook.RIGHT_HAND, HealerLook.RIGHT_TIP)
	var handle := look.canister.global_transform * HealerLook.CANISTER_HANDLE
	var grip := look.lance.global_transform * HealerLook.LANCE_GRIP
	check(handle.distance_to(left) < IN_HAND, "the canister's handle in the left palm: %.2f m" % handle.distance_to(left))
	check(grip.distance_to(right) < IN_HAND, "the lance's grip in the right palm: %.2f m" % grip.distance_to(right))
	check(look.canister.global_basis.y.normalized().dot(Vector3.UP) > 0.99, "the canister hangs upright")
	var elbow: Vector3 = look.call(&"_bone_at", HealerLook.RIGHT_FOREARM)
	check(look.nozzle().distance_to(elbow) > grip.distance_to(elbow), "the nozzle out ahead of the grip, away from the elbow")
	check(healer.beam_from().is_equal_approx(look.nozzle()), "the beam comes out of the nozzle")
	var hose := look.hose.material_override as StandardMaterial3D
	check(hose != null and hose.albedo_color.is_equal_approx(Palette.HEAL), "the hose pale green, as the beam")
	var faces := look.hose.mesh.get_faces() if look.hose.mesh != null else PackedVector3Array()
	check(not faces.is_empty(), "the hose is drawn")
	if not faces.is_empty():
		var valve := look.canister.global_transform * HealerLook.CANISTER_VALVE
		var rear := look.lance.global_transform * HealerLook.LANCE_REAR
		var near_valve := INF
		var near_rear := INF
		for point in faces:
			near_valve = minf(near_valve, point.distance_to(valve))
			near_rear = minf(near_rear, point.distance_to(rear))
		check(near_valve < 0.05 and near_rear < 0.05, "it joins the canister's valve and the lance's rear: %.2f / %.2f m" % [near_valve, near_rear])
	return true


func test_beaming_it_sprays_from_the_nozzle() -> bool:
	_begin()
	var healer := _enemy(SUPPORT_SCENE, Vector3.ZERO) as Support
	var creep := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, -2.0))
	await physics_frames(3)
	var look := _look(healer)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(MODEL) or not ArtModel.models_on(), "the model is there: the look must take it")
		return true
	creep.health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE))
	await physics_frames(3)
	check(healer.is_beaming(), "control: the beam is on")
	check_eq(look.mode, HealerLook.Mode.SPRAY, "beaming: it sprays")
	check_eq(look.walk_animation, HealerLook.WALK, "from the hip: its own walk goes on")
	await physics_frames(2)
	check(healer.beam_from().is_equal_approx(look.nozzle()), "the beam from the nozzle")
	var grip := look.lance.global_transform * HealerLook.LANCE_GRIP
	var chest := creep.global_position + Vector3(0.0, HealerLook.AIM_HEIGHT, 0.0)
	var aim := (chest - grip).normalized()
	var along := (look.nozzle() - grip).normalized()
	check(along.dot(aim) > 0.98, "the lance points at whom it heals: %.3f" % along.dot(aim))
	return true


## Dying it lets go: the canister and the lance lie on the floor with its corpse,
## the hose is gone.
func test_dying_it_drops_the_sprayer_by_its_corpse() -> bool:
	_begin()
	var healer := _enemy(SUPPORT_SCENE, Vector3(1.0, 0.0, 1.0)) as Support
	await physics_frames(3)
	var look := _look(healer)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(MODEL) or not ArtModel.models_on(), "the model is there: the look must take it")
		return true
	var canister := look.canister
	var lance := look.lance
	healer.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
	await seconds(HealerLook.DROP_SEC + 0.2)
	var corpses := tree.get_nodes_in_group(CharacterVisual.CORPSES_GROUP)
	check(not corpses.is_empty(), "control: a corpse lies")
	for part: Node3D in [canister, lance]:
		check(is_instance_valid(part) and part.get_parent() != null and part.get_parent().is_in_group(CharacterVisual.CORPSES_GROUP), "the %s lies with the corpse" % (part.name if is_instance_valid(part) else "part"))
		if is_instance_valid(part):
			check(part.global_position.y < 0.3, "%s on the floor: %.2f m" % [part.name, part.global_position.y])
	return true


## The art bible's signals: the hero's teal and the glitch's violet are none of
## an enemy's colours - its picture keeps neither.
func test_its_picture_has_no_teal_or_violet() -> bool:
	_begin()
	var healer := _enemy(SUPPORT_SCENE, Vector3.ZERO) as Support
	await physics_frames(2)
	var look := _look(healer)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(MODEL) or not ArtModel.models_on(), "the model is there: the look must take it")
		return true
	# The pictures as the files bring them (the look styles its meshes over them).
	var checked := 0
	var files := [ArtModel.load_scene(MODEL), ArtModel.load_scene(HealerLook.PROP_PATH)]
	for file: Node3D in files:
		if file == null:
			continue
		add_node(file)
	for file: Node3D in files:
		if file == null:
			continue
		for node in file.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				if material == null or material.albedo_texture == null:
					continue
				var image := material.albedo_texture.get_image()
				if image == null:
					continue
				if image.is_compressed():
					image.decompress()
				image.resize(256, 256, Image.INTERPOLATE_NEAREST)
				var bad := 0
				for y in image.get_height():
					for x in image.get_width():
						var color := image.get_pixel(x, y)
						var teal := color.h > 0.42 and color.h < 0.56
						var violet := color.h > 0.70 and color.h < 0.88
						if (teal or violet) and color.s > 0.3 and color.v > 0.25:
							bad += 1
				check(bad == 0, "%s: no teal or violet: %d pixels" % [mesh.name, bad])
				checked += 1
	check(checked > 0, "control: pictures checked")
	return true
