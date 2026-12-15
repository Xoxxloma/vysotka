# Task 28: each fixed_t28.glb as Godot reads it (GLTFDocument): its skeleton's bones,
# its meshes (skinned or not, surfaces, their emission), its bone attachments and
# what hangs on them; and the original fixed.glb's skeleton beside it - the same
# bones, the same rests.
#   godot --headless --path <game> --script <abs>/godot_check.gd -- <t28 dir> <assets dir> <model> ...
extends SceneTree


func _load(path: String) -> Node:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	if err != OK:
		print("LOAD FAILED ", path, " ", err)
		return null
	return doc.generate_scene(state)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var t28: String = args[0]
	var assets: String = args[1]
	for model: String in args.slice(2):
		var made := _load(t28.path_join(model).path_join("fixed_t28.glb"))
		var was := _load(assets.path_join(model).path_join("fixed.glb"))
		if made == null or was == null:
			continue
		var skel := made.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var old := was.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var same := skel.get_bone_count() == old.get_bone_count()
		var worst := 0.0
		for b in mini(skel.get_bone_count(), old.get_bone_count()):
			same = same and skel.get_bone_name(b) == old.get_bone_name(b)
			var rest_a := skel.get_bone_rest(b)
			var rest_b := old.get_bone_rest(b)
			worst = maxf(worst, (rest_a.origin - rest_b.origin).length())
			worst = maxf(worst, (rest_a.basis.get_rotation_quaternion().angle_to(rest_b.basis.get_rotation_quaternion())))
		print("MODEL %s bones %d same names %s worst rest diff %.6f" % [model, skel.get_bone_count(), same, worst])
		for mi: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			var lines := PackedStringArray()
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
				var tris: int = (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
				lines.append("%s tris %d emission %s" % [mat.resource_name if mat else "-", tris, (mat != null and mat.emission_enabled and mat.emission_texture != null)])
			print("  MESH %s skin %s parent %s | %s" % [mi.name, mi.skin != null, mi.get_parent().get_class(), " ; ".join(lines)])
		for ba: BoneAttachment3D in made.find_children("*", "BoneAttachment3D", true, false):
			var kids := PackedStringArray()
			for c in ba.get_children():
				kids.append("%s(%s)" % [c.name, c.get_class()])
			print("  ATTACH %s bone %s -> %s" % [ba.name, ba.bone_name, ", ".join(kids)])
		var anims := made.find_children("*", "AnimationPlayer", true, false)
		print("  ANIMS %s" % [(anims[0] as AnimationPlayer).get_animation_list() if not anims.is_empty() else "none"])
		made.free()
		was.free()
	quit(0)
