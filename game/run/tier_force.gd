## The entry the director's rooms, the boss's stand-in and the decrees ask whose enemies a fighting room of a
## level holds once its tables and tier 2's workers (Workforce) made its rows: the level's TierDef names the
## composer of each path by its script (force_of), its heavy and its mass (§8ях.3; docs/levels/tier4.md §1.0).
class_name TierForce
extends RefCounted


## True when a room of `level` on `path` holds its tier's own enemies (not tier 2's workers).
static func own(level: int, path: StringName) -> bool:
	return not Tiers.def(level).force_of(path).is_empty()


## `rows` of a fighting room of `level` on `path` with its tier's roles (in place, also returned) by the
## composer its TierDef names; as they were where the tier has none of its own. `ordinal`, `second_half`,
## `layout`, `decree`, `draw_seed`: the room's (TierComposer.compose).
static func compose(rows: Array, level: int, path: StringName, ordinal: int, second_half: bool, layout: RoomLayout, decree: bool = false, draw_seed: int = -1) -> Array:
	compose_room(rows, level, path, ordinal, second_half, layout, decree, draw_seed)
	return rows


## compose() of `rows` in place, and the composer that made them - its `crowded` (a crowded room, the director's
## music: MusicVariants.crowded); null where the tier has none of its own (the rows as they were).
static func compose_room(rows: Array, level: int, path: StringName, ordinal: int, second_half: bool, layout: RoomLayout, decree: bool = false, draw_seed: int = -1) -> TierComposer:
	var composer := composer_of(Tiers.def(level).force_of(path))
	if composer != null:
		composer.compose(rows, ordinal, second_half, path, layout, draw_seed, decree)
	return composer


## A composer for one room by its script `script` (TierDef.force_of); null for none ("").
static func composer_of(script: String) -> TierComposer:
	if script.is_empty():
		return null
	return (load(script) as GDScript).new() as TierComposer


## The boss's stand-in's horde of `level` (tier 4's «Генеральная репетиция»): the rows as a fighting room's of
## the tier's second half with every role met, on its stage (TierDef.boss_stage) whatever path led there.
static func stand_in(rows: Array, level: int, path: StringName, layout: RoomLayout) -> Array:
	var stage := Tiers.def(level).boss_stage
	var own_path := stage if stage != &"" else path
	return compose(rows, level, own_path, 99, true, layout, false, hash([rows.size(), level, &"stand_in"]))


## The heavy of `level` (Тяжёлое решение): its TierDef's, where its floor is not open (`layout`) its cramped one.
static func heavy(level: int, layout: RoomLayout = null) -> StringName:
	var def := Tiers.def(level)
	return def.heavy if OfficeForce.open_floor(layout) else def.heavy_cramped


## The mass of `level` (Уплотнение's tenants).
static func mass(level: int) -> StringName:
	return Tiers.def(level).mass
