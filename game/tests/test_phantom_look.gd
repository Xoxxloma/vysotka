## The phantom creep's own body (§8в.12, art bible §2 «Плохой сигнал»): the creep's fight on longer legs and arms.
extends TestCase

const BANDS := preload("res://art/band_shift.gd")
const CREEP := "res://enemies/creep.tscn"


func _stand(path: String, at: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.set_physics_process(false)
	return enemy


func _look(enemy: Enemy) -> CreepLook:
	return enemy.get_node(^"Visual/Look") as CreepLook


func test_it_fights_as_the_creep_does() -> bool:
	var phantom := _stand(Phantom.SCENE_CREEP, Vector3(3.0, 0.0, 0.0))
	var creep := _stand(CREEP, Vector3(-3.0, 0.0, 0.0))
	await frames(2)
	check_near(phantom.body_radius, creep.body_radius, "the creep's body")
	check_near(phantom.health.max_hp, creep.health.max_hp, "the creep's health")
	var own := _look(phantom)
	var its := _look(creep)
	check(own.has_model() and its.has_model(), "control: their models")
	if not own.has_model() or not its.has_model():
		return true
	check(own.height > its.height, "taller than any creep")
	for clip: String in [CreepLook.ATTACK, CreepLook.HIT, own.walk_animation, own.run_animation, own.swing_clip]:
		check(own.animation_player.has_animation(clip), "the creep's %s on its skeleton" % clip)
	check_near(own.swing_blow, its.swing_blow, "its blow lands at the creep's second of the swing", 0.1)
	return true


func test_its_run_holds_the_floor() -> bool:
	var phantom := _stand(Phantom.SCENE_CREEP, Vector3.ZERO)
	await frames(2)
	var look := _look(phantom)
	check(look.has_model(), "control: its model")
	if not look.has_model():
		return true
	var clip := look.animation_player.get_animation(look.run_animation)
	var stride := MixamoClip.planted_pace(clip, look.skeleton, ArtModel.to_root(look.skeleton, look.model)) * look.model_scale
	var speed: float = Tuning.f(&"creep/speed", Creep.TUNING[&"creep/speed"])
	check(speed / stride < CharacterVisual.CLIP_SPEED_MAX, "§8яд.6 %s: its feet keep up with %.1f m/s (%.2f m/s a stride)" % [look.run_name, speed, stride])
	check_near(look.natural_run_speed * look.run_pace, stride, "and go at its speed, no slide", 0.05)
	return true


func test_every_pass_over_it_takes_its_shift() -> bool:
	var phantom := _stand(Phantom.SCENE_CREEP, Vector3.ZERO)
	await frames(2)
	var look := _look(phantom)
	check(look.has_model(), "control: its model")
	if not look.has_model():
		return true
	look.flash()
	for node in look.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var worn: Material = mesh.material_override
		while worn != null:
			check((worn as ShaderMaterial).shader.code.contains(BANDS.MOVE), "%s: its body, mask, line and silhouette shift together" % mesh.name)
			worn = worn.next_pass
		if not SeeThrough.is_copy(mesh):
			var flash := mesh.material_overlay as ShaderMaterial
			check(flash != null and flash.shader.code.contains(BANDS.MOVE), "a hit's flash too")
	return true


## Its picture alone jumps: the body goes on under it, and in a windup the picture stands where the body is.
func test_its_gait_jumps_and_its_windup_stands() -> bool:
	var phantom := _stand(Phantom.SCENE_CREEP, Vector3(-6.0, 0.0, 0.0))
	await frames(2)
	var look := _look(phantom)
	check(look.has_model(), "control: its model")
	if not look.has_model():
		return true
	var speed := 6.0
	phantom.velocity = Vector3(speed, 0.0, 0.0)
	await frames(1)
	var stood := 0
	var jumped := 0
	var was := look.model.global_position
	for i in 60:
		phantom.position.x += speed * tree.root.get_process_delta_time()
		await frames(1)
		var now := look.model.global_position
		var gone := Vector2(now.x - was.x, now.z - was.z).length()
		was = now
		stood += 1 if gone < 0.001 else 0
		jumped += 1 if gone > 0.05 else 0
		var lag := now - look.global_position
		check(Vector2(lag.x, lag.z).length() <= PhantomStutter.LEAD_MAX + speed * 0.05, "frame %d: the picture %.2f m off its body" % [i, Vector2(lag.x, lag.z).length()])
	check(stood > 0 and jumped > 0, "it stands (%d frames) and jumps (%d)" % [stood, jumped])
	phantom.velocity = Vector3.ZERO
	check(look.hold_pose(look.swing_clip, look.swing_blow * CreepLook.WINDUP_SHARE), "control: a windup's pose")
	for i in 20:
		await frames(1)
		var off := look.model.global_position - look.global_position
		check(Vector2(off.x, off.z).length() < 0.001, "a windup: the picture is where the body is")
	return true


## One of the hero's («Код вахты») in the same signal: its own colour in its line, its eyes and its static, no enemy's
## red and no red spot; an enemy's stays white and red beside it.
func test_the_hero_s_one_wears_its_own_colour() -> bool:
	var phantom := _stand(Phantom.SCENE_CREEP, Vector3(3.0, 0.0, 0.0))
	var resident := WatchResident.new()
	resident.life = 60.0
	add_node(resident)
	resident.set_physics_process(false)
	await frames(2)
	check(resident.look.has_model() and _look(phantom).has_model(), "control: their models")
	if not resident.look.has_model() or not _look(phantom).has_model():
		return true
	check(WatchResident.SIGNAL != Palette.DANGER, "not the enemies' colour")
	for key: StringName in [&"line_color", &"eyes", &"white"]:
		check_eq(_worn(resident.look, key), [WatchResident.SIGNAL], "%s: its own" % key)
	var ours: Color = _worn(resident.look, &"albedo_color")[0]
	var theirs: Color = _worn(_look(phantom), &"albedo_color")[0]
	check_near(ours.h, WatchResident.SIGNAL.h, "its body too, muted", 0.01)
	check(Palette.luminance(ours) > Palette.luminance(theirs) * 1.3, "its body light where an enemy's is dark: %.2f against %.2f" % [Palette.luminance(ours), Palette.luminance(theirs)])
	check_eq(_worn(_look(phantom), &"line_color"), [Palette.DANGER], "the enemy's line red")
	check_eq(_worn(_look(phantom), &"white"), [Palette.GLITCH], "its static white")
	check(resident.look.spot == null, "no red spot under ours")
	return true


## The values of `key` over every pass on `look`'s body, each once.
func _worn(look: CharacterVisual, key: StringName) -> Array:
	var out: Array = []
	for mesh in look.body_meshes():
		var worn: Material = mesh.material_override
		while worn != null:
			var value: Variant = (worn as ShaderMaterial).get_shader_parameter(key)
			if value != null and not out.has(value):
				out.append(value)
			worn = worn.next_pass
	return out


## Engineering §11: the room's warm-up builds the first of them under the floor, so no fight does; once a game (a room
## of a test before this one may have done it: then none here).
func test_the_hero_s_one_is_warmed_with_the_trophies() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	Trophies.warm(holder, Vector3.ZERO)
	var built := holder.find_children("ResidentWarmup*", "", false, false)
	check(built.size() <= 1, "one figure of it")
	for node in built:
		check((node as Node3D).global_position.y < -3.0, "under the floor")
	check(tree.get_nodes_in_group(WatchResident.GROUP).is_empty(), "no resident of the fight")
	Trophies.warm(holder, Vector3.ZERO)
	check_eq(holder.find_children("ResidentWarmup*", "", false, false).size(), built.size(), "once a game")
	await seconds(0.5)
	check(holder.find_children("ResidentWarmup*", "", false, false).is_empty(), "gone after its frames")
	return true


## §8яф.7: the resident's gait jumps as a phantom's; its body goes on evenly under it, and it strikes plain.
func test_the_hero_s_one_jumps_as_a_phantom() -> bool:
	var resident := WatchResident.new()
	resident.life = 60.0
	add_node(resident)
	resident.set_physics_process(false)
	await frames(2)
	var look := resident.look
	check(look.has_model(), "control: its model")
	if not look.has_model():
		return true
	resident.velocity = Vector3(WatchResident.SPEED, 0.0, 0.0)
	var stood := 0
	var jumped := 0
	var was := look.model.global_position
	for i in 60:
		resident.position.x += WatchResident.SPEED * tree.root.get_process_delta_time()
		await frames(1)
		var gone := Flat.distance(look.model.global_position, was)
		was = look.model.global_position
		stood += 1 if gone < 0.001 else 0
		jumped += 1 if gone > 0.05 else 0
	check(stood > 0 and jumped > 0, "it stands (%d frames) and jumps (%d)" % [stood, jumped])
	look.play_action(WatchResident.ATTACK, WatchResident.ATTACK_SEC)
	await frames(2)
	check_near(Flat.distance(look.model.global_position, look.global_position), 0.0, "its blow comes from where it stands", 0.001)
	return true
