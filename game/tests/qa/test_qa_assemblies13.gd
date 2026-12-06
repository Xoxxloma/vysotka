## Acceptance, rules 8d.1-6, 9 and 22-27 (task 13, D-048; e3fce60; R-67 bd58139, R-68
## df765a8; game-developer2's assemblies): the catalogue of the props' assemblies, every
## variant built as the game builds it (Kit.make) by three seeds, its props at their
## default scale.
## 1 (R-67): small 1-3 things (by R-61: 0.6 m at the biggest, litter not; the pieces of
##    one thing one), its footprint 2.5 m long at most; medium 4 things or more, large 5
##    or more with a light and litter; medium and large an island's size by R-60 (in the
##    middle the short side 2.5-5 m, by a wall 2-5 m deep, the long side to 6.5 m), the
##    large 4 x 5.6 m at most (R-68, 23); the vents' own not held to the 4 things (24);
##    2-3 variants each, no two alike; the things, whatever the variant and the seed,
##    inside the footprint by 0.05 m (the generator counts the passages by it; 27).
## 2: each with its theme, size, footprint, «к стене», «укрытие».
## 4: no hazard in an assembly - no switchboard, pipe, barrel, gas cylinder.
## 5 (R-68, 23-24): the rooms' themes in the place's passport.
## 6: the 27 of the table, the scenes (С) 6 at least; (R-68, 26) each scene with a key
##    thing of 0.6 m and a spot of a decal or a light, `flat_bundles` with a rolled
##    carpet of 1 m.
## 9: no teal or blue on them - the hero's colour (the charging station's and the
##    drone's lights recoloured amber); (R-68, 27) no red either - the enemies' and the
##    hazards' (the cabinets must not read as the switchboard to throw into).
## The code (game-developer2): Assemblies (NAMES, info(), footprint()), Kit.make(name,
## seed, scale, variant), Kit.lamps, KitItem (part, light_energy), PropScale.of_kit,
## PlaceRooms.PASSPORTS[id]["themes"]. Until the code holds `class_name Assemblies`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
## game-developer2's line (299d284).
const MARK := "class_name Assemblies"
## ДЕФЕКТ Q-31 (1522f05; game-developer2), closed in 8f9c544: flat_bundles, small, drew
## 4 things of 0.6 m (R-67: 1-3) - the big bundle 0.603 (turned 15°, its size 0.524).
## The rooms' themes (f155560).
const THEMES_MARK := "const STAIRS_ALSO: Array[String] = [\"flat_barricade\", \"flat_kids\", \"flat_coats\"]"
const CATALOG := "res://rooms/kits/assemblies.gd"
const KIT := "res://rooms/kits/kit.gd"
const PROP_SCALE := "res://rooms/prop_scale.gd"

