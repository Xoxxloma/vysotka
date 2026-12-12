## Acceptance, rules §8б.19, 49.P4 (playtest task-49, the author: «сейчас двери не сильно видно;
## предлагаю подсвечивать жёлтым или чтобы значки моргали»; of the frames, «подсветка»;
## game-developer-3's ceeda5e0, rules 94e2a280):
## - an open door lit: its stencil's pictogram and word glow in the interface's ochre
##   (Palette.UI_HEAD x1.3), unshaded - no light whitens them; an ochre edge glows round the
##   doorway; a warm ochre light at the door; the three's gold (Palette.ALLY) never;
## - in the fight the door shut, no stencil (nothing lit); a door shut for maintenance (§8ц.7)
##   its worn paint, not lit.
## Read by game-developer-3's names: the door's DoorStencil (Icon, Word, its DoorGlow with the
## edge's bars and its OmniLight3D); Door.WIDTH, Door.HEIGHT the doorway; is_locked() (§8ц.7).
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const DOORS47 := preload("res://tests/qa/test_qa_doors47.gd")
const LIT := 1.3
## The house remembering the vent on tier 1 (test_qa_house21): its first fork's vent shut.
const KNOBS := {
	&"run/structure": 1.0, &"house/enabled": 1.0, &"wave/spawn_telegraph": 0.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0,
}
## «по краю проёма»: the edge this near the doorway's sides and head, no thicker than this.
const HUG := 0.15
const THIN := 0.15
## «у двери»: the light this near the doorway's foot.
const NEAR_DOOR := 2.5


## The lit paint by the rule: the interface's ochre x1.3, whole.
static func _lit_paint() -> Color:
	return Color(Palette.UI_HEAD.r * LIT, Palette.UI_HEAD.g * LIT, Palette.UI_HEAD.b * LIT, 1.0)


static func _close(a: Color, b: Color, slack: float = 0.01) -> bool:
	return absf(a.r - b.r) <= slack and absf(a.g - b.g) <= slack and absf(a.b - b.b) <= slack


## The ochre's hue (as UI_HEAD's, its brightness aside).
static func _ochre(colour: Color) -> bool:
	return absf(colour.h - Palette.UI_HEAD.h) <= 0.01 and absf(colour.s - Palette.UI_HEAD.s) <= 0.03


static func _material(mesh: MeshInstance3D) -> StandardMaterial3D:
	var material := mesh.material_override as StandardMaterial3D
	if material == null and mesh.mesh != null:
		material = mesh.get_active_material(0) as StandardMaterial3D
	return material


## The door's lights of the sign (its DoorGlow's), shown.
static func _sign_lights(door: Door) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for glow in door.find_children("DoorGlow", "", true, false):
		for node in glow.find_children("*", "OmniLight3D", true, false):
			if (node as OmniLight3D).is_visible_in_tree():
				out.append(node)
	return out


## The fight: every door shut, no stencil, no sign's light.
func _check_the_fight(label: String) -> void:
	for door in arena.get_doors():
		var stencil := door.get_node_or_null(^"DoorStencil") as Node3D
		var shown := stencil != null and stencil.is_visible_in_tree()
		check(not door.is_open() and not shown and _sign_lights(door).is_empty(), "§8б.19 (49.P4) %s %s: in the fight shut, no stencil, nothing lit (open %s, stencil %s, lights %d)" % [label, door.name, door.is_open(), shown, _sign_lights(door).size()])


