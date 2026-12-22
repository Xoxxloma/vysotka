## One level of the run as data (docs/engineering.md §2.3, Tiers.def): its name, its numbers' source, its paths'
## keys, the roles its force gives out, its numbers. A view of Tiers' and Roles' tables; the tier's other tables
## (its rooms, its boss, its music) join it as they move down to this layer.
class_name TierDef
extends RefCounted

## The level: a tier 1..Tiers.MOST, or the roof's (Tiers.roof_level).
var level: int
## The roof's level (rules §8ф.8).
var roof: bool
## The key of its name in the strings table (§8с.8: Tiers.NAMES, ROOF_NAME); &"" for none (tier 1).
var name_key: StringName
## The source of its numbers' modifiers on the enemies (Tiers.apply_numbers); &"" for none (tier 1).
var source: StringName
## Its paths' keys in place of tier 1's (§8с.3: Tiers.ROUTES); {} on tier 1.
var routes: Dictionary
## The roles its force gives out (Roles.of_tier); none on the roof.
var roles: Array[StringName] = []
## The tier whose fight tracks it plays (§13.11: MusicVariants.of_tier, 1..3; Tiers.MUSIC).
var music: int = 1
## Its boss room's own track (Tiers.BOSS_TRACKS); &"" the tier's first track.
var boss_track: StringName = &""
## Its small rooms (the event room, the crowding's places) are the workshops' (§8с.4, t2_): from tier 2.
var workshop_rooms: bool = false
## The knob of the chance an augment of its choice comes overclocked (§8яу.5).
var overclock_chance: StringName = &"aug/overclock_t1"
## The tier whose composer (TierComposer: OfficeForce 3, PalaceForce 4) gives its fighting rooms their roles,
## on its paths but the vents and on the vents (§8ях.3: tier 3's «Пневмопочта» keeps tier 2's workers; tier 4's
## «Изнанка» the institution's residents); 0 - the rows as tier 1's tables and tier 2's workers made them.
var force: int = 0
var vent_force: int = 0
## Its heavy (Тяжёлое решение, §8ям.12а) and the heavy where the floor is not open (OfficeForce.open_floor).
var heavy: StringName = Roles.BRUTE
var heavy_cramped: StringName = Roles.BRUTE
## Its mass (Уплотнение's tenants).
var mass: StringName = Roles.CREEP
## The path its boss's stand-in horde is composed on, whatever path led there; &"" - the run's.
var boss_stage: StringName = &""


## The tier whose composer gives out the roles of a fighting room on `path` (0: none).
func force_of(path: StringName) -> int:
	return vent_force if path == Tiers.VENT else force


## Its number `name` (Tiers.knob: t<level>/<name>, then the tiers below).
func knob(name: String) -> float:
	return Tiers.knob(name, level)


## What it multiplies enemy key `key` by (Tiers.scale_of).
func scale_of(key: StringName) -> float:
	return Tiers.scale_of(key, level)
