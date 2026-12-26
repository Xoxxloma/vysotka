## One level of the run as data (docs/engineering.md §2.3, §14 П4, Tiers.def): its name, its numbers' source, its
## paths' keys, the roles its force gives out, its numbers, and what the run does on it - its boss, its boards, its
## decrees, its machines, its composers, its music. The levels' rows are TABLE (tiers 1..Tiers.MOST) and ROOF; a row
## names other content by id or path (its boss, its composers' scripts, its fights' tracks), never by a tier's number.
## from_row() checks a row's keys (KEYS): one missing or one more is no level.
class_name TierDef
extends RefCounted

## The bosses of the levels (`boss`, a row of BOSSES): the Trio (§8а.12), the Brigade (§8у), the Kadrovik (§8яэ.4),
## the Conductor (docs/tasks/121_conductor_rework.md), the roof's core (§8ф); the run's summary names them so.
const TRIO := &"trio"
const BRIGADE := &"brigade"
const KADROVIK := &"kadrovik"
const CONDUCTOR := &"conductor"
const ROOF_BOSS := &"roof"
## The Trio's shares of her health (§8яю.2): before the first win over her, after it, at her tier's alarm 1.
const TUNING: Dictionary[StringName, float] = {
	&"alarm/first_trio": 0.7,
	&"alarm/second_trio": 0.85,
	&"alarm/trio_1": 1.0,
}
## The bosses as data (BossDef.from_row, docs/engineering.md §14 П4, П11), by id: a level's row names its boss's.
## `hp_key` the knob of its health, grown with its level, `hp_shares` its own first steps of it (§8яю.2: the Trio's).
## Their scripts and scenes by path (BossDef); the arenas are RoomTemplates' ids (§8а.12 her lobby, §8у.9 the
## Brigade's assembly hall, §8яэ.4 the Kadrovik's hall, tier4.md §1.19 the Conductor's stage, §8ф.2 the roof); the sign
## over a boss's door (§8с.1, §8яэ.2: "" the Trio's three lines), its room's notices' set (§8р.1), its room's own
## track (§13.11: MusicDirector's; &"" the tier's first; its room may play none: BossRoom.track), its trophies
## (§8щ.1, ModuleDb.TROPHY_ROWS), what the house answers its last fight with (§8ц.1-2: the attack
## that hurt him most, its flag; the Trio beaten, no flag - BossDef.house_key).
const BOSSES: Dictionary[StringName, Dictionary] = {
	TRIO: {
		"id": TRIO, "name_key": &"NAME_TRIO", "role": &"boss", "hp_key": &"boss/hp", "scene": "res://enemies/boss.tscn",
		"room": "res://run/bosses/trio_room.gd", "arena": &"boss_lobby", "intro": "res://story/boss_intro.gd",
		"track": &"trio_boss", "board": &"BOSS1", "sign_key": &"",
		"trophies": [&"thermo_loop", &"ram_drive", &"watch_code", &"desync"],
		"hp_shares": [&"alarm/first_trio", &"alarm/second_trio", &"alarm/trio_1"],
		"house_key": "", "house_field": "head", "house_line": &"HOUSE_BOSS1",
		"lines": {
			BossDef.AFTER_LOSS: "BOSS_AFTER_LOSS_{mark}_%d", BossDef.AFTER_WIN: "BOSS_REMEMBER_{mark}_%d",
			BossDef.KILL: "BOSS_KILL_{mark}_%d",
		},
		"note": 45, "note_line": &"BOSS_INTRO_WARDEN_NOTE", "note_mark": &"warden",
	},
	BRIGADE: {
		"id": BRIGADE, "name_key": &"HUD_BRIGADE", "role": &"brigade", "hp_key": &"t2boss/hp", "scene": "res://enemies/brigade.tscn",
		"room": "res://run/bosses/brigade_room.gd", "arena": &"brigade_hall", "intro": "res://story/brigade_intro.gd",
		"track": &"brigade_boss", "board": &"BOSS2", "sign_key": &"ROUTE_T2_BOSS",
		"trophies": [&"coupling", &"counter_plan", &"smoke_break", &"hot_shop"],
		"house_key": "brigade_form", "house_field": "form", "house_line": &"HOUSE_BOSS2",
		"lines": {
			BossDef.AFTER_LOSS: "BOSS2_AFTER_LOSS_%d", BossDef.AFTER_WIN: "BOSS2_AFTER_WIN_%d", BossDef.KILL: "BOSS2_KILL_%d",
		},
		"note": 46, "note_line": &"BOSS2_INTRO_NOTE",
	},
	KADROVIK: {
		"id": KADROVIK, "name_key": &"KADR_BAR", "role": &"kadr", "hp_key": &"kadr/hp", "scene": "res://enemies/kadrovik.tscn",
		"room": "res://run/bosses/kadrovik_room.gd", "arena": &"t3_boss_hall", "intro": "", "track": &"kadrovik_boss",
		"board": &"BOSS3", "sign_key": &"ROUTE_T3_BOSS",
		"trophies": [&"flourish", &"rubber_stamp", &"penalty", &"personal_file"],
		"house_key": "kadrovik_attack", "house_field": "attack", "house_line": &"HOUSE_BOSS3",
		"lines": {
			BossDef.AFTER_LOSS: "KADR_AFTER_LOSS_%d", BossDef.AFTER_WIN: "KADR_AFTER_WIN_%d", BossDef.KILL: "KADR_KILL_%d",
		},
		"note": 47, "note_line": &"KADR_NOTE",
	},
	CONDUCTOR: {
		"id": CONDUCTOR, "name_key": &"CONDUCTOR_BAR", "role": &"conductor", "hp_key": &"conductor/hp",
		"scene": "res://enemies/conductor.tscn", "room": "res://run/bosses/conductor_room.gd",
		"arena": &"t4_boss_stage", "intro": "", "track": &"conductor_boss", "board": &"BOSS4",
		"sign_key": &"ROUTE_T4_BOSS", "trophies": [&"extra_arms", &"kettledrums", &"mark", &"six_batons"],
		"house_key": "conductor_attack", "house_field": "attack", "house_line": &"HOUSE_BOSS4",
		"lines": {
			BossDef.AFTER_LOSS: "CONDUCTOR_MEET_LOST_%d", BossDef.AFTER_WIN: "CONDUCTOR_MEET_WON_%d",
			BossDef.KILL: "CONDUCTOR_KILL_%d",
		},
		"note": 48, "note_line": &"CONDUCTOR_NOTE",
	},
	ROOF_BOSS: {
		"id": ROOF_BOSS, "name_key": &"CARD_CORE_TITLE", "role": &"house_core", "hp_key": &"roof/core_hp",
		"scene": "res://enemies/house_core.tscn",
		"room": "res://run/bosses/roof_room.gd", "arena": &"roof", "intro": "res://story/roof_intro.gd", "track": &"",
		"board": &"ROOF", "sign_key": &"ROUTE_T2_BOSS", "trophies": [],
		"house_key": "", "house_field": "", "house_line": &"",
	},
}

