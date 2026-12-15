## Acceptance, rules §8б.19 (task 47.4, the author on doors_47_4.jpg: «мне нравится трафарет на
## полу», «двери… сейчас просто чёрные дыры», «можно их время от времени разносить по разным
## стенам»; game-developer2's 79a70d09; the colour §8н.3 of 25fc96f4):
## - the way's sign is a stencil painted on the floor before the doorway (its pictogram and
##   word; the decrees beside them), worn paint - not white, no colour of a signal, not the
##   allies' gold; no white caption over a door; the sign never under the swung leaf;
## - an open doorway cut through the wall shows its way beyond, and the way's lamps light it
##   alone, not the room (their own layer, the room's nothing on it);
## - `fork/spread` 1: the tier's forks take turns, together and spread; spread, the side
##   doors stand on the side walls - never the wall of the way in, never the south wall; a
##   room that cannot take part keeps its doors on the far wall; `fork/spread` 0: all on the
##   far wall, as before.
## The line «what the way gives» shown only at the door: test_qa_signs.
## Read by game-developer2's names: Door.get_sign(), is_hint_shown(), through; the door's
## DoorStencil (Icon, Word, Decree_<id>, Cross); its Look (shows_beyond(), is_dark(), the
## leaves Leaf*), the way beyond's lamps «Lamp» (art/door_beyond.gd LAYER); RoomLayout
## side_doors; RoomTemplates.DOOR_SPREAD (takes_part); the run's tier rooms' «fork_after».
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const TIER := {
	&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## art/door_beyond.gd LAYER: the way beyond's own layer.
const BEYOND_LAYER := 4
const WHITE_SAT := 0.1
const WHITE_VALUE := 0.75


## Walks the tier from `run_seed` with `knobs`, calling `look` on every cleared room (its
## index); stops early once `enough` (when given) says so - the walk is the full check's
## longest (its chunk's 1500 s, batch 47). Returns the rooms looked at.
func _walk(run_seed: int, knobs: Dictionary, rooms: int, look: Callable, enough: Callable = Callable()) -> int:
	await start_main(run_seed, TIER.merged(knobs, true))
	no_hit_stop()
	var seen := 0
	for room in rooms:
		await physics_frames(3)
		var spawn := player.global_position
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
		await physics_frames(5)
		seen += 1
		await look.call(room, spawn)
		if (director.call(&"room_info") as Dictionary).get("type") == &"rest_boss":
			break
		if enough.is_valid() and bool(enough.call()):
			break
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
			if door_of(k) != null:
				kind = k
				break
		if kind == &"" or not await walk_through(kind):
			break
	return seen


## What is wrong with a paint colour: "" none.
static func _wrong(colour: Color, gold_ok: bool = false) -> String:
	var signal_name := COLORS.signal_of(colour)
	if signal_name in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET] or (signal_name == COLORS.GOLD and not gold_ok):
		return String(signal_name)
	if colour.s < WHITE_SAT and colour.v > WHITE_VALUE:
		return "white"
	return ""


## The world XZ rectangle of the meshes under `root` (visible ones).
static func _footprint(root: Node) -> Rect2:
	var out := Rect2()
	var any := false
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		var flat := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)).abs()
		out = flat if not any else out.merge(flat)
		any = true
	return out if any else Rect2()


## The wall a door stands on by its facing into the room: north (the far, facing +Z),
## south, west, east.
static func _wall_of(door: Door) -> String:
	var into := door.global_basis.z.normalized()
	if into.z > 0.7:
		return "north"
	if into.z < -0.7:
		return "south"
	return "west" if into.x > 0.0 else "east"


## The wall nearest the hero's spawn in the room: the wall of his way in.
func _entry_wall(spawn: Vector3) -> String:
	var local := arena.to_local(spawn)
	var half := arena.layout.size * 0.5
	var gaps := {"north": local.z + half.y, "south": half.y - local.z, "west": local.x + half.x, "east": half.x - local.x}
	var best := "north"
	for wall: String in gaps:
		if float(gaps[wall]) < float(gaps[best]):
			best = wall
	return best


