## One level of the run as data (docs/engineering.md §2.3, Tiers.def): its name, its numbers' source, its paths'
## keys, the roles its force gives out, its numbers, and what the run does on it - its boss, its boards, its
## decrees, its machines. The levels' rows are TABLE (tiers 1..Tiers.MOST) and ROOF; the tier's other tables
## (its rooms, its music) join them as they move down to this layer.
class_name TierDef
extends RefCounted

## The bosses of the levels (`boss`, a row of BOSSES): the Trio (§8а.12), the Brigade (§8у), the Kadrovik (§8яэ.4),
## tier 4's stand-in («Генеральная репетиция»), the roof's core (§8ф); the run's summary names them so.
const TRIO := &"trio"
const BRIGADE := &"brigade"
const KADROVIK := &"kadrovik"
const T4_STUB := &"t4stub"
const ROOF_BOSS := &"roof"
## The bosses as data (BossDef.from_row, docs/engineering.md §14 П4, П11), by id: a level's row names its boss's.
## Their scripts and scenes by path (BossDef); the arenas are RoomTemplates' ids (§8а.12 her lobby, §8у.9 the
## Brigade's assembly hall, §8яэ.4 the Kadrovik's hall, §8с.12 tier 4's pillar hall, §8ф.2 the roof); the sign
## over a boss's door (§8с.1, §8яэ.2: "" the Trio's three lines), its room's notices' set (§8р.1), its room's own
## track (§13.11: MusicDirector's; &"" the tier's first - the Brigade's is its hall's, MusicDirector), its trophies
## (§8щ.1, ModuleDb.TROPHY_ROWS).
const BOSSES: Dictionary[StringName, Dictionary] = {
	TRIO: {
		"id": TRIO, "name_key": &"NAME_TRIO", "role": &"boss", "scene": "res://enemies/boss.tscn",
		"room": "res://run/bosses/trio_room.gd", "arena": &"boss_lobby", "intro": "res://story/boss_intro.gd",
		"track": &"trio_boss", "board": &"BOSS1", "sign_key": &"",
		"trophies": [&"thermo_loop", &"ram_drive", &"watch_code", &"desync"],
	},
	BRIGADE: {
		"id": BRIGADE, "name_key": &"HUD_BRIGADE", "role": &"brigade", "scene": "res://enemies/brigade.tscn",
		"room": "res://run/bosses/brigade_room.gd", "arena": &"brigade_hall", "intro": "res://story/brigade_intro.gd",
		"track": &"", "board": &"BOSS2", "sign_key": &"ROUTE_T2_BOSS",
		"trophies": [&"coupling", &"counter_plan", &"smoke_break", &"hot_shop"],
	},
	KADROVIK: {
		"id": KADROVIK, "name_key": &"KADR_BAR", "role": &"kadr", "scene": "res://enemies/kadrovik.tscn",
		"room": "res://run/bosses/kadrovik_room.gd", "arena": &"t3_boss_hall", "intro": "", "track": &"kadrovik_boss",
		"board": &"BOSS3", "sign_key": &"ROUTE_T3_BOSS",
		"trophies": [&"flourish", &"rubber_stamp", &"penalty", &"personal_file"],
	},
	T4_STUB: {
		"id": T4_STUB, "name_key": &"", "role": &"", "scene": "", "room": "res://run/bosses/stand_in_room.gd",
		"arena": &"t4_pillar_hall", "intro": "", "track": &"", "board": &"T4_STUB", "sign_key": &"ROUTE_T4_BOSS",
		"trophies": [],
	},
	ROOF_BOSS: {
		"id": ROOF_BOSS, "name_key": &"CARD_CORE_TITLE", "role": &"house_core",
		"scene": "res://enemies/house_core.tscn",
		"room": "res://run/bosses/roof_room.gd", "arena": &"roof", "intro": "res://story/roof_intro.gd", "track": &"",
		"board": &"ROOF", "sign_key": &"ROUTE_T2_BOSS", "trophies": [],
	},
}