## An open door: its pictogram and word the lit ochre, unshaded, never gold.
func _check_the_paint(label: String, stencil: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	var icon := stencil.get_node_or_null(^"Icon") as MeshInstance3D
	check(icon != null, "§8б.19 %s: its pictogram" % label)
	if icon != null:
		parts.append(icon)
	var word := stencil.get_node_or_null(^"Word")
	if word != null:
		for letter in word.find_children("*", "MeshInstance3D", true, false):
			parts.append(letter)
	for part in parts:
		var material := _material(part)
		var paint := material.albedo_color if material != null else Color.BLACK
		check(material != null and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "§8б.19 (49.P4) %s %s: lit of itself, unshaded - no light whitens it" % [label, part.name])
		check(_close(paint, _lit_paint()) and is_equal_approx(paint.a, 1.0), "§8б.19 (49.P4) %s %s: the interface's ochre x1.3 %s: %s" % [label, part.name, _lit_paint().to_html(false), paint.to_html(false)])
		check(COLORS.signal_of(paint) != COLORS.GOLD and not _close(paint, Palette.ALLY, 0.03), "§8б.19 (49.P4) %s %s: never the three's gold: %s" % [label, part.name, paint.to_html(false)])
	check(word == null or parts.size() > 1, "§8б.19 %s: its word's letters" % label)


## An open door: the doorway's edge glowing ochre round its sides and head (in the door's frame).
func _check_the_edge(label: String, door: Door, glow: Node) -> void:
	var to_door := door.global_transform.affine_inverse()
	var half := Door.WIDTH * 0.5
	var union := AABB()
	var bars := 0
	for node in glow.find_children("*", "MeshInstance3D", true, false):
		var bar := node as MeshInstance3D
		if not bar.is_visible_in_tree():
			continue
		var box := to_door * bar.global_transform * bar.get_aabb()
		union = box if bars == 0 else union.merge(box)
		bars += 1
		var cross := minf(box.size.x, box.size.y)
		var aside := box.position.x >= half - 0.05 or box.end.x <= -half + 0.05
		var above := box.position.y >= Door.HEIGHT - 0.05
		check(cross <= THIN and (aside or above), "§8б.19 (49.P4) %s: an edge's bar on the doorway's rim, not over it: %s" % [label, box])
		var material := _material(bar)
		var colour := material.albedo_color if material != null else Color.BLACK
		check(material != null and _ochre(colour) and COLORS.signal_of(colour) != COLORS.GOLD, "§8б.19 (49.P4) %s: the edge ochre, not gold: %s" % [label, colour.to_html(false)])
		check(material != null and (material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or material.emission_enabled), "§8б.19 (49.P4) %s: the edge glowing" % label)
	check(bars >= 3, "§8б.19 (49.P4) %s: the edge's sides and head: %d bars" % [label, bars])
	if bars > 0:
		check(absf(union.position.x + half) <= HUG and absf(union.end.x - half) <= HUG, "§8б.19 (49.P4) %s: the edge at the doorway's sides ±%.2f m: %.2f..%.2f" % [label, half, union.position.x, union.end.x])
		check(union.position.y <= 0.1 and absf(union.end.y - Door.HEIGHT) <= HUG, "§8б.19 (49.P4) %s: from the floor to the doorway's head %.2f m: %.2f..%.2f" % [label, Door.HEIGHT, union.position.y, union.end.y])


## An open door: a warm ochre light at it, reaching its painted sign.
func _check_the_light(label: String, door: Door, icon: MeshInstance3D) -> void:
	var lights := _sign_lights(door)
	check(lights.size() >= 1, "§8б.19 (49.P4) %s: a warm light at the door" % label)
	for light in lights:
		var colour := light.light_color
		var at := light.global_position - door.global_position
		check(_ochre(colour) and COLORS.signal_of(colour) != COLORS.GOLD, "§8б.19 (49.P4) %s: the light ochre, warm, not gold: %s" % [label, colour.to_html(false)])
		check(light.light_energy > 0.0 and at.length() <= NEAR_DOOR and at.dot(door.global_basis.z) >= 0.0, "§8б.19 (49.P4) %s: at the door, on the room's side: %.2f m, energy %.2f" % [label, at.length(), light.light_energy])
		if icon != null:
			check(light.global_position.distance_to(icon.global_position) < light.omni_range, "§8б.19 (49.P4) %s: it reaches the painted sign" % label)


## A door shut for maintenance (§8ц.7): its worn paint as ever, no glow, no light.
func _check_the_shut(label: String, door: Door) -> void:
	var stencil := door.get_node_or_null(^"DoorStencil") as Node3D
	var icon := stencil.get_node_or_null(^"Icon") as MeshInstance3D if stencil != null else null
	var material := _material(icon) if icon != null else null
	check(material != null, "§8ц.7 %s: the shut door's sign painted" % label)
	if material == null:
		return
	var paint := material.albedo_color
	check(material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not _close(paint, _lit_paint()), "§8ц.7, 49.P4 %s: shut for maintenance - worn paint, not lit: %s" % [label, paint.to_html(false)])
	check(DOORS47._wrong(paint).is_empty(), "§8б.19 %s: the worn paint no white, signal or gold: %s" % [label, paint.to_html(false)])
	var glow := stencil.find_child("DoorGlow", true, false) as Node3D
	check((glow == null or not glow.is_visible_in_tree()) and _sign_lights(door).is_empty(), "§8ц.7, 49.P4 %s: no edge, no light" % label)


## One room cleared: each open door lit, a shut one not. Returns [open, shut] looked at.
func _check_the_doors(label: String) -> Vector2i:
	var seen := Vector2i.ZERO
	for door in arena.get_doors():
		var name_of := "%s %s %s" % [label, door.kind, door.name]
		if door.is_locked():
			seen.y += 1
			_check_the_shut(name_of, door)
			continue
		if not door.is_open():
			continue
		var stencil := door.get_node_or_null(^"DoorStencil") as Node3D
		check(stencil != null and stencil.is_visible_in_tree(), "§8б.19 %s: the open door's stencil" % name_of)
		if stencil == null or not stencil.is_visible_in_tree():
			continue
		seen.x += 1
		_check_the_paint(name_of, stencil)
		var glow := stencil.find_child("DoorGlow", true, false) as Node3D
		check(glow != null and glow.is_visible_in_tree(), "§8б.19 (49.P4) %s: the doorway's edge glowing" % name_of)
		if glow != null:
			_check_the_edge(name_of, door, glow)
		_check_the_light(name_of, door, stencil.get_node_or_null(^"Icon") as MeshInstance3D)
	return seen


## The tier walked to its first fork (the vent shut there for maintenance): in each fight the
## doors shut and unlit; cleared, each open door lit ochre, its edge and its light; the shut one not.
func test_an_open_door_lit_ochre_a_shut_one_not() -> bool:
	MetaStore.path = qa_meta_path("doors49")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.set_house_value("runs", [{"paths": {"1": {"vent": 3}}}])
	await start_main(22001, KNOBS)
	no_hit_stop()
	var fights := 0
	var seen := Vector2i.ZERO
	for room in 8:
		await physics_frames(3)
		if director.state == RunDirector.State.FIGHT:
			fights += 1
			_check_the_fight(room_label())
			await clear_room(60.0)
		await physics_frames(5)
		await game_seconds(0.4)
		seen += _check_the_doors(room_label())
		if seen.y > 0 and seen.x >= 4:
			break
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if door_of(k) != null:
				kind = k
				break
		if kind == &"" or not await walk_through(kind):
			break
	check(fights >= 2, "control: fights looked at: %d" % fights)
	check(seen.x >= 4, "control: open doors looked at: %d" % seen.x)
	check(seen.y >= 1, "control: a door shut for maintenance looked at (the vent at the first fork): %d" % seen.y)
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	return true
