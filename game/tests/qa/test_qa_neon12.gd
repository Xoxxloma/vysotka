## Acceptance, rules 8g.18-19 (task 12, the author: «главное — неон на стенах»; R-58,
## R-59; game-developer2's neon): every fighting room of the flats and corridors, plain
## and mirrored, built as the game builds it.
## 18: 3-5 glowing things on the walls - the Housekeeper's screens (terminal, notice),
##     neon signs («КУХНЯ», «ПРАЧЕЧНАЯ», «ЭТАЖ 3», «ВЫХОДА НЕТ»), the old power's
##     holographic poster, cables with LED strips, a neon tube (R-62, 96dc54f: the red
##     beacons over the count, one by each hazard, no light on the floor). The vents
##     (R-58, R-62): no screens of the flats, no signs, no posters; 2-3 of the cables,
##     the indicators (the fans' board) and the eye; the beacons over the count.
## 19: amber the tech's neon, cold white only the poster, teal nowhere, red only the
##     beacons by the hazards; each sign, poster and screen lights the wall round it,
##     the floor not; the beacons put no red on the floor; «ВЫХОДА НЕТ» not over a door;
##     on psychosis 40+ some of the screens and holograms ripple violet, below 40 none;
##     glow in the environment.
##
## The code (game-developer2): NeonLook (sign, poster, beacon, beacons; AMBER, COLD),
## NeonGlow (glitches(), is_glitched(), advance(delta, level)), nodes NeonSign*,
## NeonPoster*, Beacon*, the light WallLight; decor "sign" {text, at, yaw}, "poster".
##
## Task 13b (§8е, D-049; R-76, 5722f1c): the author turned the old neon down - the
## signs, the posters, the notice screens and the Housekeeper's CRT corner go; in the
## rooms the LED boards, the eye, the cables with LEDs and the new light (test_qa_board13).
## The tests of §8г on the signs, posters and screens say so (PENDING); the beacons by
## the hazards, the cables and the glow stay here.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")


const FLATS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t"]
const VENTS: Array[StringName] = [&"vent_ducts", &"vent_box", &"tech_floor"]
## The glowing kits of a wall: the Housekeeper's screens, a neon tube, the cables.
const SCREENS: Array[String] = ["upravdom_terminal", "wall_notice"]
const WALL_GLOW: Array[String] = ["upravdom_terminal", "wall_notice", "wall_neon", "wall_cables"]


static func _layouts(ids: Array) -> Array:
	var out: Array = []
	for id: StringName in ids:
		for mirrored: bool in [false, true]:
			out.append([id, mirrored, RoomTemplates.make(id, mirrored)])
	return out


static func _label(row: Array) -> String:
	return "%s%s" % [row[0], " mirrored" if row[1] else ""]


static func _wall_sources(layout: RoomLayout) -> int:
	var count := 0
	for item: Dictionary in layout.decor:
		var kind := String(item.get("kind", ""))
		if kind == "sign" or kind == "poster" or (kind == "kit" and WALL_GLOW.has(String(item.get("kit", "")))):
			count += 1
	return count


## The colours a node shows: its materials' albedo and emission, a shader's colour
## parameters, a label's modulate.
static func _colors_of(node: Node) -> Array[Color]:
	var out: Array[Color] = []
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "", true, false))
	for n: Node in nodes:
		if n is Label3D:
			out.append((n as Label3D).modulate)
		if not n is GeometryInstance3D:
			continue
		var materials: Array[Material] = []
		if (n as GeometryInstance3D).material_override != null:
			materials.append((n as GeometryInstance3D).material_override)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			for i in (n as MeshInstance3D).mesh.get_surface_count():
				var m := (n as MeshInstance3D).get_active_material(i)
				if m != null:
					materials.append(m)
		for material in materials:
			if material is StandardMaterial3D:
				out.append((material as StandardMaterial3D).albedo_color)
				if (material as StandardMaterial3D).emission_enabled:
					out.append((material as StandardMaterial3D).emission)
			elif material is ShaderMaterial and (material as ShaderMaterial).shader != null:
				for uniform: Dictionary in (material as ShaderMaterial).shader.get_shader_uniform_list():
					# The colour of its glitch shows only while it glitches (psychosis 40+).
					if String(uniform["name"]).contains("glitch"):
						continue
					var value: Variant = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
					if value is Color:
						out.append(value)
	return out