## Tier 2's paths' keys (§8с.3), the roof's too; tier 3's (§8яэ.1) and tier 4's (tier4.md §1.0) their own.
const T2_ROUTES: Dictionary = {"ROUTE_STAIRS": "ROUTE_T2_WORKSHOP", "ROUTE_VENT": "ROUTE_T2_CABLE", "ROUTE_FLATS": "ROUTE_T2_STORE"}
## §8ц.8: the house's keys of tier 2's paths (HOUSE_PATH_T2_*, HOUSE_DOOR_T2_*: §8с.9 the record's names of them),
## tier 3's and the roof's too; tier 4's its own.
const T2_HOUSE_PATHS: Dictionary = {&"stairs": "T2_WORKSHOP", &"vent": "T2_CABLE", &"flats": "T2_STORE"}


## The dresses of tier 2's, 3's and 4's places (TierDress: their floor, doors, hazards, light, background).
const WORKS_DRESS := "res://art/works_look.gd"
const OFFICE_DRESS := "res://art/office_look.gd"
const PALACE_DRESS := "res://art/palace_look.gd"
## The dresses of tier 3's and 4's ways behind the walls (path_dress): tier 2's forms, laid by rooms/service_ways.gd.
const POSTAL_DRESS := "res://art/postal_look.gd"
const BACKSTAGE_DRESS := "res://art/backstage_look.gd"
## The composers of tier 3's and 4's fighting rooms (TierComposer's scripts: TierForce.composer_of).
const OFFICE_FORCE := "res://run/office_force.gd"
const PALACE_FORCE := "res://run/palace_force.gd"
## The archive's notes a level's cleared rooms give (§8ч.1, Archive.next_note), a tier's its own: a new note is its
## number in its tier's list and its rows NOTE_<N>_TITLE and _TEXT in strings.csv - the archive counts them by these. The note about a
## tier's boss is its boss's (BossDef.note) and joins them in from_row.
const HOUSE_NOTES: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const WORKS_NOTES: Array[int] = [11, 12, 13, 14, 15, 16, 17, 18, 19, 20]
const OFFICE_NOTES: Array[int] = [25, 26, 27, 28, 29, 30, 31, 32, 33, 34]
const PALACE_NOTES: Array[int] = [35, 36, 37, 38, 39, 40, 41, 42, 43, 44]

