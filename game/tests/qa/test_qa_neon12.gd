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
## NeonGlow (glitches(), is_violet(), advance(delta, level)), nodes NeonSign*,
## NeonPoster*, Beacon*, the light WallLight; decor "sign" {text, at, yaw}, "poster".
##
## Task 13 (§8д.10-14, R-67..R-69): the neon of the rooms is hung by assemblies
## (NeonKits.dress in PlaceLook). Once the code holds that line (DRESSED), the tests of
## §8г the new rules replace - the count by the templates' decor, the signs' amber, the
## light kept off the floor, «ВЫХОДА НЕТ» by the decor - say so and leave it to
## test_qa_neon13; the screens are the assemblies' monitor and notice.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const DRESSED := "NeonKits.dress(layout, look, layout.dress_seed)"


## True (and a NOTE) when §8д's assemblies hang the neon: the test of §8г is replaced.
func _replaced(what: String) -> bool:
	if not code_holds(DRESSED):
		return false
	pending("§8г %s - replaced by §8д's neon assemblies (test_qa_neon13)" % what)
	return true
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


## 18: 3-5 glowing things on the walls of each fighting room of the flats; the vents
## with no signs, posters or the flats' screens (the terminal on the tech floor, by its
## pumps, R-59), 2-3 of cables, indicators and the eye.
func test_three_to_five_glowing_things_on_the_walls() -> bool:
	if _replaced("18: the count by the decor"):
		return true
	await start_main(12301)
	for row: Array in _layouts(FLATS):
		var count := _wall_sources(row[2])
		check(count >= 3 and count <= 5, "§8g.18 %s: 3-5 glowing things on its walls: %d" % [_label(row), count])
	for row: Array in _layouts(VENTS):
		var layout: RoomLayout = row[2]
		for item: Dictionary in layout.decor:
			var kind := String(item.get("kind", ""))
			check(kind != "sign" and kind != "poster", "R-58 %s: no sign, no poster: %s" % [_label(row), item])
			if row[0] != &"tech_floor":
				check(not SCREENS.has(String(item.get("kit", ""))), "R-58/R-59 %s: no screen of the flats: %s" % [_label(row), item.get("kit", "")])
		var lights := layout.decor.filter(func(item: Dictionary) -> bool:
			return ["wall_cables", "upravdom_eye", "electrical"].has(String(item.get("kit", ""))))
		check(lights.size() >= 2 and lights.size() <= 3, "R-58/R-62 %s: 2-3 dim sources (cables, indicators, the eye): %d" % [_label(row), lights.size()])
	await finish()
	return true


## 19: the colours - signs amber, posters cold white, beacons red, the screens amber;
## teal and violet nowhere (no psychosis).
func test_the_colours_of_the_neon() -> bool:
	if _replaced("19: the signs amber"):
		return true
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
	for key: String in seen:
		# The cables may be the vents' only (R-58).
		if key != "cables":
			check(int(seen[key]) > 0, "control: %s seen: %d" % [key, seen[key]])
	await finish()
	return true