## 1: in every room of a tier - each open door its stencil on the floor before it, its paint
## no white, no signal and no gold (the decrees the Housekeeper's amber, no signal); no white
## caption over a door with the hero off it; the stencil clear of the swung leaf; a doorway
## through the wall its way beyond, not dark, the way's lamps on their own layer alone and
## nothing of the room on it.
func test_the_stencil_the_doorway_and_its_light() -> bool:
	var stencils := [0]
	var beyond := [0]
	var look := func(_room: int, _spawn: Vector3) -> void:
		var middle := arena.to_global(Vector3.ZERO)
		place_player(middle)
		await game_seconds(0.4)
		for door in arena.get_doors():
			if not door.is_open():
				continue
			var label := "%s %s %s" % [room_label(), door.kind, door.name]
			check(door.get_sign() != &"", "§8б.19 (47.4) %s: the open door has its way's sign" % label)
			var stencil := door.get_node_or_null(^"DoorStencil") as Node3D
			check(stencil != null and stencil.is_visible_in_tree(), "§8б.19 (47.4) %s: its sign painted on the floor (DoorStencil)" % label)
			if stencil == null or not stencil.is_visible_in_tree():
				continue
			stencils[0] += 1
			var icon := stencil.get_node_or_null(^"Icon") as MeshInstance3D
			check(icon != null and icon.global_position.y < 0.1, "§8б.19 %s: the pictogram on the floor: %s" % [label, icon.global_position if icon != null else "none"])
			var offset := stencil.global_position - door.global_position
			if icon != null:
				var ahead := (icon.global_position - door.global_position).dot(door.global_basis.z.normalized())
				check(ahead > 0.0 and ahead < 3.0, "§8б.19 %s: before the doorway, in the room: %.2f m out" % [label, ahead])
			for node in stencil.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				var material := mesh.material_override as StandardMaterial3D
				if material == null and mesh.mesh != null:
					material = mesh.get_active_material(0) as StandardMaterial3D
				if material == null:
					continue
				var decree := String(mesh.name).begins_with("Decree_")
				var wrong := _wrong(material.albedo_color, decree)
				check(wrong.is_empty(), "§8б.19, §8н.3 (47.4) %s: the stencil's %s paint no white, signal or gold: %s %s" % [label, mesh.name, material.albedo_color.to_html(false), wrong])
			# No white caption over a door; its line hidden with the hero off it.
			for node in door.find_children("*", "Label3D", true, false):
				var text := node as Label3D
				if not text.is_visible_in_tree() or text.text.strip_edges().is_empty() or flat_distance(player.global_position, door.get_entry_point()) <= 3.0:
					continue
				var white := text.modulate.s < WHITE_SAT and text.modulate.v > WHITE_VALUE
				check(String(text.name) != "Label" and not white, "§8б.19 (47.4) %s: no white caption over the door, its line hidden off it: «%s» %s" % [label, text.text.left(30), text.modulate.to_html(false)])
			# Clear of the leaf swung open.
			var doorlook := door.get_node_or_null(^"Look")
			if doorlook != null:
				var signs := _footprint(stencil)
				for leaf in doorlook.find_children("Leaf*", "", true, false):
					var swung := _footprint(leaf)
					if swung.has_area() and signs.has_area():
						check(not swung.grow(-0.02).intersects(signs), "§8б.19 (47.4) %s: the sign not under the swung leaf %s (%s and %s)" % [label, leaf.name, swung, signs])
				if door.through and doorlook.has_method(&"shows_beyond"):
					beyond[0] += 1
					check(bool(doorlook.call(&"shows_beyond")) and not bool(doorlook.call(&"is_dark")), "§8б.19 (47.4) %s: the doorway shows its way beyond, not dark" % label)
					var lamps := doorlook.find_children("Lamp", "Light3D", true, false)
					for lamp in lamps:
						var mask := (lamp as Light3D).light_cull_mask
						check_eq(mask, 1 << (BEYOND_LAYER - 1), "§8б.19 (47.4) %s: the way's lamp lights its own layer %d alone" % [label, BEYOND_LAYER])
			if offset.length() > 6.0:
				check(false, "control: %s the stencil under its door: %.1f m off" % [label, offset.length()])
		# Nothing of the room on the way's layer: the lamps beyond light no room.
		var lit: Array[String] = []
		for node in arena.find_children("*", "GeometryInstance3D", true, false):
			var geometry := node as GeometryInstance3D
			var up := geometry.get_parent()
			var beyond_part := false
			while up != null and up != arena and not beyond_part:
				beyond_part = String(up.name).begins_with("Way_") or String(up.name).begins_with("Beyond")
				up = up.get_parent()
			if not beyond_part and geometry.is_visible_in_tree() and geometry.get_layer_mask_value(BEYOND_LAYER):
				lit.append(String(geometry.name))
		check(lit.is_empty(), "§8б.19 (47.4) %s: nothing of the room on the way's layer %d (lit from beyond): %s" % [room_label(), BEYOND_LAYER, lit.slice(0, 6)])
	await _walk(47401, {}, 6, look)
	check(stencils[0] >= 5, "control: stencils looked at: %d" % stencils[0])
	check(beyond[0] >= 3, "control: doorways through the wall looked at: %d" % beyond[0])
	await finish()
	return true