static func _is_amber(c: Color) -> bool:
	return c.s >= 0.4 and c.h >= 0.03 and c.h <= 0.15


static func _is_cold_white(c: Color) -> bool:
	return c.s < 0.3 and c.v >= 0.7


## The neon of the built room: {"signs", "posters", "beacons", "screens"} -> nodes.
func _neon() -> Dictionary:
	var out := {"signs": [], "posters": [], "beacons": [], "screens": [], "cables": []}
	for node in arena.find_children("*", "", true, false):
		if node.is_queued_for_deletion():
			continue
		var name := String(node.name)
		if name.begins_with("NeonSign"):
			out["signs"].append(node)
		elif name.begins_with("NeonPoster"):
			out["posters"].append(node)
		elif name.begins_with("Beacon"):
			out["beacons"].append(node)
		elif name.begins_with("Kit") and node.get_parent() != null and not String(node.get_parent().name).begins_with("Kit") and SCREENS.any(func(k: String) -> bool: return name.to_lower().contains(k)):
			# A wall's kit: Kit<n>_<name> under the room's look.
			out["screens"].append(node)
		elif name.begins_with("Kit") and node.get_parent() != null and not String(node.get_parent().name).begins_with("Kit") and name.to_lower().contains("wall_cables"):
			out["cables"].append(node)
	return out




## 19: the colours - beacons red, the cables' LEDs amber; teal and violet nowhere (no
## psychosis). (The signs amber, the posters cold white, the screens: gone by R-76.)
func test_the_colours_of_the_neon() -> bool:
	await start_main(12302)
	await stage()
	var seen := {"signs": 0, "posters": 0, "beacons": 0, "screens": 0, "cables": 0}
	for row: Array in _layouts(FLATS):
		arena.build(row[2])
		await physics_frames(2)
		var neon := _neon()
		for key: String in neon:
			for node: Node in neon[key]:
				seen[key] += 1
				var signals: Dictionary = {}
				var bright: Array[Color] = []
				for c in _colors_of(node):
					var sig: StringName = COLORS.signal_of(c)
					if sig != &"":
						signals[sig] = true
					if c.v >= 0.5:
						bright.append(c)
				check(not signals.has(COLORS.TEAL), "§8g.19 %s: no teal on %s" % [_label(row), node.name])
				check(not signals.has(COLORS.VIOLET), "§8g.19 %s: no violet on %s without psychosis" % [_label(row), node.name])
				match key:
					"beacons":
						check(signals.has(COLORS.RED), "§8g.18 %s: the beacon %s red" % [_label(row), node.name])
					"signs":
						check(not signals.has(COLORS.RED) and bright.any(_is_amber), "§8g.19 %s: the sign %s amber: %s" % [_label(row), node.name, bright.slice(0, 4)])
					"posters":
						check(not signals.has(COLORS.RED) and bright.any(_is_cold_white) and not bright.any(_is_amber), "§8g.19 %s: the poster %s cold white: %s" % [_label(row), node.name, bright.slice(0, 4)])
					"screens":
						check(not signals.has(COLORS.RED), "§8g.19 %s: the screen %s not red" % [_label(row), node.name])
					"cables":
						check(not signals.has(COLORS.RED) and bright.any(_is_amber), "§8g.19 %s: the cables' LEDs %s amber: %s" % [_label(row), node.name, bright.slice(0, 4)])
	# R-76: the signs, posters and screens are gone; the cables may be the vents' only (R-58).
	check(int(seen["beacons"]) > 0, "control: beacons seen: %d" % seen["beacons"])
	for key: String in ["signs", "posters", "screens"]:
		check_eq(int(seen[key]), 0, "§8е.6б (R-76) the old %s are gone from the flats' rooms" % key)
	await finish()
	return true


