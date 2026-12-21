## Task 105.4 (the critic's plan .logs/critic/t105/plan.md §0.1, §3): the one place
## that says whose enemies a room of a tier holds once its tables and tier 2's workers
## (Workforce) made its rows - the director's rooms, the boss's stand-in and the
## decrees ask it, no `level == 3` of their own:
## - tiers 1-2: their own (the director's Workforce as before);
## - tier 3: the institution's (OfficeForce), but «Пневмопочта» (the vents) tier 2's workers;
## - tier 4: «Изнанка» (the vents) the institution's residents (OfficeForce), «Театр»
##   and «Парадные» the palace's own (PalaceForce, 105.5).
## Its heavy (Тяжёлое решение) and its mass (Уплотнение's tenants) by tier the same way.
class_name TierForce
extends RefCounted

## The fighting room composed last is a crowded one (OfficeForce's typists' or dense
## room): the director's music (MusicVariants.crowded).
static var crowd_room: bool = false


## True when a room of `level` on `path` holds its tier's own enemies (not tier 2's workers).
static func own(level: int, path: StringName) -> bool:
	if level < 3 or Tiers.is_roof(level):
		return false
	return level >= 4 or path != TierPlan.VENT


## True when a room of `level` on `path` holds the palace's (tier 4 but «Изнанка»).
static func palace(level: int, path: StringName) -> bool:
	return own(level, path) and level >= 4 and path != TierPlan.VENT


## `rows` of a fighting room of `level` on `path` with its tier's roles (in place, also
## returned): OfficeForce's or the palace's; as they were where the tier has none of
## its own. `ordinal`, `second_half`, `layout`, `decree`: the room's (OfficeForce.compose).
static func compose(rows: Array, level: int, path: StringName, ordinal: int, second_half: bool, layout: RoomLayout, decree: bool = false, draw_seed: int = -1) -> Array:
	crowd_room = false
	if not own(level, path):
		return rows
	if palace(level, path):
		return PalaceForce.compose(rows, ordinal, second_half, layout, draw_seed)
	rows = OfficeForce.compose(rows, ordinal, second_half, path, layout, draw_seed, decree)
	crowd_room = OfficeForce.crowd_room
	return rows


## The boss's stand-in's horde of `level` (tier 4's «Генеральная репетиция» till 105.13):
## the rows as a fighting room's of the tier's second half with every role met; tier 4's
## on its stage whatever path led there (the palace's, not «Изнанка»'s residents).
static func stand_in(rows: Array, level: int, path: StringName, layout: RoomLayout) -> Array:
	var own_path := TierPlan.STAIRS if level >= 4 else path
	return compose(rows, level, own_path, 99, true, layout, false, hash([rows.size(), level, &"stand_in"]))


## The heavy of `level` (Тяжёлое решение): tier 1's brute, tiers 2-3 the loader; tier 4
## the institution's Nomenklatura man where his floor is open (`layout`), else «Отдел».
static func heavy(level: int, layout: RoomLayout = null) -> StringName:
	if level >= 4 and not Tiers.is_roof(level):
		return OfficeForce.NOMENKLATURA if OfficeForce.open_floor(layout) else OfficeForce.DEPARTMENT
	return Tiers.LOADER if level >= 2 else LevelTable.BRUTE


## The mass of `level` (Уплотнение's tenants): tier 1's creep, tiers 2-3 the
## shock-worker; tier 4 the corps de ballet (105.5).
static func mass(level: int) -> StringName:
	if level >= 4 and not Tiers.is_roof(level):
		return PalaceForce.CORPS if PalaceForce.LIVE.has(PalaceForce.CORPS) else OfficeForce.DEPARTMENT
	return Tiers.SHOCK if level >= 2 else LevelTable.CREEP