## 2: `fork/spread` 1 - the tier's forks (its rooms' «fork_after») take turns: of the forks in
## rooms that take part (RoomTemplates.DOOR_SPREAD.takes_part, a side place), the spread ones
## and the together ones alternate by the fork's ordinal; spread, its side doors never on the
## wall of the way in nor the south one, door 0 on the far wall. `fork/spread` 0: no door of a
## fork off the far wall.
func test_the_fork_doors_take_turns_on_the_walls() -> bool:
	for spread_on: bool in [true, false]:
		var forks: Array[Array] = []
		var look := func(_room: int, spawn: Vector3) -> void:
			var run: RunState = director.get(&"run")
			var rooms: Array = run.tier.rooms
			if run.room < 1 or run.room > rooms.size() or not bool(rooms[run.room - 1].get("fork_after", false)):
				return
			var ordinal := 0
			for index in run.room - 1:
				if bool(rooms[index].get("fork_after", false)):
					ordinal += 1
			var open: Array[Door] = []
			for door in arena.get_doors():
				if door.is_open() and not door.is_locked():
					open.append(door)
			var walls: Array[String] = []
			for door in open:
				walls.append(_wall_of(door))
			var entry := _entry_wall(spawn)
			# The far wall: door 0's (the layout's first door; spread, it stays there).
			var normal := arena.layout.inward_normal(arena.layout.doors[0]) if not arena.layout.doors.is_empty() else Vector2(0.0, 1.0)
			var far := "north" if normal.y > 0.7 else ("south" if normal.y < -0.7 else ("west" if normal.x > 0.0 else "east"))
			var takes_part := bool(RoomTemplates.DOOR_SPREAD.takes_part(arena.layout)) and arena.layout.side_doors.size() > 0
			var distinct := {}
			for w in walls:
				distinct[w] = true
			var spread := distinct.size() > 1
			forks.append([ordinal, takes_part, spread, room_label(), walls, entry, "%d/%d" % [run.run_seed, run.level]])
			for i in open.size():
				if walls[i] != far:
					check(walls[i] != "south", "§8б.19 (47.4) %s: a side door never on the south wall: %s" % [room_label(), walls])
				if walls[i] != far:
					check(walls[i] != entry, "§8б.19 (47.4) %s: a side door never on the wall of the way in (%s): %s" % [room_label(), entry, walls])
			if spread:
				check(walls.has(far), "§8б.19 (47.4) %s: spread, door 0 stays on the far wall (%s): %s" % [room_label(), far, walls])
		# Short walks (the full check's chunk, batch 47): off - one seed till two forks; on - seeds
		# till two forks taking part and one of them spread (a seed's tier may hold but one taking
		# part, its turn together: 47411's).
		var enough := func() -> bool:
			if not spread_on:
				return forks.size() >= 2
			var taking := forks.filter(func(f: Array) -> bool: return bool(f[1]))
			return taking.size() >= 2 and taking.any(func(f: Array) -> bool: return bool(f[2]))
		for run_seed: int in ([47412, 47413, 47414, 47411] if spread_on else [47411]):
			await _walk(run_seed, {&"fork/spread": 1.0 if spread_on else 0.0}, 14, look, enough)
			await finish()
			if bool(enough.call()):
				break
		check(forks.size() >= 2, "control: forks seen with fork/spread %d: %d" % [1 if spread_on else 0, forks.size()])
		if spread_on:
			check(forks.filter(func(f: Array) -> bool: return bool(f[1])).size() >= 2, "control: forks taking part seen: %s" % [forks])
		if not spread_on:
			var off := forks.filter(func(f: Array) -> bool: return bool(f[2]))
			check(off.is_empty(), "§8б.19 (47.4) fork/spread 0: every fork on the far wall: %s" % [off])
			continue
		# Of the forks taking part, a tier's spread ones on one parity of the ordinal (the run's
		# seed and the tier pick which): they take turns.
		var parities := {}
		for fork: Array in forks:
			if bool(fork[1]):
				var tier: String = fork[6]
				if not parities.has(tier):
					parities[tier] = {}
				(parities[tier] as Dictionary)[(int(fork[0]) + (1 if bool(fork[2]) else 0)) % 2] = true
		var mixed: Array = parities.keys().filter(func(k: String) -> bool: return (parities[k] as Dictionary).size() > 1)
		check(mixed.is_empty(), "§8б.19 (47.4) fork/spread 1: a tier's forks taking part take turns, spread and together, by their ordinal - broken in %s: %s" % [mixed, forks])
		check(forks.any(func(f: Array) -> bool: return bool(f[2])), "§8б.19 (47.4) fork/spread 1: some fork spread over the walls: %s" % [forks])
	return true