## 19: each sign, poster and screen lights the wall round it, not the floor (a light by
## it whose reach stays above the floor, no teal); each hazard has a red beacon, and
## no beacon puts light on the floor. The vents too (R-62: the beacons as in the
## flats; their cables lowered onto the ducts' cut edges, 8e2ba8b, keep off the floor).
func test_the_walls_lit_the_floor_not_a_beacon_by_each_hazard() -> bool:
	if _replaced("19: the light off the floor, the beacons"):
		return true
	await start_main(12303)
	await stage()
	for row: Array in _layouts(FLATS + VENTS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(2)
		var neon := _neon()
		for key: String in ["signs", "posters", "screens", "cables"]:
			for node: Node3D in neon[key]:
				var lights := node.find_children("*", "Light3D", true, false)
				if key != "cables":
					check(not lights.is_empty(), "§8g.19 %s: the %s %s lights the wall round it" % [_label(row), key, node.name])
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


## 19: «ВЫХОДА НЕТ» over no door (1.5 m off every door along the wall).
func test_no_way_out_is_over_no_door() -> bool:
	if _replaced("19: «ВЫХОДА НЕТ» by the decor"):
		return true
	await start_main(12304)
	var signs := 0
	for row: Array in _layouts(FLATS):
		var layout: RoomLayout = row[2]
		for item: Dictionary in layout.decor:
			if String(item.get("kind", "")) != "sign":
				continue
			signs += 1
			check(["КУХНЯ", "ПРАЧЕЧНАЯ", "ЭТАЖ 3", "ВЫХОДА НЕТ"].has(String(item.get("text", ""))), "§8g.18 %s: a sign of the rules: %s" % [_label(row), item.get("text", "")])
			if String(item.get("text", "")) == "ВЫХОДА НЕТ":
				for door: Vector2 in layout.doors:
					check((item["at"] as Vector2).distance_to(door) >= 1.5, "§8g.19 %s: «ВЫХОДА НЕТ» not over the door at %s" % [_label(row), door])
	check(signs > 0, "control: signs seen: %d" % signs)
	await finish()
	return true


## 19: on psychosis 40+ some of the signs and posters ripple violet (not all); below
## 40 none. The psychosis of the loop (preset 7) set, the neon left to live 10 s in
## each room of the flats with signs.
func test_psychosis_40_ripples_some_violet() -> bool:
	if _replaced("19: 40+ by the signs and posters (§8д.18 for the holograms; the screens)"):
		return true
	for total: float in [30.0, 45.0, 75.0]:
		var glows := 0
		var violet := 0
		for id: StringName in [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]:
			await start_main(12305, {&"drum/preset": 7.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
			await stage()
			arena.build(RoomTemplates.make(id, false))
			await physics_frames(2)
			drum.call(&"set_psychosis_total", total)
			var neon := _neon()
			var nodes: Array = neon["signs"] + neon["posters"]
			var ever: Dictionary = {}
			for t in 600:
				await physics_frames(1)
				for node: Node in nodes:
					if is_instance_valid(node) and bool(node.call(&"is_violet")):
						ever[node] = true
			glows += nodes.size()
			violet += ever.size()
			await finish()
		check(glows >= 3, "control: signs and posters seen: %d" % glows)
		if total < 40.0:
			check_eq(violet, 0, "§8g.19 psychosis %.0f: nothing ripples violet" % total)
		else:
			check(violet > 0 and violet < glows, "§8g.19 psychosis %.0f: some ripple violet, not all: %d of %d" % [total, violet, glows])
	return true


## True while a violet overlay lies over a mesh of the node: a shader's colour
## parameter or a material's albedo or emission of the violet signal.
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
		if colors.any(func(c: Color) -> bool: return COLORS.signal_of(c) == COLORS.VIOLET):
			return true
	return false


## Art bible §2: «во время сбоя у героя мониторы комнаты на мгновение идут фиолетовой
## рябью» - every screen of the Housekeeper in the room (terminal, notice) at a glitch
## fired through F; none before it; each its own look again within 1 s.
func test_the_heros_glitch_ripples_the_rooms_screens_for_a_moment() -> bool:
	if _replaced("art bible §2: the screens are the assemblies' now"):
		return true
	for id: StringName in [&"kitchen_v2", &"corridor_l", &"gallery_v2"]:
		await start_main(12307, {&"drum/mode": 1.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
		no_hit_stop()
		await stage()
		arena.build(RoomTemplates.make(id, false))
		await physics_frames(2)
		var screens: Array = _neon()["screens"]
		check(not screens.is_empty(), "control: %s has screens of the Housekeeper" % id)
		for node: Node in screens:
			check(not _rippling(node), "art bible §2, %s: %s not violet before the glitch" % [id, node.name])
		# The drum fires in a fight only: a creep in the room.
		var open: Vector2 = arena.nav.nearest_open(Vector2.ZERO)
		place_player(Vector3(open.x, 0.0, open.y))
		aim(Vector3.RIGHT)
		spawn(&"creep", Vector3(open.x + 4.0, 0.0, open.y))
		await physics_frames(2)
		# A shot that is no glitch (the stimulator at full health): the screens stay.
		drum.drum.hammer = 4
		await tap(&"drum_fire")
		await physics_frames(2)
		check(not fired.is_empty() and fired[fired.size() - 1].get("outcome", &"") != Drum.OUT_GLITCH, "control: %s: a module shot" % id)
		for node: Node in screens:
			check(not _rippling(node), "art bible §2, %s: %s not violet at a shot that is no glitch" % [id, node.name])
		drum.advance(drum.cooldown_left() + 0.001)
		drum.drum.load_glitch()
		drum.drum.hammer = Drum.BLACK
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await physics_frames(2)
		check(not drum.drum.glitch_loaded, "control: %s: the glitch fired" % id)
		for node: Node in screens:
			check(_rippling(node), "art bible §2, %s: at the hero's glitch %s ripples violet" % [id, node.name])
		await game_seconds(1.0)
		for node: Node in screens:
			check(is_instance_valid(node) and not _rippling(node), "art bible §2, %s: %s its own look again within 1 s (a moment)" % [id, node.name])
		await finish()
	return true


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


## 19 (R-64, a2a6370): each sign and poster is seen from the game camera - its face to
## it, the ray from the camera to its middle meets no block or prop - in every fighting
## room of the flats and corridors, plain and mirrored. The camera as it stands with the
## hero on the room's open middle. A face (+Z of NeonSign*, NeonPoster*) seen at less
## than 6° (cos 0.1) is edge-on, not seen.
func test_each_sign_and_poster_seen_from_the_camera() -> bool:
	if _replaced("19 (R-64): by the assemblies, the tallest before a mount (§8д.27)"):
		return true
	var seen := 0
	for row: Array in _layouts(FLATS):
		await start_main(12308, {&"creep/damage": 0.0, &"player/max_hp": 100000.0})
		no_hit_stop()
		await stage()
		arena.build(row[2])
		await physics_frames(2)
		var open: Vector2 = arena.nav.nearest_open(Vector2.ZERO)
		place_player(Vector3(open.x, 0.0, open.y))
		await game_seconds(1.5)
		var camera := tree.root.get_camera_3d()
		check(camera != null, "control: the game camera")
		if camera == null:
			await finish()
			continue
		var eye := camera.global_position
		var space := player.get_world_3d().direct_space_state
		var neon := _neon()
		for node: Node in neon["signs"] + neon["posters"]:
			var middle := _middle_of(node)
			var face := (node as Node3D).global_basis.z.normalized()
			var to_eye := (eye - middle).normalized()
			check(face.dot(to_eye) > 0.1, "§8g.19 (R-64) %s: %s at %s turned to the camera: cos %.2f" % [_label(row), node.name, middle, face.dot(to_eye)])
			var query := PhysicsRayQueryParameters3D.create(middle + face * 0.1, eye, Layers.WORLD)
			query.collide_with_areas = false
			# A sign sunk in a wall or a block is hidden too.
			query.hit_from_inside = true
			var hit := space.intersect_ray(query)
			check(hit.is_empty(), "§8g.19 (R-64) %s: %s at %s - the camera's ray meets %s at %s" % [_label(row), node.name, middle, (hit.get("collider") as Node).name if not hit.is_empty() and hit.get("collider") is Node else "", hit.get("position", Vector3.ZERO)])
			seen += 1
		await finish()
	check(seen >= 12, "control: signs and posters looked at: %d" % seen)
	return true


## 19: glow is on in the environment.
func test_glow_is_on() -> bool:
	await start_main(12306)
	var envs := main.find_children("*", "WorldEnvironment", true, false)
	check(not envs.is_empty(), "control: a world environment")
	for env: WorldEnvironment in envs:
		check(env.environment != null and env.environment.glow_enabled, "§8g.19 glow on in %s" % env.name)
	await finish()
	return true
