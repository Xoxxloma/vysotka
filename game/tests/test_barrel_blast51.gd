## Task 51.6 (the author on build task-50: «баллон (проп) взрывается тоже крайне
## плохо + баг: после взрыва красная точка над ним остаётся»): a barrel or a gas
## cylinder blown up leaves nothing of itself in the air - no red beacon over where
## it stood, no fuse glow, no prop - and its blast is seen: a flash, a fireball
## out fast and down fast, smoke, a mark and its torn bottom on the floor. Nothing
## of its rules here (test_env_targets, test_qa_env hold the reach and the damage).
extends TestCase

## Higher than this over the floor a thing is «in the air» (its remains lie lower).
const IN_THE_AIR := 0.5
const NEAR := 0.7


func _kitchen() -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2", false)
	add_node(arena)
	return arena


func _cylinders(arena: Arena) -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	for target in EnvTargets.targets(arena):
		if target.kind == EnvTarget.KIND_BARREL and arena.is_ancestor_of(target):
			out.append(target)
	return out


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The visible things of the scene standing in the air within NEAR of `at`.
func _in_the_air(at: Vector3) -> PackedStringArray:
	var out := PackedStringArray()
	for node in tree.root.find_children("*", "VisualInstance3D", true, false):
		var seen := node as VisualInstance3D
		if not seen.is_visible_in_tree() or seen.is_queued_for_deletion() or seen is Light3D:
			continue
		if seen.global_position.y > IN_THE_AIR and _flat(seen.global_position, at) <= NEAR:
			out.append("%s (%.2f m up)" % [tree.root.get_path_to(seen), seen.global_position.y])
	return out


## A tone of fire or of soot and steel: nearly no colour at all, or warm (red to
## yellow-orange) - never the hero's teal, the glitch's violet or the three's gold
## (an ochre: a fire's yellow is hot, at full brightness).
func _fire_or_grey(color: Color) -> bool:
	if color.s < 0.3 or color.v < 0.2:
		return true
	var gold := absf(color.h - Palette.ALLY.h) < 0.03 and color.v < 0.95
	return (color.h <= 0.125 or color.h >= 0.97) and not gold


## The bug. Red on the code before it at «no red beacon left over it»: NeonLook's
## beacon on a gas cylinder was the room's look's own node and stayed, blinking,
## 1.9 m up over the place.
func test_a_blown_cylinder_leaves_no_beacon_and_nothing_in_the_air() -> bool:
	var arena := _kitchen()
	await physics_frames(3)
	var cylinders := _cylinders(arena)
	check(cylinders.size() >= 2, "control: the kitchen's gas cylinders: %d" % cylinders.size())
	if cylinders.size() < 2:
		return true
	var blown := cylinders[0]
	var kept := cylinders[1]
	var at := blown.global_position
	var lamps := func(where: Vector3) -> int:
		var count := 0
		for node in arena.find_children("Beacon*", "", true, false):
			var lamp := node as Node3D
			if lamp != null and lamp.is_visible_in_tree() and not lamp.is_queued_for_deletion() and _flat(lamp.global_position, where) <= NEAR:
				count += 1
		return count
	check_eq(lamps.call(at), 1, "control: a red beacon on the cylinder while it stands")
	check(not _in_the_air(at).is_empty(), "control: the cylinder and its beacon stand in the air")
	blown.go_off(Breakable.CAUSE_HIT)
	await physics_frames(2)
	check(not blown.is_ready(), "control: it blew up")
	check_eq(lamps.call(at), 0, "the author: no red beacon left over it")
	check_eq(lamps.call(kept.global_position), 1, "the other cylinder keeps its own")
	# Its blast over (the fireball 1.2 s, the smoke 3.2 s): nothing of it in the air.
	await seconds(4.0)
	var left := _in_the_air(at)
	check(left.is_empty(), "nothing hangs where it stood: %s" % ", ".join(left))
	var remains := blown.get_node_or_null(^"Remains") as Node3D
	check(remains != null and remains.is_visible_in_tree(), "what is left lies on the floor: its remains")
	if remains != null:
		for name: String in ["Scorch", "Stump"]:
			var part := remains.get_node_or_null(NodePath(name)) as Node3D
			check(part != null and part.is_visible_in_tree() and part.global_position.y < IN_THE_AIR, "its %s on the floor" % name.to_lower())
	return true


