## A level as data (Tiers.def -> TierDef, docs/engineering.md §2.3): the same as the tables it is made of - its
## name (§8с.8), its paths' keys (§8с.3), its roles (Roles), its numbers (§8с.6, §8яэ.1) and their source; the
## keys a tier scales named one by one, each a role's own.
extends TestCase


func cleanup() -> void:
	Tiers.clear_numbers()
	super()


func test_each_level_is_its_tables() -> bool:
	for level: int in range(1, Tiers.levels() + 1):
		var def := Tiers.def(level)
		var roof := Tiers.is_roof(level)
		check_eq(def.level, level, "the level %d" % level)
		check_eq(def.roof, roof, "level %d: the roof or not" % level)
		check_eq(def.name_key, Tiers.ROOF_NAME if roof else Tiers.NAMES.get(level, &""), "level %d: its name's key" % level)
		check_eq(def.routes, Tiers.routes(level), "level %d: its paths' keys" % level)
		check_eq(def.roles, [] as Array[StringName] if roof else Roles.of_tier(level), "level %d: its roles" % level)
		for name: String in ["enemy_hp", "creep_hp", "enemy_dmg", "density", "fights", "forks"]:
			check_eq(def.knob(name), Tiers.knob(name, level), "level %d: its %s" % [level, name])
		for key: StringName in Tiers.enemy_keys():
			check_eq(def.scale_of(key), Tiers.scale_of(key, level), "level %d: %s" % [level, key])
	check_eq(Tiers.def(1).source, &"", "tier 1: no numbers of its own")
	check_eq(Tiers.def(1).name_key, &"", "tier 1: no name yet")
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
	for key: StringName in Tiers.SCALED_HP:
		check(not Tiers.SCALED_DAMAGE.has(key), "%s: health, not a blow" % key)
	var once := {}
	for key: StringName in Tiers.enemy_keys():
		check(not once.has(key), "%s: on the list once" % key)
		once[key] = true
	check(not Tiers.enemy_keys().has(&"chief/hp"), "the chief's health his own")
	check(not Tiers.enemy_keys().has(&"brute/leap_damage"), "the brute's leap: not on the list")
	return true
