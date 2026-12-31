## A level as data (Tiers.def -> TierDef, docs/engineering.md §2.3): its name (§8с.8), its paths' keys (§8с.3),
## its roles (Roles), its numbers (§8с.6, §8яэ.1) and their source; what the run does on it names what the game
## has (its boards, its decrees, its signs, its heavy); the keys a tier scales named one by one, each a role's own.
extends TestCase

const SOURCE := &"test:tier_def"
const Contracts := preload("res://tests/stubs/contracts.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const SMALL := preload("res://rooms/small_rooms.gd")


func cleanup() -> void:
	Tiers.clear_numbers()
	Tuning.remove_modifiers(SOURCE)
	super()


## §8с.8 the tiers' names (the roof's its own); §8с.3 the paths' keys: tier 2's the workshop, the
## cable tunnel, the store (the roof's too), §8яэ.1 tier 3's «Отдел», «Пневмопочта», «Архив», tier4.md §1.0 tier
## 4's «Партер», «Изнанка», «Парадные».
const NAMES: Dictionary[int, StringName] = {1: &"TIER_NAME_1", 2: &"TIER_NAME_2", 3: &"TIER_NAME_3", 4: &"TIER_NAME_4"}
const ROUTE_TAILS: Dictionary[int, Array] = {
	2: ["T2_WORKSHOP", "T2_CABLE", "T2_STORE"], 3: ["T3_DEPT", "T3_TUBE", "T3_ARCHIVE"],
	4: ["T4_THEATRE", "T4_BACKSTAGE", "T4_PARADE"],
}


func test_each_level_is_its_tables() -> bool:
	for level: int in range(1, Tiers.levels() + 1):
		var def := Tiers.def(level)
		var roof := Tiers.is_roof(level)
		check_eq(def.level, level, "the level %d" % level)
		check_eq(def.roof, roof, "level %d: the roof or not" % level)
		check_eq(def.name_key, &"TIER_NAME_ROOF" if roof else NAMES[level], "level %d: its name's key" % level)
		var routes := {}
		var tails: Array = ROUTE_TAILS.get(2 if roof else level, [])
		for index in tails.size():
			routes[["ROUTE_STAIRS", "ROUTE_VENT", "ROUTE_FLATS"][index]] = "ROUTE_" + str(tails[index])
		check_eq(def.routes, routes, "level %d: its paths' keys" % level)
		check_eq(def.base, level == 1, "level %d: the run's first tier or not" % level)
		check_eq(def.roles, [] as Array[StringName] if roof else Roles.of_tier(level), "level %d: its roles" % level)
		for name: String in ["enemy_hp", "creep_hp", "enemy_dmg", "density", "fights", "forks"]:
			check_eq(def.knob(name), Tiers.knob(name, level), "level %d: its %s" % [level, name])
		for key: StringName in Tiers.enemy_keys():
			check_eq(def.scale_of(key), Tiers.scale_of(key, level), "level %d: %s" % [level, key])
	check_eq(Tiers.def(1).source, &"", "tier 1: no numbers of its own")
	return true


## Every place has a name of its own, the basement too (§8с.8), and no path is called as its tier or another's.
func test_each_place_has_a_name_of_its_own() -> bool:
	var names: Array[String] = [Strings.of(&"TIER_NAME_0")]
	for level: int in range(1, Tiers.levels() + 1):
		names.append(Tiers.name_of(level))
	for index in names.size():
		check(names[index] != "" and not names[index].begins_with("TIER_NAME"), "place %d has a name: «%s»" % [index, names[index]])
		check_eq(names.count(names[index]), 1, "«%s»: one place's" % names[index])
	for level: int in range(1, Tiers.levels() + 1):
		for path: StringName in Door.PATHS:
			var key := TierPlan.route_key(StringName("ROUTE_%s" % String(path).to_upper()), level)
			var way := Strings.of(key).get_slice(":", 0)
			check(way != String(key) and not names.has(way), "level %d: the way «%s» is no place's name" % [level, way])
	return true


## What the run does on a level names what the game has: its boards are LedBoard's sets (§8р.1), its decrees are
## decrees open on it (§8яэ.3), the sign over its boss's door a line of the strings table (tier 1's the
## Trio's lines), its paths' house lines too (§8ц.8), its heavy a role of the registry, its boss one the run's
## summary names, its places a pool on every path (§8а.7) with the first among them.
func test_a_levels_rows_name_what_the_game_has() -> bool:
	for level: int in range(1, Tiers.levels() + 1):
		var def := Tiers.def(level)
		var at := "level %d" % level
		for set_name: StringName in [def.boss.board, def.board_rooms]:
			check(not LedBoard.set_keys(set_name).is_empty(), "%s: the board's set %s" % [at, set_name])
		check(def.board_stairs == &"" if def.base else not LedBoard.set_keys(def.board_stairs).is_empty(), at + ": its stairs' set")
		for decree: StringName in def.decrees:
			check(Decree.in_order().has(decree) and Decree.open_on(level).has(decree), "%s: decree %s open on it" % [at, decree])
		var sign_key := def.boss.sign_key
		check(sign_key == &"" if def.base else Strings.of(sign_key) != String(sign_key), at + ": its boss's sign")
		for path: StringName in def.house_paths:
			check(Tiers.PATHS.has(path), "%s: %s a path" % [at, path])
			var line := StringName("HOUSE_PATH_" + str(def.house_paths[path]))
			check(Strings.of(line) != String(line), "%s: the house's line %s" % [at, line])
		check(Roles.of(def.auditor) != null and Roles.of(def.heavy) != null, at + ": its auditor and its heavy roles")
		check([TierDef.TRIO, TierDef.BRIGADE, TierDef.KADROVIK, TierDef.CONDUCTOR, TierDef.ROOF_BOSS].has(def.boss.id), at + ": its boss")
		check(def.prefix == "" if def.base else ["t2_", "t3_", "t4_"].has(def.prefix), at + ": its places' prefix")
		for path: StringName in Tiers.PATHS:
			var pool: Array = def.pools.get(path, [])
			var first: StringName = def.first.get(path, &"")
			check(not pool.is_empty(), "%s: places on %s" % [at, path])
			check(first == &"" or pool.has(first), "%s: the first place on %s one of its pool" % [at, path])
	for level: int in [3, 4]:
		check_eq(Tiers.def(level).decrees_apart, false, "§8яэ.3: tier %d's decrees any ordinary room" % level)
	for level: int in [1, 2]:
		check_eq(Tiers.def(level).decrees_apart, true, "§8ям.1: tier %d's apart" % level)
	return true


## Each boss is one BossDef row (docs/engineering.md §14 П4, П11): its keys checked, its room's rules a BossRoom
## script, its body's scene there its trophies the drum's trophies of that boss (§8щ.1).
func test_each_boss_is_a_def_with_its_room() -> bool:
	for id: StringName in TierDef.BOSSES:
		var row: Dictionary = TierDef.BOSSES[id]
		check(BossDef.row_errors(row).is_empty(), "%s: a BossDef's keys: %s" % [id, BossDef.row_errors(row)])
		var boss := TierDef.boss_def(id)
		if boss == null:
			continue
		check_eq(boss.id, id, "%s: its id" % id)
		check_eq(boss.hp_key == &"", boss.role == &"", "%s: a body has a health its level grows (§8яю.2)" % id)
		var script := load(boss.room) as GDScript if ResourceLoader.exists(boss.room) else null
		check(script != null and script.new() is BossRoom, "%s: its room's rules a BossRoom (%s)" % [id, boss.room])
		check(boss.scene == "" if boss.role == &"" else ResourceLoader.exists(boss.scene), "%s: its body's scene" % id)
		check_eq(boss.trophies, ModuleDb.trophy_ids(id), "%s: its trophies the drum's" % id)
	return true


## Tiers.apply_numbers lays a tier's multipliers under its def's source: taking that source off takes them off.
func test_a_tiers_numbers_come_under_its_source() -> bool:
	for level: int in range(2, Tiers.levels() + 1):
		Tiers.apply_numbers(level)
		check(Tuning.has_modifiers(&"creep/hp") and Tuning.has_modifiers(&"brute/damage"), "level %d: its numbers on" % level)
		Tuning.remove_modifiers(Tiers.def(level).source)
		check(not Tuning.has_modifiers(&"creep/hp") and not Tuning.has_modifiers(&"brute/damage"), "level %d: off with its source" % level)
	Tiers.clear_numbers()
	return true


## §8с.6, §8ях.2: a tier scales a role's health and blows - each key on the list is in a role's own tables, a
## health key once; the chief's none.
func test_the_scaled_keys_are_the_roles_own() -> bool:
	var own := {}
	for def: RoleDef in Roles.all():
		if def.boss:
			continue
		var constants := (load(def.script_path) as GDScript).get_script_constant_map()
		for name: String in ["TUNING", "TUNING_OWN", "TUNING_N"]:
			var table: Variant = constants.get(name, {})
			if table is Dictionary:
				for key: Variant in (table as Dictionary):
					own[StringName(str(key))] = true
	for key: StringName in Tiers.enemy_keys():
		check(own.has(key), "%s: a role's own key" % key)
	for key: StringName in Tiers.hp_keys():
		check(Tiers.trait_of(key) != Knob.TIER_DAMAGE, "%s: health, not a blow" % key)
	var once := {}
	for key: StringName in Tiers.enemy_keys():
		check(not once.has(key), "%s: on the list once" % key)
		once[key] = true
	check(not Tiers.enemy_keys().has(&"chief/hp"), "the chief's health his own")
	check(not Tiers.enemy_keys().has(&"brute/leap_damage"), "the brute's leap: not on the list")
	return true


## Outside the run a level reads its tier the same for run/tiers 2..4, the roof on: §13.11 its fights tier 1's,
## tier 2's, tier 3's, tier 4's tracks, the roof's tier 2's; a boss room its boss's own, the roof's the tier's
## first track; §8яп.2 the event
## room the vestibule on tier 1, the checkpoint from tier 2, a neighbour's own room (§8яр.1) the workshops' from
## tier 2; the crowding's places tier 1's, the workshops' (t2_) from tier 2.
func test_a_level_plays_and_dresses_as_its_tier() -> bool:
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 1.0)
	check(MusicDirector.is_there(&"trio_boss") and MusicDirector.is_there(&"kadrovik_boss"), "control: the bosses' files")
	for tiers: int in [2, 3, 4]:
		Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, float(tiers))
		check_eq(Tiers.roof_level(), tiers + 1, "control: the roof past %d tiers" % tiers)
		for level: int in range(1, tiers + 2):
			var at := "run/tiers %d, level %d" % [tiers, level]
			var roof := level > tiers
			var first := &"tier2_fight" if roof else StringName("tier%d_fight" % level)
			check_eq(MusicVariants.set_of(level).first(), first, at + ": its fights' tracks")
			var boss: StringName = first if roof else [&"trio_boss", &"brigade_boss", &"kadrovik_boss", &"conductor_boss"][level - 1]
			# Its boss's room tells its track (BossRoom.track: its BossDef's).
			var room := Contracts.room({"level": level, "type": Tiers.BOSS, "layout": &"boss_hall", "boss_track": Tiers.def(level).boss.track})
			check_eq(MusicDirector.track_for(false, true, null, room), boss, at + ": its boss room's track")
			check_eq(MusicDirector.track_for(false, true, null, Contracts.room({"level": level, "type": Tiers.FIGHT})), first, at + ": a fight with no variant named")
			if roof:
				continue
			var workshops := level >= 2
			check_eq(PlaceKit.prefix_of(EventRoom.template(level)), Tiers.def(level).prefix, at + ": the event room")
			check_eq(EventRoom.room_of(level, &"moonshine"), &"" if workshops else &"event_moonshine", at + ": the moonshiner's room")
			check_eq(EventRoom.room_of(level, &"foreman"), &"t2_event_foreman" if level == 2 else &"", at + ": the foreman's room")
			var flats: Array[StringName] = [&"t2_small_kitchen" if workshops else SMALL.KITCHEN]
			var stairs: Array[StringName] = [&"t2_small_shop" if workshops else SMALL.LANDING]
			check_eq(SMALL.places(Tiers.FLATS, level), flats, at + ": the crowding's place on the flats")
			check_eq(SMALL.places(Tiers.STAIRS, level), stairs, at + ": on the stairs")
			check_eq(SMALL.places(Tiers.VENT, level), [] as Array[StringName], at + ": none in the vents")
	return true


## A level's TierDef carries what its tier plays, how its small rooms go and how high the drum's levels grow on it (the
## sweep above reads the first two through the game): its fights' tracks' tier, its boss room's own track by
## MusicDirector's names, the workshops' small rooms from tier 2; §8яяг.5 a level more after each of the first two bosses.
func test_a_levels_music_rooms_and_drum_levels_are_its_def() -> bool:
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 4.0)
	var music: Array[StringName] = [&"tier1_fight", &"tier2_fight", &"tier3_fight", &"tier4_fight", &"tier2_fight"]
	var boss: Array[StringName] = [&"trio_boss", &"brigade_boss", &"kadrovik_boss", &"conductor_boss", &""]
	for level: int in range(1, 6):
		var def := Tiers.def(level)
		check_eq(def.music, music[level - 1], "level %d: its fights' tracks' set (its first)" % level)
		check_eq(def.boss.track, boss[level - 1], "level %d: its boss room's own track" % level)
		check_eq(def.workshop_rooms, level >= 2, "level %d: the workshops' small rooms" % level)
		check_eq(def.drum_level, mini(level, 3), "§8яяг.5 level %d: the drum's levels to" % level)
	return true
