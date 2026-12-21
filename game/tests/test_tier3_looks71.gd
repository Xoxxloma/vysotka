## Task 71, S4: tier 3's six on their own models (Tier3Look and its six): each
## scene's model loads at its height, its body a capsule; the toon with the
## enemies' red line; its clips on its skeleton (a run, an idle, its attack, a
## hurt, thrown, held, a death), every clip keying every bone; in the run and the
## idle the arms keep the attack's first pose (the hands on their things), the
## legs run. The attack: windup() to the blow held, strike() back to moving, a
## stun over it. «Отдел»: each clerk one of the three models at random (task 94,
## the lead: «облик каждый раз случайный»), all three met. The mouths only on
## the shredder and the nomenklatura (the author, 17 Dec). Numbers: the blow's
## second - «Отдел» 1.08 (the plan's department/windup, frame 27), the copy's
## scan 1.2 (copier/scan), the spin-up 1.0 (nomen/spin), the chew 2.16 (the
## shredder's model, frame 54).
extends TestCase

const SCENES: Dictionary[String, Array] = {
	# scene: [look script, model, height, hit second]
	# «Отдел»'s model one of DepartmentLook.CLERKS at random (task 94): &"" - any of them.
	"res://enemies/department.tscn": ["res://art/department_look.gd", &"", 1.8, 1.08],
	"res://enemies/typist.tscn": ["res://art/typist_look.gd", &"typist", 1.85, 0.0],
	"res://enemies/nomenklatura.tscn": ["res://art/nomenklatura_look.gd", &"nomenklatura", 2.1, 1.0],
	"res://enemies/copier.tscn": ["res://art/copier_look.gd", &"copier", 1.9, 1.2],
	"res://enemies/shredder.tscn": ["res://art/shredder_look.gd", &"shredder", 1.85, 2.16],
	"res://enemies/courier.tscn": ["res://art/courier_look.gd", &"courier", 1.95, -1.0],
}
const PARTS: Array[String] = [Tier3Look.RUN, Tier3Look.IDLE, Tier3Look.ATTACK, Tier3Look.HURT, Tier3Look.THROWN, Tier3Look.HELD, Tier3Look.DEATH]
const WITH_MOUTH: Array[String] = ["res://enemies/shredder.tscn", "res://enemies/nomenklatura.tscn"]


func _enemy(path: String, at: Vector3 = Vector3.ZERO) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.position = at
	add_node(enemy)
	return enemy


func _look(enemy: Enemy) -> Tier3Look:
	return enemy.get_node_or_null(^"Visual/Look") as Tier3Look


## With the art there the model must load; a clone without LFS keeps the capsule.
func _model_there(look: Tier3Look) -> bool:
	if look != null and look.has_model():
		return true
	check(not ResourceLoader.exists(ArtModel.character_path(look.model_name if look != null else &"")), "the model's file is there: it loads")
	return false