## Tier 2's paths' keys (§8с.3), the roof's too; tier 3's (§8яэ.1) and tier 4's (tier4.md §1.0) their own.
const T2_ROUTES: Dictionary = {"ROUTE_STAIRS": "ROUTE_T2_WORKSHOP", "ROUTE_VENT": "ROUTE_T2_CABLE", "ROUTE_FLATS": "ROUTE_T2_STORE"}
## §8ц.8: the house's keys of tier 2's paths (HOUSE_PATH_T2_*, HOUSE_DOOR_T2_*: §8с.9 the record's names of them),
## tier 3's and the roof's too; tier 4's its own.
const T2_HOUSE_PATHS: Dictionary = {&"stairs": "T2_WORKSHOP", &"vent": "T2_CABLE", &"flats": "T2_STORE"}

## §8яв.4, §8яэ.1, tier4.md §1.0: «Вентиляция», «Пневмопочта» and «Изнанка» walk tier 2's ducts, its cable tunnel first
## (§8с.12, as tier 1's vents their net of ducts).
const T2_VENTS: Array = [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"]
const T2_FIRST: Dictionary = {&"vent": &"t2_cable_tunnel"}
## Tier 4's pools (tier4.md §1.0, «Театр»'s auditorium), the roof's too: RoomTemplates read the top tier's
## past the tiers (the roof has no place of a pool: its boss's room, its stairs).
const T4_POOLS: Dictionary = {
	&"stairs": [&"t4_pillar_hall_v2", &"t4_auditorium", &"t4_courtyard"],
	&"vent": T2_VENTS,
	&"flats": [&"t4_gallery_v2", &"t4_corridor_t", &"t4_corridor_l"],
}

## The dresses of tier 2's, 3's and 4's places (TierDress: their floor, doors, hazards, light, background).
const WORKS_DRESS := "res://art/works_look.gd"
const OFFICE_DRESS := "res://art/office_look.gd"
const PALACE_DRESS := "res://art/palace_look.gd"

## The levels' rows by tier; the keys are the fields below.
const TABLE: Dictionary[int, Dictionary] = {
	1: {
		"name_key": &"", "source": &"", "routes": {}, "base": true, "boss": TRIO,
		"board_stairs": &"", "board_rooms": &"T1", "board_noise": {}, "board_more": {}, "reach": "t1", "killer": "",
		"decrees": [], "decrees_apart": true, "auditor": Roles.BRUTE, "house_paths": {},
		"postal": false, "machines": false, "vent_roles": false,
		"music": 1, "workshop_rooms": false, "overclock_chance": &"aug/overclock_t1",
		"force": 0, "vent_force": 0, "heavy": Roles.BRUTE, "heavy_cramped": Roles.BRUTE, "mass": Roles.CREEP, "boss_stage": &"",
		"pools": {
			&"stairs": [&"corridor_t", &"gallery_v2", &"corridor_l", &"wide_corridor"],
			&"vent": [&"vent_ducts", &"vent_box", &"tech_floor"],
			&"flats": [&"kitchen_v2", &"pillar_hall_v2", &"corridor_kitchen"],
		},
		"first": {&"vent": &"vent_ducts"}, "prefix": "", "dress": "",
	},
	2: {
		"name_key": &"TIER_NAME_2", "source": &"tier:2", "routes": T2_ROUTES, "base": false, "boss": BRIGADE,
		"board_stairs": &"STAIRS", "board_rooms": &"T2",
		"board_noise": {&"T2": &"T2", &"BOSS2": &"T2"}, "board_more": {&"T2": "BOARD_PLAN_%d"},
		"reach": "t2", "killer": "works", "decrees": [], "decrees_apart": true, "auditor": Roles.LOADER,
		"house_paths": T2_HOUSE_PATHS, "postal": false, "machines": true, "vent_roles": false,
		"music": 2, "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2",
		"force": 0, "vent_force": 0, "heavy": Roles.LOADER, "heavy_cramped": Roles.LOADER, "mass": Roles.SHOCK, "boss_stage": &"",
		"pools": {
			&"stairs": [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room"],
			&"vent": T2_VENTS,
			&"flats": [&"t2_corridor_t", &"t2_corridor_l", &"t2_cable_corridor", &"t2_gallery_v2", &"t2_dormitory", &"t2_sewing_hall"],
		},
		"first": T2_FIRST, "prefix": "t2_", "dress": WORKS_DRESS,
	},
	3: {
		"name_key": &"TIER_NAME_3", "source": &"tier:3", "base": false, "boss": KADROVIK,
		"routes": {"ROUTE_STAIRS": "ROUTE_T3_DEPT", "ROUTE_VENT": "ROUTE_T3_TUBE", "ROUTE_FLATS": "ROUTE_T3_ARCHIVE"},
		"board_stairs": &"T3_STAIRS", "board_rooms": &"T3_OFFICE", "board_noise": {}, "board_more": {}, "reach": "t3", "killer": "",
		"decrees": [&"appointment", &"audit", &"silence", &"rush", &"overtime"], "decrees_apart": false,
		"auditor": Roles.NOMENKLATURA, "house_paths": T2_HOUSE_PATHS, "postal": true, "machines": false, "vent_roles": true,
		"music": 3, "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2",
		"force": 3, "vent_force": 0, "heavy": Roles.LOADER, "heavy_cramped": Roles.LOADER, "mass": Roles.SHOCK, "boss_stage": &"",
		"pools": {
			&"stairs": [&"t3_dept_hall", &"t3_reception", &"t3_meeting_hall"],
			&"vent": T2_VENTS,
			&"flats": [&"t3_archive", &"t3_corridor_t", &"t3_corridor_l"],
		},
		"first": T2_FIRST, "prefix": "t3_", "dress": OFFICE_DRESS,
	},
	4: {
		"name_key": &"TIER_NAME_4", "source": &"tier:4", "base": false, "boss": T4_STUB,
		"routes": {"ROUTE_STAIRS": "ROUTE_T4_THEATRE", "ROUTE_VENT": "ROUTE_T4_BACKSTAGE", "ROUTE_FLATS": "ROUTE_T4_PARADE"},
		"board_stairs": &"T4_STAIRS", "board_rooms": &"T4_HALL", "board_noise": {}, "board_more": {}, "reach": "t4", "killer": "",
		"decrees": [&"capital", &"crowding", &"flood", &"roulette", &"jog", &"heavy"], "decrees_apart": true,
		"auditor": Roles.NOMENKLATURA, "house_paths": {&"stairs": "T4_THEATRE", &"vent": "T4_BACKSTAGE", &"flats": "T4_PARADE"},
		"postal": false, "machines": false, "vent_roles": true,
		"music": 3, "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2",
		"force": 4, "vent_force": 3, "heavy": Roles.NOMENKLATURA, "heavy_cramped": Roles.DEPARTMENT, "mass": Roles.CORPS,
		"boss_stage": Tiers.STAIRS,
		"pools": T4_POOLS,
		"first": T2_FIRST, "prefix": "t4_", "dress": PALACE_DRESS,
	},
}
## The roof's row (§8ф): tier 2's balance, paths' keys, sign and music (§13.11: a level past the tiers plays tier 2's
## tracks, its boss room none of its own); its spire's board past its stairs.
const ROOF: Dictionary = {
	"name_key": &"TIER_NAME_ROOF", "source": &"tier:2", "routes": T2_ROUTES, "base": false, "boss": ROOF_BOSS,
	"board_stairs": &"STAIRS", "board_rooms": &"ROOF",
	"board_noise": {&"ROOF": &"ROOF"}, "board_more": {},
	"reach": "t4", "killer": "", "decrees": [], "decrees_apart": true, "auditor": Roles.NOMENKLATURA,
	"house_paths": T2_HOUSE_PATHS, "postal": false, "machines": false, "vent_roles": true,
	"music": 2, "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2",
	"force": 0, "vent_force": 0, "heavy": Roles.LOADER, "heavy_cramped": Roles.LOADER, "mass": Roles.SHOCK,
	"boss_stage": Tiers.STAIRS,
	"pools": T4_POOLS, "first": T2_FIRST, "prefix": "t4_", "dress": PALACE_DRESS,
}

## The registry of the bosses given levels at run time (give_boss), by level: a level given one has it in place of
## its row's.
static var _boss_registry: Dictionary[int, BossDef] = {}

## The level: a tier 1..Tiers.MOST, or the roof's (Tiers.roof_level).
var level: int
## The roof's level (rules §8ф.8).
var roof: bool
## The key of its name in the strings table (§8с.8); &"" for none (tier 1).
var name_key: StringName
## The source of its numbers' modifiers on the enemies (Tiers.apply_numbers); &"" for none (tier 1).
var source: StringName
## Its paths' keys in place of tier 1's (§8с.3, TierPlan.route_key); {} on tier 1.
var routes: Dictionary
## The roles its force gives out (Roles.of_tier); none on the roof.
var roles: Array[StringName] = []
## The run's first tier (§8а, before §8с): its plan by TierPlan's own tier/* knobs and seeds with no tier in them,
## its soft start (§8ят), its numbers unscaled; no stairs before it, no worker, no path drawn off its vents.
var base: bool
## Its boss (BOSSES' row by the level's "boss", or the one given it: give_boss): its room, arena, sign, board, track.
var boss: BossDef
## Its notices' sets (§8р.1, LedBoard): on its stairs (room 0; &"" none), in its other rooms (its boss's: BossDef.board).
var board_stairs: StringName
var board_rooms: StringName
## §8яу.37: the set of the false lines (LED_PSY_<SET>_N) its boards of a set show; a set not in it the house's (T1).
var board_noise: Dictionary[StringName, StringName] = {}
## §8р.1: a set's lines after its own LED_<SET>_N - a key pattern (%d from 1: tier 2's plan boards' BOARD_PLAN_N).
var board_more: Dictionary[StringName, String] = {}
## How far a run that ended on it went (MetaStore's "reach", ShelterTalks); tier 1's boss room "trio".
var reach: String
## The killer's kind for an enemy of its own (ShelterTalks): "works" tier 2's; "" nobody; tier 1 (base) names the
## role.
var killer: String
## Its own decrees, the plan laying t<N>/decrees of them (§8яэ.3 tier 3's five; tier 4's the old six, their
## roles the palace's: TierForce.heavy, TierForce.mass); [] every open one, decree/per_tier of them.
var decrees: Array[StringName] = []
## §8ям.1: no two decrees in a row, never its first fighting room; false on tier 3 (§8яэ.3: any ordinary room).
var decrees_apart: bool
## The heavy an audit calls when the room has none of its own (§8яэ); the Nomenklatura man's the office's.
var auditor: StringName
## §8ц.8: the house's keys' tails of its paths (HOUSE_PATH_*); a path not in it its own name.
var house_paths: Dictionary
## Tier 3's «Пневмопочта»: its rooms take the post's things (PostalRooms.lay).
var postal: bool
## §8с.5, §8т.2: its fighting rooms lay the machines (Workshops.lay) and stand the fused by them.
var machines: bool
## Its vents' rooms get the room's roles (§8яэ.1: _workshop_roles); tier 2's vents tier 1's tables (§8яв.2г).
var vent_roles: bool
## The tier whose fight tracks it plays (§13.11: MusicVariants.of_tier, 1..3; tier 4 tier 3's till its own music).
var music: int = 1
## Its small rooms (the event room, the crowding's places) are the workshops' (§8с.4, t2_): from tier 2.
var workshop_rooms: bool = false
## The knob of the chance an augment of its choice comes overclocked (§8яу.5).
var overclock_chance: StringName = &"aug/overclock_t1"
## §8а.7, §8с.3, §8яэ.1: its fighting rooms' places by path (ids of RoomTemplates; RoomTemplates.tier_pool).
var pools: Dictionary[StringName, Array] = {}
## The place a path gives first while it is free (RoomTemplates.tier_first); a path not in it none.
var first: Dictionary[StringName, StringName] = {}
## The prefix of its places' ids (§8с.4 "t2_", "t3_", "t4_"; RoomTemplates.T*_PREFIX); "" tier 1.
var prefix: String = ""
## The script of its places' dress (TierDress: their floor, doors, hazards, light, background); "" the house's own.
## A place is dressed by the tier its id is of (dress_of_place): tier 2's ducts on tier 4 as tier 2's.
var dress: String = ""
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


## Level `level` from `row` (TABLE's or ROOF).
static func from_row(at: int, is_roof: bool, row: Dictionary) -> TierDef:
	var out := TierDef.new()
	out.level = at
	out.roof = is_roof
	out.name_key = row["name_key"]
	out.source = row["source"]
	out.routes = row["routes"]
	out.base = row["base"]
	if _boss_registry.has(at):
		out.boss = _boss_registry[at]
	else:
		var boss_id: StringName = row["boss"]
		out.boss = boss_def(boss_id)
	out.board_stairs = row["board_stairs"]
	out.board_rooms = row["board_rooms"]
	var noise: Dictionary = row["board_noise"]
	out.board_noise.assign(noise)
	var more: Dictionary = row["board_more"]
	out.board_more.assign(more)
	out.reach = row["reach"]
	out.killer = row["killer"]
	var listed: Array = row["decrees"]
	out.decrees.assign(listed)
	out.decrees_apart = row["decrees_apart"]
	out.auditor = row["auditor"]
	out.house_paths = row["house_paths"]
	out.postal = row["postal"]
	out.machines = row["machines"]
	out.vent_roles = row["vent_roles"]
	out.music = row["music"]
	out.workshop_rooms = row["workshop_rooms"]
	out.overclock_chance = row["overclock_chance"]
	out.force = row["force"]
	out.vent_force = row["vent_force"]
	out.heavy = row["heavy"]
	out.heavy_cramped = row["heavy_cramped"]
	out.mass = row["mass"]
	out.boss_stage = row["boss_stage"]
	var places: Dictionary = row["pools"]
	out.pools.assign(places)
	var firsts: Dictionary = row["first"]
	out.first.assign(firsts)
	out.prefix = row["prefix"]
	out.dress = row["dress"]
	return out


## The boss of row `id` of BOSSES (a new one each call); null, with an error, for none.
static func boss_def(id: StringName) -> BossDef:
	if not BOSSES.has(id):
		push_error("TierDef: no boss %s" % id)
		return null
	return BossDef.from_row(BOSSES[id])


## The extension point of a new boss (docs/engineering.md §14 П4): level `at` (Tiers.def's level) has `given` in place
## of its row's from now on; take_boss gives the row's back.
static func give_boss(at: int, given: BossDef) -> void:
	_boss_registry[at] = given


static func take_boss(at: int) -> void:
	_boss_registry.erase(at)


## The false lines' set of the boards of `board_set` (board_noise of the level it is a set of); &"" the house's.
static func noise_of(board_set: StringName) -> StringName:
	for row: Dictionary in TABLE.values() + [ROOF]:
		var noise: Dictionary = row["board_noise"]
		if noise.has(board_set):
			return noise[board_set]
	return &""


## The key pattern of `board_set`'s lines after its own (board_more); "" none.
static func more_of(board_set: StringName) -> String:
	for row: Dictionary in TABLE.values() + [ROOF]:
		var more: Dictionary = row["board_more"]
		if more.has(board_set):
			return more[board_set]
	return ""


## The dress of the place `id` (TierDress): of the tier whose places' prefix its id begins with, else tier 1's.
static func dress_of_place(id: StringName) -> String:
	for at: int in TABLE:
		var place_prefix: String = TABLE[at]["prefix"]
		if not place_prefix.is_empty() and String(id).begins_with(place_prefix):
			return TABLE[at]["dress"]
	return TABLE[1]["dress"]


## The tier whose composer gives out the roles of a fighting room on `path` (0: none).
func force_of(path: StringName) -> int:
	return vent_force if path == Tiers.VENT else force


## Its number `name` (Tiers.knob: t<level>/<name>, then the tiers below).
func knob(name: String) -> float:
	return Tiers.knob(name, level)


## What it multiplies enemy key `key` by (Tiers.scale_of).
func scale_of(key: StringName) -> float:
	return Tiers.scale_of(key, level)
