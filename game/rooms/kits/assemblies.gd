## Task 13 (rules §8д.1-6, D-048): the catalog of assemblies - kits
## (game/rooms/kits/<name>.tscn) the generator sets whole into the places of a
## room by the room's themes (§8д.5). 27 by the rules' table: per theme its
## small, medium and large ones, nine of them little scenes the world tells of
## itself. Each one's record is on its scene (Kit: theme, size_class, at_wall,
## cover, story, only_in, lamps); its things are the props of the tier, those
## still to come from Meshy (§8д.9) grey boxes of their size till their files
## come (KitItem).
class_name Assemblies
extends RefCounted

## The themes of §8д.5.
const KITCHEN := &"kitchen"
const FLATS := &"flats"
## The corridor's (the rules' «коридор»).
const HALL := &"hall"
const VENT := &"vent"
const TECH := &"tech"
const COMMON := &"common"
const THEMES: Array[StringName] = [KITCHEN, FLATS, HALL, VENT, TECH, COMMON]
const NAMES: Array[String] = [
	"kitchen_pots", "kitchen_sink", "kitchen_stove_row", "kitchen_dinner", "kitchen_commons",
	"flat_bundles", "flat_coats", "flat_barricade", "flat_kids", "flat_shelter",
	"hall_chute", "hall_mail", "hall_bench", "hall_repair", "hall_landing",
	"vent_fan", "vent_damper", "vent_open_duct", "vent_lair", "vent_guides_camp",
	"tech_valves", "tech_cabinets", "tech_generator", "tech_pump_room",
	"junk_crates", "junk_tyres", "junk_wrecks",
]

static var _info: Dictionary[String, Dictionary] = {}


## The record of assembly `name`: "theme", "size" (Kit.SIZE_*), "at_wall",
## "wall_in_frame" (by a north wall only), "cover", "story", "only_in" (ids of
## templates; empty: any), "variants" (2-3) and "block" (its obstacle before
## the props' scale). {} for no such one.
static func info(name: String) -> Dictionary:
	if not _info.has(name):
		var scene := Kit.scene_of(name)
		if scene == null:
			return {}
		var kit := scene.instantiate() as Kit
		_info[name] = {
			"theme": kit.theme, "size": kit.size_class, "at_wall": kit.at_wall,
			"wall_in_frame": kit.wall_in_frame,
			"cover": kit.cover, "story": kit.story, "only_in": kit.only_in.duplicate(),
			"variants": kit.variants(), "block": kit.block,
		}
		kit.free()
	return _info[name]


## Its spot on the floor now - the block grown by the props' scale (PropScale)
## - about its root, facing +Z (its back at -z).
static func footprint(name: String) -> Rect2:
	var block: Vector2 = info(name).get("block", Vector2.ZERO) * PropScale.of_kit(name)
	return Rect2(-block * 0.5, block)


## The assemblies of `theme`, of `size` (Kit.SIZE_*; &"" any), in the catalog's order.
static func of_theme(theme: StringName, size: StringName = &"") -> Array[String]:
	var out: Array[String] = []
	for name in NAMES:
		var record := info(name)
		if record.get("theme") == theme and (size == &"" or record.get("size") == size):
			out.append(name)
	return out