## 19: the cables' light keeps off the floor (no teal); each hazard has a red beacon,
## and no beacon puts light on the floor (§8е.6: a red pool stays forbidden). The vents
## too (R-62: the beacons as in the flats; their cables lowered onto the ducts' cut
## edges, 8e2ba8b). (The signs, posters and screens lighting the wall: gone by R-76;
## the boards light the floor, §8е.5 - test_qa_board13.)
func test_the_walls_lit_the_floor_not_a_beacon_by_each_hazard() -> bool:
	await start_main(12303)
	await stage()
	for row: Array in _layouts(FLATS + VENTS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(2)
		var neon := _neon()
		for key: String in ["cables"]:
			for node: Node3D in neon[key]:
				var lights := node.find_children("*", "Light3D", true, false)
				# Art bible 2.7 (line 155): the world's amber lives on the walls, never on the floor.
				for light: Light3D in lights:
					var height := light.global_position.y
					var reach := (light as OmniLight3D).omni_range if light is OmniLight3D else ((light as SpotLight3D).spot_range if light is SpotLight3D else 0.0)
					check(reach < height, "§8g.19 %s: %s's light stays off the floor: reach %.1f at %.1f m" % [_label(row), node.name, reach, height])
					check(COLORS.signal_of(light.light_color) != COLORS.TEAL, "§8g.19 %s: %s's light not teal" % [_label(row), node.name])
		for beacon: Node3D in neon["beacons"]:
			check(beacon.find_children("*", "Light3D", true, false).is_empty(), "§8g.19 %s: the beacon %s puts no red on the floor" % [_label(row), beacon.name])
		var hazards: Array[Vector2] = []
		for key: String in ["panels", "pipes", "gas"]:
			var points: Variant = layout.get(key)
			if points is PackedVector2Array or points is Array:
				for p: Vector2 in points:
					hazards.append(p)
		for rect: Rect2 in layout.hatches:
			hazards.append(rect.get_center())
		for at in hazards:
			var lit := (neon["beacons"] as Array).any(func(b: Node3D) -> bool:
				var local := arena.to_local(b.global_position)
				return Vector2(local.x, local.z).distance_to(at) <= 2.0)
			check(lit, "§8g.18 %s: a red beacon by the hazard at %s" % [_label(row), at])
	await finish()
	return true




## True while the glitch's overlay lies over a mesh of the node: a shader's colour
## parameter or a material's albedo or emission the glitch's (task 57: its static's
## white, Palette.GLITCH; was the violet signal).
static func _rippling(node: Node) -> bool:
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: Node in meshes:
		var overlay := (mesh as MeshInstance3D).material_overlay
		var colors: Array[Color] = []
		if overlay is StandardMaterial3D:
			colors.append((overlay as StandardMaterial3D).albedo_color)
			colors.append((overlay as StandardMaterial3D).emission)
		elif overlay is ShaderMaterial and (overlay as ShaderMaterial).shader != null:
			for uniform: Dictionary in (overlay as ShaderMaterial).shader.get_shader_uniform_list():
				var value: Variant = (overlay as ShaderMaterial).get_shader_parameter(uniform["name"])
				if value is Color:
					colors.append(value)
		if colors.any(func(c: Color) -> bool: return Color(c, 1.0).is_equal_approx(Palette.GLITCH)):
			return true
	return false




## The middle of what a node shows: the centre of its meshes' world boxes.
static func _middle_of(node: Node) -> Vector3:
	var box := AABB()
	var first := true
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		var m := mesh as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var world := m.global_transform * m.mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return (node as Node3D).global_position if first else box.get_center()




## 19: glow is on in the environment.
func test_glow_is_on() -> bool:
	await start_main(12306)
	var envs := main.find_children("*", "WorldEnvironment", true, false)
	check(not envs.is_empty(), "control: a world environment")
	for env: WorldEnvironment in envs:
		check(env.environment != null and env.environment.glow_enabled, "§8g.19 glow on in %s" % env.name)
	await finish()
	return true