## The blast seen, whoever set it off: the flash, the fireball's lobes out fast and
## gone soon, the shock and the dust to its reach, smoke after it; a plain barrel too.
func test_its_blast_a_flash_a_fireball_out_fast_and_down_smoke_a_mark() -> bool:
	var layout := RoomLayout.new()
	layout.id = &"blast_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.barrels = PackedVector2Array([Vector2(0.0, -2.0)])
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	await physics_frames(3)
	var barrels := _cylinders(arena)
	check_eq(barrels.size(), 1, "control: a barrel on the floor")
	if barrels.is_empty():
		return true
	var barrel := barrels[0]
	var radius := EnvTarget.tuned(&"env/barrel_radius")
	var blast := EnvTarget.BLAST
	check(arena.find_child("FxBarrelBall", true, false) == null, "control: no blast before it")
	barrel.go_off(Breakable.CAUSE_HIT)
	await frames(2)
	for name: String in ["FxFlash", "FxBarrelGlare", "FxBarrelBall", "FxShock", "FxDust", "FxBarrelSmoke"]:
		check(arena.find_child(name, true, false) != null, "as it blows: %s" % name)
	var ball := arena.find_child("FxBarrelBall", true, false) as Node3D
	if ball != null:
		var lobes := ball.find_children("Lobe*", "MeshInstance3D", true, false)
		check(lobes.size() >= 3, "a fireball of lobes, not one ball: %d" % lobes.size())
		var light := ball.get_node_or_null(^"FireLight") as OmniLight3D
		check(light != null and _fire_or_grey(light.light_color) and light.light_color.s >= 0.5, "its light warm")
		for node in lobes:
			var material := (node as MeshInstance3D).material_override as ShaderMaterial
			for key: StringName in [&"core_color", &"fire_color", &"smoke_color"]:
				var color: Color = material.get_shader_parameter(key)
				check(_fire_or_grey(color), "%s's %s fire or soot: %s" % [node.name, key, color])
		await seconds(blast.GROW_SEC + 0.1)
		var main := ball.get_node_or_null(^"Lobe0") as MeshInstance3D
		if main != null:
			check(main.scale.x >= radius * blast.BALL_SHARE * 0.9, "out fast: %.2f m in %.2f s" % [main.scale.x, blast.GROW_SEC + 0.1])
			check(main.scale.x <= radius, "inside its reach")
	await seconds(blast.BALL_SEC + 0.3)
	check(arena.find_child("FxBarrelBall", true, false) == null, "and down: gone %.1f s after" % (blast.BALL_SEC + blast.GROW_SEC + 0.4))
	check(arena.find_child("FxBarrelSmoke", true, false) != null, "smoke after it")
	await seconds(blast.SMOKE_SEC)
	check(arena.find_child("FxBarrelSmoke", true, false) == null, "the smoke gone")
	var remains := barrel.get_node_or_null(^"Remains") as Node3D
	check(remains != null and remains.get_node_or_null(^"Scorch") != null, "the mark on the floor stays")
	var body := barrel.get_node_or_null(^"Model")
	if body == null:
		body = barrel.get_node_or_null(^"Stand-in")
	check(body != null and not (body as Node3D).is_visible_in_tree(), "the prop itself is gone")
	return true


## Engineering §7: its blast's materials are made as the room is built, not in the
## fight - one of each kind kept for the game, drawn once under the floor.
func test_its_materials_kept_from_the_room_s_build() -> bool:
	var blast := EnvTarget.BLAST
	blast.kept().clear()
	var layout := RoomLayout.new()
	layout.id = &"blast_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.barrels = PackedVector2Array([Vector2(0.0, -2.0)])
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	await physics_frames(2)
	var kept := blast.kept().duplicate()
	check(kept.size() >= 5, "the room's build keeps its blast's materials: %d" % kept.size())
	var parts := arena.find_child(blast.WARMUP, true, false) as Node3D
	check(parts != null, "control: its look made at the room's build")
	if parts != null:
		for node in parts.find_children("*", "VisualInstance3D", true, false):
			var seen := node as VisualInstance3D
			if seen is Light3D:
				check(not seen.visible, "its light off: %s" % seen.name)
			elif seen.is_visible_in_tree():
				check(seen.global_position.y < -1.0, "under the floor: %s at %.2f m" % [parts.get_path_to(seen), seen.global_position.y])
	await seconds(blast.WARM_SEC + 0.3)
	check(arena.find_child(blast.WARMUP, true, false) == null, "the warm-up gone")
	check_eq(blast.kept().size(), kept.size(), "the kept outlive it")
	var kinds := {}
	for material: Material in kept:
		kinds[_kind(material)] = true
	var barrel := _cylinders(arena)[0]
	barrel.go_off(Breakable.CAUSE_HIT)
	await frames(2)
	var seen_count := 0
	for name: String in ["FxFlash", "FxBarrelGlare", "FxBarrelBall", "FxDust", "FxSparks", "FxBarrelSmoke"]:
		var holder := arena.find_child(name, true, false)
		if holder == null:
			continue
		for node in holder.find_children("*", "", true, false):
			for material in FireBottle.BOTTLE_LOOK.materials_of(node):
				seen_count += 1
				check(kinds.has(_kind(material)), "%s/%s draws a kind kept" % [name, node.name])
	for node in barrel.get_node(^"Remains").get_children():
		for material in FireBottle.BOTTLE_LOOK.materials_of(node):
			seen_count += 1
			check(kinds.has(_kind(material)), "its %s draws a kind kept" % node.name)
	check(seen_count >= 8, "control: the blast draws its materials: %d" % seen_count)
	return true


## A material's kind: what makes its shader (test_bottle_look35's).
func _kind(material: Material) -> String:
	if material is ShaderMaterial:
		return "shader %d" % (material as ShaderMaterial).shader.get_instance_id()
	var base := material as BaseMaterial3D
	if base == null:
		return material.get_class()
	return var_to_str([base.get_class(), base.transparency, base.shading_mode, base.blend_mode, base.cull_mode, base.depth_draw_mode, base.billboard_mode, base.billboard_keep_scale, base.vertex_color_use_as_albedo, base.albedo_texture != null, base.proximity_fade_enabled, base.disable_receive_shadows, base.emission_enabled, base.no_depth_test, base.texture_filter])
