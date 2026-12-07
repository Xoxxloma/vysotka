## Task 28 (the lead after batch A): the conveyor hazard's look of the assembly
## line's sections laid on the floor - straight ones as its length takes, the end
## with its drive where it carries to, no boxes' slats; its belt's ribs running
## at its speed; the parts K1/K2 riding it the way it carries, sinking into the
## drive at its end. Its carrying as before (its own tests).
extends TestCase


func _conveyor(rect: Rect2, along: Vector2) -> Conveyor:
	var conveyor := Conveyor.new().setup(rect, along)
	add_node(conveyor)
	return conveyor


func test_its_sections_its_drive_no_slats() -> bool:
	if ObstacleLook.scene_of(Conveyor.LINE_MODEL) == null or ObstacleLook.scene_of(Conveyor.END_MODEL) == null:
		check(not ResourceLoader.exists(ObstacleLook.model_path(Conveyor.LINE_MODEL)), "the sections' files are there: they load")
		return true
	var conveyor := _conveyor(Rect2(-4.0, -0.6, 8.0, 1.2), Vector2.RIGHT)
	await physics_frames(1)
	var look := conveyor.get_node_or_null(^"Look") as Node3D
	check(look != null, "on its models")
	check(conveyor.find_children("Slat*", "MeshInstance3D", false, false).is_empty(), "no boxes' slats")
	if look == null:
		return true
	check(look.get_child_count() >= 3, "8 m: the end and its straight ones (%d)" % look.get_child_count())
	# Its drive at the far end the way it carries: the highest of its look there.
	var box := AABB()
	var first := true
	for node in look.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		# Its sections (the riding parts apart).
		if mesh.get_parent() != null and String(mesh.get_parent().name).begins_with("Part") or String(mesh.get_path()).contains("/Part"):
			continue
		var drawn := conveyor.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = drawn if first else box.merge(drawn)
		first = false
	check(box.end.y < 0.35, "laid on the floor: %.2f m high at most" % box.end.y)
	check(box.size.z > 1.1 and box.size.z < 1.2 * 1.5, "as wide as it is (its drive's housing a little wider): %.2f" % box.size.z)
	check(box.position.x > -4.3 and box.end.x < 4.3, "as long as it is: %s" % box)
	return true


func test_its_ribs_run_and_its_parts_ride() -> bool:
	if ObstacleLook.scene_of(Conveyor.LINE_MODEL) == null:
		return true
	var conveyor := _conveyor(Rect2(-4.0, -0.6, 8.0, 1.2), Vector2.RIGHT)
	await physics_frames(1)
	var belts := conveyor.find_children("Belt*", "MeshInstance3D", true, false)
	check(not belts.is_empty() and (belts[0] as MeshInstance3D).material_override is ShaderMaterial, "its belt's ribs (a shader)")
	if belts.is_empty():
		return true
	var ribs := (belts[0] as MeshInstance3D).material_override as ShaderMaterial
	var before := float(ribs.get_shader_parameter(&"shift"))
	var parts := conveyor.find_children("Part*", "Node3D", true, false)
	check(not parts.is_empty(), "K1/K2 riding it: %d" % parts.size())
	var xs: Array[float] = []
	for part in parts:
		xs.append((part as Node3D).position.x)
	await physics_frames(6)
	check(not is_equal_approx(float(ribs.get_shader_parameter(&"shift")), before), "the ribs run")
	var moved := 0
	for index in parts.size():
		var now := (parts[index] as Node3D).position.x
		if now > xs[index] + 0.05 or now < xs[index] - 2.0:
			moved += 1
	check_eq(moved, parts.size(), "every part carried the way it carries (or round again into the drive)")
	return true


func test_the_way_turns_its_look() -> bool:
	if ObstacleLook.scene_of(Conveyor.LINE_MODEL) == null:
		return true
	var conveyor := _conveyor(Rect2(-0.6, -3.0, 1.2, 6.0), Vector2(0.0, -1.0))
	await physics_frames(1)
	var look := conveyor.get_node(^"Look") as Node3D
	var forward := look.global_basis.x
	check(forward.dot(Vector3(0.0, 0.0, -1.0)) > 0.99, "its +x the way it carries (north): %s" % forward)
	return true
