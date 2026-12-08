## Task 30.5 (the author: «очень долгая анимация смерти у крипов на втором
## уровне»): tier 2's enemies played their borrowed deaths whole - death_knee
## (the shock worker, the loader, the inspector, the fixer) 4.4 s, its first 1.3 s
## standing, the corpse gone after 5.8 s; the welder's death_flyback 3.0 s, gone
## after 4.4 - where the tier 1 creep is down in 0.3 s and gone after 2.45. Now
## each plays its clip's window from the fall to lying (CharacterVisual.fit_death)
## in t2/death_sec 1.05 s, the creep's; 0 brings their whole clips back.
extends TestCase

const ROLES: Array[StringName] = [&"shock", &"loader", &"welder", &"inspector", &"fixer"]
## The tier 1 creep's death: BeHit_FlyUp from 0.45 of its 1.5 s.
const CREEP_PLAYED := 1.05
## Lying: its hips this low over the floor (metres; standing they are 0.9-1.7).
const LYING := 0.4


func cleanup() -> void:
	Tuning.set_value(&"t2/death_sec", Tiers.TUNING[&"t2/death_sec"])
	super()


## Whether `role`'s model must load: its file there and no LFS pointer.
func _model_required(role: StringName) -> bool:
	var path := ArtModel.character_path(role)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	return not file.get_buffer(24).get_string_from_ascii().begins_with("version https://git-lfs")


## `role` killed where it stands: [seconds till its corpse is gone, its hips'
## height over the floor `at_sec` after its death (-1 without a model)].
func _death(role: StringName, at_sec: float) -> Array:
	var enemy := (load("res://enemies/%s.tscn" % role) as PackedScene).instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = Vector3(0.0, 0.0, -30.0)
	add_node(enemy)
	await frames(3)
	var look := enemy.find_children("*", "CharacterVisual", true, false)[0] as CharacterVisual
	if not look.has_model():
		check(not _model_required(role), "%s: its model loads" % role)
		enemy.queue_free()
		return [-1.0, -1.0]
	var skeleton := look.skeleton
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	var floor_y := enemy.global_position.y
	var before := _corpses()
	var hit := HitInfo.make(enemy.health.hp + 1000.0, HitInfo.KIND_MELEE, null)
	hit.true_damage = true
	enemy.health.apply_hit(hit)
	await frames(1)
	var corpse: Node3D = null
	for node in Engine.get_main_loop().get_nodes_in_group(CharacterVisual.CORPSES_GROUP):
		if not before.has(node):
			corpse = node as Node3D
	check(corpse != null, "%s: a corpse" % role)
	var height := -1.0
	var frame := 1
	while is_instance_valid(corpse) and frame < 60 * 10:
		if frame == roundi(at_sec * 60.0) and is_instance_valid(skeleton):
			height = (skeleton.global_transform * skeleton.get_bone_global_pose(hips)).origin.y - floor_y
		await frames(1)
		frame += 1
	return [frame / 60.0, height]


func _corpses() -> Array[Node]:
	return Engine.get_main_loop().get_nodes_in_group(CharacterVisual.CORPSES_GROUP)


func test_tier_2_dies_as_the_creep() -> bool:
	var gone := CREEP_PLAYED + CharacterVisual.CORPSE_LINGER + CharacterVisual.CORPSE_SINK_SEC
	var creep: Array = await _death(&"creep", CREEP_PLAYED + 0.1)
	if creep[0] > 0.0:
		check(absf(creep[0] - gone) < 0.15, "control: the tier 1 creep's corpse gone after %.2f s: %.2f" % [gone, creep[0]])
	for role in ROLES:
		var seen: Array = await _death(role, Tiers.TUNING[&"t2/death_sec"] + 0.1)
		if seen[0] < 0.0:
			continue
		check(seen[0] <= gone + 0.15, "%s: its corpse gone as the creep's (%.2f s): %.2f s" % [role, gone, seen[0]])
		check(seen[1] >= 0.0 and seen[1] < LYING, "%s: lying %.2f s after its death: hips %.2f m" % [role, Tiers.TUNING[&"t2/death_sec"] + 0.1, seen[1]])
	return true


func test_the_knob_at_0_their_whole_clips() -> bool:
	Tuning.set_value(&"t2/death_sec", 0.0)
	var seen: Array = await _death(&"shock", 1.2)
	if seen[0] > 0.0:
		check(seen[0] > 5.5, "t2/death_sec 0: death_knee whole, the corpse gone after 5.8 s: %.2f" % seen[0])
		check(seen[1] > 0.7, "t2/death_sec 0: still standing 1.2 s after: hips %.2f m" % seen[1])
	return true