## §8ям.1: the two sets of decrees, each shared by two tiers - the house's (1-2) and the institution's (3-4). A run
## draws none of a set again till all of it has been (TierPlan.lay_decrees, RunState.decrees_had).
const HOUSE_DECREES: Array[StringName] = [&"capital", &"crowding", &"flood", &"roulette", &"jog", &"heavy"]
const OFFICE_DECREES: Array[StringName] = [&"appointment", &"audit", &"silence", &"rush", &"overtime", &"duty"]

## The keys of a level's row, each once (from_row; the fields below).
const KEYS: Array[String] = [
	"name_key", "source", "routes", "base", "boss", "board_stairs", "board_rooms", "board_noise", "board_more", "reach",
	"killer", "notes", "decrees", "decrees_own_count", "decrees_apart", "auditor", "house_paths", "machines",
	"vent_roles", "music", "workshop_rooms", "overclock_chance", "card_cap", "risk_cards", "force", "vent_force", "heavy", "heavy_cramped", "mass",
	"pools", "first", "prefix", "dress", "path_dress", "alarm_base", "reality",
]
## The keys the roof takes from the top tier's row (TABLE's last), none of its own (ROOF has all the others): it stands
## on that tier's floor - its places, the first of them, their prefix and dress, its notes, its alarm's base (§8яю.2) -
## and a run ended there reached it.
const FROM_TOP: Array[String] = ["reach", "notes", "pools", "first", "prefix", "dress", "path_dress", "alarm_base"]