## Rules 8d.6: name -> [theme, size, «к стене», «укрытие», «С»].
const TABLE := {
	"kitchen_pots": [&"kitchen", &"small", true, false, false],
	"kitchen_sink": [&"kitchen", &"small", true, false, false],
	"kitchen_stove_row": [&"kitchen", &"medium", true, false, false],
	"kitchen_dinner": [&"kitchen", &"medium", false, false, true],
	"kitchen_commons": [&"kitchen", &"large", false, true, false],
	"flat_bundles": [&"flats", &"small", false, false, true],
	"flat_coats": [&"flats", &"small", true, false, false],
	"flat_barricade": [&"flats", &"medium", true, true, true],
	"flat_kids": [&"flats", &"medium", true, false, true],
	"flat_shelter": [&"flats", &"large", false, true, true],
	"hall_chute": [&"hall", &"small", true, false, true],
	"hall_mail": [&"hall", &"small", true, false, false],
	"hall_bench": [&"hall", &"medium", true, false, true],
	"hall_repair": [&"hall", &"medium", false, false, false],
	"hall_landing": [&"hall", &"large", false, true, false],
	"vent_fan": [&"vent", &"small", true, false, false],
	"vent_damper": [&"vent", &"small", true, false, false],
	"vent_open_duct": [&"vent", &"medium", true, false, false],
	"vent_lair": [&"vent", &"medium", true, false, true],
	"vent_guides_camp": [&"vent", &"large", false, true, true],
	"tech_valves": [&"tech", &"small", true, false, false],
	"tech_cabinets": [&"tech", &"medium", true, true, false],
	"tech_generator": [&"tech", &"medium", false, false, false],
	"tech_pump_room": [&"tech", &"large", true, true, false],
	"junk_crates": [&"common", &"small", false, false, false],
	"junk_tyres": [&"common", &"small", false, false, false],
	"junk_wrecks": [&"common", &"medium", false, true, false],
}
## Rules 8d.6: only in the vents' chamber.
const ONLY_IN := {"vent_guides_camp": [&"vent_box"]}
## R-68, 25: their story is on the wall - only on the places by the north wall.
const WALL_IN_FRAME: Array[String] = ["hall_chute", "hall_mail", "vent_fan", "vent_damper", "tech_valves", "flat_barricade", "tech_pump_room"]
## Rules 8d.5: the rooms' own themes (PlaceRooms.PASSPORTS[id]["themes"]).
const ROOM_THEMES := {
	&"kitchen_v2": [&"kitchen", &"flats", &"common"],
	&"corridor_kitchen": [&"kitchen", &"hall", &"common"],
	&"pillar_hall_v2": [&"flats", &"common"],
	&"gallery_v2": [&"hall", &"common"],
	&"corridor_t": [&"hall", &"common"],
	&"corridor_l": [&"hall", &"common"],
	&"vent_ducts": [&"vent"],
	&"vent_box": [&"vent"],
	&"tech_floor": [&"tech", &"common"],
}
## What a room takes of other themes, by name ("also"): the stairs' rooms the flats'
## three by a wall (R-68, 23), the ducts of the common junk_crates, the vents' chamber
## junk_crates and junk_wrecks (§8d.5, R-68 24).
const ALSO := {
	&"gallery_v2": ["flat_barricade", "flat_coats", "flat_kids"],
	&"corridor_t": ["flat_barricade", "flat_coats", "flat_kids"],
	&"corridor_l": ["flat_barricade", "flat_coats", "flat_kids"],
	&"vent_ducts": ["junk_crates"],
	&"vent_box": ["junk_crates", "junk_wrecks"],
}
## R-68, 26: a scene's key thing; `flat_bundles` - a rolled carpet of 1 m.
const KEY_THING := {"flat_bundles": 1.0}
const SEEDS := [13100, 13171, 13242]
## Rules 8d.4: the hazards are the hazards' rule's, never an assembly's.
const HAZARDS: Array[String] = ["electrical_panel", "pipe_cluster", "barrel", "gas_cylinder"]
## R-61: a thing is this big at its biggest; smaller is litter.
const THING_SIZE := 0.6
const SMALL_LONG := 2.5
const SLACK := 0.05

var _textures: Dictionary = {}


func _catalog() -> GDScript:
	return load(CATALOG) as GDScript


func _names() -> Array:
	return _catalog().get_script_constant_map().get("NAMES", [])


func _info(name: String) -> Dictionary:
	return _catalog().call(&"info", name)


func _footprint(name: String) -> Rect2:
	return _catalog().call(&"footprint", name)


## Variant `variant` of `name` as the game builds it by `seed`, under `holder` at its
## origin.
func _build(name: String, variant: int, holder: Node3D, seed: int = 13100) -> Kit:
	var scale: float = (load(PROP_SCALE) as GDScript).call(&"of_kit", name)
	var kit: Kit = (load(KIT) as GDScript).call(&"make", name, seed + variant, scale, variant)
	if kit != null:
		holder.add_child(kit)
	return kit


