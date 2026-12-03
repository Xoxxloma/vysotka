## Acceptance, rules 8d.10-14 and 22 (task 13, D-048; R-62, R-64, R-67, R-68, R-69;
## game-developer's neon): the eight neon assemblies, each variant built as the game
## builds it (NeonKits.build). Their places in the rooms (3-5 sources, where each may
## hang, R-64, the signs' words) are test_qa_neon13's room tests, once the generator
## dresses the rooms with them.
## 10: eight assemblies, 2 variants each, no two alike; the colours of the table -
##     amber, the old house's (agit, house sign) cold white, the hazard red; teal
##     nowhere, violet only on psychosis.
## 13: each lights the wall and the floor with a spot of its colour (its light reaches
##     the floor from where it hangs); the hazard's beacon glows by itself, no light.
## 22 (R-67): its sources - neon_upravdom 2 (the monitor and the cables), the hazard
##     none (over the count), each other 1.
## The code (game-developer): NeonKits (KITS, build(id, variant, seed, text)); meta
## neon_id, variant, sources; the light "KitLight". Reached by load(): no class of it
## in HEAD till his commit. Till the code holds his line, PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "static func dress(layout: RoomLayout, look: Node3D, seed: int) -> Array[Dictionary]:"
const NEON := "res://art/neon_kits.gd"
## Rules 8d.10: the eight, and their colour.
const TABLE := {
	&"neon_upravdom": &"amber", &"neon_agit": &"cold", &"neon_house_sign": &"cold",
	&"neon_upravdom_sign": &"amber", &"neon_notice": &"amber", &"neon_cables": &"amber",
	&"neon_hazard": &"red", &"neon_vent": &"amber",
}
## R-67: the sources of each.
const SOURCES := {
	&"neon_upravdom": 2, &"neon_agit": 1, &"neon_house_sign": 1, &"neon_upravdom_sign": 1,
	&"neon_notice": 1, &"neon_cables": 1, &"neon_hazard": 0, &"neon_vent": 1,
}


static func _is_amber(c: Color) -> bool:
	return c.s >= 0.4 and c.h >= 0.03 and c.h <= 0.15


static func _is_cold_white(c: Color) -> bool:
	return c.s < 0.3 and c.v >= 0.7


func _neon() -> GDScript:
	return load(NEON) as GDScript


func _build(id: StringName, variant: int, holder: Node3D) -> Node3D:
	var kit: Node3D = _neon().call(&"build", id, variant, 13400 + variant)
	holder.add_child(kit)
	return kit


## 10, 22: the eight of the table, two variants each, their sources by R-67.
func test_the_eight_assemblies_their_variants_and_sources() -> bool:
	if not awaits_text(MARK, "rules 8d.10: the neon assemblies"):
		return true
	await start_main(13401)
	var kits: Array = (_neon().get_script_constant_map().get("KITS", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
	var wanted: Array = TABLE.keys()
	kits.sort()
	wanted.sort()
	check_eq(kits, wanted, "§8d.10 the eight neon assemblies of the table")
	var holder := Node3D.new()
	main.add_child(holder)
	for id: StringName in TABLE:
		var looks: Array[String] = []
		for variant in 2:
			var kit := _build(id, variant, holder)
			await physics_frames(1)
			check_eq(StringName(kit.get_meta(&"neon_id", &"")), id, "control: %s is built" % id)
			check_eq(int(kit.get_meta(&"variant", -1)), variant, "control: %s variant %d" % [id, variant])
			check_eq(int(kit.get_meta(&"sources", -1)), int(SOURCES[id]), "§8d.22 (R-67) %s: its sources" % id)
			var drawn: Array[String] = []
			for m: Node in kit.find_children("*", "MeshInstance3D", true, false):
				var at := kit.global_transform.affine_inverse() * (m as Node3D).global_position
				drawn.append("%s@%d,%d,%d" % [m.name, roundi(at.x * 10.0), roundi(at.y * 10.0), roundi(at.z * 10.0)])
			drawn.sort()
			var look := ",".join(drawn)
			check(not looks.has(look), "§8d.10 %s variant %d: unlike the other" % [id, variant])
			looks.append(look)
			kit.queue_free()
	await finish()
	return true


## The colours a node shows: materials' albedo and emission, a shader's colour
## parameters (not its glitch's), a label's modulate, its lights'.
static func _colours_of(node: Node) -> Array[Color]:
	var out: Array[Color] = []
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "", true, false))
	for n: Node in nodes:
		if n is Label3D:
			out.append((n as Label3D).modulate)
		if n is Light3D:
			out.append((n as Light3D).light_color)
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
					if String(uniform["name"]).contains("glitch") or String(uniform["name"]).contains("violet"):
						continue
					var value: Variant = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
					if value is Color:
						out.append(value)
	return out


## 10, 13: the colours by the table, no teal, no violet without psychosis; the light
## of each (but the hazard) its colour, reaching the floor from where it hangs; the
## hazard's beacon red and no light; its stripes yellow and black.
func test_their_colours_and_their_light_on_the_floor() -> bool:
	if not awaits_text(MARK, "rules 8d.10, 13: the neon's colours and light"):
		return true
	await start_main(13402)
	var holder := Node3D.new()
	main.add_child(holder)
	for id: StringName in TABLE:
		for variant in 2:
			var kit := _build(id, variant, holder)
			await physics_frames(1)
			var label := "%s variant %d" % [id, variant]
			var signals := {}
			var bright: Array[Color] = []
			for c in _colours_of(kit):
				var sig: StringName = COLORS.signal_of(c)
				if sig != &"":
					signals[sig] = true
				if c.v >= 0.5:
					bright.append(c)
			check(not signals.has(COLORS.TEAL), "§8d.10 %s: no teal" % label)
			check(not signals.has(COLORS.VIOLET), "§8d.10 %s: no violet without psychosis" % label)
			var lights := kit.find_children("*", "Light3D", true, false)
			match TABLE[id]:
				&"red":
					check(signals.has(COLORS.RED), "§8d.10 %s: the beacon red" % label)
					check(lights.is_empty(), "§8d.13 %s: the beacon glows by itself, no spot on the floor: %s" % [label, lights.map(func(l: Node) -> String: return String(l.name))])
				&"cold":
					check(not signals.has(COLORS.RED) and bright.any(_is_cold_white) and not bright.any(_is_amber), "§8d.11 %s: cold white: %s" % [label, bright.slice(0, 4)])
				&"amber":
					check(not signals.has(COLORS.RED) and bright.any(_is_amber), "§8d.10 %s: amber: %s" % [label, bright.slice(0, 4)])
			if TABLE[id] != &"red":
				check(not lights.is_empty(), "§8d.13 %s: a light of its own" % label)
				for light: Light3D in lights:
					# How high it hangs over the kit's foot (the kit stands on the floor).
					var height := (kit.global_transform.affine_inverse() * light.global_position).y
					var reach := (light as OmniLight3D).omni_range if light is OmniLight3D else ((light as SpotLight3D).spot_range if light is SpotLight3D else 0.0)
					check(reach > height + 0.3, "§8d.13 %s: its light reaches the floor - %.1f m from %.1f m" % [label, reach, height])
					var colour := light.light_color
					var wanted_ok := _is_cold_white(colour) if TABLE[id] == &"cold" else _is_amber(colour)
					check(wanted_ok, "§8d.13 %s: a spot of its colour (%s): %s" % [label, TABLE[id], colour])
			kit.queue_free()
	await finish()
	return true
