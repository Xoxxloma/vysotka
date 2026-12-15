## Task 64.6 (the author on build task-60, his second run - the house's answer «Керогаз»,
## header house: guard:arson: «на обычных мобах какая то плита СЗАДИ … выглядит очень
## криво»; rules §8ц.3): the guard's mark rides the model's bones. The asbestos cape on
## a creep is on its Spine2, behind its back, close to the body (not a slab standing off
## the turning figure), and stays behind as the creep turns and moves; the helmet on its
## head.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
## The cape's middle within this of the chest's bone (the old slab stood a fixed 1.05 m
## up and 0.2 m back off the figure's root, whatever the pose).
const NEAR := 0.5


func _creep(module: StringName) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	HouseGuard.put(enemy, module)
	add_node(enemy)
	return enemy


func _look(enemy: Enemy) -> CharacterVisual:
	return SkinShell.look_of(enemy)


func _skeleton(enemy: Enemy) -> Skeleton3D:
	var found := enemy.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


func _bone_at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


## The world middle of `node`'s mesh.
func _middle(node: MeshInstance3D) -> Vector3:
	return node.global_transform * node.get_aabb().get_center()


func test_the_cape_rides_the_back() -> bool:
	var enemy := _creep(&"arson")
	await physics_frames(6)
	var look := _look(enemy)
	check(look != null and look.has_model(), "control: the creep's model")
	if look == null or not look.has_model():
		return true
	var mark := enemy.find_child(HouseGuard.MARK_NAME, true, false)
	check(mark != null and bool(mark.call(&"is_on_bones")), "task 64.6 its mark on the bones")
	var cape := enemy.find_child("Cape", true, false) as MeshInstance3D
	check(cape != null, "§8ц.3 the asbestos cape")
	if cape == null:
		return true
	var holder := cape.get_parent() as BoneAttachment3D
	check(holder != null and holder.bone_name == "mixamorig_Spine2", "task 64.6 on the chest's bone: %s" % [cape.get_parent()])
	var skeleton := _skeleton(enemy)
	for way: Vector3 in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]:
		enemy.face(way)
		await physics_frames(4)
		var spine := _bone_at(skeleton, "mixamorig_Spine2")
		var off := _middle(cape) - spine
		check(off.length() < NEAR, "task 64.6 facing %s: close to the chest (%.2f m)" % [way, off.length()])
		check(Enemy.flat(off).dot(enemy.facing) < -0.05, "task 64.6 facing %s: behind the back (%s)" % [way, off])
	return true


func test_the_helmet_on_the_head() -> bool:
	var enemy := _creep(&"heartburst")
	await physics_frames(6)
	var look := _look(enemy)
	if look == null or not look.has_model():
		check(false, "control: the creep's model")
		return true
	var mark := enemy.find_child(HouseGuard.MARK_NAME, true, false)
	var parts: Array = mark.call(&"parts") if mark != null else []
	check_eq(parts.size(), 1, "control: the helmet")
	if parts.is_empty():
		return true
	var helmet := parts[0] as MeshInstance3D
	var holder := helmet.get_parent() as BoneAttachment3D
	check(holder != null and holder.bone_name == "mixamorig_Head", "task 64.6 on the head's bone")
	var head := _bone_at(_skeleton(enemy), "mixamorig_Head")
	check(_middle(helmet).y > head.y and _middle(helmet).distance_to(head) < 0.35, "task 64.6 over the head, on it: %s, the head %s" % [_middle(helmet), head])
	return true