func test_each_on_its_model_lined_red_with_its_clips() -> bool:
	for path: String in SCENES:
		var row: Array = SCENES[path]
		var enemy := _enemy(path)
		await frames(2)
		var look := _look(enemy)
		check(look != null and (look.get_script() as Script).resource_path == row[0], "%s: its look %s" % [path.get_file(), row[0]])
		if not _model_there(look):
			enemy.queue_free()
			continue
		if row[1] == &"":
			check(DepartmentLook.CLERKS.has(look.model_name), "%s: its model one of the three: %s" % [path.get_file(), look.model_name])
		else:
			check_eq(look.model_name, row[1], "%s: its model" % path.get_file())
		check_near(look.height, float(row[2]), "%s: its height" % path.get_file())
		var shape := (enemy.get_node(^"CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
		check(shape != null and absf(shape.height - float(row[2])) < 0.001, "%s: its body a capsule its height" % path.get_file())
		check_near(enemy.body_radius, shape.radius, "%s: body_radius its capsule's" % path.get_file())
		check(not (enemy.get_node(^"Visual/Mesh") as Node3D).visible, "%s: the capsule hidden under the model" % path.get_file())
		# The enemies' red line round the silhouette (§8як.13), the art bible's red.
		check(EnemyLine.is_lined(look.model), "%s: lined" % path.get_file())
		var line := EnemyLine.passes().next_pass as ShaderMaterial
		check_eq(line.get_shader_parameter(&"line_color"), Palette.DANGER, "the line red")
		for part in PARTS:
			check(look.animation_player.has_animation("%s/%s" % [Tier3Look.LIBRARY, part]), "%s: its clip %s" % [path.get_file(), part])
		check(look.walk_animation.ends_with(Tier3Look.RUN) and look.idle_animation.ends_with(Tier3Look.IDLE), "%s: it runs and stands on them" % path.get_file())
		check(look.death_animation.ends_with(Tier3Look.DEATH), "%s: it dies on its death" % path.get_file())
		check(look.natural_walk_speed > 0.5, "%s: its run's pace %.2f" % [path.get_file(), look.natural_walk_speed])
		if float(row[3]) >= 0.0:
			check_near(look.hit_second, float(row[3]), "%s: the blow's second" % path.get_file())
		else:
			check(look.hit_second > 0.0 and look.hit_second < look.attack_length(), "%s: the swing's blow inside it: %.2f" % [path.get_file(), look.hit_second])
		enemy.queue_free()
		await frames(1)
	return true


## Every clip keys every bone: no pose of the last clip shows through the next.
func test_every_clip_keys_every_bone() -> bool:
	for path: String in SCENES:
		var enemy := _enemy(path)
		await frames(2)
		var look := _look(enemy)
		if not _model_there(look):
			enemy.queue_free()
			continue
		var library := look.animation_player.get_animation_library(Tier3Look.LIBRARY)
		for clip_name in library.get_animation_list():
			var clip := library.get_animation(clip_name)
			var keyed := {}
			for track in clip.get_track_count():
				if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
					keyed[String(clip.track_get_path(track).get_concatenated_subnames())] = true
			var missing: Array[String] = []
			for bone in look.skeleton.get_bone_count():
				if not keyed.has(look.skeleton.get_bone_name(bone)):
					missing.append(look.skeleton.get_bone_name(bone))
			check(missing.is_empty(), "%s %s: every bone keyed (missing %s)" % [path.get_file(), clip_name, missing])
		enemy.queue_free()
		await frames(1)
	return true


## The run: the legs move, the hands keep the attack's first pose on their things.
func test_the_hands_keep_their_things_in_the_run() -> bool:
	for path: String in SCENES:
		if path.ends_with("courier.tscn") or path.ends_with("nomenklatura.tscn"):
			continue  # his own stride's arms; a chair, no legs to run
		var enemy := _enemy(path)
		await frames(2)
		var look := _look(enemy)
		if not _model_there(look):
			enemy.queue_free()
			continue
		var run := look.animation_player.get_animation(look.walk_animation)
		var attack := look.animation_player.get_animation(look.attack_name())
		var hand := look.skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightForeArm")
		var leg := look.skeleton.find_bone(MixamoClip.BONE_PREFIX + "LeftUpLeg")
		var pose_a := MixamoClip.pose_at(run, look.skeleton, 0.0)
		var pose_b := MixamoClip.pose_at(run, look.skeleton, run.length * 0.5)
		var first := MixamoClip.pose_at(attack, look.skeleton, 0.0)
		var hand_way := ((pose_a[hand] as Transform3D).basis.get_rotation_quaternion().inverse() * (pose_b[hand] as Transform3D).basis.get_rotation_quaternion()).get_angle()
		var leg_way := ((pose_a[leg] as Transform3D).basis.get_rotation_quaternion().inverse() * (pose_b[leg] as Transform3D).basis.get_rotation_quaternion()).get_angle()
		check(leg_way > 0.3, "%s: the legs run (%.2f rad over half a stride)" % [path.get_file(), leg_way])
		# Its forearm under a spine that runs: turned with the chest, but its own turn the attack's first.
		var own_run := run.track_find_key(run.find_track(NodePath("%s:%s" % [_skeleton_path(look), look.skeleton.get_bone_name(hand)]), Animation.TYPE_ROTATION_3D), 0.0)
		check(own_run >= 0, "%s: the forearm keyed" % path.get_file())
		var local_run := run.rotation_track_interpolate(run.find_track(NodePath("%s:%s" % [_skeleton_path(look), look.skeleton.get_bone_name(hand)]), Animation.TYPE_ROTATION_3D), run.length * 0.5)
		var attack_track := attack.find_track(NodePath("%s:%s" % [_skeleton_path(look), look.skeleton.get_bone_name(hand)]), Animation.TYPE_ROTATION_3D)
		var local_first := attack.rotation_track_interpolate(attack_track, 0.0)
		check((local_run.inverse() * local_first).get_angle() < 0.01, "%s: the forearm holds the attack's first pose in the run" % path.get_file())
		check(hand_way < leg_way, "%s: the hands move less than the legs (%.2f, %.2f)" % [path.get_file(), hand_way, leg_way])
		check(first.has(hand), "control: the attack's pose")
		enemy.queue_free()
		await frames(1)
	return true


func _skeleton_path(look: Tier3Look) -> String:
	return String(look.animation_player.get_node(look.animation_player.root_node).get_path_to(look.skeleton))


func test_the_attack_windup_held_then_the_strike_then_moving() -> bool:
	for path: String in SCENES:
		var enemy := _enemy(path)
		await frames(2)
		var look := _look(enemy)
		if not _model_there(look):
			enemy.queue_free()
			continue
		look.windup(0.3)
		await frames(1)
		check(look.is_attacking() and look.current_action() == look.attack_name(), "%s: the windup on its attack" % path.get_file())
		await seconds(0.6)
		check(look.is_attacking(), "%s: the windup held past its time" % path.get_file())
		look.strike(0.2)
		await seconds(0.5)
		check(not look.is_attacking() and look.current_action().is_empty(), "%s: back to moving after the strike" % path.get_file())
		# A stun over an attack: hurt, then moving.
		look.windup(0.3)
		await frames(1)
		enemy.stun(0.3)
		await frames(2)
		check_eq(look.mode, Tier3Look.Mode.STUN, "%s: a stun over the windup" % path.get_file())
		if look.sway.clip.is_empty():
			check(look.current_action().ends_with(Tier3Look.HURT), "%s: no sway (seated) - on its hurt" % path.get_file())
		else:
			check(look.sway.swaying and look.current_action() == "", "%s: 81.5 - stands and sways" % path.get_file())
		await seconds(0.5)
		check_eq(look.mode, Tier3Look.Mode.MOVE, "%s: moving after the stun" % path.get_file())
		enemy.queue_free()
		await frames(1)
	return true


## Task 94: a clerk's model one of the three at random; twelve spawned meet all three
## (the global chance seeded: the same draw every run); `clerk` set before it enters - that one.
func test_three_clerks_of_the_department() -> bool:
	seed(94)
	var models: Dictionary[StringName, int] = {}
	for i in 12:
		var enemy := _enemy("res://enemies/department.tscn", Vector3(i * 2.0, 0.0, 0.0))
		await frames(1)
		var look := _look(enemy) as DepartmentLook
		if not _model_there(look):
			randomize()
			return true
		check(DepartmentLook.CLERKS.has(look.model_name), "one of the three: %s" % look.model_name)
		models[look.model_name] = models.get(look.model_name, 0) + 1
		enemy.queue_free()
	randomize()
	check_eq(models.size(), 3, "twelve spawned meet the three clerks: %s" % [models])
	var chosen := (load("res://enemies/department.tscn") as PackedScene).instantiate() as Enemy
	(chosen.get_node(^"Visual/Look") as DepartmentLook).clerk = 2
	add_node(chosen)
	await frames(1)
	check_eq(_look(chosen).model_name, &"department_tablets", "clerk 2 set before it enters: the tablets")
	return true


func test_mouths_only_on_the_shredder_and_the_nomenklatura() -> bool:
	for path: String in SCENES:
		var enemy := _enemy(path)
		await frames(2)
		var look := _look(enemy)
		if not _model_there(look):
			enemy.queue_free()
			continue
		var has := WITH_MOUTH.has(path)
		check_eq(look.mouth != null, has, "%s: a mouth %s" % [path.get_file(), "yes" if has else "no"])
		check_eq(look.talk(0.5), has, "%s: talks %s" % [path.get_file(), "yes" if has else "no"])
		if has:
			check(look.mouth.is_playing() and look.mouth.current_animation == &"Talk", "%s: on its Talk" % path.get_file())
			await seconds(0.7)
			check(not look.mouth.is_playing(), "%s: quiet after its time" % path.get_file())
			check(look.shout(), "%s: shouts" % path.get_file())
		enemy.queue_free()
		await frames(1)
	return true


func test_the_nomenklatura_rams_round_and_round() -> bool:
	var enemy := _enemy("res://enemies/nomenklatura.tscn")
	await frames(2)
	var look := _look(enemy) as NomenklaturaLook
	if not _model_there(look):
		return true
	# The ram's spin goes round and round (a looping clip) for as long as it is on.
	var spin := look.animation_player.get_animation("%s/%s" % [Tier3Look.LIBRARY, NomenklaturaLook.RAM])
	check(spin != null and spin.loop_mode == Animation.LOOP_LINEAR, "the ram's spin loops")
	look.ram()
	check(look.is_attacking() and look.current_action().ends_with(NomenklaturaLook.RAM), "the ram on: %s" % look.current_action())
	# S5: his scene's root is Nomenklatura - the look rams while he charges; he does
	# not charge here, so the look brakes at once (strike: the attack clip's tail).
	await frames(2)
	check(look.current_action() == look.attack_name(), "not charging: the brake, %s" % look.current_action())
	look.stop_attack()
	await frames(2)
	check(not look.is_attacking(), "stopped")
	return true


## The courier runs 13 m/s (courier/speed, twice the hero's) on a stride made for
## 3.4: his clip may play up to look/courier_stride_max 3.8× its pace (the lead,
## task 71), the others' up to the base's 2.5× still.
func test_the_courier_s_stride_keeps_up_with_him() -> bool:
	var courier := _enemy("res://enemies/courier.tscn")
	var typist := _enemy("res://enemies/typist.tscn", Vector3(4.0, 0.0, 0.0))
	await frames(2)
	for enemy: Enemy in [courier, typist]:
		var look := _look(enemy)
		if not _model_there(look):
			return true
		enemy.velocity = Vector3(13.0, 0.0, 0.0)
		look.call(&"_drive", 1.0 / 60.0)
	var stride := _look(courier)
	var pace := stride.natural_run_speed
	check(pace > 1.0, "control: his stride's pace %.2f m/s" % pace)
	check_near(Tuning.default_of(&"look/courier_stride_max"), 3.8, "his cap 3.8×")
	check_near(stride.animation_player.speed_scale, minf(13.0 / pace, 3.8), "71 at 13 m/s his stride plays %.2f× (its pace %.2f m/s)" % [13.0 / pace, pace], 0.01)
	check(stride.animation_player.speed_scale > 2.5 + 0.1, "71 past the base's 2.5×: %.2f" % stride.animation_player.speed_scale)
	check_near(13.0 / (stride.animation_player.speed_scale * pace), 1.0, "71 his feet keep up with him within 5 %%", 0.05)
	check(_look(typist).animation_player.speed_scale <= 2.5 + 0.001, "the others' cap stays 2.5×: %.2f" % _look(typist).animation_player.speed_scale)
	return true


## The shredder's pull (its pull_started / pull_ended, the lead, task 71): sheets of
## paper fly to the slot on his chest while he pulls, none after; the chew spits shreds.
func test_the_shredder_draws_papers_in_and_chews() -> bool:
	var shredder := _enemy("res://enemies/shredder.tscn")
	await frames(2)
	var look := _look(shredder) as ShredderLook
	if not _model_there(look):
		return true
	check(tree.get_nodes_in_group(ShredderLook.PAPER_GROUP).is_empty(), "no papers before the pull")
	shredder.emit_signal(&"pull_started")
	await seconds(0.5)
	var papers := tree.get_nodes_in_group(ShredderLook.PAPER_GROUP)
	check(papers.size() >= 4, "71 pulling: sheets of paper in the air round him: %d" % papers.size())
	var slot := look.slot_point()
	check(slot.y > 0.8 and Enemy.flat_distance(slot, shredder.global_position) < 0.6, "control: the slot on his chest %s" % slot)
	var sheet := papers[0] as Node3D
	var before := sheet.global_position.distance_to(slot)
	await physics_frames(10)
	if is_instance_valid(sheet):
		check(sheet.global_position.distance_to(look.slot_point()) < before, "71 a sheet flies to the slot: %.2f -> %.2f" % [before, sheet.global_position.distance_to(look.slot_point())])
		var colour := ((sheet as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
		check(colour.r > 0.8 and absf(colour.r - colour.b) < 0.05, "paper white, no signal colour: %s" % colour)
	shredder.emit_signal(&"pull_ended")
	await seconds(1.2)
	check(tree.get_nodes_in_group(ShredderLook.PAPER_GROUP).is_empty(), "71 the pull over: every sheet swallowed, none new")
	look.strike()
	await physics_frames(2)
	var shreds := look.find_children("Shreds", "CPUParticles3D", true, false)
	check(shreds.size() == 1 and (shreds[0] as CPUParticles3D).emitting, "71 the chew: the slot spits shreds")
	return true