## A box of what `node` draws, in `holder`'s space.
static func _box_in(node: Node, holder: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	var to_holder := holder.global_transform.affine_inverse()
	for m: Node in meshes:
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := to_holder * mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box


## The kit's things (R-61) and its litter: [things, litter] of KitItem.
static func _parts(kit: Kit, holder: Node3D) -> Array:
	var things: Array[KitItem] = []
	var litter: Array[KitItem] = []
	for node in kit.find_children("*", "", true, false):
		var item := node as KitItem
		if item == null or not item.is_visible_in_tree():
			continue
		if bool(item.get(&"part")):
			continue
		var size := _box_in(item, holder).size
		if maxf(size.y, maxf(size.x, size.z)) >= THING_SIZE:
			things.append(item)
		else:
			litter.append(item)
	return [things, litter]


## 6, 2: the 27 of the table, each with its theme, size, «к стене», «укрытие», «С».
func test_the_catalogue_is_the_rules_table() -> bool:
	if not awaits_text(MARK, "rules 8d.6: the assemblies' catalogue"):
		return true
	await start_main(13101)
	var names := _names()
	var sorted_names: Array = names.duplicate()
	sorted_names.sort()
	var wanted: Array = TABLE.keys()
	wanted.sort()
	check_eq(sorted_names, wanted, "§8d.6 the 27 assemblies of the table")
	var stories := 0
	for name: String in names:
		if not TABLE.has(name):
			continue
		var row: Array = TABLE[name]
		var info := _info(name)
		check_eq(StringName(info.get("theme", &"")), row[0], "§8d.6 %s: its theme" % name)
		check_eq(StringName(info.get("size", &"")), row[1], "§8d.6 %s: its size" % name)
		check_eq(bool(info.get("at_wall", false)), row[2], "§8d.6 %s: «к стене»" % name)
		check_eq(bool(info.get("cover", false)), row[3], "§8d.6 %s: «укрытие»" % name)
		check_eq(bool(info.get("story", false)), row[4], "§8d.6 %s: a scene (С)" % name)
		check_eq(bool(info.get("wall_in_frame", false)), WALL_IN_FRAME.has(name), "§8d.25 (R-68) %s: «стена в кадре»" % name)
		var only: Array = (info.get("only_in", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
		check_eq(only, ONLY_IN.get(name, []), "§8d.6 %s: where only" % name)
		var variants := int(info.get("variants", 0))
		check(variants >= 2 and variants <= 3, "§8d.1 %s: 2-3 variants: %d" % [name, variants])
		if bool(info.get("story", false)):
			stories += 1
	check(stories >= 6, "§8d.6 (the author) 6 scenes at least: %d" % stories)
	await finish()
	return true


## 1, 2, 4: every variant of every assembly - its things and size, its light and
## litter, its things inside its footprint, no hazard; no two variants alike.
func test_each_variant_its_things_its_size_and_no_hazard() -> bool:
	if not awaits_text(MARK, "rules 8d.1: the assemblies' sizes"):
		return true
	await start_main(13102)
	var holder := Node3D.new()
	holder.position = Vector3(0.0, -60.0, 0.0)
	main.add_child(holder)
	var built := 0
	for name: String in _names():
		var info := _info(name)
		var size := StringName(info.get("size", &""))
		var at_wall := bool(info.get("at_wall", false))
		var vents := StringName(info.get("theme", &"")) == &"vent"
		var foot := _footprint(name)
		# Its size by its footprint: one for all its variants (27).
		var long := maxf(foot.size.x, foot.size.y)
		var short := minf(foot.size.x, foot.size.y)
		match size:
			&"small":
				check(long <= SMALL_LONG + 0.01, "§8d.1 (R-67) %s: small, its footprint 2.5 m long at most: %s" % [name, foot.size])
			&"medium", &"large":
				check(long <= 6.5 + 0.01, "§8d.1 (R-60) %s: its long side to 6.5 m: %.2f" % [name, long])
				if at_wall:
					# Its back on the wall at -z: its depth off the wall is its z.
					check(foot.size.y >= 2.0 - 0.01 and foot.size.y <= 5.0 + 0.01, "§8d.1 (R-60) %s by a wall: 2-5 m deep: %.2f" % [name, foot.size.y])
				else:
					check(short >= 2.5 - 0.01 and short <= 5.0 + 0.01, "§8d.1 (R-60) %s: its short side 2.5-5 m: %.2f" % [name, short])
				if size == &"large":
					check(short <= 4.0 + 0.01 and long <= 5.6 + 0.01, "§8d.23 (R-68) %s: large, 4 x 5.6 m at most: %s" % [name, foot.size])
		var looks: Array[String] = []
		for variant in int(info.get("variants", 0)):
			for seed: int in SEEDS:
				var label := "%s variant %d seed %d" % [name, variant, seed]
				var kit := _build(name, variant, holder, seed)
				check(kit != null, "§8d.1 %s is built" % label)
				if kit == null:
					continue
				built += 1
				await physics_frames(1)
				var parts := _parts(kit, holder)
				var things: Array = parts[0]
				var litter: Array = parts[1]
				# 4: no hazard, whatever the variant draws.
				for node in kit.find_children("*", "", true, false):
					var item := node as KitItem
					if item == null:
						continue
					for prop: String in [item.prop, item.alt, String(item.get(&"swap")), String(item.get_meta(&"prop", ""))]:
						check(not HAZARDS.has(prop), "§8d.4 %s: no hazard in an assembly: %s" % [label, prop])
				# 1, 27: the things inside the footprint, by 0.05 m.
				for item: KitItem in things:
					var box := _box_in(item, holder)
					var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
					check(foot.grow(SLACK).encloses(flat), "§8d.22 (R-67) %s: its %s inside its footprint %s: %s" % [label, item.get_meta(&"prop", item.name), foot, flat])
				match size:
					&"small":
						check(things.size() >= 1 and things.size() <= 3, "§8d.22 (R-67) %s: small, 1-3 things: %d" % [label, things.size()])
					&"medium", &"large":
						var least := 4 if size == &"medium" else 5
						if not vents:
							check(things.size() >= least, "§8d.22 (R-67, R-68 27) %s: %s, %d things or more: %d" % [label, size, least, things.size()])
						if size == &"large":
							check(_lit(kit), "§8d.1 %s: large, with a light" % label)
							var spilt := not kit.find_children("*", "Decal", true, false).is_empty()
							check(not litter.is_empty() or spilt, "§8d.1 %s: large, with litter" % label)
				# R-68, 26: a scene read from above - a key thing and a spot of a decal or a light.
				if bool(info.get("story", false)):
					var key_size: float = KEY_THING.get(name, THING_SIZE)
					var key := things.any(func(item: KitItem) -> bool:
						var s := _box_in(item, holder).size
						return maxf(s.y, maxf(s.x, s.z)) >= key_size)
					check(key, "§8d.26 (R-68) %s: a scene with its key thing of %.1f m" % [label, key_size])
					var spot := _lit(kit) or not kit.find_children("*", "Decal", true, false).is_empty()
					check(spot, "§8d.26 (R-68) %s: a scene with a spot of a decal or a light" % label)
				# What the variant draws: its props where they stand, to the decimetre.
				if seed == SEEDS[0]:
					var drawn: Array[String] = []
					for item: KitItem in things + litter:
						var at := holder.global_transform.affine_inverse() * item.global_position
						drawn.append("%s@%d,%d" % [item.get_meta(&"prop", item.prop), roundi(at.x * 10.0), roundi(at.z * 10.0)])
					drawn.sort()
					var look := ",".join(drawn)
					check(not looks.has(look), "§8d.1 %s: unlike the variants before it" % label)
					looks.append(look)
				kit.queue_free()
				await physics_frames(1)
	check(built >= 54 * SEEDS.size(), "control: variants built: %d" % built)
	await finish()
	return true


## A lamp over it (Kit.lamps) or a light of its things.
static func _lit(kit: Kit) -> bool:
	var lamps: Variant = kit.get(&"lamps")
	if lamps is Array and not (lamps as Array).is_empty():
		return true
	if lamps is PackedVector3Array and not (lamps as PackedVector3Array).is_empty():
		return true
	return not kit.find_children("*", "Light3D", true, false).is_empty()


## How many points of a picture (a 128 x 128 grid) glow as a signal - saturation 0.6
## and value 0.8 or more - {"blue": a hue of 0.42-0.70 (teal and blue), "red": under
## 0.04 or over 0.96}. Empty when it cannot be read.
func _glowing_points(texture: Texture2D) -> Dictionary:
	var key := texture.get_instance_id()
	if _textures.has(key):
		return _textures[key]
	var image := texture.get_image()
	var count := {}
	if image != null and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		count = {"blue": 0, "red": 0}
		var step_x := maxi(image.get_width() / 128, 1)
		var step_y := maxi(image.get_height() / 128, 1)
		for y in range(0, image.get_height(), step_y):
			for x in range(0, image.get_width(), step_x):
				var c := image.get_pixel(x, y)
				if c.a <= 0.5 or c.s < 0.6 or c.v < 0.8:
					continue
				if c.h >= 0.42 and c.h <= 0.70:
					count["blue"] += 1
				elif c.h < 0.04 or c.h > 0.96:
					count["red"] += 1
	_textures[key] = count
	return count


## The prop a mesh is of (its KitItem's), else its name.
static func _prop_of(node: Node) -> String:
	var at := node
	while at != null and not at is KitItem:
		at = at.get_parent()
	return String(at.get_meta(&"prop", at.name)) if at != null else String(node.name)


## The colours and pictures a mesh shows: [colours, pictures].
static func _looks_of(mesh: MeshInstance3D) -> Array:
	var colours: Array[Color] = []
	var pictures: Array[Texture2D] = []
	var materials: Array[Material] = []
	if mesh.material_override != null:
		materials.append(mesh.material_override)
	if mesh.mesh != null:
		for i in mesh.mesh.get_surface_count():
			var m := mesh.get_active_material(i)
			if m != null:
				materials.append(m)
	for material in materials:
		if material is BaseMaterial3D:
			var base := material as BaseMaterial3D
			colours.append(base.albedo_color)
			if base.emission_enabled:
				colours.append(base.emission)
				if base.emission_texture != null:
					pictures.append(base.emission_texture)
			if base.albedo_texture != null:
				pictures.append(base.albedo_texture)
		elif material is ShaderMaterial and (material as ShaderMaterial).shader != null:
			for uniform: Dictionary in (material as ShaderMaterial).shader.get_shader_uniform_list():
				var value: Variant = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
				if value is Color:
					colours.append(value)
				elif value is Texture2D:
					pictures.append(value)
	return [colours, pictures]


## 9 (art bible: teal is the hero's alone, red the enemies' and the hazards'; R-68, 27):
## no assembly shows teal, blue or red - not in a colour of its materials, its lights,
## nor glowing in its pictures (4 points of 128 x 128 at most: a fleck, not a light).
func test_no_teal_blue_or_red_on_any_assembly() -> bool:
	if not awaits_text(MARK, "rules 8d.9: no blue on the assemblies"):
		return true
	await start_main(13103)
	var holder := Node3D.new()
	holder.position = Vector3(0.0, -60.0, 0.0)
	main.add_child(holder)
	var pictures_read := 0
	for name: String in _names():
		for variant in int(_info(name).get("variants", 0)):
			var kit := _build(name, variant, holder)
			if kit == null:
				continue
			var label := "%s variant %d" % [name, variant]
			for light: Light3D in kit.find_children("*", "Light3D", true, false):
				var sig: StringName = COLORS.signal_of(light.light_color)
				check(sig != COLORS.TEAL and sig != COLORS.RED, "§8d.9/27 %s: the light %s not teal, not red: %s" % [label, light.name, light.light_color])
			for m: Node in kit.find_children("*", "MeshInstance3D", true, false):
				var looks := _looks_of(m as MeshInstance3D)
				for c: Color in looks[0]:
					var sig: StringName = COLORS.signal_of(c)
					check(sig != COLORS.TEAL and sig != COLORS.RED, "§8d.9/27 %s: %s not teal, not red: %s" % [label, _prop_of(m), c])
				for picture: Texture2D in looks[1]:
					var points := _glowing_points(picture)
					if points.is_empty():
						continue
					pictures_read += 1
					check(int(points["blue"]) <= 4, "§8d.9 %s: %s's picture %s glows teal or blue in %d points" % [label, _prop_of(m), picture.resource_path.get_file(), points["blue"]])
					check(int(points["red"]) <= 4, "§8d.27 (R-68) %s: %s's picture %s glows red in %d points" % [label, _prop_of(m), picture.resource_path.get_file(), points["red"]])
			kit.queue_free()
			await physics_frames(1)
	print("NOTE pictures read: %d" % pictures_read)
	await finish()
	return true


## The brightness of what `node` draws: the mean, over its meshes' surfaces, of the
## albedo times its picture's mean (a gradient or an unreadable picture: the albedo).
static func _drawn_brightness(node: Node) -> float:
	var sum := 0.0
	var count := 0
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m: Node in meshes:
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		for i in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(i) as BaseMaterial3D
			if material == null:
				continue
			var colour := material.albedo_color
			if material.albedo_texture != null:
				var mean := COLORS.texture_mean(material.albedo_texture)
				if mean.a >= 0.0:
					colour = colour * mean
			sum += Palette.luminance(colour)
			count += 1
	return sum / float(count) if count > 0 else -1.0


## §8е.8 (the author, 9f1e2e5): the white props under the lamps too bright - the stoves
## and the fridge of kitchen_stove_row and kitchen_commons darkened in their materials.
## No number in the rules: QA's reading - each drawn 0.8 of its model's brightness at
## most, the model as a room drew it before (lifted by PropLight, untinted).
func test_the_kitchens_white_props_darkened() -> bool:
	if not awaits_text(MARK, "rules 8e.8: the white props darkened"):
		return true
	await start_main(13105)
	var holder := Node3D.new()
	holder.position = Vector3(0.0, -60.0, 0.0)
	main.add_child(holder)
	var seen := 0
	for name: String in ["kitchen_stove_row", "kitchen_commons"]:
		for variant in int(_info(name).get("variants", 0)):
			var kit := _build(name, variant, holder)
			await physics_frames(1)
			for node in kit.find_children("*", "", true, false):
				var item := node as KitItem
				if item == null or not item.is_visible_in_tree():
					continue
				var prop := String(item.get_meta(&"prop", item.prop))
				if not (prop.contains("stove") or prop.contains("fridge")):
					continue
				var scene := ObstacleLook.scene_of(prop)
				if scene == null:
					continue
				var model := scene.instantiate()
				PropLight.lift(model)
				holder.add_child(model)
				var own := _drawn_brightness(model)
				model.queue_free()
				var drawn := _drawn_brightness(item)
				seen += 1
				check(own > 0.0 and drawn <= own * 0.8 + 0.001, "§8е.8 %s variant %d: its %s darkened - drawn %.2f of its model's %.2f" % [name, variant, prop, drawn, own])
			kit.queue_free()
			await physics_frames(1)
	check(seen >= 4, "control: stoves and fridges seen: %d" % seen)
	await finish()
	return true


## 5 (R-68, 23-24): each room's own themes and what it takes of others by name in its
## place's passport, its themes on its layout, plain and mirrored; the rest room and
## the boss's arena have none.
func test_the_rooms_themes_are_in_their_passports() -> bool:
	if not awaits_text(THEMES_MARK, "rules 8d.5: the rooms' themes"):
		return true
	await start_main(13104)
	for id: StringName in ROOM_THEMES:
		var passport: Dictionary = PlaceRooms.PASSPORTS.get(id, {})
		var themes: Array = (passport.get("themes", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
		themes.sort()
		var own: Array = (ROOM_THEMES[id] as Array).duplicate()
		own.sort()
		check_eq(themes, own, "§8d.5 %s: its themes in its passport" % id)
		var also: Array = (passport.get("also", []) as Array).map(func(s: Variant) -> String: return String(s))
		also.sort()
		check_eq(also, ALSO.get(id, []), "§8d.5/23-24 (R-68) %s: what it takes of other themes" % id)
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var on_layout: Array = (layout.get(&"themes") as Array).map(func(s: Variant) -> StringName: return StringName(s)) if layout.get(&"themes") is Array else []
			on_layout.sort()
			check_eq(on_layout, themes, "§8d.5 %s%s: the layout's themes its passport's" % [id, " mirrored" if mirrored else ""])
	# The boss's arena as it is (§7а.8): no theme.
	var arena_layout := RoomTemplates.make(RoomTemplates.TIER_BOSS, false)
	var arena_themes: Variant = arena_layout.get(&"themes")
	check(arena_themes == null or (arena_themes as Array).is_empty(), "§8d.5 the boss's arena: no theme: %s" % [arena_themes])
	# R-73 (4da1104): the rest room the flats' and the common's - once its passport is in.
	# Read through a variable: a constant key missing from the constant table is a
	# parse error, not a miss.
	var passports: Dictionary = PlaceRooms.PASSPORTS
	if passports.has(RoomTemplates.TIER_REST):
		# As Strings: a StringName array sorts by the names' interning order, not the alphabet
		# (58131e7 made &"flats" earlier and turned it over).
		var rest: Array = ((passports.get(RoomTemplates.TIER_REST, {}) as Dictionary).get("themes", []) as Array).map(func(s: Variant) -> String: return String(s))
		rest.sort()
		check_eq(rest, ["common", "flats"], "§8d.5 (R-73) the rest room: the flats' and the common's themes")
	else:
		print("PENDING rules 8d.5 (R-73): the rest room's themes - no passport of %s yet" % RoomTemplates.TIER_REST)
	await finish()
	return true
