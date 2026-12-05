## Rules §8д.1-9 (task 13, D-048) with R-67 and R-68: the 27 assemblies of the
## rules' table - theme, size, by a wall, cover, scene, the north wall, the
## vents' chamber; their things counted by R-61 (one of 0.6 m or more, a
## piece of one thing once, the small stuff not) - small 1-3, medium 4 or
## more, large 5 or more with its light and litter; their spot by R-60 (large
## no more than 4 x 5.6 m, small's long side 2.5 m); what is drawn of them,
## but litter, inside that spot within 0.05 m in every variant; no hazard in
## them, no signal colour; each variant of its own; every theme a thing of 2146.
extends TestCase

## §8д.6 (e3fce60): name -> [theme, size, at a wall, cover, scene]; R-68
## (df765a8): the wall in the frame and the vents' chamber below.
const TABLE: Dictionary = {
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
const WALL_IN_FRAME: Array[String] = ["hall_chute", "hall_mail", "vent_fan", "vent_damper", "tech_valves", "flat_barricade", "tech_pump_room"]
## The hazards are not décor (§8д.4): the hazards' rule sets them.
const HAZARDS: Array[String] = ["electrical_panel", "pipe_cluster", "barrel", "gas_cylinder"]
## The things of 2146 of the table (in bold) and §8д.9.
const OF_2146: Array[String] = [
	"aug_workbench", "toys_pile", "charge_station", "aug_scrap_crate", "mailboxes", "pneumo_mail",
	"bicycle", "aug_vending", "cable_trunk", "duct_damper", "battery_bank", "valve_manifold",
	"server_cabinet", "robot_wreck", "drone_wreck", "dive_chair",
]
## R-61: a thing is 0.6 m or more on its longest side.
const THING := 0.6
## R-67: what is drawn may stand out of the spot this much.
const SPOT_SLACK := 0.05
## R-60 and R-67 (metres, after the props' scale).
const SMALL_LONG := 2.5
const MIDDLE_SHORT := Vector2(2.5, 5.0)
const WALL_DEPTH := Vector2(2.0, 5.0)
const LONG_MAX := 6.5
const LARGE_MAX := Vector2(4.0, 5.6)
## §8д.26: the rolled carpet of the bundles at least this long.
const CARPET := 1.0
const SEEDS: Array[int] = [1, 7, 42]


static func _made(name: String, seed: int, variant: int) -> Kit:
	return Kit.make(name, seed, PropScale.of_kit(name), variant)


static func _items(kit: Kit) -> Array[KitItem]:
	var out: Array[KitItem] = []
	for node in kit.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and item.visible:
			out.append(item)
	return out


## The things of `kit` by R-61: no piece of another, no litter, 0.6 m or more
## as drawn in the kit (Q-31: a model turned in it is as wide as it is drawn,
## not as its size says).
static func _things(kit: Kit) -> Array[KitItem]:
	var out: Array[KitItem] = []
	for item in _items(kit):
		if item.part or PropScale.is_litter(item.size):
			continue
		var drawn := _drawn(kit, item).size
		if maxf(drawn.x, maxf(drawn.y, drawn.z)) >= THING - 0.001:
			out.append(item)
	return out


## The box of what `item` draws, in the space of its kit (the kit's scale with it).
static func _drawn(kit: Kit, item: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var to_kit := Transform3D.IDENTITY
		var at: Node = mesh
		while at != null:
			to_kit = (at as Node3D).transform * to_kit
			if at == kit:
				break
			at = at.get_parent()
		var part := to_kit * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


static func _hue_is_signal(colour: Color) -> bool:
	if colour.s < 0.35 or colour.v < 0.25:
		return false
	var hue := colour.h * 360.0
	# Red, teal, blue and violet (the hero's teal and the glitch's violet; red the enemies').
	return hue < 18.0 or hue >= 340.0 or (hue >= 160.0 and hue < 320.0)


func test_the_catalog_is_the_rules_table() -> bool:
	check_eq(Assemblies.NAMES.size(), 27, "§8д.6: 27 assemblies")
	var stories := 0
	for name: String in TABLE:
		var row: Array = TABLE[name]
		var record := Assemblies.info(name)
		check(not record.is_empty(), "%s is in the catalog" % name)
		check(Assemblies.NAMES.has(name), "%s among the names" % name)
		check_eq(record.get("theme"), row[0], "%s: its theme" % name)
		check_eq(record.get("size"), row[1], "%s: its size" % name)
		check_eq(record.get("at_wall"), row[2], "%s: by a wall" % name)
		check_eq(record.get("cover"), row[3], "%s: a cover" % name)
		check_eq(record.get("story"), row[4], "%s: a scene" % name)
		check_eq(record.get("wall_in_frame"), WALL_IN_FRAME.has(name), "R-68 %s: the wall in the frame" % name)
		var only: Array = record.get("only_in", [])
		check_eq(only, [&"vent_box"] if name == "vent_guides_camp" else [], "%s: the places only it stands in" % name)
		var variants := int(record.get("variants", 0))
		check(variants >= 2 and variants <= 3, "§8д.1 %s: 2-3 variants: %d" % [name, variants])
		if row[4]:
			stories += 1
	check(stories >= 6, "§8д.6: six scenes at least: %d" % stories)
	for name in Assemblies.NAMES:
		check(TABLE.has(name), "%s of the rules' table" % name)
	return true


func test_each_variant_counts_its_things_and_keeps_to_its_spot() -> bool:
	for name in Assemblies.NAMES:
		var record := Assemblies.info(name)
		var spot := Assemblies.footprint(name)
		var size: StringName = record["size"]
		for variant in int(record["variants"]):
			for seed in SEEDS:
				var kit := _made(name, seed, variant)
				var label := "%s v%d s%d" % [name, variant, seed]
				var things := _things(kit).size()
				match size:
					Kit.SIZE_SMALL:
						check(things >= 1 and things <= 3, "R-67 %s: small, 1-3 things: %d" % [label, things])
					Kit.SIZE_MEDIUM:
						# R-68: the ducts' ones need not hold four.
						check(things >= 4 or record["theme"] == Assemblies.VENT, "R-67 %s: medium, 4 things or more: %d" % [label, things])
					_:
						check(things >= 5, "R-67 %s: large, 5 things or more: %d" % [label, things])
				for item in _items(kit):
					if PropScale.is_litter(item.size):
						continue
					var drawn := _drawn(kit, item)
					var out := maxf(maxf(spot.position.x - drawn.position.x, drawn.end.x - spot.end.x), maxf(spot.position.y - drawn.position.z, drawn.end.z - spot.end.y))
					check(out <= SPOT_SLACK, "R-67 %s: %s (%s) inside its spot %s: out %.2f m" % [label, item.name, item.get_meta(&"prop", ""), spot.size, out])
				kit.free()
	return true


func test_each_spot_by_its_size() -> bool:
	for name in Assemblies.NAMES:
		var record := Assemblies.info(name)
		var spot := Assemblies.footprint(name).size
		var short := minf(spot.x, spot.y)
		var long := maxf(spot.x, spot.y)
		match record["size"]:
			Kit.SIZE_SMALL:
				check(long <= SMALL_LONG + 0.001, "R-67 %s: small, its long side %.2f m" % [name, long])
			_:
				if record["at_wall"]:
					check(spot.y >= WALL_DEPTH.x and spot.y <= WALL_DEPTH.y, "R-60 %s: by a wall %.2f m deep" % [name, spot.y])
				else:
					check(short >= MIDDLE_SHORT.x and short <= MIDDLE_SHORT.y, "R-60 %s: in the middle, its short side %.2f m" % [name, short])
				check(long <= LONG_MAX, "R-60 %s: its long side %.2f m" % [name, long])
				if record["size"] == Kit.SIZE_LARGE:
					check(short <= LARGE_MAX.x + 0.001 and long <= LARGE_MAX.y + 0.001, "R-68 %s: large, no more than 4 x 5.6 m: %s" % [name, spot])
	return true


func test_no_hazard_and_no_signal_colour_in_them() -> bool:
	for name in Assemblies.NAMES:
		var kit := _made(name, 1, Kit.VARIANT_PLAIN)
		for node in kit.find_children("*", "Node3D", true, false):
			var item := node as KitItem
			if item == null:
				continue
			for prop in [item.prop, item.alt, item.swap]:
				check(not HAZARDS.has(prop), "§8д.4 %s: no hazard (%s)" % [name, prop])
			if item.prop == "" or ObstacleLook.scene_of(item.prop) == null:
				check(not _hue_is_signal(item.color), "art bible %s: %s's colour no signal %s" % [name, item.name, item.color])
			if item.tint != Color.WHITE:
				check(not _hue_is_signal(Color(0.6, 0.6, 0.6) * item.tint), "art bible %s: %s's tint no signal %s" % [name, item.name, item.tint])
			if item.cloth != KitItem.CLOTH_NONE:
				var colours: Array = KitItem.CHECKS.get(item.cloth, [KitItem.PLASTICS.get(item.cloth, Color.GRAY)])
				for colour: Color in colours:
					check(not _hue_is_signal(colour), "art bible %s: %s's cloth no signal %s" % [name, item.name, colour])
		for node in kit.find_children("*", "Light3D", true, false):
			check(not _hue_is_signal((node as Light3D).light_color), "art bible %s: its light no signal" % name)
		kit.free()
	return true


func test_the_large_light_and_litter_and_the_scenes_read_from_above() -> bool:
	for name in Assemblies.NAMES:
		var record := Assemblies.info(name)
		var kit := _made(name, 1, Kit.VARIANT_PLAIN)
		var lit := not kit.lamps.is_empty() or not kit.find_children("*", "Light3D", true, false).is_empty()
		var decal := not kit.find_children("*", "Decal", true, false).is_empty()
		if record["size"] == Kit.SIZE_LARGE:
			check(lit, "R-67 %s: large, its light" % name)
			var litter := decal
			for item in _items(kit):
				if PropScale.is_litter(item.size) or maxf(item.size.x, maxf(item.size.y, item.size.z)) * kit.scale.x < THING:
					litter = true
			check(litter, "R-67 %s: large, its litter" % name)
		if record["story"]:
			# §8д.26: its key thing of 0.6 m or more and a patch of a decal or light.
			check(not _things(kit).is_empty(), "R-68 %s: a scene's key thing" % name)
			check(decal or lit, "R-68 %s: a scene's patch of a decal or light" % name)
		if name == "flat_bundles":
			var carpet := false
			for item in _items(kit):
				if item.roll and item.size.x * kit.scale.x >= CARPET:
					carpet = true
			check(carpet, "R-68 flat_bundles: the rolled carpet of a metre at least")
		kit.free()
	return true


## The things of a kit as (prop, where to a decimetre), for telling variants apart.
static func _signature(kit: Kit) -> PackedStringArray:
	var out := PackedStringArray()
	for item in _items(kit):
		var at := item.position * 10.0
		out.append("%s@%d,%d" % [item.get_meta(&"prop", ""), roundi(at.x), roundi(at.z)])
	out.sort()
	return out


func test_its_variants_differ() -> bool:
	for name in Assemblies.NAMES:
		var seen: Array[PackedStringArray] = []
		for variant in int(Assemblies.info(name)["variants"]):
			var kit := _made(name, 5, variant)
			var signature := _signature(kit)
			check(not seen.has(signature), "§8д.1 %s: variant %d of its own" % [name, variant])
			seen.append(signature)
			kit.free()
	return true


func test_every_theme_has_a_thing_of_2146_and_every_thing_its_model() -> bool:
	var themes: Dictionary = {}
	for name in Assemblies.NAMES:
		var kit := _made(name, 1, Kit.VARIANT_PLAIN)
		for item in _items(kit):
			var prop := String(item.get_meta(&"prop", ""))
			if OF_2146.has(prop):
				themes[Assemblies.info(name)["theme"]] = true
		for node in kit.find_children("*", "Node3D", true, false):
			var item := node as KitItem
			if item == null:
				continue
			for prop in [item.prop, item.swap]:
				if prop != "":
					check(ObstacleLook.scene_of(prop) != null, "§8д.9 %s: the model of %s is in the game" % [name, prop])
		kit.free()
	for theme in Assemblies.THEMES:
		check(themes.has(theme), "§8д.6 (e3fce60): the theme %s has a thing of 2146" % theme)
	return true


## The vents' ones by a wall stand in the ducts too: under the duct walls' cut
## (ObstacleLook.mass_height(), §8д.8), and so the common one the ducts take (R-68).
func test_the_vents_by_a_wall_under_the_ducts_cut() -> bool:
	for name in Assemblies.NAMES:
		var record := Assemblies.info(name)
		if not (record["theme"] == Assemblies.VENT and record["at_wall"]) and name != "junk_crates":
			continue
		for variant in int(record["variants"]):
			var kit := _made(name, 1, variant)
			for item in _items(kit):
				var top := _drawn(kit, item).end.y
				check(top <= ObstacleLook.mass_height(), "§8д.8 %s v%d: %s under the cut: %.2f m" % [name, variant, item.name, top])
			kit.free()
	return true


## Task 5's kits are as they were: one variant, nothing swapped.
func test_the_old_kits_keep_one_variant() -> bool:
	for name: String in ["dining_table", "barricade", "junk", "stove_island"]:
		var kit := Kit.make(name, 3)
		check_eq(kit.variants(), 1, "%s: an old kit, one variant" % name)
		check_eq(kit.variant, Kit.VARIANT_PLAIN, "%s: as it stands" % name)
		kit.free()
	return true