## The levels' rows by tier; the keys are the fields below.
const TABLE: Dictionary[int, Dictionary] = {
	1: {
		"name_key": &"", "source": &"", "routes": {}, "base": true, "boss": TRIO,
		"board_stairs": &"", "board_rooms": &"T1", "board_noise": {}, "board_more": {}, "reach": "t1", "killer": "",
		"notes": HOUSE_NOTES, "decrees": HOUSE_DECREES, "decrees_own_count": false,
		"decrees_apart": true, "auditor": Roles.BRUTE, "house_paths": {},
		"machines": false, "vent_roles": false,
		"music": &"tier1_fight", "workshop_rooms": false, "overclock_chance": &"aug/overclock_t1", "card_cap": &"level/tier1_cap", "risk_cards": &"level/tier1_risk_cards",
		"force": "", "vent_force": "", "heavy": Roles.BRUTE, "heavy_cramped": Roles.BRUTE, "mass": Roles.CREEP,
		"pools": {
			&"stairs": [&"corridor_t", &"gallery_v2", &"corridor_l", &"wide_corridor"],
			&"vent": [&"vent_ducts", &"vent_box", &"tech_floor"],
			&"flats": [&"kitchen_v2", &"pillar_hall_v2", &"corridor_kitchen"],
		},
		"first": {&"vent": &"vent_ducts"}, "prefix": "", "dress": "", "path_dress": {}, "alarm_base": 0,
		"reality": {
			&"stairs": [&"real_drip", &"real_jacket", &"real_days"],
			&"vent": [&"real_van_door", &"real_notebook", &"real_days"],
			&"flats": [&"real_drip", &"real_seat", &"real_jacket", &"real_days"],
		},
	},
	2: {
		"name_key": &"TIER_NAME_2", "source": &"tier:2", "routes": T2_ROUTES, "base": false, "boss": BRIGADE,
		"board_stairs": &"STAIRS", "board_rooms": &"T2",
		"board_noise": {&"T2": &"T2", &"BOSS2": &"T2"}, "board_more": {&"T2": "BOARD_PLAN_%d"},
		"reach": "t2", "killer": "works", "notes": WORKS_NOTES,
		"decrees": HOUSE_DECREES, "decrees_own_count": false,
		"decrees_apart": true, "auditor": Roles.LOADER,
		"house_paths": T2_HOUSE_PATHS, "machines": true, "vent_roles": false,
		"music": &"tier2_fight", "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2", "card_cap": &"", "risk_cards": &"",
		"force": "", "vent_force": "", "heavy": Roles.LOADER, "heavy_cramped": Roles.LOADER, "mass": Roles.SHOCK,
		"pools": {
			&"stairs": [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room"],
			&"vent": [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"],
			&"flats": [&"t2_corridor_t", &"t2_corridor_l", &"t2_cable_corridor", &"t2_gallery_v2", &"t2_dormitory", &"t2_sewing_hall"],
		},
		"first": {&"vent": &"t2_cable_tunnel"}, "prefix": "t2_", "dress": WORKS_DRESS, "path_dress": {}, "alarm_base": 1,
		"reality": {
			&"stairs": [&"real_wheel", &"real_tyre", &"real_jacket"],
			&"vent": [&"real_van_door", &"real_tyre"],
			&"flats": [&"real_wheel", &"real_tyre", &"real_jacket", &"real_van_front"],
		},
	},
	3: {
		"name_key": &"TIER_NAME_3", "source": &"tier:3", "base": false, "boss": KADROVIK,
		"routes": {"ROUTE_STAIRS": "ROUTE_T3_DEPT", "ROUTE_VENT": "ROUTE_T3_TUBE", "ROUTE_FLATS": "ROUTE_T3_ARCHIVE"},
		"board_stairs": &"T3_STAIRS", "board_rooms": &"T3_OFFICE", "board_noise": {}, "board_more": {}, "reach": "t3", "killer": "",
		"notes": OFFICE_NOTES, "decrees": OFFICE_DECREES,
		"decrees_own_count": true, "decrees_apart": false,
		"auditor": Roles.NOMENKLATURA, "house_paths": T2_HOUSE_PATHS, "machines": false, "vent_roles": true,
		"music": &"tier3_fight", "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2", "card_cap": &"", "risk_cards": &"",
		"force": OFFICE_FORCE, "vent_force": "", "heavy": Roles.LOADER, "heavy_cramped": Roles.LOADER, "mass": Roles.DEPARTMENT,
		"pools": {
			&"stairs": [&"t3_dept_hall", &"t3_reception", &"t3_meeting_hall"],
			&"vent": [&"t3_cable_tunnel", &"t3_vent_box", &"t3_tech_floor"],
			&"flats": [&"t3_archive", &"t3_corridor_t", &"t3_corridor_l"],
		},
		"first": {&"vent": &"t3_cable_tunnel"}, "prefix": "t3_", "dress": OFFICE_DRESS, "path_dress": {&"vent": POSTAL_DRESS}, "alarm_base": 2,
		"reality": {
			&"stairs": [&"real_seat", &"real_notebook", &"real_days"],
			&"vent": [&"real_van_door", &"real_tyre"],
			&"flats": [&"real_notebook", &"real_drip", &"real_days"],
		},
	},
	4: {
		"name_key": &"TIER_NAME_4", "source": &"tier:4", "base": false, "boss": CONDUCTOR,
		"routes": {"ROUTE_STAIRS": "ROUTE_T4_THEATRE", "ROUTE_VENT": "ROUTE_T4_BACKSTAGE", "ROUTE_FLATS": "ROUTE_T4_PARADE"},
		"board_stairs": &"T4_STAIRS", "board_rooms": &"T4_HALL", "board_noise": {}, "board_more": {}, "reach": "t4", "killer": "",
		"notes": PALACE_NOTES, "decrees": OFFICE_DECREES,
		"decrees_own_count": true, "decrees_apart": false,
		"auditor": Roles.VIOLIN, "house_paths": {&"stairs": "T4_THEATRE", &"vent": "T4_BACKSTAGE", &"flats": "T4_PARADE"},
		"machines": false, "vent_roles": true,
		"music": &"tier4_fight", "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2", "card_cap": &"", "risk_cards": &"",
		"force": PALACE_FORCE, "vent_force": OFFICE_FORCE, "heavy": Roles.NOMENKLATURA, "heavy_cramped": Roles.DEPARTMENT, "mass": Roles.CORPS,
		"pools": {
			&"stairs": [&"t4_pillar_hall_v2", &"t4_auditorium", &"t4_courtyard"],
			&"vent": [&"t4_cable_tunnel", &"t4_vent_box", &"t4_tech_floor"],
			&"flats": [&"t4_gallery_v2", &"t4_corridor_t", &"t4_corridor_l"],
		},
		"first": {&"vent": &"t4_cable_tunnel"}, "prefix": "t4_", "dress": PALACE_DRESS, "path_dress": {&"vent": BACKSTAGE_DRESS}, "alarm_base": 3,
		"reality": {
			&"stairs": [&"real_seat", &"real_jacket", &"real_van_front"],
			&"vent": [&"real_van_door", &"real_wheel"],
			&"flats": [&"real_drip", &"real_tyre", &"real_van_front"],
		},
	},
}
## The roof's row (§8ф): tier 2's balance, paths' keys, sign and music (§13.11: a level past the tiers plays tier 2's
## tracks, its boss room none of its own); its spire's board past its stairs; no decrees (no fighting room). Its
## places are the top tier's (FROM_TOP: from_row reads them there).
const ROOF: Dictionary = {
	"name_key": &"TIER_NAME_ROOF", "source": &"tier:2", "routes": T2_ROUTES, "base": false, "boss": ROOF_BOSS,
	"board_stairs": &"STAIRS", "board_rooms": &"ROOF",
	"board_noise": {&"ROOF": &"ROOF"}, "board_more": {},
	"killer": "", "decrees": [], "decrees_own_count": false, "decrees_apart": true,
	"auditor": Roles.NOMENKLATURA, "house_paths": T2_HOUSE_PATHS, "machines": false, "vent_roles": true,
	"music": &"tier2_fight", "workshop_rooms": true, "overclock_chance": &"aug/overclock_t2", "card_cap": &"", "risk_cards": &"",
	"force": "", "vent_force": "", "heavy": Roles.LOADER, "heavy_cramped": Roles.LOADER, "mass": Roles.SHOCK,
	"reality": {},
}

## The tier whose force the roof's core calls up (§8ф: the workshops' workers).
const ROOF_FORCE := 2

## The registry of the bosses given levels at run time (give_boss), by level: a level given one has it in place of
## its row's.
static var _boss_registry: Dictionary[int, BossDef] = {}
## The registry of the decrees given levels at run time (give_decree), by level: their scripts' paths (a decree's id
## its file's name), open beside the row's own.
static var _decree_registry: Dictionary[int, PackedStringArray] = {}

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
## The archive's notes its cleared rooms give (§8ч.1, Archive.next_note), the one about its boss among them.
var notes: Array[int] = []
## The decrees open on it - the plan lays them, Decree.open_on (§8ям.1: HOUSE_DECREES or OFFICE_DECREES); [] none.
var decrees: Array[StringName] = []
## The plan lays its own number of them, t<N>/decrees (Tiers.knob; §8яэ.3 tier 3, tier 4); false decree/per_tier.
var decrees_own_count: bool = false
## §8ям.1: no two decrees in a row, never its first fighting room; false on tier 3 (§8яэ.3: any ordinary room).
var decrees_apart: bool
## The elite an audit calls when the room has none of its own (§8яэ); the Nomenklatura man's the office's.
var auditor: StringName
## §8ц.8: the house's keys' tails of its paths (HOUSE_PATH_*); a path not in it its own name.
var house_paths: Dictionary
## §8с.5, §8т.2: its fighting rooms lay the machines (Workshops.lay) and stand the fused by them.
var machines: bool
## Its vents' rooms get the room's roles (§8яэ.1: _workshop_roles); tier 2's vents tier 1's tables (§8яв.2г).
var vent_roles: bool
## The first track of the fights' tracks it plays (§13.11: MusicVariants' set of it; the roof tier 2's).
var music: StringName = &"tier1_fight"
## Its small rooms (the event room, the crowding's places) are the workshops' (§8с.4, t2_): from tier 2.
var workshop_rooms: bool = false
## The knob of the chance an augment of its choice comes overclocked (§8яу.5).
var overclock_chance: StringName = &"aug/overclock_t1"
## §8яь.3: the knob of the level its choices bring a card or an augment to at most (CardLevels.tier_cap); &"" no limit
## of its own.
var card_cap: StringName = &""
## §8яь.3: the knob of the cards more its risky rooms' choices have; &"" - none (they bring a card a level higher).
var risk_cards: StringName = &""
## §8а.7, §8с.3, §8яэ.1: its fighting rooms' places by path (ids of RoomTemplates; RoomTemplates.tier_pool).
var pools: Dictionary[StringName, Array] = {}
## The place a path gives first while it is free (RoomTemplates.tier_first); a path not in it none.
var first: Dictionary[StringName, StringName] = {}
## The prefix of its places' ids (§8с.4 "t2_", "t3_", "t4_"; RoomTemplates.T*_PREFIX); "" tier 1.
var prefix: String = ""
## The script of its places' dress (TierDress: their floor, doors, hazards, light, background); "" the house's own.
## A place is dressed by the tier its id is of (dress_of_place).
var dress: String = ""
## By path: the dress of the places of its pool in place of the tier's (the ways behind the walls); {} - none.
var path_dress: Dictionary = {}
## The script of the composer (TierComposer: OFFICE_FORCE, PALACE_FORCE) that gives its fighting rooms their roles,
## on its paths but the vents and on the vents (§8ях.3: tier 3's «Пневмопочта» keeps tier 2's workers; tier 4's
## «Изнанка» the institution's residents); "" - the rows as tier 1's tables and tier 2's workers made them.
var force: String = ""
var vent_force: String = ""
## The tier whose force fights on it (brings()): its own; the roof's ROOF_FORCE.
var force_tier: int = 0
## Its heavy (Тяжёлое решение, §8ям.12а) and the heavy where the floor is not open (OfficeForce.open_floor).
var heavy: StringName = Roles.BRUTE
var heavy_cramped: StringName = Roles.BRUTE
## Its mass (Уплотнение's tenants, the ones «Тишина в зале» calls).
var mass: StringName = Roles.CREEP
## §8н.11: the things of the real world its rooms may take by path (kits, REALITY_THINGS); {} none.
var reality: Dictionary[StringName, Array] = {}
## §8яю.2: the rungs of the enemies' growth it stands on with no alarm of its own (the roof the top tier's).
var alarm_base: int = 0
## The tier whose alarm it stands on (its own; the roof's the top tier's).
var alarm_tier: int = 0


## Level `at` from `row` (TABLE's, or ROOF with `is_roof`: the top tier's FROM_TOP keys under it); null, with an
## error, for a row missing a key or holding one more (row_errors).
static func from_row(at: int, is_roof: bool, row: Dictionary) -> TierDef:
	var wrong := row_errors(row, is_roof)
	if not wrong.is_empty():
		push_error("TierDef %d: %s" % [at, ", ".join(wrong)])
		return null
	var full := row
	if is_roof:
		full = row.duplicate()
		for key: String in FROM_TOP:
			full[key] = TABLE[Tiers.MOST][key]
	var out := TierDef.new()
	out.level = at
	out.roof = is_roof
	out.name_key = full["name_key"]
	out.source = full["source"]
	out.routes = full["routes"]
	out.base = full["base"]
	var boss_id: StringName = full["boss"]
	out.boss = _boss_registry[at] if _boss_registry.has(at) else boss_def(boss_id)
	out.board_stairs = full["board_stairs"]
	out.board_rooms = full["board_rooms"]
	out.board_noise.assign(full["board_noise"] as Dictionary)
	out.board_more.assign(full["board_more"] as Dictionary)
	out.reach = full["reach"]
	out.killer = full["killer"]
	out.notes.assign(full["notes"] as Array)
	if out.boss.note != 0:
		out.notes.append(out.boss.note)
	out.decrees.assign(full["decrees"] as Array)
	var given: PackedStringArray = _decree_registry.get(at, PackedStringArray())
	for path in given:
		if not out.decrees.has(_decree_id(path)):
			out.decrees.append(_decree_id(path))
	out.decrees_own_count = full["decrees_own_count"]
	out.decrees_apart = full["decrees_apart"]
	out.auditor = full["auditor"]
	out.house_paths = full["house_paths"]
	out.machines = full["machines"]
	out.vent_roles = full["vent_roles"]
	out.music = full["music"]
	out.workshop_rooms = full["workshop_rooms"]
	out.overclock_chance = full["overclock_chance"]
	out.card_cap = full["card_cap"]
	out.risk_cards = full["risk_cards"]
	out.force = full["force"]
	out.vent_force = full["vent_force"]
	out.force_tier = ROOF_FORCE if is_roof else at
	out.heavy = full["heavy"]
	out.heavy_cramped = full["heavy_cramped"]
	out.mass = full["mass"]
	out.pools.assign(full["pools"] as Dictionary)
	out.first.assign(full["first"] as Dictionary)
	out.prefix = full["prefix"]
	out.path_dress = full["path_dress"]
	out.dress = full["dress"]
	out.reality.assign(full["reality"] as Dictionary)
	out.alarm_base = full["alarm_base"]
	out.alarm_tier = Tiers.MOST if is_roof else at
	return out


## Its fights may bring a role of tier `of` (RoleDef.tier): its force's, the tier's below that one, one of no tier (0).
func brings(of: int) -> bool:
	return of == 0 or of == force_tier or of == force_tier - 1


## What is wrong with `row`'s keys: "missing <key>", "unknown <key>"; [] none. The roof's (`is_roof`) holds every key
## but FROM_TOP.
static func row_errors(row: Dictionary, is_roof: bool = false) -> PackedStringArray:
	var wrong := PackedStringArray()
	for key: String in KEYS:
		if not row.has(key) and not (is_roof and FROM_TOP.has(key)):
			wrong.append("missing %s" % key)
	for key: Variant in row:
		if not KEYS.has(str(key)) or (is_roof and FROM_TOP.has(str(key))):
			wrong.append("unknown %s" % key)
	return wrong


## The boss of row `id` of BOSSES (a new one each call); null, with an error, for none.
static func boss_def(id: StringName) -> BossDef:
	if not BOSSES.has(id):
		push_error("TierDef: no boss %s" % id)
		return null
	return BossDef.from_row(BOSSES[id])


## The boss of tier `at`'s row (the one given it first: give_boss), whatever the run's tiers and roof (the drum's
## trophies' slots: ModuleDb.slot_boss); null for a tier past TABLE.
static func tier_boss(at: int) -> BossDef:
	if _boss_registry.has(at):
		return _boss_registry[at]
	if not TABLE.has(at):
		return null
	var boss_id: StringName = TABLE[at]["boss"]
	return boss_def(boss_id)


## The id of tier `at`'s boss (the one given it first: give_boss); &"" for a tier past TABLE.
static func boss_id_at(at: int) -> StringName:
	if _boss_registry.has(at):
		return _boss_registry[at].id
	return TABLE[at]["boss"] if TABLE.has(at) else &""


## §8ц.8: the boss `id` of a tier within `top` (the tiers the run may go through and the player has reached);
## null for another or one past it.
static func boss_within(id: StringName, top: int) -> BossDef:
	for at: int in TABLE:
		if boss_id_at(at) == id:
			return tier_boss(at) if at <= top else null
	return null


## Every level's boss, tier 1's first, the roof's last (tier_boss: a given one in place of its row's).
static func bosses() -> Array[BossDef]:
	var out: Array[BossDef] = []
	for at: int in TABLE:
		out.append(tier_boss(at))
	out.append(boss_def(ROOF["boss"]))
	return out


## The extension point of a new boss (docs/engineering.md §14 П4): level `at` (Tiers.def's level) has `given` in place
## of its row's from now on; take_boss gives the row's back.
static func give_boss(at: int, given: BossDef) -> void:
	_boss_registry[at] = given


static func take_boss(at: int) -> void:
	_boss_registry.erase(at)


## The extension point of a new decree (docs/engineering.md §14 П4): level `at` (Tiers.def's level) has the decree of
## the script `path` open beside its row's from now on - its id the file's name, its order and bans in its file;
## take_decree takes it back.
static func give_decree(at: int, path: String) -> void:
	var given: PackedStringArray = _decree_registry.get(at, PackedStringArray())
	if not given.has(path):
		given.append(path)
	_decree_registry[at] = given


static func take_decree(at: int, path: String) -> void:
	var given: PackedStringArray = _decree_registry.get(at, PackedStringArray())
	given.erase(path)
	if given.is_empty():
		_decree_registry.erase(at)
	else:
		_decree_registry[at] = given


## The decrees of the game: every one open on a level (the rows' and the ones given: give_decree), each once.
static func decree_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Dictionary in TABLE.values() + [ROOF]:
		for id: StringName in row["decrees"]:
			if not out.has(id):
				out.append(id)
	for given: PackedStringArray in _decree_registry.values():
		for path in given:
			if not out.has(_decree_id(path)):
				out.append(_decree_id(path))
	return out


## The script's path of decree `id` given a level (give_decree); "" for one of the rows (its folder's file).
static func given_decree_path(id: StringName) -> String:
	for given: PackedStringArray in _decree_registry.values():
		for path in given:
			if _decree_id(path) == id:
				return path
	return ""


static func _decree_id(path: String) -> StringName:
	return StringName(path.get_file().get_basename())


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


## The dress of the place `id` (TierDress), its mirrored version's too: of the tier whose places' prefix its id begins
## with - its path's own when it is in that path's pool (path_dress) - else tier 1's.
static func dress_of_place(id: StringName) -> String:
	for at: int in TABLE:
		var place_prefix: String = TABLE[at]["prefix"]
		if not place_prefix.is_empty() and String(id).begins_with(place_prefix):
			var own: Dictionary = TABLE[at]["path_dress"]
			for path: StringName in own:
				if (TABLE[at]["pools"][path] as Array).any(func(place: StringName) -> bool: return String(id).begins_with(place)):
					return own[path]
			return TABLE[at]["dress"]
	return TABLE[1]["dress"]


## The script of the composer that gives out the roles of a fighting room on `path` ("": none).
func force_of(path: StringName) -> String:
	return vent_force if path == Tiers.VENT else force


## Its number `name` (Tiers.knob: t<level>/<name>, then the tiers below).
func knob(name: String) -> float:
	return Tiers.knob(name, level)


## What it multiplies enemy key `key` by (Tiers.scale_of).
func scale_of(key: StringName) -> float:
	return Tiers.scale_of(key, level)
